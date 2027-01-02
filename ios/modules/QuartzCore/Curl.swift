import CoreGraphics

/// A page that rolls up around a thick cylinder, from its lower right corner to the upper left. All numbers were measured on a page of
/// 170 by 220 points at ten moments; that the cylinder and its way grow with the page is a guess.
struct PageCurl {
    private let page: CGRect, angle: CGFloat, radius: CGFloat, line: CGFloat, all: CGFloat, normal: CGVector, gone: CGFloat
    /// `part`: 0 as it lies there, 1 when it is away.
    init(_ page: CGRect, _ part: CGFloat) {
        all = (page.width * page.width + page.height * page.height).squareRoot()
        (self.page, radius) = (page, 0.568 * all)
        // The roll begins at half a right angle, and gets flatter.
        angle = 0.785 - 0.887 * part + 0.354 * part * part
        normal = CGVector(dx: sin(angle), dy: cos(angle))
        // How far from the upper left corner it touches the ground
        line = all * (0.928 - 1.51 * part)
        gone = max(0, min(1, (part - 0.85) / 0.15))
    }
    /// How far past that line it is, along the page.
    private func past(_ p: CGPoint) -> CGFloat { (p.x - page.minX) * normal.dx + (p.y - page.minY) * normal.dy - line }
    /// How far from the line that is now, and how high.
    private func lies(_ s: CGFloat) -> (far: CGFloat, high: CGFloat) { s <= 0 ? (s, 0) : (radius * sin(s / radius), radius * (1 - cos(s / radius))) }
    /// The page from one place on it to another one, which is as good as flat.
    private struct Strip { let from: CGFloat, to: CGFloat, shape: CGPath, place: CGAffineTransform, high: CGFloat }
    private func strip(_ a: CGFloat, _ b: CGFloat) -> Strip? {
        var all = [CGPoint(x: page.minX, y: page.minY), CGPoint(x: page.maxX, y: page.minY), CGPoint(x: page.maxX, y: page.maxY), CGPoint(x: page.minX, y: page.maxY)]
        // It lies a little over the one before it, so that nothing is seen between them.
        for (edge, way) in [(a - 0.5, CGFloat(1)), (b, -1)] {
            var left: [CGPoint] = []
            for (i, p) in all.enumerated() {
                let q = all[(i + 1) % all.count], u = (past(p) - edge) * way, v = (past(q) - edge) * way
                if u >= 0 { left.append(p) }
                if (u > 0 && v < 0) || (u < 0 && v > 0) { let k = u / (u - v); left.append(CGPoint(x: p.x + (q.x - p.x) * k, y: p.y + (q.y - p.y) * k)) }
            }
            all = left
        }
        guard all.count > 2 else { return nil }
        let shape = CGMutablePath()
        shape.addLines(between: all)
        shape.closeSubpath()
        let (u, v) = (lies(a), lies(b)), m = (v.far - u.far) / (b - a), high = (u.high + v.high) / 2, (x, y) = (normal.dx, normal.dy)
        // Each point goes along the normal, by as much as it is bent there; and what is nearer is a little larger.
        let k = u.far - m * a, o = k - (m - 1) * line - (m - 1) * (page.minX * x + page.minY * y)
        let bent = CGAffineTransform(a: 1 + (m - 1) * x * x, b: (m - 1) * x * y, c: (m - 1) * x * y, d: 1 + (m - 1) * y * y, tx: o * x, ty: o * y)
        let near = 1 / (1 - high / (32 * self.all))
        return Strip(from: a, to: b, shape: shape, place: bent.concatenating(CGAffineTransform(a: near, b: 0, c: 0, d: near, tx: page.midX * (1 - near), ty: page.midY * (1 - near))), high: high)
    }
    /// What the light makes of the back, which is paper that what is on the front shines through, by how far it is bent.
    private static let paper: [(CGFloat, [CGFloat])] = [(1.57, [82, 88, 104]), (1.71, [105, 109, 123]), (1.79, [134, 137, 147]), (1.88, [158, 159, 167]), (1.96, [170, 171, 178]), (2.04, [171, 172, 180]), (2.12, [181, 184, 190]), (2.21, [198, 202, 205]), (2.29, [205, 212, 213]), (2.7, [225, 230, 232])]
    private static func paper(_ bent: CGFloat) -> CGColor {
        let i = max(1, paper.firstIndex { $0.0 >= bent } ?? paper.count - 1), (a, b) = (paper[i - 1], paper[i]), k = max(0, min(1, (bent - a.0) / (b.0 - a.0)))
        return CGColor(red: (a.1[0] + (b.1[0] - a.1[0]) * k) / 255, green: (a.1[1] + (b.1[1] - a.1[1]) * k) / 255, blue: (a.1[2] + (b.1[2] - a.1[2]) * k) / 255, alpha: 0.925)
    }
    /// The shadows of these strips on what is below: each part as far from it and as blurred as it is high. Where they meet, the darkest counts.
    private func shade(_ strips: [Strip], _ list: DisplayList) {
        guard let top = strips.map(\.high).max(), top > 1 else { return }
        let room = page.insetBy(dx: -all, dy: -all)
        // How dark it is, in red, becomes how much black there is.
        list.layer(filters: [.colors([CGFloat](repeating: 0, count: 15) + [1, 0, 0, 0, 0])])
        list.fill(.rect(room), .color(.black))
        for j in 0..<6 {
            let least = top * CGFloat(j) / 6, part = strips.filter { $0.high >= max(1, least) }, h = least + top / 12, wide = 1 + 0.16 * h / page.width
            guard !part.isEmpty else { continue }
            let shape = CGMutablePath()
            for s in part { shape.addPath(s.shape, transform: s.place) }
            list.layer(blend: .lighten, filters: [.blur(1 + 0.08 * h)])
            list.transform(CGAffineTransform(a: wide, b: 0, c: 0, d: 1, tx: page.midX * (1 - wide) + 0.1 * h, ty: 0.33 * h))
            list.fill(.path(shape), .color(CGColor(red: 0.5 - 0.25 * min(1, h / (0.3 * all)), green: 0, blue: 0, alpha: 1)))
            list.restore()
        }
        list.restore()
    }
    /// The one of its back on its front and on all else around it.
    private func around(_ strips: [Strip], _ list: DisplayList) {
        let shape = CGMutablePath()
        for s in strips { shape.addPath(s.shape, transform: s.place) }
        guard let last = strips.last else { return }
        // The more there is of it, the further it goes.
        let much = min(1, (last.to / radius - .pi / 2) / 0.6)
        list.layer(filters: [.blur(0.045 * all * much)])
        list.fill(.path(shape), .color(CGColor(gray: 0, alpha: 0.95)))
        list.stroke(.path(shape), .color(CGColor(gray: 0, alpha: 0.95)), ListLine(0.02 * all * much))
        list.restore()
    }
    func write(_ sheet: DisplayList, over below: () -> Void, into list: DisplayList, scale: CGFloat) {
        below()
        guard gone < 1 else { return }
        let most = [CGPoint(x: page.maxX, y: page.maxY), CGPoint(x: page.maxX, y: page.minY), CGPoint(x: page.minX, y: page.maxY)].map(past).max()!, least = past(CGPoint(x: page.minX, y: page.minY))
        var edges = [least - 1]
        if least < 0 { edges.append(0) }
        while edges.last! < most { edges.append(edges.last! + 0.08 * radius) }
        let strips = zip(edges, edges.dropFirst()).compactMap { strip($0, $1) }, side = radius * .pi / 2
        let (front, back) = (strips.filter { $0.from + $0.to < 2 * side }, strips.filter { $0.from + $0.to >= 2 * side })
        let px = DisplayList(), (w, h) = (max(1, Int((page.width * scale).rounded())), max(1, Int((page.height * scale).rounded())))
        px.transform(CGAffineTransform(a: CGFloat(w) / page.width, b: 0, c: 0, d: CGFloat(h) / page.height, tx: -page.minX * CGFloat(w) / page.width, ty: -page.minY * CGFloat(h) / page.height))
        px.append(sheet)
        let picture = px.image(width: w, height: h, scale: 1)
        // As it goes, its front is seen through its back.
        for (part, isBack) in [(front, false), (back, true)] {
            if gone > 0 { list.layer(opacity: 1 - gone) }
            if isBack { around(part, list) } else { shade(part, list) }
            for s in part { lay(s, picture, list, back: isBack) }
            if gone > 0 { list.restore() }
        }
    }
    private func lay(_ s: Strip, _ picture: CGImage, _ list: DisplayList, back: Bool) {
        list.save()
        list.transform(s.place)
        list.clip(.path(s.shape))
        list.image(picture, to: page)
        if back {
            func at(_ s: CGFloat) -> CGPoint { CGPoint(x: page.minX + normal.dx * (line + s), y: page.minY + normal.dy * (line + s)) }
            list.fill(.path(s.shape), .linear([(Self.paper(s.from / radius), 0), (Self.paper(s.to / radius), 1)], at(s.from), at(s.to)))
        }
        list.restore()
    }
}
