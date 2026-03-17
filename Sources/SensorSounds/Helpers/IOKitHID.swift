import IOKit
import IOKit.hid
import Foundation

struct HIDSensorMatch {
    let usagePage: Int
    let usage: Int
}

enum HIDConstants {
    static let accelerometer = HIDSensorMatch(usagePage: 0xFF00, usage: 3)
    static let gyroscope = HIDSensorMatch(usagePage: 0xFF00, usage: 9)
    static let ambientLight = HIDSensorMatch(usagePage: 0xFF00, usage: 4)
    static let lidAngle = HIDSensorMatch(usagePage: 0x0020, usage: 138)
}

func matchHIDDevice(_ match: HIDSensorMatch) -> IOHIDDevice? {
    let matching: [String: Any] = [
        kIOHIDPrimaryUsagePageKey as String: match.usagePage,
        kIOHIDPrimaryUsageKey as String: match.usage,
    ]

    let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
    IOHIDManagerSetDeviceMatching(manager, matching as CFDictionary)
    IOHIDManagerScheduleWithRunLoop(manager, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)
    IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone))

    guard let devices = IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice>,
          let device = devices.first else {
        return nil
    }
    return device
}

func wakeHIDSensors() {
    let matching = IOServiceMatching("AppleSPUHIDDriver")
    var iterator: io_iterator_t = 0
    guard IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator) == KERN_SUCCESS else { return }

    var service = IOIteratorNext(iterator)
    while service != 0 {
        IORegistryEntrySetCFProperty(service, "SensorPropertyReportingState" as CFString, 1 as CFNumber)
        IORegistryEntrySetCFProperty(service, "SensorPropertyPowerState" as CFString, 1 as CFNumber)
        IORegistryEntrySetCFProperty(service, "ReportInterval" as CFString, 10000 as CFNumber)
        IOObjectRelease(service)
        service = IOIteratorNext(iterator)
    }
    IOObjectRelease(iterator)
}

func readInt32LE(_ ptr: UnsafeMutablePointer<UInt8>, offset: Int) -> Int32 {
    var value: Int32 = 0
    memcpy(&value, ptr.advanced(by: offset), 4)
    return Int32(littleEndian: value)
}
