// Core Foundation's streams are Foundation's: here is how they are made, and a function of C's that hears of one in place of a delegate.

@_foreign public struct CFStreamEventType: OptionSet, Sendable {
    public let rawValue: CFOptionFlags
    public init(rawValue v: CFOptionFlags) { rawValue = v }
    public static let openCompleted = Self(rawValue: 1), hasBytesAvailable = Self(rawValue: 2), canAcceptBytes = Self(rawValue: 4), errorOccurred = Self(rawValue: 8), endEncountered = Self(rawValue: 16)
}
public struct CFStreamClientContext {
    public var version: CFIndex = 0, info: UnsafeMutableRawPointer?
    public var retain: (@convention(c) (UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?)?, release: (@convention(c) (UnsafeMutableRawPointer?) -> Void)?, copyDescription: (@convention(c) (UnsafeMutableRawPointer?) -> Unmanaged<CFString>?)?
    public init() {}
    public init(version: CFIndex, info: UnsafeMutableRawPointer!, retain: (@convention(c) (UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?)!, release: (@convention(c) (UnsafeMutableRawPointer?) -> Void)!, copyDescription: (@convention(c) (UnsafeMutableRawPointer?) -> Unmanaged<CFString>?)!) { (self.version, self.info, self.retain, self.release, self.copyDescription) = (version, info, retain, release, copyDescription) }
}
public typealias CFReadStreamClientCallBack = @convention(c) (CFReadStream?, CFStreamEventType, UnsafeMutableRawPointer?) -> Void
public typealias CFWriteStreamClientCallBack = @convention(c) (CFWriteStream?, CFStreamEventType, UnsafeMutableRawPointer?) -> Void

/// Hears of a stream as its delegate, and is held by it.
private final class Client: NSObject, StreamDelegate {
    let wants: CFOptionFlags, context: CFStreamClientContext, tell: (Stream, CFStreamEventType, UnsafeMutableRawPointer?) -> Void
    init(_ w: CFOptionFlags, _ c: CFStreamClientContext, _ t: @escaping (Stream, CFStreamEventType, UnsafeMutableRawPointer?) -> Void) {
        var c = c
        if let keep = c.retain { c.info = keep(c.info) }
        (wants, context, tell) = (w, c, t)
    }
    deinit { context.release?(context.info) }
    func stream(_ s: Stream, handle e: Stream.Event) { if e.rawValue & wants != 0 { tell(s, CFStreamEventType(rawValue: e.rawValue), context.info) } }
}
private func set(_ c: Client?, on s: Stream) -> Bool {
    if c != nil || s.client != nil { s.delegate = c }
    s.client = c
    return true
}
public func CFReadStreamSetClient(_ s: CFReadStream!, _ events: CFOptionFlags, _ f: CFReadStreamClientCallBack!, _ c: UnsafeMutablePointer<CFStreamClientContext>!) -> Bool {
    guard events != 0, let f, let c else { return set(nil, on: s) }
    return set(Client(events, c.pointee) { f(($0 as! CFReadStream), $1, $2) }, on: s)
}
public func CFWriteStreamSetClient(_ s: CFWriteStream!, _ events: CFOptionFlags, _ f: CFWriteStreamClientCallBack!, _ c: UnsafeMutablePointer<CFStreamClientContext>!) -> Bool {
    guard events != 0, let f, let c else { return set(nil, on: s) }
    return set(Client(events, c.pointee) { f(($0 as! CFWriteStream), $1, $2) }, on: s)
}

public func CFReadStreamCreateWithFile(_ a: CFAllocator!, _ url: CFURL!) -> CFReadStream! { InputStream(url: url as URL) }
public func CFReadStreamCreateWithBytesNoCopy(_ a: CFAllocator!, _ bytes: UnsafePointer<UInt8>!, _ n: CFIndex, _ frees: CFAllocator!) -> CFReadStream! {
    defer { if frees !== kCFAllocatorNull { free(UnsafeMutableRawPointer(mutating: bytes)) } }
    return InputStream(data: Data(bytes: bytes, count: n))
}
/// What there was goes when it is opened, unless `appendToFile` is set before that.
public func CFWriteStreamCreateWithFile(_ a: CFAllocator!, _ url: CFURL!) -> CFWriteStream! { OutputStream(url: url as URL, append: false) }
public func CFWriteStreamCreateWithBuffer(_ a: CFAllocator!, _ b: UnsafeMutablePointer<UInt8>!, _ n: CFIndex) -> CFWriteStream! { OutputStream(toBuffer: b, capacity: n) }
public func CFWriteStreamCreateWithAllocatedBuffers(_ a: CFAllocator!, _ of: CFAllocator!) -> CFWriteStream! { OutputStream(toMemory: ()) }
extension CFStreamPropertyKey { public static let appendToFile = Self("kCFStreamPropertyAppendToFile" as CFString) }
/// Only bytes in memory can be looked at where they are, and count as read then; of other streams they have to be copied out.
public func CFReadStreamGetBuffer(_ s: CFReadStream!, _ most: CFIndex, _ n: UnsafeMutablePointer<CFIndex>!) -> UnsafePointer<UInt8>! { let (p, got) = s._shows(most); n?.pointee = got; return p }
public func CFReadStreamGetTypeID() -> CFTypeID { 31 }
public func CFWriteStreamGetTypeID() -> CFTypeID { 32 }
