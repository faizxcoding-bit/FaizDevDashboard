import Foundation
import UIKit
import CarPlay
import Combine

/// Genuine Apple CarPlay CPTemplateApplicationSceneDelegate.
/// Requires an Apple-approved CarPlay entitlement (e.g., com.apple.developer.carplay-driving-task or carplay-audio)
/// matching the app's approved CarPlay category.
@MainActor
public final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {
    private var interfaceController: CPInterfaceController?
    private var cancellables = Set<AnyCancellable>()
    private var dashboardTemplate: CPInformationTemplate?
    private var weatherTemplate: CPInformationTemplate?
    private var mediaTemplate: CPListTemplate?

    nonisolated public func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController
    ) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.interfaceController = interfaceController
            self.setupTemplates(with: interfaceController)
            self.observeCoordinatorUpdates()
        }
    }

    nonisolated public func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnectInterfaceController interfaceController: CPInterfaceController
    ) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.cancellables.removeAll()
            self.interfaceController = nil
            self.dashboardTemplate = nil
            self.weatherTemplate = nil
            self.mediaTemplate = nil
        }
    }

    private func setupTemplates(with controller: CPInterfaceController) {
        let driveInfo = CPInformationTemplate(
            title: "FaizDev Drive",
            layout: .leading,
            items: buildDriveItems(),
            actions: buildDriveActions()
        )
        driveInfo.tabTitle = "Drive"
        driveInfo.tabImage = UIImage(systemName: "gauge.with.dots.needle.67percent")
        self.dashboardTemplate = driveInfo

        let weatherInfo = CPInformationTemplate(
            title: "Weather",
            layout: .leading,
            items: buildWeatherItems(),
            actions: []
        )
        weatherInfo.tabTitle = "Weather"
        weatherInfo.tabImage = UIImage(systemName: "cloud.sun.fill")
        self.weatherTemplate = weatherInfo

        let mediaList = CPListTemplate(title: "Media", sections: buildMediaSections())
        mediaList.tabTitle = "Media"
        mediaList.tabImage = UIImage(systemName: "music.note.list")
        self.mediaTemplate = mediaList

        let tabBar = CPTabBarTemplate(templates: [driveInfo, weatherInfo, mediaList])
        controller.setRootTemplate(tabBar, animated: true, completion: nil)
    }

    private func observeCoordinatorUpdates() {
        let coordinator = AppCoordinator.shared
        Publishers.CombineLatest3(
            coordinator.speedManager.$currentSpeedMPS,
            coordinator.tripManager.$snapshot,
            coordinator.weatherManager.$loadState
        )
        .throttle(for: .seconds(2), scheduler: RunLoop.main, latest: true)
        .sink { [weak self] _, _, _ in
            self?.refreshTemplates()
        }
        .store(in: &cancellables)
    }

    private func refreshTemplates() {
        dashboardTemplate?.items = buildDriveItems()
        dashboardTemplate?.actions = buildDriveActions()
        weatherTemplate?.items = buildWeatherItems()
        mediaTemplate?.updateSections(buildMediaSections())
    }

    private func buildDriveItems() -> [CPInformationItem] {
        let coordinator = AppCoordinator.shared
        let unit = coordinator.preferences.speedUnit
        let speedValue = coordinator.speedManager.displayedSpeedValue(unit: unit)
            .map { String(format: "%.0f %@", $0, unit.displayTitle) } ?? "Unavailable"
        let source = coordinator.speedManager.activeSource.rawValue
        let trip = coordinator.tripManager.snapshot
        let distance = CockpitFormatter.formatDistance(meters: trip.distanceMeters, unit: unit)
        let duration = CockpitFormatter.formatDuration(trip.durationSeconds)
        let heading = coordinator.compassManager.headingDegrees
            .map { "\(coordinator.compassManager.cardinalDirection) (\(Int($0.rounded()))°)" } ?? "Unavailable"

        return [
            CPInformationItem(title: "Speed (\(source))", detail: speedValue),
            CPInformationItem(title: "Compass", detail: heading),
            CPInformationItem(title: "Trip Status", detail: trip.state.rawValue.capitalized),
            CPInformationItem(title: "Trip Distance / Time", detail: "\(distance) • \(duration)")
        ]
    }

    private func buildDriveActions() -> [CPTextButton] {
        let tripManager = AppCoordinator.shared.tripManager
        switch tripManager.snapshot.state {
        case .idle:
            return [
                CPTextButton(title: "Start Trip", textStyle: .confirm) { _ in
                    tripManager.startManualTrip()
                }
            ]
        case .active:
            return [
                CPTextButton(title: "Pause Trip", textStyle: .normal) { _ in
                    tripManager.pauseTrip()
                },
                CPTextButton(title: "End Trip", textStyle: .cancel) { _ in
                    tripManager.endTrip()
                }
            ]
        case .paused:
            return [
                CPTextButton(title: "Resume Trip", textStyle: .confirm) { _ in
                    tripManager.resumeTrip()
                },
                CPTextButton(title: "End Trip", textStyle: .cancel) { _ in
                    tripManager.endTrip()
                }
            ]
        }
    }

    private func buildWeatherItems() -> [CPInformationItem] {
        let coordinator = AppCoordinator.shared
        switch coordinator.weatherManager.loadState {
        case .loaded(let bundle):
            return [
                CPInformationItem(title: "Location", detail: bundle.location.name),
                CPInformationItem(
                    title: "Temperature",
                    detail: CockpitFormatter.formatTemperature(celsius: bundle.current.temperatureCelsius)
                ),
                CPInformationItem(title: "Condition", detail: bundle.current.conditionDescription),
                CPInformationItem(
                    title: "Wind",
                    detail: CockpitFormatter.formatWindSpeed(
                        metersPerSecond: bundle.current.windSpeedMPS,
                        unit: coordinator.preferences.speedUnit
                    )
                )
            ]
        case .permissionDenied:
            return [CPInformationItem(title: "Weather", detail: "Location permission denied on iPhone")]
        case .unavailable(let reason):
            return [CPInformationItem(title: "Weather Unavailable", detail: reason)]
        case .idle, .loading:
            return [CPInformationItem(title: "Weather", detail: "Waiting for WeatherKit update")]
        }
    }

    private func buildMediaSections() -> [CPListSection] {
        let coordinator = AppCoordinator.shared
        let items: [CPListItem] = MediaServiceType.allCases.map { service in
            let installed = coordinator.mediaCoordinator.installedApps[service] ?? false
            let subtitle = installed ? "Installed on iPhone (audio handoff)" : "Web fallback only"
            let item = CPListItem(text: service.displayName, detailText: subtitle)
            item.handler = { _, completion in
                completion()
            }
            return item
        }
        let noteItem = CPListItem(
            text: "CarPlay Video Playback",
            detailText: "Blocked while driving; requires separate Apple-approved CarPlay Video entitlement and parked vehicle state."
        )
        return [
            CPListSection(items: items, header: "Audio Services", sectionIndexTitle: nil),
            CPListSection(items: [noteItem], header: "Safety & Entitlements", sectionIndexTitle: nil)
        ]
    }
}
