import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var sensorManager: SensorManager

    let columns = [GridItem(.adaptive(minimum: 160, maximum: 200), spacing: 16)]

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("SensorSounds")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        Text("Your MacBook is secretly alive")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Toggle("", isOn: $appState.isGlobalEnabled)
                        .toggleStyle(.switch)
                        .labelsHidden()
                        .scaleEffect(1.2)
                }
                .padding(.horizontal)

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
