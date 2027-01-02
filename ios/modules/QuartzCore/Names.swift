import CoreGraphics
import CoreVideo
import Metal

// MARK: Value functions

@_foreign public struct CAValueFunctionName: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let rotateX = Self(rawValue: "rotateX"), rotateY = Self(rawValue: "rotateY"), rotateZ = Self(rawValue: "rotateZ")
    public static let scale = Self(rawValue: "scale"), scaleX = Self(rawValue: "scaleX"), scaleY = Self(rawValue: "scaleY"), scaleZ = Self(rawValue: "scaleZ")
    public static let translate = Self(rawValue: "translate"), translateX = Self(rawValue: "translateX"), translateY = Self(rawValue: "translateY"), translateZ = Self(rawValue: "translateZ")
}
/// Makes a transform of the number, or the three, that an animation has for it: what goes round that way may go round more than once.
public final class CAValueFunction: NSObject, NSSecureCoding, @unchecked Sendable {
    public let name: CAValueFunctionName
    private let kind: Substring, axis: Int?
    public init?(name: CAValueFunctionName) {
        let n = name.rawValue, last = n.last.flatMap { "XYZ".firstIndex(of: $0) }
        (self.name, kind, axis) = (name, last == nil ? n[...] : n.dropLast(), last.map { "XYZ".distance(from: "XYZ".startIndex, to: $0) })
        super.init()
        guard ["scale", "translate"].contains(kind) || kind == "rotate" && axis != nil else { return nil }
    }
    public convenience init?(coder: NSCoder) { self.init(name: CAValueFunctionName(rawValue: coder.decodeObject(forKey: "name") as? String ?? "")) }
    public func encode(with coder: NSCoder) { coder.encode(name.rawValue, forKey: "name") }
    public static var supportsSecureCoding: Bool { true }
    public override var description: String { name.rawValue }
    func transform(_ v: Any) -> CATransform3D? {
        guard let n = Parts(v)?.all, n.count == (axis == nil ? 3 : 1) else { return nil }
        let rest = kind == "scale" ? 1.0 : 0, p = axis.map { a in (0..<3).map { $0 == a ? n[0] : rest } } ?? n
        switch kind {
        case "rotate": return CATransform3DMakeRotation(n[0], axis == 0 ? 1 : 0, axis == 1 ? 1 : 0, axis == 2 ? 1 : 0)
        case "scale": return CATransform3DMakeScale(p[0], p[1], p[2])
        default: return CATransform3DMakeTranslation(p[0], p[1], p[2])
        }
    }
    /// What it would make a transform of, for an animation that says only where it begins, or ends.
    func numbers(_ v: Any) -> Any {
        guard let t = Parts.turn(v) else { return v }
        let of = ["rotate": "rotation", "scale": "scale", "translate": "translation"][kind]!, all = ["x", "y", "z"].map { t.part("\(of).\($0)"[...])! }
        return axis.map { all[$0] } ?? all
    }
}

// MARK: How bright it may be

extension CALayer {
    @_foreign public struct DynamicRange: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let automatic = Self(rawValue: "automatic"), standard = Self(rawValue: "standard"), constrainedHigh = Self(rawValue: "constrainedHigh"), high = Self(rawValue: "high")
    }
    @_foreign public struct ToneMapMode: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let automatic = Self(rawValue: "automatic"), never = Self(rawValue: "never"), ifSupported = Self(rawValue: "ifSupported")
    }
    /// A corner with a continuous curve takes up more of its edge than a round one of the same radius.
    open class func cornerCurveExpansionFactor(_ curve: CALayerCornerCurve) -> CGFloat { curve == .continuous ? 1.528665 : 1 }
}
/// How what is brighter than white is to be shown. No screen here is.
public class CAEDRMetadata: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    private let kind: String, numbers: [Float], data: [Data?]
    private init(_ k: String, _ n: [Float] = [], _ d: [Data?] = []) { (kind, numbers, data) = (k, n, d) }
    public class func hdr10(displayInfo d: Data?, contentInfo c: Data?, opticalOutputScale s: Float) -> CAEDRMetadata { CAEDRMetadata("hdr10", [s], [d, c]) }
    public class func hdr10(minLuminance a: Float, maxLuminance b: Float, opticalOutputScale s: Float) -> CAEDRMetadata { CAEDRMetadata("hdr10", [a, b, s]) }
    public class func hlg(ambientViewingEnvironment d: Data) -> CAEDRMetadata { CAEDRMetadata("hlg", [], [d]) }
    public class var hlg: CAEDRMetadata { CAEDRMetadata("hlg") }
    public class var isAvailable: Bool { false }
    public required init?(coder c: NSCoder) { (kind, numbers, data) = (c.decodeObject(forKey: "kind") as? String ?? "", (c.decodeObject(of: [NSArray.self, NSNumber.self], forKey: "numbers") as? [NSNumber] ?? []).map(\.floatValue), (c.decodeObject(of: [NSArray.self, NSData.self], forKey: "data") as? [Data] ?? []).map { $0.isEmpty ? nil : $0 }) }
    public func encode(with c: NSCoder) { c.encode(kind, forKey: "kind"); c.encode(numbers.map { NSNumber(value: $0) }, forKey: "numbers"); c.encode(data.map { $0 ?? Data() }, forKey: "data") }
    public static var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { self }
}

// MARK: Actions and transactions by their names

public let kCAOnOrderIn = "onOrderIn", kCAOnOrderOut = "onOrderOut"
public let kCATransactionAnimationDuration = "animationDuration", kCATransactionDisableActions = "disableActions", kCATransactionAnimationTimingFunction = "animationTimingFunction", kCATransactionCompletionBlock = "completionBlock"
public var CA_WARN_DEPRECATED: Int32 { 1 }

// MARK: Layers in a texture

public let kCARendererColorSpace = "colorspace", kCARendererMetalCommandQueue = "metalCommandQueue"
public class CARenderer: NSObject {
    open var layer: CALayer?, bounds = CGRect.zero
    public init(mtlTexture: any MTLTexture, options: [AnyHashable: Any]? = nil) { unready("CARenderer, which draws layers into a texture of Metal") }
    open func beginFrame(atTime t: CFTimeInterval, timeStamp: UnsafeMutablePointer<CVTimeStamp>?) {}
    open func updateBounds() -> CGRect { bounds }
    open func addUpdate(_ r: CGRect) {}
    open func render() {}
    open func nextFrameTime() -> CFTimeInterval { .infinity }
    open func endFrame() {}
    open func setDestination(_ t: any MTLTexture) {}
}
