import Foundation
import CoreBluetooth

/// Gerenciador BLE usando apenas serviços padrão do Bluetooth SIG:
/// bateria (0x180F), informações do aparelho (0x180A), batimentos (0x180D)
/// e alerta imediato (0x1802). Nenhum protocolo proprietário é usado.
final class BLEManager: NSObject, ObservableObject {
    @Published var bluetoothOn = false
    @Published var scanning = false
    @Published var devices: [DiscoveredDevice] = []
    @Published var connected: DiscoveredDevice?
    @Published var batteryLevel: Int?
    @Published var heartRate: Int?
    @Published var deviceInfo: [String: String] = [:]
    @Published var servicesFound: [String] = []
    @Published var statusMessage = "Bluetooth desligado ou sem permissão."

    var onHeartRate: ((Int) -> Void)?

    private var central: CBCentralManager!
    private var peripherals: [UUID: CBPeripheral] = [:]
    private var immediateAlertChar: CBCharacteristic?

    private let batteryService = CBUUID(string: "180F")
    private let deviceInfoService = CBUUID(string: "180A")
    private let heartRateService = CBUUID(string: "180D")
    private let immediateAlertService = CBUUID(string: "1802")

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: nil)
    }

    func startScan() {
        guard bluetoothOn else {
            statusMessage = "Ligue o Bluetooth e permita o acesso nas Ajustes."
            return
        }
        devices = []
        scanning = true
        statusMessage = "Buscando aparelhos próximos…"
        central.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
    }

    func stopScan() {
        scanning = false
        central.stopScan()
    }

    func connect(to device: DiscoveredDevice) {
        stopScan()
        statusMessage = "Conectando em \(device.name)…"
        central.connect(device.peripheral, options: nil)
    }

    func disconnect() {
        if let p = connected?.peripheral { central.cancelPeripheralConnection(p) }
    }

    func ringWatch() {
        guard let p = connected?.peripheral, let c = immediateAlertChar else { return }
        p.writeValue(Data([0x02]), for: c, type: .withoutResponse) // nível alto de alerta
    }
}

extension BLEManager: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        bluetoothOn = central.state == .poweredOn
        statusMessage = bluetoothOn ? "Pronto para buscar." : "Bluetooth desligado ou sem permissão."
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let name = peripheral.name ?? (advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? "Aparelho sem nome"
        peripherals[peripheral.identifier] = peripheral
        if let idx = devices.firstIndex(where: { $0.id == peripheral.identifier }) {
            devices[idx].rssi = RSSI.intValue
        } else {
            devices.append(DiscoveredDevice(id: peripheral.identifier, name: name, rssi: RSSI.intValue, peripheral: peripheral))
            devices.sort { ($0.looksLikeWatch ? 0 : 1, -$0.rssi) < ($1.looksLikeWatch ? 0 : 1, -$1.rssi) }
        }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        peripheral.delegate = self
        let name = peripheral.name ?? "Relógio"
        connected = DiscoveredDevice(id: peripheral.identifier, name: name, rssi: 0, peripheral: peripheral)
        statusMessage = "Conectado em \(name)."
        peripheral.discoverServices([batteryService, deviceInfoService, heartRateService, immediateAlertService])
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        connected = nil
        batteryLevel = nil
        heartRate = nil
        servicesFound = []
        deviceInfo = [:]
        immediateAlertChar = nil
        statusMessage = "Desconectado."
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        statusMessage = "Não consegui conectar. Confira se o relógio não está preso a outro celular."
    }
}

extension BLEManager: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let services = peripheral.services else { return }
        servicesFound = services.map { $0.uuid.uuidString }
        for s in services { peripheral.discoverCharacteristics(nil, for: s) }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard let chars = service.characteristics else { return }
        for c in chars {
            switch c.uuid.uuidString {
            case "2A19": peripheral.readValue(for: c) // nível de bateria
            case "2A37": peripheral.setNotifyValue(true, for: c) // batimentos
            case "2A06": immediateAlertChar = c // alerta imediato
            case "2A29", "2A24", "2A26", "2A27": peripheral.readValue(for: c) // fabricante/modelo/firmware/hardware
            default: break
            }
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard let data = characteristic.value else { return }
        switch characteristic.uuid.uuidString {
        case "2A19":
            if let v = data.first { batteryLevel = Int(v) }
        case "2A37":
            // Formato padrão: flags + valor (uint8 ou uint16)
            guard data.count >= 2 else { return }
            let flags = data[0]
            let bpm: Int
            if flags & 0x01 == 0 { bpm = Int(data[1]) } else { bpm = Int(data[1]) | (Int(data[2]) << 8) }
            heartRate = bpm
            onHeartRate?(bpm)
        case "2A29": deviceInfo["Fabricante"] = String(data: data, encoding: .utf8) ?? ""
        case "2A24": deviceInfo["Modelo"] = String(data: data, encoding: .utf8) ?? ""
        case "2A26": deviceInfo["Firmware"] = String(data: data, encoding: .utf8) ?? ""
        case "2A27": deviceInfo["Hardware"] = String(data: data, encoding: .utf8) ?? ""
        default: break
        }
    }
}
