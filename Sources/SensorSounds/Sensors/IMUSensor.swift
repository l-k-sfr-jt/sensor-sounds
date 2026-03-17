import IOKit
import IOKit.hid
import Combine
import Foundation

class IMUSensor: Sensor {
    let readings = PassthroughSubject<SensorReading, Never>()

    private var accelDevice: IOHIDDevice?
    private var gyroDevice: IOHIDDevice?
    private var accelReport = [UInt8](repeating: 0, count: 64)
    private var gyroReport = [UInt8](repeating: 0, count: 64)
    private var sampleCounter = 0
    private let decimation = 8

    func start() {
        wakeHIDSensors()

        accelDevice = matchHIDDevice(HIDConstants.accelerometer)
        gyroDevice = matchHIDDevice(HIDConstants.gyroscope)

        if let device = accelDevice {
            let context = Unmanaged.passUnretained(self).toOpaque()
            IOHIDDeviceRegisterInputReportCallback(
                device, &accelReport, accelReport.count,
                { context, result, sender, type, reportID, report, reportLength in
                    guard let ctx = context else { return }
                    let sensor = Unmanaged<IMUSensor>.fromOpaque(ctx).takeUnretainedValue()
                    sensor.handleAccelReport(report, length: reportLength)
                },
                context
            )
            IOHIDDeviceScheduleWithRunLoop(device, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)
        }

        if let device = gyroDevice {
            let context = Unmanaged.passUnretained(self).toOpaque()
            IOHIDDeviceRegisterInputReportCallback(
                device, &gyroReport, gyroReport.count,
                { context, result, sender, type, reportID, report, reportLength in
                    guard let ctx = context else { return }
                    let sensor = Unmanaged<IMUSensor>.fromOpaque(ctx).takeUnretainedValue()
                    sensor.handleGyroReport(report, length: reportLength)
                },
                context
            )
            IOHIDDeviceScheduleWithRunLoop(device, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)
        }
    }

    func stop() {
        if let device = accelDevice {
            IOHIDDeviceUnscheduleFromRunLoop(device, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)
        }
        if let device = gyroDevice {
            IOHIDDeviceUnscheduleFromRunLoop(device, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)
        }
    }

    private func handleAccelReport(_ report: UnsafeMutablePointer<UInt8>, length: CFIndex) {
        sampleCounter += 1
        guard sampleCounter % decimation == 0, length >= 18 else { return }

        let x = readInt32LE(report, offset: 6)
        let y = readInt32LE(report, offset: 10)
        let z = readInt32LE(report, offset: 14)

        let scale = 1.0 / 16384.0
        let vec = Vector3D(x: Double(x) * scale, y: Double(y) * scale, z: Double(z) * scale)
        readings.send(.acceleration(vec))
    }

    private func handleGyroReport(_ report: UnsafeMutablePointer<UInt8>, length: CFIndex) {
        guard length >= 18 else { return }

        let x = readInt32LE(report, offset: 6)
        let y = readInt32LE(report, offset: 10)
        let z = readInt32LE(report, offset: 14)

        let scale = 1.0 / 131.0
        let vec = Vector3D(x: Double(x) * scale, y: Double(y) * scale, z: Double(z) * scale)
        readings.send(.gyroscope(vec))
    }
}
