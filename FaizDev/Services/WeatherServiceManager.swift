import Foundation
import CoreLocation
import MapKit
import SwiftData
import WeatherKit

public struct LocationSearchSuggestion: Identifiable, Hashable, Sendable {
    public let id = UUID()
    public let title: String
    public let subtitle: String
    public let completion: MKLocalSearchCompletion?

    public init(title: String, subtitle: String, completion: MKLocalSearchCompletion? = nil) {
        self.title = title
        self.subtitle = subtitle
        self.completion = completion
    }

    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

/// Real Apple WeatherKit integration with MKLocalSearch and SwiftData saved locations.
/// Never fabricates weather or alerts; reports clear error/entitlement states if WeatherKit is unavailable.
@MainActor
public final class WeatherServiceManager: NSObject, ObservableObject {
    @Published public private(set) var loadState: WeatherLoadState = .idle
    @Published public private(set) var savedLocations: [SavedWeatherLocation] = []
    @Published public private(set) var searchResults: [LocationSearchSuggestion] = []
    @Published public private(set) var isSearchingLocations = false

    private let weatherService = WeatherService.shared
    private let geocoder = CLGeocoder()
    private let searchCompleter = MKLocalSearchCompleter()
    private let locationCoordinator: LocationCoordinator
    private let preferences: UserPreferences
    private let modelContext: ModelContext

    private var activeFetchTask: Task<Void, Never>?
    private var lastFetchDate: Date?
    private var lastFetchedLocationKey: String?

    public init(
        locationCoordinator: LocationCoordinator,
        preferences: UserPreferences,
        modelContext: ModelContext
    ) {
        self.locationCoordinator = locationCoordinator
        self.preferences = preferences
        self.modelContext = modelContext
        super.init()

        searchCompleter.delegate = self
        searchCompleter.resultTypes = .address
        loadSavedLocations()
    }

    public var currentWeatherSummary: CurrentWeatherData? {
        if case .loaded(let bundle) = loadState {
            return bundle.current
        }
        return nil
    }

    public var currentLocationName: String? {
        if case .loaded(let bundle) = loadState {
            return bundle.location.name
        }
        return nil
    }

    public func loadSavedLocations() {
        let descriptor = FetchDescriptor<SavedWeatherLocation>(
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )
        savedLocations = (try? modelContext.fetch(descriptor)) ?? []
    }

    public func refreshWeather(force: Bool = false) {
        activeFetchTask?.cancel()
        activeFetchTask = Task { [weak self] in
            await self?.performWeatherRefresh(force: force)
        }
    }

    public func selectCurrentGPSLocation() {
        preferences.weatherUseCurrentLocation = true
        preferences.selectedWeatherLocationId = nil
        refreshWeather(force: true)
    }

    public func selectSavedLocation(_ location: SavedWeatherLocation) {
        preferences.weatherUseCurrentLocation = false
        preferences.selectedWeatherLocationId = location.id.uuidString
        refreshWeather(force: true)
    }

    public func deleteSavedLocation(_ location: SavedWeatherLocation) {
        let wasSelected = preferences.selectedWeatherLocationId == location.id.uuidString
        modelContext.delete(location)
        try? modelContext.save()
        loadSavedLocations()
        if wasSelected {
            selectCurrentGPSLocation()
        }
    }

    public func updateLocationSearchQuery(_ query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            searchResults = []
            isSearchingLocations = false
            return
        }
        isSearchingLocations = true
        searchCompleter.queryFragment = trimmed
    }

    public func saveAndSelectSearchSuggestion(_ suggestion: LocationSearchSuggestion) async {
        guard let completion = suggestion.completion else { return }
        let request = MKLocalSearch.Request(completion: completion)
        let search = MKLocalSearch(request: request)
        do {
            let response = try await search.start()
            guard let item = response.mapItems.first else { return }
            let coordinate = item.placemark.coordinate
            let name = item.name ?? suggestion.title
            let subtitle = [item.placemark.locality, item.placemark.country]
                .compactMap { $0 }
                .joined(separator: ", ")

            let saved = SavedWeatherLocation(
                name: name,
                subtitle: subtitle,
                latitude: coordinate.latitude,
                longitude: coordinate.longitude
            )
            modelContext.insert(saved)
            try? modelContext.save()
            loadSavedLocations()
            selectSavedLocation(saved)
        } catch {
            loadState = .unavailable(reason: "Could not resolve selected location: \(error.localizedDescription)")
        }
    }

    private func performWeatherRefresh(force: Bool) async {
        let targetDescriptor: WeatherLocationDescriptor

        if preferences.weatherUseCurrentLocation || preferences.selectedWeatherLocationId == nil {
            let auth = locationCoordinator.authorizationStatus
            if auth == .denied || auth == .restricted {
                loadState = .permissionDenied
                return
            }
            guard let gpsLocation = locationCoordinator.latestLocation else {
                loadState = .unavailable(reason: "Waiting for GPS coordinates to load local weather.")
                return
            }
            let placeName = await reverseGeocodeName(for: gpsLocation)
            targetDescriptor = WeatherLocationDescriptor(
                id: "gps",
                name: placeName.name,
                subtitle: placeName.subtitle,
                latitude: gpsLocation.coordinate.latitude,
                longitude: gpsLocation.coordinate.longitude,
                isCurrentLocation: true
            )
        } else if let selectedId = preferences.selectedWeatherLocationId,
                  let saved = savedLocations.first(where: { $0.id.uuidString == selectedId }) {
            targetDescriptor = WeatherLocationDescriptor(
                id: saved.id.uuidString,
                name: saved.name,
                subtitle: saved.subtitle,
                latitude: saved.latitude,
                longitude: saved.longitude,
                isCurrentLocation: false
            )
        } else {
            loadState = .unavailable(reason: "Selected weather location not found.")
            return
        }

        let locationKey = "\(targetDescriptor.id)-\(String(format: "%.2f", targetDescriptor.latitude))-\(String(format: "%.2f", targetDescriptor.longitude))"
        if !force,
           let lastFetchDate,
           lastFetchedLocationKey == locationKey,
           Date.now.timeIntervalSince(lastFetchDate) < 300,
           case .loaded = loadState {
            return
        }

        loadState = .loading
        let clLocation = CLLocation(latitude: targetDescriptor.latitude, longitude: targetDescriptor.longitude)

        do {
            let weather = try await weatherService.weather(for: clLocation)
            let alerts = try? await weatherService.weather(for: clLocation, including: .alerts)

            let todayForecast = weather.dailyForecast.first
            let currentData = CurrentWeatherData(
                temperatureCelsius: weather.currentWeather.temperature.converted(to: .celsius).value,
                apparentTemperatureCelsius: weather.currentWeather.apparentTemperature.converted(to: .celsius).value,
                conditionDescription: weather.currentWeather.condition.description,
                symbolName: weather.currentWeather.symbolName,
                humidity: weather.currentWeather.humidity,
                windSpeedMPS: weather.currentWeather.wind.speed.converted(to: .metersPerSecond).value,
                windDirectionDegrees: weather.currentWeather.wind.direction.converted(to: .degrees).value,
                windCompassAbbreviation: CompassMath.cardinalDirection(
                    for: weather.currentWeather.wind.direction.converted(to: .degrees).value
                ),
                visibilityMeters: weather.currentWeather.visibility.converted(to: .meters).value,
                uvIndex: weather.currentWeather.uvIndex.value,
                precipitationChance: weather.hourlyForecast.first?.precipitationChance,
                sunrise: todayForecast?.sun.sunrise,
                sunset: todayForecast?.sun.sunset,
                updatedAt: weather.currentWeather.date
            )

            let hourly = Array(weather.hourlyForecast.prefix(24)).map { hour in
                HourlyWeatherPoint(
                    id: hour.date,
                    date: hour.date,
                    temperatureCelsius: hour.temperature.converted(to: .celsius).value,
                    conditionDescription: hour.condition.description,
                    symbolName: hour.symbolName,
                    precipitationChance: hour.precipitationChance,
                    windSpeedMPS: hour.wind.speed.converted(to: .metersPerSecond).value
                )
            }

            let daily = Array(weather.dailyForecast.prefix(7)).map { day in
                DailyWeatherPoint(
                    id: day.date,
                    date: day.date,
                    highTemperatureCelsius: day.highTemperature.converted(to: .celsius).value,
                    lowTemperatureCelsius: day.lowTemperature.converted(to: .celsius).value,
                    conditionDescription: day.condition.description,
                    symbolName: day.symbolName,
                    precipitationChance: day.precipitationChance
                )
            }

            let mappedAlerts: [WeatherAlertItem] = (alerts ?? []).map { alert in
                WeatherAlertItem(
                    id: "\(alert.source)-\(alert.summary)",
                    summary: alert.summary,
                    severity: String(describing: alert.severity).capitalized,
                    source: alert.source,
                    detailsURL: alert.detailsURL
                )
            }

            let bundle = WeatherBundle(
                location: targetDescriptor,
                current: currentData,
                hourly: hourly,
                daily: daily,
                alerts: mappedAlerts
            )

            lastFetchDate = .now
            lastFetchedLocationKey = locationKey
            loadState = .loaded(bundle)
            persistWidgetWeather(bundle: bundle)
        } catch {
            let rawMessage = error.localizedDescription
            let friendly: String
            if rawMessage.localizedCaseInsensitiveContains("JWT") || rawMessage.localizedCaseInsensitiveContains("WeatherDaemon") || rawMessage.localizedCaseInsensitiveContains("entitlement") {
                friendly = "WeatherKit requires an Apple Developer Program App ID with the WeatherKit capability enabled and properly signed in Xcode."
            } else {
                friendly = "WeatherKit unavailable: \(rawMessage)"
            }
            loadState = .unavailable(reason: friendly)
        }
    }

    private func reverseGeocodeName(for location: CLLocation) async -> (name: String, subtitle: String) {
        do {
            let placemarks = try await geocoder.reverseGeocodeLocation(location)
            if let first = placemarks.first {
                let name = first.locality ?? first.name ?? "Current Location"
                let subtitle = [first.administrativeArea, first.country].compactMap { $0 }.joined(separator: ", ")
                return (name, subtitle)
            }
        } catch {
            // Fall back to coordinate label when offline geocoding fails
        }
        return ("Current GPS Location", String(format: "%.3f, %.3f", location.coordinate.latitude, location.coordinate.longitude))
    }

    private func persistWidgetWeather(bundle: WeatherBundle) {
        var snapshot = WidgetSnapshotStore.load()
        snapshot.weatherTempCelsius = bundle.current.temperatureCelsius
        snapshot.weatherCondition = bundle.current.conditionDescription
        snapshot.weatherSymbolName = bundle.current.symbolName
        snapshot.weatherLocationName = bundle.location.name
        snapshot.weatherTimestamp = bundle.current.updatedAt
        WidgetSnapshotStore.save(snapshot)
    }
}

extension WeatherServiceManager: MKLocalSearchCompleterDelegate {
    nonisolated public func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        let mapped = completer.results.prefix(8).map {
            LocationSearchSuggestion(title: $0.title, subtitle: $0.subtitle, completion: $0)
        }
        Task { @MainActor [weak self] in
            self?.searchResults = Array(mapped)
            self?.isSearchingLocations = false
        }
    }

    nonisolated public func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        Task { @MainActor [weak self] in
            self?.isSearchingLocations = false
        }
    }
}
