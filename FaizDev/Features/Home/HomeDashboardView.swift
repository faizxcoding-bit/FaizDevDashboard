import SwiftUI

/// Main Midnight Neon Glass automotive cockpit Home screen fitted to the full screen in portrait and landscape.
public struct HomeDashboardView: View {
    @EnvironmentObject private var coordinator: AppCoordinator
    @EnvironmentObject private var preferences: UserPreferences
    @EnvironmentObject private var permissionManager: PermissionManager
    @EnvironmentObject private var locationCoordinator: LocationCoordinator
    @EnvironmentObject private var speedManager: SpeedManager
    @EnvironmentObject private var tripManager: TripManager
    @EnvironmentObject private var compassManager: CompassManager
    @EnvironmentObject private var weatherManager: WeatherServiceManager

    public init() {}

    public var body: some View {
        GeometryReader { geo in
            let isLandscape = geo.size.width > geo.size.height

            if isLandscape {
                HStack(spacing: 12) {
                    VStack(spacing: 10) {
                        ClockDateCardView(preferences: preferences, compact: true)
                        SpeedometerClusterView(
                            speedManager: speedManager,
                            locationCoordinator: locationCoordinator,
                            preferences: preferences,
                            compact: true,
                            expandVertically: true,
                            onRequestPermission: { permissionManager.openSystemSettings() }
                        )
                        .frame(maxHeight: .infinity)
                    }
                    .frame(width: geo.size.width * 0.44)

                    VStack(spacing: 10) {
                        HStack(spacing: 10) {
                            WeatherSummaryCardView(weatherManager: weatherManager, preferences: preferences, compact: true) {
                                coordinator.selectedTab = .weather
                            }
                            CompassSummaryCardView(compassManager: compassManager, compact: true) {
                                coordinator.showCompassModal = true
                            }
                        }
                        .frame(maxHeight: .infinity)

                        TripSummaryCardView(tripManager: tripManager, preferences: preferences, compact: true) {
                            coordinator.selectedTab = .drive
                        }

                        quickAccessStrip
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .frame(width: geo.size.width, height: geo.size.height)
            } else {
                VStack(spacing: 10) {
                    ClockDateCardView(preferences: preferences, compact: true)

                    SpeedometerClusterView(
                        speedManager: speedManager,
                        locationCoordinator: locationCoordinator,
                        preferences: preferences,
                        compact: false,
                        expandVertically: true,
                        onRequestPermission: { permissionManager.openSystemSettings() }
                    )
                    .frame(maxHeight: .infinity)

                    HStack(spacing: 10) {
                        WeatherSummaryCardView(weatherManager: weatherManager, preferences: preferences, compact: true) {
                            coordinator.selectedTab = .weather
                        }
                        CompassSummaryCardView(compassManager: compassManager, compact: true) {
                            coordinator.showCompassModal = true
                        }
                    }
                    .frame(height: min(104, max(84, geo.size.height * 0.14)))

                    TripSummaryCardView(tripManager: tripManager, preferences: preferences, compact: true) {
                        coordinator.selectedTab = .drive
                    }

                    quickAccessStrip
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .frame(width: geo.size.width, height: geo.size.height)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var quickAccessStrip: some View {
        GlassCard(level: .secondary, cornerRadius: 18, padding: 8) {
            HStack(spacing: 6) {
                quickButton(title: "Drive", icon: "car.fill", tab: .drive)
                quickButton(title: "Weather", icon: "cloud.sun.fill", tab: .weather)
                quickButton(title: "Media", icon: "music.note.list", tab: .media)
                quickButton(title: "Video", icon: "play.tv.fill", tab: .video)
                quickButton(title: "Settings", icon: "gearshape.fill", tab: .settings)
            }
        }
    }

    private func quickButton(title: String, icon: String, tab: AppTab) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                coordinator.selectedTab = tab
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(ColorTokens.cyanNeon)
                Text(title)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(ColorTokens.iceWhite)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: MidnightTheme.cornerRadiusSmall, style: .continuous)
                    .fill(ColorTokens.deepBlue.opacity(0.65))
            )
            .overlay(
                RoundedRectangle(cornerRadius: MidnightTheme.cornerRadiusSmall, style: .continuous)
                    .strokeBorder(ColorTokens.electricBlue.opacity(0.28), lineWidth: 0.9)
            )
        }
        .buttonStyle(.plain)
    }
}
