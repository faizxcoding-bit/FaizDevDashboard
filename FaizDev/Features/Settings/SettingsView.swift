import SwiftUI

/// Midnight Neon Glass grouped settings screen preserving all preferences, permissions, and data controls.
public struct SettingsView: View {
    @EnvironmentObject private var coordinator: AppCoordinator
    @EnvironmentObject private var preferences: UserPreferences
    @EnvironmentObject private var permissionManager: PermissionManager
    @EnvironmentObject private var tripManager: TripManager
    @EnvironmentObject private var videoHistoryManager: VideoHistoryManager
    @EnvironmentObject private var playlistManager: PlaylistManager
    @EnvironmentObject private var weatherManager: WeatherServiceManager

    @State private var confirmClearTrips = false
    @State private var confirmResetPreferences = false
    @State private var confirmResetAll = false

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    generalSection
                    drivingSection
                    weatherSection
                    mediaSection
                    videoSection
                    appearanceSection
                    dataSection
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .cockpitBackground()
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .onAppear {
                permissionManager.refreshNonAsyncPermissions()
            }
            .confirmationDialog("Clear Trip History?", isPresented: $confirmClearTrips, titleVisibility: .visible) {
                Button("Clear All Trips", role: .destructive) {
                    tripManager.clearTripHistory()
                }
                Button("Cancel", role: .cancel) {}
            }
            .confirmationDialog("Reset All Preferences?", isPresented: $confirmResetPreferences, titleVisibility: .visible) {
                Button("Reset Preferences", role: .destructive) {
                    preferences.resetAllPreferences()
                }
                Button("Cancel", role: .cancel) {}
            }
            .confirmationDialog("Reset Entire Application Data?", isPresented: $confirmResetAll, titleVisibility: .visible) {
                Button("Delete All Local Data & Preferences", role: .destructive) {
                    coordinator.resetAllApplicationData()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This permanently clears saved trips, weather locations, watch history, search history, local playlists, and preferences.")
            }
        }
    }

    private var generalSection: some View {
        VStack(spacing: 8) {
            CockpitSectionHeader("General & Permissions", systemImage: "gearshape.fill")
            GlassCard(level: .primary, padding: 14) {
                VStack(alignment: .leading, spacing: 12) {
                    settingLabel("Speed Unit")
                    NeonSegmentedSelector(
                        options: SpeedUnit.allCases,
                        selection: $preferences.speedUnit,
                        titleForOption: { $0.displayTitle }
                    )

                    settingLabel("Clock Format")
                    NeonSegmentedSelector(
                        options: ClockFormatPreference.allCases,
                        selection: $preferences.clockFormat,
                        titleForOption: { $0.displayName }
                    )

                    Divider().overlay(ColorTokens.electricBlue.opacity(0.18))

                    permissionRow("Location", status: permissionManager.locationState.rawValue)
                    permissionRow("Bluetooth", status: permissionManager.bluetoothState.rawValue)
                    permissionRow("Motion", status: permissionManager.motionState.rawValue)
                    permissionRow("Notifications", status: permissionManager.notificationState.rawValue)

                    Button("Open iOS App Settings") {
                        permissionManager.openSystemSettings()
                    }
                    .frame(maxWidth: .infinity)
                    .buttonStyle(.neonSecondaryCompact)
                }
            }
        }
    }

    private var drivingSection: some View {
        VStack(spacing: 8) {
            CockpitSectionHeader("Driving & Telemetry", systemImage: "car.fill")
            GlassCard(level: .primary, padding: 14) {
                VStack(alignment: .leading, spacing: 12) {
                    settingLabel("Speed Source")
                    NeonSegmentedSelector(
                        options: SpeedSourcePreference.allCases,
                        selection: $preferences.speedSource,
                        titleForOption: { $0.displayName }
                    )

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("GPS Accuracy Threshold")
                                .font(CockpitTypography.body)
                                .foregroundStyle(ColorTokens.iceWhite)
                            Spacer()
                            Text("±\(Int(preferences.gpsAccuracyThresholdMeters))m")
                                .font(CockpitTypography.caption.weight(.bold))
                                .foregroundStyle(ColorTokens.cyanNeon)
                        }
                        Slider(value: $preferences.gpsAccuracyThresholdMeters, in: 10...50, step: 5)
                            .tint(ColorTokens.cyanNeon)
                    }

                    Divider().overlay(ColorTokens.electricBlue.opacity(0.18))

                    styledToggle("Automatic Trip Detection", isOn: $preferences.automaticTripDetection)
                    styledToggle("Background Location During Trips", isOn: $preferences.backgroundLocationEnabled)
                    styledToggle("Trip Live Activities", isOn: $preferences.liveActivitiesEnabled)
                }
            }
        }
    }

    private var weatherSection: some View {
        VStack(spacing: 8) {
            CockpitSectionHeader("Weather", systemImage: "cloud.sun.fill")
            GlassCard(level: .primary, padding: 14) {
                VStack(spacing: 10) {
                    styledToggle("Use Automatic GPS Location", isOn: $preferences.weatherUseCurrentLocation)
                    Divider().overlay(ColorTokens.electricBlue.opacity(0.18))
                    keyValueRow("Saved Locations", value: "\(weatherManager.savedLocations.count)")
                }
            }
        }
    }

    private var mediaSection: some View {
        VStack(spacing: 8) {
            CockpitSectionHeader("Media", systemImage: "music.note.list")
            GlassCard(level: .primary, padding: 14) {
                VStack(alignment: .leading, spacing: 12) {
                    settingLabel("Preferred Service")
                    NeonSegmentedSelector(
                        options: MediaServiceType.allCases,
                        selection: $preferences.preferredMediaService,
                        titleForOption: { $0.displayName }
                    )
                    Divider().overlay(ColorTokens.electricBlue.opacity(0.18))
                    HStack {
                        Text("Spotify SDK Client ID")
                            .font(CockpitTypography.body)
                            .foregroundStyle(ColorTokens.iceWhite)
                        Spacer()
                        StatusBadge(
                            APIConfiguration.isSpotifyAppRemoteConfigured ? "Configured" : "Not Configured",
                            tone: APIConfiguration.isSpotifyAppRemoteConfigured ? .optimal : .neutral
                        )
                    }
                }
            }
        }
    }

    private var videoSection: some View {
        VStack(spacing: 8) {
            CockpitSectionHeader("FaizDev Video", systemImage: "play.tv.fill")
            GlassCard(level: .primary, padding: 14) {
                VStack(spacing: 12) {
                    HStack {
                        Text("YouTube Data API v3")
                            .font(CockpitTypography.body)
                            .foregroundStyle(ColorTokens.iceWhite)
                        Spacer()
                        StatusBadge(
                            APIConfiguration.youtubeConfigurationSummary,
                            tone: APIConfiguration.isYouTubeConfigured ? .optimal : .warning
                        )
                    }

                    Divider().overlay(ColorTokens.electricBlue.opacity(0.18))

                    NavigationLink {
                        VideoSettingsView()
                    } label: {
                        HStack {
                            Label("Video Settings & History", systemImage: "slider.horizontal.3")
                                .font(CockpitTypography.cardTitle)
                                .foregroundStyle(ColorTokens.iceWhite)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(ColorTokens.cyanNeon)
                        }
                    }
                }
            }
        }
    }

    private var appearanceSection: some View {
        VStack(spacing: 8) {
            CockpitSectionHeader("Appearance — Midnight Neon Glass", systemImage: "sparkles")
            GlassCard(level: .neon, padding: 14, glowColor: ColorTokens.electricBlue) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Theme")
                            .font(CockpitTypography.body)
                            .foregroundStyle(ColorTokens.iceWhite)
                        Spacer()
                        StatusBadge("Midnight Neon Glass", tone: .accent)
                    }

                    settingLabel("Neon Glow Intensity")
                    NeonSegmentedSelector(
                        options: NeonIntensity.allCases,
                        selection: $preferences.neonIntensity,
                        titleForOption: { $0.displayName }
                    )

                    settingLabel("Dashboard Layout")
                    NeonSegmentedSelector(
                        options: DashboardLayoutPreference.allCases,
                        selection: $preferences.dashboardLayout,
                        titleForOption: { $0.displayName }
                    )
                }
            }
        }
    }

    private var dataSection: some View {
        VStack(spacing: 8) {
            CockpitSectionHeader("Local Storage & Data", systemImage: "internaldrive.fill")
            GlassCard(level: .secondary, padding: 14) {
                VStack(spacing: 10) {
                    keyValueRow("Saved Trips", value: "\(tripManager.tripHistory.count)")
                    keyValueRow("Watch History / Playlists", value: "\(videoHistoryManager.watchHistory.count) / \(playlistManager.playlists.count)")

                    Divider().overlay(ColorTokens.electricBlue.opacity(0.18))

                    Button("Clear Trip History", role: .destructive) {
                        confirmClearTrips = true
                    }
                    .frame(maxWidth: .infinity)
                    .buttonStyle(.neonDestructiveCompact)

                    Button("Reset Preferences", role: .destructive) {
                        confirmResetPreferences = true
                    }
                    .frame(maxWidth: .infinity)
                    .buttonStyle(.neonDestructiveCompact)

                    Button("Reset All Application Data", role: .destructive) {
                        confirmResetAll = true
                    }
                    .frame(maxWidth: .infinity)
                    .buttonStyle(.neonDestructiveCompact)
                }
            }
        }
    }

    private func settingLabel(_ title: String) -> some View {
        Text(title)
            .font(CockpitTypography.caption)
            .foregroundStyle(ColorTokens.secondaryText)
    }

    private func styledToggle(_ title: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Text(title)
                .font(CockpitTypography.body)
                .foregroundStyle(ColorTokens.iceWhite)
        }
        .tint(ColorTokens.electricBlue)
    }

    private func keyValueRow(_ title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(CockpitTypography.body)
                .foregroundStyle(ColorTokens.iceWhite)
            Spacer()
            Text(value)
                .font(CockpitTypography.caption.weight(.bold))
                .foregroundStyle(ColorTokens.cyanNeon)
        }
    }

    private func permissionRow(_ title: String, status: String) -> some View {
        HStack {
            Text(title)
                .font(CockpitTypography.body)
                .foregroundStyle(ColorTokens.iceWhite)
            Spacer()
            StatusBadge(status, tone: status.contains("Authorized") ? .optimal : .neutral)
        }
    }
}
