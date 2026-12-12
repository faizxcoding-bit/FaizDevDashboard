import SwiftUI

/// Illuminated Midnight Neon Glass digital automotive speedometer gauge with subtle arc sweep.
public struct SpeedometerClusterView: View {
    @ObservedObject var speedManager: SpeedManager
    @ObservedObject var locationCoordinator: LocationCoordinator
    @ObservedObject var preferences: UserPreferences
    let compact: Bool
    let expandVertically: Bool
    let onRequestPermission: (() -> Void)?

    public init(
        speedManager: SpeedManager,
        locationCoordinator: LocationCoordinator,
        preferences: UserPreferences,
        compact: Bool = false,
        expandVertically: Bool = false,
        onRequestPermission: (() -> Void)? = nil
    ) {
        self.speedManager = speedManager
        self.locationCoordinator = locationCoordinator
        self.preferences = preferences
        self.compact = compact
        self.expandVertically = expandVertically
        self.onRequestPermission = onRequestPermission
    }

    private var numericSpeedValue: Double {
        speedManager.displayedSpeedValue(unit: preferences.speedUnit) ?? 0
    }

    private var gaugeFraction: Double {
        guard speedManager.displayedSpeedValue(unit: preferences.speedUnit) != nil else { return 0 }
        let maxScale = preferences.speedUnit == .kmh ? 220.0 : 140.0
        return min(1.0, max(0.0, numericSpeedValue / maxScale))
    }

    private var displayedSpeedText: String {
        guard let speed = speedManager.displayedSpeedValue(unit: preferences.speedUnit) else {
            return "--"
        }
        return String(format: "%.0f", speed)
    }

    private var signalTone: StatusTone {
        switch speedManager.activeSource {
        case .obd2: return .accent
        case .gps: return .optimal
        case .unavailable:
            switch locationCoordinator.signalStatus {
            case .permissionDenied: return .critical
            case .weakAccuracy, .acquiring: return .warning
            case .unavailable: return .neutral
            case .strong: return .optimal
            }
        }
    }

    private var signalLabel: String {
        switch speedManager.activeSource {
        case .obd2: return "OBD-II Live"
        case .gps: return "GPS Locked"
        case .unavailable: return locationCoordinator.signalStatus.rawValue
        }
    }

    public var body: some View {
        let isLive = speedManager.activeSource != .unavailable
        let arcSpan: Double = 0.72 // 260-degree luxury instrument sweep
        let dialSize: CGFloat = compact ? 156 : 194

        GlassCard(
            level: isLive ? .neon : .primary,
            glowColor: isLive ? ColorTokens.electricBlue : nil,
            neonIntensity: preferences.neonIntensity
        ) {
            VStack(spacing: compact ? 8 : 10) {
                HStack {
                    StatusBadge(
                        signalLabel,
                        systemImage: speedManager.activeSource == .obd2 ? "cable.connector" : "location.fill",
                        tone: signalTone
                    )
                    Spacer()
                    Text(CockpitFormatter.formatRelativeUpdate(speedManager.lastUpdatedAt))
                        .font(CockpitTypography.microLabel)
                        .foregroundStyle(isLive ? ColorTokens.cyanNeon : ColorTokens.secondaryText)
                }

                if expandVertically {
                    Spacer(minLength: 0)
                }

                ZStack {
                    // Ambient radial backdrop inside dial
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    (isLive ? ColorTokens.electricBlue : ColorTokens.deepBlue).opacity(isLive ? 0.22 : 0.12),
                                    .clear
                                ],
                                center: .center,
                                startRadius: 10,
                                endRadius: dialSize * 0.55
                            )
                        )
                        .frame(width: dialSize, height: dialSize)

                    // Base track arc
                    Circle()
                        .trim(from: 0, to: arcSpan)
                        .stroke(
                            ColorTokens.secondaryText.opacity(0.18),
                            style: StrokeStyle(lineWidth: compact ? 8 : 10, lineCap: .round)
                        )
                        .frame(width: dialSize, height: dialSize)
                        .rotationEffect(.degrees(140))

                    // Illuminated Electric Blue -> Cyan active arc
                    Circle()
                        .trim(from: 0, to: arcSpan * gaugeFraction)
                        .stroke(
                            LinearGradient(
                                colors: [ColorTokens.neonBlue, ColorTokens.electricBlue, ColorTokens.cyanNeon],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            style: StrokeStyle(lineWidth: compact ? 8 : 10, lineCap: .round)
                        )
                        .frame(width: dialSize, height: dialSize)
                        .rotationEffect(.degrees(140))
                        .shadow(color: isLive ? ColorTokens.cyanNeon.opacity(0.65) : .clear, radius: 8)
                        .animation(.easeOut(duration: 0.28), value: gaugeFraction)

                    VStack(spacing: 2) {
                        Text(displayedSpeedText)
                            .font(compact ? CockpitTypography.speedometerCompact : CockpitTypography.speedometerHero)
                            .foregroundStyle(speedManager.currentSpeedMPS == nil ? ColorTokens.mutedSlate : ColorTokens.iceWhite)
                            .contentTransition(.numericText())
                            .animation(.easeOut(duration: 0.2), value: displayedSpeedText)

                        Text(preferences.speedUnit.displayTitle.uppercased())
                            .font(.system(size: compact ? 12 : 14, weight: .bold, design: .rounded))
                            .tracking(1.4)
                            .foregroundStyle(ColorTokens.cyanNeon)
                    }
                }

                if expandVertically {
                    Spacer(minLength: 0)
                }

                if let warning = speedManager.accuracyWarning {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(ColorTokens.statusWarning)
                        Text(warning)
                            .font(CockpitTypography.microLabel)
                            .foregroundStyle(ColorTokens.statusWarning)
                            .multilineTextAlignment(.center)
                    }
                } else if speedManager.currentSpeedMPS == nil {
                    if locationCoordinator.signalStatus == .permissionDenied, let onRequestPermission {
                        Button("Grant Location Access", action: onRequestPermission)
                            .buttonStyle(.neonSecondaryCompact)
                    } else {
                        Text("Waiting for valid GPS or OBD-II signal")
                            .font(CockpitTypography.microLabel)
                            .foregroundStyle(ColorTokens.secondaryText)
                            .multilineTextAlignment(.center)
                    }
                } else if let accuracy = locationCoordinator.latestLocation?.horizontalAccuracy,
                          speedManager.activeSource == .gps,
                          accuracy >= 0 {
                    Text(String(format: "GPS Accuracy ±%.0fm", accuracy))
                        .font(CockpitTypography.microLabel)
                        .foregroundStyle(ColorTokens.secondaryText)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }
}
