import SwiftUI

/// BLE OBD-II ELM327 scanner and diagnostics sheet.
public struct OBD2ScannerSheet: View {
    @ObservedObject var obd2Service: OBD2Service
    @Environment(\.dismiss) private var dismiss

    public init(obd2Service: OBD2Service) {
        self.obd2Service = obd2Service
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Label("BLE OBD-II Adapter", systemImage: "antenna.radiowaves.left.and.right")
                                    .font(CockpitTypography.cardTitle)
                                    .foregroundStyle(ColorTokens.coolWhite)
                                Spacer()
                                StatusBadge(
                                    obd2Service.connectionState.isConnected ? "Connected" : "Idle",
                                    tone: obd2Service.connectionState.isConnected ? .optimal : .neutral
                                )
                            }

                            Text(obd2Service.connectionState.displayLabel)
                                .font(CockpitTypography.caption)
                                .foregroundStyle(ColorTokens.cyanNeon)

                            Text("Supports BLE ELM327 adapters via CoreBluetooth (PID 010D). Classic Bluetooth SPP adapters are not supported by iOS CoreBluetooth.")
                                .font(CockpitTypography.microLabel)
                                .foregroundStyle(ColorTokens.subtleGrey)

                            HStack(spacing: 12) {
                                if obd2Service.connectionState.isConnected {
                                    Button("Disconnect", role: .destructive) {
                                        obd2Service.disconnect()
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(ColorTokens.statusCritical)
                                } else {
                                    Button(obd2Service.connectionState == .scanning ? "Stop Scan" : "Scan BLE Adapters") {
                                        if obd2Service.connectionState == .scanning {
                                            obd2Service.stopScan()
                                        } else {
                                            obd2Service.startScan()
                                        }
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(ColorTokens.electricBlue)
                                }
                            }
                        }
                    }

                    if let raw = obd2Service.lastRawResponse {
                        GlassCard(padding: 12) {
                            HStack {
                                Text("Last Adapter Response:")
                                    .font(CockpitTypography.caption)
                                    .foregroundStyle(ColorTokens.subtleGrey)
                                Spacer()
                                Text(raw)
                                    .font(.system(.caption, design: .monospaced))
                                    .foregroundStyle(ColorTokens.cyanNeon)
                            }
                        }
                    }

                    if obd2Service.discoveredDevices.isEmpty {
                        EmptyStateView(
                            title: "No BLE Devices Found Yet",
                            message: "Plug your BLE ELM327 adapter into the vehicle OBD-II port with ignition on, then tap Scan BLE Adapters.",
                            systemImage: "car.side.front.open"
                        )
                    } else {
                        GlassCard {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Discovered BLE Devices")
                                    .font(CockpitTypography.cardTitle)
                                    .foregroundStyle(ColorTokens.coolWhite)

                                ForEach(obd2Service.discoveredDevices) { device in
                                    Button {
                                        obd2Service.connect(to: device)
                                    } label: {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(device.name)
                                                    .font(CockpitTypography.body)
                                                    .foregroundStyle(ColorTokens.coolWhite)
                                                Text("Signal: \(device.rssi) dBm")
                                                    .font(CockpitTypography.microLabel)
                                                    .foregroundStyle(ColorTokens.subtleGrey)
                                            }
                                            Spacer()
                                            Text("Connect")
                                                .font(CockpitTypography.caption)
                                                .foregroundStyle(ColorTokens.cyanNeon)
                                        }
                                        .padding(.vertical, 8)
                                    }
                                    .buttonStyle(.plain)
                                    Divider().overlay(Color.white.opacity(0.08))
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .cockpitBackground()
            .navigationTitle("OBD-II Bluetooth")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(ColorTokens.cyanNeon)
                }
            }
        }
    }
}
