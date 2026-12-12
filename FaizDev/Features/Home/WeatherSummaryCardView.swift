import SwiftUI

/// Reusable Weather summary card for the Home dashboard; tapping opens the full Weather tab.
public struct WeatherSummaryCardView: View {
    @ObservedObject var weatherManager: WeatherServiceManager
    @ObservedObject var preferences: UserPreferences
    let onTap: () -> Void

    public init(
        weatherManager: WeatherServiceManager,
        preferences: UserPreferences,
        onTap: @escaping () -> Void
    ) {
        self.weatherManager = weatherManager
        self.preferences = preferences
        self.onTap = onTap
    }

    public var body: some View {
        Button(action: onTap) {
            GlassCard(padding: 14) {
                switch weatherManager.loadState {
                case .loaded(let bundle):
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label(bundle.location.name, systemImage: bundle.location.isCurrentLocation ? "location.fill" : "mappin.and.ellipse")
                                .font(CockpitTypography.caption)
                                .foregroundStyle(ColorTokens.cyanNeon)
                                .lineLimit(1)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(ColorTokens.subtleGrey)
                        }

                        HStack(spacing: 12) {
                            Image(systemName: bundle.current.symbolName)
                                .font(.system(size: 30))
                                .symbolRenderingMode(.multicolor)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(CockpitFormatter.formatTemperature(celsius: bundle.current.temperatureCelsius))
                                    .font(CockpitTypography.metricValue)
                                    .foregroundStyle(ColorTokens.coolWhite)
                                Text(bundle.current.conditionDescription)
                                    .font(CockpitTypography.caption)
                                    .foregroundStyle(ColorTokens.subtleGrey)
                                    .lineLimit(1)
                            }
                            Spacer()
                        }

                        HStack(spacing: 12) {
                            weatherMiniStat(
                                icon: "drop.fill",
                                text: bundle.current.precipitationChance.map { "\(Int(($0 * 100).rounded()))%" } ?? "--"
                            )
                            weatherMiniStat(
                                icon: "humidity.fill",
                                text: "\(Int((bundle.current.humidity * 100).rounded()))%"
                            )
                            weatherMiniStat(
                                icon: "wind",
                                text: CockpitFormatter.formatWindSpeed(metersPerSecond: bundle.current.windSpeedMPS, unit: preferences.speedUnit)
                            )
                        }
                    }
                case .loading:
                    HStack(spacing: 10) {
                        ProgressView().tint(ColorTokens.cyanNeon)
                        Text("Fetching live weather...")
                            .font(CockpitTypography.caption)
                            .foregroundStyle(ColorTokens.subtleGrey)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                case .permissionDenied:
                    unavailableRow(title: "Weather Location Denied", subtitle: "Tap to configure location")
                case .unavailable(let reason):
                    unavailableRow(title: "Weather Unavailable", subtitle: reason)
                case .idle:
                    unavailableRow(title: "WeatherKit Ready", subtitle: "Waiting for location fix")
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func weatherMiniStat(icon: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption2)
                .foregroundStyle(ColorTokens.cyanNeon)
            Text(text)
                .font(CockpitTypography.microLabel)
                .foregroundStyle(ColorTokens.coolWhite)
                .lineLimit(1)
        }
    }

    private func unavailableRow(title: String, subtitle: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(CockpitTypography.cardTitle)
                    .foregroundStyle(ColorTokens.coolWhite)
                Text(subtitle)
                    .font(CockpitTypography.caption)
                    .foregroundStyle(ColorTokens.subtleGrey)
                    .lineLimit(2)
            }
            Spacer()
            Image(systemName: "cloud.sun.fill")
                .font(.title2)
                .foregroundStyle(ColorTokens.subtleGrey)
        }
    }
}
