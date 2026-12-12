import SwiftUI

/// Midnight Neon Glass HD backgrounds, borders, shadows, and restrained ambient lighting.
public enum MidnightTheme {
    public static let cornerRadiusLarge: CGFloat = 24
    public static let cornerRadiusMedium: CGFloat = 18
    public static let cornerRadiusSmall: CGFloat = 13

    public static let backgroundGradient = LinearGradient(
        colors: [
            ColorTokens.midnightBlack,
            ColorTokens.midnightNavy,
            ColorTokens.deepBlue,
            ColorTokens.midnightBlack
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let accentGradient = LinearGradient(
        colors: [ColorTokens.electricBlue, ColorTokens.cyanNeon],
        startPoint: .leading,
        endPoint: .trailing
    )

    public static let neonRingGradient = AngularGradient(
        gradient: Gradient(colors: [
            ColorTokens.neonBlue,
            ColorTokens.electricBlue,
            ColorTokens.cyanNeon,
            ColorTokens.electricBlue
        ]),
        center: .center
    )

    public static let primaryBorderGradient = LinearGradient(
        colors: [ColorTokens.glassHighlightTop, ColorTokens.glassBorderSubtle, ColorTokens.glassBorderBottom],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let neonBorderGradient = LinearGradient(
        colors: [ColorTokens.cyanNeon.opacity(0.75), ColorTokens.electricBlue.opacity(0.55), ColorTokens.cyanNeon.opacity(0.30)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

/// Deep HD midnight-blue cockpit canvas with restrained ambient radial lighting.
public struct CockpitBackgroundModifier: ViewModifier {
    public func body(content: Content) -> some View {
        ZStack {
            MidnightTheme.backgroundGradient
                .ignoresSafeArea()

            // Upper atmospheric electric blue glow
            RadialGradient(
                colors: [ColorTokens.electricBlue.opacity(0.18), ColorTokens.deepBlue.opacity(0.06), .clear],
                center: UnitPoint(x: 0.5, y: 0.08),
                startRadius: 16,
                endRadius: 460
            )
            .ignoresSafeArea()

            // Subtle lower-right cyan horizon sheen for depth
            RadialGradient(
                colors: [ColorTokens.cyanNeon.opacity(0.07), .clear],
                center: UnitPoint(x: 0.85, y: 0.88),
                startRadius: 10,
                endRadius: 340
            )
            .ignoresSafeArea()

            content
        }
        .preferredColorScheme(.dark)
    }
}

public struct NeonGlowModifier: ViewModifier {
    let color: Color
    let intensity: NeonIntensity

    public func body(content: Content) -> some View {
        content
            .shadow(color: color.opacity(intensity.primaryOpacity * 0.72), radius: intensity.blurRadius, x: 0, y: 2)
    }
}

public extension View {
    func cockpitBackground() -> some View {
        modifier(CockpitBackgroundModifier())
    }

    func neonGlow(color: Color = ColorTokens.cyanNeon, intensity: NeonIntensity = .balanced) -> some View {
        modifier(NeonGlowModifier(color: color, intensity: intensity))
    }
}
