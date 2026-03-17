import XCTest
@testable import SensorSounds

final class SoundTriggerManagerTests: XCTestCase {
    func testShakeDetection() {
        let detector = ShakeDetector()
        // Still laptop (gravity only ~1g)
        XCTAssertFalse(detector.isShaking(acceleration: Vector3D(x: 0, y: 0, z: -1.0)))
        // Shaking (large deviation from 1g)
        XCTAssertTrue(detector.isShaking(acceleration: Vector3D(x: 3.0, y: 2.0, z: -4.0)))
    }

    func testLidAngleChangeDetection() {
        let detector = LidAngleChangeDetector()
        detector.update(angle: 90)
        detector.update(angle: 91)
        XCTAssertFalse(detector.isMovingSignificantly)
        detector.update(angle: 110)
        XCTAssertTrue(detector.isMovingSignificantly)
    }

    func testDarknessDetection() {
        let detector = DarknessDetector()
        detector.update(lux: 500)
        XCTAssertFalse(detector.isDark)
        detector.update(lux: 2)
        XCTAssertTrue(detector.isDark)
    }

    func testTiltDetection() {
        let detector = TiltDetector()
        // Tilted right
        let right = detector.tiltDirection(acceleration: Vector3D(x: 0.5, y: 0, z: -0.87))
        XCTAssertGreaterThan(right, 0)
        // Tilted left
        let left = detector.tiltDirection(acceleration: Vector3D(x: -0.5, y: 0, z: -0.87))
        XCTAssertLessThan(left, 0)
        // Clamped
        let extreme = detector.tiltDirection(acceleration: Vector3D(x: 5.0, y: 0, z: 0))
        XCTAssertEqual(extreme, 1.0)
    }
}
