@_spi(Modules) import QuartzCore
import CoreGraphics

// What the rows of lists and tables have at their sides: the buttons that a swipe uncovers and, while they are edited, the sign
// that takes one away and the handle that moves it. Measured on Apple's simulator (iOS 27.2).

/// A number on its way to another, by the spring that rows move by. It may be sent elsewhere at any moment, and keeps its speed.
@_spi(Modules) public struct Chase {
    private let k: CGFloat
    public private(set) var at: CGFloat, to: CGFloat
    private var speed: CGFloat = 0, time = 0.0
    public init(_ v: CGFloat, _ k: CGFloat = 12.566) { (at, to, self.k) = (v, v, k) }
    /// There at once: a finger has it.
    public mutating func put(_ v: CGFloat) { (at, to, speed) = (v, v, 0) }
    public mutating func go(_ v: CGFloat, speed s: CGFloat? = nil) { _ = now(); to = v; if let s { speed = s } }
    public var rests: Bool { at == to && speed == 0 }
    public mutating func now() -> CGFloat {
        let t = Frame.time, dt = CGFloat(max(0, t - time))
        time = t
        guard !rests else { return at }
        let off = at - to, push = speed + k * off, left = exp(-k * dt)
        (at, speed) = (to + (off + push * dt) * left, (speed - k * push * dt) * left)
        if abs(at - to) < 0.002, abs(speed) < 0.05 { (at, speed) = (to, 0) } else { Frame.moves = true }
        return at
    }
}

/// The buttons at one end of a row that is moved aside.
@_spi(Modules) @MainActor public final class RowSide {
    public struct Button {
        public let title: String, symbol: String?
        /// What an app calls it, for a test
        public let name: String?
        let picture: UIImage?, ground: CGColor
        public let press: () -> Void
        /// `picture`: one that is no symbol.
        public init(title: String, symbol: String?, picture: UIImage? = nil, ground: CGColor, name: String? = nil, press: @escaping () -> Void) { (self.title, self.symbol, self.picture, self.ground, self.name, self.press) = (title, symbol, picture, ground, name, press) }
        var hasPicture: Bool { symbol != nil || picture != nil }
        func size(_ l: Symbol.Look) -> CGSize { symbol.map { Symbol($0).size(l) } ?? picture?.size ?? .zero }
        func write(into list: DisplayList, in r: CGRect, look: Symbol.Look, _ c: CGColor) { if let symbol { Symbol(symbol).write(into: list, in: r, look: look, .color(c)) } else { picture?.withRenderingMode(.alwaysTemplate).write(into: list, in: r, tint: c) } }
    }
    
    public static let font = UIFont.systemFont(ofSize: 13)
    /// Whose it is; which end is open; whether a long swipe presses the first.
    public let key: ObjectIdentifier, right: Bool, full: Bool, buttons: [Button]
    private let done: () -> Void
    /// How far the row is aside; how much it looks like one that is; whether the first button is about to be pressed by the swipe alone.
    public var aside = Chase(0)
    private var loose = Chase(0), loud = Chase(0)
    private var sizes: [Chase], shares: [Chase]
    public var held = false, from: CGFloat = 0
    /// Whether somebody has uncovered it, and who wants to hear that
    public var isOpen = false { didSet { if isOpen != oldValue { shows?(isOpen) } } }
    public var shows: ((Bool) -> Void)?
    /// The buttons come out from under the row, and not by themselves.
    public var attached = false
    /// In a table the line over the row isn't theirs.
    var isOfTable = false
    /// Where one reads from the right, a picture stands at the right of its words.
    public var isTurned = false
    /// What is at both sides of a picture and its words, without what is between them: a table's is less where one reads from the right.
    private var sides: CGFloat { isOfTable ? isTurned ? 23 : 28.667 : isFull ? 28.333 : 24 }
    /// `done`: once nobody can press one any more.
    public init(_ key: ObjectIdentifier, right: Bool, full: Bool, _ b: [Button], done: @escaping () -> Void = {}) {
        (self.key, self.right, self.full, buttons, self.done) = (key, right, full, b, done)
        sizes = b.map { _ in Chase(0) }
        shares = b.map { _ in Chase(1) }
        loose.go(1)
    }
    public func end() { done() }

    /// All have a picture and a title.
    private var isFull: Bool { buttons.allSatisfy { $0.hasPicture && !$0.title.isEmpty } }
    /// In a row with some room, the title stands under the picture then.
    private func isTall(_ r: CGRect) -> Bool { r.height > 60 && isFull }
    /// How wide all are then, by the longest title.
    private var broad: CGFloat { buttons.reduce(60) { max($0, words($1).1.size.width) } }
    private func words(_ b: Button) -> (NSAttributedString, TextLines) { let s = NSAttributedString(string: b.title, attributes: [.font: Self.font]); return (s, s.lines(font: Self.font)) }
    private static let look = Symbol.Look(size: 13), large = Symbol.Look(size: 17.5, weight: 0.23)
    private var isOfWords: Bool { buttons.allSatisfy { !$0.hasPicture && !$0.title.isEmpty } }
    /// In a table all are as wide as the widest, unless that one is long. In a list of SwiftUI's each with a picture is as wide as what it says.
    private func width(_ b: Button, _ r: CGRect) -> CGFloat {
        // Of a list's only those with words alone.
        if !isOfTable, !isOfWords { return own(b, r) }
        let most = buttons.reduce(0) { max($0, own($1, r)) }
        return most <= (isTurned && buttons.contains { $0.hasPicture && !$0.title.isEmpty } ? 283 / 3.0 : 100) ? most : own(b, r)
    }
    private func own(_ b: Button, _ r: CGRect) -> CGFloat {
        if isTall(r) { return broad }
        if b.title.isEmpty { return 60 }
        let w = (words(b).1.size.width * 3 - 0.01).rounded(.up) / 3, p = b.size(Self.look).width
        if !isOfTable, !isOfWords { return max(44, sides + w + p + (p > 0 ? 5 : 0)) }
        return p > 0 ? sides + w + p + 5 : 24 + w
    }
    /// What is between the edge and the first.
    private var edge: CGFloat { isOfTable ? 10 : 31 / 3.0 }
    /// How far aside the row is when it stays open.
    public func total(_ r: CGRect) -> CGFloat { buttons.reduce(isOfWords ? 10 : edge) { $0 + width($1, r) + 10 } }
    /// The first takes something away: a finger has to go farther for that.
    public var isHard = false
    /// How far the finger is from the edge that it goes to
    public var left: CGFloat = .infinity
    /// A finger is at `x` of a screen this wide.
    public func finger(at x: CGFloat, of wide: CGFloat) { left = right ? x : wide - x }
    /// Letting go presses the first: once the finger went over half of the row, or nearly to its other end.
    public func presses(_ r: CGRect) -> Bool {
        let d = reach ?? aside.to
        guard full, held else { return false }
        return isHard ? d >= 246.5 * min(1, r.width / 402) && (isOfTable ? left <= 50 : left < 50) || left <= 4.5 && d > total(r) : d >= r.width / 2 + 10.5
    }

    /// How far the finger has gone, where the row doesn't go as far; and whether the row is on its way there, or back from there.
    private var reach: CGFloat?, leaps = false
    /// Takes the row along with a finger that has gone `d`. From a bit over its half on the row goes more slowly. Where its first
    /// button takes something away, it leaves most of its place at once when letting go would press that, and is slow from there.
    public func follow(_ d: CGFloat, _ r: CGRect) {
        func slow(_ over: CGFloat, _ a: CGFloat, _ b: CGFloat) -> CGFloat { over > 0 ? over / (a + b * over) : 0 }
        reach = d
        let half = r.width / 2 + 13, far = isHard && presses(r)
        let to = far ? r.width - 27 + slow(47 - left, 2.7, 0.0175) : full && !isHard ? min(d, half) + slow(d - half, 3.533, 0.00967) : d
        if far { leaps = true } else if leaps, abs(aside.now() - to) < 0.5 { leaps = false }
        leaps ? aside.go(to) : aside.put(to)
    }

    var closes: Bool { !held && aside.to == 0 }
    /// Says where all of it goes, once the row does.
    public func aim(_ r: CGRect) {
        let d = aside.to, all = total(r)
        var near = edge
        for (i, b) in buttons.enumerated() {
            let w = width(b, r), room = (d - near - 30) / (w - 20)
            near += w + 10
            // Held, each grows once the row makes room for it, and isn't seen before it is a third as large as it gets.
            sizes[i].go(held ? room < 0.333 ? 0 : min(1, room) : d > 0 ? 1 : 0)
            // While the first stretches, the others are paler.
            shares[i].go(i > 0 && d > all + 0.5 ? 0.67 - 0.41 * min(1, (d - all) / (r.width - all)) : 1)
        }
        // The title goes to the end that is moved, to say so; a list has that only for what takes the row away.
        loud.go(presses(r) && (isOfTable || isHard) || d > r.width ? 1 : 0)
    }

    /// Where the buttons are, the first at the edge.
    public func places(_ r: CGRect) -> [CGRect] {
        let all = total(r), d = aside.at, more = max(0, d - all)
        var x = edge, out: [CGRect] = []
        for (i, b) in buttons.enumerated() {
            let w = width(b, r) + (i == 0 ? more : 0), at = x + (attached ? min(0, d - all) : 0)
            out.append(CGRect(x: right ? r.maxX - at - w : r.minX + at, y: r.minY + (isOfTable ? 14 / 3.0 : 4), width: w, height: r.height - (isOfTable ? 9 : 8)))
            x += w + 10
        }
        return out
    }
    /// Where their titles are
    public func titles(_ r: CGRect) -> [CGRect] {
        zip(buttons, places(r)).map { b, place in
            let s = words(b).1.size
            if isTall(r) { let high = (broad / 1.5).rounded(.down); return CGRect(x: place.midX - s.width / 2, y: place.midY + (high - 4.333 - s.height) / 2 + 3.667, width: s.width, height: s.height) }
            let p = b.size(Self.look).width, more = b.hasPicture ? (p + 5) / 2 : 0, x = place.midX - s.width / 2 + (isTurned ? 0.5 - more : more), h = s.height + UIFont.room(.footnote, size: 13)
            return CGRect(x: x, y: place.midY - h / 2, width: s.width, height: h)
        }
    }
    public func button(at p: CGPoint, _ r: CGRect) -> Int? { places(r).firstIndex { $0.insetBy(dx: -5, dy: -4).contains(p) } }

    /// The row, which `body` writes, moved aside, and the buttons.
    public func paint(_ r: CGRect, ground: CGColor?, into list: DisplayList, scale: CGFloat, _ t: UITraitCollection, _ body: () -> Void) {
        func snap(_ v: CGFloat) -> CGFloat { (v * scale).rounded() / scale }
        func snap(_ r: CGRect) -> CGRect { let x = snap(r.minX), y = snap(r.minY); return CGRect(x: x, y: y, width: snap(r.maxX) - x, height: snap(r.maxY) - y) }
        let dark = t.userInterfaceStyle == .dark, d = aside.now(), q = min(1, loose.now(), held || d >= total(r) ? 1 : d / 40), far = loud.now(), all = total(r)
        for (i, place) in places(r).enumerated() {
            let b = buttons[i], tall = isTall(r)
            // Held, each grows once the row makes room for it; by itself, all of them with the row.
            // On its way back it takes them along.
            let part = attached ? 1 : closes ? min(sizes[i].now(), d / all) : sizes[i].now(), share = attached ? max(0, min(1, d / all)) : part
            guard part > 0.01 else { continue }
            let middle = CGPoint(x: place.midX, y: place.midY)
            list.layer(opacity: share * (i > 0 ? shares[i].now() : 1))
            list.transform(CGAffineTransform(a: part, b: 0, c: 0, d: part, tx: middle.x * (1 - part), ty: middle.y * (1 - part)))
            let (s, l) = words(b), high = (broad / 1.5).rounded(.down), look = tall || b.title.isEmpty ? Self.large : Self.look
            // Both together are in the middle of the row.
            let plate = tall ? CGRect(x: place.minX, y: place.midY - (high + 4.333 + l.size.height) / 2, width: place.width, height: high) : place, round = isFull ? plate.height / 2 : min(16, plate.height / 2)
            list.fill(tall ? Looks.capsule(snap(plate)) : .rounded(snap(plate), [round, round, round, round], smooth: true), .color(b.ground))
            let size = b.size(look), white = CGColor(gray: 1, alpha: 1)
            if tall {
                b.write(into: list, in: CGRect(origin: CGPoint(x: snap(plate.midX - size.width / 2), y: snap(plate.midY - size.height / 2 - 0.667)), size: size), look: look, white)
                s.write(l, at: CGPoint(x: plate.midX - l.size.width / 2, y: plate.maxY + 3.667), font: Self.font, color: Looks.ink(.secondaryLabel, t), into: list)
            } else {
                let w = size.width + (b.title.isEmpty ? 0 : l.size.width + (b.hasPicture ? 5 : 0)), mid = place.midX - w / 2, end = right ? place.minX + 16 : place.maxX - 16 - w
                var x = i == 0 ? mid + (end - mid) * far : mid
                if b.hasPicture, isTurned { b.write(into: list, in: CGRect(origin: CGPoint(x: snap(x + w - size.width + 0.5), y: snap(place.midY - size.height / 2 - 0.667)), size: size), look: look, white); x += 0.5 } else if b.hasPicture { b.write(into: list, in: CGRect(origin: CGPoint(x: snap(x), y: snap(place.midY - size.height / 2 - 0.667)), size: size), look: look, white); x += size.width + 5 }
                s.write(l, at: CGPoint(x: x, y: place.midY - l.size.height / 2 - 0.667), font: Self.font, color: white, into: list)
            }
            list.restore()
        }
        // The end that comes off the edge is round.
        let n = min(26, r.height / 2) * q, own = r.offsetBy(dx: right ? -d : d, dy: 0), ends: [CGFloat] = right ? [0, n, n, 0] : [n, 0, 0, n]
        list.save()
        list.clip(.rounded(snap(own), ends, smooth: true))
        if let ground { list.fill(.rect(snap(own)), .color(ground)) }
        list.fill(.rect(snap(own)), .color(dark ? CGColor(srgbRed: 44 / 255, green: 44 / 255, blue: 46 / 255, alpha: q) : CGColor(srgbRed: 229 / 255, green: 229 / 255, blue: 234 / 255, alpha: q)))
        list.transform(CGAffineTransform(translationX: right ? -d : d, y: 0))
        body()
        list.restore()
    }
}

extension Looks {
    /// Red and round, with a line across: takes a row away.
    @_spi(Modules) public static func minus(into list: DisplayList, at p: CGPoint, grown k: CGFloat = 1, _ t: UITraitCollection) {
        list.fill(.path(CGPath(ellipseIn: CGRect(x: p.x - 10.833 * k, y: p.y - 10.833 * k, width: 21.667 * k, height: 21.667 * k), transform: nil)), .color(ink(.systemRed, t)))
        list.fill(capsule(CGRect(x: p.x - 5.5 * k, y: p.y - 0.833 * k, width: 11 * k, height: 1.667 * k)), .color(CGColor(gray: 1, alpha: 1)))
    }
    /// Three lines, to hold a row by.
    @_spi(Modules) public static func handle(into list: DisplayList, at p: CGPoint, wide: CGFloat = 21.45, thick: CGFloat = 1.4, apart: CGFloat = 4.773, _ t: UITraitCollection) {
        for i in -1...1 { let n = thick * 0.36; list.fill(.rounded(CGRect(x: p.x - wide / 2, y: p.y + CGFloat(i) * apart - thick / 2, width: wide, height: thick), n), .color(ink(.tertiaryLabel, t))) }
    }
}
