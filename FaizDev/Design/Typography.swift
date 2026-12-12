import SwiftUI

/// High-contrast automotive SF Pro typography scale with monospaced numeric telemetry.
public enum CockpitTypography {
    public static let speedometerHero = Font.system(size: 72, weight: .bold, design: .rounded).monospacedDigit()
    public static let speedometerCompact = Font.system(size: 50, weight: .bold, design: .rounded).monospacedDigit()
    public static let weatherTempHero = Font.system(size: 54, weight: .bold, design: .rounded).monospacedDigit()
    public static let clockHero = Font.system(size: 30, weight: .bold, design: .rounded).monospacedDigit()
    public static let metricValue = Font.system(.title2, design: .rounded).weight(.bold).monospacedDigit()
    public static let cardTitle = Font.system(.headline, design: .rounded).weight(.semibold)
    public static let sectionHeader = Font.system(.title3, design: .rounded).weight(.bold)
    public static let body = Font.system(.body, design: .default)
    public static let caption = Font.system(.caption, design: .rounded).weight(.medium)
    public static let microLabel = Font.system(.caption2, design: .rounded).weight(.semibold)
}
