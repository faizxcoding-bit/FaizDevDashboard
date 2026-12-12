import SwiftUI

/// Midnight Neon Glass current trip summary panel for Home and Drive views.
public struct TripSummaryCardView: View {
    @ObservedObject var tripManager: TripManager
    @ObservedObject var preferences: UserPreferences
    let compact: Bool
    let onOpenDrive: () -> Void

    public init(
        tripManager: TripManager,
        preferences: UserPreferences,
        compact: Bool = false,
        onOpenDrive: @escaping () -> Void
    ) {
        self.tripManager = tripManager
        self.preferences = preferences
        self.compact = compact
        self.onOpenDrive = onOpenDrive
    }

    private var snap: ActiveTripSnapshot { tripManager.snapshot }

    public var body: some View {
        GlassCard(
            level: snap.state == .active ? .neon : .primary,
            cornerRadius: compact ? 18 : MidnightTheme.cornerRadiusLarge,
            padding: compact ? 11 : 14,
            glowColor: snap.state == .active ? ColorTokens.electricBlue : nil
        ) {
            VStack(alignment: .leading, spacing: compact ? 8 : 10) {
                HStack {
                    Label("Current Trip", systemImage: "point.topleft.down.curvedto.point.bottomright.up")
                        .font(compact ? CockpitTypography.caption.weight(.bold) : CockpitTypography.cardTitle)
                        .foregroundStyle(ColorTokens.iceWhite)
                    Spacer()
                    StatusBadge(
                        snap.state == .idle ? "Ready" : snap.state.rawValue.capitalized,
                        tone: snap.state == .active ? .optimal : (snap.state == .paused ? .warning : .neutral)
                    )
                }

                if compact {
                    HStack(spacing: 6) {
                        compactStat(title: "DIST", value: CockpitFormatter.formatDistance(meters: snap.distanceMeters, unit: preferences.speedUnit))
                        compactStat(title: "TIME", value: CockpitFormatter.formatDuration(snap.durationSeconds))
                        compactStat(title: "AVG", value: "\(CockpitFormatter.formatSpeed(metersPerSecond: snap.averageSpeedMPS, unit: preferences.speedUnit))")
                        compactStat(title: "MAX", value: "\(CockpitFormatter.formatSpeed(metersPerSecond: snap.maxSpeedMPS, unit: preferences.speedUnit))")
                    }
                } else {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        MetricTile(
                            title: "Distance",
                            value: CockpitFormatter.formatDistance(meters: snap.distanceMeters, unit: preferences.speedUnit),
                            systemImage: "road.lanes"
                        )
                        MetricTile(
                            title: "Duration",
                            value: CockpitFormatter.formatDuration(snap.durationSeconds),
                            systemImage: "timer"
                        )
                        MetricTile(
                            title: "Avg Speed",
                            value: "\(CockpitFormatter.formatSpeed(metersPerSecond: snap.averageSpeedMPS, unit: preferences.speedUnit)) \(preferences.speedUnit.displayTitle)",
                            systemImage: "speedometer"
                        )
                        MetricTile(
                            title: "Max Speed",
                            value: "\(CockpitFormatter.formatSpeed(metersPerSecond: snap.maxSpeedMPS, unit: preferences.speedUnit)) \(preferences.speedUnit.displayTitle)",
                            systemImage: "bolt.fill"
                        )
                    }
                }

                HStack(spacing: 8) {
                    if snap.state == .idle {
                        Button("Start Trip") {
                            tripManager.startManualTrip()
                        }
                        .buttonStyle(.neonPrimaryCompact)
                    } else {
                        Button(snap.state == .active ? "Pause" : "Resume") {
                            if snap.state == .active {
                                tripManager.pauseTrip()
                            } else {
                                tripManager.resumeTrip()
                            }
                        }
                        .buttonStyle(.neonSecondaryCompact)

                        Button("End Trip") {
                            tripManager.endTrip()
                        }
                        .buttonStyle(.neonDestructiveCompact)
                    }
                    Spacer()
                    Button("Details", action: onOpenDrive)
                        .font(CockpitTypography.caption.weight(.semibold))
                        .foregroundStyle(ColorTokens.cyanNeon)
                }
            }
        }
    }

    private func compactStat(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .tracking(0.6)
                .foregroundStyle(ColorTokens.secondaryText)
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(ColorTokens.iceWhite)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(ColorTokens.glassSecondaryFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(ColorTokens.electricBlue.opacity(0.18), lineWidth: 0.7)
        )
    }
}
