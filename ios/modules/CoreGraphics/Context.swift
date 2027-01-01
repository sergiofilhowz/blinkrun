import Foundation

/// How a mark is made: what stands in the state of the drawing when it is.
public struct Pen: @unchecked Sendable {
    public var transform = CGAffineTransform.identity, fill = CGColor.black, stroke = CGColor.black, alpha: CGFloat = 1, blend = CGBlendMode.normal
    public var lineWidth: CGFloat = 1, cap = CGLineCap.butt, join = CGLineJoin.miter, miterLimit: CGFloat = 10, dash: [CGFloat] = [], dashPhase: CGFloat = 0
    public var shadow: (offset: CGSize, blur: CGFloat, color: CGColor?)?
    /// In the space of the device, as the masks' own transforms lead there.
    public var clips: [(path: CGPath, rule: CGPathFillRule)] = [], masks: [(image: CGImage, room: CGRect, transform: CGAffineTransform)] = [], interpolation = CGInterpolationQuality.default, antialias = true, textMatrix = CGAffineTransform.identity
}
public enum Mark: @unchecked Sendable {
    case fill(CGPath, CGPathFillRule), stroke(CGPath), image(CGImage, CGRect), tiles(CGImage, CGRect), clear(CGRect), glyphs([CGGlyph], [CGPoint], font: AnyObject)
    case linear(CGGradient, CGPoint, CGPoint, CGGradientDrawingOptions), radial(CGGradient, CGPoint, CGFloat, CGPoint, CGFloat, CGGradientDrawingOptions), beginLayer(CGRect?), endLayer
    /// Letters where they stand: y goes down from line to line, and `up` says that it goes up where they are drawn.
    case letters(any ListFont, CGFloat, [ListLetter], line: CGFloat?, up: Bool), list(DisplayList)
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
    deinit { own?.deallocate() }

    public init?(data: UnsafeMutableRawPointer?, width: Int, height: Int, bitsPerComponent: Int, bytesPerRow: Int, space: CGColorSpace, bitmapInfo: UInt32) {
        let info = CGBitmapInfo(rawValue: bitmapInfo), alpha = CGImageAlphaInfo(rawValue: bitmapInfo & 0x1F), each = space.numberOfComponents == 1 ? alpha == CGImageAlphaInfo.none || alpha == .alphaOnly ? 1 : 2 : 4
        guard width > 0, height > 0, bitsPerComponent == 8, bytesPerRow == 0 || bytesPerRow >= width * each, each != 4 || (alpha != CGImageAlphaInfo.none && alpha != .last && alpha != .first) else { return nil }
        (self.width, self.height, self.bitsPerComponent, self.bytesPerRow, colorSpace, self.bitmapInfo, given) = (width, height, bitsPerComponent, bytesPerRow == 0 ? width * each : bytesPerRow, space, info, data)
        flipped = true
    }
    /// For a list of marks alone, with a place of its own for a picture or a layer.
    public init(marksIn size: CGSize, opaque: Bool = false) { (width, height, bitsPerComponent, bytesPerRow, colorSpace, bitmapInfo) = (Int(size.width.rounded(.up)), Int(size.height.rounded(.up)), 8, Int(size.width.rounded(.up)) * 4, .rgb, CGBitmapInfo(rawValue: (opaque ? CGImageAlphaInfo.noneSkipLast : .premultipliedLast).rawValue)); flipped = false }

    public func add(_ mark: Mark) {
        marks.append((mark, pen))
        if case .beginLayer = mark { layers += 1 } else if case .endLayer = mark { layers -= 1 }
        if given != nil, layers == 0 { settle() }
    }
    public func makeImage() -> CGImage? { given == nil ? pixels : { settle(); return stored }() }
    /// The memory, which is only there once somebody asks for it; from then on every mark is painted at once.
    public var data: UnsafeMutableRawPointer? {
        if given == nil {
            let now = pixels
            own = .allocate(byteCount: bytesPerRow * height, alignment: 16)
            own!.initializeMemory(as: UInt8.self, repeating: 0, count: bytesPerRow * height)
            given = own
            if let packed { let list = DisplayList(); list.image(now, to: CGRect(x: 0, y: 0, width: width, height: height), quality: .none); Painter.paint(list, over: own!, width, height, row: bytesPerRow, packed) }
            else { store(now.pixels) }
        }
        return given
    }
    /// Without its memory: all marks so far on top of what was painted before.
    private var pixels: CGImage {
        if let painted, marks.isEmpty { return painted }
        let list = DisplayList()
        if let painted { list.image(painted, to: CGRect(x: 0, y: 0, width: width, height: height), quality: .none) }
        write(into: list)
        let now = list.image(width: width, height: height, scale: 1, opaque: isOpaque)
        (painted, marks) = (now, [])
        return now
    }
    private var isOpaque: Bool { [CGImageAlphaInfo.none, .noneSkipFirst, .noneSkipLast].contains(CGImageAlphaInfo(rawValue: bitmapInfo.rawValue & 0x1F) ?? .none) }
    private var stored: CGImage { CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: each * 8, bytesPerRow: bytesPerRow, space: colorSpace!, bitmapInfo: bitmapInfo, provider: CGDataProvider(data: Data(bytes: given!, count: bytesPerRow * height) as CFData)!, decode: nil, shouldInterpolate: true, intent: .defaultIntent)! }
    private var each: Int { colorSpace?.numberOfComponents == 1 ? bitmapInfo.rawValue & 0x1F == 0 || bitmapInfo.rawValue & 0x1F == CGImageAlphaInfo.alphaOnly.rawValue ? 1 : 2 : bitmapInfo.rawValue & 0x1F == CGImageAlphaInfo.alphaOnly.rawValue ? 1 : 4 }
    /// Paints what isn't yet into the memory, which its owner may have changed since.
    private func settle() {
        guard !marks.isEmpty else { return }
        if let packed {
            let list = DisplayList()
            write(into: list)
            marks = []
            return Painter.paint(list, over: given!, width, height, row: bytesPerRow, packed)
        }
        (painted, _) = (stored, ())
        store(pixels.pixels)
        painted = nil
    }
    /// How a px lies in the memory, where the painter can paint right there.
    private var packed: Painter.Packed? { Painter.isHere && each == 4 ? Painter.Packed(bitmapInfo) : nil }
    private func store(_ px: [UInt8]) {
        let to = given!.assumingMemoryBound(to: UInt8.self), alpha = CGImageAlphaInfo(rawValue: bitmapInfo.rawValue & 0x1F) ?? .none
        let first = [CGImageAlphaInfo.premultipliedFirst, .first, .noneSkipFirst].contains(alpha), little = bitmapInfo.rawValue & 0x7000 == 0x2000
        let at = first ? little ? (2, 1, 0, 3) : (1, 2, 3, 0) : little ? (3, 2, 1, 0) : (0, 1, 2, 3)
        for y in 0..<height {
            var i = y * width * 4, o = y * bytesPerRow
            for _ in 0..<width {
                switch each {
                case 4: (to[o + at.0], to[o + at.1], to[o + at.2], to[o + at.3]) = (px[i], px[i + 1], px[i + 2], px[i + 3]); o += 4
                case 1: to[o] = alpha == .alphaOnly ? px[i + 3] : UInt8((Int(px[i]) * 54 + Int(px[i + 1]) * 183 + Int(px[i + 2]) * 19 + 128) >> 8); o += 1
                default: (to[o], to[o + 1]) = (UInt8((Int(px[i]) * 54 + Int(px[i + 1]) * 183 + Int(px[i + 2]) * 19 + 128) >> 8), px[i + 3]); o += 2
                }
                i += 4
            }
        }
    }
    public func flush() {}
    public var hasMarks: Bool { !marks.isEmpty }
    public func synchronize() {}

    public func saveGState() { pens.append(pen) }
    public func restoreGState() { if let last = pens.popLast() { pen = last } }
    public var ctm: CGAffineTransform { pen.transform }
    public func concatenate(_ t: CGAffineTransform) { pen.transform = t.concatenating(pen.transform) }
    public func translateBy(x: CGFloat, y: CGFloat) { concatenate(CGAffineTransform(translationX: x, y: y)) }
    public func scaleBy(x: CGFloat, y: CGFloat) { concatenate(CGAffineTransform(scaleX: x, y: y)) }
    public func rotate(by angle: CGFloat) { concatenate(CGAffineTransform(rotationAngle: angle)) }

    public func setFillColor(_ c: CGColor) { pen.fill = c }
    public func setStrokeColor(_ c: CGColor) { pen.stroke = c }
    public func setFillColor(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { pen.fill = CGColor(red: red, green: green, blue: blue, alpha: alpha) }
    public func setStrokeColor(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { pen.stroke = CGColor(red: red, green: green, blue: blue, alpha: alpha) }
    public func setFillColor(gray: CGFloat, alpha: CGFloat) { pen.fill = CGColor(gray: gray, alpha: alpha) }
    public func setAlpha(_ a: CGFloat) { pen.alpha = a }
    public func setBlendMode(_ m: CGBlendMode) { pen.blend = m }
    public func setLineWidth(_ w: CGFloat) { pen.lineWidth = w }
    public func setLineCap(_ c: CGLineCap) { pen.cap = c }
    public func setLineJoin(_ j: CGLineJoin) { pen.join = j }
    public func setMiterLimit(_ l: CGFloat) { pen.miterLimit = l }
    public func setLineDash(phase: CGFloat, lengths: [CGFloat]) { (pen.dashPhase, pen.dash) = (phase, lengths) }
    public func setShadow(offset: CGSize, blur: CGFloat, color: CGColor?) { pen.shadow = color == nil ? nil : (offset, blur, color) }
    public func setShadow(offset: CGSize, blur: CGFloat) { pen.shadow = (offset, blur, CGColor(gray: 0, alpha: 1 / 3)) }
    public var interpolationQuality: CGInterpolationQuality { get { pen.interpolation } set { pen.interpolation = newValue } }
    public func setShouldAntialias(_ on: Bool) { pen.antialias = on }
    public func setAllowsAntialiasing(_ on: Bool) {}
    public func setShouldSmoothFonts(_ on: Bool) {}
    public func setAllowsFontSmoothing(_ on: Bool) {}
    public func setAllowsFontSubpixelPositioning(_ on: Bool) {}
    public func setShouldSubpixelPositionFonts(_ on: Bool) {}
    public func setAllowsFontSubpixelQuantization(_ on: Bool) {}
    public func setShouldSubpixelQuantizeFonts(_ on: Bool) {}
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
    public func clip(to r: CGRect, mask: CGImage) { pen.masks.append((mask, r, pen.transform)) }
    public var boundingBoxOfClipPath: CGRect { pen.clips.reduce(CGRect(x: 0, y: 0, width: width, height: height)) { $0.intersection($1.path.boundingBoxOfPath) }.applying(pen.transform.inverted()) }
    public func draw(_ image: CGImage, in r: CGRect, byTiling: Bool = false) { add(byTiling ? .tiles(image, r) : .image(image, r)) }
    public func drawLinearGradient(_ g: CGGradient, start: CGPoint, end: CGPoint, options: CGGradientDrawingOptions) { add(.linear(g, start, end, options)) }
    public func drawRadialGradient(_ g: CGGradient, startCenter: CGPoint, startRadius: CGFloat, endCenter: CGPoint, endRadius: CGFloat, options: CGGradientDrawingOptions) { add(.radial(g, startCenter, startRadius, endCenter, endRadius, options)) }
    public func beginTransparencyLayer(auxiliaryInfo: CFDictionary?) { add(.beginLayer(nil)); saveGState(); (pen.alpha, pen.shadow, pen.blend) = (1, nil, .normal) }
    public func beginTransparencyLayer(in r: CGRect, auxiliaryInfo: CFDictionary?) { add(.beginLayer(r)); saveGState(); (pen.alpha, pen.shadow, pen.blend) = (1, nil, .normal) }
    public func endTransparencyLayer() { restoreGState(); add(.endLayer) }
    public func convertToDeviceSpace(_ p: CGPoint) -> CGPoint { p.applying(pen.transform) }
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
        // Marks that are cut out alike share their clip.
        var held: Pen?
        func alike(_ a: Pen, _ b: Pen) -> Bool { a.clips.count == b.clips.count && a.masks.count == b.masks.count && zip(a.clips, b.clips).allSatisfy { $0.path === $1.path && $0.rule == $1.rule } && zip(a.masks, b.masks).allSatisfy { $0.image === $1.image && $0.room == $1.room && $0.transform == $1.transform } }
        func drop() { if let h = held { for m in h.masks.reversed() { Self.end(m, list) }; list.restore(); held = nil } }
        for (mark, pen) in marks {
            if let h = held, !alike(h, pen) { drop() }
            if held == nil, !pen.clips.isEmpty || !pen.masks.isEmpty {
                list.save()
                for c in pen.clips { list.clip(Self.outline(c.path), c.rule) }
                for _ in pen.masks { list.layer() }
                held = pen
            }
            switch mark {
            case .beginLayer(let r):
                // It ends after marks that may be cut out otherwise, so its clip is its own.
                drop()
                list.save()
                for c in pen.clips { list.clip(Self.outline(c.path), c.rule) }
                if !pen.masks.isEmpty { unready("a layer of a CGContext under a mask") }
                begin(list, pen, r.map { $0.applying(pen.transform) }, always: true)
            case .endLayer:
                drop()
                list.restore(); list.restore(); list.restore()
            default:
                let alone = pen.shadow != nil
                if alone { list.save(); begin(list, pen, nil, always: false) } else { list.save() }
                list.transform(pen.transform)
                paint(mark, pen, list, alone ? 1 : pen.alpha, alone ? .normal : pen.blend)
                list.restore()
                if alone { list.restore(); list.restore() }
            }
        }
        drop()
        list.restore()
    }
    /// A layer with the shadow, the opacity and the blending of a pen: two levels, of which the outer one has the space that shadows are counted in.
    private func begin(_ list: DisplayList, _ pen: Pen, _ bounds: CGRect?, always: Bool) {
        list.save()
        list.transform(base)
        var filters: [ListFilter] = []
        if let s = pen.shadow, let c = s.color { filters.append(.shadow(CGSize(width: s.offset.width, height: s.offset.height), s.blur / 2, c)) }
        let back = base.inverted()
        list.layer(opacity: pen.alpha, blend: pen.blend, bounds: filters.isEmpty ? bounds.map { $0.applying(back) } : nil, filters: filters)
        list.transform(back)
    }
    private static func end(_ m: (image: CGImage, room: CGRect, transform: CGAffineTransform), _ list: DisplayList) {
        list.layer(blend: .destinationIn, filters: m.image.isMask ? [] : [.luminance])
        list.transform(m.transform)
        upright(m.room, list)
        list.image(m.image, to: m.room)
        list.restore()
        list.restore()
    }
    /// A picture has its top where y is largest.
    private static func upright(_ r: CGRect, _ list: DisplayList) { list.transform(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: r.minY + r.maxY)) }
    private static func outline(_ p: CGPath) -> Outline { .path(p) }
    /// Everything that a mark without an edge may reach.
    private func all(_ t: CGAffineTransform) -> Outline { .rect(CGRect(x: -20_000, y: -20_000, width: 40_000, height: 40_000).applying(t.inverted())) }

    private func paint(_ mark: Mark, _ pen: Pen, _ list: DisplayList, _ alpha: CGFloat, _ blend: CGBlendMode) {
        let line = ListLine(pen.lineWidth, cap: pen.cap, join: pen.join, miter: pen.miterLimit, dash: pen.dash, phase: pen.dashPhase)
        switch mark {
        case .fill(let p, let rule): list.fill(Self.outline(p), .color(pen.fill), rule: rule, blend: blend, opacity: alpha, smooth: pen.antialias)
        case .stroke(let p): list.stroke(Self.outline(p), .color(pen.stroke), line, blend: blend, opacity: alpha, smooth: pen.antialias)
        case .clear(let r): list.fill(.rect(r), .color(.black), blend: .clear)
        case .image(let i, let r):
            Self.upright(r, list)
            list.image(i, to: r, quality: pen.interpolation, blend: blend, opacity: alpha, tint: i.isMask ? pen.fill : nil)
        case .tiles(let i, let r):
            let k = CGAffineTransform(a: r.width / CGFloat(i.width), b: 0, c: 0, d: -r.height / CGFloat(i.height), tx: r.minX, ty: r.maxY)
            list.fill(all(pen.transform), .tiles(i, k), blend: blend, opacity: alpha)
        case .linear(let g, let a, let b, let o): list.fill(all(pen.transform), .linear(g.stops, a, b, before: o.contains(.drawsBeforeStartLocation), after: o.contains(.drawsAfterEndLocation)), blend: blend, opacity: alpha)
        case .radial(let g, let a, let r, let b, let s, let o): list.fill(all(pen.transform), .radial(g.stops, a, r, b, s, before: o.contains(.drawsBeforeStartLocation), after: o.contains(.drawsAfterEndLocation)), blend: blend, opacity: alpha)
        case .glyphs(let all, let at, let font):
            guard let font = font as? any ListFont, let size = (font as? any SizedFont)?.listSize else { unready("glyphs of \(type(of: font))") }
            // Glyphs stand up where y goes up.
            list.transform(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: 0).concatenating(pen.textMatrix))
            let down = at.map { CGPoint(x: $0.x, y: -$0.y) }
            if font.listKind == 0 { list.glyphs(font, size: size, Array(zip(all, down)), .color(pen.fill), blend: blend, opacity: alpha) }
            // The system's font isn't here: its glyphs have the numbers of their letters.
            else { list.letters(font, size: size, zip(all, down).map { ListLetter(Clusters.text($0) ?? String(decoding: [$0], as: UTF16.self), x: $1.x, y: $1.y, advance: (font as! any SizedFont).listAdvance($0)) }, .color(pen.fill), blend: blend, opacity: alpha) }
        case .letters(let font, let size, let all, let line, let up):
            if up { list.transform(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: 0)) }
            list.letters(font, size: size, all, .color(line == nil ? pen.fill : pen.stroke), line: line, blend: blend, opacity: alpha)
        case .list(let other):
            if alpha < 1 || blend != .normal { list.layer(opacity: alpha, blend: blend); list.append(other); list.restore() } else { list.append(other) }
        case .beginLayer, .endLayer: break
        }
    }
}
/// A font at a size.
public protocol SizedFont: ListFont { var listSize: CGFloat { get }; func listAdvance(_ glyph: CGGlyph) -> CGFloat }
