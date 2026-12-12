import Foundation
import UIKit
import CarPlay

public enum CarPlayVideoPolicy {
    /// Strict safety evaluation: video playback on CarPlay is NEVER permitted while moving or without verified Apple entitlement.
    public static func canPresentVideo(
        hasApprovedVideoEntitlement: Bool,
        isVehicleParked: Bool,
        currentSpeedMPS: Double?
    ) -> Bool {
        guard hasApprovedVideoEntitlement else { return false }
        guard isVehicleParked else { return false }
        if let speed = currentSpeedMPS, speed > 0.2 {
            return false
        }
        return true
    }
}

/// Dedicated CarPlay Video Scene Delegate.
/// IMPORTANT: Apple restricts CarPlay Video to officially approved apps and parked-only vehicle states.
/// If Apple has not granted the CarPlay Video entitlement, this scene presents a clear notice and blocks video playback.
@MainActor
public final class CarPlayVideoSceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {
    private var interfaceController: CPInterfaceController?

    /// Reads compile/plist entitlement verification flag (defaults to false unless an Apple-approved CarPlay Video target sets it).
    private var hasApprovedVideoEntitlement: Bool {
        (Bundle.main.object(forInfoDictionaryKey: "FAIZDEV_CARPLAY_VIDEO_ENTITLED") as? Bool) == true
    }

    nonisolated public func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController
    ) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.interfaceController = interfaceController
            self.presentAppropriateTemplate(on: interfaceController)
        }
    }

    nonisolated public func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnectInterfaceController interfaceController: CPInterfaceController
    ) {
        Task { @MainActor [weak self] in
            self?.interfaceController = nil
        }
    }

    private func presentAppropriateTemplate(on controller: CPInterfaceController) {
        let speed = AppCoordinator.shared.speedManager.currentSpeedMPS
        let isParked = (speed ?? 0) <= 0.2

        let allowed = CarPlayVideoPolicy.canPresentVideo(
            hasApprovedVideoEntitlement: hasApprovedVideoEntitlement,
            isVehicleParked: isParked,
            currentSpeedMPS: speed
        )

        let statusTitle: String
        let detailText: String

        if !hasApprovedVideoEntitlement {
            statusTitle = "CarPlay Video Entitlement Required"
            detailText = "Apple has not granted the restricted CarPlay Video entitlement to this build. Video playback remains available on iPhone in FaizDev Video when parked."
        } else if !allowed {
            statusTitle = "Parked Vehicle Required"
            detailText = "CarPlay Video playback is strictly disabled while the vehicle is in motion."
        } else {
            statusTitle = "CarPlay Video Ready (Parked)"
            detailText = "Select a saved local playlist item from iPhone while parked."
        }

        let infoTemplate = CPInformationTemplate(
            title: "FaizDev Video",
            layout: .leading,
            items: [
                CPInformationItem(title: "Status", detail: statusTitle),
                CPInformationItem(title: "Safety Policy", detail: detailText)
            ],
            actions: []
        )
        controller.setRootTemplate(infoTemplate, animated: true, completion: nil)
    }
}
