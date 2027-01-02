@_exported import CoreVideo

// The names of WebRTC (webrtc.org), a library that apps bring along in Apple's binary form. What it describes is kept; no connection is made.

@discardableResult public func RTCInitializeSSL() -> Bool { true }
@discardableResult public func RTCCleanupSSL() -> Bool { true }
public enum RTCLoggingSeverity: Int, Sendable { case verbose, info, warning, error, none }
public func RTCSetMinDebugLogLevel(_ s: RTCLoggingSeverity) {}
public enum RTCSdpSemantics: Int, Sendable { case planB, unifiedPlan }
public enum RTCBundlePolicy: Int, Sendable { case balanced, maxCompat, maxBundle }
public enum RTCRtcpMuxPolicy: Int, Sendable { case negotiate, require }
public enum RTCTcpCandidatePolicy: Int, Sendable { case enabled, disabled }
public enum RTCContinualGatheringPolicy: Int, Sendable { case gatherOnce, gatherContinually }
public enum RTCIceTransportPolicy: Int, Sendable { case none, relay, noHost, all }
public enum RTCSignalingState: Int, Sendable { case stable, haveLocalOffer, haveLocalPrAnswer, haveRemoteOffer, haveRemotePrAnswer, closed }
public enum RTCIceConnectionState: Int, Sendable { case new, checking, connected, completed, failed, disconnected, closed, count }
public enum RTCIceGatheringState: Int, Sendable { case new, gathering, complete }
public enum RTCPeerConnectionState: Int, Sendable { case new, connecting, connected, disconnected, failed, closed }
public enum RTCSdpType: Int, Sendable { case offer, prAnswer, answer, rollback }
public enum RTCDataChannelState: Int, Sendable { case connecting, open, closing, closed }
public enum RTCRtpMediaType: Int, Sendable { case audio, video, data, unsupported }
public enum RTCRtpTransceiverDirection: Int, Sendable { case sendRecv, sendOnly, recvOnly, inactive, stopped }
public enum RTCVideoRotation: Int, Sendable { case _0 = 0, _90 = 90, _180 = 180, _270 = 270 }
public enum RTCFrameType: UInt, Sendable { case emptyFrame, audioFrameSpeech, audioFrameCN, videoFrameKey, videoFrameDelta }
public enum RTCH264PacketizationMode: UInt, Sendable { case nonInterleaved, singleNalUnit }
public final class RTCIceServer: NSObject { public let urlStrings: [String], username: String?, credential: String?; public init(urlStrings: [String], username: String? = nil, credential: String? = nil) { (self.urlStrings, self.username, self.credential) = (urlStrings, username, credential) } }
public final class RTCConfiguration: NSObject { public var iceServers: [RTCIceServer] = [], sdpSemantics = RTCSdpSemantics.unifiedPlan, bundlePolicy = RTCBundlePolicy.balanced, rtcpMuxPolicy = RTCRtcpMuxPolicy.require, tcpCandidatePolicy = RTCTcpCandidatePolicy.enabled, continualGatheringPolicy = RTCContinualGatheringPolicy.gatherOnce, iceTransportPolicy = RTCIceTransportPolicy.all, iceCandidatePoolSize: Int32 = 0, disableLinkLocalNetworks = false; public override init() { super.init() } }
public final class RTCMediaConstraints: NSObject { public let mandatory: [String: String]?, optional: [String: String]?; public init(mandatoryConstraints: [String: String]?, optionalConstraints: [String: String]?) { (mandatory, optional) = (mandatoryConstraints, optionalConstraints) } }
public final class RTCSessionDescription: NSObject { public let type: RTCSdpType, sdp: String; public init(type: RTCSdpType, sdp: String) { (self.type, self.sdp) = (type, sdp) } }
public final class RTCIceCandidate: NSObject { public let sdp: String, sdpMLineIndex: Int32, sdpMid: String?; public init(sdp: String, sdpMLineIndex: Int32, sdpMid: String?) { (self.sdp, self.sdpMLineIndex, self.sdpMid) = (sdp, sdpMLineIndex, sdpMid) } }
public final class RTCPeerConnectionFactoryOptions: NSObject { public var disableNetworkMonitor = false, disableEncryption = false, ignoreVPNNetworkAdapter = false, ignoreWiFiNetworkAdapter = false, ignoreCellularNetworkAdapter = false, ignoreEthernetNetworkAdapter = false, ignoreLoopbackNetworkAdapter = true; public override init() { super.init() } }

public protocol RTCAudioDeviceDelegate: NSObjectProtocol {}
public protocol RTCAudioDevice: NSObjectProtocol { var deviceInputSampleRate: Double { get }; var inputIOBufferDuration: TimeInterval { get }; var inputNumberOfChannels: Int { get }; var inputLatency: TimeInterval { get }; var deviceOutputSampleRate: Double { get }; var outputIOBufferDuration: TimeInterval { get }; var outputNumberOfChannels: Int { get }; var outputLatency: TimeInterval { get }; var isInitialized: Bool { get }; var isPlayoutInitialized: Bool { get }; var isPlaying: Bool { get }; var isRecordingInitialized: Bool { get }; var isRecording: Bool { get }; func initialize(with: any RTCAudioDeviceDelegate) -> Bool; func terminateDevice() -> Bool; func initializePlayout() -> Bool; func startPlayout() -> Bool; func stopPlayout() -> Bool; func initializeRecording() -> Bool; func startRecording() -> Bool; func stopRecording() -> Bool }
public final class RTCAudioSession: NSObject, @unchecked Sendable { private static let one = RTCAudioSession(); public class func sharedInstance() -> RTCAudioSession { one }; public private(set) var isActive = false; public var useManualAudio = false, isAudioEnabled = false }

public protocol RTCVideoFrameBuffer: NSObjectProtocol { var width: Int32 { get }; var height: Int32 { get }; func toI420() -> any RTCI420BufferProtocol }
public protocol RTCI420BufferProtocol: RTCVideoFrameBuffer { var chromaWidth: Int32 { get }; var chromaHeight: Int32 { get }; var strideY: Int32 { get }; var strideU: Int32 { get }; var strideV: Int32 { get }; var dataY: UnsafePointer<UInt8> { get }; var dataU: UnsafePointer<UInt8> { get }; var dataV: UnsafePointer<UInt8> { get } }
public final class RTCCVPixelBuffer: NSObject, RTCVideoFrameBuffer { public let pixelBuffer: CVPixelBuffer; public init(pixelBuffer: CVPixelBuffer) { self.pixelBuffer = pixelBuffer }; public var width: Int32 { Int32(CVPixelBufferGetWidth(pixelBuffer)) }; public var height: Int32 { Int32(CVPixelBufferGetHeight(pixelBuffer)) }; public func toI420() -> any RTCI420BufferProtocol { unready("changing the format of a video's picture") } }
public final class RTCVideoFrame: NSObject { public let buffer: any RTCVideoFrameBuffer, rotation: RTCVideoRotation, timeStampNs: Int64; public var timeStamp: Int32 = 0; public init(buffer: any RTCVideoFrameBuffer, rotation: RTCVideoRotation, timeStampNs: Int64) { (self.buffer, self.rotation, self.timeStampNs) = (buffer, rotation, timeStampNs) }; public var width: Int32 { buffer.width }; public var height: Int32 { buffer.height } }
public protocol RTCVideoRenderer: NSObjectProtocol { func setSize(_ s: CGSize); func renderFrame(_ f: RTCVideoFrame?) }
public protocol RTCVideoCapturerDelegate: NSObjectProtocol { func capturer(_ c: RTCVideoCapturer, didCapture: RTCVideoFrame) }
open class RTCVideoCapturer: NSObject { public private(set) weak var delegate: (any RTCVideoCapturerDelegate)?; public init(delegate: any RTCVideoCapturerDelegate) { self.delegate = delegate } }
open class RTCMediaStreamTrack: NSObject { public let trackId: String, kind: String; public var isEnabled = true; init(_ k: String, _ i: String) { (kind, trackId) = (k, i) } }
public final class RTCVideoSource: NSObject, RTCVideoCapturerDelegate, @unchecked Sendable { public func capturer(_ c: RTCVideoCapturer, didCapture: RTCVideoFrame) {}; public func adaptOutputFormat(toWidth: Int32, height: Int32, fps: Int32) {} }
public final class RTCVideoTrack: RTCMediaStreamTrack { private var to: [any RTCVideoRenderer] = []; public func add(_ r: any RTCVideoRenderer) { to.append(r) }; public func remove(_ r: any RTCVideoRenderer) { to.removeAll { $0 === r } } }
public final class RTCMediaStream: NSObject { public let streamId: String; init(_ i: String) { streamId = i } }
public final class RTCRtpReceiver: NSObject { public let track: RTCMediaStreamTrack? = nil }
public final class RTCRtpEncodingParameters: NSObject { public var isActive = true, maxBitrateBps: NSNumber?, minBitrateBps: NSNumber?, maxFramerate: NSNumber?, scaleResolutionDownBy: NSNumber? }
public final class RTCRtpParameters: NSObject { public var encodings: [RTCRtpEncodingParameters] = [], degradationPreference: NSNumber? }
public final class RTCRtpSender: NSObject { public let track: RTCMediaStreamTrack?; public var parameters = RTCRtpParameters(); init(_ t: RTCMediaStreamTrack?) { track = t } }
public final class RTCRtpCodecCapability: NSObject { public let name: String, mimeType: String; init(_ n: String) { (name, mimeType) = (n, "video/" + n) } }
public final class RTCRtpCapabilities: NSObject { public let codecs: [RTCRtpCodecCapability]; init(_ c: [RTCRtpCodecCapability]) { codecs = c } }
public final class RTCRtpTransceiverInit: NSObject { public var direction = RTCRtpTransceiverDirection.sendRecv, streamIds: [String] = [], sendEncodings: [RTCRtpEncodingParameters] = []; public override init() { super.init() } }
public final class RTCRtpTransceiver: NSObject { public let mediaType: RTCRtpMediaType, sender: RTCRtpSender, receiver = RTCRtpReceiver(); public private(set) var direction: RTCRtpTransceiverDirection; init(_ t: RTCRtpMediaType, _ s: RTCRtpSender, _ d: RTCRtpTransceiverDirection) { (mediaType, sender, direction) = (t, s, d) }; public func setCodecPreferences(_ c: [RTCRtpCodecCapability]?, error: Void = ()) throws {}; public func setCodecPreferences(_ c: [RTCRtpCodecCapability]) {} }

public final class RTCVideoCodecInfo: NSObject { public let name: String, parameters: [String: String]; public init(name: String, parameters: [String: String] = [:]) { (self.name, self.parameters) = (name, parameters) } }
public final class RTCVideoEncoderSettings: NSObject { public var name = "", width: UInt16 = 0, height: UInt16 = 0, startBitrate: UInt32 = 0, maxBitrate: UInt32 = 0, minBitrate: UInt32 = 0, maxFramerate: UInt32 = 0, qpMax: UInt32 = 0 }
public final class RTCVideoEncoderQpThresholds: NSObject { public let low: Int, high: Int; public init(thresholdsLow: Int, high: Int) { (low, self.high) = (thresholdsLow, high) } }
public protocol RTCCodecSpecificInfo: NSObjectProtocol {}
public final class RTCCodecSpecificInfoH264: NSObject, RTCCodecSpecificInfo { public var packetizationMode = RTCH264PacketizationMode.nonInterleaved; public override init() { super.init() } }
public final class RTCEncodedImage: NSObject { public var buffer = Data(), encodedWidth: Int32 = 0, encodedHeight: Int32 = 0, timeStamp: UInt32 = 0, captureTimeMs: Int64 = 0, ntpTimeMs: Int64 = 0, flags: UInt8 = 0, encodeStartMs: Int64 = 0, encodeFinishMs: Int64 = 0, frameType = RTCFrameType.videoFrameDelta, rotation = RTCVideoRotation._0, qp: NSNumber?; public override init() { super.init() } }
public typealias RTCVideoEncoderCallback = (RTCEncodedImage, any RTCCodecSpecificInfo) -> Bool
public protocol RTCVideoEncoder: NSObjectProtocol { func setCallback(_ c: RTCVideoEncoderCallback?); func startEncode(with: RTCVideoEncoderSettings, numberOfCores: Int32) -> Int; func release() -> Int; func encode(_ f: RTCVideoFrame, codecSpecificInfo: (any RTCCodecSpecificInfo)?, frameTypes: [NSNumber]) -> Int; func setBitrate(_ b: UInt32, framerate: UInt32) -> Int32; func implementationName() -> String; func scalingSettings() -> RTCVideoEncoderQpThresholds?; var resolutionAlignment: Int { get }; var applyAlignmentToAllSimulcastLayers: Bool { get }; var supportsNativeHandle: Bool { get } }
public protocol RTCVideoDecoder: NSObjectProtocol {}
public protocol RTCVideoEncoderFactory: NSObjectProtocol { func createEncoder(_ i: RTCVideoCodecInfo) -> (any RTCVideoEncoder)?; func supportedCodecs() -> [RTCVideoCodecInfo] }
public protocol RTCVideoDecoderFactory: NSObjectProtocol { func createDecoder(_ i: RTCVideoCodecInfo) -> (any RTCVideoDecoder)?; func supportedCodecs() -> [RTCVideoCodecInfo] }
private let codecs = ["H264", "VP8", "VP9", "AV1"].map { RTCVideoCodecInfo(name: $0) }
public final class RTCDefaultVideoEncoderFactory: NSObject, RTCVideoEncoderFactory { public override init() { super.init() }; public func createEncoder(_ i: RTCVideoCodecInfo) -> (any RTCVideoEncoder)? { nil }; public func supportedCodecs() -> [RTCVideoCodecInfo] { codecs } }
public final class RTCDefaultVideoDecoderFactory: NSObject, RTCVideoDecoderFactory { public override init() { super.init() }; public func createDecoder(_ i: RTCVideoCodecInfo) -> (any RTCVideoDecoder)? { nil }; public func supportedCodecs() -> [RTCVideoCodecInfo] { codecs } }

public final class RTCDataBuffer: NSObject { public let data: Data, isBinary: Bool; public init(data: Data, isBinary: Bool) { (self.data, self.isBinary) = (data, isBinary) } }
public final class RTCDataChannelConfiguration: NSObject { public var isOrdered = true, maxRetransmits: Int32 = -1, maxPacketLifeTime: Int32 = -1, isNegotiated = false, channelId: Int32 = -1, `protocol` = ""; public override init() { super.init() } }
public protocol RTCDataChannelDelegate: NSObjectProtocol { func dataChannelDidChangeState(_ c: RTCDataChannel); func dataChannel(_ c: RTCDataChannel, didReceiveMessageWith: RTCDataBuffer); func dataChannel(_ c: RTCDataChannel, didChangeBufferedAmount: UInt64) }
extension RTCDataChannelDelegate { public func dataChannel(_ c: RTCDataChannel, didChangeBufferedAmount: UInt64) {} }
public final class RTCDataChannel: NSObject, @unchecked Sendable { public let label: String, configuration: RTCDataChannelConfiguration; public weak var delegate: (any RTCDataChannelDelegate)?; public private(set) var readyState = RTCDataChannelState.connecting; init(_ l: String, _ c: RTCDataChannelConfiguration) { (label, configuration) = (l, c) }; @discardableResult public func sendData(_ b: RTCDataBuffer) -> Bool { false }; public var bufferedAmount: UInt64 { 0 }; public func close() { readyState = .closed } }
public final class RTCStatistics: NSObject { public let id = "", type = "", values: [String: NSObject] = [:], timestamp_us = 0.0 }
public final class RTCStatisticsReport: NSObject { public let timestamp_us = 0.0, statistics: [String: RTCStatistics] = [:] }
public protocol RTCPeerConnectionDelegate: NSObjectProtocol {
    func peerConnection(_ p: RTCPeerConnection, didChange: RTCSignalingState)
    func peerConnection(_ p: RTCPeerConnection, didAdd: RTCMediaStream)
    func peerConnection(_ p: RTCPeerConnection, didRemove: RTCMediaStream)
    func peerConnectionShouldNegotiate(_ p: RTCPeerConnection)
    func peerConnection(_ p: RTCPeerConnection, didChange: RTCIceConnectionState)
    func peerConnection(_ p: RTCPeerConnection, didChange: RTCIceGatheringState)
    func peerConnection(_ p: RTCPeerConnection, didGenerate: RTCIceCandidate)
    func peerConnection(_ p: RTCPeerConnection, didRemove: [RTCIceCandidate])
    func peerConnection(_ p: RTCPeerConnection, didOpen: RTCDataChannel)
    func peerConnection(_ p: RTCPeerConnection, didChange: RTCPeerConnectionState)
}
extension RTCPeerConnectionDelegate { public func peerConnection(_ p: RTCPeerConnection, didChange: RTCPeerConnectionState) {} }
public final class RTCPeerConnection: NSObject, @unchecked Sendable {
    public weak var delegate: (any RTCPeerConnectionDelegate)?
    public let configuration: RTCConfiguration
    public private(set) var transceivers: [RTCRtpTransceiver] = [], localDescription: RTCSessionDescription?, remoteDescription: RTCSessionDescription?, connectionState = RTCPeerConnectionState.new, signalingState = RTCSignalingState.stable, iceGatheringState = RTCIceGatheringState.new
    init(_ c: RTCConfiguration, _ d: (any RTCPeerConnectionDelegate)?) { (configuration, delegate) = (c, d) }
    public func offer(for: RTCMediaConstraints, completionHandler: ((RTCSessionDescription?, (any Error)?) -> Void)? = nil) { unready("a WebRTC connection") as Void }
    public func answer(for: RTCMediaConstraints, completionHandler: ((RTCSessionDescription?, (any Error)?) -> Void)? = nil) { unready("a WebRTC connection") as Void }
    public func setLocalDescription(_ d: RTCSessionDescription, completionHandler: @escaping ((any Error)?) -> Void) { unready("a WebRTC connection") as Void }
    public func setRemoteDescription(_ d: RTCSessionDescription, completionHandler: @escaping ((any Error)?) -> Void) { unready("a WebRTC connection") as Void }
    public func setLocalDescription(_ d: RTCSessionDescription) async throws { unready("a WebRTC connection") as Void }
    public func setRemoteDescription(_ d: RTCSessionDescription) async throws { unready("a WebRTC connection") as Void }
    public func add(_ c: RTCIceCandidate, completionHandler: @escaping ((any Error)?) -> Void) { unready("a WebRTC connection") as Void }
    public func addTransceiver(with t: RTCMediaStreamTrack, init i: RTCRtpTransceiverInit) -> RTCRtpTransceiver? { let s = RTCRtpSender(t), made = RTCRtpTransceiver(t.kind == "video" ? .video : .audio, s, i.direction); transceivers.append(made); return made }
    public func addTransceiver(of t: RTCRtpMediaType) -> RTCRtpTransceiver? { let made = RTCRtpTransceiver(t, RTCRtpSender(nil), .sendRecv); transceivers.append(made); return made }
    public func dataChannel(forLabel l: String, configuration c: RTCDataChannelConfiguration) -> RTCDataChannel? { RTCDataChannel(l, c) }
    public func statistics(completionHandler: @escaping (RTCStatisticsReport) -> Void) { unready("a WebRTC connection") as Void }
    public func close() { connectionState = .closed; signalingState = .closed }
}
public final class RTCPeerConnectionFactory: NSObject, @unchecked Sendable {
    public override init() { super.init() }
    public init(encoderFactory: (any RTCVideoEncoderFactory)?, decoderFactory: (any RTCVideoDecoderFactory)?, audioDevice: (any RTCAudioDevice)? = nil) {}
    public func setOptions(_ o: RTCPeerConnectionFactoryOptions) {}
    public func peerConnection(with c: RTCConfiguration, constraints: RTCMediaConstraints, delegate d: (any RTCPeerConnectionDelegate)?) -> RTCPeerConnection? {
        // The library says so too where it can't make one, and an app has an answer to that.
        FileHandle.standardError.write(Data("blinkrun: WebRTC makes no connections yet; the app hears that none could be made\n".utf8))
        return nil
    }
    public func videoSource() -> RTCVideoSource { RTCVideoSource() }
    public func videoTrack(with: RTCVideoSource, trackId: String) -> RTCVideoTrack { RTCVideoTrack("video", trackId) }
    public func rtpSenderCapabilities(forKind k: String) -> RTCRtpCapabilities { RTCRtpCapabilities(k == "video" ? codecs.map { RTCRtpCodecCapability($0.name) } : []) }
    public func rtpReceiverCapabilities(forKind k: String) -> RTCRtpCapabilities { rtpSenderCapabilities(forKind: k) }
}
