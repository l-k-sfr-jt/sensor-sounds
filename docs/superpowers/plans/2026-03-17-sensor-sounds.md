# SensorSounds Implementation Plan

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a fun macOS menu bar + window app that plays silly sound effects based on MacBook sensor data (lid angle → creaky door, shaking → water sloshing, knocking → iron door, fan speed → helicopter, etc.)

**Architecture:** SwiftUI app with `@main` entry point. A `SensorManager` coordinates IOKit HID sensors (accelerometer, gyroscope, lid angle, ALS), SMC sensors (temperature, fan speed), IOKit Power Management (battery), and AVFoundation (microphone knock detection). A single `AVAudioEngine` handles both mic input analysis and sound output with per-effect `AVAudioPlayerNode` instances. A `SoundTriggerManager` maps sensor events to sound playback with configurable thresholds.

**Tech Stack:** Swift 5.9+, SwiftUI, IOKit (HID + SMC), AVFoundation/AVAudioEngine, macOS 14+

---

## File Structure

```
SensorSounds/
├── Package.swift                              — SPM package definition (executable target)
├── Sources/
│   ├── App/
│   │   ├── SensorSoundsApp.swift              — @main SwiftUI App, menu bar + window
│   │   └── AppState.swift                     — Observable app state (effects on/off, volumes)
│   ├── Sensors/
│   │   ├── SensorProtocol.swift               — Protocol all sensors conform to
│   │   ├── SensorManager.swift                — Coordinates all sensors, publishes readings
│   │   ├── IMUSensor.swift                    — Accelerometer + Gyroscope via IOKit HID
│   │   ├── LidAngleSensor.swift               — Lid angle via IOKit HID (usage page 0x0020, usage 138)
│   │   ├── AmbientLightSensor.swift           — ALS via IOKit HID (usage page 0xFF00, usage 4)
│   │   ├── BatterySensor.swift                — Battery via IOKit Power Management
│   │   ├── ThermalSensor.swift                — Temperature via IOHIDEventSystemClient
│   │   ├── FanSensor.swift                    — Fan speed via SMC
│   │   └── KnockDetector.swift                — Microphone tap-based knock detection
│   ├── Audio/
│   │   ├── SoundEngine.swift                  — AVAudioEngine wrapper, player node pool
│   │   ├── SoundEffect.swift                  — Enum of all sound effects + file mapping
│   │   └── SoundTriggerManager.swift          — Maps sensor events → sound playback
│   ├── UI/
│   │   ├── MenuBarView.swift                  — Menu bar popover with toggles
│   │   ├── DashboardView.swift                — Main window with sensor cards grid
│   │   ├── SensorCardView.swift               — Individual sensor card (icon, value, toggle, volume)
│   │   └── EffectRowView.swift                — Single effect row in settings
│   ├── Models/
│   │   ├── SensorReading.swift                — Sensor data value types
│   │   └── EffectConfig.swift                 — Per-effect config (enabled, volume, threshold)
│   └── Helpers/
│       ├── IOKitHID.swift                     — IOKit HID helper functions (device matching, open, callbacks)
│       └── SMCHelper.swift                    — SMC read/write helpers
├── Resources/
│   └── Sounds/                                — Bundled .wav sound files
│       ├── door_creak.wav
│       ├── water_slosh.wav
│       ├── iron_knock.wav
│       ├── helicopter.wav
│       ├── heartbeat_flat.wav
│       ├── power_up.wav
│       ├── ghost_wooo.wav
│       ├── marble_roll.wav
│       └── sizzle.wav
├── Info.plist                                 — NSMicrophoneUsageDescription, bundle ID
├── SensorSounds.entitlements                  — Audio input, hardened runtime
└── Tests/
    ├── SoundTriggerManagerTests.swift         — Trigger logic unit tests
    ├── SensorReadingTests.swift               — Data parsing tests
    └── EffectConfigTests.swift                — Config model tests
```

---

## Chunk 1: Project Setup + App Shell

### Task 1: Create Xcode project via `swift package init`

**Files:**
- Create: `Package.swift`
- Create: `Sources/App/SensorSoundsApp.swift`
- Create: `Sources/App/AppState.swift`

- [ ] **Step 1: Initialize Swift package**

```bash
cd /Users/I354900/apps/sensors
swift package init --type executable --name SensorSounds
```

- [ ] **Step 2: Configure Package.swift for macOS app**

```swift
// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SensorSounds",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "SensorSounds",
            resources: [.copy("Resources/Sounds")],
            linkerSettings: [
                .linkedFramework("IOKit"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("CoreAudio"),
            ]
        ),
        .testTarget(
            name: "SensorSoundsTests",
            dependencies: ["SensorSounds"]
        ),
    ]
)
```

- [ ] **Step 3: Create the main app entry point**

`Sources/SensorSounds/App/SensorSoundsApp.swift`:
```swift
import SwiftUI

@main
struct SensorSoundsApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        // Menu bar
        MenuBarExtra("SensorSounds", systemImage: "speaker.wave.2.fill") {
            MenuBarView()
                .environmentObject(appState)
        }
        .menuBarExtraStyle(.window)

        // Main window
        Window("SensorSounds", id: "main") {
            DashboardView()
                .environmentObject(appState)
                .frame(minWidth: 600, minHeight: 400)
        }
    }
}
```

- [ ] **Step 4: Create AppState**

`Sources/SensorSounds/App/AppState.swift`:
```swift
import SwiftUI
import Combine

@MainActor
class AppState: ObservableObject {
    @Published var isGlobalEnabled: Bool = true
    @Published var effects: [EffectConfig] = EffectConfig.defaults

    func toggleEffect(_ id: SoundEffect) {
        if let idx = effects.firstIndex(where: { $0.effect == id }) {
            effects[idx].isEnabled.toggle()
        }
    }

    func setVolume(_ id: SoundEffect, volume: Float) {
        if let idx = effects.firstIndex(where: { $0.effect == id }) {
            effects[idx].volume = volume
        }
    }
}
```

- [ ] **Step 5: Create stub UI files so it compiles**

Create minimal stubs for `MenuBarView.swift`, `DashboardView.swift`, `SensorCardView.swift`, `EffectRowView.swift` with placeholder `Text("TODO")` views.

- [ ] **Step 6: Create models**

`Sources/SensorSounds/Models/SoundEffect.swift`:
```swift
enum SoundEffect: String, CaseIterable, Identifiable {
    case doorCreak = "door_creak"
    case waterSlosh = "water_slosh"
    case ironKnock = "iron_knock"
    case helicopter = "helicopter"
    case heartbeatFlat = "heartbeat_flat"
    case powerUp = "power_up"
    case ghostWooo = "ghost_wooo"
    case marbleRoll = "marble_roll"
    case sizzle = "sizzle"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .doorCreak: "Creaky Door"
        case .waterSlosh: "Water Sloshing"
        case .ironKnock: "Iron Door Knock"
        case .helicopter: "Helicopter"
        case .heartbeatFlat: "Flatline"
        case .powerUp: "Power Up"
        case .ghostWooo: "Ghost"
        case .marbleRoll: "Rolling Marble"
        case .sizzle: "Sizzle"
        }
    }

    var icon: String {
        switch self {
        case .doorCreak: "door.left.hand.open"
        case .waterSlosh: "drop.fill"
        case .ironKnock: "hand.tap.fill"
        case .helicopter: "fan.fill"
        case .heartbeatFlat: "heart.slash.fill"
        case .powerUp: "bolt.fill"
        case .ghostWooo: "moon.fill"
        case .marbleRoll: "circle.fill"
        case .sizzle: "flame.fill"
        }
    }

    var triggerDescription: String {
        switch self {
        case .doorCreak: "Lid angle changes"
        case .waterSlosh: "Shake the laptop"
        case .ironKnock: "Knock near trackpad"
        case .helicopter: "Fan speed increases"
        case .heartbeatFlat: "Battery below 20%"
        case .powerUp: "Charger plugged in"
        case .ghostWooo: "Light sensor covered"
        case .marbleRoll: "Tilt left/right"
        case .sizzle: "CPU overheating"
        }
    }
}
```

`Sources/SensorSounds/Models/EffectConfig.swift`:
```swift
import Foundation

struct EffectConfig: Identifiable {
    let effect: SoundEffect
    var isEnabled: Bool
    var volume: Float  // 0.0 - 1.0
    var threshold: Float  // sensitivity, 0.0 - 1.0

    var id: String { effect.id }

    static var defaults: [EffectConfig] {
        SoundEffect.allCases.map { effect in
            EffectConfig(effect: effect, isEnabled: true, volume: 0.7, threshold: 0.5)
        }
    }
}
```

`Sources/SensorSounds/Models/SensorReading.swift`:
```swift
import Foundation

struct Vector3D {
    var x: Double
    var y: Double
    var z: Double

    var magnitude: Double {
        sqrt(x * x + y * y + z * z)
    }
}

enum SensorReading {
    case acceleration(Vector3D)          // g-force
    case gyroscope(Vector3D)             // degrees/sec
    case lidAngle(Double)                // degrees 0-180
    case ambientLight(Double)            // lux
    case temperature(String, Double)     // (sensor name, celsius)
    case fanSpeed(Int, Double)           // (fan index, RPM)
    case battery(level: Double, isCharging: Bool)  // 0-100, bool
    case knock(intensity: Double)        // 0-1
}
```

- [ ] **Step 7: Build and verify it compiles**

```bash
cd /Users/I354900/apps/sensors
swift build
```

- [ ] **Step 8: Commit**

```bash
git init
git add -A
git commit -m "feat: initial project setup with app shell, models, and stub UI"
```

---

## Chunk 2: Sound Engine

### Task 2: Implement AVAudioEngine-based sound playback

**Files:**
- Create: `Sources/SensorSounds/Audio/SoundEngine.swift`

- [ ] **Step 1: Write test for SoundEngine**

`Tests/SensorSoundsTests/SoundEngineTests.swift`:
```swift
import XCTest
@testable import SensorSounds

final class SoundEngineTests: XCTestCase {
    func testEngineStarts() {
        let engine = SoundEngine()
        XCTAssertNoThrow(try engine.start())
        engine.stop()
    }
}
```

- [ ] **Step 2: Run test to verify it fails**

```bash
swift test --filter SoundEngineTests
```

- [ ] **Step 3: Implement SoundEngine**

```swift
import AVFoundation

@MainActor
class SoundEngine {
    private let engine = AVAudioEngine()
    private var playerNodes: [String: AVAudioPlayerNode] = [:]
    private var varispeedNodes: [String: AVAudioUnitVarispeed] = [:]
    private var audioBuffers: [SoundEffect: AVAudioPCMBuffer] = [:]

    func start() throws {
        try engine.start()
    }

    func stop() {
        engine.stop()
    }

    func preloadSound(_ effect: SoundEffect) throws {
        guard let url = Bundle.module.url(forResource: effect.rawValue, withExtension: "wav", subdirectory: "Sounds") else {
            throw SoundEngineError.fileNotFound(effect.rawValue)
        }
        let file = try AVAudioFile(forReading: url)
        let frameCount = AVAudioFrameCount(file.length)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: frameCount) else {
            throw SoundEngineError.bufferCreationFailed
        }
        try file.read(into: buffer)
        audioBuffers[effect] = buffer
    }

    /// Play a one-shot sound effect
    func playOneShot(_ effect: SoundEffect, volume: Float = 1.0) {
        guard let buffer = audioBuffers[effect] else { return }

        let player = AVAudioPlayerNode()
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: buffer.format)
        player.volume = volume

        player.scheduleBuffer(buffer) { [weak self] in
            DispatchQueue.main.async {
                player.stop()
                self?.engine.detach(player)
            }
        }
        player.play()
    }

    /// Start a looping sound, returns an ID to stop it later
    func startLoop(_ effect: SoundEffect, volume: Float = 1.0, rate: Float = 1.0) -> String {
        guard let buffer = audioBuffers[effect] else { return "" }

        let id = "\(effect.rawValue)_\(UUID().uuidString.prefix(6))"
        let player = AVAudioPlayerNode()
        let varispeed = AVAudioUnitVarispeed()

        engine.attach(player)
        engine.attach(varispeed)
        engine.connect(player, to: varispeed, format: buffer.format)
        engine.connect(varispeed, to: engine.mainMixerNode, format: buffer.format)

        player.volume = volume
        varispeed.rate = rate
        player.scheduleBuffer(buffer, at: nil, options: .loops)
        player.play()

        playerNodes[id] = player
        varispeedNodes[id] = varispeed
        return id
    }

    /// Update loop playback rate
    func updateLoopRate(_ id: String, rate: Float) {
        varispeedNodes[id]?.rate = max(0.25, min(4.0, rate))
    }

    /// Update loop volume
    func updateLoopVolume(_ id: String, volume: Float) {
        playerNodes[id]?.volume = volume
    }

    /// Stop a looping sound with fade out
    func stopLoop(_ id: String, fadeDuration: TimeInterval = 0.3) {
        guard let player = playerNodes[id] else { return }

        let originalVolume = player.volume
        let steps = 15
        let interval = fadeDuration / Double(steps)

        for i in 0..<steps {
            DispatchQueue.main.asyncAfter(deadline: .now() + interval * Double(i)) {
                player.volume = originalVolume * Float(steps - i - 1) / Float(steps)
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + fadeDuration) { [weak self] in
            player.stop()
            self?.engine.detach(player)
            if let varispeed = self?.varispeedNodes[id] {
                self?.engine.detach(varispeed)
            }
            self?.playerNodes.removeValue(forKey: id)
            self?.varispeedNodes.removeValue(forKey: id)
        }
    }

    enum SoundEngineError: Error {
        case fileNotFound(String)
        case bufferCreationFailed
    }
}
```

- [ ] **Step 4: Run test to verify it passes**

```bash
swift test --filter SoundEngineTests
```

- [ ] **Step 5: Commit**

```bash
git add Sources/SensorSounds/Audio/SoundEngine.swift Tests/SensorSoundsTests/SoundEngineTests.swift
git commit -m "feat: implement AVAudioEngine-based sound playback with one-shot and looping support"
```

---

## Chunk 3: Sensor Layer

### Task 3: IOKit HID helpers and IMU sensor

**Files:**
- Create: `Sources/SensorSounds/Helpers/IOKitHID.swift`
- Create: `Sources/SensorSounds/Sensors/SensorProtocol.swift`
- Create: `Sources/SensorSounds/Sensors/IMUSensor.swift`

- [ ] **Step 1: Create SensorProtocol**

```swift
import Combine

protocol Sensor: AnyObject {
    var readings: PassthroughSubject<SensorReading, Never> { get }
    func start()
    func stop()
}
```

- [ ] **Step 2: Create IOKit HID helper**

```swift
import IOKit
import IOKit.hid

struct HIDSensorMatch {
    let usagePage: Int
    let usage: Int
}

enum HIDConstants {
    static let accelerometer = HIDSensorMatch(usagePage: 0xFF00, usage: 3)
    static let gyroscope = HIDSensorMatch(usagePage: 0xFF00, usage: 9)
    static let ambientLight = HIDSensorMatch(usagePage: 0xFF00, usage: 4)
    static let lidAngle = HIDSensorMatch(usagePage: 0x0020, usage: 138)
}

func matchHIDDevice(_ match: HIDSensorMatch) -> IOHIDDevice? {
    let matching: [String: Any] = [
        kIOHIDPrimaryUsagePageKey as String: match.usagePage,
        kIOHIDPrimaryUsageKey as String: match.usage,
    ]

    let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
    IOHIDManagerSetDeviceMatching(manager, matching as CFDictionary)
    IOHIDManagerScheduleWithRunLoop(manager, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)
    IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone))

    guard let devices = IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice>,
          let device = devices.first else {
        return nil
    }
    return device
}

func wakeHIDSensors() {
    // Wake up SPU HID drivers by setting reporting state
    let matching = IOServiceMatching("AppleSPUHIDDriver")
    var iterator: io_iterator_t = 0
    guard IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator) == KERN_SUCCESS else { return }

    var service = IOIteratorNext(iterator)
    while service != 0 {
        IORegistryEntrySetCFProperty(service, "SensorPropertyReportingState" as CFString, 1 as CFNumber)
        IORegistryEntrySetCFProperty(service, "SensorPropertyPowerState" as CFString, 1 as CFNumber)
        IORegistryEntrySetCFProperty(service, "ReportInterval" as CFString, 10000 as CFNumber)
        IOObjectRelease(service)
        service = IOIteratorNext(iterator)
    }
    IOObjectRelease(iterator)
}
```

- [ ] **Step 3: Implement IMUSensor**

```swift
import IOKit
import IOKit.hid
import Combine

class IMUSensor: Sensor {
    let readings = PassthroughSubject<SensorReading, Never>()

    private var accelDevice: IOHIDDevice?
    private var gyroDevice: IOHIDDevice?
    private var accelReport = [UInt8](repeating: 0, count: 64)
    private var gyroReport = [UInt8](repeating: 0, count: 64)
    private var sampleCounter = 0
    private let decimation = 8  // keep 1 in 8 samples (~125Hz from ~1kHz)

    func start() {
        wakeHIDSensors()

        accelDevice = matchHIDDevice(HIDConstants.accelerometer)
        gyroDevice = matchHIDDevice(HIDConstants.gyroscope)

        if let device = accelDevice {
            let context = Unmanaged.passUnretained(self).toOpaque()
            IOHIDDeviceRegisterInputReportCallback(
                device, &accelReport, accelReport.count,
                { context, result, sender, type, reportID, report, reportLength in
                    guard let ctx = context else { return }
                    let sensor = Unmanaged<IMUSensor>.fromOpaque(ctx).takeUnretainedValue()
                    sensor.handleAccelReport(report, length: reportLength)
                },
                context
            )
            IOHIDDeviceScheduleWithRunLoop(device, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)
        }

        if let device = gyroDevice {
            let context = Unmanaged.passUnretained(self).toOpaque()
            IOHIDDeviceRegisterInputReportCallback(
                device, &gyroReport, gyroReport.count,
                { context, result, sender, type, reportID, report, reportLength in
                    guard let ctx = context else { return }
                    let sensor = Unmanaged<IMUSensor>.fromOpaque(ctx).takeUnretainedValue()
                    sensor.handleGyroReport(report, length: reportLength)
                },
                context
            )
            IOHIDDeviceScheduleWithRunLoop(device, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)
        }
    }

    func stop() {
        if let device = accelDevice {
            IOHIDDeviceUnscheduleFromRunLoop(device, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)
        }
        if let device = gyroDevice {
            IOHIDDeviceUnscheduleFromRunLoop(device, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)
        }
    }

    private func handleAccelReport(_ report: UnsafeMutablePointer<UInt8>, length: CFIndex) {
        sampleCounter += 1
        guard sampleCounter % decimation == 0, length >= 18 else { return }

        let x = readInt32LE(report, offset: 6)
        let y = readInt32LE(report, offset: 10)
        let z = readInt32LE(report, offset: 14)

        // Normalize to g-force (approximate scale factor)
        let scale = 1.0 / 16384.0
        let vec = Vector3D(x: Double(x) * scale, y: Double(y) * scale, z: Double(z) * scale)
        readings.send(.acceleration(vec))
    }

    private func handleGyroReport(_ report: UnsafeMutablePointer<UInt8>, length: CFIndex) {
        guard length >= 18 else { return }

        let x = readInt32LE(report, offset: 6)
        let y = readInt32LE(report, offset: 10)
        let z = readInt32LE(report, offset: 14)

        let scale = 1.0 / 131.0  // degrees per second
        let vec = Vector3D(x: Double(x) * scale, y: Double(y) * scale, z: Double(z) * scale)
        readings.send(.gyroscope(vec))
    }

    private func readInt32LE(_ ptr: UnsafeMutablePointer<UInt8>, offset: Int) -> Int32 {
        var value: Int32 = 0
        memcpy(&value, ptr.advanced(by: offset), 4)
        return Int32(littleEndian: value)
    }
}
```

- [ ] **Step 4: Build and verify it compiles**

```bash
swift build
```

- [ ] **Step 5: Commit**

```bash
git add Sources/SensorSounds/Sensors/ Sources/SensorSounds/Helpers/IOKitHID.swift
git commit -m "feat: add IOKit HID helpers and IMU sensor (accelerometer + gyroscope)"
```

### Task 4: Lid angle, ambient light, and battery sensors

**Files:**
- Create: `Sources/SensorSounds/Sensors/LidAngleSensor.swift`
- Create: `Sources/SensorSounds/Sensors/AmbientLightSensor.swift`
- Create: `Sources/SensorSounds/Sensors/BatterySensor.swift`

- [ ] **Step 1: Implement LidAngleSensor**

```swift
import IOKit
import IOKit.hid
import Combine

class LidAngleSensor: Sensor {
    let readings = PassthroughSubject<SensorReading, Never>()
    private var device: IOHIDDevice?
    private var report = [UInt8](repeating: 0, count: 16)

    func start() {
        wakeHIDSensors()
        device = matchHIDDevice(HIDConstants.lidAngle)
        guard let device else { return }

        let context = Unmanaged.passUnretained(self).toOpaque()
        IOHIDDeviceRegisterInputReportCallback(
            device, &report, report.count,
            { context, result, sender, type, reportID, report, reportLength in
                guard let ctx = context else { return }
                let sensor = Unmanaged<LidAngleSensor>.fromOpaque(ctx).takeUnretainedValue()
                sensor.handleReport(report, length: reportLength)
            },
            context
        )
        IOHIDDeviceScheduleWithRunLoop(device, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)
    }

    func stop() {
        if let device {
            IOHIDDeviceUnscheduleFromRunLoop(device, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)
        }
    }

    private func handleReport(_ report: UnsafeMutablePointer<UInt8>, length: CFIndex) {
        guard length >= 3, report[0] == 1 else { return }
        var raw: UInt16 = 0
        memcpy(&raw, report.advanced(by: 1), 2)
        let angle = Double(UInt16(littleEndian: raw) & 0x1FF)
        readings.send(.lidAngle(angle))
    }
}
```

- [ ] **Step 2: Implement AmbientLightSensor**

```swift
import IOKit
import IOKit.hid
import Combine

class AmbientLightSensor: Sensor {
    let readings = PassthroughSubject<SensorReading, Never>()
    private var device: IOHIDDevice?
    private var report = [UInt8](repeating: 0, count: 128)
    private var sampleCounter = 0

    func start() {
        wakeHIDSensors()
        device = matchHIDDevice(HIDConstants.ambientLight)
        guard let device else { return }

        let context = Unmanaged.passUnretained(self).toOpaque()
        IOHIDDeviceRegisterInputReportCallback(
            device, &report, report.count,
            { context, result, sender, type, reportID, report, reportLength in
                guard let ctx = context else { return }
                let sensor = Unmanaged<AmbientLightSensor>.fromOpaque(ctx).takeUnretainedValue()
                sensor.handleReport(report, length: reportLength)
            },
            context
        )
        IOHIDDeviceScheduleWithRunLoop(device, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)
    }

    func stop() {
        if let device {
            IOHIDDeviceUnscheduleFromRunLoop(device, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)
        }
    }

    private func handleReport(_ report: UnsafeMutablePointer<UInt8>, length: CFIndex) {
        sampleCounter += 1
        guard sampleCounter % 50 == 0, length >= 4 else { return }  // throttle to ~20Hz
        // Read lux value from report (offset varies by device, typically bytes 2-5)
        var lux: Float32 = 0
        if length >= 6 {
            memcpy(&lux, report.advanced(by: 2), 4)
        }
        readings.send(.ambientLight(Double(lux)))
    }
}
```

- [ ] **Step 3: Implement BatterySensor**

```swift
import IOKit.ps
import Combine
import Foundation

class BatterySensor: Sensor {
    let readings = PassthroughSubject<SensorReading, Never>()
    private var timer: Timer?

    func start() {
        pollBattery()
        timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            self?.pollBattery()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func pollBattery() {
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef],
              let source = sources.first,
              let desc = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any] else {
            return
        }

        let level = desc[kIOPSCurrentCapacityKey] as? Double ?? 0
        let isCharging = (desc[kIOPSPowerSourceStateKey] as? String) == kIOPSACPowerValue
        readings.send(.battery(level: level, isCharging: isCharging))
    }
}
```

- [ ] **Step 4: Build and verify**

```bash
swift build
```

- [ ] **Step 5: Commit**

```bash
git add Sources/SensorSounds/Sensors/
git commit -m "feat: add lid angle, ambient light, and battery sensors"
```

### Task 5: Knock detector via microphone

**Files:**
- Create: `Sources/SensorSounds/Sensors/KnockDetector.swift`

- [ ] **Step 1: Implement KnockDetector**

```swift
import AVFoundation
import Combine

class KnockDetector: Sensor {
    let readings = PassthroughSubject<SensorReading, Never>()

    private let engine = AVAudioEngine()
    private var ambientNoiseFloor: Float = 0.005
    private var knockThreshold: Float = 0.05
    private var lastKnockTime: Date = .distantPast
    private let cooldown: TimeInterval = 0.15

    func start() {
        AVCaptureDevice.requestAccess(for: .audio) { [weak self] granted in
            guard granted else { return }
            DispatchQueue.main.async { self?.beginListening() }
        }
    }

    func stop() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
    }

    private func beginListening() {
        let inputNode = engine.inputNode
        let format = inputNode.outputFormat(forBus: 0)

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            self?.analyzeBuffer(buffer)
        }

        try? engine.start()
    }

    private func analyzeBuffer(_ buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData?[0] else { return }
        let frameLength = Int(buffer.frameLength)

        var sum: Float = 0
        for i in 0..<frameLength {
            sum += channelData[i] * channelData[i]
        }
        let rms = sqrtf(sum / Float(frameLength))

        // Update noise floor with exponential moving average
        ambientNoiseFloor = ambientNoiseFloor * 0.95 + rms * 0.05

        // Detect knock: spike significantly above noise floor
        let dynamicThreshold = max(knockThreshold, ambientNoiseFloor * 5.0)

        if rms > dynamicThreshold {
            let now = Date()
            if now.timeIntervalSince(lastKnockTime) > cooldown {
                lastKnockTime = now
                let intensity = Double(min(rms / dynamicThreshold, 3.0) / 3.0)  // normalize 0-1
                readings.send(.knock(intensity: intensity))
            }
        }
    }
}
```

- [ ] **Step 2: Build and verify**

```bash
swift build
```

- [ ] **Step 3: Commit**

```bash
git add Sources/SensorSounds/Sensors/KnockDetector.swift
git commit -m "feat: add microphone-based knock detector"
```

### Task 6: SensorManager coordinator

**Files:**
- Create: `Sources/SensorSounds/Sensors/SensorManager.swift`

- [ ] **Step 1: Implement SensorManager**

```swift
import Combine
import Foundation

@MainActor
class SensorManager: ObservableObject {
    @Published var latestAcceleration: Vector3D = .init(x: 0, y: 0, z: 0)
    @Published var latestLidAngle: Double = 0
    @Published var latestAmbientLight: Double = 0
    @Published var batteryLevel: Double = 100
    @Published var isCharging: Bool = false
    @Published var latestKnockIntensity: Double = 0

    let sensorEvents = PassthroughSubject<SensorReading, Never>()

    private let imu = IMUSensor()
    private let lid = LidAngleSensor()
    private let als = AmbientLightSensor()
    private let battery = BatterySensor()
    private let knock = KnockDetector()
    private var cancellables = Set<AnyCancellable>()

    func startAll() {
        let sensors: [Sensor] = [imu, lid, als, battery, knock]

        for sensor in sensors {
            sensor.readings
                .receive(on: DispatchQueue.main)
                .sink { [weak self] reading in
                    self?.handleReading(reading)
                    self?.sensorEvents.send(reading)
                }
                .store(in: &cancellables)
        }

        // Start sensors on background thread (IOKit needs its own run loop)
        DispatchQueue.global(qos: .userInitiated).async {
            for sensor in sensors {
                sensor.start()
            }
            // Keep the run loop alive for HID callbacks
            RunLoop.current.run()
        }
    }

    func stopAll() {
        imu.stop()
        lid.stop()
        als.stop()
        battery.stop()
        knock.stop()
        cancellables.removeAll()
    }

    private func handleReading(_ reading: SensorReading) {
        switch reading {
        case .acceleration(let v): latestAcceleration = v
        case .lidAngle(let a): latestLidAngle = a
        case .ambientLight(let l): latestAmbientLight = l
        case .battery(let level, let charging):
            batteryLevel = level
            isCharging = charging
        case .knock(let i): latestKnockIntensity = i
        default: break
        }
    }
}
```

- [ ] **Step 2: Build and verify**

```bash
swift build
```

- [ ] **Step 3: Commit**

```bash
git add Sources/SensorSounds/Sensors/SensorManager.swift
git commit -m "feat: add SensorManager coordinator"
```

---

## Chunk 4: Sound Trigger Logic

### Task 7: SoundTriggerManager — maps sensor events to sounds

**Files:**
- Create: `Sources/SensorSounds/Audio/SoundTriggerManager.swift`
- Create: `Tests/SensorSoundsTests/SoundTriggerManagerTests.swift`

- [ ] **Step 1: Write tests for trigger logic**

```swift
import XCTest
@testable import SensorSounds

final class SoundTriggerManagerTests: XCTestCase {
    func testShakeDetection() {
        let detector = ShakeDetector()
        // Simulate still laptop
        XCTAssertFalse(detector.isShaking(acceleration: Vector3D(x: 0, y: 0, z: -1.0)))
        // Simulate shake
        XCTAssertTrue(detector.isShaking(acceleration: Vector3D(x: 3.0, y: 2.0, z: -4.0)))
    }

    func testLidAngleChangeDetection() {
        let detector = LidAngleChangeDetector()
        detector.update(angle: 90)
        detector.update(angle: 91)
        XCTAssertFalse(detector.isMovingSignificantly)  // tiny change
        detector.update(angle: 110)
        XCTAssertTrue(detector.isMovingSignificantly)  // big change
    }

    func testDarknessDetection() {
        let detector = DarknessDetector()
        detector.update(lux: 500)
        XCTAssertFalse(detector.isDark)
        detector.update(lux: 2)
        XCTAssertTrue(detector.isDark)
    }
}
```

- [ ] **Step 2: Run tests to verify they fail**

```bash
swift test --filter SoundTriggerManagerTests
```

- [ ] **Step 3: Implement trigger detectors and SoundTriggerManager**

```swift
import Combine
import Foundation

// MARK: - Detectors (pure logic, testable)

class ShakeDetector {
    private let threshold: Double = 2.5  // g-force above resting ~1g

    func isShaking(acceleration: Vector3D) -> Bool {
        let deviation = abs(acceleration.magnitude - 1.0)  // subtract gravity
        return deviation > threshold
    }
}

class LidAngleChangeDetector {
    private var previousAngle: Double?
    private var angleVelocity: Double = 0
    private(set) var isMovingSignificantly: Bool = false
    let significantChangeRate: Double = 5.0  // degrees per update

    func update(angle: Double) {
        if let prev = previousAngle {
            angleVelocity = abs(angle - prev)
            isMovingSignificantly = angleVelocity > significantChangeRate
        }
        previousAngle = angle
    }
}

class TiltDetector {
    func tiltDirection(acceleration: Vector3D) -> Double {
        // Returns -1.0 (left) to 1.0 (right) based on x-axis tilt
        return max(-1.0, min(1.0, acceleration.x))
    }
}

class DarknessDetector {
    private let darkThreshold: Double = 10.0  // lux
    private(set) var isDark: Bool = false

    func update(lux: Double) {
        isDark = lux < darkThreshold
    }
}

// MARK: - SoundTriggerManager

@MainActor
class SoundTriggerManager {
    private let soundEngine: SoundEngine
    private let appState: AppState
    private var cancellables = Set<AnyCancellable>()

    // Detectors
    private let shakeDetector = ShakeDetector()
    private let lidDetector = LidAngleChangeDetector()
    private let tiltDetector = TiltDetector()
    private let darknessDetector = DarknessDetector()

    // Active loop IDs
    private var activeLoops: [SoundEffect: String] = [:]

    // State tracking
    private var wasCharging = false
    private var wasBatteryLow = false

    init(soundEngine: SoundEngine, appState: AppState) {
        self.soundEngine = soundEngine
        self.appState = appState
    }

    func bind(to sensorManager: SensorManager) {
        sensorManager.sensorEvents
            .receive(on: DispatchQueue.main)
            .sink { [weak self] reading in
                self?.handleReading(reading)
            }
            .store(in: &cancellables)
    }

    private func isEffectEnabled(_ effect: SoundEffect) -> Bool {
        appState.isGlobalEnabled && (appState.effects.first { $0.effect == effect }?.isEnabled ?? false)
    }

    private func volume(for effect: SoundEffect) -> Float {
        appState.effects.first { $0.effect == effect }?.volume ?? 0.7
    }

    private func handleReading(_ reading: SensorReading) {
        switch reading {
        case .acceleration(let accel):
            handleAcceleration(accel)
        case .lidAngle(let angle):
            handleLidAngle(angle)
        case .ambientLight(let lux):
            handleAmbientLight(lux)
        case .battery(let level, let charging):
            handleBattery(level: level, isCharging: charging)
        case .knock(let intensity):
            handleKnock(intensity: intensity)
        case .fanSpeed(_, let rpm):
            handleFanSpeed(rpm: rpm)
        case .temperature(_, let temp):
            handleTemperature(temp)
        default:
            break
        }
    }

    // MARK: - Lid angle → Creaky door
    private func handleLidAngle(_ angle: Double) {
        lidDetector.update(angle: angle)
        guard isEffectEnabled(.doorCreak) else {
            stopLoopIfActive(.doorCreak)
            return
        }

        if lidDetector.isMovingSignificantly {
            if activeLoops[.doorCreak] == nil {
                activeLoops[.doorCreak] = soundEngine.startLoop(.doorCreak, volume: volume(for: .doorCreak))
            }
        } else {
            stopLoopIfActive(.doorCreak)
        }
    }

    // MARK: - Shake → Water sloshing
    private func handleAcceleration(_ accel: Vector3D) {
        // Water sloshing on shake
        if isEffectEnabled(.waterSlosh) {
            if shakeDetector.isShaking(acceleration: accel) {
                if activeLoops[.waterSlosh] == nil {
                    activeLoops[.waterSlosh] = soundEngine.startLoop(.waterSlosh, volume: volume(for: .waterSlosh))
                }
            } else {
                stopLoopIfActive(.waterSlosh)
            }
        }

        // Marble roll on tilt
        if isEffectEnabled(.marbleRoll) {
            let tilt = tiltDetector.tiltDirection(acceleration: accel)
            if abs(tilt) > 0.15 {  // slight tilt threshold
                if let loopId = activeLoops[.marbleRoll] {
                    // Adjust rate based on tilt angle (steeper = faster)
                    soundEngine.updateLoopRate(loopId, rate: 0.5 + Float(abs(tilt)) * 2.0)
                } else {
                    activeLoops[.marbleRoll] = soundEngine.startLoop(.marbleRoll, volume: volume(for: .marbleRoll), rate: 0.5)
                }
            } else {
                stopLoopIfActive(.marbleRoll)
            }
        }
    }

    // MARK: - Knock → Iron door
    private func handleKnock(intensity: Double) {
        guard isEffectEnabled(.ironKnock) else { return }
        soundEngine.playOneShot(.ironKnock, volume: volume(for: .ironKnock) * Float(intensity))
    }

    // MARK: - Fan speed → Helicopter
    private func handleFanSpeed(rpm: Double) {
        guard isEffectEnabled(.helicopter) else {
            stopLoopIfActive(.helicopter)
            return
        }

        if rpm > 1500 {  // fans audibly spinning
            let normalizedSpeed = Float(min((rpm - 1500) / 5000.0, 1.0))
            if let loopId = activeLoops[.helicopter] {
                soundEngine.updateLoopRate(loopId, rate: 0.5 + normalizedSpeed * 2.5)
                soundEngine.updateLoopVolume(loopId, volume: volume(for: .helicopter) * normalizedSpeed)
            } else {
                activeLoops[.helicopter] = soundEngine.startLoop(.helicopter, volume: volume(for: .helicopter) * normalizedSpeed, rate: 0.5)
            }
        } else {
            stopLoopIfActive(.helicopter)
        }
    }

    // MARK: - Battery → Flatline / Power up
    private func handleBattery(level: Double, isCharging: Bool) {
        // Charger plugged in → power up sound
        if isCharging && !wasCharging && isEffectEnabled(.powerUp) {
            soundEngine.playOneShot(.powerUp, volume: volume(for: .powerUp))
        }
        wasCharging = isCharging

        // Battery low → flatline
        let isLow = level < 20
        if isLow && !wasBatteryLow && isEffectEnabled(.heartbeatFlat) {
            soundEngine.playOneShot(.heartbeatFlat, volume: volume(for: .heartbeatFlat))
        }
        wasBatteryLow = isLow
    }

    // MARK: - Ambient light → Ghost
    private func handleAmbientLight(_ lux: Double) {
        darknessDetector.update(lux: lux)
        guard isEffectEnabled(.ghostWooo) else {
            stopLoopIfActive(.ghostWooo)
            return
        }

        if darknessDetector.isDark {
            if activeLoops[.ghostWooo] == nil {
                activeLoops[.ghostWooo] = soundEngine.startLoop(.ghostWooo, volume: volume(for: .ghostWooo))
            }
        } else {
            stopLoopIfActive(.ghostWooo)
        }
    }

    // MARK: - Temperature → Sizzle
    private func handleTemperature(_ temp: Double) {
        guard isEffectEnabled(.sizzle) else {
            stopLoopIfActive(.sizzle)
            return
        }

        if temp > 85 {  // CPU running hot
            if activeLoops[.sizzle] == nil {
                activeLoops[.sizzle] = soundEngine.startLoop(.sizzle, volume: volume(for: .sizzle))
            }
        } else {
            stopLoopIfActive(.sizzle)
        }
    }

    private func stopLoopIfActive(_ effect: SoundEffect) {
        if let loopId = activeLoops[effect] {
            soundEngine.stopLoop(loopId)
            activeLoops.removeValue(forKey: effect)
        }
    }
}
```

- [ ] **Step 4: Run tests to verify they pass**

```bash
swift test --filter SoundTriggerManagerTests
```

- [ ] **Step 5: Commit**

```bash
git add Sources/SensorSounds/Audio/SoundTriggerManager.swift Tests/SensorSoundsTests/SoundTriggerManagerTests.swift
git commit -m "feat: add SoundTriggerManager mapping sensor events to sounds"
```

---

## Chunk 5: UI

### Task 8: Dashboard and menu bar views

**Files:**
- Modify: `Sources/SensorSounds/UI/MenuBarView.swift`
- Modify: `Sources/SensorSounds/UI/DashboardView.swift`
- Modify: `Sources/SensorSounds/UI/SensorCardView.swift`

- [ ] **Step 1: Implement DashboardView**

```swift
import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var sensorManager: SensorManager

    let columns = [GridItem(.adaptive(minimum: 160, maximum: 200), spacing: 16)]

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Header
                HStack {
                    Text("SensorSounds")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    Spacer()
                    Toggle("", isOn: $appState.isGlobalEnabled)
                        .toggleStyle(.switch)
                        .labelsHidden()
                }
                .padding(.horizontal)

                // Sensor cards grid
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach($appState.effects) { $config in
                        SensorCardView(config: $config, sensorManager: sensorManager)
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }
}
```

- [ ] **Step 2: Implement SensorCardView**

```swift
import SwiftUI

struct SensorCardView: View {
    @Binding var config: EffectConfig
    @ObservedObject var sensorManager: SensorManager

    var body: some View {
        VStack(spacing: 12) {
            // Icon + status
            ZStack {
                Circle()
                    .fill(config.isEnabled ? Color.accentColor.opacity(0.15) : Color.gray.opacity(0.1))
                    .frame(width: 50, height: 50)
                Image(systemName: config.effect.icon)
                    .font(.title2)
                    .foregroundColor(config.isEnabled ? .accentColor : .gray)
            }

            // Name
            Text(config.effect.displayName)
                .font(.headline)
                .lineLimit(1)

            // Trigger description
            Text(config.effect.triggerDescription)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)

            // Live value
            Text(liveValue)
                .font(.caption2)
                .monospacedDigit()
                .foregroundColor(.secondary)

            // Volume slider
            HStack {
                Image(systemName: "speaker.fill")
                    .font(.caption2)
                Slider(value: $config.volume, in: 0...1)
                Image(systemName: "speaker.wave.3.fill")
                    .font(.caption2)
            }
            .foregroundColor(.secondary)

            // Toggle
            Toggle("Enabled", isOn: $config.isEnabled)
                .toggleStyle(.switch)
                .labelsHidden()
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(nsColor: .controlBackgroundColor))
                .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
        )
    }

    private var liveValue: String {
        switch config.effect {
        case .doorCreak: String(format: "%.0f°", sensorManager.latestLidAngle)
        case .waterSlosh, .marbleRoll: String(format: "%.2fg", sensorManager.latestAcceleration.magnitude)
        case .ironKnock: String(format: "%.0f%%", sensorManager.latestKnockIntensity * 100)
        case .ghostWooo: String(format: "%.0f lux", sensorManager.latestAmbientLight)
        case .heartbeatFlat, .powerUp: String(format: "%.0f%%", sensorManager.batteryLevel)
        case .helicopter: "—"
        case .sizzle: "—"
        }
    }
}
```

- [ ] **Step 3: Implement MenuBarView**

```swift
import SwiftUI

struct MenuBarView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(spacing: 8) {
            // Global toggle
            HStack {
                Image(systemName: "speaker.wave.2.fill")
                Text("SensorSounds")
                    .fontWeight(.semibold)
                Spacer()
                Toggle("", isOn: $appState.isGlobalEnabled)
                    .toggleStyle(.switch)
                    .labelsHidden()
            }

            Divider()

            // Quick toggles for each effect
            ForEach($appState.effects) { $config in
                EffectRowView(config: $config)
            }

            Divider()

            // Open main window button
            Button("Open Dashboard") {
                NSApplication.shared.activate(ignoringOtherApps: true)
                if let window = NSApplication.shared.windows.first(where: { $0.title == "SensorSounds" }) {
                    window.makeKeyAndOrderFront(nil)
                }
            }

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
        }
        .padding()
        .frame(width: 280)
    }
}
```

- [ ] **Step 4: Implement EffectRowView**

```swift
import SwiftUI

struct EffectRowView: View {
    @Binding var config: EffectConfig

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: config.effect.icon)
                .frame(width: 20)
                .foregroundColor(config.isEnabled ? .accentColor : .gray)
            Text(config.effect.displayName)
                .font(.callout)
            Spacer()
            Toggle("", isOn: $config.isEnabled)
                .toggleStyle(.switch)
                .controlSize(.small)
                .labelsHidden()
        }
    }
}
```

- [ ] **Step 5: Wire everything together in SensorSoundsApp.swift**

Update the app entry point to create and connect all managers:

```swift
import SwiftUI

@main
struct SensorSoundsApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var sensorManager = SensorManager()
    @State private var soundEngine = SoundEngine()
    @State private var triggerManager: SoundTriggerManager?

    var body: some Scene {
        MenuBarExtra("SensorSounds", systemImage: appState.isGlobalEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill") {
            MenuBarView()
                .environmentObject(appState)
        }
        .menuBarExtraStyle(.window)

        Window("SensorSounds", id: "main") {
            DashboardView()
                .environmentObject(appState)
                .environmentObject(sensorManager)
                .frame(minWidth: 600, minHeight: 400)
        }
    }

    init() {
        // Startup sequence is handled in onAppear of DashboardView
        // because @StateObject needs the view lifecycle
    }
}
```

Add startup logic via an `.onAppear` in DashboardView or a dedicated startup coordinator that:
1. Calls `soundEngine.start()` and preloads all sounds
2. Calls `sensorManager.startAll()`
3. Creates `SoundTriggerManager` and binds it to sensor events

- [ ] **Step 6: Build and verify**

```bash
swift build
```

- [ ] **Step 7: Commit**

```bash
git add Sources/SensorSounds/UI/ Sources/SensorSounds/App/
git commit -m "feat: add dashboard and menu bar UI with sensor cards"
```

---

## Chunk 6: Sound Assets + Polish

### Task 9: Generate placeholder sound files

**Files:**
- Create: `Resources/Sounds/*.wav` (9 placeholder sound files)

- [ ] **Step 1: Generate placeholder sounds using `afplay` / `say` or download free CC0 sounds**

Use macOS `afconvert` or a Python script with the `wave` module to generate simple sine wave / noise burst placeholder WAVs. These will be replaced with real funny sounds later.

```bash
# Generate placeholder WAV files using Python
python3 -c "
import wave, struct, math, os

os.makedirs('Sources/SensorSounds/Resources/Sounds', exist_ok=True)

def make_wav(filename, freq, duration, waveform='sine'):
    sample_rate = 44100
    n_samples = int(sample_rate * duration)
    with wave.open(f'Sources/SensorSounds/Resources/Sounds/{filename}', 'w') as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(sample_rate)
        for i in range(n_samples):
            t = i / sample_rate
            if waveform == 'sine':
                val = math.sin(2 * math.pi * freq * t) * 0.5
            elif waveform == 'noise':
                import random; val = (random.random() * 2 - 1) * 0.3
            else:
                val = math.sin(2 * math.pi * freq * t) * 0.5
            # Apply envelope
            env = min(i / 2000, 1.0) * min((n_samples - i) / 2000, 1.0)
            sample = int(val * env * 32767)
            f.writeframes(struct.pack('<h', sample))

make_wav('door_creak.wav', 200, 2.0)      # low creak
make_wav('water_slosh.wav', 150, 1.5)      # sloshy
make_wav('iron_knock.wav', 400, 0.3)       # sharp knock
make_wav('helicopter.wav', 80, 2.0)        # low thump
make_wav('heartbeat_flat.wav', 1000, 3.0)  # flatline beep
make_wav('power_up.wav', 440, 0.5)         # rising tone
make_wav('ghost_wooo.wav', 300, 2.0)       # spooky
make_wav('marble_roll.wav', 500, 1.0)      # rolling
make_wav('sizzle.wav', 0, 1.5, 'noise')    # sizzle noise
"
```

- [ ] **Step 2: Build and verify resources are bundled**

```bash
swift build
```

- [ ] **Step 3: Commit**

```bash
git add Sources/SensorSounds/Resources/
git commit -m "feat: add placeholder sound effect WAV files"
```

### Task 10: Info.plist and entitlements

**Files:**
- Create: `Info.plist`
- Create: `SensorSounds.entitlements`

- [ ] **Step 1: Create Info.plist**

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>NSMicrophoneUsageDescription</key>
    <string>SensorSounds uses the microphone to detect knocking sounds near your trackpad.</string>
    <key>CFBundleName</key>
    <string>SensorSounds</string>
    <key>CFBundleIdentifier</key>
    <string>com.sensorsounds.app</string>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
```

- [ ] **Step 2: Create entitlements**

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.device.audio-input</key>
    <true/>
</dict>
</plist>
```

- [ ] **Step 3: Commit**

```bash
git add Info.plist SensorSounds.entitlements
git commit -m "feat: add Info.plist and entitlements for microphone access"
```

### Task 11: Final integration + first run

- [ ] **Step 1: Wire up startup coordinator in the app**

Create a startup flow in `SensorSoundsApp.swift` that initializes everything when the app launches.

- [ ] **Step 2: Build and run**

```bash
swift build && swift run
```

- [ ] **Step 3: Test each effect manually**

- Open/close lid slowly → should hear creaky door
- Shake laptop gently → should hear water sloshing
- Knock on desk near laptop → should hear iron door knock
- Cover the ambient light sensor → should hear ghost
- Tilt laptop side to side → should hear marble rolling

- [ ] **Step 4: Final commit**

```bash
git add -A
git commit -m "feat: complete SensorSounds v1 - funny sensor-reactive sound effects app"
```
