import SwiftUI

/// Persisted Trip History browser with individual delete and confirmed clear-all actions.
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
                        GlassCard(padding: 12) {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(trip.startDate.formatted(date: .abbreviated, time: .shortened))
                                        .font(CockpitTypography.cardTitle)
                                        .foregroundStyle(ColorTokens.coolWhite)
                                    Spacer()
                                    StatusBadge(trip.trackingMode, tone: .accent)
                                }

                                HStack(spacing: 14) {
                                    labelStat(title: "Dist", value: CockpitFormatter.formatDistance(meters: trip.distanceMeters, unit: preferences.speedUnit))
                                    labelStat(title: "Time", value: CockpitFormatter.formatDuration(trip.durationSeconds))
                                    labelStat(title: "Avg", value: "\(CockpitFormatter.formatSpeed(metersPerSecond: trip.averageSpeedMPS, unit: preferences.speedUnit)) \(preferences.speedUnit.displayTitle)")
                                    labelStat(title: "Max", value: "\(CockpitFormatter.formatSpeed(metersPerSecond: trip.maxSpeedMPS, unit: preferences.speedUnit)) \(preferences.speedUnit.displayTitle)")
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
                .font(CockpitTypography.microLabel)
                .foregroundStyle(ColorTokens.subtleGrey)
            Text(value)
                .font(CockpitTypography.caption)
                .foregroundStyle(ColorTokens.coolWhite)
        }
    }
}
