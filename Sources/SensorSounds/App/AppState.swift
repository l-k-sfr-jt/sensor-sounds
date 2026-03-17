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
