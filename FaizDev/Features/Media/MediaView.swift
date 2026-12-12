import SwiftUI

/// Media Hub for Spotify, YouTube, and YouTube Music with honest capability reporting and deep-link fallback.
public struct MediaView: View {
    @EnvironmentObject private var coordinator: AppCoordinator
    @EnvironmentObject private var mediaCoordinator: MediaCoordinator
    @EnvironmentObject private var preferences: UserPreferences

    @State private var searchQuery = ""

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    quickSearchCard

                    ForEach(MediaServiceType.allCases) { service in
                        serviceCard(for: service)
                    }

                    faizDevVideoShortcutCard
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .cockpitBackground()
            .navigationTitle("Media")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                mediaCoordinator.refreshCapabilities()
            }
        }
    }

    private var quickSearchCard: some View {
        GlassCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Search & Open in Preferred Service")
                    .font(CockpitTypography.cardTitle)
                    .foregroundStyle(ColorTokens.coolWhite)

                HStack(spacing: 8) {
                    TextField("Artist, song, podcast, or channel...", text: $searchQuery)
                        .textFieldStyle(.roundedBorder)
                        .submitLabel(.search)
                        .onSubmit { launchSearch(for: preferences.preferredMediaService) }

                    Button("Go") {
                        launchSearch(for: preferences.preferredMediaService)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(ColorTokens.electricBlue)
                    .disabled(searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                Picker("Preferred Service", selection: $preferences.preferredMediaService) {
                    ForEach(MediaServiceType.allCases) { service in
                        Text(service.displayName).tag(service)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
    }

    private func serviceCard(for service: MediaServiceType) -> some View {
        let state = mediaCoordinator.states[service]
        let installed = mediaCoordinator.installedApps[service] ?? false

        return GlassCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label(service.displayName, systemImage: service.systemImage)
                        .font(CockpitTypography.cardTitle)
                        .foregroundStyle(ColorTokens.coolWhite)
                    Spacer()
                    StatusBadge(
                        installed ? "App Installed" : "Web Fallback",
                        tone: installed ? .optimal : .neutral
                    )
                }

                if let state {
                    if let title = state.trackTitle {
                        Text(title)
                            .font(CockpitTypography.body)
                            .foregroundStyle(ColorTokens.coolWhite)
                        if let artist = state.artistName {
                            Text(artist)
                                .font(CockpitTypography.caption)
                                .foregroundStyle(ColorTokens.cyanNeon)
                        }
                    }

                    Text(state.capabilityMessage)
                        .font(CockpitTypography.caption)
                        .foregroundStyle(ColorTokens.subtleGrey)
                }

                HStack(spacing: 10) {
                    Button {
                        mediaCoordinator.openService(service)
                    } label: {
                        Label(installed ? "Open \(service.displayName)" : "Open Web", systemImage: "arrow.up.right.square")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(ColorTokens.electricBlue)

                    if !searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Button("Search Query") {
                            launchSearch(for: service)
                        }
                        .buttonStyle(.bordered)
                        .tint(ColorTokens.cyanNeon)
                    }
                }
            }
        }
    }

    private var faizDevVideoShortcutCard: some View {
        GlassCard(glowColor: ColorTokens.cyanNeon, neonIntensity: .subtle) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("FaizDev Video")
                        .font(CockpitTypography.cardTitle)
                        .foregroundStyle(ColorTokens.coolWhite)
                    Text("Official YouTube Data API search, embedded player, playlists, and AirPlay.")
                        .font(CockpitTypography.caption)
                        .foregroundStyle(ColorTokens.subtleGrey)
                }
                Spacer()
                Button("Open") {
                    coordinator.selectedTab = .video
                }
                .buttonStyle(.borderedProminent)
                .tint(ColorTokens.cyanNeon)
                .foregroundStyle(ColorTokens.midnightNavy)
            }
        }
    }

    private func launchSearch(for service: MediaServiceType) {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return }
        switch service {
        case .spotify:
            mediaCoordinator.openSpotifySearch(query: query)
        case .youtube:
            mediaCoordinator.openYouTubeSearchInApp(query: query)
        case .youtubeMusic:
            mediaCoordinator.openYouTubeMusicSearch(query: query)
        }
    }
}
