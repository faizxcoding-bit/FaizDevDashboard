import SwiftUI

/// Midnight Neon Glass Weather summary card; tapping opens the full Weather tab.
public struct WeatherSummaryCardView: View {
    @ObservedObject var weatherManager: WeatherServiceManager
    @ObservedObject var preferences: UserPreferences
    let compact: Bool
    let onTap: () -> Void

    public init(
        weatherManager: WeatherServiceManager,
        preferences: UserPreferences,
        compact: Bool = false,
        onTap: @escaping () -> Void
    ) {
        self.weatherManager = weatherManager
        self.preferences = preferences
        self.compact = compact
        self.onTap = onTap
    }

    public var body: some View {
        Button(action: onTap) {
            GlassCard(level: .primary, cornerRadius: compact ? 18 : MidnightTheme.cornerRadiusLarge, padding: compact ? 11 : 14) {
                switch weatherManager.loadState {
                case .loaded(let bundle):
                    VStack(alignment: .leading, spacing: compact ? 5 : 10) {
                        HStack {
                            Label(bundle.location.name, systemImage: bundle.location.isCurrentLocation ? "location.fill" : "mappin.and.ellipse")
                                .font(CockpitTypography.microLabel)
                                .foregroundStyle(ColorTokens.cyanNeon)
                                .lineLimit(1)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(ColorTokens.secondaryText)
                        }

                        HStack(spacing: 8) {
                            Image(systemName: bundle.current.symbolName)
                                .font(.system(size: compact ? 24 : 30))
                                .symbolRenderingMode(.multicolor)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(CockpitFormatter.formatTemperature(celsius: bundle.current.temperatureCelsius))
                                    .font(compact ? .title3.weight(.bold).monospacedDigit() : CockpitTypography.metricValue)
                                    .foregroundStyle(ColorTokens.iceWhite)
                                Text(bundle.current.conditionDescription)
                                    .font(CockpitTypography.microLabel)
                                    .foregroundStyle(ColorTokens.secondaryText)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 0)
                        }

                        HStack(spacing: compact ? 8 : 12) {
                            weatherMiniStat(
                                icon: "drop.fill",
                                text: bundle.current.precipitationChance.map { "\(Int(($0 * 100).rounded()))%" } ?? "--"
                            )
                            if !compact {
                                weatherMiniStat(
                                    icon: "humidity.fill",
                                    text: "\(Int((bundle.current.humidity * 100).rounded()))%"
                                )
                            }
                            weatherMiniStat(
                                icon: "wind",
                                text: CockpitFormatter.formatWindSpeed(metersPerSecond: bundle.current.windSpeedMPS, unit: preferences.speedUnit)
                            )
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: compact ? .infinity : nil, alignment: .topLeading)
                case .loading:
                    HStack(spacing: 8) {
                        ProgressView().tint(ColorTokens.cyanNeon)
                        Text("Weather...")
                            .font(CockpitTypography.caption)
                            .foregroundStyle(ColorTokens.secondaryText)
                    }
                    .frame(maxWidth: .infinity, maxHeight: compact ? .infinity : nil, alignment: .leading)
                case .permissionDenied:
                    unavailableRow(title: "Weather Denied", subtitle: "Tap to setup")
                case .unavailable:
                    unavailableRow(title: "Weather Offline", subtitle: "Tap to retry")
                case .idle:
                    unavailableRow(title: "Weather", subtitle: "Waiting GPS")
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func weatherMiniStat(icon: String, text: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.caption2)
                .foregroundStyle(ColorTokens.cyanNeon)
            Text(text)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(ColorTokens.iceWhite)
                .lineLimit(1)
        }
    }

    private func unavailableRow(title: String, subtitle: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(CockpitTypography.caption)
                    .foregroundStyle(ColorTokens.iceWhite)
                    .lineLimit(1)
                Text(subtitle)
                    .font(CockpitTypography.microLabel)
                    .foregroundStyle(ColorTokens.secondaryText)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            Image(systemName: "cloud.sun.fill")
                .font(.title3)
                .foregroundStyle(ColorTokens.secondaryText)
        }
        .frame(maxWidth: .infinity, maxHeight: compact ? .infinity : nil, alignment: .leading)
    }
}
