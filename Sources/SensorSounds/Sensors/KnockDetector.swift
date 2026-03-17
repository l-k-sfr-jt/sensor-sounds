import AVFoundation
import Combine
import Foundation

class KnockDetector: Sensor {
    let readings = PassthroughSubject<SensorReading, Never>()

    private let engine = AVAudioEngine()
    private var ambientNoiseFloor: Float = 0.005
    private var knockThreshold: Float = 0.05
    private var lastKnockTime: Date = .distantPast
    private let cooldown: TimeInterval = 0.15

    func start() {
        AVCaptureDevice.requestAccess(for: .audio) { [weak self] granted in
            guard granted else {
                print("[KnockDetector] Microphone access denied")
                return
            }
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

        do {
            try engine.start()
            print("[KnockDetector] Listening for knocks...")
        } catch {
            print("[KnockDetector] Failed to start: \(error)")
        }
    }

    private func analyzeBuffer(_ buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData?[0] else { return }
        let frameLength = Int(buffer.frameLength)

        var sum: Float = 0
        for i in 0..<frameLength {
            sum += channelData[i] * channelData[i]
        }
        let rms = sqrtf(sum / Float(frameLength))

        ambientNoiseFloor = ambientNoiseFloor * 0.95 + rms * 0.05

        let dynamicThreshold = max(knockThreshold, ambientNoiseFloor * 5.0)

        if rms > dynamicThreshold {
            let now = Date()
            if now.timeIntervalSince(lastKnockTime) > cooldown {
                lastKnockTime = now
                let intensity = Double(min(rms / dynamicThreshold, 3.0) / 3.0)
                readings.send(.knock(intensity: intensity))
            }
        }
    }
}
