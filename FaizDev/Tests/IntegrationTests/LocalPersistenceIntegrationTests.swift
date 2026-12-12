import XCTest
import SwiftData
@testable import FaizDev

@MainActor
final class LocalPersistenceIntegrationTests: XCTestCase {
    func testSwiftDataPersistenceForTripsHistoryAndPlaylists() throws {
        let container = try PersistenceStore.makeContainer(inMemory: true)
        let context = container.mainContext

        // 1. Trip persistence
        let trip = TripRecord(
            distanceMeters: 4200,
            durationSeconds: 300,
            averageSpeedMPS: 14,
            maxSpeedMPS: 22,
            trackingMode: "Manual",
            isCompleted: true
        )
        context.insert(trip)

        // 2. Video watch & search history
        let historyManager = VideoHistoryManager(modelContext: context)
        let video = YouTubeVideoItem(id: "abc123", title: "Midnight Drive", channelTitle: "FaizDev")
        historyManager.recordWatch(video)
        historyManager.recordSearch(query: "Porsche cockpit")
        XCTAssertEqual(historyManager.watchHistory.count, 1)
        XCTAssertEqual(historyManager.searchHistory.count, 1)

        // 3. Personal local playlists
        let playlistManager = PlaylistManager(modelContext: context)
        let playlist = try XCTUnwrap(playlistManager.createPlaylist(name: "Night Cruising"))
        playlistManager.addVideo(video, to: playlist)
        XCTAssertEqual(playlistManager.playlists.first?.items.count, 1)

        playlistManager.renamePlaylist(playlist, newName: "Highway Mix")
        XCTAssertEqual(playlistManager.playlists.first?.name, "Highway Mix")

        // 4. Saved weather location
        let weatherLoc = SavedWeatherLocation(name: "Tokyo", subtitle: "Japan", latitude: 35.6762, longitude: 139.6503)
        context.insert(weatherLoc)
        try context.save()

        let fetchedTrips = try context.fetch(FetchDescriptor<TripRecord>())
        XCTAssertEqual(fetchedTrips.count, 1)
        let fetchedLocations = try context.fetch(FetchDescriptor<SavedWeatherLocation>())
        XCTAssertEqual(fetchedLocations.count, 1)
    }
}
