import SwiftUI

/// Dedicated Midnight Neon Glass Drive telemetry & vehicle monitoring screen.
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
            .toolbarColorScheme(.dark, for: .navigationBar)
            .sheet(isPresented: $showOBDScanner) {
                OBD2ScannerSheet(obd2Service: obd2Service)
            }
        }
    }

    private var speedSourceCard: some View {
        GlassCard(level: .primary, padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("Speed Source", systemImage: "speedometer")
                        .font(CockpitTypography.cardTitle)
                        .foregroundStyle(ColorTokens.iceWhite)
                    Spacer()
                    StatusBadge(
                        "Active: \(speedManager.activeSource.rawValue)",
                        tone: speedManager.activeSource == .unavailable ? .neutral : .optimal
                    )
                }

                NeonSegmentedSelector(
                    options: SpeedSourcePreference.allCases,
                    selection: $preferences.speedSource,
                    titleForOption: { $0.displayName }
                )

                HStack {
                    Text("Accuracy Gate: ±\(Int(preferences.gpsAccuracyThresholdMeters))m")
                        .font(CockpitTypography.microLabel)
                        .foregroundStyle(ColorTokens.secondaryText)
                    Spacer()
                    NeonSegmentedSelector(
                        options: SpeedUnit.allCases,
                        selection: $preferences.speedUnit,
                        titleForOption: { $0.displayTitle }
                    )
                    .frame(width: 146)
                }
            }
        }
    }

    private var obd2StatusCard: some View {
        let isConnected = obd2Service.connectionState.isConnected
        return GlassCard(
            level: isConnected ? .neon : .primary,
            padding: 14,
            glowColor: isConnected ? ColorTokens.cyanNeon : nil
        ) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("OBD-II Telemetry (PID 010D)", systemImage: "cable.connector.horizontal")
                        .font(CockpitTypography.cardTitle)
                        .foregroundStyle(ColorTokens.iceWhite)
                    Spacer()
                    StatusBadge(
                        isConnected ? "Connected" : "Offline",
                        tone: isConnected ? .optimal : .neutral
                    )
                }

                Text(obd2Service.connectionState.displayLabel)
                    .font(CockpitTypography.caption)
                    .foregroundStyle(isConnected ? ColorTokens.cyanNeon : ColorTokens.secondaryText)

                if let obdMPS = obd2Service.latestSpeedMPS, obd2Service.isReadingFresh() {
                    MetricTile(
                        title: "Live Adapter Speed",
                        value: "\(CockpitFormatter.formatSpeed(metersPerSecond: obdMPS, unit: preferences.speedUnit)) \(preferences.speedUnit.displayTitle)",
                        systemImage: "bolt.horizontal.fill",
                        accentColor: ColorTokens.cyanNeon
                    )
                }

                HStack(spacing: 12) {
                    Button("Manage BLE OBD-II") {
                        showOBDScanner = true
                    }
                    .buttonStyle(.neonPrimaryCompact)

                    Spacer()

                    Toggle(isOn: $preferences.automaticTripDetection) {
                        Text("Auto Trip")
                            .font(CockpitTypography.caption.weight(.semibold))
                            .foregroundStyle(ColorTokens.iceWhite)
                    }
                    .tint(ColorTokens.electricBlue)
                    .fixedSize()
                }
            }
        }
    }

    private var navigationLinksCard: some View {
        GlassCard(level: .secondary, padding: 14) {
            VStack(spacing: 10) {
                NavigationLink {
                    TripHistoryView(tripManager: tripManager, preferences: preferences)
                } label: {
                    HStack {
                        Label("Trip History (\(tripManager.tripHistory.count))", systemImage: "clock.arrow.circlepath")
                            .font(CockpitTypography.cardTitle)
                            .foregroundStyle(ColorTokens.iceWhite)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(ColorTokens.cyanNeon)
                    }
                    .padding(.vertical, 4)
                }

                Divider().overlay(ColorTokens.electricBlue.opacity(0.2))

                NavigationLink {
                    CompassView()
                } label: {
                    HStack {
                        Label("Precision Compass (\(compassManager.cardinalDirection))", systemImage: "safari.fill")
                            .font(CockpitTypography.cardTitle)
                            .foregroundStyle(ColorTokens.iceWhite)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(ColorTokens.cyanNeon)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }
}
