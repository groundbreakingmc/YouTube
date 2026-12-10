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
            case "videoRenderer":
                if let video = video(fromRenderer: value) { items.append(.video(video)) }
                return true
            case "lockupViewModel":
                if let item = item(fromLockup: value) { items.append(item) }
                return true
            case "channelRenderer":
                if let channel = channel(fromRenderer: value) { items.append(.channel(channel)) }
                return true
            case "playlistRenderer":
                if let playlist = playlist(fromRenderer: value) { items.append(.playlist(playlist)) }
                return true
            case "continuationItemRenderer":
                continuation = value["continuationEndpoint"]["continuationCommand"]["token"].string ?? continuation
                return true
            case "reelShelfRenderer", "reelItemRenderer", "shortsLockupViewModel", "adSlotRenderer":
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
        return AccountInfo(
            name: name,
            handle: header["channelHandle"].text,
            avatarURL: imageURL(header["accountPhoto"]["thumbnails"].array.last?["url"].string)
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

    // MARK: Renderers

    private static func video(fromRenderer renderer: JSONValue) -> VideoSummary? {
        guard let id = renderer["videoId"].string, let title = renderer["title"].text else { return nil }
        let views = renderer["shortViewCountText"].text ?? renderer["viewCountText"].text
        return VideoSummary(
            id: id,
            title: title,
            channelName: renderer["ownerText"].text ?? renderer["longBylineText"].text,
            details: joined([views, renderer["publishedTimeText"].text]),
            duration: renderer["lengthText"].text,
            thumbnailURL: imageURL(renderer["thumbnail"]["thumbnails"].array.last?["url"].string),
            channelAvatarURL: imageURL(
                renderer["channelThumbnailSupportedRenderers"]["channelThumbnailWithLinkRenderer"]
                    ["thumbnail"]["thumbnails"][0]["url"].string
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
            details: joined([renderer["longBylineText"].text, renderer["videoCountText"].text]),
            thumbnailURL: imageURL(renderer["thumbnails"][0]["thumbnails"].array.last?["url"].string)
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
