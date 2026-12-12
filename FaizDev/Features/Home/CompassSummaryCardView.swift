import SwiftUI

/// Premium circular glass compass instrument driven by real CoreLocation/CoreMotion heading sensors.
public struct CompassSummaryCardView: View {
    @ObservedObject var compassManager: CompassManager
    let compact: Bool
    let onTap: () -> Void

    public init(compassManager: CompassManager, compact: Bool = false, onTap: @escaping () -> Void) {
        self.compassManager = compassManager
        self.compact = compact
        self.onTap = onTap
    }

    public var body: some View {
        Button(action: onTap) {
            GlassCard(level: .primary, cornerRadius: compact ? 18 : MidnightTheme.cornerRadiusLarge, padding: compact ? 11 : 14) {
                HStack(spacing: compact ? 10 : 12) {
                    ZStack {
                        Circle()
                            .fill(ColorTokens.midnightBlack.opacity(0.6))
                            .frame(width: compact ? 42 : 50, height: compact ? 42 : 50)
                        Circle()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [ColorTokens.cyanNeon.opacity(0.65), ColorTokens.electricBlue.opacity(0.35)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.5
                            )
                            .frame(width: compact ? 42 : 50, height: compact ? 42 : 50)
                        Image(systemName: "location.north.fill")
                            .font(compact ? .body : .title3)
                            .foregroundStyle(compassManager.headingDegrees == nil ? ColorTokens.mutedSlate : ColorTokens.cyanNeon)
                            .shadow(color: compassManager.headingDegrees == nil ? .clear : ColorTokens.electricBlue.opacity(0.7), radius: 5)
                            .rotationEffect(.degrees(compassManager.headingDegrees ?? 0))
                            .animation(.easeOut(duration: 0.25), value: compassManager.headingDegrees)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("COMPASS")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .tracking(0.8)
                            .foregroundStyle(ColorTokens.secondaryText)
                        if let degrees = compassManager.headingDegrees {
                            Text("\(compassManager.cardinalDirection) • \(Int(degrees.rounded()))°")
                                .font(compact ? .headline.weight(.bold).monospacedDigit() : CockpitTypography.metricValue)
                                .foregroundStyle(ColorTokens.iceWhite)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        } else {
                            Text(compassLabel)
                                .font(CockpitTypography.caption)
                                .foregroundStyle(ColorTokens.secondaryText)
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(ColorTokens.secondaryText)
                }
                .frame(maxWidth: .infinity, maxHeight: compact ? .infinity : nil, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
    }

    private var compassLabel: String {
        switch compassManager.calibrationState {
        case .needsCalibration: return "Calibrate"
        case .permissionDenied: return "Denied"
        case .magneticInterference: return "Interference"
        case .unavailable: return "Unavailable"
        case .ready: return "--"
        }
    }
}
