import Foundation
import SwiftUI

public enum SpeedSourcePreference: String, Codable, CaseIterable, Identifiable, Sendable {
    case automatic
    case gps
    case obd2

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .automatic: return "Automatic"
        case .gps: return "GPS Speed"
        case .obd2: return "OBD-II Speed"
        }
    }
}

public enum ClockFormatPreference: String, Codable, CaseIterable, Identifiable, Sendable {
    case system
    case twelveHour
    case twentyFourHour

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .system: return "System Default"
        case .twelveHour: return "12-Hour"
        case .twentyFourHour: return "24-Hour"
        }
    }
}

public enum NeonIntensity: String, Codable, CaseIterable, Identifiable, Sendable {
    case subtle
    case balanced
    case vivid

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .subtle: return "Subtle"
        case .balanced: return "Balanced"
        case .vivid: return "Vivid"
        }
    }

    public var primaryOpacity: Double {
        switch self {
        case .subtle: return 0.22
        case .balanced: return 0.42
        case .vivid: return 0.68
        }
    }

    public var blurRadius: CGFloat {
        switch self {
        case .subtle: return 8
        case .balanced: return 14
        case .vivid: return 22
        }
    }
}

public enum DashboardLayoutPreference: String, Codable, CaseIterable, Identifiable, Sendable {
    case balanced
    case driverFocus

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .balanced: return "Balanced Cockpit"
        case .driverFocus: return "Driver Focus (Large Speed)"
        }
    }
}

public enum VideoDisplayPreference: String, Codable, CaseIterable, Identifiable, Sendable {
    case inline
    case landscapePreferred

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .inline: return "Inline Theater"
        case .landscapePreferred: return "Prefer Fullscreen / Landscape"
        }
    }
}

/// Persisted local preferences backed by App Group UserDefaults so app & widgets share settings seamlessly.
@MainActor
public final class UserPreferences: ObservableObject {
    public static let appGroupIdentifier = "group.com.faizdev.dashboard.shared"

    private enum Keys {
        static let speedUnit = "faizdev.pref.speedUnit"
        static let clockFormat = "faizdev.pref.clockFormat"
        static let speedSource = "faizdev.pref.speedSource"
        static let gpsAccuracyThresholdMeters = "faizdev.pref.gpsAccuracyThresholdMeters"
        static let automaticTripDetection = "faizdev.pref.automaticTripDetection"
        static let backgroundLocationEnabled = "faizdev.pref.backgroundLocationEnabled"
        static let weatherUseCurrentLocation = "faizdev.pref.weatherUseCurrentLocation"
        static let selectedWeatherLocationId = "faizdev.pref.selectedWeatherLocationId"
        static let preferredMediaService = "faizdev.pref.preferredMediaService"
        static let videoAutoplay = "faizdev.pref.videoAutoplay"
        static let videoDisplayPreference = "faizdev.pref.videoDisplayPreference"
        static let neonIntensity = "faizdev.pref.neonIntensity"
        static let dashboardLayout = "faizdev.pref.dashboardLayout"
        static let liveActivitiesEnabled = "faizdev.pref.liveActivitiesEnabled"
    }

    private let defaults: UserDefaults

    @Published public var speedUnit: SpeedUnit {
        didSet { defaults.set(speedUnit.rawValue, forKey: Keys.speedUnit) }
    }

    @Published public var clockFormat: ClockFormatPreference {
        didSet { defaults.set(clockFormat.rawValue, forKey: Keys.clockFormat) }
    }

    @Published public var speedSource: SpeedSourcePreference {
        didSet { defaults.set(speedSource.rawValue, forKey: Keys.speedSource) }
    }

    @Published public var gpsAccuracyThresholdMeters: Double {
        didSet { defaults.set(gpsAccuracyThresholdMeters, forKey: Keys.gpsAccuracyThresholdMeters) }
    }

    @Published public var automaticTripDetection: Bool {
        didSet { defaults.set(automaticTripDetection, forKey: Keys.automaticTripDetection) }
    }

    @Published public var backgroundLocationEnabled: Bool {
        didSet { defaults.set(backgroundLocationEnabled, forKey: Keys.backgroundLocationEnabled) }
    }

    @Published public var weatherUseCurrentLocation: Bool {
        didSet { defaults.set(weatherUseCurrentLocation, forKey: Keys.weatherUseCurrentLocation) }
    }

    @Published public var selectedWeatherLocationId: String? {
        didSet { defaults.set(selectedWeatherLocationId, forKey: Keys.selectedWeatherLocationId) }
    }

    @Published public var preferredMediaService: MediaServiceType {
        didSet { defaults.set(preferredMediaService.rawValue, forKey: Keys.preferredMediaService) }
    }

    @Published public var videoAutoplay: Bool {
        didSet { defaults.set(videoAutoplay, forKey: Keys.videoAutoplay) }
    }

    @Published public var videoDisplayPreference: VideoDisplayPreference {
        didSet { defaults.set(videoDisplayPreference.rawValue, forKey: Keys.videoDisplayPreference) }
    }

    @Published public var neonIntensity: NeonIntensity {
        didSet { defaults.set(neonIntensity.rawValue, forKey: Keys.neonIntensity) }
    }

    @Published public var dashboardLayout: DashboardLayoutPreference {
        didSet { defaults.set(dashboardLayout.rawValue, forKey: Keys.dashboardLayout) }
    }

    @Published public var liveActivitiesEnabled: Bool {
        didSet { defaults.set(liveActivitiesEnabled, forKey: Keys.liveActivitiesEnabled) }
    }

    public init(defaults: UserDefaults? = nil) {
        let resolvedDefaults = defaults ?? UserDefaults(suiteName: Self.appGroupIdentifier) ?? .standard
        self.defaults = resolvedDefaults

        self.speedUnit = SpeedUnit(rawValue: resolvedDefaults.string(forKey: Keys.speedUnit) ?? "") ?? .kmh
        self.clockFormat = ClockFormatPreference(rawValue: resolvedDefaults.string(forKey: Keys.clockFormat) ?? "") ?? .system
        self.speedSource = SpeedSourcePreference(rawValue: resolvedDefaults.string(forKey: Keys.speedSource) ?? "") ?? .automatic

        let storedAccuracy = resolvedDefaults.double(forKey: Keys.gpsAccuracyThresholdMeters)
        self.gpsAccuracyThresholdMeters = storedAccuracy > 0 ? storedAccuracy : 25.0

        self.automaticTripDetection = resolvedDefaults.object(forKey: Keys.automaticTripDetection) as? Bool ?? false
        self.backgroundLocationEnabled = resolvedDefaults.object(forKey: Keys.backgroundLocationEnabled) as? Bool ?? false
        self.weatherUseCurrentLocation = resolvedDefaults.object(forKey: Keys.weatherUseCurrentLocation) as? Bool ?? true
        self.selectedWeatherLocationId = resolvedDefaults.string(forKey: Keys.selectedWeatherLocationId)
        self.preferredMediaService = MediaServiceType(rawValue: resolvedDefaults.string(forKey: Keys.preferredMediaService) ?? "") ?? .spotify
        self.videoAutoplay = resolvedDefaults.object(forKey: Keys.videoAutoplay) as? Bool ?? false
        self.videoDisplayPreference = VideoDisplayPreference(rawValue: resolvedDefaults.string(forKey: Keys.videoDisplayPreference) ?? "") ?? .inline
        self.neonIntensity = NeonIntensity(rawValue: resolvedDefaults.string(forKey: Keys.neonIntensity) ?? "") ?? .balanced
        self.dashboardLayout = DashboardLayoutPreference(rawValue: resolvedDefaults.string(forKey: Keys.dashboardLayout) ?? "") ?? .balanced
        self.liveActivitiesEnabled = resolvedDefaults.object(forKey: Keys.liveActivitiesEnabled) as? Bool ?? true
    }

    public func resetVideoSettings() {
        videoAutoplay = false
        videoDisplayPreference = .inline
    }

    public func resetAllPreferences() {
        speedUnit = .kmh
        clockFormat = .system
        speedSource = .automatic
        gpsAccuracyThresholdMeters = 25.0
        automaticTripDetection = false
        backgroundLocationEnabled = false
        weatherUseCurrentLocation = true
        selectedWeatherLocationId = nil
        preferredMediaService = .spotify
        videoAutoplay = false
        videoDisplayPreference = .inline
        neonIntensity = .balanced
        dashboardLayout = .balanced
        liveActivitiesEnabled = true
    }
}
