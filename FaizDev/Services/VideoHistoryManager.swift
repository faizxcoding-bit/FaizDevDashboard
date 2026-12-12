import Foundation
import SwiftData

/// Manages local watch history and search query history in SwiftData.
@MainActor
public final class VideoHistoryManager: ObservableObject {
    @Published public private(set) var watchHistory: [WatchedVideoRecord] = []
    @Published public private(set) var searchHistory: [VideoSearchHistoryEntry] = []

    private let modelContext: ModelContext

    public init(modelContext: ModelContext) {
        self.modelContext = modelContext
        reload()
    }

    public func reload() {
        let watchDescriptor = FetchDescriptor<WatchedVideoRecord>(
            sortBy: [SortDescriptor(\.lastWatchedAt, order: .reverse)]
        )
        watchHistory = (try? modelContext.fetch(watchDescriptor)) ?? []

        let searchDescriptor = FetchDescriptor<VideoSearchHistoryEntry>(
            sortBy: [SortDescriptor(\.searchedAt, order: .reverse)]
        )
        searchHistory = (try? modelContext.fetch(searchDescriptor)) ?? []
    }

    public func recordWatch(_ video: YouTubeVideoItem, playbackPositionSeconds: Double = 0) {
        if let existing = watchHistory.first(where: { $0.videoId == video.id }) {
            existing.title = video.title
            existing.channelName = video.channelTitle
            existing.thumbnailURLString = video.thumbnailURL?.absoluteString
            existing.lastWatchedAt = .now
            if playbackPositionSeconds > 0 {
                existing.playbackPositionSeconds = playbackPositionSeconds
            }
        } else {
            let record = WatchedVideoRecord(
                videoId: video.id,
                title: video.title,
                thumbnailURLString: video.thumbnailURL?.absoluteString,
                channelName: video.channelTitle,
                lastWatchedAt: .now,
                playbackPositionSeconds: playbackPositionSeconds
            )
            modelContext.insert(record)
        }
        try? modelContext.save()
        reload()
    }

    public func deleteWatchRecord(_ record: WatchedVideoRecord) {
        modelContext.delete(record)
        try? modelContext.save()
        reload()
    }

    public func clearWatchHistory() {
        for item in watchHistory {
            modelContext.delete(item)
        }
        try? modelContext.save()
        reload()
    }

    public func recordSearch(query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        if let existing = searchHistory.first(where: { $0.query.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            existing.searchedAt = .now
        } else {
            modelContext.insert(VideoSearchHistoryEntry(query: trimmed, searchedAt: .now))
        }
        try? modelContext.save()
        reload()
    }

    public func deleteSearchEntry(_ entry: VideoSearchHistoryEntry) {
        modelContext.delete(entry)
        try? modelContext.save()
        reload()
    }

    public func clearSearchHistory() {
        for item in searchHistory {
            modelContext.delete(item)
        }
        try? modelContext.save()
        reload()
    }
}
