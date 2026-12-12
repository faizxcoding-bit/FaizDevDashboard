import Foundation

/// Supported vehicle speed display and conversion units.
public enum SpeedUnit: String, Codable, CaseIterable, Identifiable, Sendable {
    case kmh
    case mph

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .kmh: return "km/h"
        case .mph: return "mph"
        }
    }

    public var distanceUnitLabel: String {
        switch self {
        case .kmh: return "km"
        case .mph: return "mi"
        }
    }

    /// Converts meters per second (m/s) into the selected speed unit.
    public func convert(metersPerSecond: Double) -> Double {
        let clamped = max(0, metersPerSecond)
        switch self {
        case .kmh: return clamped * 3.6
        case .mph: return clamped * 2.2369362920544
        }
    }

    /// Converts kilometers per hour (e.g., OBD-II PID 010D) into meters per second.
    public static func metersPerSecond(fromKilometersPerHour kmh: Double) -> Double {
        max(0, kmh) / 3.6
    }

    /// Converts meters into the unit's corresponding distance unit (km or miles).
    public func convertDistance(meters: Double) -> Double {
        let clamped = max(0, meters)
        switch self {
        case .kmh: return clamped / 1000.0
        case .mph: return clamped / 1609.344
        }
    }
}
