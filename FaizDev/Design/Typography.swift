import SwiftUI

/// Typography scale tailored for automotive legibility, monospaced instrument readouts, and Dynamic Type support.
public enum CockpitTypography {
    public static let speedometerHero = Font.system(size: 76, weight: .bold, design: .rounded).monospacedDigit()
    public static let speedometerCompact = Font.system(size: 52, weight: .bold, design: .rounded).monospacedDigit()
    public static let clockHero = Font.system(size: 32, weight: .semibold, design: .rounded).monospacedDigit()
    public static let metricValue = Font.system(.title2, design: .rounded).weight(.semibold).monospacedDigit()
    public static let cardTitle = Font.system(.headline, design: .rounded).weight(.semibold)
    public static let sectionHeader = Font.system(.title3, design: .rounded).weight(.bold)
    public static let body = Font.system(.body, design: .default)
    public static let caption = Font.system(.caption, design: .rounded).weight(.medium)
    public static let microLabel = Font.system(.caption2, design: .rounded).weight(.semibold)
}
