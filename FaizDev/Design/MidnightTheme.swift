import SwiftUI

/// Theme tokens, gradients, and view modifiers for the Midnight Blue cockpit aesthetic.
public enum MidnightTheme {
    public static let cornerRadiusLarge: CGFloat = 24
    public static let cornerRadiusMedium: CGFloat = 16
    public static let cornerRadiusSmall: CGFloat = 12

    public static let backgroundGradient = LinearGradient(
        colors: [
            ColorTokens.midnightNavy,
            ColorTokens.deepBlue,
            Color(red: 0.020, green: 0.055, blue: 0.125)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let accentGradient = LinearGradient(
        colors: [ColorTokens.electricBlue, ColorTokens.cyanNeon],
        startPoint: .leading,
        endPoint: .trailing
    )

    public static let glassBorderGradient = LinearGradient(
        colors: [ColorTokens.glassBorderTop, ColorTokens.glassBorderBottom],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

public struct CockpitBackgroundModifier: ViewModifier {
    public func body(content: Content) -> some View {
        ZStack {
            MidnightTheme.backgroundGradient
                .ignoresSafeArea()
            RadialGradient(
                colors: [ColorTokens.electricBlue.opacity(0.16), .clear],
                center: .top,
                startRadius: 20,
                endRadius: 420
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
            .shadow(color: color.opacity(intensity.primaryOpacity), radius: intensity.blurRadius, x: 0, y: 0)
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
