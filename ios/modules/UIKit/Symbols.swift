@_spi(Modules) import CoreGraphics
import Foundation

/// A symbol: one of the system's, or an app's own, whose name is the folder that it lies in. The system's drawings are Apple's and aren't here:
/// what is drawn are pictures of our own, put together from parts, in the room that Apple's take. A name that we can't draw gets a plain frame.
public nonisolated struct Symbol: Sendable {
    public enum Scale: Sendable { case small, medium, large }
    /// What it is drawn like: as if it were a letter of a font of this size and weight.
    public struct Look: Hashable, Sendable {
        public var size: CGFloat, weight: CGFloat, scale: Scale
        public init(size: CGFloat = 17, weight: CGFloat = 0, scale: Scale = .medium) { (self.size, self.weight, self.scale) = (size, weight, scale) }
    }
    public let name: String
    public init(_ name: String) { self.name = name }

    var own: SymbolTemplate? { name.hasPrefix("/") ? SymbolTemplate.of(name) : nil }
    var facts: SymbolFacts { SymbolFacts.of(form) ?? .usual }
    /// The name that Apple has now for one of before.
    var plain: String { SymbolFacts.of(name)?.name ?? name }
    /// The same of what is seen of it.
    private var shown: String { SymbolFacts.of(form)?.name ?? name }
    /// In an app that speaks a language with digits or signs of its own it is the form with those, if there is one. It keeps its name.
    private var form: String { guard let t = Self.tongue else { return name }; let f = name + "." + t; return Self.isKnown(f) ? f : name }
    private static let tongue: String? = Bundle.main.preferredLocalizations.first.flatMap { Locale(identifier: $0).language.languageCode?.identifier }.flatMap { SymbolMaker.speaks($0) ? $0 : nil }
    public static func isKnown(_ name: String) -> Bool { SymbolFacts.of(name) != nil }
    /// What it is called: an app's own by its name in the catalogue.
    public var title: String { own?.title ?? name }
    /// How an app's own one is coloured where nobody says it
    @_spi(Modules) public var wish: SymbolWish? { own.flatMap { $0.wish.flatMap(SymbolWish.init) } }
    /// Whether it is another picture where words go from right to left. Apple's are the same seen in a mirror, but for
    /// what is read and, in a few of them, a tick or a stroke; here such a stroke is turned over too.
    public var turns: Bool { turn > 0 }
    /// The form of a language is turned as the one of all is.
    private var turn: Int { name.hasPrefix("/") ? 0 : max(facts.turn, SymbolFacts.of(name)?.turn ?? 0) }
    /// What is turned back before all of it is turned over
    func turnedBack(_ all: [SymbolPiece]) -> [SymbolPiece] {
        let ticks = turn == 2
        return all.contains { $0.reads != nil } ? all.map { p in
            guard let r = p.reads, ticks || !r.tick else { return p }
            let q = CGMutablePath()
            q.addPath(p.path, transform: CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 2 * r.mid, ty: 0))
            var p = p
            p.path = q
            return p
        } : all
    }

    func room(_ look: Look) -> SymbolRoom {
        if let own { return own.room(look) }
        let m = SymbolMix(look), f = facts
        var x = SymbolExtent.mixed(m, f.thin, f.usual, f.bold)
        if let k = f.apart { let w = SymbolMix(Look(weight: look.weight)), i = look.scale == .small ? 0 : 3; if look.scale != .medium { x.left += w(k[i], k[i + 1], k[i + 2]); x.right += w(k[i + 6], k[i + 7], k[i + 8]) } }
        return SymbolRoom(x, margin: SymbolExtent.margin * m.scale, size: look.size, out: f.out.map { (m($0[1], $0[0], $0[2]), m($0[4], $0[3], $0[5])) } ?? (0, 0))
    }
    public func size(_ look: Look) -> CGSize { room(look).size }
    /// How far the line that letters stand on is from the bottom.
    public func baseline(_ look: Look) -> CGFloat { room(look).baseline }
    /// What it is lined up by is as high as a line of the letters it goes with, and without a badge at its side: so much of the picture is left out.
    public func insets(_ look: Look) -> UIEdgeInsets { let r = room(look); return UIEdgeInsets(top: r.top, left: r.out.left, bottom: r.bottom, right: r.out.right) }
    /// What is free around what it is painted of, in whole pixels: a test is told where it is without that.
    public func free(_ look: Look) -> (top: CGFloat, left: CGFloat, bottom: CGFloat, right: CGFloat) { let r = room(look); return (r.margin, r.left, r.margin, r.right) }
    /// What its lines fill of a room that has its size, or is stretched.
    public func drawn(in r: CGRect, look: Look = Look(size: 100)) -> CGRect {
        let m = room(look), x = r.width / max(0.01, m.size.width), y = r.height / max(0.01, m.size.height)
        return CGRect(x: r.minX + m.ink.minX * x, y: r.minY + m.ink.minY * y, width: m.ink.width * x, height: m.ink.height * y)
    }

    /// How large it is before it is stretched to a room, its lines too: as wide as that, and as high as it is then.
    public func even(_ s: CGSize, _ look: Look) -> CGSize {
        let own = room(look).size, h = own.height * s.width / max(0.01, own.width)
        return abs(h - s.height) < 0.34 || h <= 0 ? s : CGSize(width: s.width, height: h)
    }
    /// The room in which what it is painted of begins at the corner of `r` and fills that, but for the part of a px that it lacks.
    public func room(filling r: CGRect, _ look: Look) -> CGRect {
        let m = room(look), x = r.width / max(0.01, m.size.width - m.left - m.right), y = r.height / max(0.01, m.size.height - 2 * m.margin)
        return CGRect(x: r.minX - m.ink.minX * x, y: r.minY - m.ink.minY * y, width: m.size.width * x, height: m.size.height * y)
    }

    /// How thick lines are, in hundredths of the letter's size, by weight: a larger scale has larger pictures, and lines that are thicker by less.
    private func thick(_ look: Look) -> CGFloat {
        let all: [CGFloat]
        if ["circle", "square", "rectangle", "app", "capsule", "shield"].contains(where: { name == $0 || name.hasSuffix("." + $0) || name.hasSuffix("." + $0 + ".fill") }) {
            all = switch look.scale { case .small: [2.2, 3.4, 5.7, 7.5, 8.7, 9.6, 10.8, 12.6, 14.2]; case .medium: [2.3, 3.7, 6.3, 8.3, 9.9, 11.2, 12.8, 15.2, 17.4]; case .large: [2.4, 3.9, 6.9, 9.1, 11.1, 12.7, 14.8, 17.8, 20.2] }
        } else if name == "plus" || name == "minus" || name == "xmark" || name == "checkmark" || name.hasPrefix("arrow.") || name.hasPrefix("chevron.") {
            // A sign that stands alone.
            all = switch look.scale { case .small: [2.2, 3.5, 6, 7.9, 9.6, 10.8, 12.5, 14.9, 17.1]; case .medium: [2.4, 3.8, 6.6, 8.8, 11, 12.6, 14.8, 18, 20.9]; case .large: [2.4, 4, 7.2, 9.6, 12.2, 14.2, 16.9, 20.7, 23.9] }
        } else {
            all = switch look.scale { case .small: [2.2, 3.3, 5.4, 7, 8.3, 9.3, 10.6, 12.5, 14.2]; case .medium: [2.4, 3.6, 6, 7.8, 9.6, 10.9, 12.6, 15.1, 17.3]; case .large: [2.5, 3.9, 6.6, 8.6, 10.7, 12.3, 14.4, 17.5, 20] }
        }
        let weights: [CGFloat] = [-0.8, -0.6, -0.4, 0, 0.23, 0.3, 0.4, 0.56, 0.62]
        guard let i = weights.firstIndex(where: { look.weight <= $0 }) else { return all[8] }
        return i == 0 ? all[0] : all[i - 1] + (all[i] - all[i - 1]) * (look.weight - weights[i - 1]) / (weights[i] - weights[i - 1])
    }

    /// Whether there is more to see than a frame.
    @_spi(Modules) public var isDrawn: Bool { SymbolMaker(line: 8, per: 1, weight: 0).pieces(shown, in: drawn(in: CGRect(origin: .zero, size: size(Look(size: 100))))) != nil }

    /// The layers of its drawing, for who compares them: the rank, the colour and from which value on it is lit.
    @_spi(Modules) public var layers: [(rank: Int, colour: UInt8, from: CGFloat?)] { let l = Look(size: 100); return pieces(size: size(l), look: l).filter { $0.cut != .always }.map { ($0.rank, $0.colour, $0.from) } }

    nonisolated(unsafe) private static var pictures: [String: UIImage] = [:]
    /// The one picture of a name, for all who ask for it without saying more.
    static func picture(_ n: String) -> UIImage? { lock.withLock { pictures[n] ?? UIImage(systemName: n, withConfiguration: nil).map { pictures[n] = $0; return $0 } } }

    /// A picture of it as it looks there, in a colour that is given to it or in those that were asked for.
    @_spi(Modules) public func image(_ look: Look, _ how: UIImage.SymbolConfiguration? = nil) -> UIImage { let i = UIImage(.symbol(name), points: nil, scale: 3); if let how { i.take(how) }; return i.with(look: look) }

    nonisolated(unsafe) private static var told: Set<String> = []
    /// What stands for one that we have no drawing of; the console is told once. tools/symbol_sheet.py has them all.
    private func undrawn(_ box: CGRect, _ line: CGFloat, _ per: CGFloat, _ look: Look) -> [SymbolPiece] {
        let near = SymbolMaker(line: line, per: per, weight: look.weight).near(shown, in: box)
        if Self.lock.withLock({ Self.told.insert(name).inserted }) { FileHandle.standardError.write(Data("blinkrun: there is no drawing of the symbol \(name) yet, \(near?.0 ?? "a plain frame") stands for it\n".utf8)) }
        return near?.1 ?? SymbolMaker.neutral(box, line, full: name.hasSuffix(".fill"))
    }

    // What was put together stays, for the next time that it is drawn.
    private struct Made: Hashable { var name: String, size: CGSize, look: Look }
    private static let lock = NSLock()
    nonisolated(unsafe) private static var made: [Made: [SymbolPiece]] = [:]
    /// What it is painted of in a room of this size, at the origin.
    func pieces(size: CGSize, look: Look) -> [SymbolPiece] {
        let key = Made(name: name, size: size, look: look)
        if let p = Self.lock.withLock({ Self.made[key] }) { return p }
        let m = SymbolMix(look), own = room(look).size, k = look.size / 100 * size.width / max(0.01, own.width), line = thick(look) * k
        let outer = drawn(in: CGRect(origin: .zero, size: size), look: look), box = facts.covered(outer, m, 100 * k, look.size * size.height / max(0.01, own.height))
        let all = SymbolMaker(line: line, per: k * m.scale, weight: look.weight).pieces(shown, in: box, outer: outer) ?? undrawn(box, line, k * m.scale, look)
        let suited = SymbolMaker.suited(SymbolMaker.fitted(all, box), line, facts.colours)
        Self.lock.withLock { if Self.made.count > 300 { Self.made = [:] }; Self.made[key] = suited }
        return suited
    }
}

@_spi(Modules) public enum SymbolWish: String, Sendable { case template, hierarchical, multicolor, automatic }

/// What is known of one of the system's symbols. It comes out of a table in the program, name by name.
nonisolated struct SymbolFacts: Sendable {
    /// The name it has now
    var name: String
    /// How it is where words go from right to left: 0 the same, 1 as in a mirror, 2 another picture in some part.
    var turn = 0
    /// Its ranks: a letter for the colour that each has by itself, and for the sign in a badge (sizes.txt)
    var colours: [UInt8] = []
    /// What a variable value does: it lights steps, and where that is asked for a line is drawn to it
    enum Value { case none, steps, line, both }
    var value = Value.none
    var lights: Bool { value == .steps || value == .both }
    var draws: Bool { value == .line || value == .both }
    /// How far what is covered stays away from the outline's left, top, right and bottom, in the thinnest, the usual and the boldest weight: an
    /// outline has room in it for what is cut out around a badge or a stroke
    var free: [CGFloat]?
    var thin: SymbolExtent, usual: SymbolExtent, bold: SymbolExtent
    /// How much more is free at the sides than the law says, for the few whose small and large scale have margins of their own: in the thinnest, the
    /// usual and the boldest weight, first of the small scale and then of the large one, at the left and then at the right
    var apart: [CGFloat]?
    /// What sticks out at the left and at the right of what it is lined up by, in the usual, the thinnest and the boldest weight
    var out: [CGFloat]?
    /// Where in an outline it is covered, when a letter is so wide and so high.
    func covered(_ r: CGRect, _ m: SymbolMix, _ x: CGFloat, _ y: CGFloat) -> CGRect {
        guard let free else { return r }
        func side(_ i: Int) -> CGFloat { max(0, m(free[i], free[i + 4], free[i + 8])) }
        let l = side(0) * x, t = side(1) * y
        return CGRect(x: r.minX + l, y: r.minY + t, width: max(r.width / 4, r.width - l - side(2) * x), height: max(r.height / 4, r.height - t - side(3) * y))
    }
    /// About as large as most are, for what isn't known
    static let usual: SymbolFacts = {
        func e(_ w: CGFloat) -> SymbolExtent { SymbolExtent(left: 0.0873, width: w, right: 0.0873, up: w / 2, down: w / 2) }
        return SymbolFacts(name: "", thin: e(0.946), usual: e(0.996), bold: e(1.066))
    }()

    private static let lock = NSLock()
    nonisolated(unsafe) private static var all: [String: SymbolFacts?] = [:], drawings: [String: [UInt8]?] = [:]
    static func of(_ name: String) -> SymbolFacts? {
        if let f = lock.withLock({ all[name] }) { return f }
        let f = read(name)
        lock.withLock { all[name] = .some(f) }
        return f
    }
    private static func read(_ name: String) -> SymbolFacts? {
        guard !name.isEmpty, !name.hasPrefix("/") else { return nil }
        let b = Painter.symbol(0, name)
        // An old name has the one of now after a 2.
        if b.first == 2 { return of(String(decoding: b[1...], as: UTF8.self)) }
        guard b.count >= 80 else { return nil }
        func n(_ i: Int) -> CGFloat { let at = 20 + 4 * i; return CGFloat(Int32(bitPattern: UInt32(b[at]) | UInt32(b[at + 1]) << 8 | UInt32(b[at + 2]) << 16 | UInt32(b[at + 3]) << 24)) / 30000 }
        // Widths and heights were rounded up.
        let half: CGFloat = 0.5 / 30000
        func extent(_ i: Int) -> SymbolExtent { let down = n(i + 2) + SymbolMix.middle; return SymbolExtent(left: n(i + 3), width: n(i) - half, right: n(i + 4), up: n(i + 1) - half - down, down: down) }
        let more = b.count > 80 ? (15..<33).map(n) : nil
        return SymbolFacts(name: name, turn: Int(b[2]), colours: b[3] == UInt8(ascii: ".") ? [] : Array(b[3..<7]), value: b[7] == UInt8(ascii: "s") ? .steps : b[7] == UInt8(ascii: "d") ? .line : b[7] == UInt8(ascii: "b") ? .both : .none, free: b[8..<20].contains { $0 > 0 } ? b[8..<20].map { CGFloat($0) / 300 } : nil, thin: extent(0), usual: extent(5), bold: extent(10), apart: more.flatMap { $0[..<12].contains { $0 != 0 } ? Array($0[..<12]) : nil }, out: more.flatMap { $0[12...].contains { $0 != 0 } ? Array($0[12...]) : nil })
    }
    /// How we draw it, in the language of SymbolParts.swift, if it has a drawing of its own.
    static func drawing(_ name: String) -> [UInt8]? {
        if let d = lock.withLock({ drawings[name] }) { return d }
        let b = Painter.symbol(1, name), d = b.isEmpty ? nil : b
        lock.withLock { drawings[name] = .some(d) }
        return d
    }
}
