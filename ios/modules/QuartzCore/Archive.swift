import CoreGraphics

// Layers, animations and what gives off sparks in an archive: each of their values by its name, where it isn't what it is at first.

/// What a coder doesn't know, as a list that begins with what it is.
private enum Packed {
    private static func list(_ kind: String, _ n: [CGFloat]) -> [Any] { [kind] + n.map { NSNumber(value: Double($0)) } }
    static func put(_ v: Any?) -> Any? {
        switch v {
        case nil: return nil
        case let n as NSNumber: return n
        case let p as CGPoint: return list("point", [p.x, p.y])
        case let s as CGSize: return list("size", [s.width, s.height])
        case let r as CGRect: return list("rect", [r.minX, r.minY, r.width, r.height])
        case let t as CGAffineTransform: return list("flat", [t.a, t.b, t.c, t.d, t.tx, t.ty])
        case let t as CATransform3D: return list("turn", [t.m11, t.m12, t.m13, t.m14, t.m21, t.m22, t.m23, t.m24, t.m31, t.m32, t.m33, t.m34, t.m41, t.m42, t.m43, t.m44])
        case let c as CGColor:
            if let name = c.colorSpace?.name { return ["color", name as String] + (c.components ?? []).map { NSNumber(value: Double($0)) } }
            let c = c.rgba
            return ["color", CGColorSpace.sRGB as String] + [c.red, c.green, c.blue, c.alpha].map { NSNumber(value: Double($0)) }
        case let p as CGPath:
            var kinds = "", n: [CGFloat] = []
            for s in p.steps {
                switch s {
                case .move(let a): kinds += "m"; n += [a.x, a.y]
                case .line(let a): kinds += "l"; n += [a.x, a.y]
                case .quad(let a, let c): kinds += "q"; n += [a.x, a.y, c.x, c.y]
                case .curve(let a, let b, let c): kinds += "c"; n += [a.x, a.y, b.x, b.y, c.x, c.y]
                case .close: kinds += "z"
                }
            }
            return ["path", kinds] + n.map { NSNumber(value: Double($0)) }
        case let i as CGImage:
            guard let d = i.dataProvider?.data as Data? else { return nil }
            return ["picture", d, (i.colorSpace?.name ?? CGColorSpace.sRGB) as String, NSNumber(value: i.bitmapInfo.rawValue)] + [i.width, i.height, i.bitsPerComponent, i.bitsPerPixel, i.bytesPerRow].map { NSNumber(value: $0) }
        case let all as [Any]: return ["list"] + all.map { put($0) ?? NSNull() }
        case let v as NSValue: return put(v.held)
        default: return v
        }
    }
    static func take(_ v: Any?) -> Any? {
        guard let all = v as? [Any], let kind = all.first as? String else { return v }
        func numbers(_ from: Int) -> [CGFloat] { all.dropFirst(from).compactMap { ($0 as? NSNumber).map { CGFloat($0.doubleValue) } } }
        let n = numbers(1)
        switch kind {
        case "point" where n.count == 2: return CGPoint(x: n[0], y: n[1])
        case "size" where n.count == 2: return CGSize(width: n[0], height: n[1])
        case "rect" where n.count == 4: return CGRect(x: n[0], y: n[1], width: n[2], height: n[3])
        case "flat" where n.count == 6: return CGAffineTransform(a: n[0], b: n[1], c: n[2], d: n[3], tx: n[4], ty: n[5])
        case "turn" where n.count == 16: return CATransform3D(m11: n[0], m12: n[1], m13: n[2], m14: n[3], m21: n[4], m22: n[5], m23: n[6], m24: n[7], m31: n[8], m32: n[9], m33: n[10], m34: n[11], m41: n[12], m42: n[13], m43: n[14], m44: n[15])
        case "color": return (all[1] as? String).flatMap { CGColorSpace(name: $0 as CFString) }.flatMap { CGColor(colorSpace: $0, components: numbers(2)) }
        case "path":
            var at = numbers(2)[...]
            func next() -> CGPoint { let x = at.popFirst() ?? 0; return CGPoint(x: x, y: at.popFirst() ?? 0) }
            return CGPath(steps: (all[1] as? String ?? "").map { k in
                switch k {
                case "m": return .move(next())
                case "l": return .line(next())
                case "q": let a = next(); return .quad(a, control: next())
                case "c": let a = next(), b = next(); return .curve(a, b, next())
                default: return .close
                }
            })
        case "picture" where all.count == 9:
            let m = numbers(3).map { Int($0) }
            guard let d = all[1] as? Data, let p = CGDataProvider(data: d as CFData), let space = CGColorSpace(name: (all[2] as? String ?? "") as CFString) else { return nil }
            return CGImage(width: m[1], height: m[2], bitsPerComponent: m[3], bitsPerPixel: m[4], bytesPerRow: m[5], space: space, bitmapInfo: CGBitmapInfo(rawValue: UInt32(m[0])), provider: p, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
        case "list": return all.dropFirst().map { take($0) ?? NSNull() }
        default: return v
        }
    }
}
/// One whose values go into an archive by their names
protocol Archived: NSObject {
    static var names: [String] { get }
    func shouldArchiveValue(forKey key: String) -> Bool
}
extension Archived {
    func put(into c: NSCoder, first: NSObject) {
        for k in type(of: self).names {
            let held = value(forKey: k)
            guard held == nil || shouldArchiveValue(forKey: k) else { continue }
            let v = Packed.put(held) ?? NSNull(), w = Packed.put(first.value(forKey: k)) ?? NSNull()
            if !(v as AnyObject).isEqual(w) { c.encode(v, forKey: k) }
        }
    }
    func take(from c: NSCoder) {
        let known: [AnyClass] = [CALayer.self, CAAnimation.self, CAEmitterCell.self, CAMediaTimingFunction.self, CAValueFunction.self, NSArray.self, NSDictionary.self, NSString.self, NSNumber.self, NSData.self, NSNull.self]
        for k in type(of: self).names where c.containsValue(forKey: k) { let v = Packed.take(c.decodeObject(of: known, forKey: k)); setValue(v is NSNull ? nil : v, forKey: k) }
    }
}
private let timing = ["beginTime", "duration", "speed", "timeOffset", "repeatCount", "repeatDuration", "autoreverses", "fillMode"]

extension CAAnimation: Archived, NSSecureCoding {
    public static var supportsSecureCoding: Bool { true }
    static var names: [String] {
        var all = timing + ["timingFunction", "removedOnCompletion"]
        if self is CAPropertyAnimation.Type { all += ["keyPath", "additive", "cumulative", "valueFunction"] }
        if self is CABasicAnimation.Type { all += ["fromValue", "toValue", "byValue"] }
        if self is CASpringAnimation.Type { all += ["mass", "stiffness", "damping", "initialVelocity", "allowsOverdamping"] }
        if self is CAKeyframeAnimation.Type { all += ["values", "keyTimes", "timingFunctions", "calculationMode", "path", "rotationMode", "tensionValues", "continuityValues", "biasValues"] }
        if self is CAAnimationGroup.Type { all += ["animations"] }
        if self is CATransition.Type { all += ["type", "subtype", "startProgress", "endProgress"] }
        return all
    }
    public func encode(with coder: NSCoder) { put(into: coder, first: Self()) }
}
extension CAEmitterCell: Archived, NSSecureCoding {
    public static var supportsSecureCoding: Bool { true }
    static var names: [String] { timing + numbers + ["name", "enabled", "color", "contents", "contentsRect", "contentsScale", "minificationFilter", "magnificationFilter", "minificationFilterBias", "emitterCells", "style"] }
    public func encode(with coder: NSCoder) { put(into: coder, first: Self()) }
}
extension CAMediaTimingFunction: NSSecureCoding {
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode([points.0, points.1, points.2, points.3].map { NSNumber(value: $0) }, forKey: "points") }
    public convenience init?(coder c: NSCoder) {
        guard let n = c.decodeObject(of: [NSArray.self, NSNumber.self], forKey: "points") as? [NSNumber], n.count == 4 else { return nil }
        self.init(controlPoints: n[0].floatValue, n[1].floatValue, n[2].floatValue, n[3].floatValue)
    }
}
extension CALayer: Archived, NSSecureCoding {
    public static var supportsSecureCoding: Bool { true }
    static var names: [String] {
        var all = ["bounds", "position", "zPosition", "anchorPoint", "anchorPointZ", "transform", "sublayerTransform", "hidden", "doubleSided", "geometryFlipped", "masksToBounds", "contents", "contentsRect", "contentsGravity", "contentsScale", "contentsCenter", "contentsFormat",
                   "minificationFilter", "magnificationFilter", "minificationFilterBias", "opaque", "needsDisplayOnBoundsChange", "drawsAsynchronously", "edgeAntialiasingMask", "allowsEdgeAntialiasing", "backgroundColor", "cornerRadius", "maskedCorners", "cornerCurve",
                   "borderWidth", "borderColor", "opacity", "allowsGroupOpacity", "compositingFilter", "shouldRasterize", "rasterizationScale", "shadowColor", "shadowOpacity", "shadowOffset", "shadowRadius", "shadowPath", "name", "mask", "sublayers", "speed", "timeOffset", "beginTime"]
        if self is CAShapeLayer.Type { all += ["path", "fillColor", "fillRule", "strokeColor", "strokeStart", "strokeEnd", "lineWidth", "miterLimit", "lineCap", "lineJoin", "lineDashPhase", "lineDashPattern"] }
        if self is CAGradientLayer.Type { all += ["colors", "locations", "startPoint", "endPoint", "type"] }
        if self is CATextLayer.Type { all += ["string", "fontSize", "foregroundColor", "wrapped", "truncationMode", "alignmentMode"] }
        return all
    }
    public func encode(with coder: NSCoder) { put(into: coder, first: Self()) }
}
