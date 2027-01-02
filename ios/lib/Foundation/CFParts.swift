// Core Foundation's small things: the order of bytes, numbers as another machine writes them, identifiers by their bytes, and what an
// object says of itself.

// MARK: Bytes the other way round

public struct __CFByteOrder: RawRepresentable, Hashable, Sendable { public var rawValue: UInt32; public init(_ rawValue: UInt32) { self.rawValue = rawValue }; public init(rawValue: UInt32) { self.rawValue = rawValue } }
public typealias CFByteOrder = CFIndex
public var CFByteOrderUnknown: __CFByteOrder { .init(0) }
public var CFByteOrderLittleEndian: __CFByteOrder { .init(1) }
public var CFByteOrderBigEndian: __CFByteOrder { .init(2) }
public func CFByteOrderGetCurrent() -> CFByteOrder { 1 }
public func CFSwapInt16(_ arg: UInt16) -> UInt16 { arg.byteSwapped }
public func CFSwapInt32(_ arg: UInt32) -> UInt32 { arg.byteSwapped }
public func CFSwapInt64(_ arg: UInt64) -> UInt64 { arg.byteSwapped }
public func CFSwapInt16BigToHost(_ arg: UInt16) -> UInt16 { arg.byteSwapped }
public func CFSwapInt32BigToHost(_ arg: UInt32) -> UInt32 { arg.byteSwapped }
public func CFSwapInt64BigToHost(_ arg: UInt64) -> UInt64 { arg.byteSwapped }
public func CFSwapInt16HostToBig(_ arg: UInt16) -> UInt16 { arg.byteSwapped }
public func CFSwapInt32HostToBig(_ arg: UInt32) -> UInt32 { arg.byteSwapped }
public func CFSwapInt64HostToBig(_ arg: UInt64) -> UInt64 { arg.byteSwapped }
public func CFSwapInt16LittleToHost(_ arg: UInt16) -> UInt16 { arg }
public func CFSwapInt32LittleToHost(_ arg: UInt32) -> UInt32 { arg }
public func CFSwapInt64LittleToHost(_ arg: UInt64) -> UInt64 { arg }
public func CFSwapInt16HostToLittle(_ arg: UInt16) -> UInt16 { arg }
public func CFSwapInt32HostToLittle(_ arg: UInt32) -> UInt32 { arg }
public func CFSwapInt64HostToLittle(_ arg: UInt64) -> UInt64 { arg }
/// A number with its first byte first
public struct CFSwappedFloat32: Sendable { public var v: UInt32 = 0; public init() {}; public init(v: UInt32) { self.v = v } }
public struct CFSwappedFloat64: Sendable { public var v: UInt64 = 0; public init() {}; public init(v: UInt64) { self.v = v } }
public func CFConvertFloat32HostToSwapped(_ arg: Float32) -> CFSwappedFloat32 { CFSwappedFloat32(v: arg.bitPattern.byteSwapped) }
public func CFConvertFloat32SwappedToHost(_ arg: CFSwappedFloat32) -> Float32 { Float(bitPattern: arg.v.byteSwapped) }
public func CFConvertFloat64HostToSwapped(_ arg: Float64) -> CFSwappedFloat64 { CFSwappedFloat64(v: arg.bitPattern.byteSwapped) }
public func CFConvertFloat64SwappedToHost(_ arg: CFSwappedFloat64) -> Float64 { Double(bitPattern: arg.v.byteSwapped) }
public func CFConvertFloatHostToSwapped(_ arg: Float) -> CFSwappedFloat32 { CFConvertFloat32HostToSwapped(arg) }
public func CFConvertFloatSwappedToHost(_ arg: CFSwappedFloat32) -> Float { CFConvertFloat32SwappedToHost(arg) }
public func CFConvertDoubleHostToSwapped(_ arg: Double) -> CFSwappedFloat64 { CFConvertFloat64HostToSwapped(arg) }
public func CFConvertDoubleSwappedToHost(_ arg: CFSwappedFloat64) -> Double { CFConvertFloat64SwappedToHost(arg) }

// MARK: Identifiers

public struct CFUUIDBytes: Sendable {
    public var byte0: UInt8 = 0, byte1: UInt8 = 0, byte2: UInt8 = 0, byte3: UInt8 = 0, byte4: UInt8 = 0, byte5: UInt8 = 0, byte6: UInt8 = 0, byte7: UInt8 = 0, byte8: UInt8 = 0, byte9: UInt8 = 0, byte10: UInt8 = 0, byte11: UInt8 = 0, byte12: UInt8 = 0, byte13: UInt8 = 0, byte14: UInt8 = 0, byte15: UInt8 = 0
    public init() {}
    public init(byte0: UInt8, byte1: UInt8, byte2: UInt8, byte3: UInt8, byte4: UInt8, byte5: UInt8, byte6: UInt8, byte7: UInt8, byte8: UInt8, byte9: UInt8, byte10: UInt8, byte11: UInt8, byte12: UInt8, byte13: UInt8, byte14: UInt8, byte15: UInt8) {
        self.init((byte0, byte1, byte2, byte3, byte4, byte5, byte6, byte7, byte8, byte9, byte10, byte11, byte12, byte13, byte14, byte15))
    }
    fileprivate init(_ b: uuid_t) { self = unsafeBitCast(b, to: CFUUIDBytes.self) }
    fileprivate var own: uuid_t { unsafeBitCast(self, to: uuid_t.self) }
}
nonisolated(unsafe) private var lasting: [UUID: CFUUID] = [:]
private let lastingLock = NSLock()
public func CFUUIDCreateFromUUIDBytes(_ alloc: CFAllocator!, _ bytes: CFUUIDBytes) -> CFUUID! { CFUUID(UUID(uuid: bytes.own)) }
public func CFUUIDGetUUIDBytes(_ uuid: CFUUID!) -> CFUUIDBytes { CFUUIDBytes(uuid.id.uuid) }
public func CFUUIDCreateWithBytes(_ alloc: CFAllocator!, _ byte0: UInt8, _ byte1: UInt8, _ byte2: UInt8, _ byte3: UInt8, _ byte4: UInt8, _ byte5: UInt8, _ byte6: UInt8, _ byte7: UInt8, _ byte8: UInt8, _ byte9: UInt8, _ byte10: UInt8, _ byte11: UInt8, _ byte12: UInt8, _ byte13: UInt8, _ byte14: UInt8, _ byte15: UInt8) -> CFUUID! { CFUUID(UUID(uuid: (byte0, byte1, byte2, byte3, byte4, byte5, byte6, byte7, byte8, byte9, byte10, byte11, byte12, byte13, byte14, byte15))) }
/// The same object for the same bytes, always
public func CFUUIDGetConstantUUIDWithBytes(_ alloc: CFAllocator!, _ byte0: UInt8, _ byte1: UInt8, _ byte2: UInt8, _ byte3: UInt8, _ byte4: UInt8, _ byte5: UInt8, _ byte6: UInt8, _ byte7: UInt8, _ byte8: UInt8, _ byte9: UInt8, _ byte10: UInt8, _ byte11: UInt8, _ byte12: UInt8, _ byte13: UInt8, _ byte14: UInt8, _ byte15: UInt8) -> CFUUID {
    let id = UUID(uuid: (byte0, byte1, byte2, byte3, byte4, byte5, byte6, byte7, byte8, byte9, byte10, byte11, byte12, byte13, byte14, byte15))
    return lastingLock.withLock { if let old = lasting[id] { return old }; let new = CFUUID(id); lasting[id] = new; return new }
}

// MARK: Values and errors

public func CFBooleanGetValue(_ boolean: CFBoolean!) -> Bool { (boolean as NSNumber).boolValue }
public func CFErrorCreateWithUserInfoKeysAndValues(_ allocator: CFAllocator!, _ domain: CFErrorDomain!, _ code: CFIndex, _ userInfoKeys: UnsafePointer<UnsafeRawPointer?>!, _ userInfoValues: UnsafePointer<UnsafeRawPointer?>!, _ numUserInfoValues: CFIndex) -> CFError! {
    func object(_ p: UnsafeRawPointer?) -> AnyObject? { p.map { Unmanaged<AnyObject>.fromOpaque($0).takeUnretainedValue() } }
    var info: [String: Any] = [:]
    for i in 0..<numUserInfoValues { if let k = object(userInfoKeys[i]) as? String, let v = object(userInfoValues[i]) { info[k] = v } }
    return NSError(domain: domain as String, code: code, userInfo: info)
}
/// To the errors' stream, as a debugger would like it: a text is itself.
public func CFShow(_ obj: CFTypeRef!) { fputs(((obj as? String) ?? obj.map { CFCopyDescription($0) as String } ?? "(null)") + "\n", stderr) }
public func CFShowStr(_ str: CFString!) {
    guard let str else { fputs("(null)\n", stderr); return }
    unready("CFShowStr: how a text lies in memory (\(str.length) units)")
}

// MARK: How a picture is turned, drawn out, leaned and moved

/// A transform taken apart: first its scale is done, then it leans, then it turns, then it's moved.
@_foreign public struct CGAffineTransformComponents: Hashable, Sendable {
    public var scale = CGSize(width: 1, height: 1), horizontalShear = 0.0, rotation = 0.0, translation = CGVector.zero
    public init() { (scale, horizontalShear, rotation, translation) = (.zero, 0, 0, .zero) }
    public init(scale: CGSize = CGSize(width: 1, height: 1), horizontalShear: CGFloat = 0, rotation: CGFloat = 0, translation: CGVector = .zero) { (self.scale, self.horizontalShear, self.rotation, self.translation) = (scale, Double(horizontalShear), Double(rotation), translation) }
}
extension CGAffineTransform {
    public init(_ c: CGAffineTransformComponents) {
        let (s, k) = (sin(c.rotation), cos(c.rotation)), w = Double(c.scale.width), h = Double(c.scale.height), lean = c.horizontalShear
        self.init(a: w * k, b: w * s, c: h * (lean * k - s), d: h * (lean * s + k), tx: c.translation.dx, ty: c.translation.dy)
    }
    public func decomposed() -> CGAffineTransformComponents {
        let (a, b, c, d) = (Double(a), Double(b), Double(c), Double(d)), w = (a * a + b * b).squareRoot()
        if w == 0 { let h = (c * c + d * d).squareRoot(); return .init(scale: CGSize(width: 0, height: h), rotation: h == 0 ? 0 : atan2(-c, d), translation: CGVector(dx: tx, dy: ty)) }
        // What is turned over is so in its height.
        let h = (a * d - b * c) / w
        return .init(scale: CGSize(width: w, height: h), horizontalShear: h == 0 ? 0 : (a * c + b * d) / (w * h), rotation: atan2(b, a), translation: CGVector(dx: tx, dy: ty))
    }
}

// MARK: The number of each type

// Those of an iPhone. What stands on this library gets its numbers as they are first asked for, and so nobody knows one of them beforehand.
public func CFBagGetTypeID() -> CFTypeID { 4 }
public func CFBinaryHeapGetTypeID() -> CFTypeID { 23 }
public func CFBitVectorGetTypeID() -> CFTypeID { 24 }
public func CFBundleGetTypeID() -> CFTypeID { 31 }
public func CFCalendarGetTypeID() -> CFTypeID { 49 }
public func CFCharacterSetGetTypeID() -> CFTypeID { 25 }
public func CFDateFormatterGetTypeID() -> CFTypeID { 56 }
public func CFFileDescriptorGetTypeID() -> CFTypeID { 60 }
public func CFFileSecurityGetTypeID() -> CFTypeID { 64 }
public func CFMachPortGetTypeID() -> CFTypeID { 36 }
public func CFMessagePortGetTypeID() -> CFTypeID { 35 }
public func CFNotificationCenterGetTypeID() -> CFTypeID { 52 }
public func CFNumberFormatterGetTypeID() -> CFTypeID { 57 }
public func CFPlugInGetTypeID() -> CFTypeID { 31 }
public func CFRunLoopGetTypeID() -> CFTypeID { 43 }
public func CFRunLoopObserverGetTypeID() -> CFTypeID { 45 }
public func CFRunLoopSourceGetTypeID() -> CFTypeID { 46 }
public func CFRunLoopTimerGetTypeID() -> CFTypeID { 47 }
public func CFTimeZoneGetTypeID() -> CFTypeID { 48 }
public func CFTreeGetTypeID() -> CFTypeID { 28 }
public func CFURLEnumeratorGetTypeID() -> CFTypeID { 111 }
public func CFUUIDGetTypeID() -> CFTypeID { 34 }
extension NSCalendar: _CFKind { public var _cfType: CFTypeID { CFCalendarGetTypeID() } }
extension NSCharacterSet: _CFKind { public var _cfType: CFTypeID { CFCharacterSetGetTypeID() } }
extension CFNotificationCenter: _CFKind { public var _cfType: CFTypeID { CFNotificationCenterGetTypeID() } }
extension CFRunLoop: _CFKind { public var _cfType: CFTypeID { CFRunLoopGetTypeID() } }
extension CFRunLoopObserver: _CFKind { public var _cfType: CFTypeID { CFRunLoopObserverGetTypeID() } }
extension CFRunLoopSource: _CFKind { public var _cfType: CFTypeID { CFRunLoopSourceGetTypeID() } }
extension Timer: _CFKind { public var _cfType: CFTypeID { CFRunLoopTimerGetTypeID() } }
extension NSTimeZone: _CFKind { public var _cfType: CFTypeID { CFTimeZoneGetTypeID() } }
extension CFUUID: _CFKind { public var _cfType: CFTypeID { CFUUIDGetTypeID() } }
extension NSLocale: _CFKind { public var _cfType: CFTypeID { CFLocaleGetTypeID() } }
extension NSAttributedString: _CFKind { public var _cfType: CFTypeID { CFAttributedStringGetTypeID() } }
extension CFStringTokenizer: _CFKind { public var _cfType: CFTypeID { CFStringTokenizerGetTypeID() } }
/// The names of these numbers, without their `CF`
let _cfNames = [1: "Type", 2: "Allocator", 4: "Bag", 7: "String", 16: "Null", 17: "Set", 18: "Dictionary", 19: "Array", 20: "Data", 21: "Boolean", 22: "Number", 23: "BinaryHeap", 24: "BitVector", 25: "CharacterSet", 27: "Error", 28: "Tree", 29: "URL", 31: "Bundle", 34: "UUID", 35: "MessagePort", 36: "MachPort", 38: "ReadStream", 39: "WriteStream", 40: "StringTokenizer", 42: "Date", 43: "RunLoop", 45: "RunLoopObserver", 46: "RunLoopSource", 47: "RunLoopTimer", 48: "TimeZone", 49: "Calendar", 52: "NotificationCenter", 55: "Locale", 56: "DateFormatter", 57: "NumberFormatter", 60: "FileDescriptor", 61: "Socket", 62: "AttributedString", 64: "FileSecurity", 78: "HTTPMessage", 79: "HTTPAuthentication", 80: "Host", 84: "NetService", 85: "NetServiceBrowser", 86: "NetServiceMonitor", 111: "URLEnumerator"] as [CFTypeID: String]
/// What a debugger says of an object: of most the same as Foundation, of those that only C has what is in them
public func CFCopyDescription(_ cf: CFTypeRef!) -> CFString! { cf.map { _cfSaid($0) as CFString } }
func _cfPlace(_ p: UnsafeRawPointer?) -> String { "0x" + String(UInt(bitPattern: p), radix: 16) }
func _cfSaid(_ x: CFTypeRef) -> String {
    func place(_ o: AnyObject) -> String { _cfPlace(Unmanaged.passUnretained(o).toOpaque()) }
    // What is found by its hash is of one kind within, whatever it's called.
    let id = CFGetTypeID(x), head = "<CF\([4, 17, 18].contains(id) ? "BasicHash" : _cfNames[id] ?? "Type") \(place(x)) [\(place(kCFAllocatorSystemDefault))]>"
    switch x {
    case let n as NSNumber:
        if n.isBool { return head + "{value = \(n.boolValue)}" }
        let t = CFNumberGetType(n), v = n.doubleValue
        switch t {
        case .float32Type, .floatType, .float64Type, .doubleType: return head + "{value = \(v.isFinite ? String(format: t == .float32Type || t == .floatType ? "%+.10f" : "%+.20f", v) : "\(v)"), type = kCFNumber\(t == .float32Type || t == .floatType ? "Float32" : "Float64")Type}"
        default: return head + "{value = \(n.int64Value < 0 ? "" : "+")\(n.int64Value), type = kCFNumberSInt\(CFNumberGetByteSize(n) * 8)Type}"
        }
    case let s as NSString: return s is NSMutableString || s.length == 0 ? head + "{contents = \"\(s)\"}" : s as String
    case let u as NSURL:
        let base = CFURLGetBaseURL(u).map { "\n\tbase = \(_cfSaid($0))" } ?? ", base = (null)"
        return head + "{string = \(CFURLGetString(u) as String), encoding = 134217984\(base)}"
    case let u as CFUUID: return "<CFUUID \(place(x))> \(u.id.uuidString)"
    case let a as CFAllocator: return head + "{info = \(_cfPlace(a.info))}"
    case is NSNull, is CFNumberFormatter, is CFDateFormatter: return head
    case let t as Timer: return head + "{valid = \(t.isValid ? "Yes" : "No"), firing = No, interval = \(String(format: "%g", t.timeInterval)), tolerance = \(String(format: "%g", t.tolerance)), next fire date = \(String(format: "%g", CFRunLoopTimerGetNextFireDate(t)))}"
    case let o as CFRunLoopObserver: return head + "{valid = \(o.isValid ? "Yes" : "No"), activities = 0x\(String(o.activities.rawValue, radix: 16)), repeats = \(o.repeats ? "Yes" : "No"), order = \(o.order)}"
    default: return _cfHeld(x).map { head + $0 } ?? "\(x)"
    }
}
public func CFAllocatorGetTypeID() -> CFTypeID { 2 }

// MARK: What encodings are called

public var kCFStringEncodingInvalidId: UInt32 { 0xFFFF_FFFF }
public func CFStringIsEncodingAvailable(_ encoding: CFStringEncoding) -> Bool { true }
public func CFStringGetNameOfEncoding(_ encoding: CFStringEncoding) -> CFString! { unready("CFStringGetNameOfEncoding") }
public func CFStringConvertEncodingToIANACharSetName(_ encoding: CFStringEncoding) -> CFString! { unready("CFStringConvertEncodingToIANACharSetName") }
public func CFStringConvertIANACharSetNameToEncoding(_ theString: CFString!) -> CFStringEncoding { unready("CFStringConvertIANACharSetNameToEncoding") }
public func CFStringConvertEncodingToWindowsCodepage(_ encoding: CFStringEncoding) -> UInt32 { unready("CFStringConvertEncodingToWindowsCodepage") }
public func CFStringConvertWindowsCodepageToEncoding(_ codepage: UInt32) -> CFStringEncoding { unready("CFStringConvertWindowsCodepageToEncoding") }
public func CFStringGetMostCompatibleMacStringEncoding(_ encoding: CFStringEncoding) -> CFStringEncoding { unready("CFStringGetMostCompatibleMacStringEncoding") }
public func CFStringGetMaximumSizeForEncoding(_ length: CFIndex, _ encoding: CFStringEncoding) -> CFIndex { unready("CFStringGetMaximumSizeForEncoding") }
public func CFStringGetFastestEncoding(_ theString: CFString!) -> CFStringEncoding { unready("CFStringGetFastestEncoding") }
public func CFStringGetSmallestEncoding(_ theString: CFString!) -> CFStringEncoding { unready("CFStringGetSmallestEncoding") }
public func CFStringGetSystemEncoding() -> CFStringEncoding { unready("CFStringGetSystemEncoding") }
public func CFStringGetListOfAvailableEncodings() -> UnsafePointer<CFStringEncoding>! { unready("CFStringGetListOfAvailableEncodings") }
public func CFStringTokenizerGetCurrentSubTokens(_ tokenizer: CFStringTokenizer!, _ ranges: UnsafeMutablePointer<CFRange>!, _ maxRangeLength: CFIndex, _ derivedSubTokens: CFMutableArray!) -> CFIndex { unready("CFStringTokenizerGetCurrentSubTokens") }
