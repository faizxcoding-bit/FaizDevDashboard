import SwiftUI

/// Dedicated Drive screen combining Speedometer, Source Selector (GPS / OBD-II / Automatic), OBD-II BLE, Trip Monitor, and Compass access.
public struct DriveView: View {
    @EnvironmentObject private var coordinator: AppCoordinator
    @EnvironmentObject private var preferences: UserPreferences
    @EnvironmentObject private var permissionManager: PermissionManager
    @EnvironmentObject private var locationCoordinator: LocationCoordinator
    @EnvironmentObject private var obd2Service: OBD2Service
    @EnvironmentObject private var speedManager: SpeedManager
    @EnvironmentObject private var tripManager: TripManager
    @EnvironmentObject private var compassManager: CompassManager

    @State private var showOBDScanner = false

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    SpeedometerClusterView(
                        speedManager: speedManager,
                        locationCoordinator: locationCoordinator,
                        preferences: preferences,
                        compact: false,
                        onRequestPermission: { permissionManager.openSystemSettings() }
                    )

                    speedSourceCard
                    obd2StatusCard
                    TripSummaryCardView(tripManager: tripManager, preferences: preferences) {}
                    navigationLinksCard
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .cockpitBackground()
            .navigationTitle("Drive")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showOBDScanner) {
                OBD2ScannerSheet(obd2Service: obd2Service)
            }
        }
    }

    private var speedSourceCard: some View {
        GlassCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Speed Source")
                        .font(CockpitTypography.cardTitle)
                        .foregroundStyle(ColorTokens.coolWhite)
                    Spacer()
                    StatusBadge("Active: \(speedManager.activeSource.rawValue)", tone: speedManager.activeSource == .unavailable ? .warning : .optimal)
                }

                Picker("Speed Source", selection: $preferences.speedSource) {
                    ForEach(SpeedSourcePreference.allCases) { source in
                        Text(source.displayName).tag(source)
                    }
                }
                .pickerStyle(.segmented)

                HStack {
                    Text("Accuracy Threshold: ±\(Int(preferences.gpsAccuracyThresholdMeters))m")
                        .font(CockpitTypography.microLabel)
                        .foregroundStyle(ColorTokens.subtleGrey)
                    Spacer()
                    Picker("Unit", selection: $preferences.speedUnit) {
                        ForEach(SpeedUnit.allCases) { unit in
                            Text(unit.displayTitle).tag(unit)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 140)
                }
            }
        }
    }

    private var obd2StatusCard: some View {
        GlassCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("OBD-II Telemetry (PID 010D)", systemImage: "cable.connector.horizontal")
                        .font(CockpitTypography.cardTitle)
                        .foregroundStyle(ColorTokens.coolWhite)
                    Spacer()
                    StatusBadge(
                        obd2Service.connectionState.isConnected ? "Connected" : "Offline",
                        tone: obd2Service.connectionState.isConnected ? .optimal : .neutral
                    )
                }

                Text(obd2Service.connectionState.displayLabel)
                    .font(CockpitTypography.caption)
                    .foregroundStyle(ColorTokens.subtleGrey)

                if let obdMPS = obd2Service.latestSpeedMPS, obd2Service.isReadingFresh() {
                    Text("Adapter Speed: \(CockpitFormatter.formatSpeed(metersPerSecond: obdMPS, unit: preferences.speedUnit)) \(preferences.speedUnit.displayTitle)")
                        .font(CockpitTypography.metricValue)
                        .foregroundStyle(ColorTokens.cyanNeon)
                }

                HStack {
                    Button("Manage BLE OBD-II") {
                        showOBDScanner = true
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(ColorTokens.electricBlue)

                    Spacer()

                    Toggle("Auto Trip", isOn: $preferences.automaticTripDetection)
                        .labelsHidden()
                    Text("Auto Trip")
                        .font(CockpitTypography.caption)
                        .foregroundStyle(ColorTokens.coolWhite)
                }
            }
        }
    }

    private var navigationLinksCard: some View {
        GlassCard(padding: 14) {
            VStack(spacing: 10) {
                NavigationLink {
                    TripHistoryView(tripManager: tripManager, preferences: preferences)
                } label: {
                    HStack {
                        Label("Trip History (\(tripManager.tripHistory.count))", systemImage: "clock.arrow.circlepath")
                            .font(CockpitTypography.cardTitle)
                            .foregroundStyle(ColorTokens.coolWhite)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(ColorTokens.subtleGrey)
                    }
                    .padding(.vertical, 4)
                }

                Divider().overlay(Color.white.opacity(0.08))

                NavigationLink {
                    CompassView()
                } label: {
                    HStack {
                        Label("Precision Compass (\(compassManager.cardinalDirection))", systemImage: "safari.fill")
                            .font(CockpitTypography.cardTitle)
                            .foregroundStyle(ColorTokens.coolWhite)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(ColorTokens.subtleGrey)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }
}
