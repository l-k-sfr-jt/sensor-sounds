import SwiftUI

struct SensorCardView: View {
    @Binding var config: EffectConfig
    @ObservedObject var sensorManager: SensorManager

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(config.isEnabled ? Color.accentColor.opacity(0.15) : Color.gray.opacity(0.1))
                    .frame(width: 50, height: 50)
                Image(systemName: config.effect.icon)
                    .font(.title2)
                    .foregroundColor(config.isEnabled ? .accentColor : .gray)
            }

            Text(config.effect.displayName)
                .font(.headline)
                .lineLimit(1)

            Text(config.effect.triggerDescription)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .frame(height: 32)

            Text(liveValue)
                .font(.caption2)
                .monospacedDigit()
                .foregroundColor(.secondary)

            HStack(spacing: 4) {
                Image(systemName: "speaker.fill")
                    .font(.caption2)
                Slider(value: $config.volume, in: 0...1)
                Image(systemName: "speaker.wave.3.fill")
                    .font(.caption2)
            }
            .foregroundColor(.secondary)

            Toggle("Enabled", isOn: $config.isEnabled)
                .toggleStyle(.switch)
                .labelsHidden()
                .controlSize(.small)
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
        case .doorCreak: String(format: "%.0f deg", sensorManager.latestLidAngle)
        case .waterSlosh, .marbleRoll: String(format: "%.2fg", sensorManager.latestAcceleration.magnitude)
        case .ironKnock: String(format: "%.0f%%", sensorManager.latestKnockIntensity * 100)
        case .ghostWooo: String(format: "%.0f lux", sensorManager.latestAmbientLight)
        case .heartbeatFlat, .powerUp: String(format: "%.0f%%", sensorManager.batteryLevel)
        case .helicopter: "—"
        case .sizzle: "—"
        }
    }
}
