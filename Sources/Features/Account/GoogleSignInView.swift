import SwiftUI
import WebKit

/// Google sign-in page for YouTube. Finishes when YouTube is open and the session cookie is set.
struct GoogleSignInView: UIViewRepresentable {
    let onSignIn: ([HTTPCookie]) -> Void

    private static let signInURL: URL = {
        var components = URLComponents(string: "https://accounts.google.com/ServiceLogin")!
        components.queryItems = [
            URLQueryItem(name: "service", value: "youtube"),
            URLQueryItem(name: "continue", value: "https://www.youtube.com/"),
        ]
        return components.url!
    }()

    func makeCoordinator() -> Coordinator {
        Coordinator(onSignIn: onSignIn)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        // Google cookies stay only for this sign-in; the app keeps just the YouTube ones.
        configuration.websiteDataStore = .nonPersistent()
        // Google refuses sign-in in web views without the Safari token in the user agent.
        configuration.applicationNameForUserAgent = "Version/26.0 Mobile/15E148 Safari/604.1"
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.load(URLRequest(url: Self.signInURL))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        private let onSignIn: ([HTTPCookie]) -> Void
        private var isFinished = false

        init(onSignIn: @escaping ([HTTPCookie]) -> Void) {
            self.onSignIn = onSignIn
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            guard !isFinished, webView.url?.host()?.hasSuffix("youtube.com") == true else { return }
            let cookieStore = webView.configuration.websiteDataStore.httpCookieStore
            Task {
                let cookies = await cookieStore.allCookies()
                guard !isFinished, cookies.contains(where: { $0.name == "SAPISID" }) else { return }
                isFinished = true
                onSignIn(cookies)
            }
        }
    }
}
