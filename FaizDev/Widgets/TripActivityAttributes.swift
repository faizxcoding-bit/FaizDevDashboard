import Foundation
import ActivityKit

/// Shared ActivityKit attributes for active trip Live Activities (used by FaizDev app & FaizDevWidgets).
public struct TripActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var distanceMeters: Double
        public var durationSeconds: TimeInterval
        public var averageSpeedMPS: Double
        public var statusLabel: String
        public var speedUnitRaw: String

        public init(
            distanceMeters: Double,
            durationSeconds: TimeInterval,
            averageSpeedMPS: Double,
            statusLabel: String,
            speedUnitRaw: String
        ) {
            self.distanceMeters = distanceMeters
            self.durationSeconds = durationSeconds
            self.averageSpeedMPS = averageSpeedMPS
            self.statusLabel = statusLabel
            self.speedUnitRaw = speedUnitRaw
        }
    }

    public var tripId: String
    public var startDate: Date

    public init(tripId: String, startDate: Date) {
        self.tripId = tripId
        self.startDate = startDate
    }
}
