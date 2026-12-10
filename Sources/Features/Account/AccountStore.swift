import Foundation
import Observation

/// Google account session of the app.
///
/// The YouTube cookies from the web sign-in live in `HTTPCookieStorage.shared`: URLSession sends
/// them with InnerTube requests and saves the values YouTube rotates, so the session stays alive
/// without our own refresh logic.
@Observable
final class AccountStore {
    private(set) var isSignedIn: Bool

    init() {
        isSignedIn = Self.hasSession()
    }

    /// Keeps the YouTube cookies of a finished web sign-in.
    func completeSignIn(with cookies: [HTTPCookie]) {
        for cookie in cookies where cookie.domain.hasSuffix("youtube.com") {
            HTTPCookieStorage.shared.setCookie(cookie)
        }
        isSignedIn = Self.hasSession()
    }

    func signOut() {
        for cookie in Self.youtubeCookies() {
            HTTPCookieStorage.shared.deleteCookie(cookie)
        }
        isSignedIn = false
    }

    /// Cookies sent to youtube.com; InnerTube signs requests with them.
    static func youtubeCookies() -> [HTTPCookie] {
        HTTPCookieStorage.shared.cookies(for: InnerTubeAuth.originURL) ?? []
    }

    private static func hasSession() -> Bool {
        youtubeCookies().contains { $0.name == "SAPISID" }
    }
}
