@_exported import Foundation
@_exported import UIKit

// What is drawn: strokes of ink along curves. Everything here is a value that an app can make, change, save and turn into a picture by itself.

public let PKAppleDrawingTypeIdentifier = "com.apple.drawing" as CFString
@_foreign public enum PKContentVersion: Int, Sendable { case version1 = 1, version2, version3, version4, version5; public static var latest: Self { .version5 } }
public struct PKInk: Equatable, @unchecked Sendable {
    public enum InkType: String, CaseIterable, Sendable {
        case pen = "com.apple.ink.pen", pencil = "com.apple.ink.pencil", marker = "com.apple.ink.marker", monoline = "com.apple.ink.monoline", fountainPen = "com.apple.ink.fountainpen", watercolor = "com.apple.ink.watercolor", crayon = "com.apple.ink.crayon", reed = "com.apple.ink.reedcalligraphy"
        /// As Apple's simulator says them, in which every ink but the older three takes any width
        public var defaultWidth: CGFloat { switch self { case .pen: 2.679941; case .pencil: 2.4; case .marker: 20.625; case .monoline: 0.5; case .fountainPen, .reed: 4; case .watercolor: 40; case .crayon: 30 } }
        public var validWidthRange: ClosedRange<CGFloat> { switch self { case .pen: 0.878...25.659; case .pencil: 2.4...16; case .marker: 7.5...60; case .monoline: 0.5...4; case .fountainPen, .reed: 1.5...14; case .watercolor: 10...80; case .crayon: 10...50 } }
        var clamps: Bool { self == .pen || self == .pencil || self == .marker }
        public var requiredContentVersion: PKContentVersion { switch self { case .pen, .pencil, .marker: .version1; case .fountainPen: .version3; case .reed: .version4; default: .version2 } }
        /// What it is called
        var said: String { switch self { case .pen: "Pen"; case .pencil: "Pencil"; case .marker: "Marker"; case .monoline: "Monoline"; case .fountainPen: "Fountain Pen"; case .watercolor: "Watercolor"; case .crayon: "Crayon"; case .reed: "Reed Pen" } }
        /// Half of what it marks at a point of such a size, along its nib and across
        func nib(_ s: CGSize) -> CGSize {
            switch self {
            case .pen, .monoline: CGSize(width: max(0, s.width - 2), height: max(0, s.width - 2))
            case .fountainPen, .reed: CGSize(width: max(0, s.width - 2), height: max(0, s.width - 2) / 4)
            case .marker: CGSize(width: s.height * 0.75, height: s.height * 0.28)
            case .pencil: CGSize(width: s.width * 0.83, height: s.width * 0.83)
            case .watercolor: CGSize(width: s.width * 0.85, height: s.height * 0.85)
            case .crayon: CGSize(width: s.width * 0.8, height: s.height * 0.8)
            }
        }
        /// What a stroke is said to cover reaches so far beyond its points.
        func reach(_ s: CGSize) -> CGSize {
            let n = nib(s)
            return switch self {
            case .pencil, .watercolor: CGSize(width: s.width - 0.01, height: s.width - 0.01)
            case .crayon: CGSize(width: s.width + 0.99, height: s.width + 0.99)
            default: CGSize(width: n.width + 0.01, height: n.height + 0.01)
            }
        }
    }
    public var inkType: InkType, color: UIColor
    public init(_ t: InkType, color: UIColor = .black) { (inkType, self.color) = (t, color) }
    public var requiredContentVersion: PKContentVersion { inkType.requiredContentVersion }
}
public struct PKStrokePoint: Equatable, @unchecked Sendable {
    public var location: CGPoint, timeOffset: TimeInterval, size: CGSize, opacity: CGFloat, force: CGFloat, azimuth: CGFloat, altitude: CGFloat, secondaryScale: CGFloat, threshold: CGFloat
    public init(location: CGPoint, timeOffset: TimeInterval, size: CGSize, opacity: CGFloat, force: CGFloat, azimuth: CGFloat, altitude: CGFloat, secondaryScale: CGFloat = 1, threshold: CGFloat = 0) { (self.location, self.timeOffset, self.size, self.opacity, self.force, self.azimuth, self.altitude, self.secondaryScale, self.threshold) = (location, timeOffset, size, opacity, force, azimuth, altitude, secondaryScale, threshold) }
}
/// A uniform cubic B-spline: its points pull at the curve, and only the first and the last are on it.
public struct PKStrokePath: RandomAccessCollection, @unchecked Sendable {
    private var points: [PKStrokePoint]
    public var creationDate: Date
    public init() { (points, creationDate) = ([], Date()) }
    public init<T: Sequence>(controlPoints: T, creationDate: Date) where T.Element == PKStrokePoint { (points, self.creationDate) = (Array(controlPoints), creationDate) }
    public var startIndex: Int { 0 }
    public var endIndex: Int { points.count }
    public subscript(_ i: Int) -> PKStrokePoint { points[i] }
    public func index(after i: Int) -> Int { i + 1 }
    public func index(before i: Int) -> Int { i - 1 }

    /// What four points make of one of their numbers, `t` of the way from the second to the third. Beyond the ends it goes on as straight as it came.
    private func mix(_ t: CGFloat, _ f: (PKStrokePoint) -> CGFloat) -> CGFloat {
        let i = Swift.min(Swift.max(0, Int(t)), Swift.max(0, count - 2)), u = t - CGFloat(i), v = 1 - u
        func p(_ k: Int) -> CGFloat { k < 0 ? 2 * f(points[0]) - f(points[Swift.min(1, count - 1)]) : k >= count ? 2 * f(points[count - 1]) - f(points[Swift.max(0, count - 2)]) : f(points[k]) }
        return (v * v * v * p(i - 1) + (3 * u * u * u - 6 * u * u + 4) * p(i) + (3 * v * v * v - 6 * v * v + 4) * p(i + 1) + u * u * u * p(i + 2)) / 6
    }
    /// All but the place goes straight from one point to the next.
    private func straight(_ t: CGFloat, _ f: (PKStrokePoint) -> CGFloat) -> CGFloat {
        let i = Swift.min(Swift.max(0, Int(t)), Swift.max(0, count - 2)), a = f(points[i])
        return a + (f(points[Swift.min(i + 1, count - 1)]) - a) * (t - CGFloat(i))
    }
    private func held(_ t: CGFloat) -> CGFloat { Swift.min(Swift.max(0, t), CGFloat(Swift.max(0, count - 1))) }
    public func interpolatedLocation(at t: CGFloat) -> CGPoint { let t = held(t); return CGPoint(x: mix(t) { $0.location.x }, y: mix(t) { $0.location.y }) }
    public func interpolatedPoint(at t: CGFloat) -> PKStrokePoint {
        let t = held(t)
        return PKStrokePoint(location: interpolatedLocation(at: t), timeOffset: TimeInterval(straight(t) { CGFloat($0.timeOffset) }), size: CGSize(width: straight(t) { $0.size.width }, height: straight(t) { $0.size.height }), opacity: straight(t) { $0.opacity }, force: straight(t) { $0.force }, azimuth: straight(t) { $0.azimuth }, altitude: straight(t) { $0.altitude }, secondaryScale: straight(t) { $0.secondaryScale }, threshold: straight(t) { $0.threshold })
    }
    public func parametricValue(_ t: CGFloat, offsetBy s: InterpolatedSlice.Stride) -> CGFloat {
        switch s.own {
        case .step(let d): return held(t + d)
        case .distance(let d): return walk(t, CGFloat(d), long)
        case .time(let d): return walk(t, CGFloat(d)) { CGFloat(points[$0 + 1].timeOffset - points[$0].timeOffset) }
        }
    }
    /// How long the curve is between a point and the next: halfway between the straight line and the way over what pulls at it.
    private func long(_ i: Int) -> CGFloat {
        func far(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(b.x - a.x, b.y - a.y) }
        let p = points[i].location, q = points[i + 1].location, a = interpolatedLocation(at: CGFloat(i)), b = interpolatedLocation(at: CGFloat(i + 1))
        let c = CGPoint(x: (2 * p.x + q.x) / 3, y: (2 * p.y + q.y) / 3), d = CGPoint(x: (p.x + 2 * q.x) / 3, y: (p.y + 2 * q.y) / 3)
        return (far(a, b) + far(a, c) + far(c, d) + far(d, b)) / 2
    }
    /// Goes on as if between two points all went at one speed.
    private func walk(_ from: CGFloat, _ much: CGFloat, _ between: (Int) -> CGFloat) -> CGFloat {
        let way = much < 0 ? -1 : 1, end = count - 1
        var at = held(from), left = abs(much)
        while left > 1e-9, way > 0 ? at < CGFloat(end) : at > 0 {
            let i = way > 0 ? Int(at) : Int(at.rounded(.up)) - 1, next = CGFloat(way > 0 ? i + 1 : i), all = between(i), rest = abs(next - at) * all
            if rest > left + 1e-9 { return at + CGFloat(way) * left / all }
            (left, at) = (left - rest, next)
        }
        return at
    }
    public func interpolatedPoints(in r: ClosedRange<CGFloat>? = nil, by s: InterpolatedSlice.Stride) -> InterpolatedSlice { InterpolatedSlice(path: self, range: r ?? 0...CGFloat(Swift.max(0, count - 1)), stride: s, ends: r == nil) }
    public struct InterpolatedSlice: Sequence, IteratorProtocol, @unchecked Sendable {
        public struct Stride: Sendable {
            enum Own: Sendable { case step(CGFloat), distance(CGFloat), time(TimeInterval) }
            let own: Own
            public static func parametricStep(_ s: CGFloat) -> Self { Self(own: .step(s)) }
            public static func distance(_ d: CGFloat) -> Self { Self(own: .distance(d)) }
            public static func time(_ t: TimeInterval) -> Self { Self(own: .time(t)) }
        }
        let path: PKStrokePath, range: ClosedRange<CGFloat>, stride: Stride, ends: Bool
        private var at: CGFloat?, over = false
        init(path: PKStrokePath, range: ClosedRange<CGFloat>, stride: Stride, ends: Bool) { (self.path, self.range, self.stride, self.ends) = (path, range, stride, ends); over = path.isEmpty }
        /// Of a whole path the last one is there too, however near it is to the one before.
        public mutating func next() -> PKStrokePoint? {
            if over { return nil }
            guard let was = at else { at = range.lowerBound; over = range.lowerBound == range.upperBound; return path.interpolatedPoint(at: range.lowerBound) }
            let t = Swift.min(path.parametricValue(was, offsetBy: stride), range.upperBound)
            if t >= range.upperBound || t <= was { over = true; return ends ? path.interpolatedPoint(at: range.upperBound) : nil }
            at = t
            return path.interpolatedPoint(at: t)
        }
    }
}
extension PKStrokePath: Equatable { public static func == (a: Self, b: Self) -> Bool { a.creationDate == b.creationDate && a.points == b.points } }

public struct PKStroke: @unchecked Sendable {
    public var ink: PKInk, transform: CGAffineTransform, path: PKStrokePath, mask: UIBezierPath?
    public let randomSeed: UInt32
    public init(ink: PKInk, path: PKStrokePath, transform: CGAffineTransform = .identity, mask: UIBezierPath? = nil) { self.init(ink: ink, path: path, transform: transform, mask: mask, randomSeed: .random(in: 0 ... .max)) }
    public init(ink: PKInk, path: PKStrokePath, transform: CGAffineTransform = .identity, mask: UIBezierPath? = nil, randomSeed: UInt32) { (self.ink, self.path, self.transform, self.mask, self.randomSeed) = (ink, path, transform, mask, randomSeed) }
    public var requiredContentVersion: PKContentVersion { ink.requiredContentVersion }
    /// The curve as it is drawn, with a point for every so many
    func dots(every d: CGFloat) -> [PKStrokePoint] { Array(path.interpolatedPoints(by: .distance(max(0.5, d)))) }
    var dots: [PKStrokePoint] { dots(every: (path.first?.size.width ?? 1) / 6) }
    /// In whole points, and only what is seen through the mask
    public var renderBounds: CGRect {
        var all = CGRect.null
        for p in dots { let r = ink.inkType.reach(p.size); all = all.union(CGRect(x: p.location.x - r.width, y: p.location.y - r.height, width: 2 * r.width, height: 2 * r.height)) }
        if let mask, !all.isNull { all = all.intersection(mask.bounds) }
        return all.isNull ? all : all.applying(transform).integral
    }
    /// Which parts of the curve are seen through the mask
    public var maskedPathRanges: [ClosedRange<CGFloat>] {
        guard !path.isEmpty else { return [] }
        let end = CGFloat(path.count - 1)
        guard let mask else { return [0...end] }
        func seen(_ t: CGFloat) -> Bool { mask.contains(path.interpolatedLocation(at: t)) }
        /// Where it changes between two places
        func edge(_ a: CGFloat, _ b: CGFloat) -> CGFloat { var (a, b) = (a, b); let on = seen(a); for _ in 0..<12 { let m = (a + b) / 2; if seen(m) == on { a = m } else { b = m } }; return (a + b) / 2 }
        var all: [ClosedRange<CGFloat>] = [], from: CGFloat? = seen(0) ? 0 : nil, t: CGFloat = 0
        while t < end {
            let next = min(end, t + 0.05), on = seen(next)
            if on, from == nil { from = edge(t, next) } else if !on, let f = from { all.append(f...edge(t, next)); from = nil }
            t = next
        }
        if let from { all.append(from...end) }
        return all
    }
    /// All around what it marks, and a fifth of a point more
    var outline: CGPath {
        let all = dots, w = 2 * (all.map { let n = ink.inkType.nib($0.size); return max(n.width, n.height) }.max() ?? 0) + 0.4, p = CGMutablePath()
        guard let first = all.first?.location else { return p }
        p.move(to: first)
        for q in all.dropFirst() where q.location != p.currentPoint { p.addLine(to: q.location) }
        if all.allSatisfy({ $0.location == first }) { return CGPath(ellipseIn: CGRect(x: first.x - w / 2, y: first.y - w / 2, width: w, height: w), transform: nil) }
        return p.copy(strokingWithWidth: w, lineCap: .round, lineJoin: .round, miterLimit: 10)
    }
    func draw(in c: CGContext, dark: Bool) {
        let kind = ink.inkType, all = kind == .pen || kind == .monoline ? dots : dots(every: max(0.5, (path.first?.size.width ?? 1) / 12))
        guard let first = all.first else { return }
        c.saveGState()
        c.concatenate(transform)
        if let mask { c.addPath(mask.cgPath); c.clip() }
        // Where it crosses itself it gets no darker, and with what lies below a marker and water darken as on paper.
        c.setAlpha(ink.color.cgColor.alpha * (kind == .crayon ? 0.41 + 0.44 * first.opacity : 1))
        if !dark, kind == .marker || kind == .watercolor { c.setBlendMode(.multiply) }
        c.beginTransparencyLayer(auxiliaryInfo: nil)
        let color = (dark ? PKInkingTool.convertColor(ink.color, from: .light, to: .dark) : ink.color).withAlphaComponent(1).cgColor
        c.setFillColor(color); c.setStrokeColor(color); c.setLineCap(.round); c.setLineJoin(.round)
        if kind == .pen || kind == .monoline {
            // They cover all, however opaque a point is said to be.
            func wide(_ p: PKStrokePoint) -> CGFloat { 2 * kind.nib(p.size).width }
            if all.count > 1, all.allSatisfy({ abs($0.size.width - first.size.width) < 0.01 }) {
                if wide(first) > 0 { c.setLineWidth(wide(first)); c.move(to: first.location); for p in all.dropFirst() { c.addLine(to: p.location) }; c.strokePath() }
            } else {
                var last: PKStrokePoint?
                for p in all where wide(p) > 0 {
                    if let last { c.setLineWidth((wide(last) + wide(p)) / 2); c.move(to: last.location); c.addLine(to: p.location); c.strokePath() } else { c.fillEllipse(in: CGRect(x: p.location.x - wide(p) / 2, y: p.location.y - wide(p) / 2, width: wide(p), height: wide(p))) }
                    last = p
                }
            }
        } else {
            if kind == .pencil || kind == .crayon || kind == .watercolor { _noted("PencilKit: the grain of pencils, crayons and water colours isn't drawn") }
            // The nib is put down over and over, and each time leaves a little: how much comes of it follows from how long it is on a place.
            for (i, p) in all.enumerated() {
                let nib = kind.nib(p.size), step = i == 0 ? 0 : hypot(p.location.x - all[i - 1].location.x, p.location.y - all[i - 1].location.y)
                let much: CGFloat = switch kind { case .marker: 3.1; case .watercolor: 3.5; default: 0 }
                guard nib.width > 0, nib.height > 0 else { continue }
                c.saveGState()
                c.setAlpha(much == 0 ? min(1, kind == .pencil ? p.opacity * 2 : 1) : 1 - exp(-much * p.opacity * max(step, 0.5) / max(p.size.width, 1)))
                c.translateBy(x: p.location.x, y: p.location.y)
                if kind == .fountainPen || kind == .reed { c.rotate(by: p.azimuth) } else if kind != .marker { c.rotate(by: p.azimuth + .pi / 2) }
                let r = kind == .marker || kind == .fountainPen || kind == .reed ? CGRect(x: -nib.width, y: -nib.height, width: 2 * nib.width, height: 2 * nib.height) : CGRect(x: -nib.height, y: -nib.width, width: 2 * nib.height, height: 2 * nib.width)
                if kind == .marker { c.addPath(CGPath(roundedRect: r, cornerWidth: min(nib.width, nib.height) * 0.6, cornerHeight: min(nib.width, nib.height) * 0.6, transform: nil)); c.fillPath() } else { c.fillEllipse(in: r) }
                c.restoreGState()
            }
        }
        c.endTransparencyLayer()
        c.restoreGState()
    }
}

public struct PKDrawing: @unchecked Sendable {
    public var strokes: [PKStroke]
    /// Two that were made apart are never the same, and one that was written down and read again still is.
    private var id = UUID()
    public init() { strokes = [] }
    public init<S: Sequence>(strokes: S) where S.Element == PKStroke { self.strokes = Array(strokes) }
    public var bounds: CGRect { strokes.reduce(.null) { $0.union($1.renderBounds) } }
    public var requiredContentVersion: PKContentVersion { strokes.map(\.requiredContentVersion).max { $0.rawValue < $1.rawValue } ?? .version1 }
    public func image(from r: CGRect, scale: CGFloat) -> UIImage { image(from: r, scale: scale, dark: UITraitCollection.current.userInterfaceStyle == .dark) }
    func image(from r: CGRect, scale: CGFloat, dark: Bool) -> UIImage {
        guard r.width > 0, r.height > 0 else { return UIImage() }
        let f = UIGraphicsImageRendererFormat(); f.scale = scale; f.opaque = false
        return UIGraphicsImageRenderer(bounds: r, format: f).image { c in for s in strokes { s.draw(in: c.cgContext, dark: dark) } }
    }
    public mutating func transform(using t: CGAffineTransform) { for i in strokes.indices { strokes[i].transform = strokes[i].transform.concatenating(t) } }
    public func transformed(using t: CGAffineTransform) -> PKDrawing { var d = self; d.transform(using: t); return d }
    public mutating func append(_ d: PKDrawing) { strokes += d.strokes }
    public func appending(_ d: PKDrawing) -> PKDrawing { PKDrawing(strokes: strokes + d.strokes) }

    // Apple's own way to write it down isn't known to us: what is written here is read only here.
    private static let mark = Data("blinkrun drawing 2\n".utf8)
    private struct All: Codable { var id: UUID, strokes: [Written] }
    private struct Written: Codable { var ink: String, color: [CGFloat], transform: [CGFloat], seed: UInt32, made: Double, points: [CGFloat], mask: [CGFloat]? }
    public func dataRepresentation() -> Data {
        let all = strokes.map { s -> Written in
            var (r, g, b, a): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
            _ = s.ink.color.getRed(&r, green: &g, blue: &b, alpha: &a)
            let t = s.transform
            return Written(ink: s.ink.inkType.rawValue, color: [r, g, b, a], transform: [t.a, t.b, t.c, t.d, t.tx, t.ty], seed: s.randomSeed, made: s.path.creationDate.timeIntervalSinceReferenceDate, points: s.path.flatMap { [$0.location.x, $0.location.y, CGFloat($0.timeOffset), $0.size.width, $0.size.height, $0.opacity, $0.force, $0.azimuth, $0.altitude, $0.secondaryScale, $0.threshold] }, mask: s.mask.map { Self.numbers(of: $0) })
        }
        let coder = PropertyListEncoder(); coder.outputFormat = .binary
        return Self.mark + ((try? coder.encode(All(id: id, strokes: all))) ?? Data())
    }
    public init(data: Data) throws {
        if data.starts(with: [0x77, 0x72, 0x64, 0xF0]) { unready("a drawing that Apple's PencilKit wrote down") }
        guard data.starts(with: Self.mark), let all = try? PropertyListDecoder().decode(All.self, from: data.dropFirst(Self.mark.count)) else { throw NSError(domain: NSCocoaErrorDomain, code: 3, userInfo: [NSLocalizedDescriptionKey: "Apple Drawing Format data is malformed."]) }
        id = all.id
        strokes = all.strokes.compactMap { w in
            guard let type = PKInk.InkType(rawValue: w.ink), w.color.count == 4, w.transform.count == 6 else { return nil }
            let p = w.points, t = w.transform
            let points = stride(from: 0, to: p.count / 11 * 11, by: 11).map { i in PKStrokePoint(location: CGPoint(x: p[i], y: p[i + 1]), timeOffset: TimeInterval(p[i + 2]), size: CGSize(width: p[i + 3], height: p[i + 4]), opacity: p[i + 5], force: p[i + 6], azimuth: p[i + 7], altitude: p[i + 8], secondaryScale: p[i + 9], threshold: p[i + 10]) }
            return PKStroke(ink: PKInk(type, color: UIColor(red: w.color[0], green: w.color[1], blue: w.color[2], alpha: w.color[3])), path: PKStrokePath(controlPoints: points, creationDate: Date(timeIntervalSinceReferenceDate: w.made)), transform: CGAffineTransform(a: t[0], b: t[1], c: t[2], d: t[3], tx: t[4], ty: t[5]), mask: w.mask.map(Self.path), randomSeed: w.seed)
        }
    }
    /// A path as numbers: how many points a part has, and those
    private static func numbers(of p: UIBezierPath) -> [CGFloat] {
        var all: [CGFloat] = []
        p.cgPath.applyWithBlock { e in
            let (kind, n): (CGFloat, Int) = switch e.pointee.type { case .moveToPoint: (0, 1); case .addLineToPoint: (1, 1); case .addQuadCurveToPoint: (2, 2); case .addCurveToPoint: (3, 3); default: (4, 0) }
            all.append(kind)
            for i in 0..<n { all += [e.pointee.points[i].x, e.pointee.points[i].y] }
        }
        return all
    }
    private static func path(_ n: [CGFloat]) -> UIBezierPath {
        let p = UIBezierPath()
        var i = 0
        func next() -> CGPoint { defer { i += 2 }; return i + 1 < n.count ? CGPoint(x: n[i], y: n[i + 1]) : .zero }
        while i < n.count {
            let kind = n[i]; i += 1
            switch kind {
            case 0: p.move(to: next())
            case 1: p.addLine(to: next())
            case 2: let c = next(); p.addQuadCurve(to: next(), controlPoint: c)
            case 3: let a = next(), b = next(); p.addCurve(to: next(), controlPoint1: a, controlPoint2: b)
            default: p.close()
            }
        }
        return p
    }
}
extension PKDrawing: Equatable { public static func == (a: Self, b: Self) -> Bool { a.id == b.id && a.strokes.count == b.strokes.count && zip(a.strokes, b.strokes).allSatisfy { $0.ink == $1.ink && $0.transform == $1.transform && $0.path == $1.path && $0.randomSeed == $1.randomSeed && $0.mask?.cgPath == $1.mask?.cgPath } } }
extension PKDrawing: Codable {
    public func encode(to e: any Encoder) throws { var c = e.singleValueContainer(); try c.encode(dataRepresentation()) }
    public init(from d: any Decoder) throws { try self.init(data: d.singleValueContainer().decode(Data.self)) }
}
