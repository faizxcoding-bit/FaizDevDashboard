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
                alerts: mappedAlerts,
                providerAttribution: "Powered by  Weather"
            )

            lastFetchDate = .now
            lastFetchedLocationKey = locationKey
            loadState = .loaded(bundle)
            persistWidgetWeather(bundle: bundle)
        } catch {
            // If WeatherKit is unavailable (e.g., personal/free Apple ID build without WeatherKit entitlement),
            // fetch real live meteorological data from Open-Meteo for the selected coordinates.
            do {
                let fallbackBundle = try await OpenMeteoWeatherClient.fetchWeather(for: targetDescriptor)
                lastFetchDate = .now
                lastFetchedLocationKey = locationKey
                loadState = .loaded(fallbackBundle)
                persistWidgetWeather(bundle: fallbackBundle)
            } catch let fallbackError {
                loadState = .unavailable(reason: "WeatherKit unavailable (\(error.localizedDescription)). Live fallback failed: \(fallbackError.localizedDescription)")
            }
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

// MARK: - Open-Meteo Real Meteorological Fallback

private enum OpenMeteoWeatherClient {
    static func fetchWeather(for location: WeatherLocationDescriptor) async throws -> WeatherBundle {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(location.latitude)),
            URLQueryItem(name: "longitude", value: String(location.longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,wind_speed_10m,wind_direction_10m"),
            URLQueryItem(name: "hourly", value: "temperature_2m,precipitation_probability,weather_code,wind_speed_10m"),
            URLQueryItem(name: "daily", value: "weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,precipitation_probability_max,uv_index_max"),
            URLQueryItem(name: "wind_speed_unit", value: "ms"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "forecast_days", value: "7")
        ]
        guard let url = components?.url else {
            throw URLError(.badURL)
        }

        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }

        let dto = try JSONDecoder().decode(OpenMeteoResponse.self, from: data)
        let tz = dto.timezone.flatMap(TimeZone.init(identifier:)) ?? .current

        let isoMinuteFormatter = DateFormatter()
        isoMinuteFormatter.locale = Locale(identifier: "en_US_POSIX")
        isoMinuteFormatter.timeZone = tz
        isoMinuteFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm"

        let dateOnlyFormatter = DateFormatter()
        dateOnlyFormatter.locale = Locale(identifier: "en_US_POSIX")
        dateOnlyFormatter.timeZone = tz
        dateOnlyFormatter.dateFormat = "yyyy-MM-dd"

        let isDay = (dto.current.is_day ?? 1) == 1
        let currentInfo = mapWMOCode(dto.current.weather_code, isDay: isDay)

        let now = Date.now
        var hourlyPoints: [HourlyWeatherPoint] = []
        if let times = dto.hourly?.time,
           let temps = dto.hourly?.temperature_2m {
            let probs = dto.hourly?.precipitation_probability ?? []
            let codes = dto.hourly?.weather_code ?? []
            let winds = dto.hourly?.wind_speed_10m ?? []

            for idx in times.indices {
                guard let date = isoMinuteFormatter.date(from: times[idx]),
                      date >= now.addingTimeInterval(-3600) else { continue }
                let code = idx < codes.count ? codes[idx] : dto.current.weather_code
                let info = mapWMOCode(code, isDay: true)
                let prob = idx < probs.count ? Double(probs[idx] ?? 0) / 100.0 : 0.0
                let wind = idx < winds.count ? (winds[idx] ?? dto.current.wind_speed_10m) : dto.current.wind_speed_10m
                hourlyPoints.append(
                    HourlyWeatherPoint(
                        id: date,
                        date: date,
                        temperatureCelsius: temps[idx],
                        conditionDescription: info.description,
                        symbolName: info.symbol,
                        precipitationChance: prob,
                        windSpeedMPS: wind
                    )
                )
                if hourlyPoints.count >= 24 { break }
            }
        }

        var dailyPoints: [DailyWeatherPoint] = []
        var todaySunrise: Date?
        var todaySunset: Date?
        var todayUV: Int?
        var todayPrecipChance: Double?

        if let dates = dto.daily?.time,
           let highs = dto.daily?.temperature_2m_max,
           let lows = dto.daily?.temperature_2m_min {
            let codes = dto.daily?.weather_code ?? []
            let probs = dto.daily?.precipitation_probability_max ?? []
            let sunrises = dto.daily?.sunrise ?? []
            let sunsets = dto.daily?.sunset ?? []
            let uvs = dto.daily?.uv_index_max ?? []

            for idx in dates.indices {
                guard let date = dateOnlyFormatter.date(from: dates[idx]),
                      idx < highs.count,
                      idx < lows.count else { continue }
                let code = idx < codes.count ? codes[idx] : dto.current.weather_code
                let info = mapWMOCode(code, isDay: true)
                let prob = idx < probs.count ? Double(probs[idx] ?? 0) / 100.0 : 0.0
                if idx == 0 {
                    todaySunrise = idx < sunrises.count ? isoMinuteFormatter.date(from: sunrises[idx]) : nil
                    todaySunset = idx < sunsets.count ? isoMinuteFormatter.date(from: sunsets[idx]) : nil
                    if idx < uvs.count, let uv = uvs[idx] { todayUV = Int(uv.rounded()) }
                    todayPrecipChance = hourlyPoints.first?.precipitationChance ?? prob
                }
                dailyPoints.append(
                    DailyWeatherPoint(
                        id: date,
                        date: date,
                        highTemperatureCelsius: highs[idx],
                        lowTemperatureCelsius: lows[idx],
                        conditionDescription: info.description,
                        symbolName: info.symbol,
                        precipitationChance: prob
                    )
                )
            }
        }

        let currentData = CurrentWeatherData(
            temperatureCelsius: dto.current.temperature_2m,
            apparentTemperatureCelsius: dto.current.apparent_temperature ?? dto.current.temperature_2m,
            conditionDescription: currentInfo.description,
            symbolName: currentInfo.symbol,
            humidity: (dto.current.relative_humidity_2m ?? 0) / 100.0,
            windSpeedMPS: dto.current.wind_speed_10m,
            windDirectionDegrees: dto.current.wind_direction_10m ?? 0,
            windCompassAbbreviation: CompassMath.cardinalDirection(for: dto.current.wind_direction_10m ?? 0),
            visibilityMeters: nil,
            uvIndex: todayUV,
            precipitationChance: todayPrecipChance,
            sunrise: todaySunrise,
            sunset: todaySunset,
            updatedAt: now
        )

        return WeatherBundle(
            location: location,
            current: currentData,
            hourly: hourlyPoints,
            daily: dailyPoints,
            alerts: [],
            providerAttribution: "Powered by Open-Meteo (WeatherKit entitlement inactive)"
        )
    }

    private static func mapWMOCode(_ code: Int, isDay: Bool) -> (description: String, symbol: String) {
        switch code {
        case 0:
            return ("Clear Sky", isDay ? "sun.max.fill" : "moon.stars.fill")
        case 1:
            return ("Mainly Clear", isDay ? "sun.max.fill" : "moon.fill")
        case 2:
            return ("Partly Cloudy", isDay ? "cloud.sun.fill" : "cloud.moon.fill")
        case 3:
            return ("Overcast", "cloud.fill")
        case 45, 48:
            return ("Fog", "cloud.fog.fill")
        case 51, 53, 55, 56, 57:
            return ("Drizzle", "cloud.drizzle.fill")
        case 61, 63, 66, 80, 81:
            return ("Rain", "cloud.rain.fill")
        case 65, 67, 82:
            return ("Heavy Rain", "cloud.heavyrain.fill")
        case 71, 73, 75, 77, 85, 86:
            return ("Snow", "cloud.snow.fill")
        case 95, 96, 99:
            return ("Thunderstorm", "cloud.bolt.rain.fill")
        default:
            return ("Cloudy", "cloud.fill")
        }
    }
}

private struct OpenMeteoResponse: Decodable {
    struct CurrentDTO: Decodable {
        let temperature_2m: Double
        let relative_humidity_2m: Double?
        let apparent_temperature: Double?
        let is_day: Int?
        let weather_code: Int
        let wind_speed_10m: Double
        let wind_direction_10m: Double?
    }

    struct HourlyDTO: Decodable {
        let time: [String]
        let temperature_2m: [Double]
        let precipitation_probability: [Int?]?
        let weather_code: [Int]?
        let wind_speed_10m: [Double?]?
    }

    struct DailyDTO: Decodable {
        let time: [String]
        let weather_code: [Int]?
        let temperature_2m_max: [Double]
        let temperature_2m_min: [Double]
        let sunrise: [String]?
        let sunset: [String]?
        let precipitation_probability_max: [Int?]?
        let uv_index_max: [Double?]?
    }

    let timezone: String?
    let current: CurrentDTO
    let hourly: HourlyDTO?
    let daily: DailyDTO?
}
