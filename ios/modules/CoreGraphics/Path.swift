import BlinkrunFoundation

public enum CGPathFillRule: Int, Sendable { case winding, evenOdd }
public enum CGLineCap: Int32, Sendable { case butt, round, square }
public enum CGLineJoin: Int32, Sendable { case miter, round, bevel }
public enum CGPathElementType: Int32, Sendable { case moveToPoint, addLineToPoint, addQuadCurveToPoint, addCurveToPoint, closeSubpath }
public struct CGPathElement { public let type: CGPathElementType; public let points: UnsafeMutablePointer<CGPoint> }

/// One step of an outline. Arcs are kept as curves.
public enum PathStep: Hashable, Sendable {
    case move(CGPoint), line(CGPoint), quad(CGPoint, control: CGPoint), curve(CGPoint, CGPoint, CGPoint), close

    func applying(_ t: CGAffineTransform) -> PathStep {
        switch self {
        case .move(let p): .move(p.applying(t))
        case .line(let p): .line(p.applying(t))
        case .quad(let p, let c): .quad(p.applying(t), control: c.applying(t))
        case .curve(let a, let b, let p): .curve(a.applying(t), b.applying(t), p.applying(t))
        case .close: .close
        }
    }
}

public class CGPath: Hashable, @unchecked Sendable {
    public internal(set) var steps: [PathStep] = []
    var start = CGPoint.zero, now = CGPoint.zero

    public init(steps: [PathStep] = []) { for step in steps { add(step) } }
    public convenience init(rect: CGRect, transform: UnsafePointer<CGAffineTransform>?) { self.init(); add(rect: rect, transform?.pointee ?? .identity) }
    public convenience init(ellipseIn rect: CGRect, transform: UnsafePointer<CGAffineTransform>?) { self.init(); add(ellipse: rect, transform?.pointee ?? .identity) }
    public convenience init(roundedRect rect: CGRect, cornerWidth: CGFloat, cornerHeight: CGFloat, transform: UnsafePointer<CGAffineTransform>?) {
        self.init()
        add(rounded: rect, cornerWidth, cornerHeight, transform?.pointee ?? .identity)
    }
    public static func == (a: CGPath, b: CGPath) -> Bool { a === b || a.steps == b.steps }
    public func hash(into h: inout Hasher) { h.combine(steps) }

    func add(_ step: PathStep) {
        steps.append(step)
        switch step {
        case .move(let p): (start, now) = (p, p)
        case .line(let p), .quad(let p, _), .curve(_, _, let p): now = p
        case .close: now = start
        }
    }
    func add(rect r: CGRect, _ t: CGAffineTransform) {
        let r = r.standardized
        for step in [PathStep.move(r.origin), .line(CGPoint(x: r.maxX, y: r.minY)), .line(CGPoint(x: r.maxX, y: r.maxY)), .line(CGPoint(x: r.minX, y: r.maxY)), .close] { add(step.applying(t)) }
    }
    func add(ellipse r: CGRect, _ t: CGAffineTransform) {
        let round = CGAffineTransform(a: r.width / 2, b: 0, c: 0, d: r.height / 2, tx: r.midX, ty: r.midY).concatenating(t)
        add(.move(CGPoint(x: 1, y: 0).applying(round)))
        for step in Self.arc(from: 0, to: 2 * .pi) { add(step.applying(round)) }
        add(.close)
    }
    func add(rounded r: CGRect, _ w: CGFloat, _ h: CGFloat, _ t: CGAffineTransform) {
        let w = min(w, r.width / 2), h = min(h, r.height / 2)
        guard w > 0, h > 0 else { return add(rect: r, t) }
        add(PathStep.move(CGPoint(x: r.maxX, y: r.midY)).applying(t))
        for (x, y, from) in [(r.maxX - w, r.maxY - h, 0.0), (r.minX + w, r.maxY - h, 0.5), (r.minX + w, r.minY + h, 1), (r.maxX - w, r.minY + h, 1.5)] {
            let round = CGAffineTransform(a: w, b: 0, c: 0, d: h, tx: x, ty: y).concatenating(t)
            add(.line(CGPoint(x: cos(from * .pi), y: sin(from * .pi)).applying(round)))
            for step in Self.arc(from: from * .pi, to: (from + 0.5) * .pi) { add(step.applying(round)) }
        }
        add(.close)
    }
    /// The curves of an arc of the circle of radius 1, a quarter of a turn each at most.
    static func arc(from: CGFloat, to: CGFloat) -> [PathStep] {
        let count = max(1, Int((abs(to - from) / (.pi / 2) - 1e-9).rounded(.up))), step = (to - from) / CGFloat(count), k = 4 / 3 * tan(step / 4)
        return (0..<count).map { i in
            let a = from + CGFloat(i) * step, b = a + step
            return .curve(CGPoint(x: cos(a) - k * sin(a), y: sin(a) + k * cos(a)), CGPoint(x: cos(b) + k * sin(b), y: sin(b) - k * cos(b)), CGPoint(x: cos(b), y: sin(b)))
        }
    }

    public var isEmpty: Bool { steps.isEmpty }
    public var currentPoint: CGPoint { now }
    public var boundingBox: CGRect { Self.box(steps.flatMap { step -> [CGPoint] in
        switch step {
        case .move(let p), .line(let p): [p]
        case .quad(let p, let c): [c, p]
        case .curve(let a, let b, let p): [a, b, p]
        case .close: []
        }
    }) }
    /// Without the control points, which may stand outside.
    public var boundingBoxOfPath: CGRect { Self.box(flat().flatMap { $0 }) }
    static func box(_ all: [CGPoint]) -> CGRect {
        guard let first = all.first else { return .null }
        var (x0, y0, x1, y1) = (first.x, first.y, first.x, first.y)
        for p in all { (x0, y0, x1, y1) = (min(x0, p.x), min(y0, p.y), max(x1, p.x), max(y1, p.y)) }
        return CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0)
    }
    /// The outline as straight lines, one list for each part.
    public func flat(pieces: Int = 24) -> [[CGPoint]] {
        var out: [[CGPoint]] = [], from = CGPoint.zero, begin = CGPoint.zero
        func to(_ p: CGPoint) { if out.isEmpty { out.append([from]) }; out[out.count - 1].append(p); from = p }
        for step in steps {
            switch step {
            case .move(let p): out.append([p]); (from, begin) = (p, p)
            case .line(let p): to(p)
            case .quad(let p, let c):
                let a = from
                for i in 1...pieces { let t = CGFloat(i) / CGFloat(pieces), u = 1 - t; to(CGPoint(x: u * u * a.x + 2 * u * t * c.x + t * t * p.x, y: u * u * a.y + 2 * u * t * c.y + t * t * p.y)) }
            case .curve(let c, let d, let p):
                let a = from
                for i in 1...pieces {
                    let t = CGFloat(i) / CGFloat(pieces), u = 1 - t, (w, x, y, z) = (u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t)
                    to(CGPoint(x: w * a.x + x * c.x + y * d.x + z * p.x, y: w * a.y + x * c.y + y * d.y + z * p.y))
                }
            case .close: to(begin); out.append([begin])
            }
        }
        return out.filter { $0.count > 1 }
    }
    public func contains(_ p: CGPoint, using rule: CGPathFillRule = .winding, transform: CGAffineTransform = .identity) -> Bool {
        let p = transform.isIdentity ? p : p.applying(transform)
        var turns = 0, crossed = 0
        for part in flat() {
            for (a, b) in zip(part, part.dropFirst() + [part[0]]) where (a.y <= p.y) != (b.y <= p.y) {
                guard a.x + (p.y - a.y) / (b.y - a.y) * (b.x - a.x) > p.x else { continue }
                turns += b.y > a.y ? 1 : -1
                crossed += 1
            }
        }
        return rule == .winding ? turns != 0 : crossed % 2 == 1
    }
    public func copy() -> CGPath? { CGPath(steps: steps) }
    public func copy(using t: UnsafePointer<CGAffineTransform>?) -> CGPath? { CGPath(steps: steps.map { $0.applying(t?.pointee ?? .identity) }) }
    public func mutableCopy() -> CGMutablePath? { CGMutablePath(steps: steps) }
    public func mutableCopy(using t: UnsafePointer<CGAffineTransform>?) -> CGMutablePath? { CGMutablePath(steps: steps.map { $0.applying(t?.pointee ?? .identity) }) }
    public func copy(strokingWithWidth: CGFloat, lineCap: CGLineCap, lineJoin: CGLineJoin, miterLimit: CGFloat, transform: CGAffineTransform = .identity) -> CGPath { unready("CGPath.copy(strokingWithWidth:)") }
    public func applyWithBlock(_ block: (UnsafePointer<CGPathElement>) -> Void) {
        for step in steps {
            var (type, points): (CGPathElementType, [CGPoint]) = switch step {
            case .move(let p): (.moveToPoint, [p])
            case .line(let p): (.addLineToPoint, [p])
            case .quad(let p, let c): (.addQuadCurveToPoint, [c, p])
            case .curve(let a, let b, let p): (.addCurveToPoint, [a, b, p])
            case .close: (.closeSubpath, [.zero])
            }
            points.withUnsafeMutableBufferPointer { withUnsafePointer(to: CGPathElement(type: type, points: $0.baseAddress!), block) }
        }
    }
}

public final class CGMutablePath: CGPath, @unchecked Sendable {
    public init() { super.init() }
    override init(steps: [PathStep]) { super.init(steps: steps) }
    public func move(to p: CGPoint, transform t: CGAffineTransform = .identity) { add(.move(p.applying(t))) }
    public func addLine(to p: CGPoint, transform t: CGAffineTransform = .identity) { add(.line(p.applying(t))) }
    public func addLines(between all: [CGPoint], transform t: CGAffineTransform = .identity) { for (i, p) in all.enumerated() { add(i == 0 ? .move(p.applying(t)) : .line(p.applying(t))) } }
    public func addQuadCurve(to p: CGPoint, control: CGPoint, transform t: CGAffineTransform = .identity) { add(PathStep.quad(p, control: control).applying(t)) }
    public func addCurve(to p: CGPoint, control1: CGPoint, control2: CGPoint, transform t: CGAffineTransform = .identity) { add(PathStep.curve(control1, control2, p).applying(t)) }
    public func addRect(_ r: CGRect, transform t: CGAffineTransform = .identity) { add(rect: r, t) }
    public func addRects(_ all: [CGRect], transform t: CGAffineTransform = .identity) { for r in all { add(rect: r, t) } }
    public func addEllipse(in r: CGRect, transform t: CGAffineTransform = .identity) { add(ellipse: r, t) }
    public func addRoundedRect(in r: CGRect, cornerWidth: CGFloat, cornerHeight: CGFloat, transform t: CGAffineTransform = .identity) { add(rounded: r, cornerWidth, cornerHeight, t) }
    public func addPath(_ path: CGPath, transform t: CGAffineTransform = .identity) { for step in path.steps { add(step.applying(t)) } }
    public func closeSubpath() { if !steps.isEmpty, steps.last != .close { add(.close) } }
    /// `clockwise` as Core Graphics says it, with y going up.
    public func addArc(center: CGPoint, radius: CGFloat, startAngle: CGFloat, endAngle: CGFloat, clockwise: Bool, transform t: CGAffineTransform = .identity) {
        var sweep = endAngle - startAngle
        if abs(sweep) < 2 * .pi || (sweep > 0) == clockwise {
            sweep = sweep.truncatingRemainder(dividingBy: 2 * .pi)
            if clockwise, sweep > 0 { sweep -= 2 * .pi } else if !clockwise, sweep < 0 { sweep += 2 * .pi }
        } else { sweep = clockwise ? -2 * .pi : 2 * .pi }
        let round = CGAffineTransform(a: radius, b: 0, c: 0, d: radius, tx: center.x, ty: center.y).concatenating(t), from = CGPoint(x: cos(startAngle), y: sin(startAngle)).applying(round)
        add(steps.isEmpty ? .move(from) : .line(from))
        if sweep != 0 { for step in Self.arc(from: startAngle, to: startAngle + sweep) { add(step.applying(round)) } }
    }
    public func addRelativeArc(center: CGPoint, radius: CGFloat, startAngle: CGFloat, delta: CGFloat, transform t: CGAffineTransform = .identity) {
        addArc(center: center, radius: radius, startAngle: startAngle, endAngle: startAngle + delta, clockwise: delta < 0, transform: t)
    }
    /// The arc that touches both lines, from here to one end and from there to the other.
    public func addArc(tangent1End a: CGPoint, tangent2End b: CGPoint, radius: CGFloat, transform t: CGAffineTransform = .identity) {
        let p = now.applying(t.inverted()), u = CGPoint(x: p.x - a.x, y: p.y - a.y), v = CGPoint(x: b.x - a.x, y: b.y - a.y), lu = hypot(u.x, u.y), lv = hypot(v.x, v.y), cross = u.x * v.y - u.y * v.x
        guard lu > 0, lv > 0, radius > 0, abs(cross) > 1e-9 * lu * lv else { return addLine(to: a, transform: t) }
        let half = acos(max(-1, min(1, (u.x * v.x + u.y * v.y) / lu / lv))) / 2, back = radius / tan(half), far = radius / sin(half)
        let from = CGPoint(x: a.x + u.x / lu * back, y: a.y + u.y / lu * back), to = CGPoint(x: a.x + v.x / lv * back, y: a.y + v.y / lv * back)
        let m = CGPoint(x: u.x / lu + v.x / lv, y: u.y / lu + v.y / lv), lm = hypot(m.x, m.y), c = CGPoint(x: a.x + m.x / lm * far, y: a.y + m.y / lm * far)
        addArc(center: c, radius: radius, startAngle: atan2(from.y - c.y, from.x - c.x), endAngle: atan2(to.y - c.y, to.x - c.x), clockwise: cross > 0, transform: t)
    }
}

extension CGPath {
    public func normalized(using: CGPathFillRule = .winding) -> CGPath { unready("the sum of two paths") }
    public func union(_ o: CGPath, using: CGPathFillRule = .winding) -> CGPath { unready("the sum of two paths") }
    public func subtracting(_ o: CGPath, using: CGPathFillRule = .winding) -> CGPath { unready("the sum of two paths") }
    public func intersection(_ o: CGPath, using: CGPathFillRule = .winding) -> CGPath { unready("the sum of two paths") }
    public func symmetricDifference(_ o: CGPath, using: CGPathFillRule = .winding) -> CGPath { unready("the sum of two paths") }
}
