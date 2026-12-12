import SwiftUI

/// Midnight Neon Glass Weather view preserving WeatherKit + Open-Meteo fallback and location management.
public struct WeatherView: View {
    @EnvironmentObject private var weatherManager: WeatherServiceManager
    @EnvironmentObject private var permissionManager: PermissionManager
    @EnvironmentObject private var preferences: UserPreferences

    @State private var showLocationPicker = false

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    locationBar

                    switch weatherManager.loadState {
                    case .idle, .loading:
                        LoadingStateView(message: "Loading live weather forecast...")
                    case .permissionDenied:
                        PermissionDeniedView(
                            title: "Location Permission Required",
                            message: "Allow Location access for automatic local weather, or choose a manual city using the Locations button.",
                            systemImage: "location.slash.fill"
                        ) {
                            permissionManager.openSystemSettings()
                        }
                    case .unavailable(let reason):
                        ErrorStateView(
                            title: "Weather Unavailable",
                            message: reason,
                            retryTitle: "Retry"
                        ) {
                            weatherManager.refreshWeather(force: true)
                        }
                    case .loaded(let bundle):
                        if !bundle.alerts.isEmpty {
                            alertsCard(bundle.alerts)
                        }
                        currentWeatherCard(bundle)
                        metricsGrid(bundle.current)
                        hourlyForecastCard(bundle.hourly)
                        sevenDayForecastCard(bundle.daily)
                        weatherAttribution(bundle.providerAttribution)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .refreshable {
                weatherManager.refreshWeather(force: true)
            }
            .cockpitBackground()
            .navigationTitle("Weather")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showLocationPicker = true
                    } label: {
                        Label("Locations", systemImage: "map.fill")
                            .foregroundStyle(ColorTokens.cyanNeon)
                    }
                }
            }
            .sheet(isPresented: $showLocationPicker) {
                LocationSearchSheet(weatherManager: weatherManager, preferences: preferences)
            }
            .onAppear {
                if case .idle = weatherManager.loadState {
                    weatherManager.refreshWeather()
                }
            }
        }
    }

    private var locationBar: some View {
        GlassCard(level: .secondary, cornerRadius: MidnightTheme.cornerRadiusMedium, padding: 12) {
            HStack {
                Image(systemName: preferences.weatherUseCurrentLocation ? "location.fill" : "mappin.circle.fill")
                    .foregroundStyle(ColorTokens.cyanNeon)
                Text(weatherManager.currentLocationName ?? (preferences.weatherUseCurrentLocation ? "Current GPS Location" : "Saved Location"))
                    .font(CockpitTypography.cardTitle)
                    .foregroundStyle(ColorTokens.iceWhite)
                Spacer()
                Button("Switch") {
                    showLocationPicker = true
                }
                .buttonStyle(.neonSecondaryCompact)
            }
        }
    }

    private func alertsCard(_ alerts: [WeatherAlertItem]) -> some View {
        GlassCard(level: .neon, glowColor: ColorTokens.statusWarning) {
            VStack(alignment: .leading, spacing: 8) {
                Label("Official Weather Alerts", systemImage: "exclamationmark.triangle.fill")
                    .font(CockpitTypography.cardTitle)
                    .foregroundStyle(ColorTokens.statusWarning)
                ForEach(alerts) { alert in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(alert.severity): \(alert.summary)")
                            .font(CockpitTypography.caption)
                            .foregroundStyle(ColorTokens.iceWhite)
                        Text("Source: \(alert.source)")
                            .font(CockpitTypography.microLabel)
                            .foregroundStyle(ColorTokens.secondaryText)
                    }
                }
            }
        }
    }

    private func currentWeatherCard(_ bundle: WeatherBundle) -> some View {
        GlassCard(level: .neon, glowColor: ColorTokens.electricBlue, neonIntensity: preferences.neonIntensity) {
            VStack(spacing: 14) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(CockpitFormatter.formatTemperature(celsius: bundle.current.temperatureCelsius))
                            .font(CockpitTypography.weatherTempHero)
                            .foregroundStyle(ColorTokens.iceWhite)
                        Text(bundle.current.conditionDescription)
                            .font(CockpitTypography.cardTitle)
                            .foregroundStyle(ColorTokens.cyanNeon)
                        Text("Feels like \(CockpitFormatter.formatTemperature(celsius: bundle.current.apparentTemperatureCelsius))")
                            .font(CockpitTypography.caption)
                            .foregroundStyle(ColorTokens.secondaryText)
                    }
                    Spacer()
                    ZStack {
                        Circle()
                            .fill(ColorTokens.electricBlue.opacity(0.18))
                            .frame(width: 84, height: 84)
                        Image(systemName: bundle.current.symbolName)
                            .font(.system(size: 48))
                            .symbolRenderingMode(.multicolor)
                    }
                }

                if let today = bundle.daily.first {
                    HStack {
                        Text("H: \(CockpitFormatter.formatTemperature(celsius: today.highTemperatureCelsius))")
                            .foregroundStyle(ColorTokens.iceWhite)
                        Text("•")
                        Text("L: \(CockpitFormatter.formatTemperature(celsius: today.lowTemperatureCelsius))")
                            .foregroundStyle(ColorTokens.secondaryText)
                        Spacer()
                        if let sunrise = bundle.current.sunrise, let sunset = bundle.current.sunset {
                            Text("↑ \(sunrise.formatted(date: .omitted, time: .shortened))  ↓ \(sunset.formatted(date: .omitted, time: .shortened))")
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                    }
                    .font(CockpitTypography.microLabel)
                    .foregroundStyle(ColorTokens.secondaryText)
                }
            }
        }
    }

    private func metricsGrid(_ current: CurrentWeatherData) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            MetricTile(
                title: "Rain Chance",
                value: current.precipitationChance.map { "\(Int(($0 * 100).rounded()))%" } ?? "--",
                systemImage: "cloud.rain.fill"
            )
            MetricTile(
                title: "Humidity",
                value: "\(Int((current.humidity * 100).rounded()))%",
                systemImage: "humidity.fill"
            )
            MetricTile(
                title: "Wind",
                value: "\(CockpitFormatter.formatWindSpeed(metersPerSecond: current.windSpeedMPS, unit: preferences.speedUnit)) \(current.windCompassAbbreviation)",
                systemImage: "wind"
            )
            MetricTile(
                title: "UV Index",
                value: current.uvIndex.map { "\($0)" } ?? "--",
                systemImage: "sun.max.fill"
            )
            if let vis = current.visibilityMeters {
                MetricTile(
                    title: "Visibility",
                    value: String(format: "%.1f km", vis / 1000.0),
                    systemImage: "eye.fill"
                )
            }
        }
    }

    private func hourlyForecastCard(_ hourly: [HourlyWeatherPoint]) -> some View {
        GlassCard(level: .primary, padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                CockpitSectionHeader("Hourly Forecast", systemImage: "clock.fill")

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(hourly) { point in
                            VStack(spacing: 6) {
                                Text(point.date.formatted(.dateTime.hour()))
                                    .font(CockpitTypography.microLabel)
                                    .foregroundStyle(ColorTokens.secondaryText)
                                Image(systemName: point.symbolName)
                                    .symbolRenderingMode(.multicolor)
                                    .font(.title3)
                                Text(CockpitFormatter.formatTemperature(celsius: point.temperatureCelsius))
                                    .font(CockpitTypography.caption.weight(.bold))
                                    .foregroundStyle(ColorTokens.iceWhite)
                                Text("\(Int((point.precipitationChance * 100).rounded()))%")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(ColorTokens.cyanNeon)
                            }
                            .frame(width: 60)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(ColorTokens.glassSecondaryFill)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(ColorTokens.electricBlue.opacity(0.22), lineWidth: 0.8)
                            )
                        }
                    }
                }
            }
        }
    }

    private func sevenDayForecastCard(_ daily: [DailyWeatherPoint]) -> some View {
        GlassCard(level: .primary, padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                CockpitSectionHeader("7-Day Forecast", systemImage: "calendar")

                ForEach(daily) { day in
                    HStack {
                        Text(day.date.formatted(.dateTime.weekday(.abbreviated)))
                            .font(CockpitTypography.body.weight(.semibold))
                            .foregroundStyle(ColorTokens.iceWhite)
                            .frame(width: 52, alignment: .leading)

                        Image(systemName: day.symbolName)
                            .symbolRenderingMode(.multicolor)
                            .frame(width: 28)

                        Text("\(Int((day.precipitationChance * 100).rounded()))%")
                            .font(CockpitTypography.microLabel)
                            .foregroundStyle(ColorTokens.cyanNeon)
                            .frame(width: 42, alignment: .leading)

                        Spacer()

                        Text(CockpitFormatter.formatTemperature(celsius: day.lowTemperatureCelsius))
                            .font(CockpitTypography.caption)
                            .foregroundStyle(ColorTokens.secondaryText)
                        Text("–")
                            .foregroundStyle(ColorTokens.secondaryText)
                        Text(CockpitFormatter.formatTemperature(celsius: day.highTemperatureCelsius))
                            .font(CockpitTypography.cardTitle)
                            .foregroundStyle(ColorTokens.iceWhite)
                    }
                    .padding(.vertical, 4)
                    if day.id != daily.last?.id {
                        Divider().overlay(ColorTokens.electricBlue.opacity(0.16))
                    }
                }
            }
        }
    }

    private func weatherAttribution(_ text: String) -> some View {
        HStack {
            Text(text)
                .font(CockpitTypography.microLabel)
                .foregroundStyle(ColorTokens.secondaryText)
            Spacer()
        }
        .padding(.horizontal, 4)
    }
}
