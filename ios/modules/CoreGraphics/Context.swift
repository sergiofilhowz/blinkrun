import Foundation

/// How a mark is made: what stands in the state of the drawing when it is.
public struct Pen: @unchecked Sendable {
    public var transform = CGAffineTransform.identity, fill = CGColor.black, stroke = CGColor.black, alpha: CGFloat = 1, blend = CGBlendMode.normal
    public var lineWidth: CGFloat = 1, cap = CGLineCap.butt, join = CGLineJoin.miter, miterLimit: CGFloat = 10, dash: [CGFloat] = [], dashPhase: CGFloat = 0
    public var shadow: (offset: CGSize, blur: CGFloat, color: CGColor?)?
    /// In the space of the device.
    public var clips: [(path: CGPath, rule: CGPathFillRule)] = [], masks: [Veil] = [], interpolation = CGInterpolationQuality.default, asksForEdges = true, allowsEdges = true, textMatrix = CGAffineTransform.identity
    var antialias: Bool { asksForEdges && allowsEdges }
    /// How many of them a layer that this is in has done already.
    var done = (clips: 0, masks: 0)
    /// Where patterns start, and what numbers alone are colours of.
    var phase = CGSize.zero, fillSpace = CGColorSpace.gray, strokeSpace = CGColorSpace.gray
    /// Whether letters may stand between px, whether somebody wants them to, and the same of their going to the nearest place for them: where they don't, they are where their pens are.
    var between = (may: true, should: true), near = (may: true, should: true)
    var stand: DisplayList.Stand { !(between.may && between.should) ? .whole : near.may && near.should ? .near : .exact }
    var letters = CGTextDrawingMode.fill, spacing: CGFloat = 0, font: AnyObject?, fontSize: CGFloat = 0
}
/// What lets a part through of what is drawn: a picture, or a drawing in the space of the device by its opacity or by how light it is.
public final class Veil: @unchecked Sendable {
    enum Kind { case picture(CGImage, CGRect, CGAffineTransform), drawing(DisplayList, [ListFilter]) }
    let kind: Kind
    init(_ k: Kind) { kind = k }
}
public enum Mark: @unchecked Sendable {
    case fill(CGPath, CGPathFillRule), stroke(CGPath), image(CGImage, CGRect), tiles(CGImage, CGRect), clear(CGRect), glyphs([CGGlyph], [CGPoint], font: AnyObject)
    case linear(CGGradient, CGPoint, CGPoint, CGGradientDrawingOptions), radial(CGGradient, CGPoint, CGFloat, CGPoint, CGFloat, CGGradientDrawingOptions), conic(CGGradient, CGPoint, CGFloat), shading(CGShading), beginLayer(CGRect?), endLayer
    /// Letters where they stand: y goes down from line to line, and `up` says that it goes up where they are drawn.
    case letters(any ListFont, CGFloat, [ListLetter], line: CGFloat?, up: Bool), list(DisplayList)
}

extension Mark {
    /// A picture of a space with more colours than sRGB, whichever of them it has (measured)
    var isWide: Bool {
        switch self {
        case .image(let i, _), .tiles(let i, _): !i.isMask && i.colorSpace?.isWideGamutRGB == true
        default: false
        }
    }
}

/// Keeps what is drawn, in order, until somebody wants the pixels: those of a context without memory of its own are only made then.
public final class CGContext: @unchecked Sendable {
    public let width: Int, height: Int, bitsPerComponent: Int, bytesPerRow: Int, colorSpace: CGColorSpace?, bitmapInfo: CGBitmapInfo
    public private(set) var marks: [(mark: Mark, pen: Pen)] = []
    public private(set) var pen = Pen()
    private var pens: [Pen] = [], outline = CGMutablePath(), given: UnsafeMutableRawPointer?, own: UnsafeMutableRawPointer?, layers = 0
    /// What was painted of it so far.
    private var painted: CGImage?
    /// Whether y goes up from the bottom, as in a bitmap of an app's own; and what a point is where shadows are counted.
    let flipped: Bool
    public var base = CGAffineTransform.identity
    /// How many px a unit has, where that isn't 1.
    @_spi(Modules) public var fine: CGFloat { get { finer ?? max(1, hypot(base.a, base.b)) } set { finer = newValue } }
    private var finer: CGFloat?
    /// The file whose pages are drawn here, if they are.
    let pages: PDFPages?
    deinit { own?.deallocate(); pages?.finish(); ends?() }
    /// Gives an app its memory back.
    var ends: (() -> Void)?

    public init?(data: UnsafeMutableRawPointer?, width: Int, height: Int, bitsPerComponent: Int, bytesPerRow: Int, space: CGColorSpace, bitmapInfo: UInt32) {
        guard width > 0, height > 0, let k = PixelKind(bits: bitsPerComponent, space: space, info: bitmapInfo), bytesPerRow == 0 || bytesPerRow * 8 >= width * k.each else { return nil }
        (self.width, self.height, self.bitsPerComponent, self.bytesPerRow, colorSpace, self.bitmapInfo, given, kind) = (width, height, bitsPerComponent, bytesPerRow == 0 ? k.row(width) : bytesPerRow, space, CGBitmapInfo(rawValue: bitmapInfo), data, k)
        (flipped, pages) = (true, nil)
    }
    let kind: PixelKind
    public var bitsPerPixel: Int { pages == nil ? kind.each : 0 }
    public var alphaInfo: CGImageAlphaInfo { kind.alpha }
    /// For pages of a file; its memory is that of no picture.
    init(pages: PDFPages, high: Int) { (width, height, bitsPerComponent, bytesPerRow, colorSpace, bitmapInfo, flipped, self.pages, kind) = (max(1, Int(pages.box.maxX.rounded(.up))), max(1, high), 0, 0, nil, [], true, pages, .painted) }
    /// For a drawing that is used in others: marks alone, y going up.
    init(layer s: CGSize) {
        (width, height, kind) = (Int(s.width.rounded(.up)), Int(s.height.rounded(.up)), .painted)
        (bitsPerComponent, bytesPerRow, colorSpace, bitmapInfo, flipped, pages) = (8, kind.row(width), kind.space, kind.info, true, nil)
    }
    /// As at the beginning of a page.
    func startAnew() { (marks, pen, pens, outline, layers) = ([], Pen(), [], CGMutablePath(), 0) }
    /// For a list of marks alone, with a place of its own for a picture or a layer.
    public init(marksIn size: CGSize, opaque: Bool = false, wide: Bool? = false) {
        (width, height, self.wide) = (Int(size.width.rounded(.up)), Int(size.height.rounded(.up)), wide)
        kind = .drawn(opaque: opaque, wide: wide ?? false)
        (bitsPerComponent, bytesPerRow, colorSpace, bitmapInfo, flipped, pages) = wide == nil ? (0, 0, nil, [], false, nil) : (kind.bits, kind.row(width), kind.space, kind.info, false, nil)
    }
    /// Whether its picture has room for colours that sRGB has not; without an answer, if there are any.
    private var wide: Bool? = false
    /// As it is now, whatever is drawn on it from here on.
    @_spi(Modules) public var still: CGContext {
        let c = CGContext(marksIn: CGSize(width: width, height: height), opaque: kind.alpha == .noneSkipFirst || kind.alpha == .noneSkipLast, wide: wide)
        (c.marks, c.painted, c.fine, c.base) = (marks, painted, fine, base)
        return c
    }

    public func add(_ mark: Mark) {
        if let pages, !pages.isOpen { return }
        if pen.letters != .fill, let more = shapes(mark) {
            // Letters as shapes: with a line along them, or to cut out what comes after.
            let m = pen.letters
            if m == .fillStroke || m == .fillClip || m == .fillStrokeClip { add(.fill(more, .winding)) }
            if m == .stroke || m == .fillStroke || m == .strokeClip || m == .fillStrokeClip { add(.stroke(more)) }
            // Words that are only found and copied, as over a picture of a page: in a file they are there.
            if m == .invisible, makesFile { var none = pen; none.fill = CGColor(gray: 0, alpha: 0); marks.append((mark, none)) }
            if m.rawValue > 3 { pen.clips.append((more.copy(using: [pen.transform])!, .winding)) }
            return
        }
        marks.append((mark, pen))
        if case .beginLayer = mark { layers += 1 } else if case .endLayer = mark { layers -= 1 }
        if given != nil, layers == 0 { settle() }
    }
    public func makeImage() -> CGImage? { pages != nil ? nil : given == nil ? pixels(isOpaque) : { settle(); return stored(kind) }() }
    var makesFile: Bool { pages != nil }
    /// What the painter has for it at once: whole px, in its own memory once it has any.
    private var packed: Painter.Packed? { Painter.isHere ? kind.whole.packed : nil }
    /// The memory, which is only there once somebody asks for it; from then on every mark is painted at once.
    public var data: UnsafeMutableRawPointer? {
        if pages != nil { return nil }
        if given == nil {
            let now = pixels(false)
            own = .allocate(byteCount: bytesPerRow * height, alignment: 16)
            own!.initializeMemory(as: UInt8.self, repeating: 0, count: bytesPerRow * height)
            given = own
            if let packed { let list = DisplayList(); list.image(now, to: CGRect(x: 0, y: 0, width: width, height: height), by: .nearest); Painter.paint(list, over: own!, width, height, row: bytesPerRow, packed) }
            else { kind.whole.write(now.pixels, to: own!.assumingMemoryBound(to: UInt8.self), width, height, row: bytesPerRow) }
        }
        return given
    }
    /// Without its memory: all marks so far on top of what was painted before.
    private func pixels(_ isOpaque: Bool) -> CGImage {
        if let painted, marks.isEmpty { return painted }
        let list = DisplayList()
        if let painted { list.image(painted, to: CGRect(x: 0, y: 0, width: width, height: height), by: .nearest) }
        write(into: list)
        let now = list.image(width: width, height: height, scale: 1, opaque: isOpaque)
        let k = wide == nil && marks.contains(where: { $0.mark.isWide || [$0.pen.fill, $0.pen.stroke].contains { $0.isBeyond } }) ? .drawn(opaque: isOpaque, wide: true) : kind
        now.lies(k, row: k.each == kind.each && bytesPerRow > 0 ? bytesPerRow : k.row(width))
        (painted, marks) = (now, [])
        return now
    }
    private var isOpaque: Bool { [CGImageAlphaInfo.none, .noneSkipFirst, .noneSkipLast].contains(kind.alpha) }
    private func stored(_ kind: PixelKind) -> CGImage { CGImage(width: width, height: height, bitsPerComponent: kind.bits, bitsPerPixel: kind.each, bytesPerRow: bytesPerRow, space: colorSpace!, bitmapInfo: kind.info, provider: CGDataProvider(data: Data(bytes: given!, count: bytesPerRow * height) as CFData)!, decode: nil, shouldInterpolate: true, intent: .defaultIntent)! }
    /// Paints what isn't yet into the memory, which its owner may have changed since.
    private func settle() {
        guard !marks.isEmpty else { return }
        if let packed {
            let list = DisplayList()
            write(into: list)
            marks = []
            return Painter.paint(list, over: given!, width, height, row: bytesPerRow, packed)
        }
        painted = stored(kind.whole)
        kind.whole.write(pixels(false).pixels, to: given!.assumingMemoryBound(to: UInt8.self), width, height, row: bytesPerRow)
        painted = nil
    }
    public func flush() {}
    public var hasMarks: Bool { !marks.isEmpty }
    public func synchronize() {}

    public func saveGState() { pens.append(pen) }
    public func restoreGState() { if let last = pens.popLast() { pen = last } }
    /// From the unit to px whose y goes up, which one of UIKit's turns over by itself.
    public var ctm: CGAffineTransform { flipped ? pen.transform : pen.transform.concatenating(turned) }
    private var turned: CGAffineTransform { CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: CGFloat(height)) }
    public func concatenate(_ t: CGAffineTransform) { pen.transform = t.concatenating(pen.transform) }
    public func translateBy(x: CGFloat, y: CGFloat) { concatenate(CGAffineTransform(translationX: x, y: y)) }
    public func scaleBy(x: CGFloat, y: CGFloat) { concatenate(CGAffineTransform(scaleX: x, y: y)) }
    public func rotate(by angle: CGFloat) { concatenate(CGAffineTransform(rotationAngle: angle)) }

    public func setFillColor(_ c: CGColor) { pen.fill = c }
    public func setStrokeColor(_ c: CGColor) { pen.stroke = c }
    public func setFillColor(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { pen.fill = CGColor(red: red, green: green, blue: blue, alpha: alpha) }
    public func setStrokeColor(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { pen.stroke = CGColor(red: red, green: green, blue: blue, alpha: alpha) }
    public func setFillColor(gray: CGFloat, alpha: CGFloat) { pen.fill = CGColor(gray: gray, alpha: alpha) }
    public func setStrokeColor(gray: CGFloat, alpha: CGFloat) { pen.stroke = CGColor(gray: gray, alpha: alpha) }
    public func setFillColor(cyan: CGFloat, magenta: CGFloat, yellow: CGFloat, black: CGFloat, alpha: CGFloat) { pen.fill = CGColor(genericCMYKCyan: cyan, magenta: magenta, yellow: yellow, black: black, alpha: alpha) }
    public func setStrokeColor(cyan: CGFloat, magenta: CGFloat, yellow: CGFloat, black: CGFloat, alpha: CGFloat) { pen.stroke = CGColor(genericCMYKCyan: cyan, magenta: magenta, yellow: yellow, black: black, alpha: alpha) }
    public func setFillColorSpace(_ s: CGColorSpace) { (pen.fillSpace, pen.fill) = (s, s.first) }
    public func setStrokeColorSpace(_ s: CGColorSpace) { (pen.strokeSpace, pen.stroke) = (s, s.first) }
    public func setFillColor(_ parts: UnsafePointer<CGFloat>) { if let c = CGColor(colorSpace: pen.fillSpace, components: parts) { pen.fill = c } }
    public func setStrokeColor(_ parts: UnsafePointer<CGFloat>) { if let c = CGColor(colorSpace: pen.strokeSpace, components: parts) { pen.stroke = c } }
    public func setFillPattern(_ p: CGPattern, colorComponents: UnsafePointer<CGFloat>) { if let c = CGColor(patternSpace: pen.fillSpace, pattern: p, components: colorComponents) { pen.fill = c } }
    public func setStrokePattern(_ p: CGPattern, colorComponents: UnsafePointer<CGFloat>) { if let c = CGColor(patternSpace: pen.strokeSpace, pattern: p, components: colorComponents) { pen.stroke = c } }
    public func setPatternPhase(_ s: CGSize) { pen.phase = s }
    public func setRenderingIntent(_ i: CGColorRenderingIntent) {}
    public func setFlatness(_ f: CGFloat) {}
    public func setAlpha(_ a: CGFloat) { pen.alpha = a }
    public func setBlendMode(_ m: CGBlendMode) { pen.blend = m }
    /// The state before, but for what letters cut out since then: that stays, as they are cut out of what comes after the line.
    @_spi(Modules) public func restoreButClips() { let now = pen.clips; restoreGState(); if now.count > pen.clips.count { pen.clips = now } }
    public func setTextDrawingMode(_ m: CGTextDrawingMode) { pen.letters = m }
    public func setCharacterSpacing(_ s: CGFloat) { pen.spacing = s }
    public func setFontSize(_ s: CGFloat) { pen.fontSize = s }
    /// What CoreText knows of the font that was set.
    @_spi(Modules) public var font: (font: AnyObject?, size: CGFloat, spacing: CGFloat) { get { (pen.font, pen.fontSize, pen.spacing) } set { (pen.font, pen.fontSize, pen.spacing) = newValue } }
    public func setLineWidth(_ w: CGFloat) { pen.lineWidth = w }
    public func setLineCap(_ c: CGLineCap) { pen.cap = c }
    public func setLineJoin(_ j: CGLineJoin) { pen.join = j }
    public func setMiterLimit(_ l: CGFloat) { pen.miterLimit = l }
    public func setLineDash(phase: CGFloat, lengths: [CGFloat]) { (pen.dashPhase, pen.dash) = (phase, lengths) }
    public func setShadow(offset: CGSize, blur: CGFloat, color: CGColor?) { pen.shadow = color == nil ? nil : (offset, blur, color) }
    public func setShadow(offset: CGSize, blur: CGFloat) { pen.shadow = (offset, blur, CGColor(gray: 0, alpha: 1 / 3)) }
    public var interpolationQuality: CGInterpolationQuality { get { pen.interpolation } set { pen.interpolation = newValue } }
    /// How much brighter than white what is drawn may be; only a space that goes on above white takes it.
    public var edrTargetHeadroom: Float { 0 }
    @discardableResult public func setEDRTargetHeadroom(_ h: Float) -> Bool {
        guard let s = colorSpace, s.isHDR() || s.isExtended else { return false }
        unready("a picture that is brighter than white")
    }
    public func setShouldAntialias(_ on: Bool) { pen.asksForEdges = on }
    /// Both have to be wanted for edges that are smooth.
    public func setAllowsAntialiasing(_ on: Bool) { pen.allowsEdges = on }
    public func setShouldSmoothFonts(_ on: Bool) {}
    public func setAllowsFontSmoothing(_ on: Bool) {}
    public func setAllowsFontSubpixelPositioning(_ on: Bool) { pen.between.may = on }
    public func setShouldSubpixelPositionFonts(_ on: Bool) { pen.between.should = on }
    public func setAllowsFontSubpixelQuantization(_ on: Bool) { pen.near.may = on }
    public func setShouldSubpixelQuantizeFonts(_ on: Bool) { pen.near.should = on }
    public var textMatrix: CGAffineTransform { get { pen.textMatrix } set { pen.textMatrix = newValue } }
    public var textPosition: CGPoint { get { CGPoint(x: pen.textMatrix.tx, y: pen.textMatrix.ty) } set { (pen.textMatrix.tx, pen.textMatrix.ty) = (newValue.x, newValue.y) } }

    public func beginPath() { outline = CGMutablePath() }
    public func move(to p: CGPoint) { outline.move(to: p) }
    public func addLine(to p: CGPoint) { outline.addLine(to: p) }
    public func addLines(between all: [CGPoint]) { outline.addLines(between: all) }
    public func addRect(_ r: CGRect) { outline.addRect(r) }
    public func addRects(_ all: [CGRect]) { outline.addRects(all) }
    public func addEllipse(in r: CGRect) { outline.addEllipse(in: r) }
    public func addPath(_ p: CGPath) { outline.addPath(p) }
    public func addCurve(to p: CGPoint, control1: CGPoint, control2: CGPoint) { outline.addCurve(to: p, control1: control1, control2: control2) }
    public func addQuadCurve(to p: CGPoint, control: CGPoint) { outline.addQuadCurve(to: p, control: control) }
    public func addArc(center: CGPoint, radius: CGFloat, startAngle: CGFloat, endAngle: CGFloat, clockwise: Bool) { outline.addArc(center: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: clockwise) }
    public func addArc(tangent1End a: CGPoint, tangent2End b: CGPoint, radius: CGFloat) { outline.addArc(tangent1End: a, tangent2End: b, radius: radius) }
    public func closePath() { outline.closeSubpath() }
    public var path: CGPath? { outline.isEmpty ? nil : outline.copy() }
    public var isPathEmpty: Bool { outline.isEmpty }
    public var boundingBoxOfPath: CGRect { outline.boundingBoxOfPath }
    public var currentPointOfPath: CGPoint { outline.isEmpty ? .zero : outline.currentPoint }
    public func pathContains(_ p: CGPoint, mode: CGPathDrawingMode) -> Bool {
        let even = mode == .eoFill || mode == .eoFillStroke
        return mode != .stroke && outline.contains(p, using: even ? .evenOdd : .winding) || mode != .fill && mode != .eoFill && outline.drawn(pen).contains(p)
    }
    public func replacePathWithStrokedPath() { outline = outline.drawn(pen).mutableCopy()! }
    private func taken() -> CGPath { defer { beginPath() }; return outline }

    public func fillPath(using rule: CGPathFillRule = .winding) { add(.fill(taken(), rule)) }
    public func strokePath() { add(.stroke(taken())) }
    public func drawPath(using mode: CGPathDrawingMode) {
        let path = taken()
        if mode != .stroke { add(.fill(path, mode == .eoFill || mode == .eoFillStroke ? .evenOdd : .winding)) }
        if mode != .fill, mode != .eoFill { add(.stroke(path)) }
    }
    public func fill(_ r: CGRect) { add(.fill(CGPath(rect: r, transform: nil), .winding)) }
    public func fill(_ all: [CGRect]) { for r in all { fill(r) } }
    public func fillEllipse(in r: CGRect) { add(.fill(CGPath(ellipseIn: r, transform: nil), .winding)) }
    public func stroke(_ r: CGRect) { add(.stroke(CGPath(rect: r, transform: nil))) }
    public func stroke(_ r: CGRect, width: CGFloat) { saveGState(); pen.lineWidth = width; stroke(r); restoreGState() }
    public func strokeEllipse(in r: CGRect) { add(.stroke(CGPath(ellipseIn: r, transform: nil))) }
    public func strokeLineSegments(between all: [CGPoint]) { for i in stride(from: 0, to: all.count - 1, by: 2) { beginPath(); move(to: all[i]); addLine(to: all[i + 1]); strokePath() } }
    public func clear(_ r: CGRect) { add(.clear(r)) }
    public func clip(using rule: CGPathFillRule = .winding) { let path = taken(); pen.clips.append((path.copy(using: [pen.transform])!, rule)) }
    public func clip(to r: CGRect) { pen.clips.append((CGPath(rect: r, transform: [pen.transform]), .winding)) }
    public func clip(to all: [CGRect]) { let path = CGMutablePath(); path.addRects(all, transform: pen.transform); pen.clips.append((path, .winding)) }
    public func clip(to r: CGRect, mask: CGImage) { pen.masks.append(Veil(.picture(mask, r, pen.transform))) }
    func clip(by v: Veil) { pen.masks.append(v) }
    func limitMasks(_ n: Int) { pen.masks.removeLast(max(0, pen.masks.count - max(n, pen.done.masks))) }
    /// The outline cuts as it is, whatever leads to the device.
    func clipInDevice() { pen.clips.append((taken(), .winding)) }
    public func resetClip() { (pen.clips, pen.masks, pen.done) = ([], [], (0, 0)) }
    public var boundingBoxOfClipPath: CGRect { pen.clips.reduce(pages?.box ?? CGRect(x: 0, y: 0, width: width, height: height)) { $0.intersection($1.path.boundingBoxOfPath) }.applying(pen.transform.inverted()) }
    public func draw(_ image: CGImage, in r: CGRect, byTiling: Bool = false) { add(byTiling ? .tiles(image, r) : .image(image, r)) }
    public func drawShading(_ s: CGShading) { add(.shading(s)) }
    public func drawLinearGradient(_ g: CGGradient, start: CGPoint, end: CGPoint, options: CGGradientDrawingOptions) { add(.linear(g, start, end, options)) }
    public func drawRadialGradient(_ g: CGGradient, startCenter: CGPoint, startRadius: CGFloat, endCenter: CGPoint, endRadius: CGFloat, options: CGGradientDrawingOptions) { add(.radial(g, startCenter, startRadius, endCenter, endRadius, options)) }
    fileprivate func drawConic(_ g: CGGradient, _ center: CGPoint, _ angle: CGFloat) { add(.conic(g, center, angle)) }
    public func beginTransparencyLayer(auxiliaryInfo: CFDictionary?) { beginLayer(nil) }
    public func beginTransparencyLayer(in r: CGRect, auxiliaryInfo: CFDictionary?) { beginLayer(r) }
    private func beginLayer(_ r: CGRect?) { add(.beginLayer(r)); saveGState(); (pen.alpha, pen.shadow, pen.blend, pen.done) = (1, nil, .normal, (pen.clips.count, pen.masks.count)) }
    public func endTransparencyLayer() { restoreGState(); add(.endLayer) }
    /// Px as they lie in memory, from the top. A page has none, and stays as it is.
    public var userSpaceToDeviceSpaceTransform: CGAffineTransform { flipped && pages == nil ? pen.transform.concatenating(turned) : pen.transform }
    public func convertToDeviceSpace(_ p: CGPoint) -> CGPoint { p.applying(userSpaceToDeviceSpaceTransform) }
    public func convertToDeviceSpace(_ s: CGSize) -> CGSize { s.applying(userSpaceToDeviceSpaceTransform) }
    public func convertToDeviceSpace(_ r: CGRect) -> CGRect { r.applying(userSpaceToDeviceSpaceTransform) }
    public func convertToUserSpace(_ p: CGPoint) -> CGPoint { p.applying(userSpaceToDeviceSpaceTransform.inverted()) }
    public func convertToUserSpace(_ s: CGSize) -> CGSize { s.applying(userSpaceToDeviceSpaceTransform.inverted()) }
    public func convertToUserSpace(_ r: CGRect) -> CGRect { r.applying(userSpaceToDeviceSpaceTransform.inverted()) }
}
extension CGPath {
    /// The area that a line along it covers.
    func drawn(_ p: Pen) -> CGPath { (p.dash.isEmpty ? self : copy(dashingWithPhase: p.dashPhase, lengths: p.dash)).copy(strokingWithWidth: p.lineWidth, lineCap: p.cap, lineJoin: p.join, miterLimit: p.miterLimit) }
}
@_foreign public enum CGPathDrawingMode: Int32, Sendable { case fill, eoFill, stroke, fillStroke, eoFillStroke }

extension CGContext {
    /// A mark is mixed with those before it, or takes from them: then what is under the drawing must not be among those.
    public var mixes: Bool { clears || marks.contains { $0.pen.blend != .normal } }
    public var clears: Bool { marks.contains { if case .clear = $0.mark { return true }; return $0.pen.blend == .clear } }
    /// The marks as operations, y down. The space around them is the device's.
    public func write(into list: DisplayList) {
        list.save()
        if flipped { list.transform(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: CGFloat(height))) }
        // Marks that are cut out alike share their clip, and their masks as long as none lies on another: what is seen of both is less than of one.
        var held: Pen?, taken: [CGRect] = []
        func alike(_ a: Pen, _ b: Pen) -> Bool { a.clips.count == b.clips.count && a.masks.count == b.masks.count && a.done == b.done && zip(a.clips, b.clips).allSatisfy { $0.path === $1.path && $0.rule == $1.rule } && zip(a.masks, b.masks).allSatisfy { $0 === $1 } }
        // The masks of the layers that are open: each is laid on when its layer ends.
        var veils: [[Veil]] = []
        func drop() { if let h = held { for m in h.masks.dropFirst(h.done.masks).reversed() { Self.end(m, list) }; list.restore(); held = nil } }
        for (mark, pen) in marks {
            let clips = pen.clips.dropFirst(pen.done.clips), masks = pen.masks.dropFirst(pen.done.masks), room = masks.isEmpty ? nil : reach(mark, pen)
            // The blending is that of what the masks leave.
            let blend = masks.isEmpty ? pen.blend : .normal
            if let h = held, !alike(h, pen) || !masks.isEmpty && (h.blend != pen.blend || blend != pen.blend || taken.count > 200 || taken.contains { room == nil || $0.intersects(room!) }) { drop() }
            if held == nil, !clips.isEmpty || !masks.isEmpty {
                list.save()
                for c in clips { list.clip(Self.outline(c.path), c.rule) }
                for i in masks.indices { list.layer(blend: i == masks.startIndex ? pen.blend : .normal) }
                held = pen
                taken = []
            }
            if !masks.isEmpty { taken.append(room ?? .infinite) }
            switch mark {
            case .beginLayer(let r):
                // It ends after marks that may be cut out otherwise, so its clip is its own.
                drop()
                list.save()
                for c in clips { list.clip(Self.outline(c.path), c.rule) }
                for i in masks.indices { list.layer(blend: i == masks.startIndex ? pen.blend : .normal) }
                veils.append(Array(masks))
                begin(list, pen, blend, r.map { $0.applying(pen.transform) }, always: true)
            case .endLayer:
                drop()
                list.restore(); list.restore()
                for m in (veils.popLast() ?? []).reversed() { Self.end(m, list) }
                list.restore()
            default:
                let alone = pen.shadow != nil
                if alone { list.save(); begin(list, pen, blend, nil, always: false) } else { list.save() }
                list.transform(pen.transform)
                paint(mark, pen, list, (alone ? 1 : pen.alpha) * Self.opacity(mark, pen), alone ? .normal : blend, pen.transform)
                list.restore()
                if alone { list.restore(); list.restore() }
            }
        }
        drop()
        list.restore()
    }
    /// The outlines of a mark of letters, where it stands.
    private func shapes(_ mark: Mark) -> CGPath? {
        let whole = CGMutablePath()
        switch mark {
        case .glyphs(let all, let at, let font):
            guard let font = font as? any ListFont, let size = (font as? any SizedFont)?.listSize else { return nil }
            for (p, q) in zip(DisplayList.outlines(font, size: size, all, wide: font.listKind == 0 ? nil : all.map { (font as! any SizedFont).listAdvance($0) }), at) { whole.addPath(p, transform: CGAffineTransform(translationX: q.x, y: q.y).concatenating(pen.textMatrix)) }
        case .letters(let font, let size, let all, _, let up):
            for (l, p) in zip(all, DisplayList.clusters(font, size: size, all.map { ($0.text, $0.advance) })) { if let p { whole.addPath(p, transform: CGAffineTransform(a: 1, b: 0, c: 0, d: up ? 1 : -1, tx: l.x, ty: up ? -l.y : l.y)) } }
        default: return nil
        }
        return whole
    }
    /// How much there is of a pattern that has its own colours.
    private static func opacity(_ mark: Mark, _ pen: Pen) -> CGFloat {
        let c: CGColor? = switch mark {
        case .stroke, .letters(_, _, _, _?, _): pen.stroke
        case .image(let i, _): i.isMask ? pen.fill : nil
        case .fill, .glyphs, .letters: pen.fill
        default: nil
        }
        return c?.pattern.map { $0.isColored ? c!.alpha : 1 } ?? 1
    }
    /// Where a mark may leave something, in the device; nothing if that isn't easy to say.
    private func reach(_ mark: Mark, _ pen: Pen) -> CGRect? {
        if pen.shadow != nil { return nil }
        switch mark {
        case .fill(let p, _): return p.boundingBox.applying(pen.transform)
        case .stroke(let p): let w = pen.lineWidth * (pen.join == .miter ? max(1, pen.miterLimit) : 1.5) / 2; return p.boundingBox.insetBy(dx: -w, dy: -w).applying(pen.transform)
        case .image(_, let r), .clear(let r): return r.applying(pen.transform)
        default: return nil
        }
    }
    /// A layer with the shadow, the opacity and the blending of a pen: two levels, of which the outer one has the space that shadows are counted in.
    private func begin(_ list: DisplayList, _ pen: Pen, _ blend: CGBlendMode, _ bounds: CGRect?, always: Bool) {
        list.save()
        list.transform(base)
        var filters: [ListFilter] = []
        if let s = pen.shadow, let c = s.color { filters.append(.shadow(CGSize(width: s.offset.width, height: s.offset.height), s.blur / 2, c)) }
        let back = base.inverted()
        list.layer(opacity: pen.alpha, blend: blend, bounds: filters.isEmpty ? bounds.map { $0.applying(back) } : nil, filters: filters)
        list.transform(back)
    }
    private static func end(_ m: Veil, _ list: DisplayList) {
        switch m.kind {
        case .picture(let image, let room, let t):
            list.layer(blend: .destinationIn, filters: image.isMask ? [] : [.luminance])
            list.transform(t)
            upright(room, list)
            list.image(image, to: room, by: .weighed)
        case .drawing(let other, let filters):
            list.layer(blend: .destinationIn, filters: filters)
            list.append(other)
        }
        list.restore()
        list.restore()
    }
    /// A picture has its top where y is largest.
    private static func upright(_ r: CGRect, _ list: DisplayList) { list.transform(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: r.minY + r.maxY)) }
    private static func outline(_ p: CGPath) -> Outline { .path(p) }
    /// Everything that a mark without an edge may reach.
    private func all(_ t: CGAffineTransform) -> Outline { .rect(CGRect(x: -20_000, y: -20_000, width: 40_000, height: 40_000).applying(t.inverted())) }

    /// With a pattern that is no ink by itself: what is drawn cuts out of it.
    private func cover(_ dye: Dye, _ list: DisplayList, _ alpha: CGFloat, _ blend: CGBlendMode, _ cut: () -> Void) {
        if alpha < 1 || blend != .normal { list.layer(opacity: alpha, blend: blend) } else { list.save() }
        cut()
        dye.cover(list, room, detail)
        list.restore()
    }
    private var room: CGRect { pages.map { $0.box } ?? CGRect(x: 0, y: 0, width: width, height: height) }
    /// How many px a unit of the device has: paper has none, so what must be painted for it is made fine.
    private var detail: CGFloat { pages == nil ? finer ?? 1 : 3 }
    /// `way` leads from where the mark is to the device.
    private func paint(_ mark: Mark, _ pen: Pen, _ list: DisplayList, _ alpha: CGFloat, _ blend: CGBlendMode, _ way: CGAffineTransform) {
        let line = ListLine(pen.lineWidth, cap: pen.cap, join: pen.join, miter: pen.miterLimit, dash: pen.dash, phase: pen.dashPhase)
        switch mark {
        case .fill(let p, let rule):
            guard let dye = Dye(pen.fill, pen, base, way, flipped ? CGFloat(height) : nil, detail) else { return list.fill(Self.outline(p), .color(pen.fill), rule: rule, blend: blend, opacity: alpha, smooth: pen.antialias) }
            if let ink = dye.ink { list.fill(Self.outline(p), ink, rule: rule, blend: blend, opacity: alpha, smooth: pen.antialias) } else { cover(dye, list, alpha, blend) { list.clip(Self.outline(p), rule) } }
        case .stroke(let p):
            guard let dye = Dye(pen.stroke, pen, base, way, flipped ? CGFloat(height) : nil, detail) else { return list.stroke(Self.outline(p), .color(pen.stroke), line, blend: blend, opacity: alpha, smooth: pen.antialias) }
            if let ink = dye.ink { list.stroke(Self.outline(p), ink, line, blend: blend, opacity: alpha, smooth: pen.antialias) } else { cover(dye, list, alpha, blend) { list.clip(Self.outline(p.drawn(pen))) } }
        case .shading(let s): s.write(into: list, seen: room.insetBy(dx: -1, dy: -1).applying(way.inverted()), scale: hypot(way.a, way.b) * detail, blend: blend, opacity: alpha)
        // Paper has nothing to clear it to but white.
        case .clear(let r): list.fill(.rect(r), .color(pages == nil ? .black : .white), blend: pages == nil ? .clear : .normal)
        case .image(let i, let r):
            Self.upright(r, list)
            guard i.isMask, let dye = Dye(pen.fill, pen, base, CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: r.minY + r.maxY).concatenating(way), flipped ? CGFloat(height) : nil, detail) else { return list.image(i, to: r, by: pen.interpolation.way, blend: blend, opacity: alpha, tint: i.isMask ? pen.fill : nil) }
            list.layer(opacity: alpha, blend: blend)
            if let ink = dye.ink { list.fill(.rect(r), ink) } else { cover(dye, list, 1, .normal) { list.clip(.rect(r)) } }
            list.image(i, to: r, by: pen.interpolation.way, blend: .destinationIn)
            list.restore()
        case .tiles(let i, let r):
            let k = CGAffineTransform(a: r.width / CGFloat(i.width), b: 0, c: 0, d: -r.height / CGFloat(i.height), tx: r.minX, ty: r.maxY)
            list.fill(all(pen.transform), .tiles(i, k), blend: blend, opacity: alpha)
        case .linear(let g, let a, let b, let o): list.fill(all(pen.transform), .linear(g.stops, a, b, before: o.contains(.drawsBeforeStartLocation), after: o.contains(.drawsAfterEndLocation)), blend: blend, opacity: alpha)
        case .conic(let g, let c, let a): list.fill(all(pen.transform), .angular(g.stops, c, a), blend: blend, opacity: alpha)
        case .radial(let g, let a, let r, let b, let s, let o): list.fill(all(pen.transform), .radial(g.stops, a, r, b, s, before: o.contains(.drawsBeforeStartLocation), after: o.contains(.drawsAfterEndLocation)), blend: blend, opacity: alpha)
        case .glyphs(let all, let at, let font):
            guard let font = font as? any ListFont, let size = (font as? any SizedFont)?.listSize else { unready("glyphs of \(type(of: font))") }
            if pen.stand != .near { list.stand(pen.stand) }
            // Glyphs stand up where y goes up.
            let text = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: 0).concatenating(pen.textMatrix)
            list.transform(text)
            let down = at.map { CGPoint(x: $0.x, y: -$0.y) }, dye = Dye(pen.fill, pen, base, text.concatenating(way), flipped ? CGFloat(height) : nil, detail), ink = dye == nil ? .color(pen.fill) : dye!.ink
            guard let ink else {
                let whole = CGMutablePath()
                for (p, at) in zip(DisplayList.outlines(font, size: size, all, wide: font.listKind == 0 ? nil : all.map { (font as! any SizedFont).listAdvance($0) }), down) { whole.addPath(p, transform: CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: at.x, ty: at.y)) }
                return cover(dye!, list, alpha, blend) { list.clip(Self.outline(whole)) }
            }
            if font.listKind == 0 { list.glyphs(font, size: size, Array(zip(all, down)), ink, blend: blend, opacity: alpha, smooth: pen.antialias) }
            // The system's font isn't here: its glyphs have the numbers of their letters.
            else { list.letters(font, size: size, zip(all, down).map { ListLetter(Clusters.text($0) ?? String(decoding: [$0], as: UTF16.self), x: $1.x, y: $1.y, advance: (font as! any SizedFont).listAdvance($0)) }, ink, blend: blend, opacity: alpha, smooth: pen.antialias) }
        case .letters(let font, let size, let all, let line, let up):
            let over = up ? CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: 0) : .identity, color = line == nil ? pen.fill : pen.stroke
            if pen.stand != .near { list.stand(pen.stand) }
            list.transform(over)
            guard let dye = Dye(color, pen, base, over.concatenating(way), flipped ? CGFloat(height) : nil, detail) else { return list.letters(font, size: size, all, .color(color), line: line, blend: blend, opacity: alpha, smooth: pen.antialias) }
            if let ink = dye.ink { return list.letters(font, size: size, all, ink, line: line, blend: blend, opacity: alpha, smooth: pen.antialias) }
            // The letters are cut out of what covers everything.
            list.layer(opacity: alpha, blend: blend)
            dye.cover(list, room, detail)
            list.letters(font, size: size, all, .color(.black), line: line, blend: .destinationIn)
            list.restore()
        case .list(let other):
            if alpha < 1 || blend != .normal { list.layer(opacity: alpha, blend: blend); list.append(other); list.restore() } else { list.append(other) }
        case .beginLayer, .endLayer: break
        }
    }
}
/// A font at a size.
public protocol SizedFont: ListFont { var listSize: CGFloat { get }; func listAdvance(_ glyph: CGGlyph) -> CGFloat }
/// Around a point, from an angle on. Apple has no method for it.
public func CGContextDrawConicGradient(_ c: CGContext?, _ g: CGGradient?, _ center: CGPoint, _ angle: CGFloat) { if let c, let g { c.drawConic(g, center, angle) } }
