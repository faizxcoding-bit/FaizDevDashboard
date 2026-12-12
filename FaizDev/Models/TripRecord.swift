import Foundation
import SwiftData

/// Persisted completed or active trip record stored locally in SwiftData.
@Model
public final class TripRecord {
    @Attribute(.unique) public var id: UUID
    public var startDate: Date
    public var endDate: Date?
    public var distanceMeters: Double
    public var durationSeconds: TimeInterval
    public var averageSpeedMPS: Double
    public var maxSpeedMPS: Double
    public var trackingMode: String
    public var isCompleted: Bool

    public init(
        id: UUID = UUID(),
        startDate: Date = .now,
        endDate: Date? = nil,
        distanceMeters: Double = 0,
        durationSeconds: TimeInterval = 0,
        averageSpeedMPS: Double = 0,
        maxSpeedMPS: Double = 0,
        trackingMode: String = "Manual",
        isCompleted: Bool = false
    ) {
        self.id = id
        self.startDate = startDate
        self.endDate = endDate
        self.distanceMeters = distanceMeters
        self.durationSeconds = durationSeconds
        self.averageSpeedMPS = averageSpeedMPS
        self.maxSpeedMPS = maxSpeedMPS
        self.trackingMode = trackingMode
        self.isCompleted = isCompleted
    }
}

public enum TripTrackingState: String, Codable, Sendable {
    case idle
    case active
    case paused
}

/// Live in-memory snapshot for the active trip before or during persistence.
public struct ActiveTripSnapshot: Equatable, Sendable {
    public var tripId: UUID
    public var state: TripTrackingState
    public var startDate: Date
    public var distanceMeters: Double
    public var durationSeconds: TimeInterval
    public var averageSpeedMPS: Double
    public var maxSpeedMPS: Double
    public var isAutomatic: Bool

    public init(
        tripId: UUID = UUID(),
        state: TripTrackingState = .idle,
        startDate: Date = .now,
        distanceMeters: Double = 0,
        durationSeconds: TimeInterval = 0,
        averageSpeedMPS: Double = 0,
        maxSpeedMPS: Double = 0,
        isAutomatic: Bool = false
    ) {
        self.tripId = tripId
        self.state = state
        self.startDate = startDate
        self.distanceMeters = distanceMeters
        self.durationSeconds = durationSeconds
        self.averageSpeedMPS = averageSpeedMPS
        self.maxSpeedMPS = maxSpeedMPS
        self.isAutomatic = isAutomatic
    }
}
