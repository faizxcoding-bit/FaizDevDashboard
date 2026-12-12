import SwiftUI

/// Premium Midnight Neon Glass thumbnail card for FaizDev Video items.
public struct VideoThumbnailCard: View {
    let video: YouTubeVideoItem
    let onSelect: () -> Void

    public init(video: YouTubeVideoItem, onSelect: @escaping () -> Void) {
        self.video = video
        self.onSelect = onSelect
    }

    public var body: some View {
        Button(action: onSelect) {
            GlassCard(level: .secondary, cornerRadius: MidnightTheme.cornerRadiusMedium, padding: 10) {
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
                        .frame(width: 138, height: 78)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .strokeBorder(ColorTokens.electricBlue.opacity(0.30), lineWidth: 0.8)
                        )

                        if let duration = video.durationFormatted {
                            Text(duration)
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(ColorTokens.iceWhite)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(ColorTokens.midnightBlack.opacity(0.84))
                                .clipShape(RoundedRectangle(cornerRadius: 5))
                                .padding(4)
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(video.title)
                            .font(CockpitTypography.cardTitle)
                            .foregroundStyle(ColorTokens.iceWhite)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)

                        Text(video.channelTitle)
                            .font(CockpitTypography.caption)
                            .foregroundStyle(ColorTokens.cyanNeon)
                            .lineLimit(1)

                        if let published = video.publishedAt {
                            Text(published.formatted(date: .abbreviated, time: .omitted))
                                .font(CockpitTypography.microLabel)
                                .foregroundStyle(ColorTokens.secondaryText)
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
            .fill(ColorTokens.deepBlue)
            .overlay(
                Image(systemName: "play.rectangle.fill")
                    .font(.title2)
                    .foregroundStyle(ColorTokens.secondaryText)
            )
    }
}
