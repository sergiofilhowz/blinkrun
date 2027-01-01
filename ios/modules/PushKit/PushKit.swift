@_exported import Foundation

// Calls and the like that come from a server. A simulator gets no token for them, and nobody can send it one.

public struct PKPushType: Hashable, RawRepresentable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let voIP = Self(rawValue: "PKPushTypeVoIP"), complication = Self(rawValue: "PKPushTypeComplication"), fileProvider = Self(rawValue: "PKPushTypeFileProvider") }
open class PKPushCredentials: NSObject, @unchecked Sendable { public let type: PKPushType, token: Data; init(_ t: PKPushType, _ d: Data) { (type, token) = (t, d) } }
open class PKPushPayload: NSObject, @unchecked Sendable { public let type: PKPushType, dictionaryPayload: [AnyHashable: Any]; init(_ t: PKPushType, _ d: [AnyHashable: Any]) { (type, dictionaryPayload) = (t, d) } }
public protocol PKPushRegistryDelegate: NSObjectProtocol {
    func pushRegistry(_ r: PKPushRegistry, didUpdate: PKPushCredentials, for: PKPushType)
    func pushRegistry(_ r: PKPushRegistry, didReceiveIncomingPushWith: PKPushPayload, for: PKPushType, completion: @escaping () -> Void)
    func pushRegistry(_ r: PKPushRegistry, didReceiveIncomingPushWith: PKPushPayload, for: PKPushType)
    func pushRegistry(_ r: PKPushRegistry, didInvalidatePushTokenFor: PKPushType)
}
extension PKPushRegistryDelegate {
    public func pushRegistry(_ r: PKPushRegistry, didReceiveIncomingPushWith p: PKPushPayload, for t: PKPushType, completion f: @escaping () -> Void) { pushRegistry(r, didReceiveIncomingPushWith: p, for: t); f() }
    public func pushRegistry(_ r: PKPushRegistry, didReceiveIncomingPushWith: PKPushPayload, for: PKPushType) {}
    public func pushRegistry(_ r: PKPushRegistry, didInvalidatePushTokenFor: PKPushType) {}
}
open class PKPushRegistry: NSObject, @unchecked Sendable {
    open weak var delegate: (any PKPushRegistryDelegate)?
    open var desiredPushTypes: Set<PKPushType>?
    public init(queue: DispatchQueue?) {}
    open func pushToken(for t: PKPushType) -> Data? { nil }
}
