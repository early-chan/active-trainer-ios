# Active Trainer

An iOS tech demo proving reliable Bluetooth GATT connectivity for indoor rowing machines, specifically tested with **Merach** hardware on **iOS 26** and **iOS 27**.

<p>
  <img src="screenshot.webp" alt="Active Trainer live workout screen showing elapsed time, heart rate, power, and stroke rate" width="320" />
</p>

## Overview

Active Trainer connects to Bluetooth Low Energy (BLE) rowing machines implementing the standard Fitness Machine Service (FTMS) GATT profile and pairs real-time rowing telemetry with HealthKit live workout tracking.

### What it demonstrates

- **Reliable BLE GATT (FTMS)**: Scans for and connects to FTMS (`0x1826`) devices and decodes Rower Data (`0x2AD1`) notifications including stroke rate, instantaneous power, pace, distance, and elapsed time (`RowingMachineAgent.swift`).
- **HealthKit Live Workouts**: Manages an indoor rowing `HKWorkoutSession` and `HKLiveWorkoutBuilder` to collect live heart-rate samples (e.g., from AirPods Pro 3) (`WorkoutAgent.swift`).
- **Workout Recording & JSON Export**: Records timestamped rowing and heart-rate samples (`Model.swift`, `SampleBuffer.swift`) and writes completed workout sessions as JSON to the app's Documents directory (`ContentView.swift`).

## Tested Environment

- **Hardware**: Merach rowing machine (FTMS over BLE GATT)
- **OS**: iOS 26 and iOS 27
