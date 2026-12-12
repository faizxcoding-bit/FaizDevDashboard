import SwiftUI
import WebKit

public enum EmbeddedPlayerState: Equatable {
    case loading
    case ready
    case playing
    case paused
    case ended
    case error(String)
}

/// Midnight Neon Glass official YouTube IFrame Player embedded inside WKWebView.
public struct YouTubePlayerView: View {
    let video: YouTubeVideoItem

    @EnvironmentObject private var preferences: UserPreferences
    @EnvironmentObject private var videoHistoryManager: VideoHistoryManager
    @EnvironmentObject private var playlistManager: PlaylistManager

    @State private var playerState: EmbeddedPlayerState = .loading
    @State private var bridgeCommand: YouTubeWebBridgeCommand?
    @State private var showPlaylistPicker = false

    public init(video: YouTubeVideoItem) {
        self.video = video
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                playerContainer

                if case .error(let message) = playerState {
                    ErrorStateView(
                        title: "Playback Unavailable",
                        message: message,
                        retryTitle: "Reload Player"
                    ) {
                        playerState = .loading
                        bridgeCommand = .reload
                    }
                }

                controlsBar
                videoMetadataCard
                airPlayNoticeCard
            }
            .padding(16)
        }
        .cockpitBackground()
        .navigationTitle("FaizDev Video")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .sheet(isPresented: $showPlaylistPicker) {
            AddToPlaylistSheet(video: video, playlistManager: playlistManager)
        }
        .onAppear {
            videoHistoryManager.recordWatch(video)
        }
    }

    private var playerContainer: some View {
        GlassCard(level: .neon, padding: 0, glowColor: ColorTokens.electricBlue, neonIntensity: .subtle) {
            ZStack {
                if !video.isEmbeddable {
                    VStack(spacing: 10) {
                        Image(systemName: "lock.tv")
                            .font(.largeTitle)
                            .foregroundStyle(ColorTokens.statusWarning)
                        Text("Embedding Disabled by Video Owner")
                            .font(CockpitTypography.cardTitle)
                            .foregroundStyle(ColorTokens.iceWhite)
                        Text("YouTube restricts third-party embedding for this video.")
                            .font(CockpitTypography.caption)
                            .foregroundStyle(ColorTokens.secondaryText)
                            .multilineTextAlignment(.center)
                    }
                    .padding(20)
                } else {
                    YouTubeIFrameWebView(
                        videoId: video.id,
                        autoplay: preferences.videoAutoplay,
                        command: $bridgeCommand,
                        onStateChange: { newState in
                            playerState = newState
                        }
                    )

                    if case .loading = playerState {
                        ProgressView()
                            .tint(ColorTokens.cyanNeon)
                            .scaleEffect(1.2)
                    }
                }
            }
            .frame(height: 228)
            .clipShape(RoundedRectangle(cornerRadius: MidnightTheme.cornerRadiusLarge, style: .continuous))
        }
    }

    private var controlsBar: some View {
        GlassCard(level: .floating, cornerRadius: MidnightTheme.cornerRadiusMedium, padding: 12) {
            HStack(spacing: 12) {
                Button {
                    if playerState == .playing {
                        bridgeCommand = .pause
                    } else {
                        bridgeCommand = .play
                    }
                } label: {
                    Label(playerState == .playing ? "Pause" : "Play / Resume",
                          systemImage: playerState == .playing ? "pause.fill" : "play.fill")
                }
                .buttonStyle(.neonPrimaryCompact)
                .disabled(!video.isEmbeddable)

                Button {
                    showPlaylistPicker = true
                } label: {
                    Label("Save", systemImage: "text.badge.plus")
                }
                .buttonStyle(.neonSecondaryCompact)

                Spacer()

                AirPlayRoutePickerView()
                    .frame(width: 36, height: 36)
            }
        }
    }

    private var videoMetadataCard: some View {
        GlassCard(level: .primary, padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Text(video.title)
                    .font(CockpitTypography.sectionHeader)
                    .foregroundStyle(ColorTokens.iceWhite)

                HStack {
                    Text(video.channelTitle)
                        .font(CockpitTypography.cardTitle)
                        .foregroundStyle(ColorTokens.cyanNeon)
                    Spacer()
                    if let duration = video.durationFormatted {
                        StatusBadge(duration, systemImage: "clock", tone: .neutral)
                    }
                }

                if !video.descriptionText.isEmpty {
                    Text(video.descriptionText)
                        .font(CockpitTypography.caption)
                        .foregroundStyle(ColorTokens.secondaryText)
                }
            }
        }
    }

    private var airPlayNoticeCard: some View {
        GlassCard(level: .secondary, padding: 12) {
            HStack(spacing: 10) {
                Image(systemName: "airplayvideo")
                    .foregroundStyle(ColorTokens.cyanNeon)
                Text("AirPlay routes audio/video through iOS system output when supported by the selected AirPlay receiver and embedded YouTube player session.")
                    .font(CockpitTypography.microLabel)
                    .foregroundStyle(ColorTokens.secondaryText)
            }
        }
    }
}

public enum YouTubeWebBridgeCommand: Equatable {
    case play
    case pause
    case reload
}

/// WKWebView hosting the official YouTube IFrame Player API.
public struct YouTubeIFrameWebView: UIViewRepresentable {
    let videoId: String
    let autoplay: Bool
    @Binding var command: YouTubeWebBridgeCommand?
    let onStateChange: (EmbeddedPlayerState) -> Void

    public func makeCoordinator() -> Coordinator {
        Coordinator(onStateChange: onStateChange)
    }

    public func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.allowsAirPlayForMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = autoplay ? [] : [.all]
        config.userContentController.add(context.coordinator, name: "faizdevPlayer")

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.isScrollEnabled = false

        loadPlayerHTML(in: webView)
        return webView
    }

    public func updateUIView(_ webView: WKWebView, context: Context) {
        guard let command else { return }
        DispatchQueue.main.async {
            switch command {
            case .play:
                webView.evaluateJavaScript("if(player && player.playVideo){player.playVideo();}")
            case .pause:
                webView.evaluateJavaScript("if(player && player.pauseVideo){player.pauseVideo();}")
            case .reload:
                loadPlayerHTML(in: webView)
            }
            self.command = nil
        }
    }

    private func loadPlayerHTML(in webView: WKWebView) {
        let safeId = videoId.replacingOccurrences(of: "'", with: "")
        let autoplayFlag = autoplay ? 1 : 0
        let html = """
        <!DOCTYPE html>
        <html>
        <head>
        <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
        <style>
          html, body { margin: 0; padding: 0; background: #050914; width: 100%; height: 100%; overflow: hidden; }
          #player { width: 100%; height: 100%; }
        </style>
        </head>
        <body>
        <div id="player"></div>
        <script src="https://www.youtube.com/iframe_api"></script>
        <script>
          var player;
          function onYouTubeIframeAPIReady() {
            player = new YT.Player('player', {
              videoId: '\(safeId)',
              playerVars: {
                'playsinline': 1,
                'autoplay': \(autoplayFlag),
                'rel': 0,
                'fs': 1,
                'modestbranding': 1
              },
              events: {
                'onReady': function() {
                  window.webkit.messageHandlers.faizdevPlayer.postMessage({ type: 'ready' });
                },
                'onStateChange': function(e) {
                  window.webkit.messageHandlers.faizdevPlayer.postMessage({ type: 'state', code: e.data });
                },
                'onError': function(e) {
                  window.webkit.messageHandlers.faizdevPlayer.postMessage({ type: 'error', code: e.data });
                }
              }
            });
          }
        </script>
        </body>
        </html>
        """
        webView.loadHTMLString(html, baseURL: URL(string: "https://www.youtube.com"))
    }

    public final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        let onStateChange: (EmbeddedPlayerState) -> Void

        init(onStateChange: @escaping (EmbeddedPlayerState) -> Void) {
            self.onStateChange = onStateChange
        }

        public func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let body = message.body as? [String: Any],
                  let type = body["type"] as? String else { return }

            switch type {
            case "ready":
                onStateChange(.ready)
            case "state":
                let code = body["code"] as? Int ?? -1
                switch code {
                case 1: onStateChange(.playing)
                case 2: onStateChange(.paused)
                case 0: onStateChange(.ended)
                case 3: onStateChange(.loading)
                default: break
                }
            case "error":
                let code = body["code"] as? Int ?? 0
                let reason: String
                switch code {
                case 2: reason = "Invalid video ID."
                case 5: reason = "HTML5 player error."
                case 100: reason = "Video not found or removed."
                case 101, 150: reason = "Video owner does not allow embedded playback."
                default: reason = "YouTube player reported error code \(code)."
                }
                onStateChange(.error(reason))
            default:
                break
            }
        }

        public func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            onStateChange(.error("Network error loading YouTube player: \(error.localizedDescription)"))
        }
    }
}
