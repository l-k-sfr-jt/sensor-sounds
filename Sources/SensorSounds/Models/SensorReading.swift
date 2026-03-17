import Foundation

struct Vector3D {
    var x: Double
    var y: Double
    var z: Double

    var magnitude: Double {
        sqrt(x * x + y * y + z * z)
    }

    static let zero = Vector3D(x: 0, y: 0, z: 0)
}

enum SensorReading {
    case acceleration(Vector3D)
    case gyroscope(Vector3D)
    case lidAngle(Double)
    case ambientLight(Double)
    case temperature(String, Double)
    case fanSpeed(Int, Double)
    case battery(level: Double, isCharging: Bool)
    case knock(intensity: Double)
}
