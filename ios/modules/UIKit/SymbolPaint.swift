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
    @_spi(Modules) @MainActor public func write(into list: DisplayList, in r: CGRect, look: Look, _ dye: SymbolDye, value: CGFloat? = nil, draws: Bool? = nil, opacity: CGFloat = 1, blend: CGBlendMode = .normal, turned: Bool = false, moving: SymbolMoving? = nil) {
        guard r.width > 0, r.height > 0 else { return }
        var dye = dye, all = own.map { $0.pieces(size: r.size, look: look, mode: dye.mode, turned: turned) } ?? pieces(size: r.size, look: look)
        // One that has no colours of its own is as one of one colour.
        let hues = own == nil && facts.colours.contains { $0 != UInt8(ascii: "-") && $0 != UInt8(ascii: ".") } ? facts.colours : []
        if case .own(let i) = dye {
            // Where nothing of ours stands for a sign in something full, all is of the colour of that.
            let all0 = hues.count == 4 && hues[1] == UInt8(ascii: ".") && hues[2] != UInt8(ascii: ".") && !all.contains { $0.rank == 2 }
            if hues.isEmpty, !all.contains(where: { $0.colour != 0 || $0.dye != nil }) { dye = .one(i) } else if !hues.isEmpty {
                for i in all.indices where all[i].colour == 0 { all[i].colour = hues[all[i].cut == .sign ? 3 : all0 ? 2 : min(2, all[i].rank)]; if all[i].cut == .sign, all[i].colour != UInt8(ascii: ".") { all[i].cut = .no; all[i].rank = 3 } }
            }
        }
        // What a value does is known of each of the system's; a part may have steps that the whole has not.
        if own == nil, let value { if facts.value != .steps { for i in all.indices { all[i].from = nil } }; if facts.value == .line, draws != false { all = Self.drawn(all, value) } }
        if let moving, !moving.isEmpty { guard let m = Self.moved(all, r.size, moving) else { return }; all = m }
        list.save()
        if turned, turns { list.mirror(in: r) }
        list.transform(CGAffineTransform(translationX: r.minX, y: r.minY))
        paint(all, CGRect(origin: .zero, size: r.size), dye, value, opacity, blend, into: list)
        list.restore()
    }
    /// A ring is faint but for the part that a value has drawn, from the top on; what stands in a thermometer, from below; and of others the longest line, from where it begins.
    private static func drawn(_ all: [SymbolPiece], _ value: CGFloat) -> [SymbolPiece] {
        let lines = all.indices.filter { all[$0].cut == .no && !all[$0].filled && all[$0].line > 0 }
        func box(_ i: Int) -> CGRect { all[i].path.boundingBoxOfPath }
        func isRing(_ i: Int) -> Bool { let b = box(i); return all[i].path.isClosed && b.width > 0 && abs(b.width - b.height) < 0.02 * b.width && all[i].path.steps.allSatisfy { if case .line = $0 { false } else { true } } }
        // The quicksilver stands in something round.
        func isColumn(_ i: Int) -> Bool { let b = box(i); return b.width == 0 && b.height > 0 && all.contains { let c = $0.path.boundingBoxOfPath; return $0.filled && $0.path.isClosed && $0.cut == .no && hypot(c.midX - b.midX, c.midY - b.maxY) < all[i].line } }
        guard let i = lines.first(where: isRing) ?? lines.first(where: isColumn) ?? lines.max(by: { box($0).width + box($0).height < box($1).width + box($1).height }) else { return all }
        var out = all
        let b = box(i), v = max(0, min(1, value)), p = CGMutablePath()
        out[i].share *= faint
        guard v > 0 else { return out }
        if isRing(i) { p.addArc(center: CGPoint(x: b.midX, y: b.midY), radius: b.width / 2, startAngle: -.pi / 2, endAngle: -.pi / 2 + 2 * .pi * v, clockwise: false) } else if isColumn(i) { p.move(to: CGPoint(x: b.midX, y: b.maxY)); p.addLine(to: CGPoint(x: b.midX, y: b.maxY - b.height * v)) } else { p.addPath(all[i].path.part(from: 0, to: v)) }
        var part = all[i]
        part.path = p
        out.insert(part, at: i + 1)
        return out
    }
    /// Which layer each part of it is of: what is of one rank, and of one step, moves together, and a badge with the ring that is free around it.
    private static func layers(_ all: [SymbolPiece]) -> (of: [Int], count: Int) {
        struct Name: Hashable { let rank: Int, from: CGFloat?, mark: Bool }
        var seen: [Name] = [], of = [Int](repeating: 0, count: all.count), rings: [Int] = []
        for i in all.indices {
            let p = all[i]
            if p.cut == .always { rings.append(i); continue }
            // A sign in something full goes with that.
            if p.cut != .no, i > 0 { of[i] = of[i - 1]; continue }
            let n = Name(rank: p.rank, from: p.from, mark: false)
            of[i] = seen.firstIndex(of: n) ?? { seen.append(n); return seen.count - 1 }()
            for r in rings { of[r] = of[i] }
            rings = []
        }
        return (of, max(1, seen.count))
    }
    /// What its moves make of it at this moment: nil if nothing of it is there.
    @MainActor private static func moved(_ all: [SymbolPiece], _ s: CGSize, _ moving: SymbolMoving) -> [SymbolPiece]? {
        let (of, count) = layers(all), poses = (0..<count).map { moving.pose($0, of: count) }, c = CGPoint(x: s.width / 2, y: s.height / 2)
        var out: [SymbolPiece] = []
        for i in all.indices {
            guard let q = poses[of[i]], q.share > 0 || all[i].cut != .no, q.scale > 0.001 else { continue }
            var p = all[i]
            if q.scale != 1 || q.turn != 0 || q.move != .zero {
                var t = CGAffineTransform(translationX: c.x + q.move.x * s.width, y: c.y + q.move.y * s.height).rotated(by: q.turn).scaledBy(x: q.scale, y: q.scale).translatedBy(x: -c.x, y: -c.y)
                p.path = p.path.copy(using: &t) ?? p.path
                p.line *= q.scale
            }
            if let l = q.line, !p.filled, p.line > 0 { if l.to <= l.from { continue }; p.path = p.path.part(from: l.from, to: l.to) }
            if p.cut == .no { p.share *= q.share }
            out.append(p)
        }
        return out.isEmpty ? nil : out
    }
    /// A step of a variable value that isn't reached is still there, faintly.
    private static let faint: CGFloat = 0.3
    @MainActor private func paint(_ all: [SymbolPiece], _ room: CGRect, _ dye: SymbolDye, _ value: CGFloat?, _ opacity: CGFloat, _ blend: CGBlendMode, into list: DisplayList) {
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
