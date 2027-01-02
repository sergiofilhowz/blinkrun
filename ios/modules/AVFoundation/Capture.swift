import CoreImage
import Foundation
@_spi(Modules) import QuartzCore

// The camera and the microphone of a simulator, which has none: who looks for one finds nothing, a session runs without showing anything,
// and who asks for a picture all the same hears what Apple's says then. What a device can do is here by name only, for nobody can get one.

extension AVMediaType {
    public static let metadata = Self(rawValue: "meta"), metadataObject = Self(rawValue: "mobj"), depthData = Self(rawValue: "dpth"), muxed = Self(rawValue: "muxx"), timecode = Self(rawValue: "tmcd"), closedCaption = Self(rawValue: "clcp")
}
@_foreign public struct AVVideoCodecType: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let h264 = Self(rawValue: "avc1"), hevc = Self(rawValue: "hvc1"), hevcWithAlpha = Self(rawValue: "muxa"), jpeg = Self(rawValue: "jpeg"), JPEGXL = Self(rawValue: "jxlc"), proRes422 = Self(rawValue: "apcn"), proRes422HQ = Self(rawValue: "apch"), proRes422LT = Self(rawValue: "apcs"), proRes422Proxy = Self(rawValue: "apco"), proRes4444 = Self(rawValue: "ap4h")
}
public let AVVideoCodecKey = "AVVideoCodecKey", AVVideoWidthKey = "AVVideoWidthKey", AVVideoHeightKey = "AVVideoHeightKey", AVVideoCompressionPropertiesKey = "AVVideoCompressionPropertiesKey", AVVideoQualityKey = "AVVideoQualityKey", AVVideoAverageBitRateKey = "AverageBitRate", AVVideoScalingModeKey = "AVVideoScalingModeKey"
@_foreign public enum AVCaptureVideoOrientation: Int, Sendable { case portrait = 1, portraitUpsideDown, landscapeRight, landscapeLeft }
@_foreign public enum AVCaptureVideoStabilizationMode: Int, Sendable { case off = 0, standard, cinematic, cinematicExtended, previewOptimized, cinematicExtendedEnhanced, lowLatency, auto = -1 }
@_foreign public enum AVCaptureColorSpace: Int, Sendable { case sRGB = 0, P3_D65, HLG_BT2020, appleLog, appleLog2 }

// MARK: Devices

extension AVCaptureDevice {
    @_foreign public struct DeviceType: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        private static func of(_ s: String) -> Self { Self(rawValue: "AVCaptureDeviceType" + s) }
        public static let builtInWideAngleCamera = of("BuiltInWideAngleCamera"), builtInTelephotoCamera = of("BuiltInTelephotoCamera"), builtInUltraWideCamera = of("BuiltInUltraWideCamera"), builtInDualCamera = of("BuiltInDualCamera")
        public static let builtInDualWideCamera = of("BuiltInDualWideCamera"), builtInTripleCamera = of("BuiltInTripleCamera"), builtInTrueDepthCamera = of("BuiltInTrueDepthCamera"), builtInLiDARDepthCamera = of("BuiltInLiDARDepthCamera")
        public static let continuityCamera = of("ContinuityCamera"), external = of("External"), microphone = of("Microphone"), builtInMicrophone = of("Microphone")
    }
    @_foreign public enum Position: Int, Sendable { case unspecified = 0, back, front }
    @_foreign public enum TorchMode: Int, Sendable { case off = 0, on, auto }
    @_foreign public enum FlashMode: Int, Sendable { case off = 0, on, auto }
    @_foreign public enum FocusMode: Int, Sendable { case locked = 0, autoFocus, continuousAutoFocus }
    @_foreign public enum ExposureMode: Int, Sendable { case locked = 0, autoExpose, continuousAutoExposure, custom }
    @_foreign public enum WhiteBalanceMode: Int, Sendable { case locked = 0, autoWhiteBalance, continuousAutoWhiteBalance }
    @_foreign public enum AutoFocusRangeRestriction: Int, Sendable { case none = 0, near, far }
    public static let maxAvailableTorchLevel: Float = 3.4028235e38, wasConnectedNotification = Notification.Name("AVCaptureDeviceWasConnectedNotification"), wasDisconnectedNotification = Notification.Name("AVCaptureDeviceWasDisconnectedNotification")
    public static let subjectAreaDidChangeNotification = Notification.Name("AVCaptureDeviceSubjectAreaDidChangeNotification")
    public class func `default`(for t: AVMediaType) -> AVCaptureDevice? { nil }
    public class func `default`(_ d: DeviceType, for t: AVMediaType?, position: Position) -> AVCaptureDevice? { nil }
    public class func devices() -> [AVCaptureDevice] { [] }
    public class func devices(for t: AVMediaType) -> [AVCaptureDevice] { [] }
    public class var userPreferredCamera: AVCaptureDevice? { get { nil } set {} }
    public class var systemPreferredCamera: AVCaptureDevice? { nil }
    public convenience init?(uniqueID: String) { return nil }

    public class DiscoverySession: NSObject, @unchecked Sendable {
        public init(deviceTypes: [DeviceType], mediaType: AVMediaType?, position: Position) {}
        public var devices: [AVCaptureDevice] { [] }
        public var supportedMultiCamDeviceSets: [Set<AVCaptureDevice>] { [] }
    }
    public class Format: NSObject, @unchecked Sendable {
        fileprivate override init() {}
        public var mediaType: AVMediaType { nobody() }
        public var formatDescription: CMFormatDescription { nobody() }
        public var videoSupportedFrameRateRanges: [AVFrameRateRange] { nobody() }
        public var videoFieldOfView: Float { nobody() }
        public var videoMaxZoomFactor: CGFloat { nobody() }
        public var supportedMaxPhotoDimensions: [CMVideoDimensions] { nobody() }
        public var supportedColorSpaces: [AVCaptureColorSpace] { nobody() }
        public var isVideoHDRSupported: Bool { nobody() }
        public var isMultiCamSupported: Bool { nobody() }
        public func isVideoStabilizationModeSupported(_ m: AVCaptureVideoStabilizationMode) -> Bool { nobody() }
    }
    public class RotationCoordinator: NSObject, @unchecked Sendable {
        public init(device: AVCaptureDevice, previewLayer: CALayer?) {}
        public var videoRotationAngleForHorizonLevelPreview: CGFloat { nobody() }
        public var videoRotationAngleForHorizonLevelCapture: CGFloat { nobody() }
    }

    public var uniqueID: String { nobody() }
    public var modelID: String { nobody() }
    public var localizedName: String { nobody() }
    public var manufacturer: String { nobody() }
    public var deviceType: DeviceType { nobody() }
    public var position: Position { nobody() }
    public var isConnected: Bool { nobody() }
    public var isVirtualDevice: Bool { nobody() }
    public var constituentDevices: [AVCaptureDevice] { nobody() }
    public var virtualDeviceSwitchOverVideoZoomFactors: [NSNumber] { nobody() }
    public func hasMediaType(_ t: AVMediaType) -> Bool { nobody() }
    public func supportsSessionPreset(_ p: AVCaptureSession.Preset) -> Bool { nobody() }
    public func lockForConfiguration() throws { nobody() }
    public func unlockForConfiguration() { nobody() }
    public var formats: [Format] { nobody() }
    public var activeFormat: Format { get { nobody() } set { nobody() } }
    public var activeVideoMinFrameDuration: CMTime { get { nobody() } set { nobody() } }
    public var activeVideoMaxFrameDuration: CMTime { get { nobody() } set { nobody() } }
    public var activeColorSpace: AVCaptureColorSpace { get { nobody() } set { nobody() } }
    public var hasTorch: Bool { nobody() }
    public var isTorchAvailable: Bool { nobody() }
    public var isTorchActive: Bool { nobody() }
    public var torchLevel: Float { nobody() }
    public var torchMode: TorchMode { get { nobody() } set { nobody() } }
    public func isTorchModeSupported(_ m: TorchMode) -> Bool { nobody() }
    public func setTorchModeOn(level: Float) throws { nobody() }
    public var hasFlash: Bool { nobody() }
    public var isFlashAvailable: Bool { nobody() }
    public var focusMode: FocusMode { get { nobody() } set { nobody() } }
    public func isFocusModeSupported(_ m: FocusMode) -> Bool { nobody() }
    public var isFocusPointOfInterestSupported: Bool { nobody() }
    public var focusPointOfInterest: CGPoint { get { nobody() } set { nobody() } }
    public var isAdjustingFocus: Bool { nobody() }
    public var isSmoothAutoFocusSupported: Bool { nobody() }
    public var isSmoothAutoFocusEnabled: Bool { get { nobody() } set { nobody() } }
    public var isAutoFocusRangeRestrictionSupported: Bool { nobody() }
    public var autoFocusRangeRestriction: AutoFocusRangeRestriction { get { nobody() } set { nobody() } }
    public var minimumFocusDistance: Int { nobody() }
    public var lensPosition: Float { nobody() }
    public func setFocusModeLocked(lensPosition: Float, completionHandler: ((CMTime) -> Void)? = nil) { nobody() }
    public var exposureMode: ExposureMode { get { nobody() } set { nobody() } }
    public func isExposureModeSupported(_ m: ExposureMode) -> Bool { nobody() }
    public var isExposurePointOfInterestSupported: Bool { nobody() }
    public var exposurePointOfInterest: CGPoint { get { nobody() } set { nobody() } }
    public var isAdjustingExposure: Bool { nobody() }
    public var exposureTargetBias: Float { nobody() }
    public var minExposureTargetBias: Float { nobody() }
    public var maxExposureTargetBias: Float { nobody() }
    public func setExposureTargetBias(_ b: Float, completionHandler: ((CMTime) -> Void)? = nil) { nobody() }
    public var iso: Float { nobody() }
    public var exposureDuration: CMTime { nobody() }
    public var whiteBalanceMode: WhiteBalanceMode { get { nobody() } set { nobody() } }
    public func isWhiteBalanceModeSupported(_ m: WhiteBalanceMode) -> Bool { nobody() }
    public var isSubjectAreaChangeMonitoringEnabled: Bool { get { nobody() } set { nobody() } }
    public var isLowLightBoostSupported: Bool { nobody() }
    public var automaticallyEnablesLowLightBoostWhenAvailable: Bool { get { nobody() } set { nobody() } }
    public var videoZoomFactor: CGFloat { get { nobody() } set { nobody() } }
    public var minAvailableVideoZoomFactor: CGFloat { nobody() }
    public var maxAvailableVideoZoomFactor: CGFloat { nobody() }
    public var displayVideoZoomFactorMultiplier: CGFloat { nobody() }
    public var isRampingVideoZoom: Bool { nobody() }
    public func ramp(toVideoZoomFactor f: CGFloat, withRate r: Float) { nobody() }
    public func cancelVideoZoomRamp() { nobody() }
}
public class AVFrameRateRange: NSObject, @unchecked Sendable {
    fileprivate override init() {}
    public var minFrameRate: Float64 { nobody() }
    public var maxFrameRate: Float64 { nobody() }
    public var minFrameDuration: CMTime { nobody() }
    public var maxFrameDuration: CMTime { nobody() }
}
/// Of what nobody can have: a device, or what only a device makes
private func nobody() -> Never { fatalError("there is no camera in a simulator") }
private func refuse(_ s: String) { NSException(name: .invalidArgumentException, reason: s, userInfo: nil).raise() }

/// The older names of what is told
extension NSNotification.Name {
    public static let AVCaptureSessionDidStartRunning = AVCaptureSession.didStartRunningNotification, AVCaptureSessionDidStopRunning = AVCaptureSession.didStopRunningNotification, AVCaptureSessionRuntimeError = AVCaptureSession.runtimeErrorNotification
    public static let AVCaptureSessionWasInterrupted = AVCaptureSession.wasInterruptedNotification, AVCaptureSessionInterruptionEnded = AVCaptureSession.interruptionEndedNotification
    public static let AVCaptureDeviceWasConnected = AVCaptureDevice.wasConnectedNotification, AVCaptureDeviceWasDisconnected = AVCaptureDevice.wasDisconnectedNotification, AVCaptureDeviceSubjectAreaDidChange = AVCaptureDevice.subjectAreaDidChangeNotification
}
public let AVCaptureSessionInterruptionReasonKey = "AVCaptureSessionInterruptionReasonKey", AVCaptureSessionErrorKey = "AVCaptureSessionErrorKey"

// MARK: What goes into a session and comes out of it

open class AVCaptureInput: NSObject, @unchecked Sendable {
    fileprivate override init() {}
    public class Port: NSObject, @unchecked Sendable { fileprivate override init() {}; public var mediaType: AVMediaType { nobody() }; public var isEnabled: Bool { get { nobody() } set { nobody() } } }
    open var ports: [Port] { [] }
}
open class AVCaptureDeviceInput: AVCaptureInput, @unchecked Sendable {
    public let device: AVCaptureDevice
    public init(device d: AVCaptureDevice) throws { device = d; super.init() }
    open var videoMinFrameDurationOverride = CMTime.invalid
}
open class AVCaptureOutput: NSObject, @unchecked Sendable {
    fileprivate override init() {}
    fileprivate weak var session: AVCaptureSession?
    /// Nothing goes in, so nothing is joined to what comes out.
    open var connections: [AVCaptureConnection] { [] }
    open func connection(with t: AVMediaType) -> AVCaptureConnection? { nil }
    open func transformedMetadataObject(for o: AVMetadataObject, connection: AVCaptureConnection) -> AVMetadataObject? { nil }
}
open class AVCaptureConnection: NSObject, @unchecked Sendable {
    public let inputPorts: [AVCaptureInput.Port], output: AVCaptureOutput?, videoPreviewLayer: AVCaptureVideoPreviewLayer?
    public init(inputPorts p: [AVCaptureInput.Port], output o: AVCaptureOutput) { (inputPorts, output, videoPreviewLayer) = (p, o, nil) }
    public init(inputPort p: AVCaptureInput.Port, videoPreviewLayer l: AVCaptureVideoPreviewLayer) { (inputPorts, output, videoPreviewLayer) = ([p], nil, l) }
    open var isEnabled = true, videoOrientation = AVCaptureVideoOrientation.portrait, videoRotationAngle: CGFloat = 0, isVideoMirrored = false, automaticallyAdjustsVideoMirroring = true, preferredVideoStabilizationMode = AVCaptureVideoStabilizationMode.off, videoScaleAndCropFactor: CGFloat = 1
    open var isActive: Bool { false }
    open var isVideoOrientationSupported: Bool { false }
    open var isVideoMirroringSupported: Bool { false }
    open var isVideoStabilizationSupported: Bool { false }
    open var activeVideoStabilizationMode: AVCaptureVideoStabilizationMode { .off }
    open var videoMaxScaleAndCropFactor: CGFloat { 1 }
    open func isVideoRotationAngleSupported(_ a: CGFloat) -> Bool { false }
}

open class AVCaptureSession: NSObject, @unchecked Sendable {
    @_foreign public struct Preset: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        private static func of(_ s: String) -> Self { Self(rawValue: "AVCaptureSessionPreset" + s) }
        public static let photo = of("Photo"), high = of("High"), medium = of("Medium"), low = of("Low"), cif352x288 = of("352x288"), vga640x480 = of("640x480"), hd1280x720 = of("1280x720"), hd1920x1080 = of("1920x1080"), hd4K3840x2160 = of("3840x2160")
        public static let iFrame960x540 = of("iFrame960x540"), iFrame1280x720 = of("iFrame1280x720"), inputPriority = of("InputPriority")
    }
    @_foreign public enum InterruptionReason: Int, Sendable { case videoDeviceNotAvailableInBackground = 1, audioDeviceInUseByAnotherClient, videoDeviceInUseByAnotherClient, videoDeviceNotAvailableWithMultipleForegroundApps, videoDeviceNotAvailableDueToSystemPressure, sensitiveContentMitigationActivated }
    public static let didStartRunningNotification = Notification.Name("AVCaptureSessionDidStartRunningNotification"), didStopRunningNotification = Notification.Name("AVCaptureSessionDidStopRunningNotification"), runtimeErrorNotification = Notification.Name("AVCaptureSessionRuntimeErrorNotification")
    public static let wasInterruptedNotification = Notification.Name("AVCaptureSessionWasInterruptedNotification"), interruptionEndedNotification = Notification.Name("AVCaptureSessionInterruptionEndedNotification")
    private let lock = NSLock()
    private var runs = false
    public override init() {}
    open private(set) var inputs: [AVCaptureInput] = [], outputs: [AVCaptureOutput] = []
    open var connections: [AVCaptureConnection] { [] }
    open var sessionPreset = Preset.high, usesApplicationAudioSession = true, automaticallyConfiguresApplicationAudioSession = true, automaticallyConfiguresCaptureDeviceForWideColor = true, isMultitaskingCameraAccessEnabled = false
    open var isMultitaskingCameraAccessSupported: Bool { false }
    open var isInterrupted: Bool { false }
    @objc open var isRunning: Bool { lock.withLock { runs } }
    open func canSetSessionPreset(_ p: Preset) -> Bool { true }
    open func canAddInput(_ i: AVCaptureInput) -> Bool { !inputs.contains { $0 === i } }
    open func addInput(_ i: AVCaptureInput) { inputs.append(i) }
    open func addInputWithNoConnections(_ i: AVCaptureInput) { inputs.append(i) }
    open func removeInput(_ i: AVCaptureInput) { inputs.removeAll { $0 === i } }
    open func canAddOutput(_ o: AVCaptureOutput) -> Bool { o.session == nil }
    open func addOutput(_ o: AVCaptureOutput) {
        if let s = o.session { refuse("*** -[AVCaptureSession addOutput:] " + (s === self ? "An AVCaptureOutput instance may not be added more than once to the same capture session" : "An AVCaptureOutput instance may not be added to more than one capture session")) }
        outputs.append(o); o.session = self
    }
    open func addOutputWithNoConnections(_ o: AVCaptureOutput) { addOutput(o) }
    open func removeOutput(_ o: AVCaptureOutput) { if let i = outputs.firstIndex(where: { $0 === o }) { outputs.remove(at: i).session = nil } }
    open func canAddConnection(_ c: AVCaptureConnection) -> Bool { false }
    open func addConnection(_ c: AVCaptureConnection) { refuse("*** -[AVCaptureSession addConnection:] Cannot add connection") }
    open func removeConnection(_ c: AVCaptureConnection) {}
    open func beginConfiguration() {}
    open func commitConfiguration() {}
    open func startRunning() { run(true, Self.didStartRunningNotification) }
    open func stopRunning() { run(false, Self.didStopRunningNotification) }
    private func run(_ on: Bool, _ n: Notification.Name) { if lock.withLock({ let was = runs; runs = on; return was != on }) { NotificationCenter.default.post(name: n, object: self) } }
}
open class AVCaptureMultiCamSession: AVCaptureSession, @unchecked Sendable { open class var isMultiCamSupported: Bool { false }; open var hardwareCost: Float { 0 }; open var systemPressureCost: Float { 0 } }
@MainActor @preconcurrency open class AVCaptureVideoPreviewLayer: CALayer, @unchecked Sendable {
    open var session: AVCaptureSession?, videoGravity = AVLayerVideoGravity.resizeAspect
    public override init() { super.init() }
    public override init(layer: Any) { super.init(layer: layer) }
    public init(session s: AVCaptureSession) { session = s; super.init() }
    public init(sessionWithNoConnection s: AVCaptureSession) { session = s; super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open func setSessionWithNoConnection(_ s: AVCaptureSession) { session = s }
    open var connection: AVCaptureConnection? { nil }
    open var isPreviewing: Bool { false }
    open func captureDevicePointConverted(fromLayerPoint p: CGPoint) -> CGPoint { CGPoint(x: bounds.width > 0 ? p.x / bounds.width : 0, y: bounds.height > 0 ? p.y / bounds.height : 0) }
    open func layerPointConverted(fromCaptureDevicePoint p: CGPoint) -> CGPoint { CGPoint(x: p.x * bounds.width, y: p.y * bounds.height) }
    open func metadataOutputRectConverted(fromLayerRect r: CGRect) -> CGRect { CGRect(origin: captureDevicePointConverted(fromLayerPoint: r.origin), size: CGSize(width: bounds.width > 0 ? r.width / bounds.width : 0, height: bounds.height > 0 ? r.height / bounds.height : 0)) }
    open func layerRectConverted(fromMetadataOutputRect r: CGRect) -> CGRect { CGRect(x: r.minX * bounds.width, y: r.minY * bounds.height, width: r.width * bounds.width, height: r.height * bounds.height) }
    open func transformedMetadataObject(for o: AVMetadataObject) -> AVMetadataObject? { nil }
}

// MARK: Codes and faces

open class AVMetadataObject: NSObject, @unchecked Sendable {
    @_foreign public struct ObjectType: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let qr = Self(rawValue: "org.iso.QRCode"), microQR = Self(rawValue: "org.iso.MicroQR"), aztec = Self(rawValue: "org.iso.Aztec"), dataMatrix = Self(rawValue: "org.iso.DataMatrix"), pdf417 = Self(rawValue: "org.iso.PDF417"), microPDF417 = Self(rawValue: "org.iso.MicroPDF417")
        public static let upce = Self(rawValue: "org.gs1.UPC-E"), ean8 = Self(rawValue: "org.gs1.EAN-8"), ean13 = Self(rawValue: "org.gs1.EAN-13"), itf14 = Self(rawValue: "org.gs1.ITF14"), code39 = Self(rawValue: "org.iso.Code39"), code39Mod43 = Self(rawValue: "org.iso.Code39Mod43")
        public static let code93 = Self(rawValue: "com.intermec.Code93"), code128 = Self(rawValue: "org.iso.Code128"), interleaved2of5 = Self(rawValue: "org.ansi.Interleaved2of5"), codabar = Self(rawValue: "Codabar")
        public static let gs1DataBar = Self(rawValue: "org.gs1.GS1DataBar"), gs1DataBarExpanded = Self(rawValue: "org.gs1.GS1DataBarExpanded"), gs1DataBarLimited = Self(rawValue: "org.gs1.GS1DataBarLimited")
        public static let face = Self(rawValue: "face"), humanBody = Self(rawValue: "humanBody"), humanFullBody = Self(rawValue: "humanFullBody"), catBody = Self(rawValue: "catBody"), dogBody = Self(rawValue: "dogBody"), salientObject = Self(rawValue: "salientObject")
    }
    fileprivate override init() {}
    open var type: ObjectType { nobody() }
    open var bounds: CGRect { nobody() }
    open var time: CMTime { nobody() }
    open var duration: CMTime { nobody() }
}
open class AVMetadataMachineReadableCodeObject: AVMetadataObject, @unchecked Sendable {
    open var stringValue: String? { nobody() }
    open var corners: [CGPoint] { nobody() }
    open var descriptor: CIBarcodeDescriptor? { nobody() }
}
open class AVMetadataFaceObject: AVMetadataObject, @unchecked Sendable { open var faceID: Int { nobody() }; open var hasRollAngle: Bool { nobody() }; open var rollAngle: CGFloat { nobody() }; open var hasYawAngle: Bool { nobody() }; open var yawAngle: CGFloat { nobody() } }
open class AVCaptureMetadataOutput: AVCaptureOutput, @unchecked Sendable {
    public override init() { super.init() }
    open private(set) weak var metadataObjectsDelegate: (any AVCaptureMetadataOutputObjectsDelegate)?
    open private(set) var metadataObjectsCallbackQueue: DispatchQueue?
    open var rectOfInterest = CGRect(x: 0, y: 0, width: 1, height: 1)
    /// Without a camera there is nothing that it could find.
    open var availableMetadataObjectTypes: [AVMetadataObject.ObjectType] { [] }
    private var wanted: [AVMetadataObject.ObjectType] = []
    open var metadataObjectTypes: [AVMetadataObject.ObjectType]! { get { wanted } set { if newValue?.isEmpty == false { refuse("*** -[AVCaptureMetadataOutput setMetadataObjectTypes:] Unsupported type found - use -availableMetadataObjectTypes") }; wanted = [] } }
    open func setMetadataObjectsDelegate(_ d: (any AVCaptureMetadataOutputObjectsDelegate)?, queue q: DispatchQueue?) { (metadataObjectsDelegate, metadataObjectsCallbackQueue) = (d, q) }
}
@objc public protocol AVCaptureMetadataOutputObjectsDelegate: NSObjectProtocol { @objc optional func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) }

// MARK: Pictures

open class AVCapturePhotoSettings: NSObject, NSCopying, @unchecked Sendable {
    public let format: [String: Any]?, uniqueID: Int64
    private nonisolated(unsafe) static var last: Int64 = 0
    private static let lock = NSLock()
    private static func next() -> Int64 { lock.withLock { last += 1; return last } }
    public override init() { (format, uniqueID) = (nil, Self.next()) }
    public init(format f: [String: Any]?) { (format, uniqueID) = (f, Self.next()) }
    public convenience init(from s: AVCapturePhotoSettings) { self.init(format: s.format); (flashMode, photoQualityPrioritization, maxPhotoDimensions, previewPhotoFormat, embeddedThumbnailPhotoFormat) = (s.flashMode, s.photoQualityPrioritization, s.maxPhotoDimensions, s.previewPhotoFormat, s.embeddedThumbnailPhotoFormat) }
    open var flashMode = AVCaptureDevice.FlashMode.off, photoQualityPrioritization = AVCapturePhotoOutput.QualityPrioritization.balanced, maxPhotoDimensions = CMVideoDimensions(), previewPhotoFormat: [String: Any]?, embeddedThumbnailPhotoFormat: [String: Any]?, livePhotoMovieFileURL: URL?
    open var isHighResolutionPhotoEnabled = false, isDepthDataDeliveryEnabled = false, isPortraitEffectsMatteDeliveryEnabled = false, isAutoRedEyeReductionEnabled = false, metadata: [String: Any] = [:]
    open var availablePreviewPhotoPixelFormatTypes: [OSType] { [] }
    open var availableEmbeddedThumbnailPhotoCodecTypes: [AVVideoCodecType] { [] }
    open func copy(with z: NSZone? = nil) -> Any { AVCapturePhotoSettings(from: self) }
}
open class AVCaptureResolvedPhotoSettings: NSObject, @unchecked Sendable { fileprivate override init() {}; open var uniqueID: Int64 { nobody() }; open var photoDimensions: CMVideoDimensions { nobody() }; open var isFlashEnabled: Bool { nobody() }; open var expectedPhotoCount: Int { nobody() } }
open class AVCapturePhoto: NSObject, @unchecked Sendable {
    fileprivate override init() {}
    open var timestamp: CMTime { nobody() }
    open var photoCount: Int { nobody() }
    open var metadata: [String: Any] { nobody() }
    open var resolvedSettings: AVCaptureResolvedPhotoSettings { nobody() }
    open var isRawPhoto: Bool { nobody() }
    open var pixelBuffer: CVPixelBuffer? { nobody() }
    open var previewPixelBuffer: CVPixelBuffer? { nobody() }
    open func fileDataRepresentation() -> Data? { nobody() }
    open func cgImageRepresentation() -> CGImage? { nobody() }
    open func previewCGImageRepresentation() -> CGImage? { nobody() }
}
open class AVCapturePhotoOutput: AVCaptureOutput, @unchecked Sendable {
    @_foreign public enum QualityPrioritization: Int, Sendable { case speed = 1, balanced, quality }
    public override init() { super.init() }
    open var maxPhotoQualityPrioritization = QualityPrioritization.balanced, maxPhotoDimensions = CMVideoDimensions(), isHighResolutionCaptureEnabled = false, isLivePhotoCaptureEnabled = false, isDepthDataDeliveryEnabled = false, isPortraitEffectsMatteDeliveryEnabled = false, isResponsiveCaptureEnabled = false
    open var isFastCapturePrioritizationEnabled = false, isAutoDeferredPhotoDeliveryEnabled = false, isZeroShutterLagEnabled = false, photoSettingsForSceneMonitoring: AVCapturePhotoSettings?
    open var supportedFlashModes: [AVCaptureDevice.FlashMode] { [] }
    open var availablePhotoCodecTypes: [AVVideoCodecType] { [] }
    open var availablePhotoPixelFormatTypes: [OSType] { [] }
    open var availableRawPhotoPixelFormatTypes: [OSType] { [] }
    open var isLivePhotoCaptureSupported: Bool { false }
    open var isDepthDataDeliverySupported: Bool { false }
    open var isPortraitEffectsMatteDeliverySupported: Bool { false }
    open var isResponsiveCaptureSupported: Bool { false }
    open var isZeroShutterLagSupported: Bool { false }
    open var isFlashScene: Bool { false }
    open func setPreparedPhotoSettingsArray(_ s: [AVCapturePhotoSettings], completionHandler: ((Bool, (any Error)?) -> Void)? = nil) { completionHandler?(false, nil) }
    open func capturePhoto(with s: AVCapturePhotoSettings, delegate: any AVCapturePhotoCaptureDelegate) { refuse("*** -[AVCapturePhotoOutput capturePhotoWithSettings:delegate:] No active and enabled video connection") }
}
@objc public protocol AVCapturePhotoCaptureDelegate: NSObjectProtocol {
    @objc optional func photoOutput(_ output: AVCapturePhotoOutput, willBeginCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings)
    @objc optional func photoOutput(_ output: AVCapturePhotoOutput, willCapturePhotoFor resolvedSettings: AVCaptureResolvedPhotoSettings)
    @objc optional func photoOutput(_ output: AVCapturePhotoOutput, didCapturePhotoFor resolvedSettings: AVCaptureResolvedPhotoSettings)
    @objc optional func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: (any Error)?)
    @objc optional func photoOutput(_ output: AVCapturePhotoOutput, didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings, error: (any Error)?)
}

// MARK: Frames and films

open class AVCaptureVideoDataOutput: AVCaptureOutput, @unchecked Sendable {
    public override init() { super.init() }
    open private(set) weak var sampleBufferDelegate: (any AVCaptureVideoDataOutputSampleBufferDelegate)?
    open private(set) var sampleBufferCallbackQueue: DispatchQueue?
    open var videoSettings: [String: Any]! = [:], alwaysDiscardsLateVideoFrames = true, automaticallyConfiguresOutputBufferDimensions = true, deliversPreviewSizedOutputBuffers = false
    open var availableVideoPixelFormatTypes: [OSType] { [] }
    open var availableVideoCodecTypes: [AVVideoCodecType] { [] }
    open func setSampleBufferDelegate(_ d: (any AVCaptureVideoDataOutputSampleBufferDelegate)?, queue q: DispatchQueue?) { (sampleBufferDelegate, sampleBufferCallbackQueue) = (d, q) }
}
@objc public protocol AVCaptureVideoDataOutputSampleBufferDelegate: NSObjectProtocol {
    @objc optional func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection)
    @objc optional func captureOutput(_ output: AVCaptureOutput, didDrop sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection)
}
open class AVCaptureAudioDataOutput: AVCaptureOutput, @unchecked Sendable {
    public override init() { super.init() }
    open private(set) weak var sampleBufferDelegate: (any AVCaptureAudioDataOutputSampleBufferDelegate)?
    open private(set) var sampleBufferCallbackQueue: DispatchQueue?
    open func setSampleBufferDelegate(_ d: (any AVCaptureAudioDataOutputSampleBufferDelegate)?, queue q: DispatchQueue?) { (sampleBufferDelegate, sampleBufferCallbackQueue) = (d, q) }
}
@objc public protocol AVCaptureAudioDataOutputSampleBufferDelegate: NSObjectProtocol { @objc optional func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) }
open class AVCaptureFileOutput: AVCaptureOutput, @unchecked Sendable {
    fileprivate override init() { super.init() }
    open var maxRecordedDuration = CMTime.invalid, maxRecordedFileSize: Int64 = 0, minFreeDiskSpaceLimit: Int64 = 0
    open var outputFileURL: URL? { nil }
    open var recordedDuration: CMTime { .zero }
    open var recordedFileSize: Int64 { 0 }
    open var isRecording: Bool { false }
    open func startRecording(to u: URL, recordingDelegate d: any AVCaptureFileOutputRecordingDelegate) { refuse("*** -[\(Self.self) startRecordingToOutputFileURL:recordingDelegate:] No active/enabled connections") }
    open func stopRecording() {}
}
open class AVCaptureMovieFileOutput: AVCaptureFileOutput, @unchecked Sendable {
    public override init() { super.init() }
    open var movieFragmentInterval = CMTime(value: 10, timescale: 1)
    open var availableVideoCodecTypes: [AVVideoCodecType] { [] }
    open func setOutputSettings(_ s: [String: Any]?, for c: AVCaptureConnection) {}
    open func outputSettings(for c: AVCaptureConnection) -> [String: Any] { [:] }
}
@objc public protocol AVCaptureFileOutputRecordingDelegate: NSObjectProtocol {
    @objc optional func fileOutput(_ output: AVCaptureFileOutput, didStartRecordingTo fileURL: URL, from connections: [AVCaptureConnection])
    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: (any Error)?)
}
