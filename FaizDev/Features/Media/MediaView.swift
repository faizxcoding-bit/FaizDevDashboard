import SwiftUI

/// Midnight Neon Glass Media Hub for Spotify, YouTube, and YouTube Music.
public struct MediaView: View {
    @EnvironmentObject private var coordinator: AppCoordinator
    @EnvironmentObject private var mediaCoordinator: MediaCoordinator
    @EnvironmentObject private var preferences: UserPreferences

    @State private var searchQuery = ""
    @State private var inAppBrowserTarget: BrowserLaunchTarget?

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    quickSearchCard

                    CockpitSectionHeader("Connected Audio & Video Services", systemImage: "hifispeaker.2.fill")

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
            .toolbarColorScheme(.dark, for: .navigationBar)
            .navigationDestination(item: $inAppBrowserTarget) { target in
                InAppYouTubeBrowserView(initialURL: target.url, screenTitle: target.title)
            }
            .onAppear {
                mediaCoordinator.refreshCapabilities()
            }
        }
    }

    private var quickSearchCard: some View {
        GlassCard(level: .primary, padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                Label("Search Media", systemImage: "magnifyingglass")
                    .font(CockpitTypography.cardTitle)
                    .foregroundStyle(ColorTokens.iceWhite)

                HStack(spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(ColorTokens.cyanNeon)
                        TextField("Artist, song, podcast, or channel...", text: $searchQuery)
                            .foregroundStyle(ColorTokens.iceWhite)
                            .submitLabel(.search)
                            .onSubmit { launchSearch(for: preferences.preferredMediaService) }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(ColorTokens.midnightBlack.opacity(0.65))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(ColorTokens.electricBlue.opacity(0.28), lineWidth: 0.9)
                    )

                    Button("Go") {
                        launchSearch(for: preferences.preferredMediaService)
                    }
                    .buttonStyle(.neonPrimaryCompact)
                    .disabled(searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                NeonSegmentedSelector(
                    options: MediaServiceType.allCases,
                    selection: $preferences.preferredMediaService,
                    titleForOption: { $0.displayName }
                )
            }
        }
    }

    private func serviceCard(for service: MediaServiceType) -> some View {
        let state = mediaCoordinator.states[service]
        let installed = mediaCoordinator.installedApps[service] ?? false
        let isPreferred = preferences.preferredMediaService == service

        return GlassCard(
            level: isPreferred ? .neon : .primary,
            padding: 14,
            glowColor: isPreferred ? ColorTokens.electricBlue : nil
        ) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(ColorTokens.deepBlue.opacity(0.85))
                            .frame(width: 42, height: 42)
                        Image(systemName: service.systemImage)
                            .font(.title3)
                            .foregroundStyle(ColorTokens.cyanNeon)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(service.displayName)
                            .font(CockpitTypography.cardTitle)
                            .foregroundStyle(ColorTokens.iceWhite)
                        if let title = state?.trackTitle {
                            Text(title)
                                .font(CockpitTypography.caption)
                                .foregroundStyle(ColorTokens.cyanNeon)
                        }
                    }

                    Spacer()

                    StatusBadge(
                        service == .spotify ? (installed ? "App Installed" : "Web Fallback") : "In-App Ready",
                        tone: (service != .spotify || installed) ? .optimal : .neutral
                    )
                }

                if let state {
                    if let artist = state.artistName {
                        Text(artist)
                            .font(CockpitTypography.caption)
                            .foregroundStyle(ColorTokens.cyanNeon)
                    }

                    Text(state.capabilityMessage)
                        .font(CockpitTypography.caption)
                        .foregroundStyle(ColorTokens.secondaryText)
                }

                HStack(spacing: 10) {
                    if service == .youtube || service == .youtubeMusic {
                        Button {
                            let targetURL = service == .youtube
                                ? URL(string: "https://m.youtube.com")!
                                : URL(string: "https://music.youtube.com")!
                            inAppBrowserTarget = BrowserLaunchTarget(url: targetURL, title: service.displayName)
                        } label: {
                            Label("Open In-App", systemImage: "safari.fill")
                        }
                        .buttonStyle(.neonPrimaryCompact)

                        if installed {
                            Button("External App") {
                                mediaCoordinator.openService(service)
                            }
                            .buttonStyle(.neonSecondaryCompact)
                        }
                    } else {
                        Button {
                            mediaCoordinator.openService(service)
                        } label: {
                            Label(installed ? "Open \(service.displayName)" : "Open Web", systemImage: "arrow.up.right.square")
                        }
                        .buttonStyle(.neonPrimaryCompact)
                    }

                    if !searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Button("Search") {
                            launchSearch(for: service)
                        }
                        .buttonStyle(.neonSecondaryCompact)
                    }
                }
            }
        }
    }

    private var faizDevVideoShortcutCard: some View {
        GlassCard(level: .neon, glowColor: ColorTokens.electricBlue, neonIntensity: .subtle) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("FaizDev Video")
                        .font(CockpitTypography.cardTitle)
                        .foregroundStyle(ColorTokens.iceWhite)
                    Text("In-app YouTube browser, official Data API search, embedded player, playlists & AirPlay.")
                        .font(CockpitTypography.caption)
                        .foregroundStyle(ColorTokens.secondaryText)
                }
                Spacer()
                Button("Open") {
                    coordinator.selectedTab = .video
                }
                .buttonStyle(.neonPrimaryCompact)
            }
        }
    }

    private func launchSearch(for service: MediaServiceType) {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return }
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        switch service {
        case .spotify:
            mediaCoordinator.openSpotifySearch(query: query)
        case .youtube:
            if let url = URL(string: "https://m.youtube.com/results?search_query=\(encoded)") {
                inAppBrowserTarget = BrowserLaunchTarget(url: url, title: "YouTube Search")
            }
        case .youtubeMusic:
            if let url = URL(string: "https://music.youtube.com/search?q=\(encoded)") {
                inAppBrowserTarget = BrowserLaunchTarget(url: url, title: "YouTube Music")
            }
        }
    }
}

private struct BrowserLaunchTarget: Identifiable, Hashable {
    let id = UUID()
    let url: URL
    let title: String
}
