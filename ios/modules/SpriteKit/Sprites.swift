import UIKit
import AVFoundation
@_spi(Modules) import CoreGraphics

// What nodes show: pictures, colours, words, shapes and films.

@MainActor @preconcurrency open class SKSpriteNode: SKNode, SKWarpable {
    public init(texture: SKTexture?, color: UIColor, size: CGSize) { (self.texture, self.color, base) = (texture, color, size); super.init() }
    public convenience override init() { self.init(texture: nil, color: UIColor(red: 1, green: 1, blue: 1, alpha: 0), size: .zero) }
    public convenience init(texture: SKTexture?) { self.init(texture: texture, size: texture?.size() ?? .zero) }
    public convenience init(texture: SKTexture?, size: CGSize) { self.init(texture: texture, color: .white, size: size) }
    public convenience init(imageNamed n: String) { self.init(texture: SKTexture(imageNamed: n)) }
    public convenience init(imageNamed n: String, normalMapped: Bool) { if normalMapped { unready("light on a sprite (normalMapped)") as Void }; self.init(imageNamed: n) }
    public convenience init(texture: SKTexture?, normalMap: SKTexture?) { self.init(texture: texture); normalTexture = normalMap }
    public convenience init(color: UIColor, size: CGSize) { self.init(texture: nil, color: color, size: size) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }

    /// The size before its scale
    var base = CGSize.zero
    /// As large as it is with its scale
    open var size: CGSize {
        get { CGSize(width: base.width * abs(xScale), height: base.height * abs(yScale)) }
        set { base = CGSize(width: xScale == 0 ? 0 : newValue.width / abs(xScale), height: yScale == 0 ? 0 : newValue.height / abs(yScale)) }
    }
    open func scale(to s: CGSize) { (xScale, yScale) = (base.width == 0 ? 1 : s.width / base.width, base.height == 0 ? 1 : s.height / base.height) }
    open var texture: SKTexture? { didSet { if let texture, base == .zero { base = texture.size() } } }
    func shows(_ t: SKTexture, resize: Bool) { texture = t; if resize { base = t.size() } }
    open var color = UIColor.white, colorBlendFactor: CGFloat = 0, blendMode = SKBlendMode.alpha
    open var anchorPoint = CGPoint(x: 0.5, y: 0.5), centerRect = CGRect(x: 0, y: 0, width: 1, height: 1)
    open var normalTexture: SKTexture?
    open var lightingBitMask: UInt32 = 0 { didSet { if lightingBitMask != 0 { _noted("SpriteKit's lights aren't drawn: what they light looks as without them") } } }
    open var shadowCastBitMask: UInt32 = 0, shadowedBitMask: UInt32 = 0
    open var shader: SKShader? { didSet { shader?.isUsed() } }
    open var warpGeometry: SKWarpGeometry? { didSet { if warpGeometry != nil { unready("a node that is bent (SKWarpGeometry)") as Void } } }
    open var subdivisionLevels = 1
    override var room: CGRect? { CGRect(x: -anchorPoint.x * base.width, y: -anchorPoint.y * base.height, width: base.width, height: base.height) }
    override var shows: Bool { base.width != 0 && base.height != 0 }

    override func paint(_ list: DisplayList, _ alpha: CGFloat) {
        let r = room!
        guard let texture else { list.room(r, color, blendMode, alpha); return }
        let q: CGInterpolationQuality = texture.filteringMode == .nearest ? .none : .default, dye = ListFilter.dye(color, colorBlendFactor), from = texture.piece
        guard centerRect != CGRect(x: 0, y: 0, width: 1, height: 1) else { list.picture(texture.image, from: from, in: r, quality: q, blend: blendMode, alpha, filter: dye); return }
        // The corners keep the size that they have in the picture, and what lies between them is stretched.
        let own = texture.size(), c = centerRect, (sx, sy) = (max(abs(xScale), 1e-6), max(abs(yScale), 1e-6))
        func cuts(_ low: CGFloat, _ high: CGFloat, _ own: CGFloat, _ from: CGFloat, _ long: CGFloat, _ s: CGFloat) -> [CGFloat] {
            let a = low * own / s, b = (1 - high) * own / s, k = a + b > long ? long / (a + b) : 1
            return [from, from + a * k, from + long - b * k, from + long]
        }
        let xs = cuts(c.minX, c.maxX, own.width, r.minX, r.width, sx), ys = cuts(c.minY, c.maxY, own.height, r.minY, r.height, sy), us = [0, c.minX, c.maxX, 1], vs = [0, c.minY, c.maxY, 1]
        // Where two of them meet, each covers its part of a px, and the two are added up.
        list.layer(blendMode, alpha) {
            for i in 0..<3 { for k in 0..<3 where xs[i + 1] > xs[i] && ys[k + 1] > ys[k] && us[i + 1] > us[i] && vs[k + 1] > vs[k] {
                list.picture(texture.image, from: CGRect(x: from.minX + us[i] * from.width, y: from.minY + (1 - vs[k + 1]) * from.height, width: (us[i + 1] - us[i]) * from.width, height: (vs[k + 1] - vs[k]) * from.height), in: CGRect(x: xs[i], y: ys[k], width: xs[i + 1] - xs[i], height: ys[k + 1] - ys[k]), quality: q, blend: .add, 1, filter: dye)
            } }
        }
    }
    override func take(_ o: SKNode) {
        super.take(o)
        guard let o = o as? SKSpriteNode else { return }
        (texture, color, base, colorBlendFactor, blendMode, anchorPoint, centerRect, normalTexture) = (o.texture, o.color, o.base, o.colorBlendFactor, o.blendMode, o.anchorPoint, o.centerRect, o.normalTexture)
        (lightingBitMask, shadowCastBitMask, shadowedBitMask) = (o.lightingBitMask, o.shadowCastBitMask, o.shadowedBitMask)
    }
    override var about: String { "texture:[\(texture.map { "\($0)" } ?? "nil")] " }
    override var aboutSize: String { "size:\(NSCoder.string(for: size)) anchor:\(NSCoder.string(for: anchorPoint)) rotation:\(two(zRotation)) " }
}
extension ListFilter {
    /// Times a colour, as far as it is said
    static func dye(_ c: UIColor, _ k: CGFloat) -> ListFilter? {
        guard k > 0 else { return nil }
        let (r, g, b, a) = c.cgColor.parts, k = min(1, k)
        func part(_ v: CGFloat) -> CGFloat { 1 + (v - 1) * k }
        guard r < 1 || g < 1 || b < 1 || a < 1 else { return nil }
        return .colors([part(r), 0, 0, 0, 0, 0, part(g), 0, 0, 0, 0, 0, part(b), 0, 0, 0, 0, 0, part(a), 0])
    }
}
extension DisplayList {
    @MainActor func room(_ r: CGRect, _ c: UIColor, _ m: SKBlendMode, _ alpha: CGFloat) {
        if m.filter == nil { fill(.rect(r), .color(c.cgColor), blend: m.own, opacity: alpha) } else { layer(m, alpha) { fill(.rect(r), .color(c.cgColor)) } }
    }
}

// MARK: Words

@_foreign public enum SKLabelHorizontalAlignmentMode: Int, Sendable { case center, left, right }
@_foreign public enum SKLabelVerticalAlignmentMode: Int, Sendable { case baseline, center, top, bottom }

@MainActor @preconcurrency open class SKLabelNode: SKNode {
    public override init() { super.init() }
    public init(fontNamed n: String?) { super.init(); if let n { fontName = n } }
    public convenience init(text: String?) { self.init(); self.text = text }
    public convenience init(attributedText: NSAttributedString?) { self.init(); self.attributedText = attributedText }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open var text: String? { didSet { if text != oldValue { attributedText = nil; changed() } } }
    open var attributedText: NSAttributedString? { didSet { if let s = attributedText?.string { text = s; return changedAs(oldValue) }; changed() } }
    private func changedAs(_ old: NSAttributedString?) { changed() }
    open var fontName: String? = "HelveticaNeue-UltraLight" { didSet { changed() } }
    open var fontSize: CGFloat = 32 { didSet { changed() } }
    open var fontColor: UIColor? = .white { didSet { changed() } }
    open var color: UIColor?, colorBlendFactor: CGFloat = 0, blendMode = SKBlendMode.alpha
    open var horizontalAlignmentMode = SKLabelHorizontalAlignmentMode.center { didSet { changed() } }
    open var verticalAlignmentMode = SKLabelVerticalAlignmentMode.baseline { didSet { changed() } }
    open var numberOfLines = 1 { didSet { changed() } }
    open var preferredMaxLayoutWidth: CGFloat = 0 { didSet { changed() } }
    open var lineBreakMode = NSLineBreakMode.byTruncatingTail { didSet { changed() } }
    private func changed() { (set, drawn) = (nil, nil) }

    private var set: (lines: [(CTLine, CGPoint)], ink: CGRect)?, drawn: CGImage?
    private var words: NSAttributedString {
        if let attributedText { let s = NSMutableAttributedString(attributedString: attributedText); s.enumerateAttribute(.foregroundColor, in: NSRange(location: 0, length: s.length)) { c, r, _ in s.addAttribute(Self.ink, value: (c as? UIColor ?? .black).cgColor, range: r) }; return s }
        let f = UIFont(name: fontName ?? "", size: fontSize) ?? UIFont(name: "HelveticaNeue-UltraLight", size: fontSize) ?? .systemFont(ofSize: fontSize, weight: .ultraLight)
        return NSAttributedString(string: text ?? "", attributes: [.font: f, Self.ink: (fontColor ?? .white).cgColor])
    }
    private static let ink = NSAttributedString.Key(kCTForegroundColorAttributeName as String)
    /// Its lines, each with where it begins, and the room of their ink, which is what it is aligned by.
    private var placed: (lines: [(CTLine, CGPoint)], ink: CGRect) {
        if let set { return set }
        let words = words, t = CTTypesetterCreateWithAttributedString(words), long = (words.string as NSString).length, wide = preferredMaxLayoutWidth > 0 ? Double(preferredMaxLayoutWidth) : Double.greatestFiniteMagnitude
        var lines: [(CTLine, CGPoint)] = [], i = 0, y: CGFloat = 0, ink = CGRect.null
        while i < long, numberOfLines == 0 || lines.count < numberOfLines {
            let isLast = numberOfLines > 0 && lines.count == numberOfLines - 1, n = numberOfLines == 1 ? long : max(1, CTTypesetterSuggestLineBreak(t, i, wide))
            var l = CTTypesetterCreateLine(t, CFRange(location: i, length: isLast && numberOfLines != 1 ? long - i : n))
            if isLast, preferredMaxLayoutWidth > 0, let cut = CTLineCreateTruncatedLine(l, wide, .end, nil) { l = cut }
            var (up, down, lead): (CGFloat, CGFloat, CGFloat) = (0, 0, 0)
            let w = CGFloat(CTLineGetTypographicBounds(l, &up, &down, &lead))
            if !lines.isEmpty { y -= up + down + lead }
            let x: CGFloat = switch horizontalAlignmentMode { case .center: -w / 2; case .left: 0; case .right: -w }
            lines.append((l, CGPoint(x: x, y: y)))
            let r = CTLineGetImageBounds(l, nil)
            if !r.isNull, !r.isEmpty { ink = ink.union(r.offsetBy(dx: x, dy: y)) }
            i += n
        }
        if ink.isNull { ink = .zero }
        // What is set over several lines stands on the last of them.
        let up: CGFloat = switch verticalAlignmentMode { case .baseline: -y; case .center: -ink.midY; case .top: -ink.maxY; case .bottom: -ink.minY }
        let all = (lines: lines.map { ($0.0, CGPoint(x: $0.1.x, y: $0.1.y + up)) }, ink: ink.offsetBy(dx: 0, dy: up))
        set = all
        return all
    }
    override var room: CGRect? { placed.ink }
    override var shows: Bool { !placed.ink.isEmpty }
    /// What is drawn in a context whose first point is at the bottom left
    static func picture(_ s: CGSize, _ f: (CGContext) -> Void) -> CGImage? {
        guard s.width > 0, s.height > 0 else { return nil }
        let form = UIGraphicsImageRendererFormat()
        form.scale = UIScreen.main.scale
        return UIGraphicsImageRenderer(size: s, format: form).image { c in c.cgContext.translateBy(x: 0, y: s.height); c.cgContext.scaleBy(x: 1, y: -1); c.cgContext.textMatrix = .identity; f(c.cgContext) }.cgImage
    }
    override func paint(_ list: DisplayList, _ alpha: CGFloat) {
        let p = placed, r = CGRect(x: p.ink.minX.rounded(.down) - 1, y: p.ink.minY.rounded(.down) - 1, width: p.ink.width.rounded(.up) + 3, height: p.ink.height.rounded(.up) + 3)
        if drawn == nil { drawn = Self.picture(r.size) { c in for (l, at) in p.lines { c.textPosition = CGPoint(x: at.x - r.minX, y: at.y - r.minY); CTLineDraw(l, c) } } }
        if let drawn { list.picture(drawn, in: r, blend: blendMode, alpha, filter: color.flatMap { ListFilter.dye($0, colorBlendFactor) }) }
    }
    override func take(_ o: SKNode) {
        super.take(o)
        guard let o = o as? SKLabelNode else { return }
        (text, fontName, fontSize, fontColor, color, colorBlendFactor, blendMode) = (o.text, o.fontName, o.fontSize, o.fontColor, o.color, o.colorBlendFactor, o.blendMode)
        (horizontalAlignmentMode, verticalAlignmentMode, numberOfLines, preferredMaxLayoutWidth, lineBreakMode) = (o.horizontalAlignmentMode, o.verticalAlignmentMode, o.numberOfLines, o.preferredMaxLayoutWidth, o.lineBreakMode)
        if let a = o.attributedText { attributedText = a }
    }
    override var about: String { "text:'\(text ?? "(null)")' fontName:'\(fontName ?? "(null)")' " }
}

// MARK: Shapes

@MainActor @preconcurrency open class SKShapeNode: SKNode {
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(path: CGPath) { self.init(); self.path = path }
    public convenience init(path: CGPath, centered: Bool) {
        let b = path.boundingBoxOfPath
        var t = CGAffineTransform(translationX: -b.midX, y: -b.midY)
        self.init(path: centered ? path.copy(using: &t) ?? path : path)
    }
    public convenience init(rect: CGRect) { self.init(path: CGPath(rect: rect, transform: nil)) }
    public convenience init(rectOf s: CGSize) { self.init(rect: CGRect(x: -s.width / 2, y: -s.height / 2, width: s.width, height: s.height)) }
    public convenience init(rect: CGRect, cornerRadius r: CGFloat) { self.init(path: CGPath(roundedRect: rect, cornerWidth: r, cornerHeight: r, transform: nil)) }
    public convenience init(rectOf s: CGSize, cornerRadius r: CGFloat) { self.init(rect: CGRect(x: -s.width / 2, y: -s.height / 2, width: s.width, height: s.height), cornerRadius: r) }
    public convenience init(circleOfRadius r: CGFloat) { self.init(ellipseIn: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r)) }
    public convenience init(ellipseIn r: CGRect) { self.init(path: CGPath(ellipseIn: r, transform: nil)) }
    public convenience init(ellipseOf s: CGSize) { self.init(ellipseIn: CGRect(x: -s.width / 2, y: -s.height / 2, width: s.width, height: s.height)) }
    public convenience init(points: UnsafeMutablePointer<CGPoint>, count n: Int) { let p = CGMutablePath(); if n > 0 { p.addLines(between: Array(UnsafeBufferPointer(start: points, count: n))) }; self.init(path: p) }
    /// A soft line through all of them, each point's direction that from the one before to the one after
    public convenience init(splinePoints points: UnsafeMutablePointer<CGPoint>, count n: Int) {
        let all = Array(UnsafeBufferPointer(start: points, count: n)), p = CGMutablePath()
        func way(_ i: Int) -> CGVector { let a = all[max(0, i - 1)], b = all[min(n - 1, i + 1)]; return CGVector(dx: (b.x - a.x) / 6, dy: (b.y - a.y) / 6) }
        for i in all.indices {
            if i == 0 { p.move(to: all[0]); continue }
            let (u, v) = (way(i - 1), way(i))
            p.addCurve(to: all[i], control1: CGPoint(x: all[i - 1].x + u.dx, y: all[i - 1].y + u.dy), control2: CGPoint(x: all[i].x - v.dx, y: all[i].y - v.dy))
        }
        self.init(path: p)
    }
    open var path: CGPath?, strokeColor = UIColor.white, fillColor = UIColor.clear, blendMode = SKBlendMode.alpha, isAntialiased = true
    open var lineWidth: CGFloat = 1, glowWidth: CGFloat = 0, lineCap = CGLineCap.butt, lineJoin = CGLineJoin.miter, miterLimit: CGFloat = 10
    open var strokeTexture: SKTexture?, fillTexture: SKTexture?
    open var strokeShader: SKShader? { didSet { strokeShader?.isUsed() } }
    open var fillShader: SKShader? { didSet { fillShader?.isUsed() } }
    open var lineLength: CGFloat { path.map { Trail($0).long } ?? 0 }
    override var room: CGRect? { path.map { p in let k = -(lineWidth / 2 + glowWidth); return p.boundingBoxOfPath.insetBy(dx: k, dy: k) } }
    override var shows: Bool { path != nil }
    override func paint(_ list: DisplayList, _ alpha: CGFloat) {
        guard let path else { return }
        func draw(_ alpha: CGFloat, _ m: CGBlendMode) {
            if fillColor.cgColor.alpha > 0 {
                if let t = fillTexture {
                    let b = path.boundingBoxOfPath
                    list.save(); list.clip(.path(path)); list.picture(t.image, from: t.piece, in: b, blend: blendMode, alpha, filter: .dye(fillColor, 1)); list.restore()
                } else { list.fill(.path(path), .color(fillColor.cgColor), blend: m, opacity: alpha, smooth: isAntialiased) }
            }
            guard strokeColor.cgColor.alpha > 0, lineWidth > 0 || glowWidth > 0 else { return }
            if glowWidth > 0 {
                list.layer(opacity: alpha, blend: m, filters: [.blur(glowWidth / 2)])
                list.stroke(.path(path), .color(strokeColor.cgColor), ListLine(lineWidth + glowWidth, cap: lineCap, join: lineJoin, miter: miterLimit))
                list.restore()
            }
            if lineWidth > 0 { list.stroke(.path(path), .color(strokeColor.cgColor), ListLine(lineWidth, cap: lineCap, join: lineJoin, miter: miterLimit), blend: m, opacity: alpha, smooth: isAntialiased) }
        }
        if blendMode.filter == nil { draw(alpha, blendMode.own) } else { list.layer(blendMode, alpha) { draw(1, .normal) } }
    }
    override func take(_ o: SKNode) {
        super.take(o)
        guard let o = o as? SKShapeNode else { return }
        (path, strokeColor, fillColor, blendMode, isAntialiased, strokeTexture, fillTexture) = (o.path, o.strokeColor, o.fillColor, o.blendMode, o.isAntialiased, o.strokeTexture, o.fillTexture)
        (lineWidth, glowWidth, lineCap, lineJoin, miterLimit) = (o.lineWidth, o.glowWidth, o.lineCap, o.lineJoin, o.miterLimit)
    }
}

// MARK: Turned in space

/// A node that can be turned about the other two axes as well: it gets narrower or lower by that.
@MainActor @preconcurrency open class SKTransformNode: SKNode {
    open var xRotation: CGFloat = 0, yRotation: CGFloat = 0
    override var matrix: CGAffineTransform { CGAffineTransform(scaleX: cos(yRotation), y: cos(xRotation)).concatenating(super.matrix) }
    open func setEulerAngles(_ a: SIMD3<Float>) { (xRotation, yRotation, zRotation) = (CGFloat(a.x), CGFloat(a.y), CGFloat(a.z)) }
    open func eulerAngles() -> SIMD3<Float> { SIMD3(Float(xRotation), Float(yRotation), Float(zRotation)) }
    override func take(_ o: SKNode) { super.take(o); if let o = o as? SKTransformNode { (xRotation, yRotation) = (o.xRotation, o.yRotation) } }
}

// MARK: Films and sounds

@MainActor @preconcurrency open class SKVideoNode: SKNode {
    private let player: AVPlayer
    public init(avPlayer p: AVPlayer) { player = p; super.init() }
    public convenience init(fileNamed n: String) { self.init(url: Bundle.main.bundleURL.appendingPathComponent(n)) }
    public convenience init(url: URL) { self.init(avPlayer: AVPlayer(url: url)) }
    public required init?(coder: NSCoder) { unready("a film in an archive") }
    open func play() { _noted("SpriteKit's films aren't drawn: a film goes on behind a black room"); player.play() }
    open func pause() { player.pause() }
    open var size = CGSize(width: 320, height: 240), anchorPoint = CGPoint(x: 0.5, y: 0.5)
    override var room: CGRect? { CGRect(x: -anchorPoint.x * size.width, y: -anchorPoint.y * size.height, width: size.width, height: size.height) }
    override var shows: Bool { true }
    override func paint(_ list: DisplayList, _ alpha: CGFloat) { list.fill(.rect(room!), .color(CGColor(gray: 0, alpha: 1)), opacity: alpha) }
}
@MainActor @preconcurrency open class SKAudioNode: SKNode {
    private var player: AVAudioPlayer?
    open var avAudioNode: AVAudioNode?
    open var autoplayLooped = true, isPositional = true
    var levels: [Part: CGFloat] = [:] { didSet { player?.volume = Float(levels[.volume] ?? 1); player?.pan = Float(levels[.pan] ?? 0) } }
    public override init() { super.init() }
    public init(avAudioNode n: AVAudioNode?) { super.init(); avAudioNode = n }
    public convenience init(fileNamed n: String) { self.init(url: Bundle.main.bundleURL.appendingPathComponent(n)) }
    public convenience init(url: URL) { self.init(); player = try? AVAudioPlayer(contentsOf: url); player?.numberOfLoops = -1 }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    func plays(_ on: Bool, stops: Bool = false) { if on { player?.play() } else { player?.pause(); if stops { player?.currentTime = 0 } } }
    private var begun = false
    override func live(_ seconds: Double) { if !begun { begun = true; if autoplayLooped { plays(true) } } }
}
