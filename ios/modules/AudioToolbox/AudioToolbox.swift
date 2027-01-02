@_exported import Foundation

public typealias AudioFormatID = UInt32
public typealias AudioFormatFlags = UInt32
public typealias AudioFileTypeID = UInt32
public let kAudioFormatLinearPCM: AudioFormatID = 0x6C70636D, kAudioFormatMPEG4AAC: AudioFormatID = 0x61616320, kAudioFormatMPEGLayer3: AudioFormatID = 0x2E6D7033, kAudioFormatFLAC: AudioFormatID = 0x666C6163, kAudioFormatOpus: AudioFormatID = 0x6F707573, kAudioFormatAppleLossless: AudioFormatID = 0x616C6163, kAudioFormatAC3: AudioFormatID = 0x61632D33, kAudioFormatEnhancedAC3: AudioFormatID = 0x65632D33, kAudioFormatULaw: AudioFormatID = 0x756C6177, kAudioFormatALaw: AudioFormatID = 0x616C6177, kAudioFormatMPEG4AAC_HE: AudioFormatID = 0x61616368, kAudioFormatMPEG4AAC_HE_V2: AudioFormatID = 0x61616370, kAudioFormatAMR: AudioFormatID = 0x73616D72, kAudioFormatMPEGLayer1: AudioFormatID = 0x2E6D7031, kAudioFormatMPEGLayer2: AudioFormatID = 0x2E6D7032
public let kAudioFormatFlagIsFloat: AudioFormatFlags = 1, kAudioFormatFlagIsBigEndian: AudioFormatFlags = 2, kAudioFormatFlagIsSignedInteger: AudioFormatFlags = 4, kAudioFormatFlagIsPacked: AudioFormatFlags = 8, kAudioFormatFlagIsNonInterleaved: AudioFormatFlags = 32, kAudioFormatFlagsNativeFloatPacked: AudioFormatFlags = 9
@_foreign public struct AudioStreamBasicDescription: Sendable, Equatable {
    public var mSampleRate: Double = 0, mFormatID: AudioFormatID = 0, mFormatFlags: AudioFormatFlags = 0, mBytesPerPacket: UInt32 = 0, mFramesPerPacket: UInt32 = 0, mBytesPerFrame: UInt32 = 0, mChannelsPerFrame: UInt32 = 0, mBitsPerChannel: UInt32 = 0, mReserved: UInt32 = 0
    public init() {}
    public init(mSampleRate: Double, mFormatID: AudioFormatID, mFormatFlags: AudioFormatFlags, mBytesPerPacket: UInt32, mFramesPerPacket: UInt32, mBytesPerFrame: UInt32, mChannelsPerFrame: UInt32, mBitsPerChannel: UInt32, mReserved: UInt32) { (self.mSampleRate, self.mFormatID, self.mFormatFlags, self.mBytesPerPacket, self.mFramesPerPacket, self.mBytesPerFrame, self.mChannelsPerFrame, self.mBitsPerChannel, self.mReserved) = (mSampleRate, mFormatID, mFormatFlags, mBytesPerPacket, mFramesPerPacket, mBytesPerFrame, mChannelsPerFrame, mBitsPerChannel, mReserved) }
}
@_foreign public struct AudioBuffer { public var mNumberChannels: UInt32 = 0, mDataByteSize: UInt32 = 0, mData: UnsafeMutableRawPointer?; public init() {}; public init(mNumberChannels: UInt32, mDataByteSize: UInt32, mData: UnsafeMutableRawPointer?) { (self.mNumberChannels, self.mDataByteSize, self.mData) = (mNumberChannels, mDataByteSize, mData) } }
@_foreign public struct AudioBufferList { public var mNumberBuffers: UInt32 = 0, mBuffers = AudioBuffer(); public init() {}; public init(mNumberBuffers: UInt32, mBuffers: AudioBuffer) { (self.mNumberBuffers, self.mBuffers) = (mNumberBuffers, mBuffers) } }

public final class AudioFileOwn {}
public final class ExtAudioFileOwn {}
public typealias AudioFileID = OpaquePointer
public typealias ExtAudioFileRef = OpaquePointer
public typealias AudioFile_ReadProc = @convention(c) (UnsafeMutableRawPointer, Int64, UInt32, UnsafeMutableRawPointer, UnsafeMutablePointer<UInt32>) -> OSStatus
public typealias AudioFile_WriteProc = @convention(c) (UnsafeMutableRawPointer, Int64, UInt32, UnsafeRawPointer, UnsafeMutablePointer<UInt32>) -> OSStatus
public typealias AudioFile_GetSizeProc = @convention(c) (UnsafeMutableRawPointer) -> Int64
public typealias AudioFile_SetSizeProc = @convention(c) (UnsafeMutableRawPointer, Int64) -> OSStatus
public let kExtAudioFileProperty_ClientDataFormat: UInt32 = 0x63666D74, kExtAudioFileProperty_FileDataFormat: UInt32 = 0x66666D74, kExtAudioFileProperty_FileLengthFrames: UInt32 = 0x2366726D
public func AudioFileOpenWithCallbacks(_ on: UnsafeMutableRawPointer, _ read: AudioFile_ReadProc, _ write: AudioFile_WriteProc?, _ size: AudioFile_GetSizeProc, _ resize: AudioFile_SetSizeProc?, _ hint: AudioFileTypeID, _ out: UnsafeMutablePointer<AudioFileID?>) -> OSStatus { unready("reading a file of sound") }
@discardableResult public func AudioFileClose(_ f: AudioFileID) -> OSStatus { 0 }
public func ExtAudioFileWrapAudioFileID(_ f: AudioFileID, _ writes: Bool, _ out: UnsafeMutablePointer<ExtAudioFileRef?>) -> OSStatus { unready("reading a file of sound") }
@discardableResult public func ExtAudioFileDispose(_ f: ExtAudioFileRef) -> OSStatus { 0 }
public func ExtAudioFileSetProperty(_ f: ExtAudioFileRef, _ p: UInt32, _ size: UInt32, _ v: UnsafeRawPointer) -> OSStatus { unready("reading a file of sound") }
public func ExtAudioFileGetProperty(_ f: ExtAudioFileRef, _ p: UInt32, _ size: UnsafeMutablePointer<UInt32>, _ v: UnsafeMutableRawPointer) -> OSStatus { unready("reading a file of sound") }
public func ExtAudioFileRead(_ f: ExtAudioFileRef, _ frames: UnsafeMutablePointer<UInt32>, _ into: UnsafeMutablePointer<AudioBufferList>) -> OSStatus { unready("reading a file of sound") }
public typealias SystemSoundID = UInt32
public let kSystemSoundID_Vibrate: SystemSoundID = 4095
public func AudioServicesPlaySystemSound(_ s: SystemSoundID) {}
public func AudioServicesPlayAlertSound(_ s: SystemSoundID) {}
/// Nobody hears one, so it is over at once.
public func AudioServicesPlaySystemSoundWithCompletion(_ s: SystemSoundID, _ f: (() -> Void)?) { if let f { DispatchQueue.main.async { f() } } }
public func AudioServicesPlayAlertSoundWithCompletion(_ s: SystemSoundID, _ f: (() -> Void)?) { AudioServicesPlaySystemSoundWithCompletion(s, f) }
nonisolated(unsafe) private var sounds: SystemSoundID = 4096
public func AudioServicesCreateSystemSoundID(_ u: CFURL, _ out: UnsafeMutablePointer<SystemSoundID>) -> OSStatus {
    guard let p = (u as URL).path as String?, FileManager.default.fileExists(atPath: p) else { out.pointee = 0; return -43 }
    sounds += 1
    out.pointee = sounds
    return 0
}
@discardableResult public func AudioServicesDisposeSystemSoundID(_ s: SystemSoundID) -> OSStatus { 0 }

// MARK: What goes to and fro in a callback

/// The buffers of a list, which lie behind each other after their number
public struct UnsafeMutableAudioBufferListPointer: MutableCollection, RandomAccessCollection, @unchecked Sendable {
    public var unsafeMutablePointer: UnsafeMutablePointer<AudioBufferList>
    public var unsafePointer: UnsafePointer<AudioBufferList> { UnsafePointer(unsafeMutablePointer) }
    public init(_ p: UnsafeMutablePointer<AudioBufferList>) { unsafeMutablePointer = p }
    public init?(_ p: UnsafeMutablePointer<AudioBufferList>?) { guard let p else { return nil }; unsafeMutablePointer = p }
    private var first: UnsafeMutablePointer<AudioBuffer> { (UnsafeMutableRawPointer(unsafeMutablePointer) + MemoryLayout<AudioBufferList>.offset(of: \.mBuffers)!).assumingMemoryBound(to: AudioBuffer.self) }
    public var count: Int { get { Int(unsafeMutablePointer.pointee.mNumberBuffers) } nonmutating set { unsafeMutablePointer.pointee.mNumberBuffers = UInt32(newValue) } }
    public var startIndex: Int { 0 }
    public var endIndex: Int { count }
    public subscript(i: Int) -> AudioBuffer { get { first[i] } nonmutating set { first[i] = newValue } }
}
extension AudioBufferList {
    public static func sizeInBytes(maximumBuffers n: Int) -> Int { MemoryLayout<AudioBufferList>.size + (n - 1) * MemoryLayout<AudioBuffer>.stride }
    public static func allocate(maximumBuffers n: Int) -> UnsafeMutableAudioBufferListPointer {
        let p = UnsafeMutableRawPointer.allocate(byteCount: sizeInBytes(maximumBuffers: n), alignment: 16)
        p.initializeMemory(as: UInt8.self, repeating: 0, count: sizeInBytes(maximumBuffers: n))
        let l = UnsafeMutableAudioBufferListPointer(p.assumingMemoryBound(to: AudioBufferList.self))
        l.count = n
        return l
    }
}
@_foreign public struct SMPTETime: Sendable { public var mSubframes: Int16 = 0, mSubframeDivisor: Int16 = 0, mCounter: UInt32 = 0, mType: UInt32 = 0, mFlags: UInt32 = 0, mHours: Int16 = 0, mMinutes: Int16 = 0, mSeconds: Int16 = 0, mFrames: Int16 = 0; public init() {} }
@_foreign public struct AudioTimeStampFlags: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let sampleTimeValid = Self(rawValue: 1), hostTimeValid = Self(rawValue: 2), rateScalarValid = Self(rawValue: 4), wordClockTimeValid = Self(rawValue: 8), smpteTimeValid = Self(rawValue: 16), sampleHostTimeValid = Self(rawValue: 3) }
@_foreign public struct AudioTimeStamp: Sendable { public var mSampleTime: Float64 = 0, mHostTime: UInt64 = 0, mRateScalar: Float64 = 0, mWordClockTime: UInt64 = 0, mSMPTETime = SMPTETime(), mFlags: AudioTimeStampFlags = [], mReserved: UInt32 = 0; public init() {} }
@_foreign public struct AudioStreamPacketDescription: Sendable { public var mStartOffset: Int64 = 0, mVariableFramesInPacket: UInt32 = 0, mDataByteSize: UInt32 = 0; public init() {}; public init(mStartOffset: Int64, mVariableFramesInPacket: UInt32, mDataByteSize: UInt32) { (self.mStartOffset, self.mVariableFramesInPacket, self.mDataByteSize) = (mStartOffset, mVariableFramesInPacket, mDataByteSize) } }
@_foreign public struct AudioComponentDescription: Sendable, Equatable {
    public var componentType: OSType = 0, componentSubType: OSType = 0, componentManufacturer: OSType = 0, componentFlags: UInt32 = 0, componentFlagsMask: UInt32 = 0
    public init() {}
    public init(componentType: OSType, componentSubType: OSType, componentManufacturer: OSType, componentFlags: UInt32, componentFlagsMask: UInt32) { (self.componentType, self.componentSubType, self.componentManufacturer, self.componentFlags, self.componentFlagsMask) = (componentType, componentSubType, componentManufacturer, componentFlags, componentFlagsMask) }
}
public let kAudioUnitType_Output: UInt32 = 0x61756F75, kAudioUnitType_MusicDevice: UInt32 = 0x61756D75, kAudioUnitType_MusicEffect: UInt32 = 0x61756D66, kAudioUnitType_FormatConverter: UInt32 = 0x61756663, kAudioUnitType_Effect: UInt32 = 0x61756678, kAudioUnitType_Mixer: UInt32 = 0x61756D78, kAudioUnitType_Generator: UInt32 = 0x6175676E, kAudioUnitManufacturer_Apple: UInt32 = 0x6170706C
public typealias AudioChannelLayoutTag = UInt32
public typealias AudioChannelLabel = UInt32
@_foreign public struct AudioChannelBitmap: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let bit_Left = Self(rawValue: 1), bit_Right = Self(rawValue: 2), bit_Center = Self(rawValue: 4), bit_LFEScreen = Self(rawValue: 8), bit_LeftSurround = Self(rawValue: 16), bit_RightSurround = Self(rawValue: 32) }
@_foreign public struct AudioChannelFlags: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let rectangularCoordinates = Self(rawValue: 1), sphericalCoordinates = Self(rawValue: 2), meters = Self(rawValue: 4) }
@_foreign public struct AudioChannelDescription: Sendable { public var mChannelLabel: AudioChannelLabel = 0, mChannelFlags: AudioChannelFlags = [], mCoordinates: (Float32, Float32, Float32) = (0, 0, 0); public init() {} }
@_foreign public struct AudioChannelLayout: Sendable { public var mChannelLayoutTag: AudioChannelLayoutTag = 0, mChannelBitmap: AudioChannelBitmap = [], mNumberChannelDescriptions: UInt32 = 0, mChannelDescriptions = AudioChannelDescription(); public init() {} }
/// A layout of channels with as many of them described as there are
public struct ManagedAudioChannelLayout: @unchecked Sendable {
    @_spi(Modules) public let data: Data
    @_spi(Modules) public init(data: Data) { self.data = data }
    private init(_ tag: AudioChannelLayoutTag, _ bits: AudioChannelBitmap, _ all: [AudioChannelDescription]) {
        var l = AudioChannelLayout()
        (l.mChannelLayoutTag, l.mChannelBitmap, l.mNumberChannelDescriptions) = (tag, bits, UInt32(all.count))
        if let f = all.first { l.mChannelDescriptions = f }
        var d = withUnsafeBytes(of: l) { Data($0) }
        for x in all.dropFirst() { withUnsafeBytes(of: x) { d.append(contentsOf: $0) } }
        data = d
    }
    public init(tag: AudioChannelLayoutTag) { self.init(tag, [], []) }
    public init(channelBitmap: AudioChannelBitmap) { self.init(kAudioChannelLayoutTag_UseChannelBitmap, channelBitmap, []) }
    public init(channelDescriptions: [AudioChannelDescription]) { self.init(kAudioChannelLayoutTag_UseChannelDescriptions, [], channelDescriptions) }
    public func withUnsafePointer<R>(_ body: (UnsafePointer<AudioChannelLayout>) throws -> R) rethrows -> R { try data.withUnsafeBytes { try body($0.baseAddress!.assumingMemoryBound(to: AudioChannelLayout.self)) } }
    public static func sizeInBytes(maximumDescriptions n: Int) -> Int { MemoryLayout<AudioChannelLayout>.size + max(0, n - 1) * MemoryLayout<AudioChannelDescription>.stride }
    public var sizeInBytes: Int { data.count }
    public var tag: AudioChannelLayoutTag { withUnsafePointer { $0.pointee.mChannelLayoutTag } }
    public var channelBitmap: AudioChannelBitmap { withUnsafePointer { $0.pointee.mChannelBitmap } }
}
@_foreign public struct AudioFormatListItem: Sendable {
    public var mASBD = AudioStreamBasicDescription(), mChannelLayoutTag: AudioChannelLayoutTag = 0
    public init() {}
    public init(mASBD: AudioStreamBasicDescription, mChannelLayoutTag: AudioChannelLayoutTag) { (self.mASBD, self.mChannelLayoutTag) = (mASBD, mChannelLayoutTag) }
}
/// How many channels there are stands in a tag's lower half.
public func AudioChannelLayoutTag_GetNumberOfChannels(_ t: AudioChannelLayoutTag) -> UInt32 { t & 0xFFFF }
public let kAudioChannelLayoutTag_UseChannelDescriptions: AudioChannelLayoutTag = 0, kAudioChannelLayoutTag_UseChannelBitmap: AudioChannelLayoutTag = 1 << 16, kAudioChannelLayoutTag_Mono: AudioChannelLayoutTag = 100 << 16 | 1, kAudioChannelLayoutTag_Stereo: AudioChannelLayoutTag = 101 << 16 | 2, kAudioChannelLayoutTag_StereoHeadphones: AudioChannelLayoutTag = 102 << 16 | 2, kAudioChannelLayoutTag_MidSide: AudioChannelLayoutTag = 104 << 16 | 2, kAudioChannelLayoutTag_Binaural: AudioChannelLayoutTag = 106 << 16 | 2, kAudioChannelLayoutTag_Quadraphonic: AudioChannelLayoutTag = 108 << 16 | 4, kAudioChannelLayoutTag_MPEG_5_1_A: AudioChannelLayoutTag = 121 << 16 | 6, kAudioChannelLayoutTag_MPEG_7_1_A: AudioChannelLayoutTag = 126 << 16 | 8, kAudioChannelLayoutTag_AudioUnit_5_1: AudioChannelLayoutTag = 121 << 16 | 6
