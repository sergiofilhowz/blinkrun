// Talking to another process through an interface, which an app on a phone does with its own extensions alone. There is no other process here.

@_foreign public protocol NSXPCProxyCreating {
    func remoteObjectProxy() -> Any
    func remoteObjectProxyWithErrorHandler(_ f: @escaping @Sendable (any Error) -> Void) -> Any
    func synchronousRemoteObjectProxyWithErrorHandler(_ f: @escaping (any Error) -> Void) -> Any
}
extension NSXPCProxyCreating { public func remoteObjectProxy() -> Any { unready("an object in another process (NSXPCProxyCreating)") } }
/// What one may ask the other of
open class NSXPCInterface: NSObject, @unchecked Sendable {
    private var inner: [String: NSXPCInterface] = [:], kinds: [String: Set<AnyHashable>] = [:]
    override init() {}
    private func place(_ s: Selector, _ n: Int, _ reply: Bool) -> String { "\(s) \(n) \(reply)" }
    open func setClasses(_ all: Set<AnyHashable>, for s: Selector, argumentIndex n: Int, ofReply reply: Bool) { kinds[place(s, n, reply)] = all }
    open func classes(for s: Selector, argumentIndex n: Int, ofReply reply: Bool) -> Set<AnyHashable> { kinds[place(s, n, reply)] ?? [] }
    open func setInterface(_ i: NSXPCInterface, for s: Selector, argumentIndex n: Int, ofReply reply: Bool) { inner[place(s, n, reply)] = i }
    open func forSelector(_ s: Selector, argumentIndex n: Int, ofReply reply: Bool) -> NSXPCInterface? { inner[place(s, n, reply)] }
}
open class NSXPCListenerEndpoint: NSObject, NSSecureCoding, @unchecked Sendable {
    override init() {}
    public required init?(coder: NSCoder) { nil }
    open class var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { unready("NSXPCListenerEndpoint.encode(with:)") as Void }
}
open class NSXPCConnection: NSObject, NSXPCProxyCreating, @unchecked Sendable {
    public struct Options: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let privileged = Self(rawValue: 1 << 12) }
    public init(listenerEndpoint: NSXPCListenerEndpoint) { endpoint = listenerEndpoint }
    open class func current() -> NSXPCConnection? { nil }
    open var serviceName: String? { nil }
    public let endpoint: NSXPCListenerEndpoint
    open var exportedInterface: NSXPCInterface?, exportedObject: Any?, remoteObjectInterface: NSXPCInterface?
    open var interruptionHandler: (() -> Void)?, invalidationHandler: (() -> Void)?
    open var userInfo: Any?
    open var remoteObjectProxy: Any { unready("an object in another process (NSXPCConnection)") }
    open func remoteObjectProxyWithErrorHandler(_ f: @escaping (any Error) -> Void) -> Any { remoteObjectProxy }
    open func synchronousRemoteObjectProxyWithErrorHandler(_ f: @escaping (any Error) -> Void) -> Any { remoteObjectProxy }
    open func activate() { resume() }
    open func resume() { unready("NSXPCConnection.resume()") as Void }
    open func suspend() { unready("NSXPCConnection.suspend()") as Void }
    open func invalidate() { let f = invalidationHandler; (interruptionHandler, invalidationHandler) = (nil, nil); f?() }
    open func scheduleSendBarrierBlock(_ f: @escaping () -> Void) { unready("NSXPCConnection.scheduleSendBarrierBlock") as Void }
    open var processIdentifier: Int32 { ProcessInfo.processInfo.processIdentifier }
    open var auditSessionIdentifier: Int32 { unready("NSXPCConnection.auditSessionIdentifier") }
    open var effectiveUserIdentifier: UInt32 { unready("NSXPCConnection.effectiveUserIdentifier") }
    open var effectiveGroupIdentifier: UInt32 { unready("NSXPCConnection.effectiveGroupIdentifier") }
}
@_foreign public protocol NSXPCListenerDelegate: NSObjectProtocol { func listener(_ l: NSXPCListener, shouldAcceptNewConnection c: NSXPCConnection) -> Bool }
extension NSXPCListenerDelegate { public func listener(_ l: NSXPCListener, shouldAcceptNewConnection c: NSXPCConnection) -> Bool { false } }
/// Waits for others to ask for a connection: nobody does.
open class NSXPCListener: NSObject, @unchecked Sendable {
    open weak var delegate: (any NSXPCListenerDelegate)?
    public let endpoint = NSXPCListenerEndpoint()
    open class func service() -> NSXPCListener { NSXPCListener() }
    open class func anonymous() -> NSXPCListener { NSXPCListener() }
    open func activate() {}
    open func resume() {}
    open func suspend() {}
    open func invalidate() {}
}
open class NSXPCCoder: NSCoder {
    open var userInfo: (any NSObjectProtocol)?
    open var connection: NSXPCConnection? { nil }
    open func encodeXPCObject(_ o: AnyObject, forKey k: String) { unready("NSXPCCoder.encodeXPCObject") as Void }
}
