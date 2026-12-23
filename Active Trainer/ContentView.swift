import SwiftUI

struct ContentView: View {
    
    @State var rowingMachineBuffer = SampleBuffer<RowingRecord>(rate: 1.0) { _ in }
    
    @State var rowingMachine = RowingMachineAgent() { _ in }
    @State var workoutAgent = WorkoutAgent()
    
    @State var message: String?
    @State var savedData: String?
    
    func completeWorkout() async throws {
        rowingMachine.disconnect()
        workoutAgent.completeWorkout()
        
        let workoutData = RowingWorkoutData(rowingRecords: rowingMachine.records, heartRateRecords: workoutAgent.records)
        
        let encoder = JSONEncoder()
        encoder.outputFormatting = [ .prettyPrinted, .sortedKeys ]
        encoder.dateEncodingStrategy = .iso8601
        
        let data = try encoder.encode(workoutData)
        try data.write(to: URL.documentsDirectory.appending(component: "Workout Data \(Date().formatted(.http)).json"), options: .atomic)
    }
    
    struct RowingWorkoutData: Codable {
        var rowingRecords: [RowingRecord]
        var heartRateRecords: [HeartRateRecord]
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            
            if workoutAgent.isWorkoutActive {
                LinearGradient.radioactiveMint.ignoresSafeArea()
            } else {
                LinearGradient.sunrisePollution.ignoresSafeArea()
            }

            ScrollView {
                VStack(spacing: 24) {
                    
                    if let message {
                        LabeledContent { Text(message) } label: { Image(systemName: "info.circle") }
                    }
                    
                    if workoutAgent.isWorkoutActive {
                        TimelineView(.periodic(from: .now, by: 1.0)) { _ in
                            DisplayMetricTile(
                                label: "ELAPSED",
                                value: workoutAgent.elapsedTimeFormatted(),
                                unit: "TIME"
                            )
                        }
                        
                        DividerLine()
                    }

                    DisplayMetricTile(label: "HEART RATE", value: workoutAgent.latestBPM.formatted(), unit: "BPM")
                    DividerLine()
                    DisplayMetricTile(label: "POWER", value: "\(rowingMachine.latestPower ?? 0)", unit: "WATTS")
                    DividerLine()
                    DisplayMetricTile(label: "STROKE RATE", value: rowingMachine.latestStrokeRate.map { String(format: "%.1f", $0) } ?? "--", unit: "SPM")
                    
                    Spacer()
                    
                    Button("View saved data") {
                        savedData = try? FileManager.default.contentsOfDirectory(at: URL.documentsDirectory, includingPropertiesForKeys: [ ]).compactMap {
                            String(data: try Data(contentsOf: $0), encoding: .utf8)
                        }.joined(separator: "\n\n")
                    }
                    .buttonStyle(.glass)
                    
                    if let savedData {
                        Text(savedData).monospaced().contextMenu {
                            Button("Clear", systemImage: "eraser") { self.savedData = nil }
                        }
                    }
                    
                }
                .padding(.horizontal, 24)
                .padding(.top, 40)
                .padding(.bottom, 120)
            }

            LabeledContent {
                
                if workoutAgent.isWorkoutActive {
                    Button("Complete Workout") {
                        Task {
                            do { try await completeWorkout() }
                            catch { message = error.localizedDescription }
                        }
                    }
                        .tint(.pink)
                }
                else {
                    Button("Start Workout", action: workoutAgent.startWorkout).tint(.green)
                }
                
            } label: {
                HStack(alignment: .top) {
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Image(systemName: "figure.strengthtraining.traditional")
                            .frame(height: 20)
                        
//                        InfoStud(color: .primary)
                        
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Image(systemName: "figure.indoor.rowing")
                            .frame(height: 20)
                        
                        if rowingMachine.isConnected {
                            InfoStud(color: .green, sign: "wifi.circle.fill")
                        }
                        else {
                            InfoStud(color: .pink, sign: "minus.circle.fill")
                        }
                        
                    }
                }
            }
            .padding()
            .background(.regularMaterial)
            .buttonStyle(.glassProminent)
            
        }
    }
}

struct InfoStud: View {
    var color: Color
    var sign = "diamond"
    
    var body: some View {
        Image(systemName: sign)
            .resizable()
            .frame(width: 10, height: 10)
            .foregroundStyle(color)
    }
}

struct DisplayMetricTile: View {
    let label: String
    let value: String
    let unit: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundColor(.black.opacity(0.6))
                .tracking(1.5)

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(value)
                    .font(.system(size: 48, weight: .black, design: .rounded))
                    .foregroundColor(.black)
                    .monospacedDigit()

                Text(unit)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.black.opacity(0.75))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct DividerLine: View {
    var body: some View {
        Rectangle()
            .fill(Color.white.opacity(0.35))
            .frame(height: 1)
    }
}
