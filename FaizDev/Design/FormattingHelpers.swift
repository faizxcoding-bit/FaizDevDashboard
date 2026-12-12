import Foundation

public enum CockpitFormatter {
    public static func formatDuration(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }

    public static func formatDistance(meters: Double, unit: SpeedUnit) -> String {
        let value = unit.convertDistance(meters: meters)
        return String(format: "%.2f %@", value, unit.distanceUnitLabel)
    }

    public static func formatSpeed(metersPerSecond: Double?, unit: SpeedUnit) -> String {
        guard let metersPerSecond else { return "--" }
        let value = unit.convert(metersPerSecond: metersPerSecond)
        return String(format: "%.0f", value)
    }

    public static func formatTemperature(celsius: Double) -> String {
        let measurement = Measurement(value: celsius, unit: UnitTemperature.celsius)
        let formatter = MeasurementFormatter()
        formatter.unitOptions = .providedUnit
        formatter.numberFormatter.maximumFractionDigits = 0
        // Respect locale unit automatically when converting
        let localized = measurement.converted(to: Locale.current.measurementSystem == .us ? .fahrenheit : .celsius)
        return formatter.string(from: localized)
    }

    public static func formatWindSpeed(metersPerSecond: Double, unit: SpeedUnit) -> String {
        let value = unit.convert(metersPerSecond: metersPerSecond)
        return String(format: "%.0f %@", value, unit.displayTitle)
    }

    public static func formatRelativeUpdate(_ date: Date?) -> String {
        guard let date else { return "No fix" }
        let seconds = Int(Date.now.timeIntervalSince(date))
        if seconds < 3 { return "Live" }
        if seconds < 60 { return "\(seconds)s ago" }
        return "\(seconds / 60)m ago"
    }
}
