import Foundation
import CoreBluetooth
import Observation

extension RowingMachineAgent {
    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard let data = characteristic.value, data.count >= 2 else { return }

        // 1. Read 16-bit Flags (Bytes 0-1)
        let flags = data.withUnsafeBytes { $0.load(as: UInt16.self) }
        var offset = 2

        // 2. Bit 0: More Data / Format Present
        // 0 = Instantaneous Stroke Rate & Stroke Count are Present
        // 1 = Instantaneous Stroke Rate & Stroke Count are Absent
        var strokeRate: Double? = nil
        var strokeCount: Int? = nil

        if (flags & (1 << 0)) == 0 {
            guard data.count >= offset + 3 else { return }
            
            // Byte 2: Stroke Rate (Unit: 0.5 strokes/min)
            strokeRate = Double(data[offset]) / 2.0
            offset += 1

            // Bytes 3-4: Stroke Count (UInt16)
            let rawCount = data.withUnsafeBytes {
                $0.baseAddress!.advanced(by: offset).bindMemory(to: UInt16.self, capacity: 1).pointee
            }
            strokeCount = Int(rawCount)
            offset += 2
        }

        // 3. Optional Fields (Bit-mask evaluation)

        // Bit 1: Average Stroke Rate (1 byte, Unit: 0.5)
        var averageStrokeRate: Double? = nil
        if (flags & (1 << 1)) != 0 && data.count >= offset + 1 {
            averageStrokeRate = Double(data[offset]) / 2.0
            offset += 1
        }

        // Bit 2: Total Distance (3 bytes / UINT24 in Meters)
        var totalDistance: Int? = nil
        if (flags & (1 << 2)) != 0 && data.count >= offset + 3 {
            let b0 = Int(data[offset])
            let b1 = Int(data[offset + 1]) << 8
            let b2 = Int(data[offset + 2]) << 16
            totalDistance = b0 | b1 | b2
            offset += 3
        }

        // Bit 3: Instantaneous Pace (2 bytes, Seconds per 500m)
        var instantaneousPace: Int? = nil
        if (flags & (1 << 3)) != 0 && data.count >= offset + 2 {
            let pace16 = data.withUnsafeBytes {
                $0.baseAddress!.advanced(by: offset).bindMemory(to: UInt16.self, capacity: 1).pointee
            }
            instantaneousPace = Int(pace16)
            offset += 2
        }

        // Bit 4: Average Pace (2 bytes, Seconds per 500m)
        var averagePace: Int? = nil
        if (flags & (1 << 4)) != 0 && data.count >= offset + 2 {
            let pace16 = data.withUnsafeBytes {
                $0.baseAddress!.advanced(by: offset).bindMemory(to: UInt16.self, capacity: 1).pointee
            }
            averagePace = Int(pace16)
            offset += 2
        }

        // Bit 5: Instantaneous Power (2 bytes signed Int16, Watts)
        var power: Int? = nil
        if (flags & (1 << 5)) != 0 && data.count >= offset + 2 {
            let power16 = data.withUnsafeBytes {
                $0.baseAddress!.advanced(by: offset).bindMemory(to: Int16.self, capacity: 1).pointee
            }
            power = Int(power16)
            offset += 2
        }

        // Bit 6: Average Power (2 bytes signed Int16, Watts)
        var averagePower: Int? = nil
        if (flags & (1 << 6)) != 0 && data.count >= offset + 2 {
            let power16 = data.withUnsafeBytes {
                $0.baseAddress!.advanced(by: offset).bindMemory(to: Int16.self, capacity: 1).pointee
            }
            averagePower = Int(power16)
            offset += 2
        }

        // Bit 7: Resistance Level (2 bytes signed Int16)
        var resistanceLevel: Int? = nil
        if (flags & (1 << 7)) != 0 && data.count >= offset + 2 {
            let res16 = data.withUnsafeBytes {
                $0.baseAddress!.advanced(by: offset).bindMemory(to: Int16.self, capacity: 1).pointee
            }
            resistanceLevel = Int(res16)
            offset += 2
        }

        // Bit 8: Expended Energy (Total kcal: UInt16, Energy/Hour: UInt16, Energy/Min: UInt8)
        var totalEnergy: Int? = nil
        var energyPerHour: Int? = nil
        var energyPerMinute: Int? = nil
        if (flags & (1 << 8)) != 0 && data.count >= offset + 5 {
            let eTotal = data.withUnsafeBytes {
                $0.baseAddress!.advanced(by: offset).bindMemory(to: UInt16.self, capacity: 1).pointee
            }
            let eHour = data.withUnsafeBytes {
                $0.baseAddress!.advanced(by: offset + 2).bindMemory(to: UInt16.self, capacity: 1).pointee
            }
            let eMin = data[offset + 4]

            totalEnergy = Int(eTotal)
            energyPerHour = Int(eHour)
            energyPerMinute = Int(eMin)
            offset += 5
        }

        // Bit 9: Heart Rate (1 byte, BPM)
        var heartRate: Int? = nil
        if (flags & (1 << 9)) != 0 && data.count >= offset + 1 {
            heartRate = Int(data[offset])
            offset += 1
        }

        // Bit 10: Metabolic Equivalent (1 byte, Unit: 0.1)
        var metabolicEquivalent: Double? = nil
        if (flags & (1 << 10)) != 0 && data.count >= offset + 1 {
            metabolicEquivalent = Double(data[offset]) / 10.0
            offset += 1
        }

        // Bit 11: Elapsed Time (2 bytes, Seconds)
        var elapsedTime: Int? = nil
        if (flags & (1 << 11)) != 0 && data.count >= offset + 2 {
            let t16 = data.withUnsafeBytes {
                $0.baseAddress!.advanced(by: offset).bindMemory(to: UInt16.self, capacity: 1).pointee
            }
            elapsedTime = Int(t16)
            offset += 2
        }

        // Bit 12: Remaining Time (2 bytes, Seconds)
        var remainingTime: Int? = nil
        if (flags & (1 << 12)) != 0 && data.count >= offset + 2 {
            let t16 = data.withUnsafeBytes {
                $0.baseAddress!.advanced(by: offset).bindMemory(to: UInt16.self, capacity: 1).pointee
            }
            remainingTime = Int(t16)
            offset += 2
        }

        // Delta tracking
        let now = Date()
        let delta = lastRecordDate != nil ? now.timeIntervalSince(lastRecordDate!) : 0
        lastRecordDate = now

        let newRecord = RowingRecord(
            timestamp: now,
            timeDelta: delta,
            strokeRate: strokeRate,
            strokeCount: strokeCount,
            averageStrokeRate: averageStrokeRate,
            totalDistance: totalDistance,
            instantaneousPace: instantaneousPace,
            averagePace: averagePace,
            power: power,
            averagePower: averagePower,
            resistanceLevel: resistanceLevel,
            totalEnergy: totalEnergy,
            energyPerHour: energyPerHour,
            energyPerMinute: energyPerMinute,
            heartRate: heartRate,
            metabolicEquivalent: metabolicEquivalent,
            elapsedTime: elapsedTime,
            remainingTime: remainingTime
        )

        // Publish live updates safely without dropping state on off-cadence frames
        DispatchQueue.main.async {
            if let strokeRate, strokeRate > 0 {
                self.latestStrokeRate = strokeRate
            }
            if let strokeCount, strokeCount > 0 {
                self.latestStrokeCount = strokeCount
            }
            if let power, power > 0 {
                self.latestPower = power
            }
            self.records.append(newRecord)
            self.onUpdate(newRecord)
        }
    }
}

@Observable class RowingMachineAgent: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate {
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
    
    let onUpdate: (RowingRecord) -> Void

    init(onUpdate: @escaping (RowingRecord) -> Void) {
        self.onUpdate = onUpdate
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
