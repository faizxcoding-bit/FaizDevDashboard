import SwiftUI

public enum StatusTone {
    case optimal
    case warning
    case critical
    case neutral
    case accent

    var color: Color {
        switch self {
        case .optimal: return ColorTokens.statusOptimal
        case .warning: return ColorTokens.statusWarning
        case .critical: return ColorTokens.statusCritical
        case .neutral: return ColorTokens.subtleGrey
        case .accent: return ColorTokens.cyanNeon
        }
    }
}

/// Compact pill badge indicating live signal, source, or capability state.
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
        HStack(spacing: 6) {
            Circle()
                .fill(tone.color)
                .frame(width: 7, height: 7)
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(tone.color)
            }
            Text(title)
                .font(CockpitTypography.microLabel)
                .foregroundStyle(ColorTokens.coolWhite)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            Capsule()
                .fill(tone.color.opacity(0.16))
        )
        .overlay(
            Capsule()
                .strokeBorder(tone.color.opacity(0.45), lineWidth: 0.8)
        )
    }
}
