import XCTest
@testable import FaizDev

final class SpeedValidationTests: XCTestCase {
    func testValidGPSSpeedWithinAccuracyThreshold() {
        let now = Date()
        let result = SpeedValidator.validateGPS(
            speedMPS: 20.0,
            horizontalAccuracyMeters: 10.0,
            timestamp: now.addingTimeInterval(-1),
            now: now,
            maxAccuracyMeters: 25.0
        )
        XCTAssertTrue(result.isReliable)
        XCTAssertEqual(result.speedMPS, 20.0)
        XCTAssertNil(result.warningMessage)
    }

    func testRejectsNegativeSpeedReading() {
        let now = Date()
        let result = SpeedValidator.validateGPS(
            speedMPS: -1.0,
            horizontalAccuracyMeters: 5.0,
            timestamp: now,
            now: now
        )
        XCTAssertFalse(result.isReliable)
        XCTAssertNil(result.speedMPS)
    }

    func testRejectsPoorHorizontalAccuracyAbove25Meters() {
        let now = Date()
        let result = SpeedValidator.validateGPS(
            speedMPS: 18.0,
            horizontalAccuracyMeters: 42.0,
            timestamp: now,
            now: now,
            maxAccuracyMeters: 25.0
        )
        XCTAssertFalse(result.isReliable)
        XCTAssertNil(result.speedMPS)
        XCTAssertNotNil(result.warningMessage)
    }

    func testRejectsStaleReading() {
        let now = Date()
        let result = SpeedValidator.validateGPS(
            speedMPS: 15.0,
            horizontalAccuracyMeters: 5.0,
            timestamp: now.addingTimeInterval(-20),
            now: now,
            maxAgeSeconds: 10.0
        )
        XCTAssertFalse(result.isReliable)
        XCTAssertNil(result.speedMPS)
    }

    func testSpeedUnitConversions() {
        XCTAssertEqual(SpeedUnit.kmh.convert(metersPerSecond: 10.0), 36.0, accuracy: 0.01)
        XCTAssertEqual(SpeedUnit.mph.convert(metersPerSecond: 10.0), 22.369, accuracy: 0.01)
        XCTAssertEqual(SpeedUnit.metersPerSecond(fromKilometersPerHour: 72.0), 20.0, accuracy: 0.01)
    }
}
