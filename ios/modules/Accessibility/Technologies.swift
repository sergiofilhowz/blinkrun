import CoreGraphics
import Foundation

// Who helps somebody to use a phone, and what an app is told of that. None of them runs here but the tests of an app, which look at it in the same way.

@_foreign public struct AccessibilityTechnology: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let automation = Self(rawValue: "Automation"), fullKeyboardAccess = Self(rawValue: "FullKeyboardAccess"), hoverText = Self(rawValue: "HoverText"), speakScreen = Self(rawValue: "SpeakScreen")
    public static let switchControl = Self(rawValue: "SwitchControl"), voiceControl = Self(rawValue: "VoiceControl"), voiceOver = Self(rawValue: "VoiceOver"), zoom = Self(rawValue: "Zoom")
}
/// Who asks for a thing's words just now
open class AccessibilityRequest: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    @_spi(Modules) nonisolated(unsafe) public static var asked: AccessibilityTechnology?
    open class var current: AccessibilityRequest? { asked.map(AccessibilityRequest.init) }
    public let technology: AccessibilityTechnology
    private init(_ t: AccessibilityTechnology) { technology = t }
    public required init?(coder c: NSCoder) { guard let t = c.decodeObject(of: NSString.self, forKey: "technology") else { return nil }; technology = AccessibilityTechnology(rawValue: t as String) }
    open func encode(with c: NSCoder) { c.encode(technology.rawValue as NSString, forKey: "technology") }
    open class var supportsSecureCoding: Bool { true }
    open func copy(with: NSZone? = nil) -> Any { self }
}

// MARK: Hearing aids

/// No hearing aid is ever paired with this phone.
public struct AXMFiHearingDevice {
    public struct Ear: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let left = Self(rawValue: 2), right = Self(rawValue: 4), both: Self = [left, right]
    }
    public static func streamingEar() -> Ear { [] }
    public static func supportsBidirectionalStreaming() -> Bool { false }
    public static func pairedDeviceIdentifiers() -> [UUID] { [] }
    public static let streamingEarDidChangeNotification = NSNotification.Name("AXHearingDeviceStreamingEarDidChangeNotification"), pairedUUIDsDidChangeNotification = NSNotification.Name("AXHearingDevicePairedUUIDsDidChangeNotification")
}

// MARK: A tone that follows a value

/// Nobody hears it here; a test may look at what was told.
public final class AXLiveAudioGraph: NSObject {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var values: [Double]?
    /// What was told since it began; nil when it isn't on
    @_spi(Modules) public static var told: [Double]? { lock.withLock { values } }
    public class func start() { lock.withLock { values = [] } }
    public class func updateValue(_ value: Double) { lock.withLock { values?.append(value) } }
    public class func stop() { lock.withLock { values = nil } }
}

// MARK: What only apps of shops may do

public let AXFeatureOverrideSessionErrorDomain = "AXFeatureOverrideSessionErrorDomain"
public struct AXFeatureOverrideSessionError: CustomNSError, Hashable, Sendable {
    @_foreign("AXFeatureOverrideSessionError") public enum Code: Int, Sendable { case undefined, appNotEntitled, overrideIsAlreadyActive, overrideNotFoundForUUID }
    public let code: Code
    public init(_ code: Code) { self.code = code }
    public static var errorDomain: String { AXFeatureOverrideSessionErrorDomain }
    public var errorCode: Int { code.rawValue }
    public static var undefined: Code { .undefined }
    public static var appNotEntitled: Code { .appNotEntitled }
    public static var overrideIsAlreadyActive: Code { .overrideIsAlreadyActive }
    public static var overrideNotFoundForUUID: Code { .overrideNotFoundForUUID }
}
public final class AXFeatureOverrideSession: NSObject, @unchecked Sendable {
    public struct Options: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let zoom = Self(rawValue: 16), voiceOver = Self(rawValue: 8), voiceControl = Self(rawValue: 4), invertColors = Self(rawValue: 2), grayscale = Self(rawValue: 1)
    }
}
/// Apple's simulator lets every app begin one, where a phone asks for what Apple allows. To turn something off that isn't on is nothing.
public final class AXFeatureOverrideSessionManager: NSObject, @unchecked Sendable {
    private static let one = AXFeatureOverrideSessionManager()
    private let lock = NSLock()
    private var now: AXFeatureOverrideSession?
    public class var sharedInstance: AXFeatureOverrideSessionManager { one }
    public func beginOverrideSession(enabling enableOptions: AXFeatureOverrideSession.Options = [], disabling disableOptions: AXFeatureOverrideSession.Options = []) throws -> AXFeatureOverrideSession {
        if !enableOptions.isEmpty { unready("an app that turns on VoiceOver, Voice Control, the magnifier or other colours for the whole phone") }
        return try lock.withLock {
            guard now == nil else { throw AXFeatureOverrideSessionError(.overrideIsAlreadyActive) }
            let s = AXFeatureOverrideSession()
            now = s
            return s
        }
    }
    public func endOverrideSession(_ session: AXFeatureOverrideSession) throws {
        try lock.withLock {
            guard now === session else { throw AXFeatureOverrideSessionError(.overrideNotFoundForUUID) }
            now = nil
        }
    }
}

// MARK: A colour in words

/// What somebody who hears the screen is told of a colour, by its hue and how light and how grey it is.
public func AXNameFromColor(_ color: CGColor) -> String {
    let c = (CGColorSpace(name: CGColorSpace.extendedSRGB).flatMap { color.converted(to: $0, intent: .defaultIntent, options: nil) } ?? color).components ?? [0, 0, 0, 1]
    func on(_ v: CGFloat) -> CGFloat { min(1, max(0, v)) }
    return c.count > 3 ? _color(on(c[0]), on(c[1]), on(c[2]), c[3]) : c.count > 1 ? _color(c[0], c[0], c[0], c[1]) : _color(0, 0, 0, 1)
}
@_spi(Modules) public func _color(_ r: CGFloat, _ g: CGFloat, _ u: CGFloat, _ a: CGFloat) -> String {
    if a == 0 { return String(system: "transparent") }
    let most = max(r, g, u), d = most - min(r, g, u), s = most > 0 ? d / most : 0
    let turn = d == 0 ? 0 : most == r ? (g - u) / d + (g < u ? 6 : 0) : most == g ? (u - r) / d + 2 : (r - g) / d + 4, h = turn * 60
    // How light it looks, over black: what Apple's says changes at whole parts of it, and at whole degrees of the hue.
    let light = (0.2126 * r + 0.7152 * g + 0.0722 * u) * a + 1e-9
    if light < 0.01 { return String(system: "black") }
    if light > 0.9900001 { return String(system: "white") }
    let shade = light < 0.1 ? "very dark " : light < 0.35 ? "dark " : light >= 0.9 ? "very light " : light > 0.8001 ? "light " : ""
    if s <= 0.0501 { return String(system: shade + "gray") }
    let much = s <= 0.2001 ? "pastel " : s < 0.8999 || light < 0.6 ? "" : light < 0.7 ? "bright " : "vibrant "
    let names: [(CGFloat, String)] = [(10, "red"), (15, "vermilion"), (20, "red orange"), (39, light < 0.54 ? "brown" : "orange"), (43, "yellow orange"), (55, "amber"), (62, "yellow"), (70, "chartreuse"), (87, "yellow green"), (136, "green"), (154, "spring green"), (168, "blue green"), (180, "cyan"), (203, "teal"), (219, "azure"), (240, "blue"), (264, "indigo"), (288, "purple"), (309, "magenta"), (325, "pink magenta"), (330, "magenta pink"), (335, "pink"), (339, "red pink"), (344, "crimson")]
    return String(system: shade + much + (names.first { h < $0.0 + 0.5 }?.1 ?? "red"))
}
