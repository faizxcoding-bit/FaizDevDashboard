import Foundation

/// Reads external integration configuration from Info.plist / environment without hardcoding secrets.
public enum APIConfiguration {
    public static var youtubeAPIKey: String? {
        if let env = ProcessInfo.processInfo.environment["FAIZDEV_YOUTUBE_API_KEY"]?.trimmingCharacters(in: .whitespacesAndNewlines),
           !env.isEmpty {
            return env
        }
        if let plistValue = Bundle.main.object(forInfoDictionaryKey: "FAIZDEV_YOUTUBE_API_KEY") as? String {
            let trimmed = plistValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty, !trimmed.hasPrefix("$(") {
                return trimmed
            }
        }
        return nil
    }

    public static var youtubeProxyBaseURL: URL? {
        if let env = ProcessInfo.processInfo.environment["FAIZDEV_YOUTUBE_PROXY_URL"]?.trimmingCharacters(in: .whitespacesAndNewlines),
           let url = URL(string: env), !env.isEmpty {
            return url
        }
        if let plistValue = Bundle.main.object(forInfoDictionaryKey: "FAIZDEV_YOUTUBE_PROXY_URL") as? String {
            let trimmed = plistValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty, !trimmed.hasPrefix("$("), let url = URL(string: trimmed) {
                return url
            }
        }
        return nil
    }

    public static var isYouTubeConfigured: Bool {
        youtubeProxyBaseURL != nil || youtubeAPIKey != nil
    }

    public static var youtubeConfigurationSummary: String {
        if youtubeProxyBaseURL != nil {
            return "Configured via Backend Proxy"
        }
        if youtubeAPIKey != nil {
            return "Configured via Local Config"
        }
        return "Not Configured"
    }

    public static var spotifyClientID: String? {
        if let plistValue = Bundle.main.object(forInfoDictionaryKey: "FAIZDEV_SPOTIFY_CLIENT_ID") as? String {
            let trimmed = plistValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty, !trimmed.hasPrefix("$(") {
                return trimmed
            }
        }
        return nil
    }

    public static var isSpotifyAppRemoteConfigured: Bool {
        spotifyClientID != nil
    }
}
