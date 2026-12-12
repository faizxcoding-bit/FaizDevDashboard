import SwiftUI
import WebKit

/// In-app WKWebView browser for YouTube and YouTube Music so browsing & playback stay inside FaizDev Dashboard.
/// Uses the official YouTube web interface directly without scraping, ad-bypassing, or stream extraction.
public struct InAppYouTubeBrowserView: View {
    public let initialURL: URL
    public let screenTitle: String

    @StateObject private var store = InAppBrowserStore()
    @Environment(\.dismiss) private var dismiss

    public init(
        initialURL: URL = URL(string: "https://m.youtube.com")!,
        screenTitle: String = "YouTube Browser"
    ) {
        self.initialURL = initialURL
        self.screenTitle = screenTitle
    }

    public var body: some View {
        VStack(spacing: 0) {
            if store.isLoading {
                ProgressView(value: store.estimatedProgress)
                    .tint(ColorTokens.cyanNeon)
                    .progressViewStyle(.linear)
            }

            InAppBrowserWebView(initialURL: initialURL, store: store)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            browserToolbar
        }
        .cockpitBackground()
        .navigationTitle(store.pageTitle ?? screenTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                AirPlayRoutePickerView()
                    .frame(width: 32, height: 32)
            }
        }
    }

    private var browserToolbar: some View {
        HStack(spacing: 18) {
            Button {
                store.goBack()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.title3.weight(.semibold))
            }
            .disabled(!store.canGoBack)

            Button {
                store.goForward()
            } label: {
                Image(systemName: "chevron.right")
                    .font(.title3.weight(.semibold))
            }
            .disabled(!store.canGoForward)

            Button {
                store.load(url: initialURL)
            } label: {
                Image(systemName: "house.fill")
                    .font(.body.weight(.semibold))
            }

            Spacer()

            Text(store.currentHost ?? "youtube.com")
                .font(CockpitTypography.microLabel)
                .foregroundStyle(ColorTokens.subtleGrey)
                .lineLimit(1)

            Spacer()

            Button {
                store.reload()
            } label: {
                Image(systemName: store.isLoading ? "xmark" : "arrow.clockwise")
                    .font(.body.weight(.semibold))
            }
        }
        .foregroundStyle(ColorTokens.cyanNeon)
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(ColorTokens.midnightNavy.opacity(0.95))
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color.white.opacity(0.1))
                .frame(height: 0.8)
        }
    }
}

@MainActor
private final class InAppBrowserStore: ObservableObject {
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var isLoading = false
    @Published var estimatedProgress: Double = 0
    @Published var pageTitle: String?
    @Published var currentHost: String?

    weak var webView: WKWebView?

    func load(url: URL) {
        webView?.load(URLRequest(url: url))
    }

    func goBack() {
        webView?.goBack()
    }

    func goForward() {
        webView?.goForward()
    }

    func reload() {
        if isLoading {
            webView?.stopLoading()
        } else {
            webView?.reload()
        }
    }
}

private struct InAppBrowserWebView: UIViewRepresentable {
    let initialURL: URL
    @ObservedObject var store: InAppBrowserStore

    func makeCoordinator() -> Coordinator {
        Coordinator(store: store)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.allowsAirPlayForMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.isOpaque = false
        webView.backgroundColor = UIColor(ColorTokens.midnightNavy)
        webView.scrollView.backgroundColor = UIColor(ColorTokens.midnightNavy)

        context.coordinator.observe(webView)
        store.webView = webView
        webView.load(URLRequest(url: initialURL))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        private let store: InAppBrowserStore
        private var observations: [NSKeyValueObservation] = []

        init(store: InAppBrowserStore) {
            self.store = store
        }

        func observe(_ webView: WKWebView) {
            observations = [
                webView.observe(\.canGoBack, options: [.new]) { [weak self] view, _ in
                    Task { @MainActor in self?.store.canGoBack = view.canGoBack }
                },
                webView.observe(\.canGoForward, options: [.new]) { [weak self] view, _ in
                    Task { @MainActor in self?.store.canGoForward = view.canGoForward }
                },
                webView.observe(\.isLoading, options: [.new]) { [weak self] view, _ in
                    Task { @MainActor in self?.store.isLoading = view.isLoading }
                },
                webView.observe(\.estimatedProgress, options: [.new]) { [weak self] view, _ in
                    Task { @MainActor in self?.store.estimatedProgress = view.estimatedProgress }
                },
                webView.observe(\.title, options: [.new]) { [weak self] view, _ in
                    Task { @MainActor in
                        let title = view.title?.trimmingCharacters(in: .whitespacesAndNewlines)
                        self?.store.pageTitle = (title?.isEmpty == false) ? title : nil
                    }
                },
                webView.observe(\.url, options: [.new]) { [weak self] view, _ in
                    Task { @MainActor in self?.store.currentHost = view.url?.host }
                }
            ]
        }

        // Open target=_blank links inside the same in-app WKWebView rather than leaving the app
        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if navigationAction.targetFrame == nil {
                webView.load(navigationAction.request)
            }
            return nil
        }

        // Keep standard web YouTube navigation inside WKWebView instead of bouncing out to external YouTube app
        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }
            let scheme = url.scheme?.lowercased() ?? ""
            if scheme == "http" || scheme == "https" || scheme == "about" {
                decisionHandler(.allow)
            } else {
                // Block universal/deep-link scheme redirects like youtube:// so playback stays inside FaizDev browser
                decisionHandler(.cancel)
            }
        }
    }
}
