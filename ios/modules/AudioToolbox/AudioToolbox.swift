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
