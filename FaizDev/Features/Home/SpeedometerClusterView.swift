import SwiftUI

/// Reusable automotive digital speedometer cluster showing live speed, accuracy, signal status, and unavailable states.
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
            case .unavailable: return .critical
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
        GlassCard(
            glowColor: speedManager.activeSource == .unavailable ? nil : ColorTokens.cyanNeon,
            neonIntensity: preferences.neonIntensity
        ) {
            VStack(spacing: compact ? 10 : 14) {
                HStack {
                    StatusBadge(signalLabel, systemImage: speedManager.activeSource == .obd2 ? "cable.connector" : "location.fill", tone: signalTone)
                    Spacer()
                    Text("Updated: \(CockpitFormatter.formatRelativeUpdate(speedManager.lastUpdatedAt))")
                        .font(CockpitTypography.microLabel)
                        .foregroundStyle(ColorTokens.subtleGrey)
                }

                if expandVertically {
                    Spacer(minLength: 0)
                }

                VStack(spacing: 2) {
                    Text(displayedSpeedText)
                        .font(compact ? CockpitTypography.speedometerCompact : CockpitTypography.speedometerHero)
                        .foregroundStyle(speedManager.currentSpeedMPS == nil ? ColorTokens.mutedSlate : ColorTokens.coolWhite)
                        .contentTransition(.numericText())
                        .animation(.easeOut(duration: 0.2), value: displayedSpeedText)

                    Text(preferences.speedUnit.displayTitle)
                        .font(CockpitTypography.cardTitle)
                        .foregroundStyle(ColorTokens.cyanNeon)
                }
                .padding(.vertical, compact ? 4 : 8)

                if expandVertically {
                    Spacer(minLength: 0)
                }

                if let warning = speedManager.accuracyWarning {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(ColorTokens.statusWarning)
                        Text(warning)
                            .font(CockpitTypography.caption)
                            .foregroundStyle(ColorTokens.statusWarning)
                            .multilineTextAlignment(.center)
                    }
                } else if speedManager.currentSpeedMPS == nil {
                    if locationCoordinator.signalStatus == .permissionDenied, let onRequestPermission {
                        Button("Grant Location Access", action: onRequestPermission)
                            .font(CockpitTypography.caption)
                            .buttonStyle(.bordered)
                            .tint(ColorTokens.cyanNeon)
                    } else {
                        Text("Speed unavailable until valid sensor fix is received")
                            .font(CockpitTypography.caption)
                            .foregroundStyle(ColorTokens.subtleGrey)
                            .multilineTextAlignment(.center)
                    }
                } else if let accuracy = locationCoordinator.latestLocation?.horizontalAccuracy,
                          speedManager.activeSource == .gps,
                          accuracy >= 0 {
                    Text(String(format: "GPS Accuracy: ±%.0fm", accuracy))
                        .font(CockpitTypography.microLabel)
                        .foregroundStyle(ColorTokens.subtleGrey)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }
}
