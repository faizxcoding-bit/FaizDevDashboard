import SwiftUI

/// Reusable Compass summary card driven by real CoreLocation/CoreMotion heading sensors.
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
            GlassCard(cornerRadius: compact ? 18 : MidnightTheme.cornerRadiusLarge, padding: compact ? 11 : 14) {
                HStack(spacing: compact ? 10 : 12) {
                    ZStack {
                        Circle()
                            .strokeBorder(ColorTokens.cyanNeon.opacity(0.35), lineWidth: 2)
                            .frame(width: compact ? 38 : 48, height: compact ? 38 : 48)
                        Image(systemName: "location.north.fill")
                            .font(compact ? .body : .title3)
                            .foregroundStyle(compassManager.headingDegrees == nil ? ColorTokens.mutedSlate : ColorTokens.cyanNeon)
                            .rotationEffect(.degrees(compassManager.headingDegrees ?? 0))
                            .animation(.easeOut(duration: 0.25), value: compassManager.headingDegrees)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Compass")
                            .font(CockpitTypography.microLabel)
                            .foregroundStyle(ColorTokens.subtleGrey)
                        if let degrees = compassManager.headingDegrees {
                            Text("\(compassManager.cardinalDirection) • \(Int(degrees.rounded()))°")
                                .font(compact ? .headline.weight(.bold).monospacedDigit() : CockpitTypography.metricValue)
                                .foregroundStyle(ColorTokens.coolWhite)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        } else {
                            Text(compassLabel)
                                .font(CockpitTypography.caption)
                                .foregroundStyle(ColorTokens.subtleGrey)
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(ColorTokens.subtleGrey)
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
