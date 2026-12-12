import SwiftUI

/// Midnight Neon Glass grouped settings dedicated to FaizDev Video.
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
        ScrollView {
            VStack(spacing: 16) {
                CockpitSectionHeader("Playback & Display", systemImage: "play.tv.fill")
                GlassCard(level: .primary, padding: 14) {
                    VStack(alignment: .leading, spacing: 12) {
                        Toggle(isOn: $preferences.videoAutoplay) {
                            Text("Autoplay Embedded Player")
                                .font(CockpitTypography.body)
                                .foregroundStyle(ColorTokens.iceWhite)
                        }
                        .tint(ColorTokens.electricBlue)

                        Divider().overlay(ColorTokens.electricBlue.opacity(0.18))

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Display Preference")
                                .font(CockpitTypography.caption)
                                .foregroundStyle(ColorTokens.secondaryText)
                            NeonSegmentedSelector(
                                options: VideoDisplayPreference.allCases,
                                selection: $preferences.videoDisplayPreference,
                                titleForOption: { $0.displayName }
                            )
                        }

                        Text("Playback uses the official YouTube IFrame Player inside WKWebView and respects YouTube playback restrictions.")
                            .font(CockpitTypography.microLabel)
                            .foregroundStyle(ColorTokens.secondaryText)
                    }
                }

                CockpitSectionHeader("YouTube Data API v3 Configuration", systemImage: "key.fill")
                GlassCard(level: .primary, padding: 14) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Status")
                                .font(CockpitTypography.body)
                                .foregroundStyle(ColorTokens.iceWhite)
                            Spacer()
                            StatusBadge(
                                configStatusText,
                                tone: APIConfiguration.isYouTubeConfigured ? .optimal : .warning
                            )
                        }

                        SecureField("Paste YouTube Data API v3 Key", text: $apiKeyInput)
                            .foregroundStyle(ColorTokens.iceWhite)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(ColorTokens.midnightBlack.opacity(0.65))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(ColorTokens.electricBlue.opacity(0.30), lineWidth: 0.9)
                            )

                        HStack(spacing: 10) {
                            Button("Save Key to Keychain") {
                                let trimmed = apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines)
                                guard !trimmed.isEmpty else { return }
                                APIConfiguration.saveYouTubeAPIKeyToKeychain(trimmed)
                                apiKeyInput = ""
                                configStatusText = APIConfiguration.youtubeConfigurationSummary
                                statusFeedback = "API key saved securely in iOS Keychain."
                                Task { await youtubeService.refreshConfigurationState() }
                            }
                            .buttonStyle(.neonPrimaryCompact)
                            .disabled(apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                            if APIConfiguration.hasKeychainYouTubeAPIKey {
                                Spacer()
                                Button("Remove Key", role: .destructive) {
                                    APIConfiguration.clearYouTubeAPIKeyFromKeychain()
                                    configStatusText = APIConfiguration.youtubeConfigurationSummary
                                    statusFeedback = "Keychain API key removed."
                                    Task { await youtubeService.refreshConfigurationState() }
                                }
                                .buttonStyle(.neonDestructiveCompact)
                            }
                        }

                        if let statusFeedback {
                            Text(statusFeedback)
                                .font(CockpitTypography.microLabel)
                                .foregroundStyle(ColorTokens.cyanNeon)
                        }

                        Text("Keys are stored encrypted in the iOS Keychain on this device and are never displayed after saving.")
                            .font(CockpitTypography.microLabel)
                            .foregroundStyle(ColorTokens.secondaryText)
                    }
                }

                CockpitSectionHeader("History & Reset", systemImage: "trash")
                GlassCard(level: .secondary, padding: 14) {
                    VStack(spacing: 10) {
                        Button("Clear Watch History (\(videoHistoryManager.watchHistory.count))", role: .destructive) {
                            confirmClearWatch = true
                        }
                        .frame(maxWidth: .infinity)
                        .buttonStyle(.neonDestructiveCompact)

                        Button("Clear Search History (\(videoHistoryManager.searchHistory.count))", role: .destructive) {
                            confirmClearSearch = true
                        }
                        .frame(maxWidth: .infinity)
                        .buttonStyle(.neonDestructiveCompact)

                        Button("Reset Video Settings") {
                            preferences.resetVideoSettings()
                        }
                        .frame(maxWidth: .infinity)
                        .buttonStyle(.neonSecondaryCompact)
                    }
                }
            }
            .padding(16)
        }
        .cockpitBackground()
        .navigationTitle("Video Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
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
