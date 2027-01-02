@_exported import AudioToolbox
@_exported import CoreVideo

@_foreign public struct CMTimeFlags: OptionSet, Sendable, Hashable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let valid = Self(rawValue: 1), hasBeenRounded = Self(rawValue: 2), positiveInfinity = Self(rawValue: 4), negativeInfinity = Self(rawValue: 8), indefinite = Self(rawValue: 16) }
public typealias CMPersistentTrackID = Int32
public typealias CMTimeValue = Int64
public typealias CMTimeScale = Int32
@_foreign public struct CMTime: Hashable, Comparable, Sendable {
    public var value: CMTimeValue, timescale: CMTimeScale, flags: CMTimeFlags, epoch: Int64
    public init() { (value, timescale, flags, epoch) = (0, 0, [], 0) }
    public init(value: CMTimeValue, timescale: CMTimeScale, flags: CMTimeFlags = .valid, epoch: Int64 = 0) { (self.value, self.timescale, self.flags, self.epoch) = (value, timescale, flags, epoch) }
    public init(seconds: Double, preferredTimescale t: CMTimeScale) { self.init(value: CMTimeValue((seconds * Double(t)).rounded()), timescale: t) }
    public static let zero = Self(value: 0, timescale: 1), invalid = Self(), indefinite = Self(value: 0, timescale: 0, flags: [.valid, .indefinite]), positiveInfinity = Self(value: 0, timescale: 0, flags: [.valid, .positiveInfinity]), negativeInfinity = Self(value: 0, timescale: 0, flags: [.valid, .negativeInfinity])
    public var isValid: Bool { flags.contains(.valid) }
    public var isIndefinite: Bool { flags.contains(.indefinite) }
    public var isNumeric: Bool { isValid && flags.isDisjoint(with: [.indefinite, .positiveInfinity, .negativeInfinity]) }
    public var seconds: Double { isNumeric ? Double(value) / Double(timescale) : flags.contains(.positiveInfinity) ? .infinity : flags.contains(.negativeInfinity) ? -.infinity : .nan }
    public static func == (a: Self, b: Self) -> Bool { a.isNumeric && b.isNumeric ? a.value.multipliedFullWidth(by: Int64(b.timescale)) == b.value.multipliedFullWidth(by: Int64(a.timescale)) : a.flags == b.flags }
    public func hash(into h: inout Hasher) { h.combine(seconds) }
    public static func < (a: Self, b: Self) -> Bool { a.seconds < b.seconds }
    private static func sum(_ a: Self, _ b: Self, _ k: Int64) -> Self { a.timescale == b.timescale ? Self(value: a.value + k * b.value, timescale: a.timescale) : Self(value: a.value * Int64(b.timescale) + k * b.value * Int64(a.timescale), timescale: a.timescale * b.timescale) }
    public static func + (a: Self, b: Self) -> Self { sum(a, b, 1) }
    public static func - (a: Self, b: Self) -> Self { sum(a, b, -1) }
}
public func CMTimeGetSeconds(_ t: CMTime) -> Double { t.seconds }
public func CMTimeMake(value: Int64, timescale: Int32) -> CMTime { CMTime(value: value, timescale: timescale) }
public func CMTimeMakeWithSeconds(_ s: Double, preferredTimescale t: Int32) -> CMTime { CMTime(seconds: s, preferredTimescale: t) }
public func CMClockGetTime(_ c: CMClock) -> CMTime { CMTime(seconds: ProcessInfo.processInfo.systemUptime, preferredTimescale: 1_000_000_000) }
public final class CMClock: NSObject, @unchecked Sendable { public static let hostTimeClock = CMClock() }
public func CMClockGetHostTimeClock() -> CMClock { .hostTimeClock }
@_foreign public struct CMTimeRange: Hashable, Sendable { public var start: CMTime, duration: CMTime; public static let invalid = CMTimeRange(start: .invalid, duration: .invalid); public var isValid: Bool { start.isValid && duration.isValid && duration.epoch == 0 && duration.value >= 0 }; public init(start: CMTime = .zero, duration: CMTime = .zero) { (self.start, self.duration) = (start, duration) }; public var end: CMTime { start + duration }; public static let zero = Self() }

public typealias FourCharCode = UInt32
public typealias CMMediaType = FourCharCode
public typealias CMVideoCodecType = FourCharCode
public let kCMMediaType_Video: CMMediaType = 0x76696465, kCMMediaType_Audio: CMMediaType = 0x736F756E, kCMVideoCodecType_H264: CMVideoCodecType = 0x61766331, kCMVideoCodecType_HEVC: CMVideoCodecType = 0x68766331, kCMVideoCodecType_VP9: CMVideoCodecType = 0x76703039, kCMVideoCodecType_AV1: CMVideoCodecType = 0x61763031, kCMVideoCodecType_AppleProRes422: CMVideoCodecType = 0x6170636E
@_foreign public struct CMVideoDimensions: Hashable, Sendable { public var width: Int32, height: Int32; public init(width: Int32 = 0, height: Int32 = 0) { (self.width, self.height) = (width, height) } }
public class CMFormatDescription: NSObject, @unchecked Sendable {
    fileprivate var sound: UnsafePointer<AudioStreamBasicDescription>?
    deinit { sound?.deallocate() }
    public let mediaType: UInt32, subtype: UInt32, dimensions: CMVideoDimensions
    public init(mediaType: UInt32, subtype: UInt32, dimensions: CMVideoDimensions = CMVideoDimensions()) { (self.mediaType, self.subtype, self.dimensions) = (mediaType, subtype, dimensions) }
}
public typealias CMVideoFormatDescription = CMFormatDescription
public typealias CMAudioFormatDescription = CMFormatDescription
public func CMFormatDescriptionGetMediaSubType(_ d: CMFormatDescription) -> FourCharCode { d.subtype }
public func CMFormatDescriptionGetMediaType(_ d: CMFormatDescription) -> CMMediaType { d.mediaType }
public func CMVideoFormatDescriptionGetDimensions(_ d: CMVideoFormatDescription) -> CMVideoDimensions { d.dimensions }
public func CMVideoFormatDescriptionCreateForImageBuffer(allocator: CFAllocator?, imageBuffer b: CVImageBuffer, formatDescriptionOut out: UnsafeMutablePointer<CMVideoFormatDescription?>) -> OSStatus { out.pointee = CMFormatDescription(mediaType: kCMMediaType_Video, subtype: CVPixelBufferGetPixelFormatType(b), dimensions: CMVideoDimensions(width: Int32(CVPixelBufferGetWidth(b)), height: Int32(CVPixelBufferGetHeight(b)))); return 0 }
public func CMVideoFormatDescriptionMatchesImageBuffer(_ d: CMVideoFormatDescription, imageBuffer b: CVImageBuffer) -> Bool { d.subtype == CVPixelBufferGetPixelFormatType(b) && Int(d.dimensions.width) == CVPixelBufferGetWidth(b) && Int(d.dimensions.height) == CVPixelBufferGetHeight(b) }
@_foreign public struct CMSampleTimingInfo: Sendable { public var duration: CMTime, presentationTimeStamp: CMTime, decodeTimeStamp: CMTime; public init(duration: CMTime = .invalid, presentationTimeStamp: CMTime = .invalid, decodeTimeStamp: CMTime = .invalid) { (self.duration, self.presentationTimeStamp, self.decodeTimeStamp) = (duration, presentationTimeStamp, decodeTimeStamp) } }
public final class CMSampleBuffer: NSObject, @unchecked Sendable { public let imageBuffer: CVImageBuffer?, formatDescription: CMFormatDescription?, timing: CMSampleTimingInfo; init(_ b: CVImageBuffer?, _ f: CMFormatDescription?, _ t: CMSampleTimingInfo) { (imageBuffer, formatDescription, timing) = (b, f, t) }; public var presentationTimeStamp: CMTime { timing.presentationTimeStamp }; fileprivate let said = NSArray(object: NSMutableDictionary()) }
public func CMSampleBufferCreateReadyWithImageBuffer(allocator: CFAllocator?, imageBuffer: CVImageBuffer, formatDescription: CMVideoFormatDescription, sampleTiming: UnsafePointer<CMSampleTimingInfo>, sampleBufferOut out: UnsafeMutablePointer<CMSampleBuffer?>) -> OSStatus { out.pointee = CMSampleBuffer(imageBuffer, formatDescription, sampleTiming.pointee); return 0 }
public func CMSampleBufferGetImageBuffer(_ s: CMSampleBuffer) -> CVImageBuffer? { s.imageBuffer }
public func CMSampleBufferGetPresentationTimeStamp(_ s: CMSampleBuffer) -> CMTime { s.presentationTimeStamp }
public func CMSampleBufferGetSampleAttachmentsArray(_ s: CMSampleBuffer, createIfNecessary: Bool) -> CFArray? { s.said }
public let kCMSampleAttachmentKey_DisplayImmediately: CFString = "DisplayImmediately"

public func CMAudioFormatDescriptionGetStreamBasicDescription(_ d: CMAudioFormatDescription) -> UnsafePointer<AudioStreamBasicDescription>? { d.sound }
public func CMAudioFormatDescriptionCreate(allocator: CFAllocator?, asbd: UnsafePointer<AudioStreamBasicDescription>, layoutSize: Int, layout: UnsafeRawPointer?, magicCookieSize: Int, magicCookie: UnsafeRawPointer?, extensions: CFDictionary?, formatDescriptionOut out: UnsafeMutablePointer<CMAudioFormatDescription?>) -> OSStatus {
    let made = CMFormatDescription(mediaType: kCMMediaType_Audio, subtype: asbd.pointee.mFormatID), kept = UnsafeMutablePointer<AudioStreamBasicDescription>.allocate(capacity: 1)
    kept.initialize(to: asbd.pointee)
    made.sound = UnsafePointer(kept)
    out.pointee = made
    return 0
}

/// The bytes of a piece of a film. None is read here, so none has any.
public final class CMBlockBuffer: NSObject, @unchecked Sendable { let data: Data; init(_ d: Data) { data = d } }
public let kCMBlockBufferNoErr: OSStatus = 0
public func CMSampleBufferGetDataBuffer(_ s: CMSampleBuffer) -> CMBlockBuffer? { nil }
public func CMBlockBufferGetDataLength(_ b: CMBlockBuffer) -> Int { b.data.count }
public func CMBlockBufferCopyDataBytes(_ b: CMBlockBuffer, atOffset at: Int, dataLength n: Int, destination: UnsafeMutableRawPointer) -> OSStatus {
    guard at >= 0, n >= 0, at + n <= b.data.count else { return -12705 }
    b.data.copyBytes(to: UnsafeMutableRawBufferPointer(start: destination, count: n), from: at..<at + n)
    return 0
}
