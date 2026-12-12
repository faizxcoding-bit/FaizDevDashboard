import WidgetKit
import SwiftUI
import ActivityKit

// MARK: - Widget Timeline Provider

public struct DashboardWidgetEntry: TimelineEntry {
    public let date: Date
    public let snapshot: WidgetDashboardSnapshot
    public let speedUnit: SpeedUnit
}

public struct DashboardWidgetProvider: TimelineProvider {
    public func placeholder(in context: Context) -> DashboardWidgetEntry {
        DashboardWidgetEntry(date: .now, snapshot: WidgetDashboardSnapshot(), speedUnit: .kmh)
    }

    public func getSnapshot(in context: Context, completion: @escaping (DashboardWidgetEntry) -> Void) {
        completion(loadCurrentEntry())
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<DashboardWidgetEntry>) -> Void) {
        let entry = loadCurrentEntry()
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 5, to: .now) ?? .now.addingTimeInterval(300)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func loadCurrentEntry() -> DashboardWidgetEntry {
        let defaults = UserDefaults(suiteName: "group.com.faizdev.dashboard.shared") ?? .standard
        let unitRaw = defaults.string(forKey: "faizdev.pref.speedUnit") ?? SpeedUnit.kmh.rawValue
        let unit = SpeedUnit(rawValue: unitRaw) ?? .kmh
        return DashboardWidgetEntry(date: .now, snapshot: WidgetSnapshotStore.load(), speedUnit: unit)
    }
}

// MARK: - Home Screen Widget

public struct DashboardStatusWidget: Widget {
    public let kind = "com.faizdev.dashboard.statuswidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DashboardWidgetProvider()) { entry in
            DashboardWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    LinearGradient(
                        colors: [Color(red: 0.024, green: 0.043, blue: 0.094), Color(red: 0.043, green: 0.086, blue: 0.173)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
        }
        .configurationDisplayName("FaizDev Cockpit")
        .description("Live speed when valid, trip summary, weather, and compass heading.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

public struct DashboardWidgetEntryView: View {
    let entry: DashboardWidgetEntry
    @Environment(\.widgetFamily) private var family

    private var validSpeedText: String {
        guard entry.snapshot.isSpeedFresh(referenceDate: entry.date),
              let mps = entry.snapshot.speedMetersPerSecond else {
            return "--"
        }
        return CockpitFormatter.formatSpeed(metersPerSecond: mps, unit: entry.speedUnit)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("FaizDev", systemImage: "gauge.with.dots.needle.67percent")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color(red: 0.0, green: 0.898, blue: 1.0))
                Spacer()
                if let cardinal = entry.snapshot.compassCardinal,
                   let deg = entry.snapshot.compassHeadingDegrees {
                    Text("\(cardinal) \(Int(deg.rounded()))°")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.85))
                }
            }

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(validSpeedText)
                    .font(.system(size: family == .systemSmall ? 34 : 42, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)
                Text(entry.speedUnit.displayTitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color(red: 0.0, green: 0.898, blue: 1.0))
                Spacer()
                if let temp = entry.snapshot.weatherTempCelsius {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(CockpitFormatter.formatTemperature(celsius: temp))
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(.white)
                        Text(entry.snapshot.weatherLocationName ?? "Weather")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.7))
                            .lineLimit(1)
                    }
                }
            }

            if family != .systemSmall {
                HStack(spacing: 12) {
                    Text("Trip: \(entry.snapshot.activeTripState.capitalized)")
                    Text("•")
                    Text(CockpitFormatter.formatDistance(meters: entry.snapshot.activeTripDistanceMeters, unit: entry.speedUnit))
                    Text("•")
                    Text(CockpitFormatter.formatDuration(entry.snapshot.activeTripDurationSeconds))
                }
                .font(.caption2.weight(.medium))
                .foregroundStyle(.white.opacity(0.8))
                .lineLimit(1)
            }
        }
        .padding(4)
    }
}

// MARK: - Trip Live Activity

public struct TripLiveActivityWidget: Widget {
    public init() {}

    public var body: some WidgetConfiguration {
        ActivityConfiguration(for: TripActivityAttributes.self) { context in
            let unit = SpeedUnit(rawValue: context.state.speedUnitRaw) ?? .kmh
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("FaizDev Trip • \(context.state.statusLabel)", systemImage: "car.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color(red: 0.0, green: 0.898, blue: 1.0))
                    Spacer()
                    Text(context.attributes.startDate, style: .time)
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.75))
                }

                HStack(spacing: 16) {
                    VStack(alignment: .leading) {
                        Text("Distance")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.65))
                        Text(CockpitFormatter.formatDistance(meters: context.state.distanceMeters, unit: unit))
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(.white)
                    }
                    VStack(alignment: .leading) {
                        Text("Duration")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.65))
                        Text(CockpitFormatter.formatDuration(context.state.durationSeconds))
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(.white)
                    }
                    VStack(alignment: .leading) {
                        Text("Avg Speed")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.65))
                        Text("\(CockpitFormatter.formatSpeed(metersPerSecond: context.state.averageSpeedMPS, unit: unit)) \(unit.displayTitle)")
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(.white)
                    }
                }
            }
            .padding()
            .activityBackgroundTint(Color(red: 0.043, green: 0.086, blue: 0.173))
            .activitySystemActionForegroundColor(Color(red: 0.0, green: 0.898, blue: 1.0))
        } dynamicIsland: { context in
            let unit = SpeedUnit(rawValue: context.state.speedUnitRaw) ?? .kmh
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(CockpitFormatter.formatDistance(meters: context.state.distanceMeters, unit: unit))
                        .font(.headline.monospacedDigit())
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(CockpitFormatter.formatDuration(context.state.durationSeconds))
                        .font(.headline.monospacedDigit())
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Avg: \(CockpitFormatter.formatSpeed(metersPerSecond: context.state.averageSpeedMPS, unit: unit)) \(unit.displayTitle) • \(context.state.statusLabel)")
                        .font(.caption)
                }
            } compactLeading: {
                Image(systemName: "car.fill")
                    .foregroundStyle(Color(red: 0.0, green: 0.898, blue: 1.0))
            } compactTrailing: {
                Text(CockpitFormatter.formatDuration(context.state.durationSeconds))
                    .font(.caption2.monospacedDigit())
            } minimal: {
                Image(systemName: "gauge.with.dots.needle.67percent")
            }
        }
    }
}

// MARK: - Widget Bundle Entrypoint

@main
public struct FaizDevWidgetBundle: WidgetBundle {
    public init() {}

    public var body: some Widget {
        DashboardStatusWidget()
        TripLiveActivityWidget()
    }
}
