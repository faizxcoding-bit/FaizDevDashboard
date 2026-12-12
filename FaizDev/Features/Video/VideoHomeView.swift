import SwiftUI

/// Midnight Neon Glass FaizDev Video entertainment hub.
public struct VideoHomeView: View {
    @EnvironmentObject private var youtubeService: YouTubeService
    @EnvironmentObject private var videoHistoryManager: VideoHistoryManager
    @EnvironmentObject private var playlistManager: PlaylistManager

    @State private var quickSearch = ""
    @State private var navigateToSearch = false
    @State private var navigateToSettings = false
    @State private var showCreatePlaylist = false
    @State private var confirmClearWatchHistory = false

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    inAppBrowserLaunchCard
                    searchEntryCard
                    recentlyWatchedSection
                    savedPlaylistsSection
                    featuredSection
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .cockpitBackground()
            .navigationTitle("FaizDev Video")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        VideoSettingsView()
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .foregroundStyle(ColorTokens.cyanNeon)
                    }
                }
            }
            .navigationDestination(isPresented: $navigateToSearch) {
                YouTubeSearchView(initialQuery: quickSearch)
            }
            .navigationDestination(isPresented: $navigateToSettings) {
                VideoSettingsView()
            }
            .sheet(isPresented: $showCreatePlaylist) {
                CreatePlaylistSheet(playlistManager: playlistManager)
            }
            .confirmationDialog("Clear Watch History?", isPresented: $confirmClearWatchHistory, titleVisibility: .visible) {
                Button("Clear Watch History", role: .destructive) {
                    videoHistoryManager.clearWatchHistory()
                }
                Button("Cancel", role: .cancel) {}
            }
            .task {
                await youtubeService.loadFeaturedIfConfigured()
            }
        }
    }

    private var inAppBrowserLaunchCard: some View {
        GlassCard(level: .neon, padding: 14, glowColor: ColorTokens.electricBlue) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(ColorTokens.electricBlue.opacity(0.24))
                        .frame(width: 44, height: 44)
                    Image(systemName: "safari.fill")
                        .font(.title2)
                        .foregroundStyle(ColorTokens.cyanNeon)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("YouTube Web Browser")
                        .font(CockpitTypography.cardTitle)
                        .foregroundStyle(ColorTokens.iceWhite)
                    Text("Browse & watch YouTube directly inside FaizDev without leaving the cockpit.")
                        .font(CockpitTypography.microLabel)
                        .foregroundStyle(ColorTokens.secondaryText)
                }
                Spacer()
                NavigationLink {
                    InAppYouTubeBrowserView(
                        initialURL: URL(string: "https://m.youtube.com")!,
                        screenTitle: "YouTube"
                    )
                } label: {
                    Text("Open")
                        .font(CockpitTypography.caption.weight(.bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(
                            LinearGradient(
                                colors: [ColorTokens.electricBlue, ColorTokens.neonBlue],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .foregroundStyle(ColorTokens.iceWhite)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .strokeBorder(ColorTokens.cyanNeon.opacity(0.65), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var searchEntryCard: some View {
        GlassCard(level: .primary, padding: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(ColorTokens.cyanNeon)
                        TextField("Search YouTube via Official API...", text: $quickSearch)
                            .foregroundStyle(ColorTokens.iceWhite)
                            .submitLabel(.search)
                            .onSubmit { navigateToSearch = true }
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

                    Button("Search") {
                        navigateToSearch = true
                    }
                    .buttonStyle(.neonPrimaryCompact)
                }

                if !APIConfiguration.isYouTubeConfigured {
                    Text("YouTube Data API key not configured. Add key in Video Settings for native API search & featured feed.")
                        .font(CockpitTypography.microLabel)
                        .foregroundStyle(ColorTokens.statusWarning)
                }
            }
        }
    }

    private var recentlyWatchedSection: some View {
        GlassCard(level: .primary, padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("Recently Watched", systemImage: "clock.fill")
                        .font(CockpitTypography.cardTitle)
                        .foregroundStyle(ColorTokens.iceWhite)
                    Spacer()
                    if !videoHistoryManager.watchHistory.isEmpty {
                        Button("Clear") {
                            confirmClearWatchHistory = true
                        }
                        .font(CockpitTypography.caption)
                        .foregroundStyle(ColorTokens.statusCritical)
                    }
                }

                if videoHistoryManager.watchHistory.isEmpty {
                    Text("Videos you play in FaizDev Video appear here locally.")
                        .font(CockpitTypography.caption)
                        .foregroundStyle(ColorTokens.secondaryText)
                } else {
                    ForEach(videoHistoryManager.watchHistory.prefix(6), id: \.videoId) { record in
                        HStack {
                            NavigationLink {
                                YouTubePlayerView(video: record.toVideoItem())
                            } label: {
                                VideoThumbnailCard(video: record.toVideoItem()) {}
                                    .allowsHitTesting(false)
                            }
                            .buttonStyle(.plain)

                            Button {
                                videoHistoryManager.deleteWatchRecord(record)
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(ColorTokens.secondaryText)
                            }
                            .padding(.leading, 4)
                        }
                    }
                }
            }
        }
    }

    private var savedPlaylistsSection: some View {
        GlassCard(level: .primary, padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Label("Saved Local Playlists", systemImage: "list.bullet.rectangle.portrait")
                            .font(CockpitTypography.cardTitle)
                            .foregroundStyle(ColorTokens.iceWhite)
                        Text("Personal playlists stored locally on this device")
                            .font(CockpitTypography.microLabel)
                            .foregroundStyle(ColorTokens.secondaryText)
                    }
                    Spacer()
                    Button {
                        showCreatePlaylist = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(ColorTokens.cyanNeon)
                    }
                }

                if playlistManager.playlists.isEmpty {
                    Text("No local playlists yet. Tap + to create one.")
                        .font(CockpitTypography.caption)
                        .foregroundStyle(ColorTokens.secondaryText)
                } else {
                    ForEach(playlistManager.playlists, id: \.id) { playlist in
                        HStack {
                            NavigationLink {
                                PlaylistDetailView(playlist: playlist, playlistManager: playlistManager)
                            } label: {
                                HStack {
                                    Image(systemName: "folder.fill")
                                        .foregroundStyle(ColorTokens.cyanNeon)
                                    Text(playlist.name)
                                        .font(CockpitTypography.body)
                                        .foregroundStyle(ColorTokens.iceWhite)
                                    Spacer()
                                    Text("\(playlist.items.count)")
                                        .font(CockpitTypography.caption)
                                        .foregroundStyle(ColorTokens.secondaryText)
                                    Image(systemName: "chevron.right")
                                        .font(.caption2)
                                        .foregroundStyle(ColorTokens.secondaryText)
                                }
                                .padding(.vertical, 6)
                            }
                            .buttonStyle(.plain)

                            Button {
                                playlistManager.deletePlaylist(playlist)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption)
                                    .foregroundStyle(ColorTokens.statusCritical)
                            }
                            .padding(.leading, 8)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var featuredSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            CockpitSectionHeader("Featured (YouTube Data API)", systemImage: "sparkles.tv")

            if !youtubeService.isConfigured {
                EmptyStateView(
                    title: "API Key Required for Featured & Search",
                    message: "Add your YouTube Data API v3 key securely in Video Settings (stored in Device Keychain) or via Config/Secrets.xcconfig.",
                    systemImage: "key.fill",
                    actionTitle: "Configure API Key"
                ) {
                    navigateToSettings = true
                }
            } else if youtubeService.isLoadingFeatured {
                LoadingStateView(message: "Loading featured videos...")
            } else if let error = youtubeService.featuredError {
                ErrorStateView(title: "Featured Unavailable", message: error) {
                    Task { await youtubeService.loadFeaturedIfConfigured() }
                }
            } else if youtubeService.featuredVideos.isEmpty {
                EmptyStateView(
                    title: "No Featured Videos Loaded",
                    message: "Search for a topic above or retry loading popular videos.",
                    systemImage: "play.tv"
                )
            } else {
                ForEach(youtubeService.featuredVideos) { video in
                    NavigationLink {
                        YouTubePlayerView(video: video)
                    } label: {
                        VideoThumbnailCard(video: video) {}
                            .allowsHitTesting(false)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
