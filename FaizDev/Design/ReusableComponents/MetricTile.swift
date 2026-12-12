import SwiftUI

/// Reusable metric tile for telemetry, weather metrics, and trip statistics.
public struct MetricTile: View {
    let title: String
    let value: String
    let systemImage: String
    let accentColor: Color

    public init(
        title: String,
        value: String,
        systemImage: String,
        accentColor: Color = ColorTokens.cyanNeon
    ) {
        self.title = title
        self.value = value
        self.systemImage = systemImage
        self.accentColor = accentColor
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: systemImage)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(accentColor)
                Text(title)
                    .font(CockpitTypography.caption)
                    .foregroundStyle(ColorTokens.subtleGrey)
                    .lineLimit(1)
            }
            Text(value)
                .font(CockpitTypography.metricValue)
                .foregroundStyle(ColorTokens.coolWhite)
                .minimumScaleFactor(0.75)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: MidnightTheme.cornerRadiusSmall, style: .continuous)
                .fill(ColorTokens.surfaceNavy.opacity(0.55))
        )
        .overlay(
            RoundedRectangle(cornerRadius: MidnightTheme.cornerRadiusSmall, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
}
