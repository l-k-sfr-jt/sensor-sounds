import AVFoundation
import Foundation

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

    func preloadAllSounds() {
        for effect in SoundEffect.allCases {
            do {
                try preloadSound(effect)
            } catch {
                print("[SoundEngine] Failed to preload \(effect.rawValue): \(error)")
            }
        }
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

    func updateLoopRate(_ id: String, rate: Float) {
        varispeedNodes[id]?.rate = max(0.25, min(4.0, rate))
    }

    func updateLoopVolume(_ id: String, volume: Float) {
        playerNodes[id]?.volume = volume
    }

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
