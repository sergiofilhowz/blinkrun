@_exported import Foundation
@_exported import CoreLocation

// How the phone moves. Like a simulator it has nothing that would feel it: every question is answered with no.

public let CMErrorDomain = "CMErrorDomain"
@_foreign public struct CMError: Hashable, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public init(_ r: UInt32) { rawValue = r } }
public let CMErrorNULL = CMError(100), CMErrorDeviceRequiresMovement = CMError(101), CMErrorTrueNorthNotAvailable = CMError(102), CMErrorUnknown = CMError(103), CMErrorMotionActivityNotAvailable = CMError(104), CMErrorMotionActivityNotAuthorized = CMError(105), CMErrorMotionActivityNotEntitled = CMError(106), CMErrorInvalidParameter = CMError(107), CMErrorInvalidAction = CMError(108), CMErrorNotAvailable = CMError(109), CMErrorNotEntitled = CMError(110), CMErrorNotAuthorized = CMError(111), CMErrorNilData = CMError(112), CMErrorSize = CMError(113)
private func error(_ e: CMError) -> NSError { NSError(domain: CMErrorDomain, code: Int(e.rawValue)) }
@_foreign public enum CMAuthorizationStatus: Int, Sendable { case notDetermined, restricted, denied, authorized }
public struct CMAcceleration: Sendable { public var x = 0.0, y = 0.0, z = 0.0; public init() {}; public init(x: Double, y: Double, z: Double) { (self.x, self.y, self.z) = (x, y, z) } }
public struct CMRotationRate: Sendable { public var x = 0.0, y = 0.0, z = 0.0; public init() {}; public init(x: Double, y: Double, z: Double) { (self.x, self.y, self.z) = (x, y, z) } }
public struct CMMagneticField: Sendable { public var x = 0.0, y = 0.0, z = 0.0; public init() {}; public init(x: Double, y: Double, z: Double) { (self.x, self.y, self.z) = (x, y, z) } }
@_foreign public enum CMMagneticFieldCalibrationAccuracy: Int32, Sendable { case uncalibrated = -1, low = 0, medium, high }
public struct CMCalibratedMagneticField: Sendable { public var field = CMMagneticField(), accuracy = CMMagneticFieldCalibrationAccuracy.uncalibrated; public init() {} }
public struct CMQuaternion: Sendable { public var x = 0.0, y = 0.0, z = 0.0, w = 1.0; public init() {}; public init(x: Double, y: Double, z: Double, w: Double) { (self.x, self.y, self.z, self.w) = (x, y, z, w) } }
public struct CMRotationMatrix: Sendable { public var m11 = 1.0, m12 = 0.0, m13 = 0.0, m21 = 0.0, m22 = 1.0, m23 = 0.0, m31 = 0.0, m32 = 0.0, m33 = 1.0; public init() {} }
@_foreign public struct CMAttitudeReferenceFrame: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let xArbitraryZVertical = Self(rawValue: 1), xArbitraryCorrectedZVertical = Self(rawValue: 2), xMagneticNorthZVertical = Self(rawValue: 4), xTrueNorthZVertical = Self(rawValue: 8) }
open class CMLogItem: NSObject, @unchecked Sendable { public let timestamp: TimeInterval = 0; override init() {} }
open class CMAccelerometerData: CMLogItem, @unchecked Sendable { public let acceleration = CMAcceleration() }
open class CMGyroData: CMLogItem, @unchecked Sendable { public let rotationRate = CMRotationRate() }
open class CMMagnetometerData: CMLogItem, @unchecked Sendable { public let magneticField = CMMagneticField() }
open class CMAttitude: NSObject, @unchecked Sendable { public let roll = 0.0, pitch = 0.0, yaw = 0.0, quaternion = CMQuaternion(), rotationMatrix = CMRotationMatrix(); override init() {}; open func multiply(byInverseOf: CMAttitude) {} }
open class CMDeviceMotion: CMLogItem, @unchecked Sendable { @_foreign public enum SensorLocation: Int, Sendable { case `default`, headphoneLeft, headphoneRight }; public let attitude = CMAttitude(), rotationRate = CMRotationRate(), gravity = CMAcceleration(), userAcceleration = CMAcceleration(), magneticField = CMCalibratedMagneticField(), heading = -1.0, sensorLocation = SensorLocation.default }
/// Only a watch has it, but its name is there.
@available(iOS, unavailable) open class CMFallDetectionEvent: NSObject, @unchecked Sendable { @_foreign public enum UserResolution: Int, Sendable { case confirmed, dismissed, rejected, unresponsive } }
public typealias CMAccelerometerHandler = (CMAccelerometerData?, (any Error)?) -> Void
public typealias CMGyroHandler = (CMGyroData?, (any Error)?) -> Void
public typealias CMMagnetometerHandler = (CMMagnetometerData?, (any Error)?) -> Void
public typealias CMDeviceMotionHandler = (CMDeviceMotion?, (any Error)?) -> Void
open class CMMotionManager: NSObject, @unchecked Sendable {
    public override init() { super.init() }
    open var accelerometerUpdateInterval = 0.01, gyroUpdateInterval = 0.01, magnetometerUpdateInterval = 0.025, deviceMotionUpdateInterval = 0.01, showsDeviceMovementDisplay = false
    open var isAccelerometerAvailable: Bool { false }
    open var isGyroAvailable: Bool { false }
    open var isMagnetometerAvailable: Bool { false }
    open var isDeviceMotionAvailable: Bool { false }
    open private(set) var isAccelerometerActive = false, isGyroActive = false, isMagnetometerActive = false, isDeviceMotionActive = false
    open var accelerometerData: CMAccelerometerData? { nil }
    open var gyroData: CMGyroData? { nil }
    open var magnetometerData: CMMagnetometerData? { nil }
    open var deviceMotion: CMDeviceMotion? { nil }
    open class func availableAttitudeReferenceFrames() -> CMAttitudeReferenceFrame { [] }
    open var attitudeReferenceFrame: CMAttitudeReferenceFrame { .xArbitraryZVertical }
    open func startAccelerometerUpdates() {}
    open func startAccelerometerUpdates(to q: OperationQueue, withHandler f: @escaping CMAccelerometerHandler) {}
    open func stopAccelerometerUpdates() {}
    open func startGyroUpdates() {}
    open func startGyroUpdates(to q: OperationQueue, withHandler f: @escaping CMGyroHandler) {}
    open func stopGyroUpdates() {}
    open func startMagnetometerUpdates() {}
    open func startMagnetometerUpdates(to q: OperationQueue, withHandler f: @escaping CMMagnetometerHandler) {}
    open func stopMagnetometerUpdates() {}
    open func startDeviceMotionUpdates() {}
    open func startDeviceMotionUpdates(to q: OperationQueue, withHandler f: @escaping CMDeviceMotionHandler) {}
    open func startDeviceMotionUpdates(using: CMAttitudeReferenceFrame) {}
    open func startDeviceMotionUpdates(using: CMAttitudeReferenceFrame, to q: OperationQueue, withHandler f: @escaping CMDeviceMotionHandler) {}
    open func stopDeviceMotionUpdates() {}
}
open class CMHeadphoneMotionManager: NSObject, @unchecked Sendable { public override init() { super.init() }; open var isDeviceMotionAvailable: Bool { false }; open var isDeviceMotionActive: Bool { false }; open var deviceMotion: CMDeviceMotion? { nil }; open class func authorizationStatus() -> CMAuthorizationStatus { .notDetermined }; open func startDeviceMotionUpdates() {}; open func startDeviceMotionUpdates(to q: OperationQueue, withHandler f: @escaping CMDeviceMotionHandler) {}; open func stopDeviceMotionUpdates() {} }

// MARK: Steps, floors and what somebody is doing

open class CMPedometerData: NSObject, @unchecked Sendable { public let startDate = Date(), endDate = Date(), numberOfSteps = NSNumber(value: 0), distance: NSNumber? = nil, floorsAscended: NSNumber? = nil, floorsDescended: NSNumber? = nil, currentPace: NSNumber? = nil, currentCadence: NSNumber? = nil, averageActivePace: NSNumber? = nil; override init() {} }
@_foreign public enum CMPedometerEventType: Int, Sendable { case pause, resume }
open class CMPedometerEvent: NSObject, @unchecked Sendable { public let date = Date(), type = CMPedometerEventType.pause; override init() {} }
public typealias CMPedometerHandler = (CMPedometerData?, (any Error)?) -> Void
open class CMPedometer: NSObject, @unchecked Sendable {
    public override init() { super.init() }
    open class func isStepCountingAvailable() -> Bool { false }
    open class func isDistanceAvailable() -> Bool { false }
    open class func isFloorCountingAvailable() -> Bool { false }
    open class func isPaceAvailable() -> Bool { false }
    open class func isCadenceAvailable() -> Bool { false }
    open class func isPedometerEventTrackingAvailable() -> Bool { false }
    open class func authorizationStatus() -> CMAuthorizationStatus { .notDetermined }
    private func no(_ f: @escaping CMPedometerHandler) { DispatchQueue.global().async { f(nil, error(CMErrorNotAvailable)) } }
    open func queryPedometerData(from: Date, to: Date, withHandler f: @escaping CMPedometerHandler) { no(f) }
    open func startUpdates(from: Date, withHandler f: @escaping CMPedometerHandler) { no(f) }
    open func stopUpdates() {}
    open func startEventUpdates(handler f: @escaping (CMPedometerEvent?, (any Error)?) -> Void) { DispatchQueue.global().async { f(nil, error(CMErrorNotAvailable)) } }
    open func stopEventUpdates() {}
}
@_foreign public enum CMMotionActivityConfidence: Int, Sendable { case low, medium, high }
open class CMMotionActivity: CMLogItem, @unchecked Sendable { public let confidence = CMMotionActivityConfidence.low, startDate = Date(), unknown = true, stationary = false, walking = false, running = false, automotive = false, cycling = false }
open class CMMotionActivityManager: NSObject, @unchecked Sendable {
    public override init() { super.init() }
    open class func isActivityAvailable() -> Bool { false }
    open class func authorizationStatus() -> CMAuthorizationStatus { .notDetermined }
    open func queryActivityStarting(from: Date, to: Date, to q: OperationQueue, withHandler f: @escaping ([CMMotionActivity]?, (any Error)?) -> Void) { q.addOperation { f(nil, error(CMErrorMotionActivityNotAvailable)) } }
    open func startActivityUpdates(to q: OperationQueue, withHandler f: @escaping (CMMotionActivity?) -> Void) {}
    open func stopActivityUpdates() {}
}
open class CMAltitudeData: CMLogItem, @unchecked Sendable { public let relativeAltitude = NSNumber(value: 0), pressure = NSNumber(value: 0) }
open class CMAbsoluteAltitudeData: CMLogItem, @unchecked Sendable { public let altitude = 0.0, accuracy = 0.0, precision = 0.0 }
open class CMAltimeter: NSObject, @unchecked Sendable {
    public override init() { super.init() }
    open class func isRelativeAltitudeAvailable() -> Bool { false }
    open class func isAbsoluteAltitudeAvailable() -> Bool { false }
    open class func authorizationStatus() -> CMAuthorizationStatus { .notDetermined }
    open func startRelativeAltitudeUpdates(to q: OperationQueue, withHandler f: @escaping (CMAltitudeData?, (any Error)?) -> Void) { q.addOperation { f(nil, error(CMErrorNotAvailable)) } }
    open func stopRelativeAltitudeUpdates() {}
    open func startAbsoluteAltitudeUpdates(to q: OperationQueue, withHandler f: @escaping (CMAbsoluteAltitudeData?, (any Error)?) -> Void) { q.addOperation { f(nil, error(CMErrorNotAvailable)) } }
    open func stopAbsoluteAltitudeUpdates() {}
}
open class CMSensorRecorder: NSObject, @unchecked Sendable { public override init() { super.init() }; open class func isAccelerometerRecordingAvailable() -> Bool { false }; open class func authorizationStatus() -> CMAuthorizationStatus { .notDetermined } }
