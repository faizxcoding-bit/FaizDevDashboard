import XCTest
@testable import FaizDev

@MainActor
final class SpeedSourceAndWidgetSnapshotTests: XCTestCase {
    func testWidgetSnapshotStalenessPreventsFakeLiveSpeed() {
        let now = Date()
        let staleSnapshot = WidgetDashboardSnapshot(
            speedMetersPerSecond: 25.0,
            speedSourceLabel: "GPS",
            speedTimestamp: now.addingTimeInterval(-60)
        )
        XCTAssertFalse(staleSnapshot.isSpeedFresh(referenceDate: now, maxAge: 15))

        let freshSnapshot = WidgetDashboardSnapshot(
            speedMetersPerSecond: 25.0,
            speedSourceLabel: "OBD-II",
            speedTimestamp: now.addingTimeInterval(-3)
        )
        XCTAssertTrue(freshSnapshot.isSpeedFresh(referenceDate: now, maxAge: 15))
    }

    func testUserPreferencesRoundTrip() {
        let suiteName = "com.faizdev.test.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        let prefs = UserPreferences(defaults: defaults)
        prefs.speedUnit = .mph
        prefs.speedSource = .obd2
        prefs.clockFormat = .twentyFourHour

        let reloaded = UserPreferences(defaults: defaults)
        XCTAssertEqual(reloaded.speedUnit, .mph)
        XCTAssertEqual(reloaded.speedSource, .obd2)
        XCTAssertEqual(reloaded.clockFormat, .twentyFourHour)
        defaults.removePersistentDomain(forName: suiteName)
    }
}
