// The system's continuous corners, as a path has them (packages/ios/src/paint/corner.kova has those of layers too): a circle whose ends run out into the
// sides. A corner of radius 1 is three curves, from 1.528665 along one side to the same place on the other; where a side is too
// short for that, the bend begins later, at the least where a circle's would. The system keeps these numbers in single precision, which its words for a
// path show in the last place.

private let runOut = CGFloat(1.528665 as Float), far = CGFloat(0.631494 as Float), near = CGFloat(0.0749114 as Float), long = CGFloat(0.372824 as Float), short = CGFloat(0.16906 as Float)

extension CGMutablePath {
    /// `radii` from the top left clockwise. Those that don't fit are made smaller together. Dashes show where it begins: after the first corner as UIKit has it, and in the middle of the right side as Core Graphics and SwiftUI do.
    public func addSmoothRect(_ r: CGRect, radii: [CGFloat], middle: Bool = false) {
        guard r.width > 0, r.height > 0 else { return addRect(r) }
        var k: CGFloat = 1
        for (i, side) in [r.width, r.height, r.width, r.height].enumerated() { let both = radii[i] + radii[(i + 1) % 4]; if both > side { k = min(k, side / both) } }
        let all = radii.map { $0 * k }
        let corners: [(at: CGPoint, back: CGPoint, ahead: CGPoint)] = [
            (CGPoint(x: r.minX, y: r.minY), CGPoint(x: 0, y: 1), CGPoint(x: 1, y: 0)), (CGPoint(x: r.maxX, y: r.minY), CGPoint(x: -1, y: 0), CGPoint(x: 0, y: 1)),
            (CGPoint(x: r.maxX, y: r.maxY), CGPoint(x: 0, y: -1), CGPoint(x: -1, y: 0)), (CGPoint(x: r.minX, y: r.maxY), CGPoint(x: 1, y: 0), CGPoint(x: 0, y: -1)),
        ]
        func at(_ i: Int, _ b: CGFloat, _ a: CGFloat) -> CGPoint { let c = corners[i]; return CGPoint(x: c.at.x + (c.back.x * b + c.ahead.x * a) * all[i], y: c.at.y + (c.back.y * b + c.ahead.y * a) * all[i]) }
        func reach(_ i: Int, _ side: CGFloat, _ other: Int) -> CGFloat { all[i] > 0 ? min(max(side / (all[i] + all[other % 4]), 1), runOut) : 0 }
        func ahead(_ i: Int) -> CGFloat { reach(i, i % 2 == 0 ? r.width : r.height, i + 1) }
        move(to: middle ? CGPoint(x: r.maxX, y: (r.minY + all[1] + r.maxY - all[2]) / 2) : at(0, 0, ahead(0)))
        for i in middle ? [2, 3, 0, 1] : [1, 2, 3, 0] {
            let f = reach(i, i % 2 == 0 ? r.height : r.width, i + 3), g = ahead(i)
            addLine(to: at(i, f, 0))
            if all[i] <= 0 { continue }
            addCurve(to: at(i, far, near), control1: at(i, 0.96 + 0.243046 * (f - 1), 0), control2: at(i, 0.82 + 0.091565 * (f - 1), 0))
            addCurve(to: at(i, near, far), control1: at(i, long, short), control2: at(i, short, long))
            addCurve(to: at(i, 0, g), control1: at(i, 0, 0.82 + 0.091565 * (g - 1)), control2: at(i, 0, 0.96 + 0.243046 * (g - 1)))
        }
        closeSubpath()
    }
}
