import SwiftUI

/// Midnight Neon Glass personal local playlist browser & editor.
public struct PlaylistDetailView: View {
    let playlist: SavedVideoPlaylist
    @ObservedObject var playlistManager: PlaylistManager

    @State private var showRenameAlert = false
    @State private var draftName = ""

    public init(playlist: SavedVideoPlaylist, playlistManager: PlaylistManager) {
        self.playlist = playlist
        self.playlistManager = playlistManager
    }

    private var sortedItems: [SavedPlaylistItem] {
        playlist.items.sorted { $0.sortOrder < $1.sortOrder }
    }

    public var body: some View {
        Group {
            if sortedItems.isEmpty {
                ScrollView {
                    EmptyStateView(
                        title: "Playlist Empty",
                        message: "Open any video in FaizDev Video and tap Save to add it to this personal local playlist.",
                        systemImage: "music.note.list"
                    )
                    .padding(16)
                }
            } else {
                List {
                    ForEach(sortedItems, id: \.id) { item in
                        NavigationLink {
                            YouTubePlayerView(video: item.toVideoItem())
                        } label: {
                            VideoThumbnailCard(video: item.toVideoItem()) {}
                                .allowsHitTesting(false)
                        }
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                playlistManager.removeItem(item, from: playlist)
                            } label: {
                                Label("Remove", systemImage: "trash")
                            }
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .cockpitBackground()
        .navigationTitle(playlist.name)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Rename") {
                    draftName = playlist.name
                    showRenameAlert = true
                }
                .foregroundStyle(ColorTokens.cyanNeon)
            }
        }
        .alert("Rename Local Playlist", isPresented: $showRenameAlert) {
            TextField("Playlist name", text: $draftName)
            Button("Save") {
                playlistManager.renamePlaylist(playlist, newName: draftName)
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}

public struct CreatePlaylistSheet: View {
    @ObservedObject var playlistManager: PlaylistManager
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""

    public init(playlistManager: PlaylistManager) {
        self.playlistManager = playlistManager
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    GlassCard(level: .primary) {
                        VStack(alignment: .leading, spacing: 10) {
                            CockpitSectionHeader("Personal Local Playlist", systemImage: "folder.badge.plus")
                            TextField("Playlist name", text: $name)
                                .foregroundStyle(ColorTokens.iceWhite)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(ColorTokens.midnightBlack.opacity(0.65))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(ColorTokens.electricBlue.opacity(0.35), lineWidth: 0.9)
                                )
                        }
                    }
                }
                .padding(16)
            }
            .cockpitBackground()
            .navigationTitle("New Playlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(ColorTokens.secondaryText)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Create") {
                        _ = playlistManager.createPlaylist(name: name)
                        dismiss()
                    }
                    .foregroundStyle(ColorTokens.cyanNeon)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

public struct AddToPlaylistSheet: View {
    let video: YouTubeVideoItem
    @ObservedObject var playlistManager: PlaylistManager
    @Environment(\.dismiss) private var dismiss
    @State private var newPlaylistName = ""

    public init(video: YouTubeVideoItem, playlistManager: PlaylistManager) {
        self.video = video
        self.playlistManager = playlistManager
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    GlassCard(level: .primary) {
                        VStack(alignment: .leading, spacing: 10) {
                            CockpitSectionHeader("Create & Add", systemImage: "plus.circle")
                            HStack(spacing: 8) {
                                TextField("New local playlist name", text: $newPlaylistName)
                                    .foregroundStyle(ColorTokens.iceWhite)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(ColorTokens.midnightBlack.opacity(0.65))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .strokeBorder(ColorTokens.electricBlue.opacity(0.3), lineWidth: 0.9)
                                    )

                                Button("Add") {
                                    if let created = playlistManager.createPlaylist(name: newPlaylistName) {
                                        playlistManager.addVideo(video, to: created)
                                        dismiss()
                                    }
                                }
                                .buttonStyle(.neonPrimaryCompact)
                                .disabled(newPlaylistName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            }
                        }
                    }

                    if !playlistManager.playlists.isEmpty {
                        GlassCard(level: .primary) {
                            VStack(alignment: .leading, spacing: 10) {
                                CockpitSectionHeader("Personal Local Playlists", systemImage: "folder.fill")
                                ForEach(playlistManager.playlists, id: \.id) { playlist in
                                    Button {
                                        playlistManager.addVideo(video, to: playlist)
                                        dismiss()
                                    } label: {
                                        HStack {
                                            Label(playlist.name, systemImage: "folder.fill")
                                                .foregroundStyle(ColorTokens.iceWhite)
                                            Spacer()
                                            Text("\(playlist.items.count) videos")
                                                .font(CockpitTypography.microLabel)
                                                .foregroundStyle(ColorTokens.secondaryText)
                                        }
                                        .padding(.vertical, 6)
                                    }
                                    .buttonStyle(.plain)
                                    if playlist.id != playlistManager.playlists.last?.id {
                                        Divider().overlay(ColorTokens.electricBlue.opacity(0.16))
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .cockpitBackground()
            .navigationTitle("Save to Playlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(ColorTokens.cyanNeon)
                }
            }
        }
    }
}
