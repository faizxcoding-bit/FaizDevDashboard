import SwiftUI
import WebKit

/// In-app WKWebView browser for YouTube and YouTube Music inside a Midnight Neon Glass floating chrome.
public struct InAppYouTubeBrowserView: View {
    public let initialURL: URL
    public let screenTitle: String

    @StateObject private var store = InAppBrowserStore()

    public init(
        initialURL: URL = URL(string: "https://m.youtube.com")!,
        screenTitle: String = "YouTube Browser"
    ) {
        self.initialURL = initialURL
        self.screenTitle = screenTitle
    }

    public var body: some View {
        VStack(spacing: 8) {
            if store.isLoading {
                ProgressView(value: store.estimatedProgress)
                    .tint(ColorTokens.cyanNeon)
                    .progressViewStyle(.linear)
                    .padding(.horizontal, 12)
            }

            InAppBrowserWebView(initialURL: initialURL, store: store)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(ColorTokens.electricBlue.opacity(0.28), lineWidth: 0.9)
                )
                .padding(.horizontal, 8)

            browserToolbar
                .padding(.horizontal, 12)
                .padding(.bottom, 4)
        }
        .cockpitBackground()
        .navigationTitle(store.pageTitle ?? screenTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                AirPlayRoutePickerView()
                    .frame(width: 32, height: 32)
            }
        }
    }

    private var browserToolbar: some View {
        GlassCard(level: .floating, cornerRadius: 18, padding: 10) {
            HStack(spacing: 18) {
                Button {
                    store.goBack()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.body.weight(.semibold))
                }
                .disabled(!store.canGoBack)

                Button {
                    store.goForward()
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.body.weight(.semibold))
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
                    .foregroundStyle(ColorTokens.secondaryText)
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
        webView.backgroundColor = UIColor(ColorTokens.midnightBlack)
        webView.scrollView.backgroundColor = UIColor(ColorTokens.midnightBlack)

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
                decisionHandler(.cancel)
            }
        }
    }
}
