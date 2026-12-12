import SwiftUI

/// Translucent Midnight Blue glassmorphic container card used across all dashboard screens.
public struct GlassCard<Content: View>: View {
    let cornerRadius: CGFloat
    let padding: CGFloat
    let glowColor: Color?
    let neonIntensity: NeonIntensity
    @ViewBuilder let content: () -> Content

    public init(
        cornerRadius: CGFloat = MidnightTheme.cornerRadiusLarge,
        padding: CGFloat = 16,
        glowColor: Color? = nil,
        neonIntensity: NeonIntensity = .subtle,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.cornerRadius = cornerRadius
        self.padding = padding
        self.glowColor = glowColor
        self.neonIntensity = neonIntensity
        self.content = content
    }

    public var body: some View {
        content()
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(ColorTokens.glassFill)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(MidnightTheme.glassBorderGradient, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.36), radius: 14, x: 0, y: 8)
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
