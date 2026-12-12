import XCTest
import CoreLocation
@testable import FaizDev

final class TripCalculationTests: XCTestCase {
    func testTripAccumulatorDistanceDurationAndMaxSpeedWithPause() {
        var accumulator = TripAccumulator()
        let t0 = Date(timeIntervalSince1970: 1_000_000)
        accumulator.start(at: t0)

        let p1 = CLLocation(
            coordinate: CLLocationCoordinate2D(latitude: 37.3318, longitude: -122.0312),
            altitude: 0,
            horizontalAccuracy: 5,
            verticalAccuracy: 5,
            timestamp: t0
        )
        let p2 = CLLocation(
            coordinate: CLLocationCoordinate2D(latitude: 37.3336, longitude: -122.0312),
            altitude: 0,
            horizontalAccuracy: 5,
            verticalAccuracy: 5,
            timestamp: t0.addingTimeInterval(10)
        )

        accumulator.recordLocation(p1, validatedSpeedMPS: 15.0, accuracyThresholdMeters: 25.0)
        accumulator.recordLocation(p2, validatedSpeedMPS: 22.0, accuracyThresholdMeters: 25.0)

        XCTAssertGreaterThan(accumulator.distanceMeters, 150.0)
        XCTAssertEqual(accumulator.maxSpeedMPS, 22.0, accuracy: 0.001)

        // Pause for 60 seconds — duration should freeze at 10s
        accumulator.pause(at: t0.addingTimeInterval(10))
        accumulator.resume(at: t0.addingTimeInterval(70))
        let totalDuration = accumulator.currentDuration(at: t0.addingTimeInterval(80))
        XCTAssertEqual(totalDuration, 20.0, accuracy: 0.01)
    }

    func testIgnoresInaccurateLocationSamples() {
        var accumulator = TripAccumulator()
        let t0 = Date()
        accumulator.start(at: t0)

        let badFix = CLLocation(
            coordinate: CLLocationCoordinate2D(latitude: 37.0, longitude: -122.0),
            altitude: 0,
            horizontalAccuracy: 120.0,
            verticalAccuracy: 10,
            timestamp: t0
        )
        accumulator.recordLocation(badFix, validatedSpeedMPS: 30.0, accuracyThresholdMeters: 25.0)
        XCTAssertEqual(accumulator.distanceMeters, 0)
        XCTAssertEqual(accumulator.maxSpeedMPS, 0)
    }
}
