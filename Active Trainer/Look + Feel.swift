import SwiftUI

extension LinearGradient {
    static var sunrisePollution: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 1.00, green: 0.35, blue: 0.10), // Burning Toxic Orange
                Color(red: 0.85, green: 0.15, blue: 0.45), // Chemical Magenta
                Color(red: 0.12, green: 0.03, blue: 0.18), // Deep Smog Purple
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var radioactiveMint: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 0.70, green: 1.00, blue: 0.20), // Electric Chartreuse
                Color(red: 0.00, green: 1.00, blue: 0.65), // Hyper Mint
                Color(red: 0.05, green: 0.25, blue: 0.18), // Deep Venom Green
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}
