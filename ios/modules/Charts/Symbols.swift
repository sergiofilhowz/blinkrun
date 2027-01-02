import SwiftUI

// The signs that stand for points.

public protocol ChartSymbolShape: Shape {
    /// The part of a room of 1 by 1 that the sign's own weight is in: signs of the same size look as large as each other.
    var perceptualUnitRect: CGRect { get }
}
public struct BasicChartSymbolShape: ChartSymbolShape, Hashable, Sendable {
    enum Kind: Int, Hashable, Sendable { case circle, square, triangle, diamond, pentagon, plus, cross, asterisk }
    let kind: Kind
    /// Only its rim, so thick.
    var rim: CGFloat?
    public static let circle = Self(kind: .circle), square = Self(kind: .square), triangle = Self(kind: .triangle), diamond = Self(kind: .diamond), pentagon = Self(kind: .pentagon), plus = Self(kind: .plus), cross = Self(kind: .cross), asterisk = Self(kind: .asterisk)
    public func strokeBorder(lineWidth: CGFloat = 1) -> Self { var s = self; s.rim = lineWidth; return s }
    public var perceptualUnitRect: CGRect { .asCircle }
    public nonisolated func path(in r: CGRect) -> Path {
        let side = min(r.width, r.height)
        var p = Path()
        func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.midX + x * side, y: r.midY + y * side) }
        /// From one corner to the next, each so round; a round corner goes by the centre of its arc.
        func round(_ all: [(x: CGFloat, y: CGFloat)], _ far: CGFloat) {
            for i in all.indices {
                let c = all[i], a = all[(i + all.count - 1) % all.count], b = all[(i + 1) % all.count]
                let before = Self.beside(a, c, far), after = Self.beside(c, b, far), turn = abs(atan2(before.x * after.y - before.y * after.x, before.x * after.x + before.y * after.y))
                let pull = Self.pull(turn) * far, to = at(c.x + before.x * far, c.y + before.y * far), sense: CGFloat = before.x * after.y - before.y * after.x > 0 ? 1 : -1
                if i == 0 { p.move(to: to) } else { p.addLine(to: to) }
                p.addCurve(to: at(c.x + after.x * far, c.y + after.y * far), control1: at(c.x + before.x * far - before.y * pull * sense, c.y + before.y * far + before.x * pull * sense), control2: at(c.x + after.x * far + after.y * pull * sense, c.y + after.y * far - after.x * pull * sense))
            }
            p.closeSubpath()
        }
        /// Arms from the middle, the first at an angle, each so long and half so wide.
        func arms(_ n: Int, _ first: CGFloat, _ long: CGFloat, _ wide: CGFloat, _ far: CGFloat) {
            let step = 2 * CGFloat.pi / CGFloat(n), pull = Self.pull(.pi / 2) * far
            for i in 0..<n {
                let a = first + CGFloat(i) * step, x = cos(a), y = sin(a)
                func on(_ along: CGFloat, _ beside: CGFloat) -> CGPoint { at(x * along + y * beside, y * along - x * beside) }
                let notch = on(wide / tan(step / 2), wide)
                if i == 0 { p.move(to: notch) } else { p.addLine(to: notch) }
                p.addLine(to: on(long - far, wide))
                p.addCurve(to: on(long, wide - far), control1: on(long - far + pull, wide), control2: on(long, wide - far + pull))
                p.addLine(to: on(long, far - wide))
                p.addCurve(to: on(long - far, -wide), control1: on(long, far - wide - pull), control2: on(long - far + pull, -wide))
            }
            p.closeSubpath()
        }
        let soft: CGFloat = 0.12431
        var all: [(x: CGFloat, y: CGFloat)] = []
        switch kind {
        case .circle:
            guard let rim, rim * 2 < side else { return Path(ellipseIn: CGRect(x: r.midX - side / 2, y: r.midY - side / 2, width: side, height: side)) }
            for (k, sense) in [(side / 2, CGFloat(1)), (side / 2 - rim, -1)] {
                p.move(to: CGPoint(x: r.midX, y: r.midY + k))
                for i in 0..<4 { let a = CGFloat.pi / 2 * (1 + CGFloat(i) * sense), b = a + CGFloat.pi / 2 * sense, c = k * 0.5522847498 * sense; p.addCurve(to: CGPoint(x: r.midX + cos(b) * k, y: r.midY + sin(b) * k), control1: CGPoint(x: r.midX + cos(a) * k - sin(a) * c, y: r.midY + sin(a) * k + cos(a) * c), control2: CGPoint(x: r.midX + cos(b) * k + sin(b) * c, y: r.midY + sin(b) * k - cos(b) * c)) }
                p.closeSubpath()
            }
            return p
        case .plus: arms(4, .pi / 2, 0.569013, 0.187155, soft); return p
        case .cross: arms(4, .pi * 3 / 4, 0.582998, 0.187155, soft); return p
        case .asterisk: arms(6, .pi / 2, 0.582998, 0.14848, 0.09116); return p
        case .square: all = [(-0.333013, 0.333013), (-0.333013, -0.333013), (0.333013, -0.333013), (0.333013, 0.333013)]
        case .triangle: all = [(-0.4213217, 0.3647799), (0, -0.3649707), (0.4213217, 0.3647799)]
        case .diamond: all = [(-0.425525, 0), (0, -0.425525), (0.425525, 0), (0, 0.425525)]
        case .pentagon: all = (0..<5).map { let a = CGFloat($0) * 2 * .pi / 5 + .pi * 0.7; return (cos(a) * 0.439754, sin(a) * 0.439754 + 0.041989) }
        }
        round(all, soft)
        // The rim's inner side goes the other way round.
        if let rim, rim / side < soft { round(all.reversed(), soft - rim / side) }
        return p
    }
    /// To the side of a way from one corner to the next that is outside, going round by the left.
    private nonisolated static func beside(_ a: (x: CGFloat, y: CGFloat), _ b: (x: CGFloat, y: CGFloat), _ far: CGFloat) -> (x: CGFloat, y: CGFloat) {
        let x = b.x - a.x, y = b.y - a.y, n = (x * x + y * y).squareRoot(), out: CGFloat = a.x * b.y - a.y * b.x > 0 ? 1 : -1
        return (y / n * out, -x / n * out)
    }
    /// How far the handles of an arc reach, by its radius.
    private nonisolated static func pull(_ turn: CGFloat) -> CGFloat { 4 / 3 * tan(turn / 4) * (1 - 1.5e-4 * turn * turn * turn * turn) }
}
extension ChartSymbolShape where Self == BasicChartSymbolShape {
    public static var circle: Self { .init(kind: .circle) }
    public static var square: Self { .init(kind: .square) }
    public static var triangle: Self { .init(kind: .triangle) }
    public static var diamond: Self { .init(kind: .diamond) }
    public static var pentagon: Self { .init(kind: .pentagon) }
    public static var plus: Self { .init(kind: .plus) }
    public static var cross: Self { .init(kind: .cross) }
    public static var asterisk: Self { .init(kind: .asterisk) }
}
extension CGRect {
    /// What a circle needs so that its area is 1.
    static let asCircle: CGRect = { let side = 2 / CGFloat.pi.squareRoot(); return CGRect(x: 0.5 - side / 2, y: 0.5 - side / 2, width: side, height: side) }()
}
extension Circle: ChartSymbolShape { public var perceptualUnitRect: CGRect { .asCircle } }
extension ChartSymbolShape where Self: InsettableShape {
    /// `.symbol(Circle().strokeBorder(lineWidth: 2))`: only its rim
    public nonisolated func strokeBorder(lineWidth: CGFloat = 1) -> some ChartSymbolShape { _RimSymbol(own: self, rim: StrokeStyle(lineWidth: lineWidth)) }
    public nonisolated func strokeBorder(style: StrokeStyle) -> some ChartSymbolShape { _RimSymbol(own: self, rim: style) }
}
public struct _RimSymbol<S: ChartSymbolShape & InsettableShape>: ChartSymbolShape {
    let own: S, rim: StrokeStyle
    public var perceptualUnitRect: CGRect { own.perceptualUnitRect }
    public nonisolated func path(in r: CGRect) -> Path { own.inset(by: rim.lineWidth / 2).path(in: r).strokedPath(rim) }
}
/// What stands for a point: a form that is filled, or any view.
enum Sign { case shape(any ChartSymbolShape), view(AnyView) }
/// A sign of whatever kind.
public struct AnyChartSymbolShape: ChartSymbolShape {
    let own: any ChartSymbolShape
    public nonisolated init(_ s: any ChartSymbolShape) { own = s }
    public var perceptualUnitRect: CGRect { own.perceptualUnitRect }
    public nonisolated func path(in r: CGRect) -> Path { own.path(in: r) }
}
