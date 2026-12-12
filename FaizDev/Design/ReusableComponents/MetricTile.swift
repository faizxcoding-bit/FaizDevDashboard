import SwiftUI

/// Secondary-glass telemetry metric tile with crisp Midnight Neon accents.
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
                    .foregroundStyle(ColorTokens.secondaryText)
                    .lineLimit(1)
            }
            Text(value)
                .font(CockpitTypography.metricValue)
                .foregroundStyle(ColorTokens.iceWhite)
                .minimumScaleFactor(0.72)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: MidnightTheme.cornerRadiusSmall, style: .continuous)
                .fill(ColorTokens.glassSecondaryFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: MidnightTheme.cornerRadiusSmall, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [ColorTokens.iceWhite.opacity(0.12), ColorTokens.electricBlue.opacity(0.22)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.9
                )
        )
    }
}
