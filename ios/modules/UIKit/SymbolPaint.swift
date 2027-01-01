@_spi(Modules) import CoreGraphics

/// The colours of a symbol.
@_spi(Modules) public enum SymbolDye {
    /// One for all of it, one that is weaker for what stands behind, one for each rank, or its own colours and this for the rest
    case one(Ink), tiers(Ink), each([Ink]), own(Ink)
    var mode: SymbolTemplate.Mode { switch self { case .one: .monochrome; case .tiers, .each: .hierarchical; case .own: .multicolor } }
}

extension Symbol {
    /// Draws it into a room that has its size, or stretched into another.
    @_spi(Modules) @MainActor public func write(into list: DisplayList, in r: CGRect, look: Look, _ ink: Ink, opacity: CGFloat = 1, blend: CGBlendMode = .normal, turned: Bool = false) { write(into: list, in: r, look: look, .one(ink), opacity: opacity, blend: blend, turned: turned) }
    @_spi(Modules) @MainActor public func write(into list: DisplayList, in r: CGRect, look: Look, _ dye: SymbolDye, value: CGFloat? = nil, opacity: CGFloat = 1, blend: CGBlendMode = .normal, turned: Bool = false) {
        guard r.width > 0, r.height > 0 else { return }
        let all = own.map { $0.pieces(size: r.size, look: look, mode: dye.mode, turned: turned) } ?? pieces(size: r.size, look: look)
        list.save()
        if turned, turns { list.mirror(in: r) }
        list.transform(CGAffineTransform(translationX: r.minX, y: r.minY))
        paint(all, CGRect(origin: .zero, size: r.size), dye, value, opacity, blend, into: list)
        list.restore()
    }
    /// A step of a variable value that isn't reached is still there, faintly.
    private static let faint: CGFloat = 0.3
    @MainActor private func paint(_ all: [SymbolPiece], _ room: CGRect, _ dye: SymbolDye, _ value: CGFloat?, _ opacity: CGFloat, _ blend: CGBlendMode, into list: DisplayList) {
        var plain = false
        if case .one = dye { plain = true }
        func look(_ p: SymbolPiece) -> (ink: Ink, share: CGFloat) {
            var share = p.share
            if let value, let f = p.from, value <= f { share *= Self.faint }
            switch dye {
            case .one(let i): return (i, share)
            case .tiers(let i): return (i, share * [1, 0.5, 0.25][min(2, p.rank)])
            case .each(let l): return (l[min(l.count - 1, p.rank)], share)
            case .own(let i): return ((p.dye?.cgColor ?? Self.colour(p.colour)).map { .color($0) } ?? i, share)
            }
        }
        // Where there is one colour for all, what stands in front of something full is taken out of it.
        func cuts(_ p: SymbolPiece) -> Bool { p.cut == .always || p.cut == .alone && plain }
        var clear = false
        for p in all { if case .color(let c) = look(p).ink, c.alpha < 1 { clear = true } }
        let apart = all.contains(where: cuts) || (clear || opacity < 1 || blend != .normal) && all.count > 1
        if apart { list.layer(opacity: opacity, blend: blend, bounds: room.insetBy(dx: -room.width * 0.1 - 1, dy: -room.height * 0.1 - 1)) }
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
            let group = share < 1 && j > i + 1
            if group { list.layer(opacity: share, bounds: room.insetBy(dx: -room.width * 0.1 - 1, dy: -room.height * 0.1 - 1)); share = 1 }
            while i < j { put(all[i], ink, share, apart ? .normal : blend, into: list); i += 1 }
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
        default: nil
        }
        return u?.cgColor
    }
}
