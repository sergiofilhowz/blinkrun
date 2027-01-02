@_exported import Foundation
@_exported import simd

// How far another device is, and where. No chip measures it here: a session that is run ends with an error.

public let NIErrorDomain = "com.apple.NearbyInteraction"
public struct NIError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { NIErrorDomain }
    @_foreign("NIErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = NIError; case unsupportedPlatform = -5889, invalidConfiguration = -5888, sessionFailed = -5887, resourceUsageTimeout = -5886, activeSessionsLimitExceeded = -5885, userDidNotAllow = -5884, invalidARConfiguration = -5883, accessoryPeerDeviceUnavailable = -5882, incompatiblePeerDevice = -5881, activeExtendedDistanceSessionsLimitExceeded = -5880 }
}
open class NIDiscoveryToken: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    private let own: Data
    init(_ d: Data) { own = d }
    open func copy(with z: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { c.encode(own, forKey: "own") }
    public required init?(coder c: NSCoder) { guard let d = c.decodeObject(forKey: "own") as? Data else { return nil }; own = d }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NIDiscoveryToken)?.own == own }
    open override var hash: Int { own.hashValue }
}
open class NIConfiguration: NSObject, NSCopying, @unchecked Sendable { override init() {}; open func copy(with z: NSZone? = nil) -> Any { self } }
open class NINearbyPeerConfiguration: NIConfiguration, @unchecked Sendable { public let peerDiscoveryToken: NIDiscoveryToken; open var isCameraAssistanceEnabled = false, isExtendedDistanceMeasurementEnabled = false; public init(peerToken t: NIDiscoveryToken) { peerDiscoveryToken = t; super.init() } }
open class NINearbyAccessoryConfiguration: NIConfiguration, @unchecked Sendable {
    open var isCameraAssistanceEnabled = false
    public let accessoryDiscoveryToken: NIDiscoveryToken
    public init(data d: Data) throws { guard d.count > 8 else { throw NIError(.invalidConfiguration) }; accessoryDiscoveryToken = NIDiscoveryToken(d); super.init() }
}
@_foreign public enum NINearbyObjectVerticalDirectionEstimate: Int, Sendable { case unknown, same, above, below, aboveOrBelow }
open class NINearbyObject: NSObject, NSCopying, @unchecked Sendable {
    public typealias VerticalDirectionEstimate = NINearbyObjectVerticalDirectionEstimate
    public let discoveryToken: NIDiscoveryToken
    open var distance: Float? { nil }
    open var direction: simd_float3? { nil }
    open var horizontalAngle: Float? { nil }
    open var verticalDirectionEstimate: VerticalDirectionEstimate { .unknown }
    init(_ t: NIDiscoveryToken) { discoveryToken = t }
    open func copy(with z: NSZone? = nil) -> Any { self }
    @_foreign("NINearbyObjectRemovalReason") public enum RemovalReason: Int, Sendable { case timeout, peerEnded }
}
open class NIAlgorithmConvergence: NSObject, @unchecked Sendable { override init() {} }
public protocol NIDeviceCapability { var supportsPreciseDistanceMeasurement: Bool { get }; var supportsDirectionMeasurement: Bool { get }; var supportsCameraAssistance: Bool { get }; var supportsExtendedDistanceMeasurement: Bool { get } }
private struct Nothing: NIDeviceCapability { var supportsPreciseDistanceMeasurement: Bool { false }; var supportsDirectionMeasurement: Bool { false }; var supportsCameraAssistance: Bool { false }; var supportsExtendedDistanceMeasurement: Bool { false } }
public protocol NISessionDelegate: NSObjectProtocol {
    func session(_ s: NISession, didUpdate: [NINearbyObject])
    func session(_ s: NISession, didRemove: [NINearbyObject], reason: NINearbyObject.RemovalReason)
    func sessionWasSuspended(_ s: NISession)
    func sessionSuspensionEnded(_ s: NISession)
    func session(_ s: NISession, didInvalidateWith: any Error)
    func session(_ s: NISession, didGenerateShareableConfigurationData: Data, for: NINearbyObject)
    func session(_ s: NISession, didUpdateAlgorithmConvergence: NIAlgorithmConvergence, for: NINearbyObject?)
    func sessionDidStartRunning(_ s: NISession)
}
extension NISessionDelegate {
    public func session(_ s: NISession, didUpdate: [NINearbyObject]) {}
    public func session(_ s: NISession, didRemove: [NINearbyObject], reason: NINearbyObject.RemovalReason) {}
    public func sessionWasSuspended(_ s: NISession) {}
    public func sessionSuspensionEnded(_ s: NISession) {}
    public func session(_ s: NISession, didInvalidateWith: any Error) {}
    public func session(_ s: NISession, didGenerateShareableConfigurationData: Data, for: NINearbyObject) {}
    public func session(_ s: NISession, didUpdateAlgorithmConvergence: NIAlgorithmConvergence, for: NINearbyObject?) {}
    public func sessionDidStartRunning(_ s: NISession) {}
}
open class NISession: NSObject, @unchecked Sendable {
    public override init() {}
    @available(iOS, deprecated: 16.0) open class var isSupported: Bool { false }
    open class var deviceCapabilities: any NIDeviceCapability { Nothing() }
    open weak var delegate: (any NISessionDelegate)?
    open var delegateQueue: DispatchQueue?
    open private(set) var configuration: NIConfiguration?
    open var discoveryToken: NIDiscoveryToken? { nil }
    open func run(_ c: NIConfiguration) { configuration = c; (delegateQueue ?? .main).async { self.delegate?.session(self, didInvalidateWith: NIError(.unsupportedPlatform)) } }
    open func pause() {}
    open func invalidate() { configuration = nil }
}
