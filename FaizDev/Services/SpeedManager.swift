import Foundation
import CoreLocation
import Combine

public enum ActiveSpeedSource: String, Equatable, Sendable {
    case gps = "GPS"
    case obd2 = "OBD-II"
    case unavailable = "Unavailable"
}

public struct SpeedReadingValidation: Equatable, Sendable {
    public let speedMPS: Double?
    public let isReliable: Bool
    public let warningMessage: String?

    public init(speedMPS: Double?, isReliable: Bool, warningMessage: String?) {
        self.speedMPS = speedMPS
        self.isReliable = isReliable
        self.warningMessage = warningMessage
    }
}

/// Pure validation logic for GPS speed readings (unit-tested independently of CoreLocation hardware).
public enum SpeedValidator {
    public static func validateGPS(
        speedMPS: Double,
        horizontalAccuracyMeters: Double,
        timestamp: Date,
        now: Date = .now,
        maxAccuracyMeters: Double = 25.0,
        maxAgeSeconds: TimeInterval = 10.0
    ) -> SpeedReadingValidation {
        if now.timeIntervalSince(timestamp) > maxAgeSeconds {
            return SpeedReadingValidation(speedMPS: nil, isReliable: false, warningMessage: "Stale GPS reading")
        }
        if horizontalAccuracyMeters < 0 {
            return SpeedReadingValidation(speedMPS: nil, isReliable: false, warningMessage: "No GPS horizontal fix")
        }
        if horizontalAccuracyMeters > maxAccuracyMeters {
            return SpeedReadingValidation(
                speedMPS: nil,
                isReliable: false,
                warningMessage: String(format: "Low GPS accuracy (±%.0fm > %.0fm)", horizontalAccuracyMeters, maxAccuracyMeters)
            )
        }
        if speedMPS < 0 || speedMPS.isNaN || speedMPS.isInfinite {
            return SpeedReadingValidation(speedMPS: nil, isReliable: false, warningMessage: "Invalid GPS speed value")
        }
        // Filter stationary GPS jitter below 0.35 m/s (~1.2 km/h)
        let sanitized = speedMPS < 0.35 ? 0.0 : speedMPS
        return SpeedReadingValidation(speedMPS: sanitized, isReliable: true, warningMessage: nil)
    }
}

/// Coordinates GPS and OBD-II speed inputs according to user preference without ever fabricating readings.
@MainActor
public final class SpeedManager: ObservableObject {
    @Published public private(set) var currentSpeedMPS: Double?
    @Published public private(set) var activeSource: ActiveSpeedSource = .unavailable
    @Published public private(set) var accuracyWarning: String?
    @Published public private(set) var lastUpdatedAt: Date?
    @Published public private(set) var isStale: Bool = false

    private let locationCoordinator: LocationCoordinator
    private let obd2Service: OBD2Service
    private let preferences: UserPreferences
    private var cancellables = Set<AnyCancellable>()
    private var stalenessTask: Task<Void, Never>?

    public let maxGPSSampleAgeSeconds: TimeInterval = 10.0

    public init(
        locationCoordinator: LocationCoordinator,
        obd2Service: OBD2Service,
        preferences: UserPreferences
    ) {
        self.locationCoordinator = locationCoordinator
        self.obd2Service = obd2Service
        self.preferences = preferences

        bindInputs()
        startStalenessMonitor()
    }

    deinit {
        stalenessTask?.cancel()
    }

    public func displayedSpeedValue(unit: SpeedUnit) -> Double? {
        guard let currentSpeedMPS, !isStale else { return nil }
        return unit.convert(metersPerSecond: currentSpeedMPS)
    }

    private func bindInputs() {
        Publishers.CombineLatest4(
            locationCoordinator.$latestLocation,
            obd2Service.$latestSpeedMPS,
            obd2Service.$connectionState,
            preferences.$speedSource
        )
        .receive(on: RunLoop.main)
        .sink { [weak self] _, _, _, _ in
            self?.recomputeSpeed()
        }
        .store(in: &cancellables)

        preferences.$gpsAccuracyThresholdMeters
            .receive(on: RunLoop.main)
            .sink { [weak self] threshold in
                self?.locationCoordinator.updateAccuracyThreshold(threshold)
                self?.recomputeSpeed()
            }
            .store(in: &cancellables)
    }

    private func startStalenessMonitor() {
        stalenessTask?.cancel()
        stalenessTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2))
                guard !Task.isCancelled else { break }
                self?.recomputeSpeed()
            }
        }
    }

    public func recomputeSpeed(now: Date = .now) {
        switch preferences.speedSource {
        case .obd2:
            if applyOBD2IfAvailable(now: now) { return }
            clearReading(warning: obd2Service.connectionState.isConnected ? "Waiting for valid PID 010D response" : "OBD-II adapter not connected")
        case .gps:
            if applyGPSIfAvailable(now: now) { return }
        case .automatic:
            if applyOBD2IfAvailable(now: now) { return }
            if applyGPSIfAvailable(now: now) { return }
        }
    }

    private func applyOBD2IfAvailable(now: Date) -> Bool {
        guard obd2Service.connectionState.isConnected,
              let obdSpeed = obd2Service.latestSpeedMPS,
              obd2Service.isReadingFresh(now: now) else {
            return false
        }
        currentSpeedMPS = obdSpeed
        activeSource = .obd2
        accuracyWarning = nil
        lastUpdatedAt = obd2Service.lastValidReadingAt ?? now
        isStale = false
        return true
    }

    private func applyGPSIfAvailable(now: Date) -> Bool {
        guard let location = locationCoordinator.latestLocation else {
            clearReading(warning: locationCoordinator.signalStatus == .permissionDenied ? "Location permission denied" : nil)
            return false
        }

        let validation = SpeedValidator.validateGPS(
            speedMPS: location.speed,
            horizontalAccuracyMeters: location.horizontalAccuracy,
            timestamp: location.timestamp,
            now: now,
            maxAccuracyMeters: preferences.gpsAccuracyThresholdMeters,
            maxAgeSeconds: maxGPSSampleAgeSeconds
        )

        if validation.isReliable, let speedMPS = validation.speedMPS {
            currentSpeedMPS = speedMPS
            activeSource = .gps
            accuracyWarning = nil
            lastUpdatedAt = location.timestamp
            isStale = false
            return true
        } else {
            clearReading(warning: validation.warningMessage)
            return false
        }
    }

    private func clearReading(warning: String?) {
        currentSpeedMPS = nil
        activeSource = .unavailable
        accuracyWarning = warning
        if let lastUpdatedAt, Date.now.timeIntervalSince(lastUpdatedAt) > maxGPSSampleAgeSeconds {
            isStale = true
        }
    }
}
