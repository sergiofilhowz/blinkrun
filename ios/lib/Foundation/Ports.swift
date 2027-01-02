// Ports, which an app adds to a loop to keep it going: no message ever comes through one here.

@_foreign public protocol PortDelegate: NSObjectProtocol {}
@_foreign public protocol NSMachPortDelegate: PortDelegate { func handleMachMessage(_ m: UnsafeMutableRawPointer) }
extension NSMachPortDelegate { public func handleMachMessage(_ m: UnsafeMutableRawPointer) {} }

open class Port: NSObject, NSCopying, NSCoding, @unchecked Sendable {
    public required init?(coder c: NSCoder) { unready("a port from an archive") }
    open func encode(with c: NSCoder) { unready("a port in an archive") as Void }
    public static let didBecomeInvalidNotification = NSNotification.Name("NSPortDidBecomeInvalidNotification")
    private weak var listener: (any PortDelegate)?
    open private(set) var isValid = true
    public override init() {}
    public func copy(with zone: NSZone? = nil) -> Any { self }
    open func invalidate() { if isValid { isValid = false; NotificationCenter.default.post(name: Port.didBecomeInvalidNotification, object: self) } }
    open func setDelegate(_ d: (any PortDelegate)?) { listener = d }
    open func delegate() -> (any PortDelegate)? { listener }
    open func schedule(in loop: RunLoop, forMode m: RunLoop.Mode) { loop.add(self, forMode: m) }
    open func remove(from loop: RunLoop, forMode m: RunLoop.Mode) { loop.remove(self, forMode: m) }
    open var reservedSpaceLength: Int { 0 }
    open func send(before d: Date, components: NSMutableArray?, from p: Port?, reserved n: Int) -> Bool { send(before: d, msgid: 0, components: components, from: p, reserved: n) }
    open func send(before d: Date, msgid: Int, components: NSMutableArray?, from p: Port?, reserved n: Int) -> Bool { unready("a message through a port (Port.send)") }
}
open class MessagePort: Port, @unchecked Sendable {}
open class NSMachPort: Port, @unchecked Sendable {
    public struct Options: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let deallocateSendRight = Self(rawValue: 1), deallocateReceiveRight = Self(rawValue: 2) }
    /// The kernel's own number for it, of which there is no kernel here
    open private(set) var machPort: UInt32 = 0
    open class func port(withMachPort n: UInt32) -> Port { NSMachPort(machPort: n) }
    open class func port(withMachPort n: UInt32, options: Options = []) -> Port { NSMachPort(machPort: n) }
    public required init?(coder c: NSCoder) { unready("a port from an archive") }
    public override init() { super.init() }
    public convenience init(machPort n: UInt32) { self.init(); machPort = n }
    public convenience init(machPort n: UInt32, options: Options = []) { self.init(machPort: n) }
    open func setDelegate(_ d: (any NSMachPortDelegate)?) { super.setDelegate(d) }
    open func delegate() -> (any NSMachPortDelegate)? { super.delegate() as? any NSMachPortDelegate }
}
