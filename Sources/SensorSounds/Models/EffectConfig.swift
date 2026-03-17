import Foundation

struct EffectConfig: Identifiable {
    let effect: SoundEffect
    var isEnabled: Bool
    var volume: Float
    var threshold: Float

    var id: String { effect.id }

    static var defaults: [EffectConfig] {
        SoundEffect.allCases.map { effect in
            EffectConfig(effect: effect, isEnabled: true, volume: 0.7, threshold: 0.5)
        }
    }
}
