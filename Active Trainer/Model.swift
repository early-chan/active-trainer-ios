import Foundation

/// Replayable record for FTMS Rowing Machine events
struct RowingRecord: Identifiable, Codable {
    var id: UUID = UUID()
    let timestamp: Date
    let timeDelta: TimeInterval    // Elapsed time since preceding record
    let strokeRate: Double?        // Strokes Per Minute (Unit: 0.5)
    let strokeCount: Int?          // Cumulative stroke count
    let averageStrokeRate: Double? // Average Stroke Rate (Unit: 0.5)
    let totalDistance: Int?        // Distance in Meters (UInt24)
    let instantaneousPace: Int?    // Seconds per 500m
    let averagePace: Int?          // Seconds per 500m
    let power: Int?                // Instantaneous Power in Watts (Int16)
    let averagePower: Int?        // Average Power in Watts (Int16)
    let resistanceLevel: Int?      // Resistance Level (Int16)
    let totalEnergy: Int?          // Expended Energy in kcal (UInt16)
    let energyPerHour: Int?        // Energy per Hour in kcal (UInt16)
    let energyPerMinute: Int?      // Energy per Minute in kcal (UInt8)
    let heartRate: Int?            // Heart Rate in BPM (UInt8)
    let metabolicEquivalent: Double? // METs (Unit: 0.1)
    let elapsedTime: Int?          // Elapsed Time in Seconds (UInt16)
    let remainingTime: Int?        // Remaining Time in Seconds (UInt16)
}

/// Replayable record for Heart Rate updates (AirPods via HealthKit)
struct HeartRateRecord: Identifiable, Codable {
    var id: UUID = UUID()
    let timestamp: Date
    let timeDelta: TimeInterval    // Elapsed time since preceding record
    let bpm: Int                   // Beats per Minute
}
