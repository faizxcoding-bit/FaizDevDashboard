import Foundation
import SwiftData
import Combine
import CoreLocation

public enum AppTab: String, CaseIterable, Identifiable, Hashable {
    case home
    case drive
    case weather
    case media
    case video
    case settings

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .home: return "Home"
        case .drive: return "Drive"
        case .weather: return "Weather"
        case .media: return "Media"
        case .video: return "Video"
        case .settings: return "Settings"
        }
    }

    public var systemImage: String {
        switch self {
        case .home: return "gauge.with.dots.needle.67percent"
        case .drive: return "car.fill"
        case .weather: return "cloud.sun.fill"
        case .media: return "music.note.list"
        case .video: return "play.tv.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

/// Root dependency container & reactive bridge across all FaizDev Dashboard services.
@MainActor
public final class AppCoordinator: ObservableObject {
    public static let shared = AppCoordinator()

    @Published public var selectedTab: AppTab = .home
    @Published public var showCompassModal = false

    public let modelContainer: ModelContainer
    public let preferences: UserPreferences
    public let permissionManager: PermissionManager
    public let locationCoordinator: LocationCoordinator
    public let obd2Service: OBD2Service
    public let speedManager: SpeedManager
    public let liveActivityManager: LiveActivityManager
    public let tripManager: TripManager
    public let compassManager: CompassManager
    public let weatherManager: WeatherServiceManager
    public let mediaCoordinator: MediaCoordinator
    public let youtubeService: YouTubeService
    public let videoHistoryManager: VideoHistoryManager
    public let playlistManager: PlaylistManager

    private var cancellables = Set<AnyCancellable>()
    private var lastWidgetSync = Date.distantPast

    public init(inMemory: Bool = false) {
        let container: ModelContainer
        do {
            container = try PersistenceStore.makeContainer(inMemory: inMemory)
        } catch {
            fatalError("Failed to initialize SwiftData ModelContainer: \(error)")
        }
        self.modelContainer = container
        let context = container.mainContext

        let prefs = UserPreferences()
        let perms = PermissionManager()
        let location = LocationCoordinator(permissionManager: perms)
        let obd = OBD2Service(permissionManager: perms)
        let speed = SpeedManager(locationCoordinator: location, obd2Service: obd, preferences: prefs)
        let liveActivity = LiveActivityManager()
        let trip = TripManager(
            locationCoordinator: location,
            speedManager: speed,
            preferences: prefs,
            liveActivityManager: liveActivity,
            modelContext: context
        )
        let compass = CompassManager()
        let weather = WeatherServiceManager(locationCoordinator: location, preferences: prefs, modelContext: context)
        let media = MediaCoordinator()
        let youtube = YouTubeService()
        let videoHistory = VideoHistoryManager(modelContext: context)
        let playlists = PlaylistManager(modelContext: context)

        self.preferences = prefs
        self.permissionManager = perms
        self.locationCoordinator = location
        self.obd2Service = obd
        self.speedManager = speed
        self.liveActivityManager = liveActivity
        self.tripManager = trip
        self.compassManager = compass
        self.weatherManager = weather
        self.mediaCoordinator = media
        self.youtubeService = youtube
        self.videoHistoryManager = videoHistory
        self.playlistManager = playlists

        wireLocationCallbacks()
        wireWidgetSnapshots()
    }

    public func startActiveServices() {
        permissionManager.refreshNonAsyncPermissions()
        locationCoordinator.startUpdates()
        compassManager.startMotionUpdates()
        weatherManager.refreshWeather()
        mediaCoordinator.refreshCapabilities()
    }

    public func handleSceneDidEnterBackground() {
        compassManager.stopMotionUpdates()
        if tripManager.snapshot.state != .active || !preferences.backgroundLocationEnabled {
            locationCoordinator.stopUpdates()
        }
    }

    public func resetAllApplicationData() {
        tripManager.clearTripHistory()
        videoHistoryManager.clearWatchHistory()
        videoHistoryManager.clearSearchHistory()
        playlistManager.clearAllPlaylists()
        for loc in weatherManager.savedLocations {
            weatherManager.deleteSavedLocation(loc)
        }
        preferences.resetAllPreferences()
        WidgetSnapshotStore.clear()
    }

    private func wireLocationCallbacks() {
        locationCoordinator.onLocationSample = { [weak self] location in
            guard let self else { return }
            self.speedManager.recomputeSpeed()
            self.tripManager.processLocationSample(location)
            if case .idle = self.weatherManager.loadState {
                self.weatherManager.refreshWeather()
            } else if case .unavailable = self.weatherManager.loadState {
                self.weatherManager.refreshWeather()
            }
        }

        locationCoordinator.onHeadingSample = { [weak self] heading in
            guard let self else { return }
            let denied = self.locationCoordinator.authorizationStatus == .denied || self.locationCoordinator.authorizationStatus == .restricted
            self.compassManager.handleHeadingSample(heading, locationPermissionDenied: denied)
        }
    }

    private func wireWidgetSnapshots() {
        Publishers.CombineLatest(speedManager.$currentSpeedMPS, compassManager.$headingDegrees)
            .receive(on: RunLoop.main)
            .sink { [weak self] speedMPS, heading in
                guard let self else { return }
                let now = Date.now
                guard now.timeIntervalSince(self.lastWidgetSync) >= 4.0 else { return }
                self.lastWidgetSync = now

                var snapshot = WidgetSnapshotStore.load()
                snapshot.speedMetersPerSecond = speedMPS
                snapshot.speedSourceLabel = self.speedManager.activeSource.rawValue
                snapshot.speedTimestamp = self.speedManager.lastUpdatedAt
                snapshot.compassHeadingDegrees = heading
                snapshot.compassCardinal = self.compassManager.cardinalDirection
                WidgetSnapshotStore.save(snapshot)
            }
            .store(in: &cancellables)
    }
}
