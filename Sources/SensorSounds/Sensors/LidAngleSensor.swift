import IOKit
import IOKit.hid
import Combine
import Foundation

class LidAngleSensor: Sensor {
    let readings = PassthroughSubject<SensorReading, Never>()
    private var device: IOHIDDevice?
    private var report = [UInt8](repeating: 0, count: 16)

    func start() {
        wakeHIDSensors()
        device = matchHIDDevice(HIDConstants.lidAngle)
        guard let device else { return }

        let context = Unmanaged.passUnretained(self).toOpaque()
        IOHIDDeviceRegisterInputReportCallback(
            device, &report, report.count,
            { context, result, sender, type, reportID, report, reportLength in
                guard let ctx = context else { return }
                let sensor = Unmanaged<LidAngleSensor>.fromOpaque(ctx).takeUnretainedValue()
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
        guard length >= 3, report[0] == 1 else { return }
        var raw: UInt16 = 0
        memcpy(&raw, report.advanced(by: 1), 2)
        let angle = Double(UInt16(littleEndian: raw) & 0x1FF)
        readings.send(.lidAngle(angle))
    }
}
