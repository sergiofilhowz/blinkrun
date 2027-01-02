@_exported import Foundation

// Notes that instruments send each other. No instrument is connected; what an app opens itself (sources, destinations, ports) works inside of the app.

public typealias MIDIObjectRef = UInt32
public typealias MIDIClientRef = MIDIObjectRef
public typealias MIDIPortRef = MIDIObjectRef
public typealias MIDIDeviceRef = MIDIObjectRef
public typealias MIDIEntityRef = MIDIObjectRef
public typealias MIDIEndpointRef = MIDIObjectRef
public typealias MIDITimeStamp = UInt64
public typealias MIDIUniqueID = Int32
public typealias ItemCount = Int
public let kMIDIInvalidClient: OSStatus = -10830, kMIDIInvalidPort: OSStatus = -10831, kMIDIWrongEndpointType: OSStatus = -10832, kMIDINoConnection: OSStatus = -10833, kMIDIUnknownEndpoint: OSStatus = -10834, kMIDIUnknownProperty: OSStatus = -10835, kMIDIWrongPropertyType: OSStatus = -10836, kMIDINoCurrentSetup: OSStatus = -10837, kMIDIMessageSendErr: OSStatus = -10838, kMIDIServerStartErr: OSStatus = -10839, kMIDISetupFormatErr: OSStatus = -10840, kMIDIWrongThread: OSStatus = -10841, kMIDIObjectNotFound: OSStatus = -10842, kMIDIIDNotUnique: OSStatus = -10843, kMIDINotPermitted: OSStatus = -10844
public let kMIDIPropertyName = "name" as CFString, kMIDIPropertyManufacturer = "manufacturer" as CFString, kMIDIPropertyModel = "model" as CFString, kMIDIPropertyUniqueID = "uniqueID" as CFString, kMIDIPropertyDeviceID = "deviceID" as CFString, kMIDIPropertyDisplayName = "displayName" as CFString, kMIDIPropertyOffline = "offline" as CFString, kMIDIPropertyPrivate = "private" as CFString
@_foreign public enum MIDINotificationMessageID: Int32, Sendable { case msgSetupChanged = 1, msgObjectAdded, msgObjectRemoved, msgPropertyChanged, msgThruConnectionsChanged, msgSerialPortOwnerChanged, msgIOError }
@_foreign public struct MIDINotification: Sendable { public var messageID: MIDINotificationMessageID, messageSize: UInt32 }
/// In C its time stands at a multiple of four only, and it ends with two bytes of nothing
@_foreign public struct MIDIPacket: Sendable {
    private var low: UInt32 = 0, high: UInt32 = 0
    public var timeStamp: MIDITimeStamp { get { UInt64(high) << 32 | UInt64(low) } set { (low, high) = (UInt32(truncatingIfNeeded: newValue), UInt32(truncatingIfNeeded: newValue >> 32)) } }
    public var length: UInt16 = 0
    public var data: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    private var rest: UInt16 = 0
    public init() {}
    public init(timeStamp t: MIDITimeStamp, length l: UInt16, data d: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8)) { (length, data) = (l, d); timeStamp = t }
}
@_foreign public struct MIDIPacketList { public var numPackets: UInt32 = 0, packet = MIDIPacket(); public init() {}; public init(numPackets n: UInt32, packet p: MIDIPacket) { (numPackets, packet) = (n, p) } }
public typealias MIDINotifyBlock = (UnsafePointer<MIDINotification>) -> Void
public typealias MIDIReadBlock = (UnsafePointer<MIDIPacketList>, UnsafeMutableRawPointer?) -> Void

private final class Thing { let kind: Character; var words: [String: Any], read: MIDIReadBlock?, to: [MIDIObjectRef] = []; init(_ k: Character, _ n: String, _ f: MIDIReadBlock? = nil) { (kind, words, read) = (k, ["name": n, "displayName": n, "uniqueID": Int32.random(in: 1...Int32.max)], f) } }
nonisolated(unsafe) private var all: [MIDIObjectRef: Thing] = [:], last: MIDIObjectRef = 0
private let lock = NSRecursiveLock()
private func add(_ t: Thing, _ out: UnsafeMutablePointer<MIDIObjectRef>) -> OSStatus { lock.withLock { last += 1; all[last] = t; out.pointee = last }; return 0 }
private func are(_ k: Character) -> [MIDIObjectRef] { lock.withLock { all.filter { $0.value.kind == k }.keys.sorted() } }
public func MIDIClientCreateWithBlock(_ n: CFString, _ o: UnsafeMutablePointer<MIDIClientRef>, _ f: MIDINotifyBlock?) -> OSStatus { add(Thing("c", n as String), o) }
public func MIDIClientCreate(_ n: CFString, _ f: (@convention(c) (UnsafePointer<MIDINotification>, UnsafeMutableRawPointer?) -> Void)?, _ r: UnsafeMutableRawPointer?, _ o: UnsafeMutablePointer<MIDIClientRef>) -> OSStatus { add(Thing("c", n as String), o) }
public func MIDIClientDispose(_ c: MIDIClientRef) -> OSStatus { lock.withLock { all.removeValue(forKey: c) } == nil ? kMIDIInvalidClient : 0 }
public func MIDIInputPortCreateWithBlock(_ c: MIDIClientRef, _ n: CFString, _ o: UnsafeMutablePointer<MIDIPortRef>, _ f: @escaping MIDIReadBlock) -> OSStatus { all[c] == nil ? kMIDIInvalidClient : add(Thing("i", n as String, f), o) }
public func MIDIOutputPortCreate(_ c: MIDIClientRef, _ n: CFString, _ o: UnsafeMutablePointer<MIDIPortRef>) -> OSStatus { all[c] == nil ? kMIDIInvalidClient : add(Thing("o", n as String), o) }
public func MIDIPortDispose(_ p: MIDIPortRef) -> OSStatus { lock.withLock { all.removeValue(forKey: p) } == nil ? kMIDIInvalidPort : 0 }
public func MIDIPortConnectSource(_ p: MIDIPortRef, _ s: MIDIEndpointRef, _ r: UnsafeMutableRawPointer?) -> OSStatus { guard let t = all[p], t.kind == "i" else { return kMIDIInvalidPort }; guard all[s]?.kind == "s" else { return kMIDIUnknownEndpoint }; t.to.append(s); return 0 }
public func MIDIPortDisconnectSource(_ p: MIDIPortRef, _ s: MIDIEndpointRef) -> OSStatus { guard let t = all[p] else { return kMIDIInvalidPort }; guard let i = t.to.firstIndex(of: s) else { return kMIDINoConnection }; t.to.remove(at: i); return 0 }
public func MIDISourceCreate(_ c: MIDIClientRef, _ n: CFString, _ o: UnsafeMutablePointer<MIDIEndpointRef>) -> OSStatus { all[c] == nil ? kMIDIInvalidClient : add(Thing("s", n as String), o) }
public func MIDIDestinationCreateWithBlock(_ c: MIDIClientRef, _ n: CFString, _ o: UnsafeMutablePointer<MIDIEndpointRef>, _ f: @escaping MIDIReadBlock) -> OSStatus { all[c] == nil ? kMIDIInvalidClient : add(Thing("d", n as String, f), o) }
public func MIDIEndpointDispose(_ e: MIDIEndpointRef) -> OSStatus { lock.withLock { all.removeValue(forKey: e) } == nil ? kMIDIUnknownEndpoint : 0 }
public func MIDIGetNumberOfDevices() -> Int { 0 }
public func MIDIGetNumberOfExternalDevices() -> Int { 0 }
public func MIDIGetDevice(_ i: Int) -> MIDIDeviceRef { 0 }
public func MIDIGetNumberOfSources() -> Int { are("s").count }
public func MIDIGetSource(_ i: Int) -> MIDIEndpointRef { let a = are("s"); return i < a.count ? a[i] : 0 }
public func MIDIGetNumberOfDestinations() -> Int { are("d").count }
public func MIDIGetDestination(_ i: Int) -> MIDIEndpointRef { let a = are("d"); return i < a.count ? a[i] : 0 }
/// To a place to which somebody listens
public func MIDISend(_ p: MIDIPortRef, _ d: MIDIEndpointRef, _ l: UnsafePointer<MIDIPacketList>) -> OSStatus { guard all[p]?.kind == "o" else { return kMIDIInvalidPort }; guard let t = all[d], t.kind == "d" else { return kMIDIUnknownEndpoint }; t.read?(l, nil); return 0 }
/// From a source of the app's own, to all who are connected to it
public func MIDIReceived(_ s: MIDIEndpointRef, _ l: UnsafePointer<MIDIPacketList>) -> OSStatus { guard all[s]?.kind == "s" else { return kMIDIUnknownEndpoint }; for t in all.values where t.kind == "i" && t.to.contains(s) { t.read?(l, nil) }; return 0 }
public func MIDIObjectGetStringProperty(_ o: MIDIObjectRef, _ k: CFString, _ v: UnsafeMutablePointer<Unmanaged<CFString>?>) -> OSStatus { guard let t = all[o] else { return kMIDIObjectNotFound }; guard let s = t.words[k as String] as? String else { return kMIDIUnknownProperty }; v.pointee = .passRetained(s as CFString); return 0 }
public func MIDIObjectSetStringProperty(_ o: MIDIObjectRef, _ k: CFString, _ v: CFString?) -> OSStatus { guard let t = all[o] else { return kMIDIObjectNotFound }; t.words[k as String] = v as String?; return 0 }
public func MIDIObjectGetIntegerProperty(_ o: MIDIObjectRef, _ k: CFString, _ v: UnsafeMutablePointer<Int32>) -> OSStatus { guard let t = all[o] else { return kMIDIObjectNotFound }; guard let n = t.words[k as String] as? Int32 else { return kMIDIUnknownProperty }; v.pointee = n; return 0 }
public func MIDIObjectSetIntegerProperty(_ o: MIDIObjectRef, _ k: CFString, _ v: Int32) -> OSStatus { guard let t = all[o] else { return kMIDIObjectNotFound }; t.words[k as String] = v; return 0 }

// A list has its packets one after the other, each with as many bytes as it says, and the next at a multiple of four.
private let head = 10
public func MIDIPacketListInit(_ l: UnsafeMutablePointer<MIDIPacketList>) -> UnsafeMutablePointer<MIDIPacket> { l.pointee.numPackets = 0; return (UnsafeMutableRawPointer(l) + 4).assumingMemoryBound(to: MIDIPacket.self) }
public func MIDIPacketNext(_ p: UnsafePointer<MIDIPacket>) -> UnsafeMutablePointer<MIDIPacket> { UnsafeMutableRawPointer(mutating: p).advanced(by: (head + Int((UnsafeRawPointer(p) + 8).loadUnaligned(as: UInt16.self)) + 3) & ~3).assumingMemoryBound(to: MIDIPacket.self) }
public func MIDIPacketListAdd(_ l: UnsafeMutablePointer<MIDIPacketList>, _ size: Int, _ at: UnsafeMutablePointer<MIDIPacket>, _ t: MIDITimeStamp, _ n: Int, _ d: UnsafePointer<UInt8>) -> UnsafeMutablePointer<MIDIPacket> {
    let raw = UnsafeMutableRawPointer(at)
    guard raw + head + n <= UnsafeMutableRawPointer(l) + size else { return at }
    raw.storeBytes(of: UInt32(truncatingIfNeeded: t), as: UInt32.self); raw.storeBytes(of: UInt32(truncatingIfNeeded: t >> 32), toByteOffset: 4, as: UInt32.self); raw.storeBytes(of: UInt16(n), toByteOffset: 8, as: UInt16.self); (raw + head).copyMemory(from: d, byteCount: n)
    l.pointee.numPackets += 1
    return MIDIPacketNext(at)
}
open class MIDINetworkConnection: NSObject, @unchecked Sendable {}
@_foreign public enum MIDINetworkConnectionPolicy: UInt, Sendable { case noOne, hostsInContactList, anyone }
open class MIDINetworkSession: NSObject, @unchecked Sendable { private static let only = MIDINetworkSession(); open class func `default`() -> MIDINetworkSession { only }; open var isEnabled = false, connectionPolicy = MIDINetworkConnectionPolicy.noOne; open func sourceEndpoint() -> MIDIEndpointRef { 0 }; open func destinationEndpoint() -> MIDIEndpointRef { 0 } }
