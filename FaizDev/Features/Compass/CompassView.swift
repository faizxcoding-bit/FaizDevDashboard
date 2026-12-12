import SwiftUI

/// Dedicated real-sensor Compass screen driven by CoreLocation heading + CoreMotion attitude/magnetometer.
public struct CompassView: View {
    @EnvironmentObject private var compassManager: CompassManager
    @EnvironmentObject private var permissionManager: PermissionManager
    @EnvironmentObject private var locationCoordinator: LocationCoordinator

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                if compassManager.calibrationState == .permissionDenied {
                    PermissionDeniedView(
                        title: "Location & Heading Permission Needed",
                        message: "Allow Location access so iOS can provide calibrated true and magnetic compass heading.",
                        systemImage: "safari"
                    ) {
                        permissionManager.openSystemSettings()
                    }
                } else {
                    compassDialCard
                    sensorStatusCard
                    calibrationGuidanceCard
                }
            }
            .padding(16)
        }
        .cockpitBackground()
        .navigationTitle("Compass")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            compassManager.startMotionUpdates()
            locationCoordinator.startUpdates()
        }
    }

    private var compassDialCard: some View {
        GlassCard(glowColor: ColorTokens.cyanNeon, neonIntensity: .balanced) {
            VStack(spacing: 18) {
                HStack {
                    StatusBadge(
                        compassManager.isTrueHeading ? "True North" : "Magnetic North",
                        systemImage: "safari.fill",
                        tone: compassManager.headingDegrees == nil ? .warning : .accent
                    )
                    Spacer()
                    if let acc = compassManager.headingAccuracy, acc >= 0 {
                        Text(String(format: "±%.0f°", acc))
                            .font(CockpitTypography.microLabel)
                            .foregroundStyle(ColorTokens.subtleGrey)
                    }
                }

                ZStack {
                    Circle()
                        .strokeBorder(ColorTokens.cyanNeon.opacity(0.22), lineWidth: 2)
                        .frame(width: 240, height: 240)

                    ForEach([0, 45, 90, 135, 180, 225, 270, 315], id: \.self) { angle in
                        VStack {
                            Text(tickLabel(for: angle))
                                .font(angle % 90 == 0 ? CockpitTypography.cardTitle : CockpitTypography.microLabel)
                                .foregroundStyle(angle == 0 ? ColorTokens.cyanNeon : ColorTokens.subtleGrey)
                            Spacer()
                        }
                        .frame(width: 220, height: 220)
                        .rotationEffect(.degrees(Double(angle)))
                    }
                    .rotationEffect(.degrees(-(compassManager.headingDegrees ?? 0)))
                    .animation(.easeOut(duration: 0.2), value: compassManager.headingDegrees)

                    Image(systemName: "triangle.fill")
                        .font(.title3)
                        .foregroundStyle(ColorTokens.cyanNeon)
                        .offset(y: -124)

                    VStack(spacing: 4) {
                        Text(compassManager.headingDegrees.map { "\(Int($0.rounded()))°" } ?? "--°")
                            .font(CockpitTypography.speedometerCompact)
                            .foregroundStyle(ColorTokens.coolWhite)
                        Text(compassManager.cardinalDirection)
                            .font(CockpitTypography.sectionHeader)
                            .foregroundStyle(ColorTokens.cyanNeon)
                    }
                }
                .padding(.vertical, 8)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var sensorStatusCard: some View {
        GlassCard(padding: 14) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                MetricTile(
                    title: "Calibration",
                    value: calibrationLabel,
                    systemImage: "waveform.path.ecg",
                    accentColor: compassManager.calibrationState == .ready ? ColorTokens.statusOptimal : ColorTokens.statusWarning
                )
                MetricTile(
                    title: "Device Pitch / Roll",
                    value: String(format: "%.0f° / %.0f°", compassManager.pitchDegrees, compassManager.rollDegrees),
                    systemImage: "level"
                )
            }
        }
    }

    private var calibrationGuidanceCard: some View {
        GlassCard(padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Label("Sensor & Interference Guidance", systemImage: "info.circle.fill")
                    .font(CockpitTypography.cardTitle)
                    .foregroundStyle(ColorTokens.coolWhite)

                if compassManager.calibrationState == .magneticInterference {
                    Text("Magnetic interference detected near your device (e.g., MagSafe mounts, dashboard speakers, or power cables). Move the phone slightly away from metal/magnets or calibrate in a figure-8 motion.")
                        .font(CockpitTypography.caption)
                        .foregroundStyle(ColorTokens.statusWarning)
                } else if compassManager.calibrationState == .needsCalibration {
                    Text("Compass requires calibration. Slowly move your iPhone in a figure-8 pattern away from magnetic mounts.")
                        .font(CockpitTypography.caption)
                        .foregroundStyle(ColorTokens.statusWarning)
                } else {
                    Text("Compass heading is actively fed by CoreLocation and CoreMotion sensors.")
                        .font(CockpitTypography.caption)
                        .foregroundStyle(ColorTokens.subtleGrey)
                }
            }
        }
    }

    private var calibrationLabel: String {
        switch compassManager.calibrationState {
        case .ready: return "Calibrated"
        case .needsCalibration: return "Calibrate"
        case .magneticInterference: return "Interference"
        case .permissionDenied: return "Denied"
        case .unavailable: return "Unavailable"
        }
    }

    private func tickLabel(for angle: Int) -> String {
        switch angle {
        case 0: return "N"
        case 45: return "NE"
        case 90: return "E"
        case 135: return "SE"
        case 180: return "S"
        case 225: return "SW"
        case 270: return "W"
        case 315: return "NW"
        default: return ""
        }
    }
}
