import CryptoKit
import Foundation

/// Authorization headers for InnerTube requests of a signed-in user.
///
/// youtube.com signs each request with hashes of its SAPISID cookies:
/// `<scheme> <unix time>_<sha1("<time> <cookie> <origin>")>`, one part per cookie it has
/// (the same as yt-dlp's `_get_sid_authorization_header`).
/// The cookies themselves are sent by URLSession from `HTTPCookieStorage.shared`.
nonisolated enum InnerTubeAuth {
    static let origin = "https://www.youtube.com"
    static let originURL = URL(string: origin)!

    /// Cookies URLSession sends to youtube.com.
    static func cookies() -> [HTTPCookie] {
        HTTPCookieStorage.shared.cookies(for: originURL) ?? []
    }

    /// Returns no headers when the cookies hold no session.
    /// `origin` is the site the request poses as: www.youtube.com or music.youtube.com.
    static func headers(cookies: [HTTPCookie], origin: String = InnerTubeAuth.origin, now: Date = .now) -> [String: String] {
        let values = Dictionary(cookies.map { ($0.name, $0.value) }) { first, _ in first }
        let schemes = [
            ("SAPISIDHASH", values["SAPISID"] ?? values["__Secure-3PAPISID"]),
            ("SAPISID1PHASH", values["__Secure-1PAPISID"]),
            ("SAPISID3PHASH", values["__Secure-3PAPISID"]),
        ]
        let time = String(Int(now.timeIntervalSince1970))
        let parts = schemes.compactMap { scheme, sid -> String? in
            guard let sid else { return nil }
            return "\(scheme) \(time)_\(sha1Hex("\(time) \(sid) \(origin)"))"
        }
        guard !parts.isEmpty else { return [:] }
        return [
            "Authorization": parts.joined(separator: " "),
            "X-Origin": origin,
            "X-Goog-AuthUser": "0",
        ]
    }

    private static func sha1Hex(_ text: String) -> String {
        Insecure.SHA1.hash(data: Data(text.utf8))
            .map { String(format: "%02x", $0) }
            .joined()
    }
}
