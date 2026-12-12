import SwiftUI

/// Complete Settings screen covering General, Driving, Weather, Media, FaizDev Video, Appearance, and Data.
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
            Form {
                generalSection
                drivingSection
                weatherSection
                mediaSection
                videoSection
                appearanceSection
                dataSection
            }
            .scrollContentBackground(.hidden)
            .cockpitBackground()
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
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
        Section("General & Permissions") {
            Picker("Speed Unit", selection: $preferences.speedUnit) {
                ForEach(SpeedUnit.allCases) { unit in
                    Text(unit.displayTitle).tag(unit)
                }
            }
            Picker("Clock Format", selection: $preferences.clockFormat) {
                ForEach(ClockFormatPreference.allCases) { format in
                    Text(format.displayName).tag(format)
                }
            }
            permissionRow("Location", status: permissionManager.locationState.rawValue)
            permissionRow("Bluetooth", status: permissionManager.bluetoothState.rawValue)
            permissionRow("Motion", status: permissionManager.motionState.rawValue)
            permissionRow("Notifications", status: permissionManager.notificationState.rawValue)

            Button("Open iOS App Settings") {
                permissionManager.openSystemSettings()
            }
            .foregroundStyle(ColorTokens.cyanNeon)
        }
        .listRowBackground(ColorTokens.surfaceNavy.opacity(0.6))
    }

    private var drivingSection: some View {
        Section("Driving & Telemetry") {
            Picker("Speed Source", selection: $preferences.speedSource) {
                ForEach(SpeedSourcePreference.allCases) { source in
                    Text(source.displayName).tag(source)
                }
            }

            VStack(alignment: .leading) {
                HStack {
                    Text("GPS Accuracy Threshold")
                    Spacer()
                    Text("±\(Int(preferences.gpsAccuracyThresholdMeters))m")
                        .foregroundStyle(ColorTokens.cyanNeon)
                }
                Slider(value: $preferences.gpsAccuracyThresholdMeters, in: 10...50, step: 5)
                    .tint(ColorTokens.cyanNeon)
            }

            Toggle("Automatic Trip Detection", isOn: $preferences.automaticTripDetection)
            Toggle("Background Location During Trips", isOn: $preferences.backgroundLocationEnabled)
            Toggle("Trip Live Activities", isOn: $preferences.liveActivitiesEnabled)
        }
        .listRowBackground(ColorTokens.surfaceNavy.opacity(0.6))
    }

    private var weatherSection: some View {
        Section("Weather") {
            Toggle("Use Automatic GPS Location", isOn: $preferences.weatherUseCurrentLocation)
            HStack {
                Text("Saved Locations")
                Spacer()
                Text("\(weatherManager.savedLocations.count)")
                    .foregroundStyle(ColorTokens.subtleGrey)
            }
        }
        .listRowBackground(ColorTokens.surfaceNavy.opacity(0.6))
    }

    private var mediaSection: some View {
        Section("Media") {
            Picker("Preferred Service", selection: $preferences.preferredMediaService) {
                ForEach(MediaServiceType.allCases) { service in
                    Text(service.displayName).tag(service)
                }
            }
            HStack {
                Text("Spotify SDK Client ID")
                Spacer()
                Text(APIConfiguration.isSpotifyAppRemoteConfigured ? "Configured" : "Not Configured")
                    .foregroundStyle(APIConfiguration.isSpotifyAppRemoteConfigured ? ColorTokens.statusOptimal : ColorTokens.subtleGrey)
            }
        }
        .listRowBackground(ColorTokens.surfaceNavy.opacity(0.6))
    }

    private var videoSection: some View {
        Section("FaizDev Video") {
            HStack {
                Text("YouTube Data API v3")
                Spacer()
                Text(APIConfiguration.youtubeConfigurationSummary)
                    .foregroundStyle(APIConfiguration.isYouTubeConfigured ? ColorTokens.statusOptimal : ColorTokens.statusWarning)
            }
            NavigationLink("Video Settings & History") {
                VideoSettingsView()
            }
        }
        .listRowBackground(ColorTokens.surfaceNavy.opacity(0.6))
    }

    private var appearanceSection: some View {
        Section("Appearance — Midnight Blue") {
            HStack {
                Text("Theme")
                Spacer()
                Text("Midnight Blue")
                    .foregroundStyle(ColorTokens.cyanNeon)
            }
            Picker("Neon Glow Intensity", selection: $preferences.neonIntensity) {
                ForEach(NeonIntensity.allCases) { intensity in
                    Text(intensity.displayName).tag(intensity)
                }
            }
            Picker("Dashboard Layout", selection: $preferences.dashboardLayout) {
                ForEach(DashboardLayoutPreference.allCases) { layout in
                    Text(layout.displayName).tag(layout)
                }
            }
        }
        .listRowBackground(ColorTokens.surfaceNavy.opacity(0.6))
    }

    private var dataSection: some View {
        Section("Local Storage & Data") {
            HStack {
                Text("Saved Trips")
                Spacer()
                Text("\(tripManager.tripHistory.count)")
                    .foregroundStyle(ColorTokens.subtleGrey)
            }
            HStack {
                Text("Watch History / Playlists")
                Spacer()
                Text("\(videoHistoryManager.watchHistory.count) / \(playlistManager.playlists.count)")
                    .foregroundStyle(ColorTokens.subtleGrey)
            }
            Button("Clear Trip History", role: .destructive) {
                confirmClearTrips = true
            }
            Button("Reset Preferences", role: .destructive) {
                confirmResetPreferences = true
            }
            Button("Reset All Application Data", role: .destructive) {
                confirmResetAll = true
            }
        }
        .listRowBackground(ColorTokens.surfaceNavy.opacity(0.6))
    }

    private func permissionRow(_ title: String, status: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(status)
                .font(CockpitTypography.caption)
                .foregroundStyle(status.contains("Authorized") ? ColorTokens.statusOptimal : ColorTokens.subtleGrey)
        }
    }
}
