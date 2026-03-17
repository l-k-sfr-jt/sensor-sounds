import Combine

protocol Sensor: AnyObject {
    var readings: PassthroughSubject<SensorReading, Never> { get }
    func start()
    func stop()
}
