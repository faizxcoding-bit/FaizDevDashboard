import SwiftUI

/// Restrained futuristic Midnight Neon Glass launch splash screen.
public struct SplashView: View {
    @State private var appeared = false

    public init() {}

    public var body: some View {
        ZStack {
            MidnightTheme.backgroundGradient
                .ignoresSafeArea()

            RadialGradient(
                colors: [ColorTokens.electricBlue.opacity(0.24), .clear],
                center: .center,
                startRadius: 20,
                endRadius: 260
            )
            .ignoresSafeArea()

            VStack(spacing: 22) {
                ZStack {
                    Circle()
                        .strokeBorder(ColorTokens.electricBlue.opacity(0.25), lineWidth: 1.5)
                        .frame(width: 132, height: 132)
                        .scaleEffect(appeared ? 1.0 : 0.92)

                    Circle()
                        .trim(from: 0.12, to: 0.88)
                        .stroke(MidnightTheme.accentGradient, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                        .frame(width: 108, height: 108)
                        .rotationEffect(.degrees(135))
                        .shadow(color: ColorTokens.cyanNeon.opacity(0.45), radius: 10)

                    Image(systemName: "gauge.with.needle.fill")
                        .font(.system(size: 42, weight: .semibold))
                        .foregroundStyle(ColorTokens.iceWhite)
                }

                VStack(spacing: 6) {
                    Text("FaizDev")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(ColorTokens.iceWhite)

                    Text("DRIVE SMART • LIVE CONNECTED")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(ColorTokens.cyanNeon)
                        .tracking(2.0)
                }
            }
            .opacity(appeared ? 1.0 : 0.0)
            .animation(.easeOut(duration: 0.45), value: appeared)
        }
        .onAppear {
            appeared = true
        }
    }
}
