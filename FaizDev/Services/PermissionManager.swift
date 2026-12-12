import Foundation
import CoreLocation
import CoreBluetooth
import CoreMotion
import UserNotifications
import UIKit

public enum PermissionState: String, Sendable {
    case notDetermined = "Not Requested"
    case authorized = "Authorized"
    case authorizedAlways = "Always Authorized"
    case denied = "Denied"
    case restricted = "Restricted"
    case unavailable = "Unavailable"
}

/// Centralizes permission inspection and iOS Settings navigation across Location, Bluetooth, Motion, and Notifications.
@MainActor
public final class PermissionManager: ObservableObject {
    @Published public private(set) var locationState: PermissionState = .notDetermined
    @Published public private(set) var bluetoothState: PermissionState = .notDetermined
    @Published public private(set) var motionState: PermissionState = .notDetermined
    @Published public private(set) var notificationState: PermissionState = .notDetermined

    public init() {
        refreshNonAsyncPermissions()
        Task { await refreshNotificationStatus() }
    }

    public func refreshNonAsyncPermissions() {
        updateLocationAuthorization(CLLocationManager().authorizationStatus)
        updateBluetoothAuthorization(CBCentralManager.authorization)
        updateMotionAuthorization(CMMotionActivityManager.authorizationStatus())
    }

    public func updateLocationAuthorization(_ status: CLAuthorizationStatus) {
        switch status {
        case .notDetermined: locationState = .notDetermined
        case .restricted: locationState = .restricted
        case .denied: locationState = .denied
        case .authorizedWhenInUse: locationState = .authorized
        case .authorizedAlways: locationState = .authorizedAlways
        @unknown default: locationState = .notDetermined
        }
    }

    public func updateBluetoothAuthorization(_ status: CBManagerAuthorization) {
        switch status {
        case .notDetermined: bluetoothState = .notDetermined
        case .restricted: bluetoothState = .restricted
        case .denied: bluetoothState = .denied
        case .allowedAlways: bluetoothState = .authorized
        @unknown default: bluetoothState = .notDetermined
        }
    }

    public func updateMotionAuthorization(_ status: CMAuthorizationStatus) {
        switch status {
        case .notDetermined: motionState = .notDetermined
        case .restricted: motionState = .restricted
        case .denied: motionState = .denied
        case .authorized: motionState = .authorized
        @unknown default: motionState = .notDetermined
        }
    }

    public func refreshNotificationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined: notificationState = .notDetermined
        case .denied: notificationState = .denied
        case .authorized, .provisional, .ephemeral: notificationState = .authorized
        @unknown default: notificationState = .notDetermined
        }
    }

    public func requestNotifications() async {
        do {
            _ = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        } catch {
            // Notification authorization failures leave status accurate on refresh
        }
        await refreshNotificationStatus()
    }

    public func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
