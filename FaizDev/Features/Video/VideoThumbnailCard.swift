import SwiftUI

/// Clean thumbnail card for YouTube video items (featured, search results, watch history, playlists).
public struct VideoThumbnailCard: View {
    let video: YouTubeVideoItem
    let onSelect: () -> Void

    public init(video: YouTubeVideoItem, onSelect: @escaping () -> Void) {
        self.video = video
        self.onSelect = onSelect
    }

    public var body: some View {
        Button(action: onSelect) {
            GlassCard(cornerRadius: MidnightTheme.cornerRadiusMedium, padding: 10) {
                HStack(spacing: 12) {
                    ZStack(alignment: .bottomTrailing) {
                        AsyncImage(url: video.thumbnailURL) { phase in
                            switch phase {
                            case .success(let image):
                                image
                                    .resizable()
                                    .scaledToFill()
                            case .failure:
                                thumbnailPlaceholder
                            case .empty:
                                ZStack {
                                    thumbnailPlaceholder
                                    ProgressView().tint(ColorTokens.cyanNeon)
                                }
                            @unknown default:
                                thumbnailPlaceholder
                            }
                        }
                        .frame(width: 132, height: 76)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                        if let duration = video.durationFormatted {
                            Text(duration)
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Color.black.opacity(0.78))
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                                .padding(4)
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(video.title)
                            .font(CockpitTypography.cardTitle)
                            .foregroundStyle(ColorTokens.coolWhite)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)

                        Text(video.channelTitle)
                            .font(CockpitTypography.caption)
                            .foregroundStyle(ColorTokens.cyanNeon)
                            .lineLimit(1)

                        if let published = video.publishedAt {
                            Text(published.formatted(date: .abbreviated, time: .omitted))
                                .font(CockpitTypography.microLabel)
                                .foregroundStyle(ColorTokens.subtleGrey)
                        }

                        if !video.isEmbeddable {
                            StatusBadge("Embed Restricted", tone: .warning)
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var thumbnailPlaceholder: some View {
        Rectangle()
            .fill(ColorTokens.surfaceNavy)
            .overlay(
                Image(systemName: "play.rectangle.fill")
                    .font(.title2)
                    .foregroundStyle(ColorTokens.subtleGrey)
            )
    }
}
