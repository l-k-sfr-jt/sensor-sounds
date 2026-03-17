import Combine
import Foundation

@MainActor
class SensorManager: ObservableObject {
    @Published var latestAcceleration: Vector3D = .zero
    @Published var latestLidAngle: Double = 0
    @Published var latestAmbientLight: Double = 0
    @Published var batteryLevel: Double = 100
    @Published var isCharging: Bool = false
    @Published var latestKnockIntensity: Double = 0

    let sensorEvents = PassthroughSubject<SensorReading, Never>()

    private let imu = IMUSensor()
    private let lid = LidAngleSensor()
    private let als = AmbientLightSensor()
    private let battery = BatterySensor()
    private let knock = KnockDetector()
    private var cancellables = Set<AnyCancellable>()
    private var sensorThread: Thread?

    func startAll() {
        let sensors: [Sensor] = [imu, lid, als, battery, knock]

        for sensor in sensors {
            sensor.readings
                .receive(on: DispatchQueue.main)
                .sink { [weak self] reading in
                    self?.handleReading(reading)
                    self?.sensorEvents.send(reading)
                }
                .store(in: &cancellables)
        }

        // HID sensors need their own run loop thread
        sensorThread = Thread {
            for sensor in sensors {
                sensor.start()
            }
            RunLoop.current.add(Port(), forMode: .default)
            RunLoop.current.run()
        }
        sensorThread?.name = "SensorSounds.SensorThread"
        sensorThread?.qualityOfService = .userInitiated
        sensorThread?.start()
    }

    func stopAll() {
        imu.stop()
        lid.stop()
        als.stop()
        battery.stop()
        knock.stop()
        sensorThread?.cancel()
        cancellables.removeAll()
    }

    private func handleReading(_ reading: SensorReading) {
        switch reading {
        case .acceleration(let v): latestAcceleration = v
        case .lidAngle(let a): latestLidAngle = a
        case .ambientLight(let l): latestAmbientLight = l
        case .battery(let level, let charging):
            batteryLevel = level
            isCharging = charging
        case .knock(let i): latestKnockIntensity = i
        default: break
        }
    }
}
