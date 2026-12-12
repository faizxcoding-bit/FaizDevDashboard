import XCTest
@testable import FaizDev

final class CompassAndCarPlayPolicyTests: XCTestCase {
    func testCardinalDirections() {
        XCTAssertEqual(CompassMath.cardinalDirection(for: 0), "N")
        XCTAssertEqual(CompassMath.cardinalDirection(for: 45), "NE")
        XCTAssertEqual(CompassMath.cardinalDirection(for: 90), "E")
        XCTAssertEqual(CompassMath.cardinalDirection(for: 180), "S")
        XCTAssertEqual(CompassMath.cardinalDirection(for: 315), "NW")
        XCTAssertEqual(CompassMath.cardinalDirection(for: 359), "N")
    }

    func testMagneticInterferenceAndCalibrationStates() {
        XCTAssertEqual(CompassMath.evaluateCalibrationState(headingAccuracy: -1, magneticFieldMagnitudeMicroTesla: 45), .needsCalibration)
        XCTAssertEqual(CompassMath.evaluateCalibrationState(headingAccuracy: 32, magneticFieldMagnitudeMicroTesla: 45), .magneticInterference)
        XCTAssertEqual(CompassMath.evaluateCalibrationState(headingAccuracy: 8, magneticFieldMagnitudeMicroTesla: 150), .magneticInterference)
        XCTAssertEqual(CompassMath.evaluateCalibrationState(headingAccuracy: 8, magneticFieldMagnitudeMicroTesla: 45), .ready)
    }

    func testCarPlayVideoParkedOnlyPolicy() {
        XCTAssertFalse(CarPlayVideoPolicy.canPresentVideo(hasApprovedVideoEntitlement: false, isVehicleParked: true, currentSpeedMPS: 0))
        XCTAssertFalse(CarPlayVideoPolicy.canPresentVideo(hasApprovedVideoEntitlement: true, isVehicleParked: false, currentSpeedMPS: 10))
        XCTAssertFalse(CarPlayVideoPolicy.canPresentVideo(hasApprovedVideoEntitlement: true, isVehicleParked: true, currentSpeedMPS: 2.0))
        XCTAssertTrue(CarPlayVideoPolicy.canPresentVideo(hasApprovedVideoEntitlement: true, isVehicleParked: true, currentSpeedMPS: 0.0))
    }
}
