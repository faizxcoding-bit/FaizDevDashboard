import SwiftUI

public enum StatusTone {
    case optimal
    case warning
    case critical
    case neutral
    case accent

    var color: Color {
        switch self {
        case .optimal: return ColorTokens.statusConnected
        case .warning: return ColorTokens.statusWarning
        case .critical: return ColorTokens.statusCritical
        case .neutral: return ColorTokens.secondaryText
        case .accent: return ColorTokens.cyanNeon
        }
    }
}

/// Compact Midnight Neon Glass pill badge indicating live signal, source, or capability state.
public struct StatusBadge: View {
    let title: String
    let systemImage: String?
    let tone: StatusTone

    public init(_ title: String, systemImage: String? = nil, tone: StatusTone = .neutral) {
        self.title = title
        self.systemImage = systemImage
        self.tone = tone
    }

    public var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(tone.color)
                .frame(width: 6, height: 6)
                .shadow(color: tone == .neutral ? .clear : tone.color.opacity(0.65), radius: 3)
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(tone.color)
            }
            Text(title)
                .font(CockpitTypography.microLabel)
                .foregroundStyle(ColorTokens.iceWhite)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            Capsule()
                .fill(tone.color.opacity(0.15))
                .overlay(
                    Capsule().fill(ColorTokens.midnightBlack.opacity(0.25))
                )
        )
        .overlay(
            Capsule()
                .strokeBorder(tone.color.opacity(0.50), lineWidth: 0.85)
        )
    }
}
