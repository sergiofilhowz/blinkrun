// Pieces of films and sounds: what is in them, when it is shown, and what else is known of it.

public typealias CMAttachmentBearer = CFTypeRef
public typealias CMAttachmentMode = UInt32
public var kCMAttachmentMode_ShouldNotPropagate: CMAttachmentMode { 0 }
public var kCMAttachmentMode_ShouldPropagate: CMAttachmentMode { 1 }

/// What can have words pinned to it
public protocol CMAttachmentBearerProtocol: AnyObject { var _said: [String: CMAttachmentBearerAttachments.Value] { get set } }
public struct CMAttachmentBearerAttachments {
    public enum Mode: Sendable { case shouldNotPropagate, shouldPropagate }
    public enum Value {
        case shouldNotPropagate(Any), shouldPropagate(Any)
        public var value: Any { switch self { case .shouldNotPropagate(let v), .shouldPropagate(let v): v } }
        public var mode: Mode { if case .shouldPropagate = self { .shouldPropagate } else { .shouldNotPropagate } }
        init(_ v: Any, _ m: Mode) { self = m == .shouldPropagate ? .shouldPropagate(v) : .shouldNotPropagate(v) }
    }
    let of: any CMAttachmentBearerProtocol
    public subscript(k: String) -> Value? { get { of._said[k] } nonmutating set { of._said[k] = newValue } }
    public subscript(k: CMSampleBuffer.AttachmentKey) -> Value? { get { self[k.rawValue as String] } nonmutating set { self[k.rawValue as String] = newValue } }
    private func all(_ m: Mode) -> [String: Any] { of._said.filter { $0.value.mode == m }.mapValues(\.value) }
    public var propagated: [String: Any] { all(.shouldPropagate) }
    public var nonPropagated: [String: Any] { all(.shouldNotPropagate) }
    public func merge(_ more: [String: Any], mode: Mode) { for (k, v) in more { of._said[k] = Value(v, mode) } }
    public func removeAll() { of._said = [:] }
}
extension CMAttachmentBearerProtocol {
    public var attachments: CMAttachmentBearerAttachments { get { CMAttachmentBearerAttachments(of: self) } set {} }
    public func propagateAttachments<T: CMAttachmentBearerProtocol>(to o: T) { o.attachments.merge(attachments.propagated, mode: .shouldPropagate) }
}
extension CVBuffer: CMAttachmentBearerProtocol {
    public var _said: [String: CMAttachmentBearerAttachments.Value] {
        get {
            var all: [String: CMAttachmentBearerAttachments.Value] = [:]
            for m in [CVAttachmentMode.shouldPropagate, .shouldNotPropagate] { for (k, v) in CVBufferCopyAttachments(self, m) as? [String: Any] ?? [:] { all[k] = .init(v, m == .shouldPropagate ? .shouldPropagate : .shouldNotPropagate) } }
            return all
        }
        set { CVBufferRemoveAllAttachments(self); for (k, v) in newValue { CVBufferSetAttachment(self, k as CFString, v.value as AnyObject, v.mode == .shouldPropagate ? .shouldPropagate : .shouldNotPropagate) } }
    }
}
private func bearer(_ b: CMAttachmentBearer) -> (any CMAttachmentBearerProtocol)? { b as? any CMAttachmentBearerProtocol }
public func CMGetAttachment(_ b: CMAttachmentBearer, key: CFString, attachmentModeOut: UnsafeMutablePointer<CMAttachmentMode>?) -> CFTypeRef? {
    guard let v = bearer(b)?._said[key as String] else { return nil }
    attachmentModeOut?.pointee = v.mode == .shouldPropagate ? 1 : 0
    return v.value as CFTypeRef
}
public func CMCopyDictionaryOfAttachments(allocator: CFAllocator?, target b: CMAttachmentBearer, attachmentMode m: CMAttachmentMode) -> CFDictionary? { (bearer(b)?.attachments).flatMap { let all = m == 1 ? $0.propagated : $0.nonPropagated; return all.isEmpty ? nil : all as CFDictionary } }
public func CMSetAttachment(_ b: CMAttachmentBearer, key: CFString, value: CFTypeRef?, attachmentMode m: CMAttachmentMode) { bearer(b)?._said[key as String] = value.map { .init($0, m == 1 ? .shouldPropagate : .shouldNotPropagate) } }
public func CMSetAttachments(_ b: CMAttachmentBearer, attachments: CFDictionary, attachmentMode m: CMAttachmentMode) { bearer(b)?.attachments.merge(attachments as? [String: Any] ?? [:], mode: m == 1 ? .shouldPropagate : .shouldNotPropagate) }
public func CMRemoveAttachment(_ b: CMAttachmentBearer, key: CFString) { bearer(b)?._said[key as String] = nil }
public func CMRemoveAllAttachments(_ b: CMAttachmentBearer) { bearer(b)?._said = [:] }
public func CMPropagateAttachments(_ a: CMAttachmentBearer, destination b: CMAttachmentBearer) { if let a = bearer(a) { bearer(b)?.attachments.merge(a.attachments.propagated, mode: .shouldPropagate) } }

@_foreign public struct CMSampleTimingInfo: Sendable, Equatable {
    public var duration: CMTime, presentationTimeStamp: CMTime, decodeTimeStamp: CMTime
    public init() { self.init(duration: .invalid, presentationTimeStamp: .invalid, decodeTimeStamp: .invalid) }
    public init(duration: CMTime, presentationTimeStamp: CMTime, decodeTimeStamp: CMTime) { (self.duration, self.presentationTimeStamp, self.decodeTimeStamp) = (duration, presentationTimeStamp, decodeTimeStamp) }
    public static let invalid = Self()
}
public let kCMTimingInfoInvalid = CMSampleTimingInfo.invalid

public typealias CMSampleBufferMakeDataReadyCallback = (CMSampleBuffer, UnsafeMutableRawPointer?) -> OSStatus
public typealias CMSampleBufferMakeDataReadyHandler = (CMSampleBuffer) -> OSStatus
public typealias CMSampleBufferInvalidateCallback = (CMSampleBuffer, UInt64) -> Void
public typealias CMSampleBufferInvalidateHandler = (CMSampleBuffer) -> Void

public final class CMSampleBuffer: NSObject, CMAttachmentBearerProtocol, _CFKind, @unchecked Sendable {
    public typealias T = CMSampleBuffer
    public enum DataReadiness: Equatable, Sendable { case ready, notReady, failed(OSStatus) }
    public enum Error {
        public static let allocationFailed = failure(-12730), requiredParameterMissing = failure(-12731), alreadyHasDataBuffer = failure(-12732), bufferNotReady = failure(-12733), sampleIndexOutOfRange = failure(-12734), bufferHasNoSampleSizes = failure(-12735)
        public static let bufferHasNoSampleTimingInfo = failure(-12736), arrayTooSmall = failure(-12737), invalidEntryCount = failure(-12738), cannotSubdivide = failure(-12739), sampleTimingInfoInvalid = failure(-12740), invalidMediaTypeForOperation = failure(-12741)
        public static let invalidSampleData = failure(-12742), invalidMediaFormat = failure(-12743), invalidated = failure(-12744), dataFailed = failure(-16750), dataCanceled = failure(-16751)
    }
    public struct Flags: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let audioBufferListAssure16ByteAlignment = Self(rawValue: 1) }
    public struct NotificationKey: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue }; public static let osStatus = Self(rawValue: kCMSampleBufferNotificationParameter_OSStatus) }
    public static let dataBecameReady = NSNotification.Name(kCMSampleBufferNotification_DataBecameReady as String), dataFailed = NSNotification.Name(kCMSampleBufferNotification_DataFailed as String)
    public static var typeID: CFTypeID { CMSampleBufferGetTypeID() }
    public var _cfType: CFTypeID { CMSampleBufferGetTypeID() }
    public var _said: [String: CMAttachmentBearerAttachments.Value] = [:]

    private let lock = NSRecursiveLock()
    private var times: [CMSampleTimingInfo], sizes: [Int], format: CMFormatDescription?, data: CMBlockBuffer?, image: CVImageBuffer?, tagged: [CMTaggedBuffer]?
    private var ready: DataReadiness, count: Int, output: CMTime?, each: NSArray?
    fileprivate var make: ((CMSampleBuffer) throws -> Void)?, gone: ((CMSampleBuffer) -> Void)?
    private var tracked: CMSampleBuffer?, over = false
    fileprivate init(data: CMBlockBuffer?, image: CVImageBuffer? = nil, tagged: [CMTaggedBuffer]? = nil, ready: Bool = true, _ f: CMFormatDescription?, _ n: Int, _ times: [CMSampleTimingInfo], _ sizes: [Int], make: ((CMSampleBuffer) throws -> Void)? = nil) {
        (self.data, self.image, self.tagged, self.ready, format, count, self.times, self.sizes, self.make) = (data, image, tagged, ready ? .ready : .notReady, f, n, times, sizes, make)
    }
    fileprivate static func wrong(_ n: Int, _ times: Int, _ sizes: Int) -> Bool { n < 0 || ![0, 1, n].contains(times) || ![0, 1, n].contains(sizes) }
    public convenience init(dataBuffer: CMBlockBuffer?, formatDescription: CMFormatDescription?, numSamples n: CMItemCount, sampleTimings: [CMSampleTimingInfo], sampleSizes: [Int]) throws {
        if Self.wrong(n, sampleTimings.count, sampleSizes.count) { throw Error.invalidEntryCount }
        self.init(data: dataBuffer, formatDescription, n, sampleTimings, sampleSizes)
    }
    public convenience init(dataBuffer: CMBlockBuffer?, dataReady: Bool, formatDescription: CMFormatDescription?, numSamples n: CMItemCount, sampleTimings: [CMSampleTimingInfo], sampleSizes: [Int], makeDataReadyHandler: @escaping (CMSampleBuffer) throws -> Void) throws {
        if Self.wrong(n, sampleTimings.count, sampleSizes.count) { throw Error.invalidEntryCount }
        self.init(data: dataBuffer, ready: dataReady, formatDescription, n, sampleTimings, sampleSizes, make: makeDataReadyHandler)
    }
    public convenience init(imageBuffer: CVImageBuffer, formatDescription: CMVideoFormatDescription, sampleTiming: CMSampleTimingInfo) throws { self.init(data: nil, image: imageBuffer, formatDescription, 1, [sampleTiming], []) }
    public convenience init(imageBuffer: CVImageBuffer, dataReady: Bool, formatDescription: CMVideoFormatDescription, sampleTiming: CMSampleTimingInfo, makeDataReadyHandler: @escaping (CMSampleBuffer) throws -> Void) throws { self.init(data: nil, image: imageBuffer, ready: dataReady, formatDescription, 1, [sampleTiming], [], make: makeDataReadyHandler) }
    /// Sound: its samples follow each other at its own rate.
    public convenience init(dataBuffer: CMBlockBuffer?, dataReady: Bool = true, formatDescription: CMFormatDescription, numSamples n: CMItemCount, presentationTimeStamp: CMTime, packetDescriptions: [AudioStreamPacketDescription], makeDataReadyHandler: ((CMSampleBuffer) throws -> Void)? = nil) throws {
        guard let look = formatDescription.audioStreamBasicDescription else { throw Error.invalidMediaFormat }
        let packets = packetDescriptions.map { Int($0.mDataByteSize) }, step = CMTime(value: CMTimeValue(max(1, look.mFramesPerPacket)), timescale: CMTimeScale(look.mSampleRate.rounded()))
        let apart = look.mFormatID == kAudioFormatLinearPCM && look.mFormatFlags & kAudioFormatFlagIsNonInterleaved != 0
        self.init(data: dataBuffer, ready: dataReady, formatDescription, n, [CMSampleTimingInfo(duration: step, presentationTimeStamp: presentationTimeStamp, decodeTimeStamp: .invalid)], packets.isEmpty ? apart || look.mBytesPerPacket == 0 ? [] : [Int(look.mBytesPerPacket)] : packets, make: makeDataReadyHandler)
        self.packets = packetDescriptions
    }
    private var packets: [AudioStreamPacketDescription] = []
    public convenience init(taggedBuffers: [CMTaggedBuffer], presentationTimeStamp: CMTime, duration: CMTime, formatDescription: CMTaggedBufferGroupFormatDescription) throws { self.init(data: nil, tagged: taggedBuffers, formatDescription, 1, [CMSampleTimingInfo(duration: duration, presentationTimeStamp: presentationTimeStamp, decodeTimeStamp: .invalid)], []) }
    public init(referencing o: CMSampleBuffer) {
        (times, sizes, format, data, image, tagged, ready, count, output) = (o.times, o.sizes, o.format, o.data, o.image, o.tagged, o.ready, o.count, o.output)
        (_said, make, packets) = (o._said, o.make, o.packets)
        super.init()
        if let all = o.each { each = NSArray(array: all.map { ($0 as! NSDictionary).mutableCopy() }) }
    }
    public convenience init(copying o: CMSampleBuffer) throws { if o.over { throw Error.invalidated }; self.init(referencing: o) }
    public convenience init(copying o: CMSampleBuffer, withNewTiming t: [CMSampleTimingInfo]) throws {
        try self.init(copying: o)
        if Self.wrong(count, t.count, 0) { throw Error.invalidEntryCount }
        (times, output) = (t, nil)
    }
    public convenience init(copying o: CMSampleBuffer, forRange r: Range<Int>) throws {
        guard r.lowerBound >= 0, r.upperBound <= o.count, !r.isEmpty else { throw Error.sampleIndexOutOfRange }
        let whole = r == 0..<o.count
        if !whole, o.image != nil || o.sizes.isEmpty && o.data != nil { throw Error.cannotSubdivide }
        try self.init(copying: o)
        guard !whole else { return }
        if o.times.count > 1 { times = Array(o.times[r]) } else if o.times.count == 1 { times = [o.info(r.lowerBound)] }
        let begin = (0..<r.lowerBound).reduce(0) { $0 + o.sampleSize(at: $1) }, n = r.reduce(0) { $0 + o.sampleSize(at: $1) }
        if let d = o.data { data = try CMBlockBuffer(bufferReference: d[begin..<begin + n]) }
        (count, output) = (r.count, nil)
        if o.sizes.count > 1 { sizes = Array(o.sizes[r]) }
        if o.packets.count > 1 { packets = o.packets[r].map { var p = $0; p.mStartOffset -= Int64(begin); return p } }
        if let all = o.each { each = NSArray(array: r.map { (all[$0] as! NSDictionary).mutableCopy() }) }
    }

    // MARK: Whether it is there

    public var isValid: Bool { !over }
    public func invalidate() throws {
        if over { throw Error.invalidated }
        over = true
        gone?(self)
        gone = nil
        (data, image, tagged, make, tracked) = (nil, nil, nil, nil, nil)
    }
    public func setInvalidateHandler(_ f: @escaping (CMSampleBuffer) throws -> Void) throws { if gone != nil { throw Error.requiredParameterMissing }; gone = { try? f($0) } }
    public var dataReadiness: DataReadiness { tracked?.dataReadiness ?? ready }
    public func setDataReadiness(_ r: DataReadiness) throws {
        if over { throw Error.invalidated }
        lock.lock()
        let was = ready
        ready = r
        lock.unlock()
        switch r {
        case .ready: if was != r { NotificationCenter.default.post(name: Self.dataBecameReady, object: self) }
        case .failed(let c): NotificationCenter.default.post(name: Self.dataFailed, object: self, userInfo: [kCMSampleBufferNotificationParameter_OSStatus as String: NSNumber(value: c)])
        case .notReady: break
        }
    }
    public func makeDataReady() throws {
        if over { throw Error.invalidated }
        if let tracked { return try tracked.makeDataReady() }
        if ready == .ready { return }
        guard let make else { throw Error.bufferNotReady }
        try make(self)
        try setDataReadiness(.ready)
    }
    public func trackDataReadiness(_ o: CMSampleBuffer) throws { if over { throw Error.invalidated }; tracked = o }

    // MARK: What is in it

    public var formatDescription: CMFormatDescription? { over ? nil : format }
    public var imageBuffer: CVImageBuffer? { image }
    public var dataBuffer: CMBlockBuffer? { data }
    public var taggedBuffers: [CMTaggedBuffer]? { tagged }
    public func setDataBuffer(_ d: CMBlockBuffer) throws { if over { throw Error.invalidated }; if data != nil || image != nil { throw Error.alreadyHasDataBuffer }; data = d }
    public var numSamples: Int { over ? 0 : count }
    public var totalSampleSize: Int { over ? 0 : sizes.count == 1 ? sizes[0] * count : sizes.reduce(0, +) }
    public func sampleSize(at i: Int) -> Int { !over && (0..<count).contains(i) && !sizes.isEmpty ? sizes[sizes.count == 1 ? 0 : i] : 0 }
    public func sampleSizes() throws -> [Int] { try done(whether(sizes.isEmpty, -12735)); return sizes }
    private func whether(_ none: Bool, _ c: OSStatus) -> OSStatus { over ? -12744 : none ? c : 0 }
    /// One entry stands for all, each after the one before.
    private func info(_ i: Int) -> CMSampleTimingInfo {
        if times.count > 1 { return times[i] }
        var t = times[0]
        guard i > 0 else { return t }
        let far = CMTimeMultiply(t.duration, multiplier: Int32(i))
        t.presentationTimeStamp = t.presentationTimeStamp + far
        if t.decodeTimeStamp.isValid { t.decodeTimeStamp = t.decodeTimeStamp + far }
        return t
    }
    public func sampleTimingInfos() throws -> [CMSampleTimingInfo] { try done(whether(times.isEmpty, -12736)); return times }
    public func sampleTimingInfo(at i: CMItemIndex) throws -> CMSampleTimingInfo { try done(whether(times.isEmpty, -12736)); guard (0..<count).contains(i) else { throw Error.sampleIndexOutOfRange }; return info(i) }
    public var duration: CMTime { over || times.isEmpty ? .invalid : times.count == 1 ? CMTimeMultiply(times[0].duration, multiplier: Int32(count)) : times.reduce(CMTime.zero) { $0 + $1.duration } }
    /// The earliest there is
    public var presentationTimeStamp: CMTime { over ? .invalid : times.map(\.presentationTimeStamp).filter(\.isValid).min() ?? .invalid }
    public var decodeTimeStamp: CMTime { over ? .invalid : times.first?.decodeTimeStamp ?? .invalid }

    private var speed: Double { (_said[kCMSampleBufferAttachmentKey_SpeedMultiplier as String]?.value as? NSNumber)?.doubleValue ?? 1 }
    private func trim(_ k: CFString) -> CMTime { (_said[k as String]?.value as? CFDictionary).map(CMTimeMakeFromDictionary) ?? .zero }
    private var turned: Bool { (_said[kCMSampleBufferAttachmentKey_Reverse as String]?.value as? NSNumber)?.boolValue ?? false }
    private func slower(_ t: CMTime) -> CMTime { let s = speed; return s == 1 || s == 0 ? t : CMTimeMultiplyByFloat64(t, multiplier: 1 / abs(s)) }
    public var outputDuration: CMTime { slower(duration - trim(kCMSampleBufferAttachmentKey_TrimDurationAtStart) - trim(kCMSampleBufferAttachmentKey_TrimDurationAtEnd)) }
    public var outputPresentationTimeStamp: CMTime { output ?? (turned ? presentationTimeStamp + duration - trim(kCMSampleBufferAttachmentKey_TrimDurationAtEnd) : presentationTimeStamp + trim(kCMSampleBufferAttachmentKey_TrimDurationAtStart)) }
    public var outputDecodeTimeStamp: CMTime { outputPresentationTimeStamp + slower(decodeTimeStamp - presentationTimeStamp) }
    public func setOutputPresentationTimeStamp(_ t: CMTime) throws { if over { throw Error.invalidated }; output = t.isValid ? t : nil }
    public func outputSampleTimingInfos() throws -> [CMSampleTimingInfo] {
        let first = presentationTimeStamp + trim(kCMSampleBufferAttachmentKey_TrimDurationAtStart), out = outputPresentationTimeStamp
        return try sampleTimingInfos().map { t in
            let shown = out + slower(t.presentationTimeStamp - first)
            return CMSampleTimingInfo(duration: slower(t.duration), presentationTimeStamp: shown, decodeTimeStamp: t.decodeTimeStamp.isValid ? shown + slower(t.decodeTimeStamp - t.presentationTimeStamp) : .invalid)
        }
    }

    // MARK: Sounds

    /// The sound in it as buffers, one for each channel where the channels lie apart
    public func withAudioBufferList<R>(blockBufferMemoryAllocator: CFAllocator? = kCFAllocatorDefault, flags: Flags = [], body: (UnsafeMutableAudioBufferListPointer, CMBlockBuffer) throws -> R) throws -> R {
        let (list, held) = try heard()
        defer { free(list.unsafeMutablePointer) }
        return try body(list, held)
    }
    fileprivate func heard() throws -> (UnsafeMutableAudioBufferListPointer, CMBlockBuffer) {
        try done(whether(data == nil, -12731))
        guard let look = format?.audioStreamBasicDescription else { throw Error.invalidMediaTypeForOperation }
        let one = try data!.makeContiguous(), n = look.mFormatFlags & kAudioFormatFlagIsNonInterleaved != 0 && look.mFormatID == kAudioFormatLinearPCM ? max(1, Int(look.mChannelsPerFrame)) : 1
        let list = AudioBufferList.allocate(maximumBuffers: n), size = one.dataLength / n
        try one.withUnsafeMutableBytes { p in for i in 0..<n { list[i] = AudioBuffer(mNumberChannels: n > 1 ? 1 : look.mChannelsPerFrame, mDataByteSize: UInt32(size), mData: p.baseAddress! + i * size) } }
        return (list, one)
    }
    public func setDataBuffer(fromAudioBufferList l: UnsafePointer<AudioBufferList>, blockBufferMemoryAllocator: CFAllocator? = kCFAllocatorDefault, flags: Flags = []) throws {
        let list = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: l)), all = try CMBlockBuffer(length: max(1, list.reduce(0) { $0 + Int($1.mDataByteSize) }), flags: .assureMemoryNow)
        try all.withUnsafeMutableBytes { p in var at = 0; for b in list { if let m = b.mData { (p.baseAddress! + at).copyMemory(from: m, byteCount: Int(b.mDataByteSize)) }; at += Int(b.mDataByteSize) } }
        try setDataBuffer(all)
        ready = .ready
    }
    public func copyPCMData(fromRange r: Range<Int>, into l: UnsafeMutablePointer<AudioBufferList>) throws {
        let (from, held) = try heard(), look = format!.audioStreamBasicDescription!, to = UnsafeMutableAudioBufferListPointer(l)
        defer { free(from.unsafeMutablePointer); withExtendedLifetime(held) {} }
        guard look.mFormatID == kAudioFormatLinearPCM else { throw Error.invalidMediaTypeForOperation }
        guard r.lowerBound >= 0, r.upperBound <= count else { throw Error.sampleIndexOutOfRange }
        let wide = Int(look.mBytesPerFrame)
        guard to.count == from.count, to.allSatisfy({ Int($0.mDataByteSize) >= r.count * wide && $0.mData != nil }) else { throw Error.arrayTooSmall }
        for i in 0..<from.count { to[i].mData!.copyMemory(from: from[i].mData! + r.lowerBound * wide, byteCount: r.count * wide); to[i].mDataByteSize = UInt32(r.count * wide) }
    }
    public func audioStreamPacketDescriptions() throws -> [AudioStreamPacketDescription] { try done(whether(format?.audioStreamBasicDescription == nil, -12741)); return packets }
    public func withUnsafeAudioStreamPacketDescriptions<R>(_ body: (UnsafeBufferPointer<AudioStreamPacketDescription>) throws -> R) throws -> R { try audioStreamPacketDescriptions().withUnsafeBufferPointer(body) }

    // MARK: One by one

    public struct SingleSampleBuffers: RandomAccessCollection {
        let of: CMSampleBuffer
        public var startIndex: Int { 0 }
        public var endIndex: Int { of.count }
        public subscript(i: Int) -> CMSampleBuffer { try! CMSampleBuffer(copying: of, forRange: i..<i + 1) }
    }
    public func singleSampleBuffers() throws -> SingleSampleBuffers {
        try done(whether(count > 1 && (image != nil || sizes.isEmpty && data != nil), -12739))
        return SingleSampleBuffers(of: self)
    }
    /// What is said of each sample by itself, in dictionaries that stay the same ones
    fileprivate func said(_ create: Bool) -> NSArray? {
        lock.lock()
        defer { lock.unlock() }
        if each == nil, create, !over { each = NSArray(array: (0..<count).map { _ in NSMutableDictionary() }) }
        return each
    }
    public struct PerSampleAttachmentsDictionary {
        public struct Key: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue } }
        let of: NSMutableDictionary
        public subscript(k: Key) -> Any? { get { of[k.rawValue] } nonmutating set { of[k.rawValue] = newValue } }
    }
    public struct SampleAttachmentsArray: RandomAccessCollection, MutableCollection {
        let of: NSArray
        public var startIndex: Int { 0 }
        public var endIndex: Int { of.count }
        public subscript(i: Int) -> PerSampleAttachmentsDictionary { get { PerSampleAttachmentsDictionary(of: of[i] as! NSMutableDictionary) } nonmutating set { let d = of[i] as! NSMutableDictionary; if d !== newValue.of { d.setDictionary(newValue.of as! [AnyHashable: Any]) } } }
    }
    public var sampleAttachments: SampleAttachmentsArray { get { SampleAttachmentsArray(of: said(true) ?? []) } set { for (i, d) in newValue.enumerated() { sampleAttachments[i] = d } } }
    public struct AttachmentKey: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue } }
}

// MARK: The same in C

public typealias CMBuffer = CFTypeRef
public func CMSampleBufferGetTypeID() -> CFTypeID { 284 }
public var kCMSampleBufferFlag_AudioBufferList_Assure16ByteAlignment: UInt32 { 1 }
/// What goes wrong in Swift, as C's functions tell it
private func status(_ body: () throws -> Void) -> OSStatus { do { try body(); return 0 } catch { return OSStatus((error as NSError).code) } }
private func list<T>(_ p: UnsafePointer<T>?, _ n: Int) -> [T] { p.map { Array(UnsafeBufferPointer(start: $0, count: n)) } ?? [] }
/// As many as there are into memory that may be too small for them: then only how many
private func fill<T>(_ all: [T], _ room: Int, _ out: UnsafeMutablePointer<T>?, _ needed: UnsafeMutablePointer<CMItemCount>?) -> OSStatus {
    needed?.pointee = all.count
    guard let out else { return 0 }
    guard room >= all.count else { return -12737 }
    for (i, x) in all.enumerated() { out[i] = x }
    return 0
}
public func CMSampleBufferCreate(allocator: CFAllocator?, dataBuffer: CMBlockBuffer?, dataReady: Bool, makeDataReadyCallback: CMSampleBufferMakeDataReadyCallback?, refcon: UnsafeMutableRawPointer?, formatDescription: CMFormatDescription?, sampleCount: CMItemCount, sampleTimingEntryCount: CMItemCount, sampleTimingArray: UnsafePointer<CMSampleTimingInfo>?, sampleSizeEntryCount: CMItemCount, sampleSizeArray: UnsafePointer<Int>?, sampleBufferOut: UnsafeMutablePointer<CMSampleBuffer?>) -> OSStatus {
    CMSampleBufferCreateWithMakeDataReadyHandler(allocator, dataBuffer, dataReady, formatDescription, sampleCount, sampleTimingEntryCount, sampleTimingArray, sampleSizeEntryCount, sampleSizeArray, sampleBufferOut, makeDataReadyCallback.map { f in { f($0, refcon) } })
}
public func CMSampleBufferCreateReady(allocator: CFAllocator?, dataBuffer: CMBlockBuffer?, formatDescription: CMFormatDescription?, sampleCount: CMItemCount, sampleTimingEntryCount: CMItemCount, sampleTimingArray: UnsafePointer<CMSampleTimingInfo>?, sampleSizeEntryCount: CMItemCount, sampleSizeArray: UnsafePointer<Int>?, sampleBufferOut: UnsafeMutablePointer<CMSampleBuffer?>) -> OSStatus {
    CMSampleBufferCreateWithMakeDataReadyHandler(allocator, dataBuffer, true, formatDescription, sampleCount, sampleTimingEntryCount, sampleTimingArray, sampleSizeEntryCount, sampleSizeArray, sampleBufferOut, nil)
}
public func CMSampleBufferCreateWithMakeDataReadyHandler(_ allocator: CFAllocator?, _ dataBuffer: CMBlockBuffer?, _ dataReady: Bool, _ formatDescription: CMFormatDescription?, _ n: CMItemCount, _ times: CMItemCount, _ timing: UnsafePointer<CMSampleTimingInfo>?, _ sizes: CMItemCount, _ size: UnsafePointer<Int>?, _ out: UnsafeMutablePointer<CMSampleBuffer?>, _ make: CMSampleBufferMakeDataReadyHandler?) -> OSStatus {
    if CMSampleBuffer.wrong(n, times, sizes) { return -12738 }
    out.pointee = CMSampleBuffer(data: dataBuffer, ready: dataReady, formatDescription, n, list(timing, times), list(size, sizes), make: make.map { f in { try done(f($0)) } })
    return 0
}
public func CMSampleBufferCreateForImageBuffer(allocator: CFAllocator?, imageBuffer: CVImageBuffer, dataReady: Bool, makeDataReadyCallback: CMSampleBufferMakeDataReadyCallback?, refcon: UnsafeMutableRawPointer?, formatDescription: CMVideoFormatDescription, sampleTiming: UnsafePointer<CMSampleTimingInfo>, sampleBufferOut: UnsafeMutablePointer<CMSampleBuffer?>) -> OSStatus {
    CMSampleBufferCreateForImageBufferWithMakeDataReadyHandler(allocator, imageBuffer, dataReady, formatDescription, sampleTiming, sampleBufferOut, makeDataReadyCallback.map { f in { f($0, refcon) } })
}
public func CMSampleBufferCreateForImageBufferWithMakeDataReadyHandler(_ allocator: CFAllocator?, _ imageBuffer: CVImageBuffer, _ dataReady: Bool, _ formatDescription: CMVideoFormatDescription, _ timing: UnsafePointer<CMSampleTimingInfo>, _ out: UnsafeMutablePointer<CMSampleBuffer?>, _ make: CMSampleBufferMakeDataReadyHandler?) -> OSStatus {
    guard CMVideoFormatDescriptionMatchesImageBuffer(formatDescription, imageBuffer: imageBuffer) else { return -12743 }
    out.pointee = CMSampleBuffer(data: nil, image: imageBuffer, ready: dataReady, formatDescription, 1, [timing.pointee], [], make: make.map { f in { try done(f($0)) } })
    return 0
}
public func CMSampleBufferCreateReadyWithImageBuffer(allocator: CFAllocator?, imageBuffer: CVImageBuffer, formatDescription: CMVideoFormatDescription, sampleTiming: UnsafePointer<CMSampleTimingInfo>, sampleBufferOut: UnsafeMutablePointer<CMSampleBuffer?>) -> OSStatus { CMSampleBufferCreateForImageBufferWithMakeDataReadyHandler(allocator, imageBuffer, true, formatDescription, sampleTiming, sampleBufferOut, nil) }
public func CMAudioSampleBufferCreateWithPacketDescriptionsAndMakeDataReadyHandler(_ allocator: CFAllocator?, _ dataBuffer: CMBlockBuffer?, _ dataReady: Bool, _ formatDescription: CMFormatDescription, _ n: CMItemCount, _ at: CMTime, _ packets: UnsafePointer<AudioStreamPacketDescription>?, _ out: UnsafeMutablePointer<CMSampleBuffer?>, _ make: CMSampleBufferMakeDataReadyHandler?) -> OSStatus {
    status { out.pointee = try CMSampleBuffer(dataBuffer: dataBuffer, dataReady: dataReady, formatDescription: formatDescription, numSamples: n, presentationTimeStamp: at, packetDescriptions: list(packets, n), makeDataReadyHandler: make.map { f in { try done(f($0)) } }) }
}
public func CMAudioSampleBufferCreateWithPacketDescriptions(allocator: CFAllocator?, dataBuffer: CMBlockBuffer?, dataReady: Bool, makeDataReadyCallback: CMSampleBufferMakeDataReadyCallback?, refcon: UnsafeMutableRawPointer?, formatDescription: CMFormatDescription, sampleCount: CMItemCount, presentationTimeStamp: CMTime, packetDescriptions: UnsafePointer<AudioStreamPacketDescription>?, sampleBufferOut: UnsafeMutablePointer<CMSampleBuffer?>) -> OSStatus {
    CMAudioSampleBufferCreateWithPacketDescriptionsAndMakeDataReadyHandler(allocator, dataBuffer, dataReady, formatDescription, sampleCount, presentationTimeStamp, packetDescriptions, sampleBufferOut, makeDataReadyCallback.map { f in { f($0, refcon) } })
}
public func CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: CFAllocator?, dataBuffer: CMBlockBuffer, formatDescription: CMFormatDescription, sampleCount: CMItemCount, presentationTimeStamp: CMTime, packetDescriptions: UnsafePointer<AudioStreamPacketDescription>?, sampleBufferOut: UnsafeMutablePointer<CMSampleBuffer?>) -> OSStatus {
    CMAudioSampleBufferCreateWithPacketDescriptionsAndMakeDataReadyHandler(allocator, dataBuffer, true, formatDescription, sampleCount, presentationTimeStamp, packetDescriptions, sampleBufferOut, nil)
}
public func CMSampleBufferCreateCopy(allocator: CFAllocator?, sampleBuffer s: CMSampleBuffer, sampleBufferOut out: UnsafeMutablePointer<CMSampleBuffer?>) -> OSStatus { status { out.pointee = try CMSampleBuffer(copying: s) } }
public func CMSampleBufferCreateCopyWithNewTiming(allocator: CFAllocator?, sampleBuffer s: CMSampleBuffer, sampleTimingEntryCount n: CMItemCount, sampleTimingArray: UnsafePointer<CMSampleTimingInfo>?, sampleBufferOut out: UnsafeMutablePointer<CMSampleBuffer?>) -> OSStatus { status { out.pointee = try CMSampleBuffer(copying: s, withNewTiming: list(sampleTimingArray, n)) } }
public func CMSampleBufferCopySampleBufferForRange(allocator: CFAllocator?, sampleBuffer s: CMSampleBuffer, sampleRange r: CFRange, sampleBufferOut out: UnsafeMutablePointer<CMSampleBuffer?>) -> OSStatus { r.location < 0 || r.length < 0 ? -12734 : status { out.pointee = try CMSampleBuffer(copying: s, forRange: r.location..<r.location + r.length) } }
public func CMSampleBufferDataIsReady(_ s: CMSampleBuffer) -> Bool { s.isValid && s.dataReadiness == .ready }
public func CMSampleBufferSetDataReady(_ s: CMSampleBuffer) -> OSStatus { status { try s.setDataReadiness(.ready) } }
public func CMSampleBufferSetDataFailed(_ s: CMSampleBuffer, status c: OSStatus) -> OSStatus { status { try s.setDataReadiness(.failed(c)) } }
public func CMSampleBufferHasDataFailed(_ s: CMSampleBuffer, statusOut: UnsafeMutablePointer<OSStatus>?) -> Bool { guard case .failed(let c) = s.dataReadiness else { return false }; statusOut?.pointee = c; return true }
public func CMSampleBufferMakeDataReady(_ s: CMSampleBuffer) -> OSStatus { status { try s.makeDataReady() } }
public func CMSampleBufferTrackDataReadiness(_ s: CMSampleBuffer, sampleBufferToTrack o: CMSampleBuffer) -> OSStatus { status { try s.trackDataReadiness(o) } }
public func CMSampleBufferSetInvalidateHandler(_ s: CMSampleBuffer, invalidateHandler f: @escaping CMSampleBufferInvalidateHandler) -> OSStatus { status { try s.setInvalidateHandler(f) } }
public func CMSampleBufferSetInvalidateCallback(_ s: CMSampleBuffer, callback f: @escaping CMSampleBufferInvalidateCallback, refcon: UInt64) -> OSStatus { status { try s.setInvalidateHandler { f($0, refcon) } } }
public func CMSampleBufferInvalidate(_ s: CMSampleBuffer) -> OSStatus { status { try s.invalidate() } }
public func CMSampleBufferIsValid(_ s: CMSampleBuffer) -> Bool { s.isValid }
public func CMSampleBufferGetNumSamples(_ s: CMSampleBuffer) -> CMItemCount { s.numSamples }
public func CMSampleBufferGetTotalSampleSize(_ s: CMSampleBuffer) -> Int { s.totalSampleSize }
public func CMSampleBufferGetSampleSize(_ s: CMSampleBuffer, at i: CMItemIndex) -> Int { s.sampleSize(at: i) }
public func CMSampleBufferGetSampleSizeArray(_ s: CMSampleBuffer, entryCount: CMItemCount, arrayToFill: UnsafeMutablePointer<Int>?, entriesNeededOut: UnsafeMutablePointer<CMItemCount>?) -> OSStatus { status { try done(fill(s.sampleSizes(), entryCount, arrayToFill, entriesNeededOut)) } }
public func CMSampleBufferGetDuration(_ s: CMSampleBuffer) -> CMTime { s.duration }
public func CMSampleBufferGetPresentationTimeStamp(_ s: CMSampleBuffer) -> CMTime { s.presentationTimeStamp }
public func CMSampleBufferGetDecodeTimeStamp(_ s: CMSampleBuffer) -> CMTime { s.decodeTimeStamp }
public func CMSampleBufferGetOutputDuration(_ s: CMSampleBuffer) -> CMTime { s.outputDuration }
public func CMSampleBufferGetOutputDecodeTimeStamp(_ s: CMSampleBuffer) -> CMTime { s.outputDecodeTimeStamp }
public func CMSampleBufferGetOutputPresentationTimeStamp(_ s: CMSampleBuffer) -> CMTime { s.outputPresentationTimeStamp }
public func CMSampleBufferSetOutputPresentationTimeStamp(_ s: CMSampleBuffer, newValue t: CMTime) -> OSStatus { status { try s.setOutputPresentationTimeStamp(t) } }
public func CMSampleBufferGetSampleTimingInfo(_ s: CMSampleBuffer, at i: CMItemIndex, timingInfoOut: UnsafeMutablePointer<CMSampleTimingInfo>) -> OSStatus { status { timingInfoOut.pointee = try s.sampleTimingInfo(at: i) } }
public func CMSampleBufferGetSampleTimingInfoArray(_ s: CMSampleBuffer, entryCount: CMItemCount, arrayToFill: UnsafeMutablePointer<CMSampleTimingInfo>?, entriesNeededOut: UnsafeMutablePointer<CMItemCount>?) -> OSStatus { status { try done(fill(s.sampleTimingInfos(), entryCount, arrayToFill, entriesNeededOut)) } }
public func CMSampleBufferGetOutputSampleTimingInfoArray(_ s: CMSampleBuffer, entryCount: CMItemCount, arrayToFill: UnsafeMutablePointer<CMSampleTimingInfo>?, entriesNeededOut: UnsafeMutablePointer<CMItemCount>?) -> OSStatus { status { try done(fill(s.outputSampleTimingInfos(), entryCount, arrayToFill, entriesNeededOut)) } }
public func CMSampleBufferGetFormatDescription(_ s: CMSampleBuffer) -> CMFormatDescription? { s.formatDescription }
public func CMSampleBufferGetImageBuffer(_ s: CMSampleBuffer) -> CVImageBuffer? { s.imageBuffer }
public func CMSampleBufferGetDataBuffer(_ s: CMSampleBuffer) -> CMBlockBuffer? { s.dataBuffer }
public func CMSampleBufferSetDataBuffer(_ s: CMSampleBuffer, newValue d: CMBlockBuffer) -> OSStatus { status { try s.setDataBuffer(d) } }
public func CMSampleBufferGetSampleAttachmentsArray(_ s: CMSampleBuffer, createIfNecessary: Bool) -> CFArray? { s.said(createIfNecessary) }
public func CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(_ s: CMSampleBuffer, bufferListSizeNeededOut: UnsafeMutablePointer<Int>?, bufferListOut: UnsafeMutablePointer<AudioBufferList>?, bufferListSize: Int, blockBufferAllocator: CFAllocator?, blockBufferMemoryAllocator: CFAllocator?, flags: UInt32, blockBufferOut: UnsafeMutablePointer<CMBlockBuffer?>?) -> OSStatus {
    status {
        let (l, held) = try s.heard(), size = AudioBufferList.sizeInBytes(maximumBuffers: l.count)
        defer { free(l.unsafeMutablePointer) }
        bufferListSizeNeededOut?.pointee = size
        guard let out = bufferListOut else { return }
        if bufferListSize < size { throw CMSampleBuffer.Error.arrayTooSmall }
        UnsafeMutableRawPointer(out).copyMemory(from: l.unsafeMutablePointer, byteCount: size)
        blockBufferOut?.pointee = held
    }
}
public func CMSampleBufferSetDataBufferFromAudioBufferList(_ s: CMSampleBuffer, blockBufferAllocator: CFAllocator?, blockBufferMemoryAllocator: CFAllocator?, flags: UInt32, bufferList: UnsafePointer<AudioBufferList>) -> OSStatus { status { try s.setDataBuffer(fromAudioBufferList: bufferList) } }
public func CMSampleBufferCopyPCMDataIntoAudioBufferList(_ s: CMSampleBuffer, at: Int32, frameCount n: Int32, into l: UnsafeMutablePointer<AudioBufferList>) -> OSStatus { at < 0 || n < 0 ? -12734 : status { try s.copyPCMData(fromRange: Int(at)..<Int(at) + Int(n), into: l) } }
public func CMSampleBufferGetAudioStreamPacketDescriptions(_ s: CMSampleBuffer, allocatedSize: Int, packetDescriptionsOut: UnsafeMutablePointer<AudioStreamPacketDescription>?, packetDescriptionsSizeNeededOut: UnsafeMutablePointer<Int>?) -> OSStatus {
    status {
        let all = try s.audioStreamPacketDescriptions(), one = MemoryLayout<AudioStreamPacketDescription>.stride
        packetDescriptionsSizeNeededOut?.pointee = all.count * one
        try done(fill(all, allocatedSize / one, packetDescriptionsOut, nil))
    }
}
/// The pointer is good for as long as what it is of: that is kept with it.
public func CMSampleBufferGetAudioStreamPacketDescriptionsPtr(_ s: CMSampleBuffer, packetDescriptionsPointerOut: UnsafeMutablePointer<UnsafePointer<AudioStreamPacketDescription>?>?, sizeOut: UnsafeMutablePointer<Int>?) -> OSStatus {
    status {
        let all = try s.audioStreamPacketDescriptions()
        sizeOut?.pointee = all.count * MemoryLayout<AudioStreamPacketDescription>.stride
        packetDescriptionsPointerOut?.pointee = all.isEmpty ? nil : s.lastingPackets(all)
    }
}
extension CMSampleBuffer {
    fileprivate func lastingPackets(_ all: [AudioStreamPacketDescription]) -> UnsafePointer<AudioStreamPacketDescription> {
        if let b = objc_getAssociatedObject(self, &packetsKey) as? CMBlockBuffer, let p = b.pieces.first?.block.at { return UnsafePointer(p.assumingMemoryBound(to: AudioStreamPacketDescription.self)) }
        let b = CMBlockBuffer(all.withUnsafeBytes { Data($0) })
        objc_setAssociatedObject(self, &packetsKey, b, .OBJC_ASSOCIATION_RETAIN)
        return UnsafePointer(b.pieces[0].block.at!.assumingMemoryBound(to: AudioStreamPacketDescription.self))
    }
}
nonisolated(unsafe) private var packetsKey: UInt8 = 0
public func CMSampleBufferCallBlockForEachSample(_ s: CMSampleBuffer, _ f: (CMSampleBuffer, CMItemCount) -> OSStatus) -> OSStatus { status { for (i, one) in try s.singleSampleBuffers().enumerated() { try done(f(one, i)) } } }
public func CMSampleBufferCallForEachSample(_ s: CMSampleBuffer, callback f: (CMSampleBuffer, CMItemCount, UnsafeMutableRawPointer?) -> OSStatus, refcon: UnsafeMutableRawPointer?) -> OSStatus { CMSampleBufferCallBlockForEachSample(s) { f($0, $1, refcon) } }
