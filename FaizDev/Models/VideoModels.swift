import Foundation
import SwiftData

/// Official YouTube Data API v3 video representation (no scraping or stream extraction).
public struct YouTubeVideoItem: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let channelTitle: String
    public let channelId: String
    public let descriptionText: String
    public let thumbnailURL: URL?
    public let publishedAt: Date?
    public let durationISO8601: String?
    public let isEmbeddable: Bool

    public var durationFormatted: String? {
        guard let durationISO8601 else { return nil }
        return ISO8601DurationFormatter.format(durationISO8601)
    }

    public init(
        id: String,
        title: String,
        channelTitle: String,
        channelId: String = "",
        descriptionText: String = "",
        thumbnailURL: URL? = nil,
        publishedAt: Date? = nil,
        durationISO8601: String? = nil,
        isEmbeddable: Bool = true
    ) {
        self.id = id
        self.title = title
        self.channelTitle = channelTitle
        self.channelId = channelId
        self.descriptionText = descriptionText
        self.thumbnailURL = thumbnailURL
        self.publishedAt = publishedAt
        self.durationISO8601 = durationISO8601
        self.isEmbeddable = isEmbeddable
    }
}

public enum ISO8601DurationFormatter {
    /// Parses YouTube ISO 8601 duration strings like "PT4M13S" or "PT1H02M05S".
    public static func format(_ iso: String) -> String? {
        guard iso.hasPrefix("PT") || iso.hasPrefix("P") else { return nil }
        var hours = 0
        var minutes = 0
        var seconds = 0

        let scanner = Scanner(string: iso)
        _ = scanner.scanUpToCharacters(from: .decimalDigits)

        var currentNumber = 0
        while !scanner.isAtEnd {
            if let num = scanner.scanInt() {
                currentNumber = num
            }
            if let unit = scanner.scanCharacter() {
                switch unit {
                case "H": hours = currentNumber
                case "M": minutes = currentNumber
                case "S": seconds = currentNumber
                default: break
                }
            } else {
                break
            }
        }

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }
}

/// Locally persisted watch history record for FaizDev Video.
@Model
public final class WatchedVideoRecord {
    @Attribute(.unique) public var videoId: String
    public var title: String
    public var thumbnailURLString: String?
    public var channelName: String
    public var lastWatchedAt: Date
    public var playbackPositionSeconds: Double

    public init(
        videoId: String,
        title: String,
        thumbnailURLString: String? = nil,
        channelName: String,
        lastWatchedAt: Date = .now,
        playbackPositionSeconds: Double = 0
    ) {
        self.videoId = videoId
        self.title = title
        self.thumbnailURLString = thumbnailURLString
        self.channelName = channelName
        self.lastWatchedAt = lastWatchedAt
        self.playbackPositionSeconds = playbackPositionSeconds
    }

    public func toVideoItem() -> YouTubeVideoItem {
        YouTubeVideoItem(
            id: videoId,
            title: title,
            channelTitle: channelName,
            thumbnailURL: thumbnailURLString.flatMap(URL.init(string:))
        )
    }
}

/// Locally persisted search query history entry.
@Model
public final class VideoSearchHistoryEntry {
    @Attribute(.unique) public var query: String
    public var searchedAt: Date

    public init(query: String, searchedAt: Date = .now) {
        self.query = query
        self.searchedAt = searchedAt
    }
}

/// Personal local playlist stored in SwiftData (distinct from official YouTube account playlists).
@Model
public final class SavedVideoPlaylist {
    @Attribute(.unique) public var id: UUID
    public var name: String
    public var createdAt: Date
    public var updatedAt: Date
    @Relationship(deleteRule: .cascade, inverse: \SavedPlaylistItem.playlist)
    public var items: [SavedPlaylistItem]

    public init(
        id: UUID = UUID(),
        name: String,
        createdAt: Date = .now,
        updatedAt: Date = .now,
        items: [SavedPlaylistItem] = []
    ) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.items = items
    }
}

@Model
public final class SavedPlaylistItem {
    @Attribute(.unique) public var id: UUID
    public var videoId: String
    public var title: String
    public var channelName: String
    public var thumbnailURLString: String?
    public var durationFormatted: String?
    public var addedAt: Date
    public var sortOrder: Int
    public var playlist: SavedVideoPlaylist?

    public init(
        id: UUID = UUID(),
        videoId: String,
        title: String,
        channelName: String,
        thumbnailURLString: String? = nil,
        durationFormatted: String? = nil,
        addedAt: Date = .now,
        sortOrder: Int = 0,
        playlist: SavedVideoPlaylist? = nil
    ) {
        self.id = id
        self.videoId = videoId
        self.title = title
        self.channelName = channelName
        self.thumbnailURLString = thumbnailURLString
        self.durationFormatted = durationFormatted
        self.addedAt = addedAt
        self.sortOrder = sortOrder
        self.playlist = playlist
    }

    public func toVideoItem() -> YouTubeVideoItem {
        YouTubeVideoItem(
            id: videoId,
            title: title,
            channelTitle: channelName,
            thumbnailURL: thumbnailURLString.flatMap(URL.init(string:))
        )
    }
}
