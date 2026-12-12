import Foundation
import CoreLocation
import SwiftData
import Combine

/// Pure trip telemetry accumulator (unit-tested independently of CoreLocation/SwiftData).
public struct TripAccumulator {
    public private(set) var distanceMeters: Double = 0
    public private(set) var maxSpeedMPS: Double = 0
    private var accumulatedActiveDuration: TimeInterval = 0
    private var activeSegmentStartDate: Date?
    private var lastValidLocation: CLLocation?

    public init() {}

    public mutating func start(at date: Date) {
        distanceMeters = 0
        maxSpeedMPS = 0
        accumulatedActiveDuration = 0
        activeSegmentStartDate = date
        lastValidLocation = nil
    }

    public mutating func pause(at date: Date) {
        if let start = activeSegmentStartDate {
            accumulatedActiveDuration += max(0, date.timeIntervalSince(start))
            activeSegmentStartDate = nil
        }
        lastValidLocation = nil
    }

    public mutating func resume(at date: Date) {
        if activeSegmentStartDate == nil {
            activeSegmentStartDate = date
        }
        lastValidLocation = nil
    }

    public mutating func recordLocation(
        _ location: CLLocation,
        validatedSpeedMPS: Double?,
        accuracyThresholdMeters: Double
    ) {
        guard activeSegmentStartDate != nil else { return }
        guard location.horizontalAccuracy >= 0,
              location.horizontalAccuracy <= accuracyThresholdMeters else {
            return
        }

        if let previous = lastValidLocation {
            let delta = location.distance(from: previous)
            // Ignore implausible GPS jumps (> 120 m/s) or sub-meter noise
            let dt = max(0.5, location.timestamp.timeIntervalSince(previous.timestamp))
            if delta >= 1.5 && (delta / dt) <= 120.0 {
                distanceMeters += delta
            }
        }
        lastValidLocation = location

        if let validatedSpeedMPS, validatedSpeedMPS > maxSpeedMPS {
            maxSpeedMPS = validatedSpeedMPS
        }
    }

    public func currentDuration(at date: Date) -> TimeInterval {
        let running = activeSegmentStartDate.map { max(0, date.timeIntervalSince($0)) } ?? 0
        return accumulatedActiveDuration + running
    }

    public func averageSpeedMPS(at date: Date) -> Double {
        let duration = currentDuration(at: date)
        guard duration > 0 else { return 0 }
        return distanceMeters / duration
    }
}

/// Manages manual and automatic trips, real GPS distance accumulation, SwiftData persistence, and Live Activities.
@MainActor
public final class TripManager: ObservableObject {
    @Published public private(set) var snapshot: ActiveTripSnapshot = ActiveTripSnapshot()
    @Published public private(set) var tripHistory: [TripRecord] = []

    private let locationCoordinator: LocationCoordinator
    private let speedManager: SpeedManager
    private let preferences: UserPreferences
    private let liveActivityManager: LiveActivityManager
    private let modelContext: ModelContext

    private var accumulator = TripAccumulator()
    private var tickerTask: Task<Void, Never>?
    private var sustainedMovementStart: Date?
    private var stationaryStart: Date?

    private let autoStartSpeedThresholdMPS: Double = 3.5  // ~12.6 km/h
    private let autoStartHoldSeconds: TimeInterval = 8.0
    private let autoEndStationarySeconds: TimeInterval = 180.0

    public init(
        locationCoordinator: LocationCoordinator,
        speedManager: SpeedManager,
        preferences: UserPreferences,
        liveActivityManager: LiveActivityManager,
        modelContext: ModelContext
    ) {
        self.locationCoordinator = locationCoordinator
        self.speedManager = speedManager
        self.preferences = preferences
        self.liveActivityManager = liveActivityManager
        self.modelContext = modelContext

        loadHistory()
    }

    deinit {
        tickerTask?.cancel()
    }

    public func loadHistory() {
        let descriptor = FetchDescriptor<TripRecord>(
            sortBy: [SortDescriptor(\.startDate, order: .reverse)]
        )
        tripHistory = (try? modelContext.fetch(descriptor)) ?? []
    }

    public func startManualTrip() {
        startTrip(isAutomatic: false)
    }

    public func pauseTrip() {
        guard snapshot.state == .active else { return }
        let now = Date.now
        accumulator.pause(at: now)
        snapshot.state = .paused
        refreshSnapshotMetrics(at: now)
        updateLiveActivity()
    }

    public func resumeTrip() {
        guard snapshot.state == .paused else { return }
        let now = Date.now
        accumulator.resume(at: now)
        snapshot.state = .active
        refreshSnapshotMetrics(at: now)
        updateLiveActivity()
    }

    public func endTrip() {
        guard snapshot.state != .idle else { return }
        let now = Date.now
        accumulator.pause(at: now)
        refreshSnapshotMetrics(at: now)

        let record = TripRecord(
            id: snapshot.tripId,
            startDate: snapshot.startDate,
            endDate: now,
            distanceMeters: snapshot.distanceMeters,
            durationSeconds: snapshot.durationSeconds,
            averageSpeedMPS: snapshot.averageSpeedMPS,
            maxSpeedMPS: snapshot.maxSpeedMPS,
            trackingMode: snapshot.isAutomatic ? "Automatic" : "Manual",
            isCompleted: true
        )
        modelContext.insert(record)
        try? modelContext.save()
        loadHistory()

        tickerTask?.cancel()
        tickerTask = nil
        sustainedMovementStart = nil
        stationaryStart = nil
        snapshot = ActiveTripSnapshot()
        locationCoordinator.configureBackgroundTracking(enabled: false)
        Task { await liveActivityManager.endTripActivity() }
        persistWidgetSnapshot()
    }

    public func deleteTrip(_ record: TripRecord) {
        modelContext.delete(record)
        try? modelContext.save()
        loadHistory()
    }

    public func clearTripHistory() {
        for item in tripHistory {
            modelContext.delete(item)
        }
        try? modelContext.save()
        loadHistory()
    }

    public func processLocationSample(_ location: CLLocation) {
        let now = Date.now
        let validatedSpeed = speedManager.currentSpeedMPS

        if snapshot.state == .idle && preferences.automaticTripDetection {
            evaluateAutomaticStart(speedMPS: validatedSpeed, now: now)
        } else if snapshot.state == .active {
            accumulator.recordLocation(
                location,
                validatedSpeedMPS: validatedSpeed,
                accuracyThresholdMeters: preferences.gpsAccuracyThresholdMeters
            )
            refreshSnapshotMetrics(at: now)
            if snapshot.isAutomatic {
                evaluateAutomaticStop(speedMPS: validatedSpeed, now: now)
            }
        }
    }

    private func startTrip(isAutomatic: Bool) {
        let now = Date.now
        accumulator.start(at: now)
        snapshot = ActiveTripSnapshot(
            tripId: UUID(),
            state: .active,
            startDate: now,
            distanceMeters: 0,
            durationSeconds: 0,
            averageSpeedMPS: 0,
            maxSpeedMPS: 0,
            isAutomatic: isAutomatic
        )
        sustainedMovementStart = nil
        stationaryStart = nil

        locationCoordinator.startUpdates()
        if preferences.backgroundLocationEnabled {
            locationCoordinator.configureBackgroundTracking(enabled: true)
        }
        startTicker()

        if preferences.liveActivitiesEnabled {
            Task {
                await liveActivityManager.startTripActivity(
                    tripId: snapshot.tripId.uuidString,
                    startDate: now,
                    speedUnit: preferences.speedUnit
                )
            }
        }
        persistWidgetSnapshot()
    }

    private func startTicker() {
        tickerTask?.cancel()
        tickerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, let self else { break }
                if self.snapshot.state == .active {
                    self.refreshSnapshotMetrics(at: .now)
                    if Int(self.snapshot.durationSeconds) % 5 == 0 {
                        self.updateLiveActivity()
                        self.persistWidgetSnapshot()
                    }
                }
            }
        }
    }

    private func refreshSnapshotMetrics(at date: Date) {
        snapshot.distanceMeters = accumulator.distanceMeters
        snapshot.durationSeconds = accumulator.currentDuration(at: date)
        snapshot.averageSpeedMPS = accumulator.averageSpeedMPS(at: date)
        snapshot.maxSpeedMPS = accumulator.maxSpeedMPS
    }

    private func evaluateAutomaticStart(speedMPS: Double?, now: Date) {
        guard let speedMPS, speedMPS >= autoStartSpeedThresholdMPS else {
            sustainedMovementStart = nil
            return
        }
        if let start = sustainedMovementStart {
            if now.timeIntervalSince(start) >= autoStartHoldSeconds {
                startTrip(isAutomatic: true)
            }
        } else {
            sustainedMovementStart = now
        }
    }

    private func evaluateAutomaticStop(speedMPS: Double?, now: Date) {
        if let speedMPS, speedMPS < 0.5 {
            if let stationary = stationaryStart {
                if now.timeIntervalSince(stationary) >= autoEndStationarySeconds {
                    endTrip()
                }
            } else {
                stationaryStart = now
            }
        } else {
            stationaryStart = nil
        }
    }

    private func updateLiveActivity() {
        guard preferences.liveActivitiesEnabled else { return }
        let currentSnapshot = snapshot
        let unit = preferences.speedUnit
        Task {
            await liveActivityManager.updateTripActivity(snapshot: currentSnapshot, speedUnit: unit)
        }
    }

    private func persistWidgetSnapshot() {
        var widget = WidgetSnapshotStore.load()
        widget.activeTripDistanceMeters = snapshot.distanceMeters
        widget.activeTripDurationSeconds = snapshot.durationSeconds
        widget.activeTripState = snapshot.state.rawValue
        WidgetSnapshotStore.save(widget)
    }
}
