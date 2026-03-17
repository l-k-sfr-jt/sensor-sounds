import SwiftUI

@main
struct SensorSoundsApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var sensorManager = SensorManager()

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
                .task {
                    await startEverything()
                }
        }
    }

    @MainActor
    private func startEverything() async {
        let soundEngine = SoundEngine()
        do {
            try soundEngine.start()
            soundEngine.preloadAllSounds()
            print("[SensorSounds] Sound engine started, sounds preloaded")
        } catch {
            print("[SensorSounds] Failed to start sound engine: \(error)")
        }

        let triggerManager = SoundTriggerManager(soundEngine: soundEngine, appState: appState)
        triggerManager.bind(to: sensorManager)

        sensorManager.startAll()
        print("[SensorSounds] All sensors started")

        // Keep references alive by storing in appState
        // (In a real app you'd use a proper dependency container)
        AppLifecycle.shared.soundEngine = soundEngine
        AppLifecycle.shared.triggerManager = triggerManager
    }
}

// Simple singleton to keep references alive
class AppLifecycle {
    static let shared = AppLifecycle()
    var soundEngine: SoundEngine?
    var triggerManager: SoundTriggerManager?
}
