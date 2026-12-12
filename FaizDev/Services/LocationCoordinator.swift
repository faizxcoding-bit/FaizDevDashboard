import Foundation
import CoreLocation

public enum GPSSignalStatus: String, Equatable, Sendable {
    case unavailable = "GPS Unavailable"
    case permissionDenied = "Permission Denied"
    case acquiring = "Acquiring Fix"
    case weakAccuracy = "Low Accuracy"
    case strong = "GPS Locked"
}

/// Manages real CoreLocation updates, heading delivery, and background mode configuration.
@MainActor
public final class LocationCoordinator: NSObject, ObservableObject {
    @Published public private(set) var authorizationStatus: CLAuthorizationStatus
    @Published public private(set) var latestLocation: CLLocation?
    @Published public private(set) var latestHeading: CLHeading?
    @Published public private(set) var signalStatus: GPSSignalStatus = .acquiring
    @Published public private(set) var lastLocationError: String?
    @Published public private(set) var isUpdatingLocation = false

    private let manager: CLLocationManager
    private let permissionManager: PermissionManager
    private var accuracyThresholdMeters: Double = 25.0

    public var onLocationSample: ((CLLocation) -> Void)?
    public var onHeadingSample: ((CLHeading) -> Void)?

    public init(permissionManager: PermissionManager) {
        self.manager = CLLocationManager()
        self.permissionManager = permissionManager
        self.authorizationStatus = manager.authorizationStatus
        super.init()

        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.activityType = .automotiveNavigation
        manager.distanceFilter = kCLDistanceFilterNone
        manager.headingFilter = 1.0
        refreshSignalStatus(for: manager.authorizationStatus, location: nil)
    }

    public func updateAccuracyThreshold(_ meters: Double) {
        accuracyThresholdMeters = max(5, meters)
        refreshSignalStatus(for: authorizationStatus, location: latestLocation)
    }

    public func requestWhenInUseAuthorization() {
        manager.requestWhenInUseAuthorization()
    }

    public func requestAlwaysAuthorization() {
        manager.requestAlwaysAuthorization()
    }

    public func configureBackgroundTracking(enabled: Bool) {
        let hasBackgroundLocationPlist = (Bundle.main.object(forInfoDictionaryKey: "UIBackgroundModes") as? [String])?.contains("location") == true
        let canUseBackground = enabled && hasBackgroundLocationPlist && authorizationStatus == .authorizedAlways
        manager.allowsBackgroundLocationUpdates = canUseBackground
        manager.pausesLocationUpdatesAutomatically = !canUseBackground
    }

    public func startUpdates() {
        guard CLLocationManager.locationServicesEnabled() else {
            signalStatus = .unavailable
            return
        }

        switch authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            signalStatus = .permissionDenied
        case .authorizedWhenInUse, .authorizedAlways:
            if !isUpdatingLocation {
                manager.startUpdatingLocation()
                isUpdatingLocation = true
            }
            if CLLocationManager.headingAvailable() {
                manager.startUpdatingHeading()
            }
        @unknown default:
            signalStatus = .unavailable
        }
    }

    public func stopUpdates() {
        if isUpdatingLocation {
            manager.stopUpdatingLocation()
            isUpdatingLocation = false
        }
        if CLLocationManager.headingAvailable() {
            manager.stopUpdatingHeading()
        }
    }

    private func refreshSignalStatus(for status: CLAuthorizationStatus, location: CLLocation?) {
        switch status {
        case .denied, .restricted:
            signalStatus = .permissionDenied
        case .notDetermined:
            signalStatus = .acquiring
        case .authorizedAlways, .authorizedWhenInUse:
            guard CLLocationManager.locationServicesEnabled() else {
                signalStatus = .unavailable
                return
            }
            guard let location else {
                signalStatus = .acquiring
                return
            }
            if location.horizontalAccuracy < 0 {
                signalStatus = .acquiring
            } else if location.horizontalAccuracy > accuracyThresholdMeters {
                signalStatus = .weakAccuracy
            } else {
                signalStatus = .strong
            }
        @unknown default:
            signalStatus = .unavailable
        }
    }
}

extension LocationCoordinator: CLLocationManagerDelegate {
    nonisolated public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.authorizationStatus = status
            self.permissionManager.updateLocationAuthorization(status)
            self.refreshSignalStatus(for: status, location: self.latestLocation)
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                self.startUpdates()
            } else if status == .denied || status == .restricted {
                self.stopUpdates()
            }
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.latestLocation = location
            self.lastLocationError = nil
            self.refreshSignalStatus(for: self.authorizationStatus, location: location)
            self.onLocationSample?(location)
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        Task { @MainActor [weak self] in
            self?.latestHeading = newHeading
            self?.onHeadingSample?(newHeading)
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            if let clError = error as? CLError, clError.code == .denied {
                self.signalStatus = .permissionDenied
            } else {
                self.lastLocationError = error.localizedDescription
                self.signalStatus = .unavailable
            }
        }
    }
}
