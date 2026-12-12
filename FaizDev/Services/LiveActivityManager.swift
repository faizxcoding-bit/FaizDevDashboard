import Foundation
import ActivityKit

/// Coordinates Trip Live Activities using Apple's ActivityKit framework.
@MainActor
public final class LiveActivityManager: ObservableObject {
    @Published public private(set) var isActivityActive = false
    private var currentActivity: Activity<TripActivityAttributes>?

    public init() {}

    public func startTripActivity(tripId: String, startDate: Date, speedUnit: SpeedUnit) async {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            isActivityActive = false
            return
        }

        await endTripActivity()

        let attributes = TripActivityAttributes(tripId: tripId, startDate: startDate)
        let state = TripActivityAttributes.ContentState(
            distanceMeters: 0,
            durationSeconds: 0,
            averageSpeedMPS: 0,
            statusLabel: "Active",
            speedUnitRaw: speedUnit.rawValue
        )

        do {
            currentActivity = try Activity.request(
                attributes: attributes,
                content: .init(state: state, staleDate: nil),
                pushType: nil
            )
            isActivityActive = currentActivity != nil
        } catch {
            isActivityActive = false
        }
    }

    public func updateTripActivity(snapshot: ActiveTripSnapshot, speedUnit: SpeedUnit) async {
        guard let currentActivity else { return }
        let label = snapshot.state == .paused ? "Paused" : "Active"
        let state = TripActivityAttributes.ContentState(
            distanceMeters: snapshot.distanceMeters,
            durationSeconds: snapshot.durationSeconds,
            averageSpeedMPS: snapshot.averageSpeedMPS,
            statusLabel: label,
            speedUnitRaw: speedUnit.rawValue
        )
        await currentActivity.update(.init(state: state, staleDate: nil))
    }

    public func endTripActivity() async {
        guard let currentActivity else {
            isActivityActive = false
            return
        }
        let finalState = currentActivity.content.state
        await currentActivity.end(.init(state: finalState, staleDate: nil), dismissalPolicy: .default)
        self.currentActivity = nil
        isActivityActive = false
    }
}
