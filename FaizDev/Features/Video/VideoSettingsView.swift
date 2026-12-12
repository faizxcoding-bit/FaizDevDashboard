import SwiftUI

/// Settings dedicated to FaizDev Video playback preferences, history management, and API status.
public struct VideoSettingsView: View {
    @EnvironmentObject private var preferences: UserPreferences
    @EnvironmentObject private var videoHistoryManager: VideoHistoryManager

    @State private var confirmClearWatch = false
    @State private var confirmClearSearch = false

    public init() {}

    public var body: some View {
        Form {
            Section("Playback & Display") {
                Toggle("Autoplay Embedded Player", isOn: $preferences.videoAutoplay)
                Picker("Display Preference", selection: $preferences.videoDisplayPreference) {
                    ForEach(VideoDisplayPreference.allCases) { option in
                        Text(option.displayName).tag(option)
                    }
                }
                Text("Playback uses the official YouTube IFrame Player inside WKWebView and respects YouTube playback restrictions.")
                    .font(CockpitTypography.microLabel)
                    .foregroundStyle(ColorTokens.subtleGrey)
            }
            .listRowBackground(ColorTokens.surfaceNavy.opacity(0.6))

            Section("YouTube Data API v3 Status") {
                HStack {
                    Text("Configuration")
                    Spacer()
                    Text(APIConfiguration.youtubeConfigurationSummary)
                        .foregroundStyle(APIConfiguration.isYouTubeConfigured ? ColorTokens.statusOptimal : ColorTokens.statusWarning)
                }
            }
            .listRowBackground(ColorTokens.surfaceNavy.opacity(0.6))

            Section("History & Reset") {
                Button("Clear Watch History (\(videoHistoryManager.watchHistory.count))", role: .destructive) {
                    confirmClearWatch = true
                }
                Button("Clear Search History (\(videoHistoryManager.searchHistory.count))", role: .destructive) {
                    confirmClearSearch = true
                }
                Button("Reset Video Settings") {
                    preferences.resetVideoSettings()
                }
                .foregroundStyle(ColorTokens.cyanNeon)
            }
            .listRowBackground(ColorTokens.surfaceNavy.opacity(0.6))
        }
        .scrollContentBackground(.hidden)
        .cockpitBackground()
        .navigationTitle("Video Settings")
        .confirmationDialog("Clear Watch History?", isPresented: $confirmClearWatch, titleVisibility: .visible) {
            Button("Clear Watch History", role: .destructive) {
                videoHistoryManager.clearWatchHistory()
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Clear Search History?", isPresented: $confirmClearSearch, titleVisibility: .visible) {
            Button("Clear Search History", role: .destructive) {
                videoHistoryManager.clearSearchHistory()
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}
