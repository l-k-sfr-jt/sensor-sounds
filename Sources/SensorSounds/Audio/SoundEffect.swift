import Foundation

enum SoundEffect: String, CaseIterable, Identifiable {
    case doorCreak = "door_creak"
    case waterSlosh = "water_slosh"
    case ironKnock = "iron_knock"
    case helicopter = "helicopter"
    case heartbeatFlat = "heartbeat_flat"
    case powerUp = "power_up"
    case ghostWooo = "ghost_wooo"
    case marbleRoll = "marble_roll"
    case sizzle = "sizzle"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .doorCreak: "Creaky Door"
        case .waterSlosh: "Water Sloshing"
        case .ironKnock: "Iron Door Knock"
        case .helicopter: "Helicopter"
        case .heartbeatFlat: "Flatline"
        case .powerUp: "Power Up"
        case .ghostWooo: "Ghost"
        case .marbleRoll: "Rolling Marble"
        case .sizzle: "Sizzle"
        }
    }

    var icon: String {
        switch self {
        case .doorCreak: "door.left.hand.open"
        case .waterSlosh: "drop.fill"
        case .ironKnock: "hand.tap.fill"
        case .helicopter: "fan.fill"
        case .heartbeatFlat: "heart.slash.fill"
        case .powerUp: "bolt.fill"
        case .ghostWooo: "moon.fill"
        case .marbleRoll: "circle.fill"
        case .sizzle: "flame.fill"
        }
    }

    var triggerDescription: String {
        switch self {
        case .doorCreak: "Lid angle changes"
        case .waterSlosh: "Shake the laptop"
        case .ironKnock: "Knock near trackpad"
        case .helicopter: "Fan speed increases"
        case .heartbeatFlat: "Battery below 20%"
        case .powerUp: "Charger plugged in"
        case .ghostWooo: "Light sensor covered"
        case .marbleRoll: "Tilt left/right"
        case .sizzle: "CPU overheating"
        }
    }
}
