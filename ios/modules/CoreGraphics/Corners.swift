// The system's continuous corners, as a path has them (packages/ios/src/paint/corner.kova has those of layers too): a circle whose ends run out into the
// sides. A corner of radius 1 is three curves, from 1.528665 along one side to the same place on the other; where a side is too
// short for that, the bend begins later, at the least where a circle's would.

extension CGMutablePath {
    /// `radii` from the top left clockwise. Those that don't fit are made smaller together.
    public func addSmoothRect(_ r: CGRect, radii: [CGFloat]) {
        guard r.width > 0, r.height > 0 else { return addRect(r) }
        var k: CGFloat = 1
        for (i, side) in [r.width, r.height, r.width, r.height].enumerated() { let both = radii[i] + radii[(i + 1) % 4]; if both > side { k = min(k, side / both) } }
        let all = radii.map { $0 * k }
        let corners: [(at: CGPoint, back: CGPoint, ahead: CGPoint)] = [
            (CGPoint(x: r.minX, y: r.minY), CGPoint(x: 0, y: 1), CGPoint(x: 1, y: 0)), (CGPoint(x: r.maxX, y: r.minY), CGPoint(x: -1, y: 0), CGPoint(x: 0, y: 1)),
            (CGPoint(x: r.maxX, y: r.maxY), CGPoint(x: 0, y: -1), CGPoint(x: -1, y: 0)), (CGPoint(x: r.minX, y: r.maxY), CGPoint(x: 1, y: 0), CGPoint(x: 0, y: -1)),
        ]
        for i in 0..<4 {
            let (corner, back, ahead) = corners[i], radius = all[i]
            func at(_ b: CGFloat, _ a: CGFloat) -> CGPoint { CGPoint(x: corner.x + (back.x * b + ahead.x * a) * radius, y: corner.y + (back.y * b + ahead.y * a) * radius) }
            func reach(_ side: CGFloat, _ other: CGFloat) -> CGFloat { radius > 0 ? min(max(side / (radius + other), 1), 1.528665) : 0 }
            let f = reach(i % 2 == 0 ? r.height : r.width, all[(i + 3) % 4]), g = reach(i % 2 == 0 ? r.width : r.height, all[(i + 1) % 4])
            if i == 0 { move(to: at(f, 0)) } else { addLine(to: at(f, 0)) }
            if radius <= 0 { continue }
            addCurve(to: at(0.631494, 0.0749114), control1: at(0.96 + 0.24305 * (f - 1), 0), control2: at(0.82 + 0.091565 * (f - 1), 0))
            addCurve(to: at(0.0749114, 0.631494), control1: at(0.372824, 0.16906), control2: at(0.16906, 0.372824))
            addCurve(to: at(0, g), control1: at(0, 0.82 + 0.091565 * (g - 1)), control2: at(0, 0.96 + 0.24305 * (g - 1)))
        }
        closeSubpath()
    }
}
