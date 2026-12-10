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
    /// Name and avatar; loaded after sign-in and when the profile opens.
    private(set) var info: AccountInfo?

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

    func loadInfo() async {
        guard isSignedIn else { return }
        info = try? await InnerTubeClient.shared.account()
    }

    func signOut() {
        for cookie in InnerTubeAuth.cookies() {
            HTTPCookieStorage.shared.deleteCookie(cookie)
        }
        isSignedIn = false
        info = nil
    }

    private static func hasSession() -> Bool {
        InnerTubeAuth.cookies().contains { $0.name == "SAPISID" }
    }
}
