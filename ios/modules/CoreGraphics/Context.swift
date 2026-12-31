import BlinkrunFoundation

/// How a mark is made: what stands in the state of the drawing when it is.
public struct Pen: @unchecked Sendable {
    public var transform = CGAffineTransform.identity, fill = CGColor.black, stroke = CGColor.black, alpha: CGFloat = 1, blend = CGBlendMode.normal
    public var lineWidth: CGFloat = 1, cap = CGLineCap.butt, join = CGLineJoin.miter, miterLimit: CGFloat = 10, dash: [CGFloat] = [], dashPhase: CGFloat = 0
    public var shadow: (offset: CGSize, blur: CGFloat, color: CGColor?)?
    public var clips: [(path: CGPath, rule: CGPathFillRule)] = [], interpolation = CGInterpolationQuality.default, antialias = true, textMatrix = CGAffineTransform.identity
}
public enum Mark: @unchecked Sendable {
    case fill(CGPath, CGPathFillRule), stroke(CGPath), image(CGImage, CGRect), clear(CGRect), glyphs([CGGlyph], [CGPoint], font: AnyObject)
    case linear(CGGradient, CGPoint, CGPoint, CGGradientDrawingOptions), radial(CGGradient, CGPoint, CGFloat, CGPoint, CGFloat, CGGradientDrawingOptions), beginLayer(CGRect?), endLayer
    /// Words with their look, in a room or from a point on.
    case words(NSAttributedString, CGRect)
}

/// Keeps what is drawn, in order. Nothing turns the marks into pixels yet: asking for them says so.
public final class CGContext: @unchecked Sendable {
    public let width: Int, height: Int, bitsPerComponent: Int, bytesPerRow: Int, colorSpace: CGColorSpace?, bitmapInfo: CGBitmapInfo
    public private(set) var marks: [(mark: Mark, pen: Pen)] = []
    public private(set) var pen = Pen()
    private var pens: [Pen] = [], outline = CGMutablePath(), given: UnsafeMutableRawPointer?

    public init?(data: UnsafeMutableRawPointer?, width: Int, height: Int, bitsPerComponent: Int, bytesPerRow: Int, space: CGColorSpace, bitmapInfo: UInt32) {
        let info = CGBitmapInfo(rawValue: bitmapInfo), alpha = CGImageAlphaInfo(rawValue: bitmapInfo & 0x1F), each = space.numberOfComponents == 1 ? alpha == CGImageAlphaInfo.none ? 1 : 2 : 4
        guard width > 0, height > 0, bitsPerComponent == 8, bytesPerRow == 0 || bytesPerRow >= width * each, each != 4 || (alpha != CGImageAlphaInfo.none && alpha != .last && alpha != .first) else { return nil }
        (self.width, self.height, self.bitsPerComponent, self.bytesPerRow, colorSpace, self.bitmapInfo, given) = (width, height, bitsPerComponent, bytesPerRow == 0 ? width * each : bytesPerRow, space, info, data)
    }
    /// For a list of marks alone, with a place of its own for a picture or a layer.
    public init(marksIn size: CGSize) { (width, height, bitsPerComponent, bytesPerRow, colorSpace, bitmapInfo) = (Int(size.width.rounded(.up)), Int(size.height.rounded(.up)), 8, Int(size.width.rounded(.up)) * 4, .rgb, []) }

    public func add(_ mark: Mark) {
        if given != nil { unready("pixels of a CGContext") }
        marks.append((mark, pen))
    }
    public func makeImage() -> CGImage? { unready("pixels of a CGContext") }
    public var data: UnsafeMutableRawPointer? { unready("pixels of a CGContext") }
    public func flush() {}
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
    public func clip(to r: CGRect, mask: CGImage) { unready("CGContext.clip(to:mask:)") }
    public var boundingBoxOfClipPath: CGRect { pen.clips.reduce(CGRect(x: 0, y: 0, width: width, height: height)) { $0.intersection($1.path.boundingBoxOfPath) }.applying(pen.transform.inverted()) }
    public func draw(_ image: CGImage, in r: CGRect, byTiling: Bool = false) { if byTiling { unready("CGContext.draw(byTiling:)") }; add(.image(image, r)) }
    public func drawLinearGradient(_ g: CGGradient, start: CGPoint, end: CGPoint, options: CGGradientDrawingOptions) { add(.linear(g, start, end, options)) }
    public func drawRadialGradient(_ g: CGGradient, startCenter: CGPoint, startRadius: CGFloat, endCenter: CGPoint, endRadius: CGFloat, options: CGGradientDrawingOptions) { add(.radial(g, startCenter, startRadius, endCenter, endRadius, options)) }
    public func beginTransparencyLayer(auxiliaryInfo: CFDictionary?) { add(.beginLayer(nil)); saveGState(); (pen.alpha, pen.shadow, pen.blend) = (1, nil, .normal) }
    public func beginTransparencyLayer(in r: CGRect, auxiliaryInfo: CFDictionary?) { add(.beginLayer(r)); saveGState(); (pen.alpha, pen.shadow, pen.blend) = (1, nil, .normal) }
    public func endTransparencyLayer() { restoreGState(); add(.endLayer) }
    public func convertToDeviceSpace(_ p: CGPoint) -> CGPoint { p.applying(pen.transform) }
}
public enum CGPathDrawingMode: Int32, Sendable { case fill, eoFill, stroke, fillStroke, eoFillStroke }
