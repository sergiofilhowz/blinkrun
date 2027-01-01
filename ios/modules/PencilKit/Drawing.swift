@_exported import Foundation
@_exported import UIKit

// What is drawn: strokes of ink along curves. Everything here is a value that an app can make, change, save and turn into a picture by itself.

public let PKAppleDrawingTypeIdentifier = "com.apple.drawing" as CFString
@_foreign public enum PKContentVersion: Int, Sendable { case version1 = 1, version2, version3, version4; public static var latest: Self { .version4 } }
public struct PKInk: Equatable, @unchecked Sendable {
    public enum InkType: String, CaseIterable, Sendable {
        case pen = "com.apple.ink.pen", pencil = "com.apple.ink.pencil", marker = "com.apple.ink.marker", monoline = "com.apple.ink.monoline", fountainPen = "com.apple.ink.fountainpen", watercolor = "com.apple.ink.watercolor", crayon = "com.apple.ink.crayon", reed = "com.apple.ink.reed"
        public var defaultWidth: CGFloat { switch self { case .pen: 4.0; case .pencil: 4.0; case .marker: 21; case .monoline: 4; case .fountainPen: 5; case .watercolor: 21; case .crayon: 14; case .reed: 5 } }
        public var validWidthRange: ClosedRange<CGFloat> { switch self { case .pen: 0.875...25.66; case .pencil: 2.4...16; case .marker: 2...80; case .monoline: 0.5...20; case .fountainPen: 1.5...25; case .watercolor: 10...65; case .crayon: 10...45; case .reed: 1...25 } }
        public var requiredContentVersion: PKContentVersion { switch self { case .pen, .pencil, .marker: .version1; case .reed: .version4; default: .version2 } }
        /// How much of what is below it covers
        var covers: CGFloat { switch self { case .pencil: 0.85; case .marker: 0.5; case .watercolor: 0.35; case .crayon: 0.9; default: 1 } }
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
    private func held(_ t: CGFloat) -> CGFloat { Swift.min(Swift.max(0, t), CGFloat(Swift.max(0, count - 1))) }
    public func interpolatedLocation(at t: CGFloat) -> CGPoint { let t = held(t); return CGPoint(x: mix(t) { $0.location.x }, y: mix(t) { $0.location.y }) }
    public func interpolatedPoint(at t: CGFloat) -> PKStrokePoint {
        let t = held(t)
        return PKStrokePoint(location: interpolatedLocation(at: t), timeOffset: TimeInterval(mix(t) { CGFloat($0.timeOffset) }), size: CGSize(width: mix(t) { $0.size.width }, height: mix(t) { $0.size.height }), opacity: mix(t) { $0.opacity }, force: mix(t) { $0.force }, azimuth: mix(t) { $0.azimuth }, altitude: mix(t) { $0.altitude }, secondaryScale: mix(t) { $0.secondaryScale }, threshold: mix(t) { $0.threshold })
    }
    public func parametricValue(_ t: CGFloat, offsetBy s: InterpolatedSlice.Stride) -> CGFloat {
        switch s.own {
        case .step(let d): return held(t + d)
        case .distance(let d): return walk(t, CGFloat(d)) { a, b in hypot(b.location.x - a.location.x, b.location.y - a.location.y) }
        case .time(let d): return walk(t, CGFloat(d)) { a, b in CGFloat(b.timeOffset - a.timeOffset) }
        }
    }
    /// Goes on by small steps until as much has gathered as was asked, and back to where it was exact.
    private func walk(_ from: CGFloat, _ much: CGFloat, _ between: (PKStrokePoint, PKStrokePoint) -> CGFloat) -> CGFloat {
        let way: CGFloat = much < 0 ? -1 : 1, step = way / 32
        var at = held(from), left = abs(much), last = interpolatedPoint(at: at)
        while left > 0 {
            let next = held(at + step)
            if next == at { return at }
            let p = interpolatedPoint(at: next), d = abs(between(last, p))
            if d >= left { return d == 0 ? next : at + (next - at) * left / d }
            (left, at, last) = (left - d, next, p)
        }
        return at
    }
    public func interpolatedPoints(in r: ClosedRange<CGFloat>? = nil, by s: InterpolatedSlice.Stride) -> InterpolatedSlice { InterpolatedSlice(path: self, range: r ?? 0...CGFloat(Swift.max(0, count - 1)), stride: s) }
    public struct InterpolatedSlice: Sequence, IteratorProtocol, @unchecked Sendable {
        public struct Stride: Sendable {
            enum Own: Sendable { case step(CGFloat), distance(CGFloat), time(TimeInterval) }
            let own: Own
            public static func parametricStep(_ s: CGFloat) -> Self { Self(own: .step(s)) }
            public static func distance(_ d: CGFloat) -> Self { Self(own: .distance(d)) }
            public static func time(_ t: TimeInterval) -> Self { Self(own: .time(t)) }
        }
        let path: PKStrokePath, range: ClosedRange<CGFloat>, stride: Stride
        private var at: CGFloat?, over = false
        init(path: PKStrokePath, range: ClosedRange<CGFloat>, stride: Stride) { (self.path, self.range, self.stride) = (path, range, stride); over = path.isEmpty }
        /// The last one is there too, however near it is to the one before.
        public mutating func next() -> PKStrokePoint? {
            if over { return nil }
            guard let was = at else { at = range.lowerBound; over = range.lowerBound == range.upperBound; return path.interpolatedPoint(at: range.lowerBound) }
            let t = Swift.min(path.parametricValue(was, offsetBy: stride), range.upperBound)
            if t >= range.upperBound || t <= was { over = true; return path.interpolatedPoint(at: range.upperBound) }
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
    /// The curve as it is drawn: a dot for every two thirds of a point
    var dots: [PKStrokePoint] { Array(path.interpolatedPoints(by: .distance(max(0.5, (path.first?.size.width ?? 1) / 6)))) }
    public var renderBounds: CGRect {
        var all = CGRect.null
        for p in dots { all = all.union(CGRect(x: p.location.x - p.size.width / 2, y: p.location.y - p.size.height / 2, width: p.size.width, height: p.size.height)) }
        if let mask, !all.isNull { all = all.intersection(mask.bounds) }
        return all.isNull ? all : all.applying(transform)
    }
    /// Which parts of the curve are seen through the mask
    public var maskedPathRanges: [ClosedRange<CGFloat>] {
        guard !path.isEmpty else { return [] }
        let end = CGFloat(path.count - 1)
        guard let mask else { return [0...end] }
        var all: [ClosedRange<CGFloat>] = [], from: CGFloat?, t: CGFloat = 0
        while true {
            let seen = mask.contains(path.interpolatedLocation(at: t))
            if seen, from == nil { from = t }
            if let f = from, !seen || t == end { all.append(f...(seen ? t : max(f, t - 0.05))); from = nil }
            if t == end { return all }
            t = min(end, t + 0.05)
        }
    }
    func draw(in c: CGContext, dark: Bool) {
        let all = dots
        guard let first = all.first else { return }
        c.saveGState()
        c.concatenate(transform)
        if let mask { c.addPath(mask.cgPath); c.clip() }
        // Where it crosses itself it gets no darker.
        c.setAlpha(ink.inkType.covers * ink.color.cgColor.alpha)
        c.beginTransparencyLayer(auxiliaryInfo: nil)
        let color = (dark ? PKInkingTool.convertColor(ink.color, from: .light, to: .dark) : ink.color).withAlphaComponent(1).cgColor
        c.setFillColor(color); c.setStrokeColor(color); c.setLineCap(.round); c.setLineJoin(.round)
        if all.allSatisfy({ abs($0.size.width - first.size.width) < 0.01 && $0.opacity == first.opacity }), all.count > 1 {
            c.setAlpha(first.opacity); c.setLineWidth(first.size.width); c.move(to: first.location)
            for p in all.dropFirst() { c.addLine(to: p.location) }
            c.strokePath()
        } else {
            var last: PKStrokePoint?
            for p in all {
                c.setAlpha(p.opacity)
                if let last { c.setLineWidth((last.size.width + p.size.width) / 2); c.move(to: last.location); c.addLine(to: p.location); c.strokePath() }
                else { c.fillEllipse(in: CGRect(x: p.location.x - p.size.width / 2, y: p.location.y - p.size.height / 2, width: p.size.width, height: p.size.height)) }
                last = p
            }
        }
        c.endTransparencyLayer()
        c.restoreGState()
    }
}

public struct PKDrawing: @unchecked Sendable {
    public var strokes: [PKStroke]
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
    private static let mark = Data("blinkrun drawing 1\n".utf8)
    private struct Written: Codable { var ink: String, color: [CGFloat], transform: [CGFloat], seed: UInt32, made: Double, points: [CGFloat], mask: [CGFloat]? }
    public func dataRepresentation() -> Data {
        let all = strokes.map { s -> Written in
            var (r, g, b, a): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
            _ = s.ink.color.getRed(&r, green: &g, blue: &b, alpha: &a)
            let t = s.transform
            return Written(ink: s.ink.inkType.rawValue, color: [r, g, b, a], transform: [t.a, t.b, t.c, t.d, t.tx, t.ty], seed: s.randomSeed, made: s.path.creationDate.timeIntervalSinceReferenceDate, points: s.path.flatMap { [$0.location.x, $0.location.y, CGFloat($0.timeOffset), $0.size.width, $0.size.height, $0.opacity, $0.force, $0.azimuth, $0.altitude, $0.secondaryScale, $0.threshold] }, mask: s.mask.map { Self.numbers(of: $0) })
        }
        let coder = PropertyListEncoder(); coder.outputFormat = .binary
        return Self.mark + ((try? coder.encode(all)) ?? Data())
    }
    public init(data: Data) throws {
        if data.starts(with: [0x77, 0x72, 0x64, 0xF0]) { unready("a drawing that Apple's PencilKit wrote down") }
        guard data.starts(with: Self.mark), let all = try? PropertyListDecoder().decode([Written].self, from: data.dropFirst(Self.mark.count)) else { throw NSError(domain: "PKErrorDomain", code: 1, userInfo: [NSLocalizedDescriptionKey: "The drawing data isn’t valid."]) }
        strokes = all.compactMap { w in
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
extension PKDrawing: Equatable { public static func == (a: Self, b: Self) -> Bool { a.strokes.count == b.strokes.count && zip(a.strokes, b.strokes).allSatisfy { $0.ink == $1.ink && $0.transform == $1.transform && $0.path == $1.path && $0.randomSeed == $1.randomSeed && $0.mask?.cgPath == $1.mask?.cgPath } } }
extension PKDrawing: Codable {
    public func encode(to e: any Encoder) throws { var c = e.singleValueContainer(); try c.encode(dataRepresentation()) }
    public init(from d: any Decoder) throws { try self.init(data: d.singleValueContainer().decode(Data.self)) }
}
