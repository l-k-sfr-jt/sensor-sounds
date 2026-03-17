import IOKit.ps
import Combine
import Foundation

class BatterySensor: Sensor {
    let readings = PassthroughSubject<SensorReading, Never>()
    private var timer: Timer?

    func start() {
        pollBattery()
        timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            self?.pollBattery()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func pollBattery() {
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef],
              let source = sources.first,
              let desc = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any] else {
            return
        }

        let level = desc[kIOPSCurrentCapacityKey] as? Double ?? 0
        let isCharging = (desc[kIOPSPowerSourceStateKey] as? String) == kIOPSACPowerValue
        readings.send(.battery(level: level, isCharging: isCharging))
    }
}
