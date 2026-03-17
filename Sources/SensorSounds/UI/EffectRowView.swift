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
