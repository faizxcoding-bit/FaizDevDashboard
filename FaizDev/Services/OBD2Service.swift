import Foundation
import CoreBluetooth

public enum OBD2ConnectionState: Equatable, Sendable {
    case bluetoothUnavailable(String)
    case disconnected
    case scanning
    case connecting(String)
    case initializing(String)
    case connected(deviceName: String)
    case unsupportedAdapter(String)
    case error(String)

    public var isConnected: Bool {
        if case .connected = self { return true }
        return false
    }

    public var displayLabel: String {
        switch self {
        case .bluetoothUnavailable(let reason): return reason
        case .disconnected: return "Disconnected"
        case .scanning: return "Scanning BLE..."
        case .connecting(let name): return "Connecting \(name)..."
        case .initializing(let name): return "Initializing \(name)..."
        case .connected(let name): return "Connected (\(name))"
        case .unsupportedAdapter(let reason): return "Unsupported: \(reason)"
        case .error(let message): return "Error: \(message)"
        }
    }
}

public struct DiscoveredOBDDevice: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let name: String
    public let rssi: Int
}

public enum OBD2ParseResult: Equatable, Sendable {
    case speedKmh(Double)
    case readyPrompt
    case noData
    case adapterError(String)
    case unrecognized(String)
}

/// Pure, unit-testable parser for ELM327 ASCII responses (PID 010D vehicle speed).
public enum OBD2Parser {
    public static func parseResponse(_ rawString: String) -> OBD2ParseResult {
        let normalized = rawString
            .replacingOccurrences(of: "\r", with: " ")
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: ">", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()

        if normalized.isEmpty {
            return rawString.contains(">") ? .readyPrompt : .unrecognized(rawString)
        }

        if normalized.contains("NO DATA") || normalized.contains("STOPPED") {
            return .noData
        }

        if normalized.contains("UNABLE TO CONNECT") || normalized.contains("BUS INIT: ...ERROR") || normalized.contains("ERROR") || normalized == "?" {
            return .adapterError(normalized)
        }

        // Remove spaces to parse compact or spaced hex payloads such as "41 0D 3C" or "410D3C"
        let compact = normalized.replacingOccurrences(of: " ", with: "")
        if let range = compact.range(of: "410D") {
            let suffix = compact[range.upperBound...]
            if suffix.count >= 2 {
                let hexByte = String(suffix.prefix(2))
                if let speedValue = UInt8(hexByte, radix: 16) {
                    return .speedKmh(Double(speedValue))
                }
            }
        }

        if normalized == "OK" || normalized.hasPrefix("ELM327") || normalized.hasPrefix("AT") {
            return .readyPrompt
        }

        return .unrecognized(normalized)
    }
}

/// Real CoreBluetooth BLE ELM327 OBD-II client supporting PID 010D speed polling.
/// Note: Classic Bluetooth SPP (non-BLE) OBD-II adapters are not accessible via CoreBluetooth on iOS.
@MainActor
public final class OBD2Service: NSObject, ObservableObject {
    @Published public private(set) var connectionState: OBD2ConnectionState = .disconnected
    @Published public private(set) var discoveredDevices: [DiscoveredOBDDevice] = []
    @Published public private(set) var latestSpeedMPS: Double?
    @Published public private(set) var lastValidReadingAt: Date?
    @Published public private(set) var lastRawResponse: String?

    // Common BLE ELM327 GATT service UUIDs
    private static let knownServiceUUIDs: [CBUUID] = [
        CBUUID(string: "FFF0"),
        CBUUID(string: "FFE0"),
        CBUUID(string: "18F0"),
        CBUUID(string: "6E400001-B5A3-F393-E0A9-E50E24DCCA9E")
    ]

    private var centralManager: CBCentralManager?
    private let permissionManager: PermissionManager
    private var peripheralsById: [UUID: CBPeripheral] = [:]
    private var connectedPeripheral: CBPeripheral?
    private var writeCharacteristic: CBCharacteristic?
    private var notifyCharacteristic: CBCharacteristic?

    private var receiveBuffer = ""
    private var initCommands = ["ATZ", "ATE0", "ATL0", "ATS0", "ATSP0"]
    private var initIndex = 0
    private var isInitialized = false
    private var pollingTask: Task<Void, Never>?
    private var scanTimeoutTask: Task<Void, Never>?

    public let staleThresholdSeconds: TimeInterval = 5.0

    public init(permissionManager: PermissionManager) {
        self.permissionManager = permissionManager
        super.init()
    }

    private func ensureCentralManager() {
        if centralManager == nil {
            centralManager = CBCentralManager(delegate: self, queue: .main)
        }
    }

    public func startScan() {
        ensureCentralManager()
        guard let central = centralManager else { return }

        permissionManager.updateBluetoothAuthorization(CBCentralManager.authorization)

        switch central.state {
        case .poweredOn:
            discoveredDevices.removeAll()
            peripheralsById.removeAll()
            connectionState = .scanning
            central.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
            scanTimeoutTask?.cancel()
            scanTimeoutTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(12))
                guard !Task.isCancelled else { return }
                self?.stopScan()
            }
        case .unauthorized:
            connectionState = .bluetoothUnavailable("Bluetooth Permission Denied")
        case .poweredOff:
            connectionState = .bluetoothUnavailable("Bluetooth Powered Off")
        case .unsupported:
            connectionState = .bluetoothUnavailable("BLE Not Supported")
        default:
            connectionState = .bluetoothUnavailable("Bluetooth Initializing")
        }
    }

    public func stopScan() {
        scanTimeoutTask?.cancel()
        scanTimeoutTask = nil
        centralManager?.stopScan()
        if case .scanning = connectionState {
            connectionState = .disconnected
        }
    }

    public func connect(to device: DiscoveredOBDDevice) {
        guard let peripheral = peripheralsById[device.id], let central = centralManager else { return }
        stopScan()
        connectionState = .connecting(device.name)
        peripheral.delegate = self
        connectedPeripheral = peripheral
        central.connect(peripheral, options: nil)
    }

    public func disconnect() {
        pollingTask?.cancel()
        pollingTask = nil
        scanTimeoutTask?.cancel()
        scanTimeoutTask = nil

        if let peripheral = connectedPeripheral {
            centralManager?.cancelPeripheralConnection(peripheral)
        }
        cleanupConnectionState(nextState: .disconnected)
    }

    public func isReadingFresh(now: Date = .now) -> Bool {
        guard let lastValidReadingAt else { return false }
        return now.timeIntervalSince(lastValidReadingAt) <= staleThresholdSeconds
    }

    private func cleanupConnectionState(nextState: OBD2ConnectionState) {
        pollingTask?.cancel()
        pollingTask = nil
        connectedPeripheral = nil
        writeCharacteristic = nil
        notifyCharacteristic = nil
        receiveBuffer = ""
        initIndex = 0
        isInitialized = false
        latestSpeedMPS = nil
        lastValidReadingAt = nil
        connectionState = nextState
    }

    private func beginAdapterInitialization() {
        initIndex = 0
        isInitialized = false
        let deviceName = connectedPeripheral?.name ?? "OBD-II Adapter"
        connectionState = .initializing(deviceName)
        sendNextInitCommand()
    }

    private func sendNextInitCommand() {
        guard initIndex < initCommands.count else {
            isInitialized = true
            let deviceName = connectedPeripheral?.name ?? "OBD-II Adapter"
            connectionState = .connected(deviceName: deviceName)
            startSpeedPolling()
            return
        }
        let command = initCommands[initIndex]
        initIndex += 1
        sendCommand(command)
    }

    private func startSpeedPolling() {
        pollingTask?.cancel()
        pollingTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, self.connectionState.isConnected else { break }
                self.sendCommand("010D")
                try? await Task.sleep(for: .milliseconds(500))
                if let last = self.lastValidReadingAt, Date.now.timeIntervalSince(last) > self.staleThresholdSeconds {
                    self.latestSpeedMPS = nil
                }
            }
        }
    }

    private func sendCommand(_ command: String) {
        guard let peripheral = connectedPeripheral,
              let characteristic = writeCharacteristic,
              let data = (command + "\r").data(using: .ascii) else {
            return
        }
        let writeType: CBCharacteristicWriteType = characteristic.properties.contains(.write) ? .withResponse : .withoutResponse
        peripheral.writeValue(data, for: characteristic, type: writeType)
    }

    private func handleIncomingASCII(_ chunk: String) {
        receiveBuffer.append(chunk)
        guard receiveBuffer.contains(">") else { return }

        let fullMessage = receiveBuffer
        receiveBuffer = ""
        lastRawResponse = fullMessage.trimmingCharacters(in: .whitespacesAndNewlines)

        if !isInitialized {
            sendNextInitCommand()
            return
        }

        switch OBD2Parser.parseResponse(fullMessage) {
        case .speedKmh(let kmh):
            latestSpeedMPS = SpeedUnit.metersPerSecond(fromKilometersPerHour: kmh)
            lastValidReadingAt = .now
        case .noData:
            // Vehicle ECU may be off or ignition accessory only; clear stale speed
            latestSpeedMPS = nil
        case .adapterError(let errorMsg):
            latestSpeedMPS = nil
            connectionState = .error(errorMsg)
        case .readyPrompt, .unrecognized:
            break
        }
    }
}

extension OBD2Service: CBCentralManagerDelegate {
    nonisolated public func centralManagerDidUpdateState(_ central: CBCentralManager) {
        let state = central.state
        let auth = CBCentralManager.authorization
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.permissionManager.updateBluetoothAuthorization(auth)
            switch state {
            case .poweredOn:
                if case .bluetoothUnavailable = self.connectionState {
                    self.connectionState = .disconnected
                }
            case .poweredOff:
                self.cleanupConnectionState(nextState: .bluetoothUnavailable("Bluetooth Powered Off"))
            case .unauthorized:
                self.cleanupConnectionState(nextState: .bluetoothUnavailable("Bluetooth Permission Denied"))
            case .unsupported:
                self.cleanupConnectionState(nextState: .bluetoothUnavailable("BLE Unsupported"))
            default:
                break
            }
        }
    }

    nonisolated public func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        let name = (advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? peripheral.name ?? "Unknown BLE Device"
        let device = DiscoveredOBDDevice(id: peripheral.identifier, name: name, rssi: RSSI.intValue)
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.peripheralsById[peripheral.identifier] = peripheral
            if let existingIndex = self.discoveredDevices.firstIndex(where: { $0.id == device.id }) {
                self.discoveredDevices[existingIndex] = device
            } else {
                self.discoveredDevices.append(device)
            }
        }
    }

    nonisolated public func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        Task { @MainActor [weak self] in
            peripheral.discoverServices(nil)
            self?.connectionState = .initializing(peripheral.name ?? "OBD-II")
        }
    }

    nonisolated public func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        let message = error?.localizedDescription ?? "Connection failed"
        Task { @MainActor [weak self] in
            self?.cleanupConnectionState(nextState: .error(message))
        }
    }

    nonisolated public func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        Task { @MainActor [weak self] in
            if let error {
                self?.cleanupConnectionState(nextState: .error("Disconnected: \(error.localizedDescription)"))
            } else {
                self?.cleanupConnectionState(nextState: .disconnected)
            }
        }
    }
}

extension OBD2Service: CBPeripheralDelegate {
    nonisolated public func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        if let error {
            Task { @MainActor [weak self] in
                self?.cleanupConnectionState(nextState: .error(error.localizedDescription))
            }
            return
        }
        guard let services = peripheral.services, !services.isEmpty else {
            Task { @MainActor [weak self] in
                self?.cleanupConnectionState(nextState: .unsupportedAdapter("No GATT services found (Classic BT SPP not supported via CoreBluetooth)"))
            }
            return
        }
        for service in services {
            peripheral.discoverCharacteristics(nil, for: service)
        }
    }

    nonisolated public func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard error == nil, let characteristics = service.characteristics else { return }
        let isPreferredService = Self.knownServiceUUIDs.contains(service.uuid)
        Task { @MainActor [weak self] in
            guard let self else { return }
            for characteristic in characteristics {
                if (isPreferredService || self.writeCharacteristic == nil),
                   characteristic.properties.contains(.write) || characteristic.properties.contains(.writeWithoutResponse) {
                    self.writeCharacteristic = characteristic
                }
                if (isPreferredService || self.notifyCharacteristic == nil),
                   characteristic.properties.contains(.notify) || characteristic.properties.contains(.indicate) {
                    self.notifyCharacteristic = characteristic
                    peripheral.setNotifyValue(true, for: characteristic)
                }
            }
            if self.writeCharacteristic != nil && self.notifyCharacteristic != nil && !self.isInitialized {
                self.beginAdapterInitialization()
            }
        }
    }

    nonisolated public func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard error == nil, let data = characteristic.value,
              let ascii = String(data: data, encoding: .ascii) ?? String(data: data, encoding: .utf8) else {
            return
        }
        Task { @MainActor [weak self] in
            self?.handleIncomingASCII(ascii)
        }
    }
}
