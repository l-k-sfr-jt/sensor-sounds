import SwiftUI

struct MenuBarView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(spacing: 8) {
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

            ForEach($appState.effects) { $config in
                EffectRowView(config: $config)
            }

            Divider()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
        }
        .padding()
        .frame(width: 280)
    }
}
