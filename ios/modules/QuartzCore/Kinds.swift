import CoreGraphics
@_spi(Modules) import CoreText
import Foundation

// The kinds of layer that have a look of their own, but for shapes and gradients.

/// What is in it stays in space: it isn't flattened into the layer's plane first, and the layer itself has no look.
@MainActor @preconcurrency open class CATransformLayer: CALayer, @unchecked Sendable {
    override var spreads: Bool { true }
    override func writeLayers(into list: DisplayList, scale: CGFloat, under: CATransform3D?) {
        var turn = sublayerTransform == CATransform3DIdentity ? CATransform3DIdentity : around(sublayerTransform)
        if let under { turn = turn.then(under) }
        // What is farther from who looks comes first, by the middle of each.
        let all = (sublayers ?? []).filter { !$0.isHidden }.enumerated().map { i, one in
            let t = one.toSuper3D.then(turn), x = one.bounds.midX, y = one.bounds.midY, w = x * t.m14 + y * t.m24 + t.m44
            return (one, i, (x * t.m13 + y * t.m23 + t.m43) / (w == 0 ? 1 : w))
        }
        if opacity < 1 { list.layer(opacity: CGFloat(opacity)) }
        for (one, _, _) in all.sorted(by: { ($0.2, $0.1) < ($1.2, $1.1) }) { one.write(into: list, scale: scale, under: turn) }
        if opacity < 1 { list.restore() }
    }
}

/// Shows what is in it several times, each one turned, later and in another colour than the one before.
@MainActor @preconcurrency open class CAReplicatorLayer: CALayer, @unchecked Sendable {
    open var instanceCount = 1 { didSet { turned("instanceCount", oldValue) } }
    open var preservesDepth = false
    open var instanceDelay: CFTimeInterval = 0
    open var instanceTransform = CATransform3DIdentity { didSet { turned("instanceTransform", oldValue) } }
    open var instanceColor: CGColor? = .white { didSet { turned("instanceColor", oldValue) } }
    open var instanceRedOffset: Float = 0, instanceGreenOffset: Float = 0, instanceBlueOffset: Float = 0, instanceAlphaOffset: Float = 0
    private var late = 0.0
    override func below(_ t: CFTimeInterval) -> CFTimeInterval { clock(t) - late }
    override var copies: [CATransform3D] {
        var t = CATransform3DIdentity
        return (0..<max(0, min(instanceCount, 10000))).map { _ in defer { t = t.then(instanceTransform) }; return t }
    }
    override func writeLayers(into list: DisplayList, scale: CGFloat, under: CATransform3D?) {
        let c = (instanceColor ?? .white).rgba
        func shade(_ i: Int) -> [CGFloat] { zip([c.0, c.1, c.2, c.3], [instanceRedOffset, instanceGreenOffset, instanceBlueOffset, instanceAlphaOffset]).map { max(0, min(1, $0 + CGFloat($1) * CGFloat(i))) } }
        // They are all the same one, unless each has a time of its own.
        var same: DisplayList?
        for (i, t) in copies.enumerated() {
            let k = shade(i), t = around(t).then(under ?? CATransform3DIdentity)
            guard k[3] > 0 else { continue }
            let coloured = k[0] < 1 || k[1] < 1 || k[2] < 1
            if coloured { list.layer(filters: [.colors([k[0], 0, 0, 0, 0, 0, k[1], 0, 0, 0, 0, 0, k[2], 0, 0, 0, 0, 0, k[3], 0])]) } else if k[3] < 1 { list.layer(opacity: k[3]) }
            if instanceDelay == 0, t.isFlat {
                if same == nil { same = DisplayList(); super.writeLayers(into: same!, scale: scale, under: nil) }
                list.save()
                list.transform(t.flat)
                list.append(same!)
                list.restore()
            } else {
                late = Double(i) * instanceDelay
                super.writeLayers(into: list, scale: scale, under: t == CATransform3DIdentity ? nil : t)
                late = 0
            }
            if coloured || k[3] < 1 { list.restore() }
        }
    }
    override var movesAlone: Set<String> { super.movesAlone.union(["instanceTransform", "instanceColor", "instanceRedOffset", "instanceGreenOffset", "instanceBlueOffset", "instanceAlphaOffset"]) }
    override func shown(_ key: String) -> Any? {
        if key.hasPrefix("instanceTransform.") { return instanceTransform.part(key.dropFirst(18)) }
        switch key {
        case "instanceCount": return instanceCount
        case "instanceDelay": return instanceDelay
        case "instanceTransform": return instanceTransform
        case "instanceColor": return instanceColor
        case "instanceRedOffset": return instanceRedOffset
        case "instanceGreenOffset": return instanceGreenOffset
        case "instanceBlueOffset": return instanceBlueOffset
        case "instanceAlphaOffset": return instanceAlphaOffset
        default: return super.shown(key)
        }
    }
    override func show(_ v: Any?, _ key: String) {
        if key.hasPrefix("instanceTransform."), let v, let t = instanceTransform.with(key.dropFirst(18), v) { instanceTransform = t; return }
        func n(_ change: (Double) -> Void) { if let d = number(v) { change(d) } }
        switch key {
        case "instanceCount": n { instanceCount = Int($0) }
        case "instanceDelay": n { instanceDelay = $0 }
        case "instanceTransform": if let t = v as? CATransform3D { instanceTransform = t }
        case "instanceColor": instanceColor = v as! CGColor?
        case "instanceRedOffset": n { instanceRedOffset = Float($0) }
        case "instanceGreenOffset": n { instanceGreenOffset = Float($0) }
        case "instanceBlueOffset": n { instanceBlueOffset = Float($0) }
        case "instanceAlphaOffset": n { instanceAlphaOffset = Float($0) }
        default: super.show(v, key)
        }
    }
    override func take(from o: CALayer) {
        super.take(from: o)
        guard let o = o as? CAReplicatorLayer else { return }
        (instanceCount, preservesDepth, instanceDelay, instanceTransform, instanceColor) = (o.instanceCount, o.preservesDepth, o.instanceDelay, o.instanceTransform, o.instanceColor)
        (instanceRedOffset, instanceGreenOffset, instanceBlueOffset, instanceAlphaOffset) = (o.instanceRedOffset, o.instanceGreenOffset, o.instanceBlueOffset, o.instanceAlphaOffset)
    }
}

/// A part of something larger: `scroll(to:)` says which.
@MainActor @preconcurrency open class CAScrollLayer: CALayer, @unchecked Sendable {
    open var scrollMode = CAScrollLayerScrollMode.both
    public required init() { super.init(); masksToBounds = true }
    public override init(layer: Any) { super.init(layer: layer) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open func scroll(to p: CGPoint) {
        switch scrollMode {
        case .horizontally: bounds.origin.x = p.x
        case .vertically: bounds.origin.y = p.y
        case .both: bounds.origin = p
        default: break
        }
    }
    open func scroll(to r: CGRect) {
        // No farther than it must for all of it to be seen.
        func to(_ a: CGFloat, _ b: CGFloat, _ from: CGFloat, _ long: CGFloat) -> CGFloat { a < from ? a : b > from + long ? b - long : from }
        scroll(to: CGPoint(x: to(r.minX, r.maxX, bounds.minX, bounds.width), y: to(r.minY, r.maxY, bounds.minY, bounds.height)))
    }
}
extension CALayer {
    public func scroll(_ p: CGPoint) { if let (s, at) = scroller(p) { s.scroll(to: at) } }
    public func scrollRectToVisible(_ r: CGRect) { if let (s, at) = scroller(r.origin) { s.scroll(to: CGRect(origin: at, size: r.size)) } }
    /// What the scroll layers around it leave to be seen; others that cut it don't count.
    public var visibleRect: CGRect {
        var r = bounds
        for one in sequence(first: self, next: { $0.superlayer }) where one !== self && one is CAScrollLayer { r = r.intersection(convert(one.bounds, from: one)) }
        return r.isNull ? .zero : r
    }
    private func scroller(_ p: CGPoint) -> (CAScrollLayer, CGPoint)? { sequence(first: self) { $0.superlayer }.lazy.compactMap { $0 as? CAScrollLayer }.first.map { ($0, convert(p, to: $0)) } }
}
@_foreign public struct CAScrollLayerScrollMode: Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let none = Self(rawValue: "none"), vertically = Self(rawValue: "vertically"), horizontally = Self(rawValue: "horizontally"), both = Self(rawValue: "both")
}

/// Drawn in parts as they are needed on Apple's. Here nothing is kept as px, and all is drawn at once.
@MainActor @preconcurrency open class CATiledLayer: CALayer, @unchecked Sendable {
    open class func fadeDuration() -> CFTimeInterval { 0.25 }
    open var levelsOfDetail = 1, levelsOfDetailBias = 0, tileSize = CGSize(width: 256, height: 256)
}

// MARK: Words

@_foreign public struct CATextLayerTruncationMode: Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let none = Self(rawValue: "none"), start = Self(rawValue: "start"), end = Self(rawValue: "end"), middle = Self(rawValue: "middle")
}
@_foreign public struct CATextLayerAlignmentMode: Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let natural = Self(rawValue: "natural"), left = Self(rawValue: "left"), right = Self(rawValue: "right"), center = Self(rawValue: "center"), justified = Self(rawValue: "justified")
}
/// A colour of a module above this one.
@_spi(Modules) public protocol CoreColored { var cgColor: CGColor { get } }
@MainActor @preconcurrency open class CATextLayer: CALayer, @unchecked Sendable {
    open var string: Any? { didSet { setNeedsDisplay() } }
    /// A font of Core Text or of UIKit, or a name.
    open var font: CFTypeRef? { didSet { setNeedsDisplay() } }
    open var fontSize: CGFloat = 36 { didSet { if fontSize != oldValue { setNeedsDisplay(); turned("fontSize", oldValue) } } }
    open var foregroundColor: CGColor? = .white { didSet { if foregroundColor != oldValue { setNeedsDisplay(); turned("foregroundColor", oldValue) } } }
    open var isWrapped = false { didSet { setNeedsDisplay() } }
    open var truncationMode = CATextLayerTruncationMode.none { didSet { setNeedsDisplay() } }
    open var alignmentMode = CATextLayerAlignmentMode.natural { didSet { setNeedsDisplay() } }
    open var allowsFontSubpixelQuantization = false
    public required init() { super.init(); needsDisplayOnBoundsChange = true }
    public override init(layer: Any) { super.init(layer: layer) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }

    private var words: NSAttributedString? {
        if let s = string as? NSAttributedString {
            // Its colours may be UIKit's.
            let out = NSMutableAttributedString(attributedString: s), own = NSAttributedString.Key(rawValue: "NSColor"), core = NSAttributedString.Key(rawValue: kCTForegroundColorAttributeName as String)
            s.enumerateAttribute(own, in: NSRange(location: 0, length: s.length), options: []) { v, r, _ in if let c = v as? any CoreColored { out.addAttribute(core, value: c.cgColor, range: r) } }
            return out
        }
        guard let s = string as? String, !s.isEmpty else { return nil }
        let font: CTFont = (self.font as? CTFont).map { CTFontCreateCopyWithAttributes($0, fontSize, nil, nil) } ?? CTFontCreateWithName((self.font as? String ?? "Helvetica") as CFString, fontSize, nil)
        return NSAttributedString(string: s, attributes: [.init(rawValue: kCTFontAttributeName as String): font, .init(rawValue: kCTForegroundColorAttributeName as String): foregroundColor ?? CGColor.black])
    }
    private func lines(in room: CGFloat) -> [CTLine] {
        guard let words else { return [] }
        let t = CTTypesetterCreateWithAttributedString(words), n = words.length, width = Double(bounds.width), kind: CTLineTruncationType? = truncationMode == .start ? .start : truncationMode == .middle ? .middle : truncationMode == .end ? .end : nil
        var out: [CTLine] = [], at = 0, high: CGFloat = 0
        while at < n {
            var count = CTTypesetterSuggestLineBreak(t, at, isWrapped ? width : 1e7)
            guard count > 0 else { break }
            var line = CTTypesetterCreateLine(t, CFRange(location: at, length: count)), up: CGFloat = 0, down: CGFloat = 0, lead: CGFloat = 0
            _ = CTLineGetTypographicBounds(line, &up, &down, &lead)
            high += up + down + lead
            // The last one that there is room for has all that is left, cut or not.
            if isWrapped, at + count < n, high + up + down > room { count = n - at; line = CTTypesetterCreateLine(t, CFRange(location: at, length: count)) }
            at += count
            var isWhole = true
            if let kind, !isWrapped || at == n { let cut = CTLineCreateTruncatedLine(line, width, kind, nil); isWhole = cut == nil || cut === line; line = cut ?? line }
            // The last one of a paragraph isn't spread, and neither is one that was cut.
            if alignmentMode == .justified, isWrapped, isWhole, at < n { line = CTLineCreateJustifiedLine(line, 1, width) ?? line }
            out.append(line)
        }
        return out
    }
    open override func preferredFrameSize() -> CGSize {
        var size = CGSize.zero
        for l in lines(in: .infinity) { var up: CGFloat = 0, down: CGFloat = 0, lead: CGFloat = 0; size.width = max(size.width, CGFloat(CTLineGetTypographicBounds(l, &up, &down, &lead))); size.height += up + down + lead }
        return size
    }
    open override func draw(in ctx: CGContext) {
        var y = bounds.minY
        ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        for l in lines(in: bounds.height) {
            var up: CGFloat = 0, down: CGFloat = 0, lead: CGFloat = 0
            let wide = CGFloat(CTLineGetTypographicBounds(l, &up, &down, &lead) - CTLineGetTrailingWhitespaceWidth(l))
            let at: CGFloat = alignmentMode == .center ? 0.5 : alignmentMode == .right || alignmentMode == .natural && Self.goesLeft(l) ? 1 : 0
            ctx.textPosition = CGPoint(x: bounds.minX + (bounds.width - wide) * at, y: y + up)
            CTLineDraw(l, ctx)
            y += up + down + lead
        }
    }
    private static func goesLeft(_ l: CTLine) -> Bool { let all = l.runs; return !all.isEmpty && all.allSatisfy { CTRunGetStatus($0).contains(.rightToLeft) } }
    override var movesAlone: Set<String> { super.movesAlone.union(["fontSize", "foregroundColor"]) }
    override func shown(_ key: String) -> Any? { key == "fontSize" ? fontSize : key == "foregroundColor" ? foregroundColor : super.shown(key) }
    override func show(_ v: Any?, _ key: String) {
        switch key {
        case "fontSize": if let d = number(v) { fontSize = CGFloat(d) }
        case "foregroundColor": foregroundColor = v as! CGColor?
        default: super.show(v, key)
        }
    }
    override func take(from o: CALayer) {
        super.take(from: o)
        guard let o = o as? CATextLayer else { return }
        (string, font, fontSize, foregroundColor, isWrapped, truncationMode, alignmentMode) = (o.string, o.font, o.fontSize, o.foregroundColor, o.isWrapped, o.truncationMode, o.alignmentMode)
    }
}
