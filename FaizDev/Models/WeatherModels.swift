import Foundation
import SwiftData

/// Saved geographic location for manual WeatherKit queries.
@Model
public final class SavedWeatherLocation {
    @Attribute(.unique) public var id: UUID
    public var name: String
    public var subtitle: String
    public var latitude: Double
    public var longitude: Double
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        name: String,
        subtitle: String = "",
        latitude: Double,
        longitude: Double,
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.subtitle = subtitle
        self.latitude = latitude
        self.longitude = longitude
        self.createdAt = createdAt
    }
}

public struct WeatherLocationDescriptor: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let subtitle: String
    public let latitude: Double
    public let longitude: Double
    public let isCurrentLocation: Bool

    public init(
        id: String,
        name: String,
        subtitle: String,
        latitude: Double,
        longitude: Double,
        isCurrentLocation: Bool
    ) {
        self.id = id
        self.name = name
        self.subtitle = subtitle
        self.latitude = latitude
        self.longitude = longitude
        self.isCurrentLocation = isCurrentLocation
    }
}

public struct CurrentWeatherData: Equatable, Sendable {
    public let temperatureCelsius: Double
    public let apparentTemperatureCelsius: Double
    public let conditionDescription: String
    public let symbolName: String
    public let humidity: Double
    public let windSpeedMPS: Double
    public let windDirectionDegrees: Double
    public let windCompassAbbreviation: String
    public let visibilityMeters: Double?
    public let uvIndex: Int?
    public let precipitationChance: Double?
    public let sunrise: Date?
    public let sunset: Date?
    public let updatedAt: Date
}

public struct HourlyWeatherPoint: Identifiable, Equatable, Sendable {
    public let id: Date
    public let date: Date
    public let temperatureCelsius: Double
    public let conditionDescription: String
    public let symbolName: String
    public let precipitationChance: Double
    public let windSpeedMPS: Double
}

public struct DailyWeatherPoint: Identifiable, Equatable, Sendable {
    public let id: Date
    public let date: Date
    public let highTemperatureCelsius: Double
    public let lowTemperatureCelsius: Double
    public let conditionDescription: String
    public let symbolName: String
    public let precipitationChance: Double
}

public struct WeatherAlertItem: Identifiable, Equatable, Sendable {
    public let id: String
    public let summary: String
    public let severity: String
    public let source: String
    public let detailsURL: URL?
}

public struct WeatherBundle: Equatable, Sendable {
    public let location: WeatherLocationDescriptor
    public let current: CurrentWeatherData
    public let hourly: [HourlyWeatherPoint]
    public let daily: [DailyWeatherPoint]
    public let alerts: [WeatherAlertItem]
    public let providerAttribution: String

    public init(
        location: WeatherLocationDescriptor,
        current: CurrentWeatherData,
        hourly: [HourlyWeatherPoint],
        daily: [DailyWeatherPoint],
        alerts: [WeatherAlertItem],
        providerAttribution: String = "Powered by  Weather"
    ) {
        self.location = location
        self.current = current
        self.hourly = hourly
        self.daily = daily
        self.alerts = alerts
        self.providerAttribution = providerAttribution
    }
}

public enum WeatherLoadState: Equatable, Sendable {
    case idle
    case loading
    case loaded(WeatherBundle)
    case permissionDenied
    case unavailable(reason: String)
}
