@_spi(Modules) import UIKit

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
    /// A node's numbers are objects of their own, each in no more than four bytes' worth; those of what it has lie where they are used.
    func put(_ v: CGFloat, _ k: String) { encode(NSNumber(value: v.short) as Any?, forKey: k) }
    func put(_ v: Int, _ k: String) { encode(NSNumber(value: v) as Any?, forKey: k) }
    func put(_ v: Bool, _ k: String) { encode(NSNumber(value: v) as Any?, forKey: k) }
    func put(_ p: CGPoint, _ k: String) { encode(NSValue(cgPoint: p) as Any?, forKey: k) }
    func lay(_ v: CGFloat, _ k: String) { encode(Double(v.short), forKey: k) }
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
            c.thing("_text") { l.text = $0 }; c.thing("_fontName") { l.fontName = $0 }
            c.number("_fontSize") { l.fontSize = $0 }
            c.colour("_fontColor") { l.fontColor = $0 }
            c.whole("_horizontalAlignmentMode") { l.horizontalAlignmentMode = SKLabelHorizontalAlignmentMode(rawValue: $0) ?? .center }
            c.whole("_verticalAlignmentMode") { l.verticalAlignmentMode = SKLabelVerticalAlignmentMode(rawValue: $0) ?? .baseline }
            c.whole("_numberOfLines") { l.numberOfLines = $0 }; c.number("_preferredMaxLayoutWidth") { l.preferredMaxLayoutWidth = $0 }
            c.colour("_color") { l.color = $0 }; c.number("_labelColorBlend") { l.colorBlendFactor = $0 }; c.whole("_labelBlendMode") { l.blendMode = SKBlendMode(rawValue: $0) ?? .alpha }
            c.thing("_attributedText") { l.attributedText = $0 }
        case let s as SKShapeNode:
            c.thing("_cgPath") { (all: [Any]) in s.path = Archive.path(all) }
            c.number("_lineWidth") { s.lineWidth = $0 }; c.number("_smoothWidth") { s.glowWidth = $0 }; c.flag("_smoothStroke") { s.isAntialiased = $0 }; c.number("_miterLimit") { s.miterLimit = $0 }
            c.whole("_lineCap") { s.lineCap = CGLineCap(rawValue: Int32($0)) ?? .butt }; c.whole("_lineJoin") { s.lineJoin = CGLineJoin(rawValue: Int32($0)) ?? .bevel }
            c.colour("_strokeColor") { s.strokeColor = $0 }; c.colour("_fillColor") { s.fillColor = $0 }; c.thing("_fillTexture") { s.fillTexture = $0 }
        case let s as SKCropNode: c.thing("_mask") { s.maskNode = $0 }
        case let s as SKScene:
            c.room("Scene_bounds") { s.size = $0.size }
            c.size("_size") { s.size = $0 }
            c.point("_anchorPoint") { s.anchorPoint = $0 }
            c.whole("_scaleMode") { s.scaleMode = SKSceneScaleMode(rawValue: $0) ?? .fill }
            c.colour("_backgroundColor") { s.backgroundColor = $0 }
            c.thing("_physicsWorld") { (w: SKPhysicsWorld) in (s.physicsWorld.gravity, s.physicsWorld.speed) = (w.gravity, w.speed) }
            s.readEffects(c)
        case let e as SKEffectNode: e.readEffects(c)
        default: break
        }
        c.thing("_children") { (all: [Any]) in for n in all { if let n = n as? SKNode { addChild(n) } } }
        if let s = self as? SKScene { c.thing("_camera") { s.camera = $0 } }
        c.thing("_PKPhysicsBody") { physicsBody = $0 }
        c.thing("_constraints") { constraints = $0 }
        // Those with a name are in both.
        var named: [SKAction] = []
        c.thing("_keyedActions") { (all: NSDictionary) in for (k, a) in all { if let k = k as? String, let a = a as? SKAction { named.append(a); run(a, withKey: k) } } }
        c.thing("_actions") { (all: [Any]) in for a in all { if let a = a as? SKAction, !named.contains(where: { $0 === a }) { run(a) } } }
    }
    func write(_ c: NSCoder) {
        c.put(position, "_position")
        for (k, v) in [("_zPosition", zPosition), ("_zRotation", zRotation), ("_xRotation", 0), ("_yRotation", 0), ("_xScale", xScale), ("_yScale", yScale), ("_opacity", alpha)] { c.put(v, k) }
        if speed != 1 { c.put(speed, "_speed") }
        c.put(isHidden, "_hidden"); c.put(isPaused, "_paused"); if isUserInteractionEnabled, !(self is SKScene) { c.put(true, "_userInteractionEnabled") }
        c.encode(name as Any?, forKey: "_name"); c.encode(userData as Any?, forKey: "_userData"); c.encode(String(describing: type(of: self)) as Any?, forKey: "_originalClass"); c.put(53_001_001, "_version")
        c.encode(children as Any?, forKey: "_children")
        if let body { c.encode(body as Any?, forKey: "_PKPhysicsBody") }
        if let constraints { c.encode(constraints as Any?, forKey: "_constraints") }
        let all = allActions
        if !all.isEmpty { c.encode(all.map(\.1) as Any?, forKey: "_actions") }
        let named = Dictionary(all.compactMap { k, a in k.map { ($0, a) } }) { $1 }
        if !named.isEmpty { c.encode(named as Any?, forKey: "_keyedActions") }
        switch self {
        case let e as SKEmitterNode: e.writes(c)
        case let s as SKSpriteNode:
            c.encode(s.texture as Any?, forKey: "_texture"); c.encode(NSValue(cgRect: s.room!) as Any?, forKey: "_bounds")
            c.put(s.color, "_baseColor"); c.put(s.colorBlendFactor, "_colorMix"); c.put(s.blendMode.rawValue, "_blendMode")
            c.put(s.anchorPoint, "_anchorPoint"); c.encode(NSValue(cgRect: s.centerRect) as Any?, forKey: "_centerRect")
            for (k, m) in [("_lightingBitMask", s.lightingBitMask), ("_shadowCastBitMask", s.shadowCastBitMask), ("_shadowedBitMask", s.shadowedBitMask)] { c.encode(Int(m), forKey: k) }
        case let l as SKLabelNode:
            c.encode(l.text as Any?, forKey: "_text"); c.encode(l.fontName as Any?, forKey: "_fontName"); c.lay(l.fontSize, "_fontSize"); c.lay(l.fontColor ?? .paper, "_fontColor"); c.lay(l.color ?? .paper, "_color")
            c.lay(l.colorBlendFactor, "_labelColorBlend"); c.encode(l.blendMode.rawValue, forKey: "_labelBlendMode"); c.encode(l.attributedText as Any?, forKey: "_attributedText")
            c.put(CGFloat(l.horizontalAlignmentMode.rawValue), "_horizontalAlignmentMode"); c.put(CGFloat(l.verticalAlignmentMode.rawValue), "_verticalAlignmentMode")
            c.put(l.numberOfLines, "_numberOfLines"); c.put(l.preferredMaxLayoutWidth, "_preferredMaxLayoutWidth")
        case let s as SKShapeNode:
            if let p = s.path { c.encode(Archive.parts(p) as Any?, forKey: "_cgPath") }
            c.put(s.lineWidth, "_lineWidth"); c.put(s.glowWidth, "_smoothWidth"); c.put(s.isAntialiased, "_smoothStroke"); c.put(s.strokeColor, "_strokeColor"); c.put(s.fillColor, "_fillColor")
            c.encode(Int(s.lineCap.rawValue), forKey: "_lineCap"); c.encode(Int(s.lineJoin.rawValue), forKey: "_lineJoin"); c.lay(s.miterLimit, "_miterLimit"); c.encode(s.fillTexture as Any?, forKey: "_fillTexture")
        case let s as SKCropNode: c.encode(s.maskNode as Any?, forKey: "_mask")
        case let s as SKScene:
            c.encode(NSValue(cgRect: CGRect(origin: .zero, size: s.size)) as Any?, forKey: "Scene_bounds"); c.encode(NSValue(cgRect: s.room!) as Any?, forKey: "_visibleRect"); c.put(s.anchorPoint, "_anchorPoint")
            c.put(s.scaleMode.rawValue, "_scaleMode"); c.put(s.backgroundColor, "_backgroundColor"); c.encode(s.camera as Any?, forKey: "_camera"); c.encode(s.physicsWorld as Any?, forKey: "_physicsWorld")
            s.writeEffects(c)
        case let e as SKEffectNode: e.writeEffects(c)
        default: break
        }
    }
}
private extension NSCoder {
    func lay(_ c: UIColor, _ k: String) { let p = c.cgColor.parts; lay(p.0, k + "R"); lay(p.1, k + "G"); lay(p.2, k + "B"); lay(p.3, k + "A") }
}
private extension SKEffectNode {
    func readEffects(_ c: NSCoder) {
        c.flag("_shouldEnableEffects") { shouldEnableEffects = $0 }; c.flag("_shouldCenterFilter") { shouldCenterFilter = $0 }; c.flag("_shouldRasterize") { shouldRasterize = $0 }
        c.whole("_blendMode") { blendMode = SKBlendMode(rawValue: $0) ?? .alpha }; c.thing("_filter") { filter = $0 }
    }
    func writeEffects(_ c: NSCoder) {
        c.put(shouldEnableEffects, "_shouldEnableEffects"); c.put(shouldCenterFilter, "_shouldCenterFilter"); c.put(shouldRasterize, "_shouldRasterize")
        c.put(blendMode.rawValue, "_blendMode"); if let filter { c.encode(filter as Any?, forKey: "_filter") }
    }
}
extension CGFloat {
    /// What is left of it in four bytes
    var short: Double { Double(Float(self)) }
}
extension Archive {
    /// A path is a list of its steps, each with its kind and its points.
    static func path(_ all: [Any]) -> CGPath {
        let p = CGMutablePath()
        for one in all {
            guard let d = one as? NSDictionary, let kind = (d["type"] as? NSNumber)?.intValue else { continue }
            let at = (d["points"] as? [Any] ?? []).compactMap { ($0 as? NSValue)?.cgPointValue }
            switch (kind, at.count) {
            case (0, 1): p.move(to: at[0])
            case (1, 1): p.addLine(to: at[0])
            case (2, 2): p.addQuadCurve(to: at[1], control: at[0])
            case (3, 3): p.addCurve(to: at[2], control1: at[0], control2: at[1])
            case (4, _): p.closeSubpath()
            default: break
            }
        }
        return p
    }
    static func parts(_ p: CGPath) -> [NSDictionary] {
        var all: [NSDictionary] = []
        p.applyWithBlock { e in
            let kind = Int(e.pointee.type.rawValue), at = e.pointee.points
            all.append(["type": NSNumber(value: kind), "points": (0..<[1, 1, 2, 3, 0][kind]).map { NSValue(cgPoint: at[$0]) } as [Any]] as NSDictionary)
        }
        return all
    }
}

// MARK: Bodies

private extension Vec { var point: CGPoint { CGPoint(x: x, y: y) } }

/// What Apple's calls a body in its files, and the world that they are in
final class PKPhysicsBody: SKPhysicsBody {}
final class PKPhysicsWorld: SKPhysicsWorld {}

extension SKPhysicsBody {
    /// The pieces that an archive has, and whether they are edges
    static func pieces(_ c: NSCoder) -> ([Piece], SKPhysicsBody.Form) {
        func at(_ k: String) -> Vec { var p = CGPoint.zero; c.point(k) { p = $0 }; return Vec(p) }
        switch c.decodeInteger(forKey: "_shapeType") {
        case 1: return ([Piece(corners: [at("_p0")], radius: c.decodeDouble(forKey: "_radius"))], .circle)
        case 2:
            var s = CGSize.zero
            c.size("_size") { s = $0 }
            return ([box(s, at("_p0").point)], .rectangle)
        case 4: return ([Piece(corners: [at("_p0"), at("_p1")])], .edge)
        case let k where k == 5 || k == 6:
            var p: CGPath?
            c.thing("_path") { (all: [Any]) in p = Archive.path(all) }
            return (chain(p?.stops() ?? [], closed: k == 6), k == 6 ? .loop : .chain)
        case 7:
            // Three texts for each
            var all: [Piece] = []
            for i in 0..<c.decodeInteger(forKey: "_compoundBodyCount") {
                guard (c.decodeObject(forKey: "$\(3 * i)") as? String) == "circle", let r = c.decodeObject(forKey: "$\(3 * i + 1)") as? String, let p = c.decodeObject(forKey: "$\(3 * i + 2)") as? String else { unready("a body of several parts that aren't circles out of an archive") }
                all.append(Piece(corners: [Vec(NSCoder.cgPoint(for: p))], radius: Double(NSCoder.cgPoint(for: r).x)))
            }
            return (all, .compound)
        case let k: unready("a body of SpriteKit's physics out of an archive that has the form \(k)")
        }
    }
    func read(_ c: NSCoder) {
        c.number("density") { density = $0 }; c.number("friction") { friction = $0 }; c.number("restitution") { restitution = $0 }; c.number("charge") { charge = $0 }
        c.number("linearDamping") { linearDamping = $0 }; c.number("angularDamping") { angularDamping = $0 }
        c.flag("dynamic") { isDynamic = $0 }; c.flag("allowRotation") { allowsRotation = $0 }; c.flag("affectedByGravity") { affectedByGravity = $0 }; c.flag("pinned") { pinned = $0 }; c.flag("needsContinuousCollsionDetection") { usesPreciseCollisionDetection = $0 }
        func mask(_ k: String, _ f: (UInt32) -> Void) { c.whole(k) { f(UInt32(truncatingIfNeeded: $0)) } }
        mask("categoryBitMask") { categoryBitMask = $0 }; mask("collisionBitMask") { collisionBitMask = $0 }; mask("intersectionTestBitMask") { contactTestBitMask = $0 }; mask("fieldBitMask") { fieldBitMask = $0 }
        c.point("linearVelocity") { velocity = CGVector(dx: $0.x, dy: $0.y) }; c.number("angularVelocity") { angularVelocity = $0 }
    }
    func write(_ c: NSCoder) {
        if form == .polygon { unready("a body of SpriteKit's physics in an archive that has corners") }
        c.encode(form.rawValue, forKey: "_shapeType")
        switch form {
        case .circle: c.encode(pieces[0].corners[0].point, forKey: "_p0"); c.lay(CGFloat(pieces[0].radius), "_radius")
        case .rectangle: let (a, b) = (pieces[0].corners[0], pieces[0].corners[2]); c.encode(((a + b) * 0.5).point, forKey: "_p0"); c.encode(CGSize(width: b.x - a.x, height: b.y - a.y), forKey: "_size")
        case .edge: c.encode(pieces[0].corners[0].point, forKey: "_p0"); c.encode(pieces[0].corners[1].point, forKey: "_p1")
        case .chain, .loop: let p = CGMutablePath(); if let f = pieces.first { p.addLines(between: [f.corners[0].point] + pieces.map { $0.corners[1].point }) }; c.encode(Archive.parts(p) as Any?, forKey: "_path")
        case .compound where pieces.allSatisfy { $0.corners.count == 1 }:
            c.encode(pieces.count, forKey: "_compoundBodyCount")
            for (i, p) in pieces.enumerated() { for (k, s) in ["circle", NSCoder.string(for: CGPoint(x: p.radius, y: 0)), NSCoder.string(for: p.corners[0].point)].enumerated() { c.encode(s as Any?, forKey: "$\(3 * i + k)") } }
        default: unready("a body of SpriteKit's physics in an archive that has corners")
        }
        for (k, v) in [("density", density), ("friction", friction), ("restitution", restitution), ("charge", charge), ("linearDamping", linearDamping), ("angularDamping", angularDamping), ("angularVelocity", angularVelocity), ("_edgeRadius", form == .rectangle ? 0.001 : 0.009)] { c.lay(v, k) }
        for (k, v) in [("dynamic", isDynamic), ("allowRotation", allowsRotation), ("affectedByGravity", affectedByGravity), ("pinned", pinned), ("needsContinuousCollsionDetection", usesPreciseCollisionDetection)] { c.encode(v, forKey: k) }
        for (k, v) in [("categoryBitMask", categoryBitMask), ("collisionBitMask", collisionBitMask), ("intersectionTestBitMask", contactTestBitMask), ("fieldBitMask", fieldBitMask)] { c.encode(Int32(bitPattern: v), forKey: k) }
        c.encode(CGPoint(x: velocity.dx, y: velocity.dy), forKey: "linearVelocity")
    }
}
extension SKPhysicsWorld {
    func read(_ c: NSCoder) { c.point("gravity") { gravity = CGVector(dx: $0.x, dy: $0.y) }; c.number("speedMultiplier") { speed = $0 } }
    func write(_ c: NSCoder) { c.encode(CGPoint(x: gravity.dx, y: gravity.dy), forKey: "gravity"); c.lay(speed, "speedMultiplier") }
}

// MARK: Actions

final class SKMove: SKAction {}
final class SKRotate: SKAction {}
final class SKScale: SKAction {}
final class SKFade: SKAction {}
final class SKHide: SKAction {}
final class SKRemove: SKAction {}
final class SKWait: SKAction {}
final class SKGroup: SKAction {}
final class SKSequence: SKAction {}
final class SKRepeat: SKAction {}
final class SKAnimate: SKAction {}
final class SKPlaySound: SKAction {}

extension SKAction {
    /// Apple's class for it, and our own of that name where a file can have one
    var called: (String, AnyClass?) {
        func first(_ p: Part?) -> (String, AnyClass?) {
            switch p {
            case .x, .y: ("SKMove", SKMove.self)
            case .turn: ("SKRotate", SKRotate.self)
            case .wide, .high: ("SKScale", SKScale.self)
            case .alpha: ("SKFade", SKFade.self)
            case .width, .height: ("SKResize", nil)
            case .mix: ("SKColorize", nil)
            case .speed: ("SKSpeed", nil)
            default: ("SKAction", nil)
            }
        }
        switch kind {
        case .adds(let a), .times(let a): return first(a.first?.0)
        case .sets(let a): return first(a.first?.0)
        case .turns: return ("SKRotate", SKRotate.self)
        case .hides: return ("SKHide", SKHide.self)
        case .leaves: return ("SKRemove", SKRemove.self)
        case .waits: return ("SKWait", SKWait.self)
        case .all: return ("SKGroup", SKGroup.self)
        case .each: return ("SKSequence", SKSequence.self)
        case .again: return ("SKRepeat", SKRepeat.self)
        case .pictures: return ("SKAnimate", SKAnimate.self)
        case .sound: return ("SKPlaySound", SKPlaySound.self)
        case .once: return ("SKRunBlock", nil)
        case .goesOn: return ("SKCustomAction", nil)
        case .colours: return ("SKColorize", nil)
        case .path: return ("SKFollowPath", nil)
        default: return ("SKAction", nil)
        }
    }
    static func read(_ type: AnyClass, _ c: NSCoder) -> (Kind, Double) {
        func v(_ k: String) -> CGFloat { CGFloat(c.decodeDouble(forKey: k)) }
        func on(_ k: String) -> Bool { c.decodeBool(forKey: k) }
        func all() -> [SKAction] { (c.decodeObject(forKey: "_actions") as? [Any] ?? []).compactMap { $0 as? SKAction } }
        let d = c.decodeDouble(forKey: "_duration"), adds = c.decodeDouble(forKey: "_isRelative") != 0
        func both(_ x: (Part, CGFloat), _ y: (Part, CGFloat)) -> [(Part, CGFloat)] { (on("_useX") ? [x] : []) + (on("_useY") ? [y] : []) }
        switch type {
        case is SKMove.Type: let p = both((.x, v("_posTarget.x")), (.y, v("_posTarget.y"))); return (adds ? .adds(p) : .sets(p), d)
        case is SKRotate.Type: let a = v("_rotZ"); return (on("_isUnitArc") ? .turns(a) : adds ? .adds([(.turn, a)]) : .sets([(.turn, a)]), d)
        case is SKScale.Type:
            if on("_isTargetSizeBased") { unready("an action out of an archive that makes a sprite as large as something") }
            let p = both((.wide, v("_scaleTargetX")), (.high, v("_scaleTargetY")))
            return (adds ? .times(p) : .sets(p), d)
        case is SKFade.Type: let p = [(Part.alpha, v("_alphaTarget"))]; return (adds ? .adds(p) : .sets(p), d)
        case is SKHide.Type: return (.hides(on("_hiddenValue")), 0)
        case is SKRemove.Type: return (.leaves, 0)
        case is SKWait.Type: return (.waits(d, v("_durationRange")), d)
        case is SKGroup.Type: return (.all(all()), 0)
        case is SKSequence.Type: return (.each(all()), 0)
        case is SKRepeat.Type: guard let a = c.decodeObject(forKey: "_repeatedAction") as? SKAction else { return (.nothing, 0) }; return (.again(a, on("_forever") ? nil : c.decodeInteger(forKey: "_timesToRepeat")), 0)
        case is SKAnimate.Type: let t = (c.decodeObject(forKey: "_textures") as? [Any] ?? []).compactMap { $0 as? SKTexture }; return (.pictures(t, resize: on("_resize"), restore: on("_restore")), c.decodeDouble(forKey: "_timePerFrame") * Double(t.count))
        case is SKPlaySound.Type: return (.sound(c.decodeObject(forKey: "_fileName") as? String ?? "", waits: on("_wait")), 0)
        default: unready("an action out of an archive (\(type))")
        }
    }
    func write(_ c: NSCoder) {
        guard called.1 != nil else { unready("an action in an archive (\(called.0))") }
        c.put(CGFloat(duration), "_duration"); c.put(timingMode.rawValue, "_timingMode")
        func both(_ all: [(Part, CGFloat)], _ x: Part, _ y: Part, _ a: String, _ b: String) { for (p, k, u) in [(x, a, "_useX"), (y, b, "_useY")] { let v = all.first { $0.0 == p }; c.put(v != nil, u); c.put(v?.1 ?? 0, k) } }
        func parts(_ all: [(Part, CGFloat)], _ more: Bool) {
            switch all.first?.0 {
            case .x, .y: c.put(more, "_isRelative"); both(all, .x, .y, "_posTarget.x", "_posTarget.y")
            case .wide, .high: c.put(more, "_isRelative"); both(all, .wide, .high, "_scaleTargetX", "_scaleTargetY")
            case .turn: c.put(more, "_isRelative"); c.put(all[0].1, "_rotZ"); c.put(true, "_useZ"); c.put(false, "_isUnitArc")
            default: c.put(more ? 1 as CGFloat : 0, "_isRelative"); c.put(all[0].1, "_alphaTarget")
            }
        }
        switch kind {
        case .adds(let a), .times(let a): parts(a, true)
        case .sets(let a): parts(a.compactMap { p, v in v.map { (p, $0) } }, false)
        case .turns(let a): c.put(false, "_isRelative"); c.put(a, "_rotZ"); c.put(true, "_useZ"); c.put(true, "_isUnitArc")
        case .hides(let on): c.put(on, "_hiddenValue")
        case .waits(_, let r): if r != 0 { c.put(r, "_durationRange") }
        case .all(let a), .each(let a): c.encode(a as Any?, forKey: "_actions")
        case .again(let a, let n): c.encode(a as Any?, forKey: "_repeatedAction"); c.put(n == nil, "_forever"); c.put(n ?? 0, "_timesToRepeat")
        case .pictures(let t, let resize, let restore): c.encode(t as Any?, forKey: "_textures"); c.put(resize, "_resize"); c.put(restore, "_restore"); c.put(CGFloat(duration / Double(max(1, t.count))), "_timePerFrame")
        case .sound(let n, let waits): c.encode(n as Any?, forKey: "_fileName"); c.put(waits, "_wait")
        default: break
        }
    }
}

// MARK: Ties

final class SKPositionConstraint: SKConstraint {}
final class SKDistanceConstraint: SKConstraint {}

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
