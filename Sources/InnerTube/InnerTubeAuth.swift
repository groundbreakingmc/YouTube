import CryptoKit
import Foundation

/// Authorization headers for InnerTube requests of a signed-in user.
///
/// youtube.com signs each request with hashes of its SAPISID cookies:
/// `<scheme> <unix time>_<sha1("<time> <cookie> <origin>")>`, one part per cookie it has.
/// The cookies themselves are sent by URLSession from `HTTPCookieStorage.shared`.
enum InnerTubeAuth {
    static let origin = "https://www.youtube.com"
    static let originURL = URL(string: origin)!

    private static let schemes = [
        (scheme: "SAPISIDHASH", cookie: "SAPISID"),
        (scheme: "SAPISID1PHASH", cookie: "__Secure-1PAPISID"),
        (scheme: "SAPISID3PHASH", cookie: "__Secure-3PAPISID"),
    ]

    /// Returns no headers when the cookies hold no session.
    static func headers(cookies: [HTTPCookie], now: Date = .now) -> [String: String] {
        let values = Dictionary(cookies.map { ($0.name, $0.value) }) { first, _ in first }
        let time = String(Int(now.timeIntervalSince1970))
        let parts = schemes.compactMap { scheme, cookie -> String? in
            guard let sid = values[cookie] else { return nil }
            return "\(scheme) \(time)_\(sha1Hex("\(time) \(sid) \(origin)"))"
        }
        guard !parts.isEmpty else { return [:] }
        return [
            "Authorization": parts.joined(separator: " "),
            "Origin": origin,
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
