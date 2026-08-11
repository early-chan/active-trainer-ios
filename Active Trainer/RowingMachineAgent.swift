import Foundation
import CoreBluetooth
import Observation

@Observable // 2. Apply @Observable macro
class RowingMachineAgent: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    // 3. Remove @Published annotations
    var isConnected: Bool = false
    var latestStrokeRate: Double?
    var latestStrokeCount: Int?
    var latestPower: Int?
    var records: [RowingRecord] = []

    private var centralManager: CBCentralManager!
    private var rowerPeripheral: CBPeripheral?
    private var lastRecordDate: Date?

    private let ftmsServiceUUID = CBUUID(string: "1826")
    private let rowerDataCharacteristicUUID = CBUUID(string: "2AD1")

    override init() {
        super.init()
        centralManager = CBCentralManager(delegate: self, queue: nil, options: [CBCentralManagerOptionShowPowerAlertKey: true])
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        if central.state == .poweredOn {
            centralManager.scanForPeripherals(withServices: [ftmsServiceUUID], options: nil)
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String : Any], rssi RSSI: NSNumber) {
        rowerPeripheral = peripheral
        centralManager.stopScan()
        centralManager.connect(peripheral, options: nil)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        rowerPeripheral = peripheral
        rowerPeripheral?.delegate = self
        rowerPeripheral?.discoverServices([ftmsServiceUUID])
        DispatchQueue.main.async { self.isConnected = true }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let services = peripheral.services else { return }
        for service in services where service.uuid == ftmsServiceUUID {
            peripheral.discoverCharacteristics([rowerDataCharacteristicUUID], for: service)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard let characteristics = service.characteristics else { return }
        for characteristic in characteristics where characteristic.uuid == rowerDataCharacteristicUUID {
            peripheral.setNotifyValue(true, for: characteristic)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard let data = characteristic.value, data.count >= 2 else { return }

        let flags: UInt16 = data.withUnsafeBytes { $0.load(as: UInt16.self) }
        var offset = 2

        var strokeRate: Double? = nil
        var strokeCount: Int? = nil
        var power: Int? = nil

        // Stroke Rate (Bit 2 - Unit: 0.5)
        if (flags & (1 << 2)) != 0 && data.count > offset {
            strokeRate = Double(data[offset]) / 2.0
            offset += 1
        }

        // Stroke Count (Bit 3 - 2 bytes)
        if (flags & (1 << 3)) != 0 && data.count >= offset + 2 {
            let count16 = data.withUnsafeBytes {
                $0.baseAddress!.advanced(by: offset).bindMemory(to: UInt16.self, capacity: 1).pointee
            }
            strokeCount = Int(count16)
            offset += 2
        }

        // Power (Bit 9 - 2 bytes signed)
        if (flags & (1 << 9)) != 0 && data.count >= offset + 2 {
            let power16 = data.withUnsafeBytes {
                $0.baseAddress!.advanced(by: offset).bindMemory(to: Int16.self, capacity: 1).pointee
            }
            power = Int(power16)
            offset += 2
        }

        // Compute time delta & record update
        let now = Date()
        let delta = lastRecordDate != nil ? now.timeIntervalSince(lastRecordDate!) : 0
        lastRecordDate = now

        let newRecord = RowingRecord(
            timestamp: now,
            timeDelta: delta,
            strokeRate: strokeRate,
            strokeCount: strokeCount,
            power: power
        )

        DispatchQueue.main.async {
            self.latestStrokeRate = strokeRate ?? self.latestStrokeRate
            self.latestStrokeCount = strokeCount ?? self.latestStrokeCount
            self.latestPower = power ?? self.latestPower
            self.records.append(newRecord)
        }
    }

    func disconnect() {
        guard let rowerPeripheral else { return }
        centralManager.cancelPeripheralConnection(rowerPeripheral)
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        DispatchQueue.main.async {
            self.isConnected = false
            self.rowerPeripheral = nil
        }
    }

    func clearRecords() {
        records.removeAll()
        lastRecordDate = nil
    }
}
