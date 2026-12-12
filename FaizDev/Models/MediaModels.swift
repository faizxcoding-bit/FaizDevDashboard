import Foundation

public enum MediaServiceType: String, Codable, CaseIterable, Identifiable, Sendable {
    case spotify
    case youtube
    case youtubeMusic

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .spotify: return "Spotify"
        case .youtube: return "YouTube"
        case .youtubeMusic: return "YouTube Music"
        }
    }

    public var systemImage: String {
        switch self {
        case .spotify: return "waveform.circle.fill"
        case .youtube: return "play.rectangle.fill"
        case .youtubeMusic: return "music.note.tv.fill"
        }
    }

    public var urlScheme: String {
        switch self {
        case .spotify: return "spotify://"
        case .youtube: return "youtube://"
        case .youtubeMusic: return "youtubemusic://"
        }
    }

    public var webFallbackURL: URL {
        switch self {
        case .spotify: return URL(string: "https://open.spotify.com")!
        case .youtube: return URL(string: "https://www.youtube.com")!
        case .youtubeMusic: return URL(string: "https://music.youtube.com")!
        }
    }
}

/// Honest state of external media service metadata & playback control capabilities.
public struct MediaPlaybackState: Equatable, Sendable {
    public let service: MediaServiceType
    public let trackTitle: String?
    public let artistName: String?
    public let albumTitle: String?
    public let artworkURL: URL?
    public let isPlaying: Bool
    public let canControlPlayback: Bool
    public let capabilityMessage: String
    public let lastUpdated: Date?

    public init(
        service: MediaServiceType,
        trackTitle: String? = nil,
        artistName: String? = nil,
        albumTitle: String? = nil,
        artworkURL: URL? = nil,
        isPlaying: Bool = false,
        canControlPlayback: Bool = false,
        capabilityMessage: String,
        lastUpdated: Date? = nil
    ) {
        self.service = service
        self.trackTitle = trackTitle
        self.artistName = artistName
        self.albumTitle = albumTitle
        self.artworkURL = artworkURL
        self.isPlaying = isPlaying
        self.canControlPlayback = canControlPlayback
        self.capabilityMessage = capabilityMessage
        self.lastUpdated = lastUpdated
    }
}
