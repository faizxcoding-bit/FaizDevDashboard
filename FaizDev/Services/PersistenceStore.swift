import Foundation
import SwiftData

/// Shared widget snapshot persisted to App Group UserDefaults so WidgetKit never fabricates stale readings.
public struct WidgetDashboardSnapshot: Codable, Equatable, Sendable {
    public var speedMetersPerSecond: Double?
    public var speedSourceLabel: String?
    public var speedTimestamp: Date?
    public var compassHeadingDegrees: Double?
    public var compassCardinal: String?
    public var weatherTempCelsius: Double?
    public var weatherCondition: String?
    public var weatherSymbolName: String?
    public var weatherLocationName: String?
    public var weatherTimestamp: Date?
    public var activeTripDistanceMeters: Double
    public var activeTripDurationSeconds: TimeInterval
    public var activeTripState: String

    public init(
        speedMetersPerSecond: Double? = nil,
        speedSourceLabel: String? = nil,
        speedTimestamp: Date? = nil,
        compassHeadingDegrees: Double? = nil,
        compassCardinal: String? = nil,
        weatherTempCelsius: Double? = nil,
        weatherCondition: String? = nil,
        weatherSymbolName: String? = nil,
        weatherLocationName: String? = nil,
        weatherTimestamp: Date? = nil,
        activeTripDistanceMeters: Double = 0,
        activeTripDurationSeconds: TimeInterval = 0,
        activeTripState: String = "idle"
    ) {
        self.speedMetersPerSecond = speedMetersPerSecond
        self.speedSourceLabel = speedSourceLabel
        self.speedTimestamp = speedTimestamp
        self.compassHeadingDegrees = compassHeadingDegrees
        self.compassCardinal = compassCardinal
        self.weatherTempCelsius = weatherTempCelsius
        self.weatherCondition = weatherCondition
        self.weatherSymbolName = weatherSymbolName
        self.weatherLocationName = weatherLocationName
        self.weatherTimestamp = weatherTimestamp
        self.activeTripDistanceMeters = activeTripDistanceMeters
        self.activeTripDurationSeconds = activeTripDurationSeconds
        self.activeTripState = activeTripState
    }

    public func isSpeedFresh(referenceDate: Date = .now, maxAge: TimeInterval = 15) -> Bool {
        guard let speedTimestamp else { return false }
        return referenceDate.timeIntervalSince(speedTimestamp) <= maxAge
    }
}

public enum WidgetSnapshotStore {
    private static let key = "faizdev.widget.snapshot.v1"

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: UserPreferences.appGroupIdentifier) ?? .standard
    }

    public static func load() -> WidgetDashboardSnapshot {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode(WidgetDashboardSnapshot.self, from: data) else {
            return WidgetDashboardSnapshot()
        }
        return decoded
    }

    public static func save(_ snapshot: WidgetDashboardSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: key)
    }

    public static func clear() {
        defaults.removeObject(forKey: key)
    }
}

/// Manages the local SwiftData ModelContainer across all app features.
public enum PersistenceStore {
    public static let schema = Schema([
        TripRecord.self,
        SavedWeatherLocation.self,
        WatchedVideoRecord.self,
        VideoSearchHistoryEntry.self,
        SavedVideoPlaylist.self,
        SavedPlaylistItem.self
    ])

    public static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        if inMemory {
            let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            return try ModelContainer(for: schema, configurations: [config])
        }

        if let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: UserPreferences.appGroupIdentifier) {
            let storeURL = groupURL.appendingPathComponent("FaizDevDashboard.store")
            let config = ModelConfiguration(schema: schema, url: storeURL)
            return try ModelContainer(for: schema, configurations: [config])
        }

        // Graceful fallback to standard app container if App Group entitlement is not yet signed in personal builds
        let fallbackConfig = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        return try ModelContainer(for: schema, configurations: [fallbackConfig])
    }
}
