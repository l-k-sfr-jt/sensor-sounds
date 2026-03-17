import Combine
import Foundation

// MARK: - Detectors (pure logic, testable)

class ShakeDetector {
    private let threshold: Double = 2.5

    func isShaking(acceleration: Vector3D) -> Bool {
        let deviation = abs(acceleration.magnitude - 1.0)
        return deviation > threshold
    }
}

class LidAngleChangeDetector {
    private var previousAngle: Double?
    private var angleVelocity: Double = 0
    private(set) var isMovingSignificantly: Bool = false
    let significantChangeRate: Double = 5.0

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
        return max(-1.0, min(1.0, acceleration.x))
    }
}

class DarknessDetector {
    private let darkThreshold: Double = 10.0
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

    private let shakeDetector = ShakeDetector()
    private let lidDetector = LidAngleChangeDetector()
    private let tiltDetector = TiltDetector()
    private let darknessDetector = DarknessDetector()

    private var activeLoops: [SoundEffect: String] = [:]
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

    // MARK: - Lid angle -> Creaky door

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

    // MARK: - Shake -> Water sloshing / Tilt -> Marble roll

    private func handleAcceleration(_ accel: Vector3D) {
        if isEffectEnabled(.waterSlosh) {
            if shakeDetector.isShaking(acceleration: accel) {
                if activeLoops[.waterSlosh] == nil {
                    activeLoops[.waterSlosh] = soundEngine.startLoop(.waterSlosh, volume: volume(for: .waterSlosh))
                }
            } else {
                stopLoopIfActive(.waterSlosh)
            }
        }

        if isEffectEnabled(.marbleRoll) {
            let tilt = tiltDetector.tiltDirection(acceleration: accel)
            if abs(tilt) > 0.15 {
                if let loopId = activeLoops[.marbleRoll] {
                    soundEngine.updateLoopRate(loopId, rate: 0.5 + Float(abs(tilt)) * 2.0)
                } else {
                    activeLoops[.marbleRoll] = soundEngine.startLoop(.marbleRoll, volume: volume(for: .marbleRoll), rate: 0.5)
                }
            } else {
                stopLoopIfActive(.marbleRoll)
            }
        }
    }

    // MARK: - Knock -> Iron door

    private func handleKnock(intensity: Double) {
        guard isEffectEnabled(.ironKnock) else { return }
        soundEngine.playOneShot(.ironKnock, volume: volume(for: .ironKnock) * Float(intensity))
    }

    // MARK: - Fan speed -> Helicopter

    private func handleFanSpeed(rpm: Double) {
        guard isEffectEnabled(.helicopter) else {
            stopLoopIfActive(.helicopter)
            return
        }

        if rpm > 1500 {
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

    // MARK: - Battery -> Flatline / Power up

    private func handleBattery(level: Double, isCharging: Bool) {
        if isCharging && !wasCharging && isEffectEnabled(.powerUp) {
            soundEngine.playOneShot(.powerUp, volume: volume(for: .powerUp))
        }
        wasCharging = isCharging

        let isLow = level < 20
        if isLow && !wasBatteryLow && isEffectEnabled(.heartbeatFlat) {
            soundEngine.playOneShot(.heartbeatFlat, volume: volume(for: .heartbeatFlat))
        }
        wasBatteryLow = isLow
    }

    // MARK: - Ambient light -> Ghost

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

    // MARK: - Temperature -> Sizzle

    private func handleTemperature(_ temp: Double) {
        guard isEffectEnabled(.sizzle) else {
            stopLoopIfActive(.sizzle)
            return
        }

        if temp > 85 {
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
