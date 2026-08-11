import Foundation

/// Replayable record for FTMS Rowing Machine events
struct RowingRecord: Identifiable, Codable {
    var id: UUID = UUID()
    let timestamp: Date
    let timeDelta: TimeInterval // Elapsed time since preceding record
    let strokeRate: Double?     // Strokes Per Minute
    let strokeCount: Int?      // Cumulative stroke count
    let power: Int?             // Instantaneous Power in Watts
}

/// Replayable record for Heart Rate updates (AirPods via HealthKit)
struct HeartRateRecord: Identifiable, Codable {
    var id: UUID = UUID()
    let timestamp: Date
    let timeDelta: TimeInterval // Elapsed time since preceding record
    let bpm: Int                // Beats per Minute
}
