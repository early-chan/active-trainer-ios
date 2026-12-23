import Foundation
import HealthKit
import Observation

@Observable
class WorkoutAgent: NSObject, HKWorkoutSessionDelegate, HKLiveWorkoutBuilderDelegate {
    var isWorkoutActive: Bool = false
    var latestBPM: Int = 0
    var records: [HeartRateRecord] = []
    
    var startDate: Date?

    private let healthStore = HKHealthStore()
    private var workoutSession: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?
    private var lastRecordDate: Date?

    override init() {
        super.init()
        requestAuthorization()
    }

    private func requestAuthorization() {
        guard HKHealthStore.isHealthDataAvailable() else { return }

        let typesToShare: Set<HKSampleType> = [HKObjectType.workoutType()]
        let typesToRead: Set<HKObjectType> = [HKQuantityType.quantityType(forIdentifier: .heartRate)!]

        healthStore.requestAuthorization(toShare: typesToShare, read: typesToRead) { _, _ in }
    }

    func startWorkout() {
        let config = HKWorkoutConfiguration()
        config.activityType = .rowing
        config.locationType = .indoor

        do {
            workoutSession = try HKWorkoutSession(healthStore: healthStore, configuration: config)
            builder = workoutSession?.associatedWorkoutBuilder()

            builder?.dataSource = HKLiveWorkoutDataSource(healthStore: healthStore, workoutConfiguration: config)

            workoutSession?.delegate = self
            builder?.delegate = self

            let startDate = Date()
            self.startDate = startDate
            workoutSession?.prepare()
            workoutSession?.startActivity(with: startDate)
            builder?.beginCollection(withStart: startDate) { [weak self] success, _ in
                if success {
                    DispatchQueue.main.async {
                        self?.isWorkoutActive = true
                    }
                }
            }
        } catch {
            print("[WorkoutAgent] Error starting session: \(error)")
        }
    }

    func completeWorkout() {
        workoutSession?.end()
        builder?.endCollection(withEnd: Date()) { [weak self] _, _ in
            self?.builder?.finishWorkout { _, _ in
                DispatchQueue.main.async {
                    self?.isWorkoutActive = false
                }
            }
        }
    }

    func workoutSession(_ workoutSession: HKWorkoutSession, didChangeTo toState: HKWorkoutSessionState, from fromState: HKWorkoutSessionState, date: Date) {}
    func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {}
    func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}

    func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>) {
        guard let hrType = HKQuantityType.quantityType(forIdentifier: .heartRate),
              collectedTypes.contains(hrType) else { return }

        let stats = workoutBuilder.statistics(for: hrType)
        let unit = HKUnit.count().unitDivided(by: .minute())

        if let sample = stats?.mostRecentQuantity() {
            let bpm = Int(sample.doubleValue(for: unit))
            let now = Date()
            let delta = lastRecordDate != nil ? now.timeIntervalSince(lastRecordDate!) : 0
            lastRecordDate = now

            let record = HeartRateRecord(timestamp: now, timeDelta: delta, bpm: bpm)

            DispatchQueue.main.async {
                self.latestBPM = bpm
                self.records.append(record)
            }
        }
    }

    func clearRecords() {
        records.removeAll()
        lastRecordDate = nil
    }
    
    func elapsedTimeFormatted() -> String {
        guard let startDate else { return "00:00" }
        let elapsed = max(0, Date().timeIntervalSince(startDate))
        let minutes = Int(elapsed) / 60
        let seconds = Int(elapsed) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
