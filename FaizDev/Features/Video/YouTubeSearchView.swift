import SwiftUI

/// Midnight Neon Glass YouTube Data API v3 search view with pagination and search history.
public struct YouTubeSearchView: View {
    @EnvironmentObject private var youtubeService: YouTubeService
    @EnvironmentObject private var videoHistoryManager: VideoHistoryManager

    @State private var query: String
    @State private var results: [YouTubeVideoItem] = []
    @State private var nextPageToken: String?
    @State private var isLoading = false
    @State private var isLoadingMore = false
    @State private var errorMessage: String?
    @State private var hasSearched = false
    @State private var confirmClearSearch = false

    public init(initialQuery: String = "") {
        _query = State(initialValue: initialQuery)
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                searchBar

                if !videoHistoryManager.searchHistory.isEmpty && !hasSearched {
                    searchHistorySection
                }

                if isLoading {
                    LoadingStateView(message: "Searching YouTube Data API v3...")
                } else if let errorMessage {
                    ErrorStateView(title: "YouTube Search Error", message: errorMessage) {
                        Task { await executeSearch(reset: true) }
                    }
                } else if hasSearched && results.isEmpty {
                    EmptyStateView(
                        title: "No Videos Found",
                        message: "Try a different keyword.",
                        systemImage: "magnifyingglass"
                    )
                } else {
                    ForEach(results) { video in
                        NavigationLink {
                            YouTubePlayerView(video: video)
                        } label: {
                            VideoThumbnailCard(video: video) {}
                                .allowsHitTesting(false)
                        }
                        .buttonStyle(.plain)
                    }

                    if nextPageToken != nil {
                        Button {
                            Task { await executeSearch(reset: false) }
                        } label: {
                            if isLoadingMore {
                                ProgressView().tint(ColorTokens.cyanNeon)
                            } else {
                                Text("Load More Results")
                            }
                        }
                        .buttonStyle(.neonSecondary)
                    }
                }
            }
            .padding(16)
        }
        .cockpitBackground()
        .navigationTitle("Search YouTube")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .task {
            if !query.isEmpty && !hasSearched {
                await executeSearch(reset: true)
            }
        }
        .confirmationDialog("Clear Search History?", isPresented: $confirmClearSearch, titleVisibility: .visible) {
            Button("Clear Search History", role: .destructive) {
                videoHistoryManager.clearSearchHistory()
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var searchBar: some View {
        GlassCard(level: .primary, padding: 10) {
            HStack(spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(ColorTokens.cyanNeon)
                    TextField("Search YouTube videos...", text: $query)
                        .foregroundStyle(ColorTokens.iceWhite)
                        .submitLabel(.search)
                        .onSubmit {
                            Task { await executeSearch(reset: true) }
                        }
                    if !query.isEmpty {
                        Button {
                            query = ""
                            hasSearched = false
                            results = []
                            errorMessage = nil
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(ColorTokens.secondaryText)
                        }
                    }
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
                    Task { await executeSearch(reset: true) }
                }
                .buttonStyle(.neonPrimaryCompact)
                .disabled(query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
    }

    private var searchHistorySection: some View {
        GlassCard(level: .primary, padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    CockpitSectionHeader("Recent Searches", systemImage: "clock.arrow.circlepath")
                    Button("Clear") {
                        confirmClearSearch = true
                    }
                    .font(CockpitTypography.caption)
                    .foregroundStyle(ColorTokens.statusCritical)
                }

                ForEach(videoHistoryManager.searchHistory, id: \.query) { entry in
                    HStack {
                        Button {
                            query = entry.query
                            Task { await executeSearch(reset: true) }
                        } label: {
                            HStack {
                                Image(systemName: "clock.arrow.circlepath")
                                    .foregroundStyle(ColorTokens.cyanNeon)
                                Text(entry.query)
                                    .foregroundStyle(ColorTokens.iceWhite)
                                Spacer()
                            }
                        }
                        .buttonStyle(.plain)

                        Button {
                            videoHistoryManager.deleteSearchEntry(entry)
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption)
                                .foregroundStyle(ColorTokens.secondaryText)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    private func executeSearch(reset: Bool) async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        if reset {
            isLoading = true
            errorMessage = nil
            results = []
            nextPageToken = nil
            videoHistoryManager.recordSearch(query: trimmed)
        } else {
            isLoadingMore = true
        }
        hasSearched = true

        do {
            let page = try await youtubeService.searchVideos(query: trimmed, pageToken: reset ? nil : nextPageToken)
            if reset {
                results = page.items
            } else {
                results.append(contentsOf: page.items)
            }
            nextPageToken = page.nextPageToken
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
        isLoadingMore = false
    }
}
