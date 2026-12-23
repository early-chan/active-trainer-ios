import Foundation
import Observation

@Observable
final class SampleBuffer<T> {
    private(set) var accumulatedSamples: [T] = []
    
    var onComplete: (([T]) -> Void)
    
    private let timeInterval: TimeInterval
    private var startDate: Date?
    
    init(rate: TimeInterval = 1.0, onComplete: @escaping (([T]) -> Void)) {
        timeInterval = rate
        self.onComplete = onComplete
    }
    
    func append(_ sample: T) {
        let now = Date()
        if startDate == nil { startDate = now }
        accumulatedSamples.append(sample)
        if let startDate, now.timeIntervalSince(startDate) >= timeInterval {
            flush()
        }
    }
    
    func flush() {
        guard !accumulatedSamples.isEmpty else { return }
        
        let batch = accumulatedSamples
        accumulatedSamples.removeAll(keepingCapacity: true)
        startDate = nil
        onComplete(batch)
    }
}
