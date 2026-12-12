import SwiftUI

/// Reusable current trip summary card for the Home cockpit dashboard.
public struct TripSummaryCardView: View {
    @ObservedObject var tripManager: TripManager
    @ObservedObject var preferences: UserPreferences
    let onOpenDrive: () -> Void

    public init(
        tripManager: TripManager,
        preferences: UserPreferences,
        onOpenDrive: @escaping () -> Void
    ) {
        self.tripManager = tripManager
        self.preferences = preferences
        self.onOpenDrive = onOpenDrive
    }

    private var snap: ActiveTripSnapshot { tripManager.snapshot }

    public var body: some View {
        GlassCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("Current Trip", systemImage: "point.topleft.down.curvedto.point.bottomright.up")
                        .font(CockpitTypography.cardTitle)
                        .foregroundStyle(ColorTokens.coolWhite)
                    Spacer()
                    StatusBadge(
                        snap.state == .idle ? "Ready" : snap.state.rawValue.capitalized,
                        tone: snap.state == .active ? .optimal : (snap.state == .paused ? .warning : .neutral)
                    )
                }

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

                HStack(spacing: 10) {
                    if snap.state == .idle {
                        Button("Start Trip") {
                            tripManager.startManualTrip()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(ColorTokens.electricBlue)
                    } else {
                        Button(snap.state == .active ? "Pause" : "Resume") {
                            if snap.state == .active {
                                tripManager.pauseTrip()
                            } else {
                                tripManager.resumeTrip()
                            }
                        }
                        .buttonStyle(.bordered)
                        .tint(ColorTokens.cyanNeon)

                        Button("End Trip") {
                            tripManager.endTrip()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(ColorTokens.statusCritical)
                    }
                    Spacer()
                    Button("Details", action: onOpenDrive)
                        .font(CockpitTypography.caption)
                        .foregroundStyle(ColorTokens.cyanNeon)
                }
            }
        }
    }
}
