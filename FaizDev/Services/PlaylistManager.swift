import Foundation
import SwiftData

/// Manages personal local playlists inside FaizDev Video (distinct from official YouTube account playlists).
@MainActor
public final class PlaylistManager: ObservableObject {
    @Published public private(set) var playlists: [SavedVideoPlaylist] = []

    private let modelContext: ModelContext

    public init(modelContext: ModelContext) {
        self.modelContext = modelContext
        reload()
    }

    public func reload() {
        let descriptor = FetchDescriptor<SavedVideoPlaylist>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        playlists = (try? modelContext.fetch(descriptor)) ?? []
    }

    @discardableResult
    public func createPlaylist(name: String) -> SavedVideoPlaylist? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let playlist = SavedVideoPlaylist(name: trimmed)
        modelContext.insert(playlist)
        try? modelContext.save()
        reload()
        return playlist
    }

    public func renamePlaylist(_ playlist: SavedVideoPlaylist, newName: String) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        playlist.name = trimmed
        playlist.updatedAt = .now
        try? modelContext.save()
        reload()
    }

    public func deletePlaylist(_ playlist: SavedVideoPlaylist) {
        modelContext.delete(playlist)
        try? modelContext.save()
        reload()
    }

    public func addVideo(_ video: YouTubeVideoItem, to playlist: SavedVideoPlaylist) {
        if playlist.items.contains(where: { $0.videoId == video.id }) {
            return
        }
        let nextOrder = (playlist.items.map(\.sortOrder).max() ?? -1) + 1
        let item = SavedPlaylistItem(
            videoId: video.id,
            title: video.title,
            channelName: video.channelTitle,
            thumbnailURLString: video.thumbnailURL?.absoluteString,
            durationFormatted: video.durationFormatted,
            sortOrder: nextOrder,
            playlist: playlist
        )
        playlist.items.append(item)
        playlist.updatedAt = .now
        modelContext.insert(item)
        try? modelContext.save()
        reload()
    }

    public func removeItem(_ item: SavedPlaylistItem, from playlist: SavedVideoPlaylist) {
        playlist.items.removeAll { $0.id == item.id }
        playlist.updatedAt = .now
        modelContext.delete(item)
        try? modelContext.save()
        reload()
    }

    public func clearAllPlaylists() {
        for playlist in playlists {
            modelContext.delete(playlist)
        }
        try? modelContext.save()
        reload()
    }
}
