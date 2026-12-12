import Foundation
import MediaPlayer
import UIKit

/// Coordinates Spotify, YouTube, and YouTube Music external app launching and honest metadata/control reporting.
/// Never pretends to control playback or read private metadata when required SDK/authorization is unavailable.
@MainActor
public final class MediaCoordinator: ObservableObject {
    @Published public private(set) var states: [MediaServiceType: MediaPlaybackState] = [:]
    @Published public private(set) var installedApps: [MediaServiceType: Bool] = [:]
    @Published public private(set) var lastActionNotice: String?

    public init() {
        refreshCapabilities()
    }

    public func refreshCapabilities() {
        for service in MediaServiceType.allCases {
            let canOpenScheme = URL(string: service.urlScheme).map { UIApplication.shared.canOpenURL($0) } ?? false
            installedApps[service] = canOpenScheme
            states[service] = buildHonestState(for: service, appInstalled: canOpenScheme)
        }
    }

    public func openService(_ service: MediaServiceType) {
        let schemeURL = URL(string: service.urlScheme)
        if let schemeURL, UIApplication.shared.canOpenURL(schemeURL) {
            UIApplication.shared.open(schemeURL)
            lastActionNotice = "Opened \(service.displayName)."
        } else {
            UIApplication.shared.open(service.webFallbackURL)
            lastActionNotice = "\(service.displayName) app not detected; opened web fallback."
        }
    }

    public func openYouTubeSearchInApp(query: String) {
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        if let appURL = URL(string: "youtube://www.youtube.com/results?search_query=\(encoded)"),
           UIApplication.shared.canOpenURL(appURL) {
            UIApplication.shared.open(appURL)
        } else if let webURL = URL(string: "https://www.youtube.com/results?search_query=\(encoded)") {
            UIApplication.shared.open(webURL)
        }
    }

    public func openYouTubeMusicSearch(query: String) {
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        if let appURL = URL(string: "youtubemusic://search?q=\(encoded)"),
           UIApplication.shared.canOpenURL(appURL) {
            UIApplication.shared.open(appURL)
        } else if let webURL = URL(string: "https://music.youtube.com/search?q=\(encoded)") {
            UIApplication.shared.open(webURL)
        }
    }

    public func openSpotifySearch(query: String) {
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? ""
        if let appURL = URL(string: "spotify:search:\(encoded)"),
           UIApplication.shared.canOpenURL(appURL) {
            UIApplication.shared.open(appURL)
        } else if let webURL = URL(string: "https://open.spotify.com/search/\(encoded)") {
            UIApplication.shared.open(webURL)
        }
    }

    private func buildHonestState(for service: MediaServiceType, appInstalled: Bool) -> MediaPlaybackState {
        switch service {
        case .spotify:
            if APIConfiguration.isSpotifyAppRemoteConfigured {
                return MediaPlaybackState(
                    service: .spotify,
                    canControlPlayback: false,
                    capabilityMessage: "Spotify Client ID detected. Connect Spotify App Remote SDK in Xcode to authorize live metadata and playback controls."
                )
            } else {
                return MediaPlaybackState(
                    service: .spotify,
                    canControlPlayback: false,
                    capabilityMessage: appInstalled
                        ? "Spotify app installed. Live track metadata and remote controls require Spotify Developer Client ID & App Remote authorization."
                        : "Spotify app not installed. Tap Open to launch Spotify on the web."
                )
            }
        case .youtube:
            return MediaPlaybackState(
                service: .youtube,
                canControlPlayback: false,
                capabilityMessage: APIConfiguration.isYouTubeConfigured
                    ? "Use FaizDev Video for official YouTube Data API search and embedded playback, or launch the YouTube app."
                    : "Launch YouTube app or web directly. Configure YouTube Data API v3 for in-app search."
            )
        case .youtubeMusic:
            return MediaPlaybackState(
                service: .youtubeMusic,
                canControlPlayback: false,
                capabilityMessage: appInstalled
                    ? "YouTube Music does not expose a public third-party iOS playback SDK; launching external app/links is supported."
                    : "YouTube Music app not installed; web fallback is available. Public playback control API is not offered by YouTube Music on iOS."
            )
        }
    }
}
