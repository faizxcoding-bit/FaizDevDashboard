import SwiftUI

/// Premium automotive launch splash screen shown briefly on initial startup.
public struct SplashView: View {
    @State private var pulse = false

    public init() {}

    public var body: some View {
        ZStack {
            MidnightTheme.backgroundGradient
                .ignoresSafeArea()

            VStack(spacing: 20) {
                ZStack {
                    Circle()
                        .fill(ColorTokens.electricBlue.opacity(0.22))
                        .frame(width: 132, height: 132)
                        .scaleEffect(pulse ? 1.08 : 0.94)
                        .animation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true), value: pulse)

                    Circle()
                        .strokeBorder(MidnightTheme.accentGradient, lineWidth: 2.5)
                        .frame(width: 104, height: 104)

                    Image(systemName: "gauge.with.needle.fill")
                        .font(.system(size: 44, weight: .semibold))
                        .foregroundStyle(ColorTokens.cyanNeon)
                        .neonGlow(color: ColorTokens.cyanNeon, intensity: .balanced)
                }

                VStack(spacing: 6) {
                    Text("FaizDev")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundStyle(ColorTokens.coolWhite)

                    Text("Drive Smart. Live Connected.")
                        .font(CockpitTypography.caption)
                        .foregroundStyle(ColorTokens.cyanNeon)
                        .tracking(1.1)
                }
            }
        }
        .onAppear {
            pulse = true
        }
    }
}
