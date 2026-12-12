import SwiftUI

/// Settings dedicated to FaizDev Video playback preferences, history management, and secure Keychain API setup.
public struct VideoSettingsView: View {
    @EnvironmentObject private var preferences: UserPreferences
    @EnvironmentObject private var videoHistoryManager: VideoHistoryManager
    @EnvironmentObject private var youtubeService: YouTubeService

    @State private var confirmClearWatch = false
    @State private var confirmClearSearch = false
    @State private var apiKeyInput = ""
    @State private var configStatusText = APIConfiguration.youtubeConfigurationSummary
    @State private var statusFeedback: String?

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

            Section("YouTube Data API v3 Configuration") {
                HStack {
                    Text("Status")
                    Spacer()
                    Text(configStatusText)
                        .foregroundStyle(APIConfiguration.isYouTubeConfigured ? ColorTokens.statusOptimal : ColorTokens.statusWarning)
                }

                SecureField("Paste YouTube Data API v3 Key", text: $apiKeyInput)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                HStack {
                    Button("Save Key to Keychain") {
                        let trimmed = apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        APIConfiguration.saveYouTubeAPIKeyToKeychain(trimmed)
                        apiKeyInput = ""
                        configStatusText = APIConfiguration.youtubeConfigurationSummary
                        statusFeedback = "API key saved securely in iOS Keychain."
                        Task { await youtubeService.refreshConfigurationState() }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(ColorTokens.electricBlue)
                    .disabled(apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    if APIConfiguration.hasKeychainYouTubeAPIKey {
                        Spacer()
                        Button("Remove Key", role: .destructive) {
                            APIConfiguration.clearYouTubeAPIKeyFromKeychain()
                            configStatusText = APIConfiguration.youtubeConfigurationSummary
                            statusFeedback = "Keychain API key removed."
                            Task { await youtubeService.refreshConfigurationState() }
                        }
                    }
                }

                if let statusFeedback {
                    Text(statusFeedback)
                        .font(CockpitTypography.microLabel)
                        .foregroundStyle(ColorTokens.cyanNeon)
                }

                Text("Keys are stored encrypted in the iOS Keychain on this device and are never displayed after saving.")
                    .font(CockpitTypography.microLabel)
                    .foregroundStyle(ColorTokens.subtleGrey)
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
        .onAppear {
            configStatusText = APIConfiguration.youtubeConfigurationSummary
        }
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
