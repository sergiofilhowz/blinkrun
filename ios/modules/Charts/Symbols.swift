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
    /// In the order that a scale gives them out.
    static let all: [Self] = [.circle, .square, .triangle, .diamond, .pentagon, .plus, .cross, .asterisk]
    public func strokeBorder(lineWidth: CGFloat = 1) -> Self { var s = self; s.rim = lineWidth; return s }
    public var perceptualUnitRect: CGRect { CGRect(x: 0, y: 0, width: 1, height: 1) }
    public nonisolated func path(in r: CGRect) -> Path {
        guard let rim else { return outline(r) }
        switch kind {
        case .plus, .cross, .asterisk: return outline(r)
        default: return outline(r.insetBy(dx: rim / 2, dy: rim / 2)).strokedPath(StrokeStyle(lineWidth: rim))
        }
    }
    private nonisolated func corners(_ n: Int, _ r: CGRect, _ mid: CGPoint, _ far: CGFloat) -> Path {
        var p = Path()
        for i in 0..<n { let a = CGFloat(i) / CGFloat(n) * 2 * .pi - .pi / 2, q = CGPoint(x: mid.x + cos(a) * far, y: mid.y + sin(a) * far); if i == 0 { p.move(to: q) } else { p.addLine(to: q) } }
        p.closeSubpath()
        return p
    }
    private nonisolated func outline(_ r: CGRect) -> Path {
        let mid = CGPoint(x: r.midX, y: r.midY), half = min(r.width, r.height) / 2
        /// Bars through the middle, each at an angle.
        func bars(_ angles: [CGFloat], _ thick: CGFloat) -> Path {
            var p = Path()
            for a in angles { let d = CGPoint(x: cos(a) * half, y: sin(a) * half); p.move(to: CGPoint(x: mid.x - d.x, y: mid.y - d.y)); p.addLine(to: CGPoint(x: mid.x + d.x, y: mid.y + d.y)) }
            return p.strokedPath(StrokeStyle(lineWidth: thick))
        }
        switch kind {
        case .circle: return Path(ellipseIn: r)
        case .square: return Path(r)
        case .triangle: return corners(3, r, mid, half)
        case .diamond: return corners(4, r, mid, half)
        case .pentagon: return corners(5, r, mid, half)
        case .plus: return bars([0, .pi / 2], rim ?? half / 2)
        case .cross: return bars([.pi / 4, .pi * 3 / 4], rim ?? half / 2)
        case .asterisk: return bars([.pi / 2, .pi / 6, .pi * 5 / 6], rim ?? half / 2)
        }
    }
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
extension Circle: ChartSymbolShape { public var perceptualUnitRect: CGRect { CGRect(x: 0, y: 0, width: 1, height: 1) } }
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
/// A sign of whatever kind a scale has for a value.
public struct _AnySymbol: ChartSymbolShape {
    let own: any ChartSymbolShape
    nonisolated init(_ s: any ChartSymbolShape) { own = s }
    public var perceptualUnitRect: CGRect { own.perceptualUnitRect }
    public nonisolated func path(in r: CGRect) -> Path { own.path(in: r) }
}
