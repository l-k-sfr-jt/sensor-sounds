import IOKit
import IOKit.hid
import Combine
import Foundation

class AmbientLightSensor: Sensor {
    let readings = PassthroughSubject<SensorReading, Never>()
    private var device: IOHIDDevice?
    private var report = [UInt8](repeating: 0, count: 128)
    private var sampleCounter = 0

    func start() {
        wakeHIDSensors()
        device = matchHIDDevice(HIDConstants.ambientLight)
        guard let device else { return }

        let context = Unmanaged.passUnretained(self).toOpaque()
        IOHIDDeviceRegisterInputReportCallback(
            device, &report, report.count,
            { context, result, sender, type, reportID, report, reportLength in
                guard let ctx = context else { return }
                let sensor = Unmanaged<AmbientLightSensor>.fromOpaque(ctx).takeUnretainedValue()
                sensor.handleReport(report, length: reportLength)
            },
            context
        )
        IOHIDDeviceScheduleWithRunLoop(device, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)
    }

    func stop() {
        if let device {
            IOHIDDeviceUnscheduleFromRunLoop(device, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)
        }
    }

    private func handleReport(_ report: UnsafeMutablePointer<UInt8>, length: CFIndex) {
        sampleCounter += 1
        guard sampleCounter % 50 == 0, length >= 6 else { return }
        var lux: Float32 = 0
        memcpy(&lux, report.advanced(by: 2), 4)
        readings.send(.ambientLight(Double(lux)))
    }
}
