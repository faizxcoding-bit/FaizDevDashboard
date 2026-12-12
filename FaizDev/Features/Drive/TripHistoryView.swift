import SwiftUI

/// Midnight Neon Glass Trip History browser with individual delete and confirmed clear-all actions.
public struct TripHistoryView: View {
    @ObservedObject var tripManager: TripManager
    @ObservedObject var preferences: UserPreferences
    @State private var confirmClearAll = false

    public init(tripManager: TripManager, preferences: UserPreferences) {
        self.tripManager = tripManager
        self.preferences = preferences
    }

    public var body: some View {
        Group {
            if tripManager.tripHistory.isEmpty {
                ScrollView {
                    EmptyStateView(
                        title: "No Recorded Trips",
                        message: "Start a manual trip or enable automatic trip detection to record real GPS distance, duration, average speed, and top speed.",
                        systemImage: "road.lanes"
                    )
                    .padding(16)
                }
            } else {
                List {
                    ForEach(tripManager.tripHistory, id: \.id) { trip in
                        GlassCard(level: .primary, cornerRadius: MidnightTheme.cornerRadiusMedium, padding: 14) {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text(trip.startDate.formatted(date: .abbreviated, time: .shortened))
                                        .font(CockpitTypography.cardTitle)
                                        .foregroundStyle(ColorTokens.iceWhite)
                                    Spacer()
                                    StatusBadge(trip.trackingMode, tone: .accent)
                                }

                                HStack(spacing: 12) {
                                    labelStat(title: "DIST", value: CockpitFormatter.formatDistance(meters: trip.distanceMeters, unit: preferences.speedUnit))
                                    labelStat(title: "TIME", value: CockpitFormatter.formatDuration(trip.durationSeconds))
                                    labelStat(title: "AVG", value: "\(CockpitFormatter.formatSpeed(metersPerSecond: trip.averageSpeedMPS, unit: preferences.speedUnit)) \(preferences.speedUnit.displayTitle)")
                                    labelStat(title: "MAX", value: "\(CockpitFormatter.formatSpeed(metersPerSecond: trip.maxSpeedMPS, unit: preferences.speedUnit)) \(preferences.speedUnit.displayTitle)")
                                }
                            }
                        }
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                tripManager.deleteTrip(trip)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .cockpitBackground()
        .navigationTitle("Trip History")
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            if !tripManager.tripHistory.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Clear All", role: .destructive) {
                        confirmClearAll = true
                    }
                    .foregroundStyle(ColorTokens.statusCritical)
                }
            }
        }
        .confirmationDialog("Clear All Trip History?", isPresented: $confirmClearAll, titleVisibility: .visible) {
            Button("Delete All Trips", role: .destructive) {
                tripManager.clearTripHistory()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently deletes all locally saved trip records.")
        }
    }

    private func labelStat(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .tracking(0.6)
                .foregroundStyle(ColorTokens.secondaryText)
            Text(value)
                .font(CockpitTypography.caption.weight(.bold))
                .foregroundStyle(ColorTokens.iceWhite)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
