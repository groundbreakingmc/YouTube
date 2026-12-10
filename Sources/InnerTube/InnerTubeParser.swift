import Foundation

/// Turns InnerTube responses into app models.
///
/// Items are collected by renderer name wherever they are in the response: the home feed,
/// search and their continuations nest them differently, and the nesting changes more often
/// than the renderers themselves.
nonisolated enum InnerTubeParser {
    static func feedPage(from json: JSONValue) -> FeedPage {
        var items: [FeedItem] = []
        var continuation: String?
        json.walk { key, value in
            switch key {
            case "videoRenderer", "compactVideoRenderer", "playlistVideoRenderer":
                if let video = video(fromRenderer: value) { items.append(.video(video)) }
                return true
            case "lockupViewModel":
                if let item = item(fromLockup: value) { items.append(item) }
                return true
            case "channelRenderer":
                if let channel = channel(fromRenderer: value) { items.append(.channel(channel)) }
                return true
            case "playlistRenderer", "gridPlaylistRenderer":
                if let playlist = playlist(fromRenderer: value) { items.append(.playlist(playlist)) }
                return true
            case "continuationItemRenderer":
                continuation = value["continuationEndpoint"]["continuationCommand"]["token"].string ?? continuation
                return true
            case "reelShelfRenderer", "reelItemRenderer", "shortsLockupViewModel", "adSlotRenderer",
                 "commentRepliesRenderer":
                // The app has no Shorts and no ads.
                return true
            default:
                return false
            }
        }
        return FeedPage(items: items, continuation: continuation)
    }

    static func account(from json: JSONValue) -> AccountInfo? {
        guard let header = json.first("activeAccountHeaderRenderer"),
              let name = header["accountName"].text
        else { return nil }
        let avatarURL = imageURL(header["accountPhoto"]["thumbnails"].array.last?["url"].string)
        // The menu links to the account's channel ("Your channel") by its UC… id.
        var channelID: String?
        json.walk { key, value in
            guard channelID == nil, key == "browseEndpoint" else { return channelID != nil }
            if let id = value["browseId"].string, id.hasPrefix("UC") { channelID = id }
            return true
        }
        return AccountInfo(
            name: name,
            handle: header["channelHandle"].text,
            avatarURL: avatarURL,
            channel: channelID.map { ChannelSummary(id: $0, title: name, details: nil, avatarURL: avatarURL) }
        )
    }

    static func stream(from json: JSONValue) throws -> StreamInfo {
        let playability = json["playabilityStatus"]
        guard playability["status"].string == "OK",
              let hls = json["streamingData"]["hlsManifestUrl"].string,
              let hlsURL = URL(string: hls)
        else {
            throw InnerTubeError.unplayable(reason: playability["reason"].string)
        }
        let details = json["videoDetails"]
        return StreamInfo(
            title: details["title"].string ?? "",
            channelName: details["author"].string ?? "",
            hlsURL: hlsURL
        )
    }

    /// Response of `next`: the page under the video.
    static func watch(from json: JSONValue) -> WatchInfo {
        let primary = json.first("videoPrimaryInfoRenderer") ?? .null
        let secondary = json.first("videoSecondaryInfoRenderer") ?? .null
        let owner = secondary["owner"]["videoOwnerRenderer"]
        let views = primary["viewCount"]["videoViewCountRenderer"]["shortViewCount"].text
            ?? primary["viewCount"]["videoViewCountRenderer"]["viewCount"].text

        var channel: ChannelSummary?
        if let id = owner["navigationEndpoint"]["browseEndpoint"]["browseId"].string,
           let title = owner["title"].text {
            channel = ChannelSummary(
                id: id,
                title: title,
                details: owner["subscriberCountText"].text,
                avatarURL: imageURL(owner["thumbnail"]["thumbnails"].array.last?["url"].string)
            )
        }

        var commentsContinuation: String?
        json.walk { key, value in
            guard key == "itemSectionRenderer" else { return false }
            if value["sectionIdentifier"].string == "comment-item-section" {
                commentsContinuation = value.first("continuationCommand")?["token"].string
            }
            return true
        }

        let related = feedPage(from: json["contents"]["twoColumnWatchNextResults"]["secondaryResults"])
            .items.compactMap { item -> VideoSummary? in
                if case .video(let video) = item { video } else { nil }
            }

        return WatchInfo(
            title: primary["title"].text ?? "",
            details: joined([views, primary["relativeDateText"].text ?? primary["dateText"].text]),
            description: secondary["attributedDescription"]["content"].string,
            channel: channel,
            isSubscribed: secondary["subscribeButton"].first("subscribed")?.bool ?? false,
            likes: primary.first("likeButtonViewModel")?.first("title")?.string,
            related: related,
            commentsContinuation: commentsContinuation
        )
    }

    /// Comments come as entity mutations: the list only references them by key.
    static func comments(from json: JSONValue) -> CommentPage {
        var comments: [Comment] = []
        for mutation in json["frameworkUpdates"]["entityBatchUpdate"]["mutations"].array {
            let payload = mutation["payload"]["commentEntityPayload"]
            guard let key = payload["key"].string,
                  let text = payload["properties"]["content"]["content"].string
            else { continue }
            comments.append(Comment(
                id: key,
                author: payload["author"]["displayName"].string ?? "",
                avatarURL: imageURL(payload["author"]["avatarThumbnailUrl"].string),
                text: text,
                published: payload["properties"]["publishedTime"].string,
                likes: payload["toolbar"]["likeCountNotliked"].string
            ))
        }
        var continuation: String?
        json.walk { key, value in
            switch key {
            case "commentRepliesRenderer":
                return true
            case "continuationItemRenderer":
                continuation = value.first("continuationCommand")?["token"].string ?? continuation
                return true
            default:
                return false
            }
        }
        return CommentPage(comments: comments, continuation: continuation)
    }

    /// YouTube Music home: horizontal shelves of songs, albums and playlists.
    static func musicShelves(from json: JSONValue) -> [MusicShelf] {
        var shelves: [MusicShelf] = []
        json.walk { key, value in
            guard key == "musicCarouselShelfRenderer" else { return false }
            let title = value["header"]["musicCarouselShelfBasicHeaderRenderer"]["title"].text ?? ""
            let items = value["contents"].array.compactMap { musicItem(from: $0) }
            if !items.isEmpty { shelves.append(MusicShelf(title: title, items: items)) }
            return true
        }
        return shelves
    }

    // MARK: Renderers

    private static func musicItem(from entry: JSONValue) -> MusicItem? {
        let twoRow = entry["musicTwoRowItemRenderer"]
        let listItem = entry["musicResponsiveListItemRenderer"]
        let title: String?
        let subtitle: String?
        let renderer: JSONValue
        if !twoRow.isNull {
            renderer = twoRow
            title = twoRow["title"].text
            subtitle = twoRow["subtitle"].text
        } else if !listItem.isNull {
            renderer = listItem
            let columns = listItem["flexColumns"].array.map { $0["musicResponsiveListItemFlexColumnRenderer"]["text"].text }
            title = columns.first ?? nil
            subtitle = joined(Array(columns.dropFirst()))
        } else {
            return nil
        }
        guard let title else { return nil }

        let action: MusicItem.Action?
        if let videoID = renderer.first("watchEndpoint")?["videoId"].string {
            action = .play(videoID: videoID)
        } else if let browseID = renderer.first("browseEndpoint")?["browseId"].string, browseID.hasPrefix("VL") {
            action = .playlist(id: String(browseID.dropFirst(2)))
        } else {
            action = nil
        }
        return MusicItem(
            id: "\(title)|\(subtitle ?? "")",
            title: title,
            subtitle: subtitle,
            thumbnailURL: imageURL(renderer.first("thumbnails")?.array.last?["url"].string),
            action: action
        )
    }

    private static func video(fromRenderer renderer: JSONValue) -> VideoSummary? {
        guard let id = renderer["videoId"].string, let title = renderer["title"].text else { return nil }
        let views = renderer["shortViewCountText"].text ?? renderer["viewCountText"].text
        // Feed and search: channelThumbnailSupportedRenderers; related videos: channelThumbnail.
        let avatar = renderer["channelThumbnailSupportedRenderers"]["channelThumbnailWithLinkRenderer"]["thumbnail"]
        let compactAvatar = renderer["channelThumbnail"]
        return VideoSummary(
            id: id,
            title: title,
            channelName: renderer["ownerText"].text ?? renderer["longBylineText"].text
                ?? renderer["shortBylineText"].text,
            // Playlist entries keep views and date in videoInfo.
            details: joined([views, renderer["publishedTimeText"].text]) ?? renderer["videoInfo"].text,
            duration: renderer["lengthText"].text,
            thumbnailURL: imageURL(renderer["thumbnail"]["thumbnails"].array.last?["url"].string),
            channelAvatarURL: imageURL(
                avatar["thumbnails"][0]["url"].string ?? compactAvatar["thumbnails"][0]["url"].string
            )
        )
    }

    /// The newer layout of the home feed and search: one view model for videos and playlists.
    private static func item(fromLockup lockup: JSONValue) -> FeedItem? {
        guard let id = lockup["contentId"].string else { return nil }
        let metadata = lockup["metadata"]["lockupMetadataViewModel"]
        guard let title = metadata["title"].text else { return nil }
        let rows = metadata["metadata"]["contentMetadataViewModel"]["metadataRows"].array.map { row in
            row["metadataParts"].array.compactMap { $0["text"].text }
        }
        let image = lockup["contentImage"]
        let thumbnailURL = imageURL(image.first("sources")?.array.last?["url"].string)
        let details = joined(rows.dropFirst().flatMap { $0 })

        switch lockup["contentType"].string {
        case "LOCKUP_CONTENT_TYPE_VIDEO":
            return .video(VideoSummary(
                id: id,
                title: title,
                channelName: rows.first?.first,
                details: details,
                duration: image.first("thumbnailBadgeViewModel")?["text"].string,
                thumbnailURL: thumbnailURL,
                channelAvatarURL: imageURL(metadata["image"].first("sources")?[0]["url"].string)
            ))
        case "LOCKUP_CONTENT_TYPE_PLAYLIST":
            return .playlist(PlaylistSummary(
                id: id,
                title: title,
                details: joined(rows.flatMap { $0 }),
                thumbnailURL: thumbnailURL
            ))
        default:
            return nil
        }
    }

    private static func channel(fromRenderer renderer: JSONValue) -> ChannelSummary? {
        guard let id = renderer["channelId"].string, let title = renderer["title"].text else { return nil }
        // YouTube puts the handle into subscriberCountText and subscribers into videoCountText.
        return ChannelSummary(
            id: id,
            title: title,
            details: joined([renderer["subscriberCountText"].text, renderer["videoCountText"].text]),
            avatarURL: imageURL(renderer["thumbnail"]["thumbnails"].array.last?["url"].string)
        )
    }

    private static func playlist(fromRenderer renderer: JSONValue) -> PlaylistSummary? {
        guard let id = renderer["playlistId"].string, let title = renderer["title"].text else { return nil }
        return PlaylistSummary(
            id: id,
            title: title,
            details: joined([
                renderer["longBylineText"].text,
                renderer["videoCountText"].text ?? renderer["videoCountShortText"].text,
            ]),
            // playlistRenderer: thumbnails[0].thumbnails; gridPlaylistRenderer: thumbnail.thumbnails.
            thumbnailURL: imageURL(
                renderer["thumbnails"][0]["thumbnails"].array.last?["url"].string
                    ?? renderer["thumbnail"]["thumbnails"].array.last?["url"].string
            )
        )
    }

    // MARK: Helpers

    /// Avatars often come protocol-relative ("//yt3.ggpht.com/...").
    private static func imageURL(_ string: String?) -> URL? {
        guard let string else { return nil }
        return URL(string: string.hasPrefix("//") ? "https:" + string : string)
    }

    private static func joined(_ parts: [String?]) -> String? {
        let text = parts.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
        return text.isEmpty ? nil : text
    }
}
