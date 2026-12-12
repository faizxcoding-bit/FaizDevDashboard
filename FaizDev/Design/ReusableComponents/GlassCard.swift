import SwiftUI

/// Four-tier HD glassmorphism hierarchy for Midnight Neon Glass.
public enum GlassLevel {
    /// Main dashboard cards and primary telemetry panels.
    case primary
    /// Nested info panels, secondary tiles, and list items.
    case secondary
    /// Floating navigation bars, overlays, and modal toolbars.
    case floating
    /// Active states, hero instruments, and highlighted interactive cards.
    case neon

    var tintFill: Color {
        switch self {
        case .primary: return ColorTokens.glassPrimaryFill
        case .secondary: return ColorTokens.glassSecondaryFill
        case .floating: return ColorTokens.glassFloatingFill
        case .neon: return ColorTokens.glassNeonFill
        }
    }

    var borderGradient: LinearGradient {
        switch self {
        case .primary: return MidnightTheme.primaryBorderGradient
        case .secondary:
            return LinearGradient(
                colors: [ColorTokens.iceWhite.opacity(0.12), ColorTokens.electricBlue.opacity(0.18)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .floating:
            return LinearGradient(
                colors: [ColorTokens.cyanNeon.opacity(0.32), ColorTokens.electricBlue.opacity(0.30)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .neon: return MidnightTheme.neonBorderGradient
        }
    }

    var shadowColor: Color {
        switch self {
        case .primary: return ColorTokens.midnightBlack.opacity(0.55)
        case .secondary: return ColorTokens.midnightBlack.opacity(0.40)
        case .floating: return ColorTokens.electricBlue.opacity(0.22)
        case .neon: return ColorTokens.electricBlue.opacity(0.28)
        }
    }
}

/// Layered HD glassmorphic container card with controlled translucency, inner specular highlight, and soft blue shadow.
public struct GlassCard<Content: View>: View {
    let level: GlassLevel
    let cornerRadius: CGFloat
    let padding: CGFloat
    let glowColor: Color?
    let neonIntensity: NeonIntensity
    @ViewBuilder let content: () -> Content

    public init(
        level: GlassLevel = .primary,
        cornerRadius: CGFloat = MidnightTheme.cornerRadiusLarge,
        padding: CGFloat = 16,
        glowColor: Color? = nil,
        neonIntensity: NeonIntensity = .subtle,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.level = level
        self.cornerRadius = cornerRadius
        self.padding = padding
        self.glowColor = glowColor
        self.neonIntensity = neonIntensity
        self.content = content
    }

    public var body: some View {
        let resolvedLevel: GlassLevel = glowColor != nil && level == .primary ? .neon : level
        content()
            .padding(padding)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(resolvedLevel.tintFill)
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [ColorTokens.iceWhite.opacity(0.06), .clear],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(resolvedLevel.borderGradient, lineWidth: resolvedLevel == .neon ? 1.2 : 0.9)
            )
            .shadow(color: resolvedLevel.shadowColor, radius: 16, x: 0, y: 8)
            .modifier(OptionalGlowModifier(color: glowColor, intensity: neonIntensity))
    }
}

private struct OptionalGlowModifier: ViewModifier {
    let color: Color?
    let intensity: NeonIntensity

    func body(content: Content) -> some View {
        if let color {
            content.neonGlow(color: color, intensity: intensity)
        } else {
            content
        }
    }
}
