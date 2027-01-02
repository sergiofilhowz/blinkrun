@_spi(Modules) import CoreGraphics

/// The colours of a symbol.
@_spi(Modules) public enum SymbolDye {
    /// One for all of it, one that is weaker for what stands behind, one for each rank, or its own colours and this for the rest
    case one(Ink), tiers(Ink), each([(Ink, CGFloat)]), own(Ink)
    var mode: SymbolTemplate.Mode { switch self { case .one: .monochrome; case .tiers, .each: .hierarchical; case .own: .multicolor } }
}

extension Symbol {
    /// Draws it into a room that has its size, or stretched into another.
    @_spi(Modules) @MainActor public func write(into list: DisplayList, in r: CGRect, look: Look, _ ink: Ink, opacity: CGFloat = 1, blend: CGBlendMode = .normal, turned: Bool = false) { write(into: list, in: r, look: look, .one(ink), opacity: opacity, blend: blend, turned: turned) }
    @_spi(Modules) @MainActor public func write(into list: DisplayList, in r: CGRect, look: Look, _ dye: SymbolDye, value: CGFloat? = nil, draws: Bool? = nil, opacity: CGFloat = 1, blend: CGBlendMode = .normal, turned: Bool = false, moving: SymbolMoving? = nil, soft: Bool = false) {
        guard r.width > 0, r.height > 0 else { return }
        let size = even(r.size, look)
        var dye = dye, all = own.map { $0.pieces(size: size, look: look, mode: dye.mode, turned: turned) } ?? pieces(size: size, look: look)
        if turned, turns { all = turnedBack(all) }
        // One that has no colours of its own is as one of one colour.
        let hues = own == nil && facts.colours.contains { $0 != UInt8(ascii: "-") && $0 != UInt8(ascii: ".") } ? facts.colours : []
        if case .own(let i) = dye {
            // Where nothing of ours stands for a sign in something full, all is of the colour of that.
            let all0 = hues.count == 4 && hues[1] == UInt8(ascii: ".") && hues[2] != UInt8(ascii: ".") && !all.contains { $0.rank == 2 }
            if hues.isEmpty, !all.contains(where: { $0.colour != 0 || $0.dye != nil }) { dye = .one(i) } else if !hues.isEmpty {
                for i in all.indices where all[i].colour == 0 { all[i].colour = hues[all[i].cut == .sign ? 3 : all0 ? 2 : min(2, all[i].rank)]; if all[i].cut == .sign, all[i].colour != UInt8(ascii: ".") { all[i].cut = .no; all[i].rank = 3 } }
            }
        }
        // What a value does is known of each of the system's; a part may have steps that the whole has not. A line is drawn only for who asks for that.
        let moves = moving?.isEmpty == false
        let line = own == nil && value != nil && draws == true && facts.draws
        if own == nil, value != nil || moves, !facts.lights || line { for i in all.indices { all[i].from = nil } }
        if line { all = Self.drawn(all, value!) }
        if let moving, moves { guard let m = Self.moved(all, size, look.size, moving, name, turned: turned && turns) else { return }; all = m }
        list.save()
        if turned, turns { list.mirror(in: r) }
        list.transform(CGAffineTransform(a: 1, b: 0, c: 0, d: r.height / size.height, tx: r.minX, ty: r.minY))
        paint(all, CGRect(origin: .zero, size: size), dye, value, opacity, blend, soft, into: list)
        list.restore()
    }
    /// The ring around it is faint but for the part that a value has drawn, from the top on; what stands in a thermometer, from the bulb on; and of others the longest line, from where it begins.
    private static func drawn(_ all: [SymbolPiece], _ value: CGFloat) -> [SymbolPiece] {
        let lines = all.indices.filter { all[$0].cut == .no && !all[$0].filled && all[$0].line > 0 }
        func box(_ i: Int) -> CGRect { all[i].path.boundingBoxOfPath }
        func longest(_ some: [Int]) -> Int? { some.max { box($0).width + box($0).height < box($1).width + box($1).height } }
        let ring = longest(lines.filter { all[$0].path.isRound })
        // The quicksilver stands in something round.
        func bulb(_ i: Int) -> Int? { let b = box(i); return b.width > 0 || b.height == 0 ? nil : all.indices.first { k in let c = box(k); return all[k].filled && all[k].path.isClosed && all[k].cut == .no && hypot(c.midX - b.midX, c.midY - b.maxY) < all[i].line } }
        var column = lines.first { bulb($0) != nil }
        // A scale around it that goes much farther is what shows the value.
        if let c = column, let l = longest(lines.filter { !all[$0].path.isClosed }), box(l).width + box(l).height > 4 * box(c).height { column = nil }
        guard let i = ring ?? column ?? longest(lines) else { return all }
        var out = all
        let b = box(i), v = max(0, min(1, value)), p = CGMutablePath()
        out[i].share *= faint
        guard v > 0 else { if column == i, let k = bulb(i) { out[k].share *= faint }; return out }
        if ring == i { p.addArc(center: CGPoint(x: b.midX, y: b.midY), radius: b.width / 2, startAngle: -.pi / 2, endAngle: -.pi / 2 + 2 * .pi * v, clockwise: false) } else if column == i, let k = bulb(i) {
            let from = box(k).minY + all[i].line / 2
            p.move(to: CGPoint(x: b.midX, y: b.maxY)); p.addLine(to: CGPoint(x: b.midX, y: from + (b.minY - from) * v))
        } else { p.addPath(all[i].path.part(from: 0, to: v)) }
        var part = all[i]
        part.path = p
        out.insert(part, at: i + 1)
        return out
    }
    /// How many steps of a variable value it has: 1 where that does something else, or nothing.
    @_spi(Modules) @MainActor public var steps: Int {
        guard own != nil || facts.lights else { return 1 }
        let l = Look(size: 100), s = size(l)
        return max(1, Set((own.map { $0.pieces(size: s, look: l, mode: .monochrome, turned: false) } ?? pieces(size: s, look: l)).compactMap(\.from)).count)
    }
    /// What is of one rank, and of one step, moves together, and a badge with the ring that is free around it. What stands in front begins, and of the steps the last one.
    private static func layers(_ all: [SymbolPiece], _ size: CGFloat) -> SymbolLayers {
        struct Name: Hashable { let rank: Int, from: CGFloat? }
        var seen: [Name] = [], rings: [Int] = [], out = SymbolLayers()
        out.of = [Int](repeating: 0, count: all.count)
        for i in all.indices {
            let p = all[i]
            if p.cut == .always { rings.append(i); continue }
            // A sign in something full goes with that.
            if p.cut != .no, i > 0 { out.of[i] = out.of[i - 1]; continue }
            let n = Name(rank: p.rank, from: p.from)
            out.of[i] = seen.firstIndex(of: n) ?? { seen.append(n); out.long.append(0); return seen.count - 1 }()
            if draws(p) { out.long[out.of[i]] = max(out.long[out.of[i]], p.path.writes / (p.from == nil ? 1 : 2) / size) }
            for r in rings { out.of[r] = out.of[i] }
            rings = []
        }
        if seen.isEmpty { seen = [Name(rank: 0, from: nil)]; out.long = [0] }
        // One that is made of more than lines and dots isn't written.
        if all.contains(where: { $0.cut == .no && !draws($0) && max($0.box.width, $0.box.height) > 0.4 * size }) { out.long = out.long.map { _ in 0 } }
        let steps = Set(seen.compactMap(\.from)).sorted()
        out.step = seen.map { $0.from.flatMap { steps.firstIndex(of: $0) } }
        out.place = seen.map { n in seen.count { $0.rank < n.rank || $0.rank == n.rank && ($0.from ?? -1) > (n.from ?? -1) } }
        return out
    }
    /// What can be seen being written: an open line, or a ring. All else just comes.
    private static func draws(_ p: SymbolPiece) -> Bool { p.line > 0 && !p.filled && (!p.path.isClosed || p.path.isRound) }
    /// What its moves make of it at this moment: nil if nothing of it is there. What is mirrored afterwards goes the other way here, so that left stays left.
    @MainActor private static func moved(_ all: [SymbolPiece], _ s: CGSize, _ size: CGFloat, _ moving: SymbolMoving, _ name: String, turned: Bool) -> [SymbolPiece]? {
        let l = layers(all, size), front = all.lastIndex { $0.cut == .always } ?? all.count, side: CGFloat = turned ? -1 : 1
        // It turns and grows about the middle of what is drawn, which isn't that of its room.
        let ink = all.reduce(CGRect.null) { $1.cut == .no ? $0.union($1.box) : $0 }, c = ink.isNull ? CGPoint(x: s.width / 2, y: s.height / 2) : CGPoint(x: ink.midX, y: ink.midY)
        // A badge gets smaller about its own middle, and then goes with all of it.
        let badge = front < all.count ? all[front].box : .zero
        func poses(_ f: Bool) -> [SymbolPose?] { l.place.indices.map { moving.pose($0, l, of: name, front: f) } }
        let back = poses(false), ahead = front < all.count ? poses(true) : back
        var out: [SymbolPiece] = []
        for i in all.indices {
            guard let q = (i >= front ? ahead : back)[l.of[i]], q.share > 0 || all[i].cut != .no, q.scale > 0.001 else { continue }
            var p = all[i]
            if q.scale != 1 || q.turn != 0 || q.move != .zero {
                var t = CGAffineTransform(translationX: c.x + side * q.move.x * size, y: c.y + q.move.y * size).rotated(by: side * q.turn).scaledBy(x: q.scale, y: q.scale).translatedBy(x: -c.x, y: -c.y)
                if i >= front, let own = back[l.of[i]], own.scale != q.scale { let k = q.scale / own.scale; t = CGAffineTransform(scaleX: own.scale, y: own.scale).translatedBy(x: c.x / own.scale - c.x, y: c.y / own.scale - c.y); t = CGAffineTransform(translationX: badge.midX, y: badge.midY).scaledBy(x: k, y: k).translatedBy(x: -badge.midX, y: -badge.midY).concatenating(t) }
                p.path = p.path.copy(using: &t) ?? p.path
                p.line *= q.scale
            }
            if let k = q.line {
                if draws(p), l.long[l.of[i]] > 0 || i >= front {
                    guard k.to > k.from else { continue }
                    p.path = p.path.written(k.from, k.to, isWave: p.from != nil, line: p.line)
                } else if p.cut == .no { p.share *= k.rest } else if k.rest <= 0 { continue }
            }
            if p.cut == .no { p.share *= q.share }
            out.append(p)
        }
        return out.isEmpty ? nil : out
    }
    /// A step of a variable value that isn't reached is still there, faintly.
    private static let faint: CGFloat = 0.3
    /// A colour in a gradient of its own: lighter at the top of the room, and itself from 0.7 of the way on; white is that at the top and darker below. What is lighter was read off Apple's pictures of eleven colours:
    /// three of four values are within 4 of 255, all within 7.
    private static func softened(_ c: CGColor, _ r: CGRect) -> Ink {
        guard let s = CGColorSpace(name: CGColorSpace.extendedSRGB), let v = c.converted(to: s, intent: .defaultIntent, options: nil)?.components, v.count == 4 else { return .color(c) }
        func color(_ f: (CGFloat) -> CGFloat) -> CGColor { CGColor(colorSpace: s, components: [f(v[0]), f(v[1]), f(v[2]), v[3]]) ?? c }
        let top = CGPoint(x: r.midX, y: r.minY), most = max(v[0], v[1], v[2]), least = min(v[0], v[1], v[2])
        if least > 0.95 { return .linear([(c, 0), (c, 0.29), (color { $0 * 0.89 }, 1)], top, CGPoint(x: r.midX, y: r.maxY)) }
        // A full colour and a grey go towards white; others get more alike as well.
        let white = 0.2 + 0.05 * min(1, 2 * most), full = max(min(1, max(0, (most - 0.6) / 0.4)), 1 - 2 * (most > 0 ? 1 - least / most : 0))
        func up(_ v: CGFloat) -> CGFloat { full * (v + white * (1 - v)) + (1 - full) * (1 - 0.82 * pow(max(0, 1 - v), 1.19)) }
        return .linear([(color(up), 0), (c, 0.7), (c, 1)], top, CGPoint(x: r.midX, y: r.maxY))
    }
    @MainActor private func paint(_ all: [SymbolPiece], _ room: CGRect, _ dye: SymbolDye, _ value: CGFloat?, _ opacity: CGFloat, _ blend: CGBlendMode, _ soft: Bool, into list: DisplayList) {
        var plain = false
        if case .one = dye { plain = true }
        func look(_ p: SymbolPiece) -> (ink: Ink, share: CGFloat) {
            var share = p.share
            if let value, let f = p.from {
                // The steps of one that gets weaker towards the back are as strong as its front, or as weak as what is furthest back.
                if case .tiers(let i) = dye { return (i, value <= f ? share * 0.25 : share) }
                if value <= f { share *= Self.faint }
            }
            switch dye {
            case .one(let i): return (i, share)
            case .tiers(let i): return (i, share * [1, 0.5, 0.25][min(2, p.rank)])
            case .each(let l): let i = l[min(l.count - 1, p.rank)]; return (i.0, share * i.1)
            case .own(let i): return ((p.dye?.cgColor ?? Self.colour(p.colour)).map { .color($0) } ?? i, share)
            }
        }
        // Where there is one colour for all, what stands in front of something full is taken out of it.
        func cuts(_ p: SymbolPiece) -> Bool { p.cut == .always || p.cut == .sign || p.cut == .alone && plain }
        var clear = false
        for p in all { if case .color(let c) = look(p).ink, c.alpha < 1 { clear = true } }
        let apart = all.contains(where: cuts) || (clear || opacity < 1 || blend != .normal) && all.count > 1
        let wide = room.insetBy(dx: -room.width * 0.1 - 1, dy: -room.height * 0.1 - 1)
        if apart { list.layer(opacity: opacity, blend: blend, bounds: wide) }
        var i = 0
        while i < all.count {
            let p = all[i]
            if cuts(p) { put(p, .color(.black), 1, .destinationOut, into: list); i += 1; continue }
            // What is of one rank is one thing, also where its lines cross.
            var j = i + 1
            while j < all.count, !cuts(all[j]), all[j].rank == p.rank, all[j].colour == p.colour, all[j].from == p.from, all[j].dye === p.dye, all[j].share == p.share { j += 1 }
            var (ink, share) = look(p)
            if case .color(let c) = ink, c.alpha < 1 { share *= c.alpha; ink = .color(c.copy(alpha: 1)!) }
            if !apart { share *= opacity }
            if soft, case .color(let c) = ink { ink = Self.softened(c, room) }
            // What lies below is seen once through all of it, not through one piece after the other.
            var sees = false
            if case .below = ink { sees = true }
            let group = sees || share < 1 && (j > i + 1 || p.filled && p.line > 0)
            if group { list.layer(opacity: share, bounds: wide); share = 1 }
            if sees { list.fill(.rect(wide), ink); list.layer(blend: .destinationIn); ink = .color(.black) }
            while i < j { put(all[i], ink, share, apart ? .normal : blend, into: list); i += 1 }
            if sees { list.restore() }
            if group { list.restore() }
        }
        if apart { list.restore() }
    }
    private func put(_ p: SymbolPiece, _ ink: Ink, _ opacity: CGFloat, _ blend: CGBlendMode, into list: DisplayList) {
        let s = Outline.path(p.path)
        if p.filled { list.fill(s, ink, blend: blend, opacity: opacity) }
        if p.line > 0 { list.stroke(s, ink, ListLine(p.line, cap: .round, join: .round), blend: blend, opacity: opacity) }
    }
    @MainActor private static func colour(_ c: UInt8) -> CGColor? {
        let u: UIColor? = switch c {
        case UInt8(ascii: "r"): .systemRed
        case UInt8(ascii: "o"): .systemOrange
        case UInt8(ascii: "y"): .systemYellow
        case UInt8(ascii: "g"): .systemGreen
        case UInt8(ascii: "m"): .systemMint
        case UInt8(ascii: "t"): .systemTeal
        case UInt8(ascii: "c"): .systemCyan
        case UInt8(ascii: "b"): .systemBlue
        case UInt8(ascii: "i"): .systemIndigo
        case UInt8(ascii: "p"): .systemPurple
        case UInt8(ascii: "k"): .systemPink
        case UInt8(ascii: "n"): .systemBrown
        case UInt8(ascii: "a"): .systemGray
        case UInt8(ascii: "w"): .white
        case UInt8(ascii: "d"): .black
        case UInt8(ascii: "x"): .label
        case UInt8(ascii: "h"): UIColor(white: 0.15, alpha: 1)
        case UInt8(ascii: "e"): UIColor(red: 0.87, green: 0.73, blue: 0.58, alpha: 1)
        case UInt8(ascii: "j"): UIColor(red: 0.73, green: 0.92, blue: 0, alpha: 1)
        case UInt8(ascii: "v"): UIColor(red: 0.58, green: 0.97, blue: 0.68, alpha: 1)
        case UInt8(ascii: "s"): .secondaryLabel
        case UInt8(ascii: "l"): .tertiaryLabel
        case UInt8(ascii: "q"): .tertiaryLabel.withAlphaComponent(0.09)
        default: nil
        }
        return u?.cgColor
    }
}
