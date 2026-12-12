import SwiftUI

/// Reusable Compass summary card driven by real CoreLocation/CoreMotion heading sensors.
public struct CompassSummaryCardView: View {
    @ObservedObject var compassManager: CompassManager
    let onTap: () -> Void

    public init(compassManager: CompassManager, onTap: @escaping () -> Void) {
        self.compassManager = compassManager
        self.onTap = onTap
    }

    public var body: some View {
        Button(action: onTap) {
            GlassCard(padding: 14) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .strokeBorder(ColorTokens.cyanNeon.opacity(0.35), lineWidth: 2)
                            .frame(width: 48, height: 48)
                        Image(systemName: "location.north.fill")
                            .font(.title3)
                            .foregroundStyle(compassManager.headingDegrees == nil ? ColorTokens.mutedSlate : ColorTokens.cyanNeon)
                            .rotationEffect(.degrees(compassManager.headingDegrees ?? 0))
                            .animation(.easeOut(duration: 0.25), value: compassManager.headingDegrees)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Compass")
                            .font(CockpitTypography.caption)
                            .foregroundStyle(ColorTokens.subtleGrey)
                        if let degrees = compassManager.headingDegrees {
                            Text("\(compassManager.cardinalDirection) • \(Int(degrees.rounded()))°")
                                .font(CockpitTypography.metricValue)
                                .foregroundStyle(ColorTokens.coolWhite)
                        } else {
                            Text(compassLabel)
                                .font(CockpitTypography.cardTitle)
                                .foregroundStyle(ColorTokens.subtleGrey)
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(ColorTokens.subtleGrey)
                }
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
