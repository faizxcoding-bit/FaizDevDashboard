import SwiftUI

/// Premium Midnight Neon Glass interactive controls, buttons, segmented bars, and section headers.
public enum NeonButtonVariant {
    case primary
    case secondary
    case destructive
}

public struct NeonGlassButtonStyle: ButtonStyle {
    let variant: NeonButtonVariant
    let compact: Bool

    public init(variant: NeonButtonVariant = .primary, compact: Bool = false) {
        self.variant = variant
        self.compact = compact
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(compact ? CockpitTypography.caption.weight(.semibold) : CockpitTypography.caption.weight(.bold))
            .foregroundStyle(foregroundColor)
            .padding(.horizontal, compact ? 12 : 16)
            .padding(.vertical, compact ? 7 : 10)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(backgroundFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: 1)
            )
            .shadow(color: shadowColor, radius: configuration.isPressed ? 4 : 10, x: 0, y: 4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }

    private var foregroundColor: Color {
        switch variant {
        case .primary: return ColorTokens.iceWhite
        case .secondary: return ColorTokens.cyanNeon
        case .destructive: return ColorTokens.iceWhite
        }
    }

    private var backgroundFill: LinearGradient {
        switch variant {
        case .primary:
            return LinearGradient(
                colors: [ColorTokens.electricBlue, ColorTokens.neonBlue.opacity(0.9)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .secondary:
            return LinearGradient(
                colors: [ColorTokens.deepBlue.opacity(0.85), ColorTokens.midnightNavy.opacity(0.9)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .destructive:
            return LinearGradient(
                colors: [ColorTokens.statusCritical.opacity(0.85), ColorTokens.statusCritical.opacity(0.65)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private var borderColor: Color {
        switch variant {
        case .primary: return ColorTokens.cyanNeon.opacity(0.65)
        case .secondary: return ColorTokens.electricBlue.opacity(0.45)
        case .destructive: return ColorTokens.statusCritical.opacity(0.7)
        }
    }

    private var shadowColor: Color {
        switch variant {
        case .primary: return ColorTokens.electricBlue.opacity(0.32)
        case .secondary: return ColorTokens.midnightBlack.opacity(0.4)
        case .destructive: return ColorTokens.statusCritical.opacity(0.25)
        }
    }
}

public extension ButtonStyle where Self == NeonGlassButtonStyle {
    static var neonPrimary: NeonGlassButtonStyle { NeonGlassButtonStyle(variant: .primary) }
    static var neonPrimaryCompact: NeonGlassButtonStyle { NeonGlassButtonStyle(variant: .primary, compact: true) }
    static var neonSecondary: NeonGlassButtonStyle { NeonGlassButtonStyle(variant: .secondary) }
    static var neonSecondaryCompact: NeonGlassButtonStyle { NeonGlassButtonStyle(variant: .secondary, compact: true) }
    static var neonDestructive: NeonGlassButtonStyle { NeonGlassButtonStyle(variant: .destructive) }
    static var neonDestructiveCompact: NeonGlassButtonStyle { NeonGlassButtonStyle(variant: .destructive, compact: true) }
}

/// Custom Midnight Neon Glass segmented selector preserving standard binding behavior.
public struct NeonSegmentedSelector<Option: Identifiable & Hashable>: View {
    let options: [Option]
    @Binding var selection: Option
    let titleForOption: (Option) -> String

    public init(
        options: [Option],
        selection: Binding<Option>,
        titleForOption: @escaping (Option) -> String
    ) {
        self.options = options
        self._selection = selection
        self.titleForOption = titleForOption
    }

    public var body: some View {
        HStack(spacing: 4) {
            ForEach(options) { option in
                let isSelected = selection == option
                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                        selection = option
                    }
                } label: {
                    Text(titleForOption(option))
                        .font(CockpitTypography.caption.weight(isSelected ? .bold : .medium))
                        .foregroundStyle(isSelected ? ColorTokens.iceWhite : ColorTokens.secondaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(isSelected ? ColorTokens.electricBlue.opacity(0.34) : Color.clear)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(isSelected ? ColorTokens.cyanNeon.opacity(0.75) : Color.clear, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(ColorTokens.midnightBlack.opacity(0.65))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(ColorTokens.electricBlue.opacity(0.22), lineWidth: 0.8)
        )
    }
}

/// Consistent section header for grouped glass cards across screens.
public struct CockpitSectionHeader: View {
    let title: String
    let systemImage: String?

    public init(_ title: String, systemImage: String? = nil) {
        self.title = title
        self.systemImage = systemImage
    }

    public var body: some View {
        HStack(spacing: 6) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(ColorTokens.cyanNeon)
            }
            Text(title.uppercased())
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .tracking(0.8)
                .foregroundStyle(ColorTokens.secondaryText)
            Spacer()
        }
        .padding(.horizontal, 4)
    }
}
