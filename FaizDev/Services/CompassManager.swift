import Foundation
import CoreLocation
import CoreMotion

public enum CompassCalibrationState: Equatable, Sendable {
    case unavailable
    case permissionDenied
    case needsCalibration
    case magneticInterference
    case ready
}

/// Pure compass calculations for unit testing independently of hardware sensors.
public enum CompassMath {
    private static let cardinals = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]

    public static func cardinalDirection(for degrees: Double) -> String {
        let normalized = ((degrees.truncatingRemainder(dividingBy: 360)) + 360).truncatingRemainder(dividingBy: 360)
        let index = Int((normalized + 22.5) / 45.0) % cardinals.count
        return cardinals[index]
    }

    public static func evaluateCalibrationState(
        headingAccuracy: Double,
        magneticFieldMagnitudeMicroTesla: Double?
    ) -> CompassCalibrationState {
        if headingAccuracy < 0 {
            return .needsCalibration
        }
        if headingAccuracy > 25 {
            return .magneticInterference
        }
        // Earth's surface magnetic field typically ranges 25–65 µT; strong anomalies indicate interference
        if let mag = magneticFieldMagnitudeMicroTesla, mag > 110 {
            return .magneticInterference
        }
        return .ready
    }
}

/// Combines CoreLocation heading and CoreMotion calibrated magnetometer / attitude sensors.
@MainActor
public final class CompassManager: ObservableObject {
    @Published public private(set) var headingDegrees: Double?
    @Published public private(set) var cardinalDirection: String = "--"
    @Published public private(set) var headingAccuracy: Double?
    @Published public private(set) var calibrationState: CompassCalibrationState = .unavailable
    @Published public private(set) var isTrueHeading: Bool = false
    @Published public private(set) var pitchDegrees: Double = 0
    @Published public private(set) var rollDegrees: Double = 0

    private let motionManager = CMMotionManager()
    private var latestMagneticMagnitude: Double?

    public init() {}

    public func startMotionUpdates() {
        guard motionManager.isDeviceMotionAvailable else { return }
        if !motionManager.isDeviceMotionActive {
            motionManager.deviceMotionUpdateInterval = 0.2
            motionManager.startDeviceMotionUpdates(using: .xMagneticNorthZVertical, to: .main) { [weak self] motion, _ in
                guard let motion else { return }
                let mag = motion.magneticField.field
                let magnitude = sqrt(mag.x * mag.x + mag.y * mag.y + mag.z * mag.z)
                let pitch = motion.attitude.pitch * 180.0 / .pi
                let roll = motion.attitude.roll * 180.0 / .pi
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.latestMagneticMagnitude = magnitude
                    self.pitchDegrees = pitch
                    self.rollDegrees = roll
                    if let accuracy = self.headingAccuracy {
                        self.calibrationState = CompassMath.evaluateCalibrationState(
                            headingAccuracy: accuracy,
                            magneticFieldMagnitudeMicroTesla: magnitude
                        )
                    }
                }
            }
        }
    }

    public func stopMotionUpdates() {
        if motionManager.isDeviceMotionActive {
            motionManager.stopDeviceMotionUpdates()
        }
    }

    public func handleHeadingSample(_ heading: CLHeading, locationPermissionDenied: Bool) {
        if locationPermissionDenied {
            calibrationState = .permissionDenied
            return
        }

        let accuracy = heading.headingAccuracy
        headingAccuracy = accuracy

        guard accuracy >= 0 else {
            headingDegrees = nil
            cardinalDirection = "--"
            calibrationState = .needsCalibration
            return
        }

        let chosenHeading: Double
        if heading.trueHeading >= 0 {
            chosenHeading = heading.trueHeading
            isTrueHeading = true
        } else {
            chosenHeading = heading.magneticHeading
            isTrueHeading = false
        }

        headingDegrees = chosenHeading
        cardinalDirection = CompassMath.cardinalDirection(for: chosenHeading)
        calibrationState = CompassMath.evaluateCalibrationState(
            headingAccuracy: accuracy,
            magneticFieldMagnitudeMicroTesla: latestMagneticMagnitude
        )
    }

    public func markUnavailable(permissionDenied: Bool) {
        headingDegrees = nil
        cardinalDirection = "--"
        calibrationState = permissionDenied ? .permissionDenied : .unavailable
    }
}
