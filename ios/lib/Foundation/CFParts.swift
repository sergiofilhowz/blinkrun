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

// An iPhone gives most of these out as they are first asked for, and so nobody knows a number beforehand.
public func CFBagGetTypeID() -> CFTypeID { 900 }
public func CFBinaryHeapGetTypeID() -> CFTypeID { 901 }
public func CFBitVectorGetTypeID() -> CFTypeID { 902 }
public func CFBundleGetTypeID() -> CFTypeID { 903 }
public func CFCalendarGetTypeID() -> CFTypeID { 904 }
public func CFCharacterSetGetTypeID() -> CFTypeID { 905 }
public func CFDateFormatterGetTypeID() -> CFTypeID { 906 }
public func CFFileDescriptorGetTypeID() -> CFTypeID { 907 }
public func CFFileSecurityGetTypeID() -> CFTypeID { 908 }
public func CFMachPortGetTypeID() -> CFTypeID { 909 }
public func CFMessagePortGetTypeID() -> CFTypeID { 910 }
public func CFNotificationCenterGetTypeID() -> CFTypeID { 911 }
public func CFNumberFormatterGetTypeID() -> CFTypeID { 912 }
public func CFPlugInGetTypeID() -> CFTypeID { 913 }
public func CFRunLoopGetTypeID() -> CFTypeID { 914 }
public func CFRunLoopObserverGetTypeID() -> CFTypeID { 915 }
public func CFRunLoopSourceGetTypeID() -> CFTypeID { 916 }
public func CFRunLoopTimerGetTypeID() -> CFTypeID { 917 }
public func CFTimeZoneGetTypeID() -> CFTypeID { 918 }
public func CFTreeGetTypeID() -> CFTypeID { 919 }
public func CFURLEnumeratorGetTypeID() -> CFTypeID { 920 }
public func CFUUIDGetTypeID() -> CFTypeID { 921 }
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
let _cfNames = [900: "Bag", 901: "BinaryHeap", 902: "BitVector", 903: "Bundle", 904: "Calendar", 905: "CharacterSet", 906: "DateFormatter", 907: "FileDescriptor", 908: "FileSecurity", 909: "MachPort", 910: "MessagePort", 911: "NotificationCenter", 912: "NumberFormatter", 913: "PlugIn", 914: "RunLoop", 915: "RunLoopObserver", 916: "RunLoopSource", 917: "RunLoopTimer", 918: "TimeZone", 919: "Tree", 920: "URLEnumerator", 921: "UUID", 1: "Type", 2: "Allocator", 55: "Locale", 62: "AttributedString", 78: "HTTPMessage", 79: "HTTPAuthentication", 313: "StringTokenizer"] as [CFTypeID: String]
/// What a debugger says of an object
public func CFCopyDescription(_ cf: CFTypeRef!) -> CFString! { cf.map { "\($0)" as CFString } }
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
