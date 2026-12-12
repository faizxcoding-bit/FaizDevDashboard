import SwiftUI

/// Main Midnight Blue automotive digital cockpit Home screen supporting portrait and landscape layouts.
public struct HomeDashboardView: View {
    @EnvironmentObject private var coordinator: AppCoordinator
    @EnvironmentObject private var preferences: UserPreferences
    @EnvironmentObject private var permissionManager: PermissionManager
    @EnvironmentObject private var locationCoordinator: LocationCoordinator
    @EnvironmentObject private var speedManager: SpeedManager
    @EnvironmentObject private var tripManager: TripManager
    @EnvironmentObject private var compassManager: CompassManager
    @EnvironmentObject private var weatherManager: WeatherServiceManager

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    public init() {}

    private var isLandscapeCompact: Bool {
        verticalSizeClass == .compact || horizontalSizeClass == .regular
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                ClockDateCardView(preferences: preferences)

                if isLandscapeCompact {
                    HStack(alignment: .top, spacing: 14) {
                        VStack(spacing: 14) {
                            SpeedometerClusterView(
                                speedManager: speedManager,
                                locationCoordinator: locationCoordinator,
                                preferences: preferences,
                                compact: false,
                                onRequestPermission: { permissionManager.openSystemSettings() }
                            )
                            quickAccessCard
                        }
                        .frame(maxWidth: .infinity)

                        VStack(spacing: 14) {
                            HStack(spacing: 14) {
                                WeatherSummaryCardView(weatherManager: weatherManager, preferences: preferences) {
                                    coordinator.selectedTab = .weather
                                }
                                CompassSummaryCardView(compassManager: compassManager) {
                                    coordinator.showCompassModal = true
                                }
                            }
                            TripSummaryCardView(tripManager: tripManager, preferences: preferences) {
                                coordinator.selectedTab = .drive
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                } else {
                    SpeedometerClusterView(
                        speedManager: speedManager,
                        locationCoordinator: locationCoordinator,
                        preferences: preferences,
                        compact: false,
                        onRequestPermission: { permissionManager.openSystemSettings() }
                    )

                    HStack(spacing: 12) {
                        WeatherSummaryCardView(weatherManager: weatherManager, preferences: preferences) {
                            coordinator.selectedTab = .weather
                        }
                    }

                    CompassSummaryCardView(compassManager: compassManager) {
                        coordinator.showCompassModal = true
                    }

                    TripSummaryCardView(tripManager: tripManager, preferences: preferences) {
                        coordinator.selectedTab = .drive
                    }

                    quickAccessCard
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }

    private var quickAccessCard: some View {
        GlassCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Quick Access")
                    .font(CockpitTypography.cardTitle)
                    .foregroundStyle(ColorTokens.coolWhite)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 95), spacing: 10)], spacing: 10) {
                    quickButton(title: "Drive", icon: "car.fill", tab: .drive)
                    quickButton(title: "Weather", icon: "cloud.sun.fill", tab: .weather)
                    quickButton(title: "Media", icon: "music.note.list", tab: .media)
                    quickButton(title: "FaizDev Video", icon: "play.tv.fill", tab: .video)
                    quickButton(title: "Settings", icon: "gearshape.fill", tab: .settings)
                }
            }
        }
    }

    private func quickButton(title: String, icon: String, tab: AppTab) -> some View {
        Button {
            coordinator.selectedTab = tab
        } label: {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(ColorTokens.cyanNeon)
                Text(title)
                    .font(CockpitTypography.microLabel)
                    .foregroundStyle(ColorTokens.coolWhite)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: MidnightTheme.cornerRadiusSmall, style: .continuous)
                    .fill(ColorTokens.surfaceNavy.opacity(0.7))
            )
            .overlay(
                RoundedRectangle(cornerRadius: MidnightTheme.cornerRadiusSmall, style: .continuous)
                    .strokeBorder(ColorTokens.cyanNeon.opacity(0.22), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
