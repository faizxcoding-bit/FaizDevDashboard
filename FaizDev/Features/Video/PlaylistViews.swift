import SwiftUI

/// Personal local playlist browser & editor (explicitly separate from YouTube account playlists).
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
            Form {
                Section("Personal Local Playlist") {
                    TextField("Playlist name", text: $name)
                }
            }
            .scrollContentBackground(.hidden)
            .cockpitBackground()
            .navigationTitle("New Playlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Create") {
                        _ = playlistManager.createPlaylist(name: name)
                        dismiss()
                    }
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
            List {
                Section("Create & Add") {
                    HStack {
                        TextField("New local playlist name", text: $newPlaylistName)
                        Button("Add") {
                            if let created = playlistManager.createPlaylist(name: newPlaylistName) {
                                playlistManager.addVideo(video, to: created)
                                dismiss()
                            }
                        }
                        .disabled(newPlaylistName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    .listRowBackground(ColorTokens.surfaceNavy.opacity(0.6))
                }

                if !playlistManager.playlists.isEmpty {
                    Section("Personal Local Playlists") {
                        ForEach(playlistManager.playlists, id: \.id) { playlist in
                            Button {
                                playlistManager.addVideo(video, to: playlist)
                                dismiss()
                            } label: {
                                HStack {
                                    Label(playlist.name, systemImage: "folder.fill")
                                        .foregroundStyle(ColorTokens.coolWhite)
                                    Spacer()
                                    Text("\(playlist.items.count) videos")
                                        .font(CockpitTypography.microLabel)
                                        .foregroundStyle(ColorTokens.subtleGrey)
                                }
                            }
                            .listRowBackground(ColorTokens.surfaceNavy.opacity(0.6))
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .cockpitBackground()
            .navigationTitle("Save to Playlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
