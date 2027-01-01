import UIKit

// What Xcode's editor for scenes and particles writes: an archive of nodes, each with its numbers under Apple's names for them.

/// Nothing at all, for a node that gets what it has from another one
final class Blank: NSCoder {
    override var allowsKeyedCoding: Bool { true }
    override func decodeObject(forKey k: String) -> Any? { nil }
}

@MainActor enum Archive {
    static func place(_ name: String) -> URL? { Bundle.main.url(forResource: name.hasSuffix(".sks") ? String(name.dropLast(4)) : name, withExtension: "sks") }
    static func node(_ name: String, _ asked: SKNode.Type) -> SKNode? { place(name).flatMap { node($0, asked) } }
    /// As what the file says, or as the class that is asked for where that is one of those.
    static func node(_ u: URL, _ asked: SKNode.Type) -> SKNode? {
        guard let d = try? Data(contentsOf: u), let c = try? NSKeyedUnarchiver(forReadingFrom: d) else { return nil }
        c.requiresSecureCoding = false
        var isTop = true
        c._chooses = { type, c in
            guard type is SKNode.Type else { return nil }
            defer { isTop = false }
            if let n = (c.decodeObject(forKey: "_info") as? NSDictionary)?["_PB_previewSKNodeCustomClassName"] as? String, !n.isEmpty {
                if let own = NSClassFromString(n) ?? NSClassFromString("." + n) { return own }
            }
            return isTop && asked.isSubclass(of: type) ? asked : nil
        }
        return c.decodeObject(forKey: NSKeyedArchiveRootObjectKey) as? SKNode
    }
}

private extension NSCoder {
    func number(_ k: String, _ f: (CGFloat) -> Void) { if containsValue(forKey: k) { f(CGFloat(decodeDouble(forKey: k))) } }
    func whole(_ k: String, _ f: (Int) -> Void) { if containsValue(forKey: k) { f(decodeInteger(forKey: k)) } }
    func flag(_ k: String, _ f: (Bool) -> Void) { if containsValue(forKey: k) { f(decodeBool(forKey: k)) } }
    /// Points, sizes and rooms are written as a text or as an object that has one.
    func point(_ k: String, _ f: (CGPoint) -> Void) { guard containsValue(forKey: k) else { return }; if let v = decodeObject(forKey: k) as? NSValue { f(v.cgPointValue) } else { f(decodeCGPoint(forKey: k)) } }
    func size(_ k: String, _ f: (CGSize) -> Void) { guard containsValue(forKey: k) else { return }; if let v = decodeObject(forKey: k) as? NSValue { f(v.cgSizeValue) } else { f(decodeCGSize(forKey: k)) } }
    func room(_ k: String, _ f: (CGRect) -> Void) { guard containsValue(forKey: k) else { return }; if let v = decodeObject(forKey: k) as? NSValue { f(v.cgRectValue) } else { f(decodeCGRect(forKey: k)) } }
    func thing<T>(_ k: String, _ f: (T) -> Void) { if containsValue(forKey: k), let v = decodeObject(forKey: k) as? T { f(v) } }
    func colour(_ k: String, _ f: (UIColor) -> Void) {
        if containsValue(forKey: k + "R") { f(UIColor(red: decodeDouble(forKey: k + "R"), green: decodeDouble(forKey: k + "G"), blue: decodeDouble(forKey: k + "B"), alpha: decodeDouble(forKey: k + "A"))) } else { thing(k, f) }
    }
    func put(_ v: CGFloat, _ k: String) { encode(Double(v), forKey: k) }
    func put(_ c: UIColor, _ k: String) { let p = c.cgColor.parts; put(p.0, k + "R"); put(p.1, k + "G"); put(p.2, k + "B"); put(p.3, k + "A") }
}

extension SKNode {
    func read(_ c: NSCoder) {
        if c is Blank { return }
        c.point("_position") { position = $0 }
        c.number("_zPosition") { zPosition = $0 }; c.number("_zRotation") { zRotation = $0 }
        c.number("_xScale") { xScale = $0 }; c.number("_yScale") { yScale = $0 }
        c.number("_opacity") { alpha = $0 }; c.number("_speed") { speed = $0 }
        c.flag("_hidden") { isHidden = $0 }; c.flag("_paused") { isPaused = $0 }; c.flag("_userInteractionEnabled") { isUserInteractionEnabled = $0 }
        c.thing("_name") { name = $0 }
        c.thing("_userData") { (d: NSDictionary) in userData = d.mutableCopy() as? NSMutableDictionary }
        switch self {
        case let e as SKEmitterNode: e.reads(c)
        case let s as SKSpriteNode:
            c.thing("_texture") { s.texture = $0 }
            c.room("_bounds") { s.base = $0.size }
            c.colour("_baseColor") { s.color = $0 }
            c.number("_colorMix") { s.colorBlendFactor = $0 }
            c.whole("_blendMode") { s.blendMode = SKBlendMode(rawValue: $0) ?? .alpha }
            c.point("_anchorPoint") { s.anchorPoint = $0 }
            c.room("_centerRect") { s.centerRect = $0 }
            c.whole("_lightingBitMask") { s.lightingBitMask = UInt32(truncatingIfNeeded: $0) }
        case let l as SKLabelNode:
            if !c.containsValue(forKey: "_text") { unready("a label of a scene's file") }
            c.thing("_text") { l.text = $0 }; c.thing("_fontName") { l.fontName = $0 }
            c.number("_fontSize") { l.fontSize = $0 }
            c.colour("_fontColor") { l.fontColor = $0 }
            c.whole("_horizontalAlignmentMode") { l.horizontalAlignmentMode = SKLabelHorizontalAlignmentMode(rawValue: $0) ?? .center }
            c.whole("_verticalAlignmentMode") { l.verticalAlignmentMode = SKLabelVerticalAlignmentMode(rawValue: $0) ?? .baseline }
            c.whole("_numberOfLines") { l.numberOfLines = $0 }; c.number("_preferredMaxLayoutWidth") { l.preferredMaxLayoutWidth = $0 }
        case let s as SKShapeNode:
            if !c.containsValue(forKey: "_lineWidth") { unready("a shape of a scene's file") }
            c.thing("_path") { (p: UIBezierPath) in s.path = p.cgPath }
            c.number("_lineWidth") { s.lineWidth = $0 }; c.number("_glowWidth") { s.glowWidth = $0 }
            c.colour("_strokeColor") { s.strokeColor = $0 }; c.colour("_fillColor") { s.fillColor = $0 }
        case let s as SKScene:
            c.room("Scene_bounds") { s.size = $0.size }
            c.size("_size") { s.size = $0 }
            c.point("_anchorPoint") { s.anchorPoint = $0 }
            c.whole("_scaleMode") { s.scaleMode = SKSceneScaleMode(rawValue: $0) ?? .fill }
            c.colour("_backgroundColor") { s.backgroundColor = $0 }
            c.thing("_physicsWorld") { (w: SKPhysicsWorld) in s.physicsWorld.gravity = w.gravity }
        default: break
        }
        c.thing("_children") { (all: [Any]) in for n in all { if let n = n as? SKNode { addChild(n) } } }
        if let s = self as? SKScene { c.thing("_camera") { s.camera = $0 } }
        c.thing("_PKPhysicsBody") { physicsBody = $0 }
        c.thing("_constraints") { constraints = $0 }
        c.thing("_actions") { (all: [Any]) in for a in all { if let a = a as? SKAction { run(a) } } }
    }
    func write(_ c: NSCoder) {
        c.encode(NSValue(cgPoint: position) as Any?, forKey: "_position")
        for (k, v) in [("_zPosition", zPosition), ("_zRotation", zRotation), ("_xScale", xScale), ("_yScale", yScale), ("_opacity", alpha), ("_speed", speed)] { c.put(v, k) }
        c.encode(isHidden, forKey: "_hidden"); c.encode(isPaused, forKey: "_paused"); c.encode(isUserInteractionEnabled, forKey: "_userInteractionEnabled")
        c.encode(name as Any?, forKey: "_name"); c.encode(userData as Any?, forKey: "_userData")
        c.encode(children as Any?, forKey: "_children")
        if let body { c.encode(body as Any?, forKey: "_PKPhysicsBody") }
        switch self {
        case let e as SKEmitterNode: e.writes(c)
        case let s as SKSpriteNode:
            c.encode(s.texture as Any?, forKey: "_texture"); c.encode(NSValue(cgRect: CGRect(origin: .zero, size: s.base)) as Any?, forKey: "_bounds")
            c.put(s.color, "_baseColor"); c.put(s.colorBlendFactor, "_colorMix"); c.encode(s.blendMode.rawValue, forKey: "_blendMode")
            c.encode(NSValue(cgPoint: s.anchorPoint) as Any?, forKey: "_anchorPoint"); c.encode(NSValue(cgRect: s.centerRect) as Any?, forKey: "_centerRect")
        case let l as SKLabelNode:
            c.encode(l.text as Any?, forKey: "_text"); c.encode(l.fontName as Any?, forKey: "_fontName"); c.put(l.fontSize, "_fontSize"); c.put(l.fontColor ?? .white, "_fontColor")
            c.encode(l.horizontalAlignmentMode.rawValue, forKey: "_horizontalAlignmentMode"); c.encode(l.verticalAlignmentMode.rawValue, forKey: "_verticalAlignmentMode")
            c.encode(l.numberOfLines, forKey: "_numberOfLines"); c.put(l.preferredMaxLayoutWidth, "_preferredMaxLayoutWidth")
        case let s as SKShapeNode:
            c.encode(s.path.map { UIBezierPath(cgPath: $0) } as Any?, forKey: "_path"); c.put(s.lineWidth, "_lineWidth"); c.put(s.glowWidth, "_glowWidth"); c.put(s.strokeColor, "_strokeColor"); c.put(s.fillColor, "_fillColor")
        case let s as SKScene:
            c.encode(NSValue(cgRect: CGRect(origin: .zero, size: s.size)) as Any?, forKey: "Scene_bounds"); c.encode(NSValue(cgPoint: s.anchorPoint) as Any?, forKey: "_anchorPoint")
            c.encode(s.scaleMode.rawValue, forKey: "_scaleMode"); c.put(s.backgroundColor, "_backgroundColor"); c.encode(s.camera as Any?, forKey: "_camera"); c.encode(s.physicsWorld as Any?, forKey: "_physicsWorld")
        default: break
        }
    }
}
private extension SKEmitterNode {
    /// What its numbers are called in an archive
    static let numbers: [(String, ReferenceWritableKeyPath<SKEmitterNode, CGFloat>)] = [
        ("_birthrate", \.particleBirthRate), ("_lifetime", \.particleLifetime), ("_lifetimeVariance", \.particleLifetimeRange), ("_startSpeed", \.particleSpeed), ("_startSpeedVariance", \.particleSpeedRange),
        ("_emissionAngle", \.emissionAngle), ("_emissionAngleVariance", \.emissionAngleRange), ("_startOpacity", \.particleAlpha), ("_startOpacityVariance", \.particleAlphaRange), ("_opacitySpeed", \.particleAlphaSpeed),
        ("_startScale", \.particleScale), ("_startScaleVariance", \.particleScaleRange), ("_scaleSpeed", \.particleScaleSpeed), ("_startRotation", \.particleRotation), ("_startRotationVariance", \.particleRotationRange), ("_rotationSpeed", \.particleRotationSpeed),
        ("_startZPosition", \.particleZPosition), ("_startZPositionVariance", \.particleZPositionRange), ("_zPositionSpeed", \.particleZPositionSpeed),
        ("_startColorMix", \.particleColorBlendFactor), ("_startColorBlendVariance", \.particleColorBlendFactorRange), ("_colorBlendSpeed", \.particleColorBlendFactorSpeed),
        ("_startColorVarianceR", \.particleColorRedRange), ("_startColorVarianceG", \.particleColorGreenRange), ("_startColorVarianceB", \.particleColorBlueRange), ("_startColorVarianceA", \.particleColorAlphaRange),
        ("_colorSpeedR", \.particleColorRedSpeed), ("_colorSpeedG", \.particleColorGreenSpeed), ("_colorSpeedB", \.particleColorBlueSpeed), ("_colorSpeedA", \.particleColorAlphaSpeed),
    ]
    static let sequences: [(String, ReferenceWritableKeyPath<SKEmitterNode, SKKeyframeSequence?>)] = [("_particleAlphaSequence", \.particleAlphaSequence), ("_particleScaleSequence", \.particleScaleSequence), ("_particleColorSequence", \.particleColorSequence), ("_particleColorBlendFactorSequence", \.particleColorBlendFactorSequence)]
    func reads(_ c: NSCoder) {
        for (k, p) in Self.numbers { c.number(k) { self[keyPath: p] = $0 } }
        for (k, p) in Self.sequences { c.thing(k) { (s: SKKeyframeSequence) in self[keyPath: p] = s } }
        c.thing("_particleTexture") { particleTexture = $0 }
        c.whole("_particleBlendMode") { particleBlendMode = SKBlendMode(rawValue: $0) ?? .alpha }
        c.whole("_numParticlesToEmit") { numParticlesToEmit = $0 }
        c.point("_startPosition") { particlePosition = $0 }; c.point("_startPositionVariance") { particlePositionRange = CGVector(dx: $0.x, dy: $0.y) }
        c.point("_startSize") { particleSize = CGSize(width: $0.x, height: $0.y) }
        c.point("_acceleration") { (xAcceleration, yAcceleration) = ($0.x, $0.y) }
        c.colour("_startColor") { particleColor = $0 }
        c.whole("_fieldBitMask") { fieldBitMask = UInt32(truncatingIfNeeded: $0) }
    }
    func writes(_ c: NSCoder) {
        for (k, p) in Self.numbers { c.put(self[keyPath: p], k) }
        for (k, p) in Self.sequences { c.encode(self[keyPath: p] as Any?, forKey: k) }
        c.encode(particleTexture as Any?, forKey: "_particleTexture"); c.encode(particleBlendMode.rawValue, forKey: "_particleBlendMode"); c.encode(numParticlesToEmit, forKey: "_numParticlesToEmit")
        c.encode(particlePosition, forKey: "_startPosition"); c.encode(CGPoint(x: particlePositionRange.dx, y: particlePositionRange.dy), forKey: "_startPositionVariance")
        c.encode(particleSize, forKey: "_startSize"); c.encode(CGPoint(x: xAcceleration, y: yAcceleration), forKey: "_acceleration")
        c.put(particleColor, "_startColor"); c.encode(Int(fieldBitMask), forKey: "_fieldBitMask")
    }
}
