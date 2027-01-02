import Foundation

// What is to be seen, as bytes that Kova turns into pixels: packages/ios/LIST.md has the format. Everything visible ends here:
// layers, contexts, canvases and SwiftUI's boxes. Swift touches no pixel.

/// What is filled, drawn along or cut out.
public enum Outline {
    case rect(CGRect), ellipse(CGRect), path(CGPath)
    /// The radii of the corners from the top left clockwise, and whether they bend as the system's do.
    case rounded(CGRect, [CGFloat], smooth: Bool)
    public static func rounded(_ r: CGRect, _ radius: CGFloat, smooth: Bool = true) -> Outline { radius > 0 ? .rounded(r, [radius, radius, radius, radius], smooth: smooth) : .rect(r) }
    /// As a path, whose beginning is seen in dashes.
    @_spi(Modules) public var path: CGPath {
        let p = CGMutablePath()
        switch self {
        case .rect(let r): p.addRect(r)
        case .ellipse(let r): p.addEllipse(in: r)
        case .path(let own): return own
        case .rounded(let r, let radii, let smooth): if smooth { p.addSmoothRect(r, radii: radii, middle: true) } else if radii.allSatisfy({ $0 == radii[0] }) { p.addRoundedRect(in: r, cornerWidth: radii[0], cornerHeight: radii[0]) } else { p.addCorners(r, radii) }
        }
        return p
    }
    public var bounds: CGRect { switch self { case .rect(let r), .ellipse(let r), .rounded(let r, _, _): r; case .path(let p): p.boundingBoxOfPath } }
}
/// What something is filled with.
public enum Ink {
    public typealias Stop = (color: CGColor, at: CGFloat)
    case color(CGColor)
    case linear([Stop], CGPoint, CGPoint, before: Bool = true, after: Bool = true, CGAffineTransform = .identity)
    case radial([Stop], CGPoint, CGFloat, CGPoint, CGFloat, before: Bool = true, after: Bool = true, CGAffineTransform = .identity)
    /// Around a point, from an angle on in radians, clockwise from the right.
    case angular([Stop], CGPoint, CGFloat, CGAffineTransform = .identity)
    /// A picture that repeats, from its px to the space of the shape.
    case tiles(CGImage, CGAffineTransform)
    /// What was painted so far, through filters that see it mirrored at the edges of a room.
    case below([ListFilter], CGRect)
}
/// How the px between the px of a picture are found.
public enum ListSampling {
    case nearest
    /// Mixed from the four around, however small the picture gets: as layers do it.
    case linear
    /// Each px weighs all that it covers when the picture gets smaller, and goes by `steps` otherwise: as contexts do it.
    case weighed
    /// The mean of four places in each px when the picture gets smaller.
    case four
    /// Between the sizes of the picture halved over and over when it gets smaller, and from sizes so many halves further down.
    case halves(CGFloat)
    /// Mixed from the four around in the steps of Core Graphics: eight from px to px, smaller near one than half way between two. And the same with the mean of all that a px covers when the picture gets smaller.
    case steps, mean
    var number: UInt32 { switch self { case .nearest: 0; case .linear: 1; case .weighed: 2; case .four: 3; case .halves: 4; case .steps: 5; case .mean: 6 } }
}
public enum ListFilter {
    case blur(CGFloat), colors([CGFloat]), shadow(CGSize, CGFloat, CGColor), luminance, tone(ListTone)
    /// What is as opaque as one of these, or between them, is wholly there, and nothing else is.
    case threshold(CGFloat, CGFloat)
    /// Into linear light and back.
    case toLinear, fromLinear
    /// Of a layer with bounds: beyond them it sees a mirror image of what is inside.
    case firmBlur(CGFloat)
    /// Colours times how opaque they are, and back.
    case withAlpha, withoutAlpha
    /// A shadow that lies over what casts it, or is there alone, or is where that isn't.
    case shade(CGSize, CGFloat, CGColor, CGBlendMode, above: Bool, only: Bool, inverted: Bool)
    public static func saturation(_ s: CGFloat) -> ListFilter {
        let (r, g, b): (CGFloat, CGFloat, CGFloat) = (0.2126, 0.7152, 0.0722), t = 1 - s
        return .colors([r * t + s, g * t, b * t, 0, 0, r * t, g * t + s, b * t, 0, 0, r * t, g * t, b * t + s, 0, 0, 0, 0, 0, 1, 0])
    }
    /// Changes of colours that follow each other are one: nothing is cut off at black and white between them.
    public static func joined(_ all: [ListFilter]) -> [ListFilter] {
        all.reduce(into: []) { out, one in
            guard case .colors(let b) = one, case .colors(let a)? = out.last else { return out.append(one) }
            out[out.count - 1] = .colors((0..<20).map { n in
                let (i, j) = (n / 5 * 5, n % 5)
                return (0..<4).reduce(j == 4 ? b[i + 4] : 0) { $0 + b[i + $1] * a[$1 * 5 + j] }
            })
        }
    }
    /// Black that is as opaque as a colour is light, however opaque that was; `luminance` counts what is half gone for half.
    public static var lightness: ListFilter { .colors([CGFloat](repeating: 0, count: 15) + [0.2126, 0.7152, 0.0722, 0, 0]) }
    /// It makes other colours of colours, and leaves how opaque they are.
    public var isTint: Bool { switch self { case .toLinear, .fromLinear: true; case .colors(let m): Array(m[15...]) == [0, 0, 0, 1, 0]; default: false } }
}
/// What a material makes of a colour: how light it is goes through a curve (four numbers, for 1 and its powers), what is colourful stays so by `chroma`, and `add` goes on top.
public struct ListTone {
    public var chroma: CGFloat, curve: [CGFloat], add: [CGFloat]
    public init(_ chroma: CGFloat, _ curve: [CGFloat], add: [CGFloat] = [0, 0, 0]) { (self.chroma, self.curve, self.add) = (chroma, curve, add) }
}
/// What a colour of the app's makes of glass, as a layer over what the glass is without it: how opaque it is, whether the hair around the glass has it too, what it is over a dark glass and over a light one (red, green, blue), how far from the one to the other over black, and how much farther over white, and how much is seen of the glass's own colour.
public struct ListTint {
    public var share: CGFloat, hair: Bool, low: [CGFloat], high: [CGFloat], from: CGFloat, way: CGFloat, chroma: CGFloat
    public init(share: CGFloat, hair: Bool, low: [CGFloat], high: [CGFloat], from: CGFloat, way: CGFloat, chroma: CGFloat = 0) { (self.share, self.hair, self.low, self.high, self.from, self.way, self.chroma) = (share, hair, low, high, from, way, chroma) }
}
/// Glass: a wide blur of what is below and a narrow one, how far each colour goes towards the narrow one where that is brighter (`up`) and where it is darker (`down`), the tone (whose chroma is less by `soft` the brighter it is below), how far
/// from the edge a lens bends the narrow blur and how much, the light on its edges (a line, and a glow at its top and bottom), and how dark the hair around it is at the sides and above and below: over black, and how much that changes up to white.
/// `away`: a third blur, seen from `out` farther out at the edge, that some of the colour comes from, how much of it by the brightness of the two others (as a tone's curve), and how much of that holds for the brightness too. `tint`: a colour that the app gave it.
public struct ListGlass {
    public var wide: CGFloat, narrow: CGFloat, up: CGFloat, down: CGFloat, tone: ListTone, soft: CGFloat = 0, reach: CGFloat = 11, bend: CGFloat = 54, line: CGFloat = 0.2, glow: CGFloat = 0.084, more: (CGFloat, CGFloat) = (-0.6, -0.28), side: (CGFloat, CGFloat) = (0.9, -0.585), cap: (CGFloat, CGFloat), away: (blur: CGFloat, out: CGFloat, share: [CGFloat], light: CGFloat)?, tint: ListTint?
    public init(wide: CGFloat, narrow: CGFloat, up: CGFloat, down: CGFloat, tone: ListTone, dark: Bool) { (self.wide, self.narrow, self.up, self.down, self.tone, cap) = (wide, narrow, up, down, tone, dark ? (0, 0) : (0.262, -0.161)) }
}
/// What lies over a page where that goes on under a bar. At each height what is there is blurred (`plain`), and as much as `glass` says of it is a wide blur and a narrow one (`deep`) mixed as in glass; then as much as `tone` says goes through the
/// tone. Between two stops it goes evenly from one to the other. `blurs`: the narrow ones that are made, what is between two of them is mixed of both. `share`: how much of all of it is there.
public struct ListVeil {
    public struct Stop {
        public var at: CGFloat, plain: CGFloat, deep: CGFloat, glass: CGFloat, tone: CGFloat
        public init(_ at: CGFloat, plain: CGFloat = 0, deep: CGFloat = 0, glass: CGFloat = 0, tone: CGFloat = 0) { (self.at, self.plain, self.deep, self.glass, self.tone) = (at, plain, deep, glass, tone) }
    }
    public var wide: CGFloat, up: CGFloat, down: CGFloat, tone: ListTone, share: CGFloat = 1, blurs: [CGFloat], stops: [Stop]
    /// What was `putBy` under a number: so much of its colour and so much of its light are added there in place of what the tone adds.
    public var behind: (id: UInt32, own: CGFloat, light: CGFloat)?
    public init(wide: CGFloat, up: CGFloat, down: CGFloat, tone: ListTone, blurs: [CGFloat], stops: [Stop]) { (self.wide, self.up, self.down, self.tone, self.blurs, self.stops) = (wide, up, down, tone, blurs, stops) }
}
/// A line drawn along a shape.
public struct ListLine {
    public var width: CGFloat, cap = CGLineCap.butt, join = CGLineJoin.miter, miter: CGFloat = 10, dash: [CGFloat] = [], phase: CGFloat = 0
    public init(_ width: CGFloat, cap: CGLineCap = .butt, join: CGLineJoin = .miter, miter: CGFloat = 10, dash: [CGFloat] = [], phase: CGFloat = 0) { (self.width, self.cap, self.join, self.miter, self.dash, self.phase) = (width, cap, join, miter, dash, phase) }
}
/// A font as a list names it. CoreText's are.
public protocol ListFont: AnyObject {
    /// The same for fonts that are the same but for their size.
    var listName: String { get }
    /// 0 a file, 1 the system's, 2 with one width, 3 rounded, 4 with serifs.
    var listKind: UInt32 { get }
    var listWeight: CGFloat { get }
    var listSlant: CGFloat { get }
    var listAxes: [(tag: UInt32, value: CGFloat)] { get }
    var listFile: [UInt8] { get }
    /// What a file calls it.
    var listTitle: String { get }
    /// Where the picture of an emoji is, y up from where it is written; nothing for a letter.
    func listPicture(_ text: String) -> CGRect?
}
extension ListFont { public var listTitle: String { listName } }
/// What stands for one place of the caret or more: a letter with its accents, an emoji.
public struct ListLetter { public var text: String, x: CGFloat, y: CGFloat, advance: CGFloat; public init(_ text: String, x: CGFloat, y: CGFloat, advance: CGFloat) { (self.text, self.x, self.y, self.advance) = (text, x, y, advance) } }

/// The numbers of what the system's fonts have as one glyph though it is more than one unit of a text: an emoji with all that belongs
/// to it. A letter of the system's has its own code for a number, and these lie where there are no letters.
public enum Clusters {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var texts: [String] = [], numbers: [String: CGGlyph] = [:]
    public static func number(_ s: String) -> CGGlyph {
        lock.withLock {
            if let n = numbers[s] { return n }
            guard texts.count < 0x800 else { unready("more than 2048 emoji of a line of CoreText") }
            let n = CGGlyph(0xD800 + texts.count)
            texts.append(s)
            numbers[s] = n
            return n
        }
    }
    public static func text(_ g: CGGlyph) -> String? { g & 0xF800 == 0xD800 ? lock.withLock { let i = Int(g) - 0xD800; return i < texts.count ? texts[i] : nil } : nil }
}

public final class DisplayList: @unchecked Sendable {
    fileprivate(set) var words: [UInt32] = []
    /// The fonts and pictures it names, for whoever paints it to bring along.
    fileprivate(set) var fonts: [UInt32: any ListFont] = [:], images: [UInt32: CGImage] = [:]
    private var open = 0, groups: [Int] = []
    /// Whether something in it goes beyond the colours of sRGB, which are the ones that it is painted with.
    @_spi(Modules) public private(set) var isBeyond = false
    /// What comes now is drawn by itself first: it can't be mixed with what is below all of it.
    public var isApart: Bool { !groups.isEmpty }
    public init() {}
    /// If it isn't nil nothing but letters is asked for, and of those where they have ink: all of that together, which may be `.null`.
    public var inked: CGRect?
    /// Layers written here are drawn as a context does it, and not as on a screen: pictures in its steps, and with the mean of all that a px covers.
    @_spi(Modules) public var isOfContext = false
    /// A part of another. `blend` is the word there that says how all of it is mixed with what is below, which is then left out, and so is the opacity after it unless `keeps`.
    init(_ l: DisplayList, _ part: Range<Int>, _ blend: Int? = nil, keeps: Bool = false) {
        (words, fonts, images) = (Array(l.words[part]), l.fonts, l.images)
        if let blend { words[blend - part.lowerBound] = 0; if !keeps { words[blend - part.lowerBound + 1] = Float(1).bitPattern } }
    }
    public var isEmpty: Bool { words.isEmpty }
    /// How long it is, in words of four bytes.
    public var count: Int { words.count }

    /// What is next to nothing is nothing: the same picture is then the same list, however its places were reckoned.
    private func one(_ x: CGFloat) { let f = Float(x); words.append((f.isFinite && abs(f) > 1e-9 ? min(max(f, -4e6), 4e6) : 0).bitPattern) }
    private func put(_ all: CGFloat...) { for x in all { one(x) } }
    private func put(_ r: CGRect) { put(r.origin.x, r.origin.y, r.size.width, r.size.height) }
    private func put(_ t: CGAffineTransform) { put(t.a, t.b, t.c, t.d, t.tx, t.ty) }
    private func put(_ c: CGColor) { let (r, g, b, a) = c.rgba; if !isBeyond, min(r, g, b) < -0.001 || max(r, g, b) > 1.001 { isBeyond = true }; put(r, g, b, a) }
    private func put(_ rule: CGPathFillRule) { words.append(rule == .evenOdd ? 1 : 0) }
    private func put(_ blend: CGBlendMode) { words.append(UInt32(blend.rawValue)) }
    private func put(_ bytes: [UInt8]) {
        var i = 0
        words.reserveCapacity(words.count + bytes.count / 4 + 1)
        while i + 4 <= bytes.count { words.append(UInt32(bytes[i]) | UInt32(bytes[i + 1]) << 8 | UInt32(bytes[i + 2]) << 16 | UInt32(bytes[i + 3]) << 24); i += 4 }
        if i < bytes.count { var w: UInt32 = 0; for k in i..<bytes.count { w |= UInt32(bytes[k]) << UInt32(8 * (k - i)) }; words.append(w) }
    }
    private func put(_ s: Outline) {
        switch s {
        case .rect(let r): words.append(0); put(r)
        case .rounded(let r, let radii, let smooth): words.append(1); put(r); for x in radii { put(x) }; words.append(smooth ? 1 : 0)
        case .ellipse(let r): words.append(2); put(r)
        case .path(let p):
            var kinds: [UInt8] = [], points: [CGPoint] = []
            // A curve or a line that nothing begins starts where the last one ended.
            var fresh = true, start = CGPoint.zero
            for step in p.steps {
                if fresh { if case .move = step {} else if case .close = step { continue } else { kinds.append(0); points.append(start) }; fresh = false }
                switch step {
                case .move(let p): kinds.append(0); points.append(p); start = p
                case .line(let p): kinds.append(1); points.append(p)
                case .quad(let p, let c): kinds.append(2); points += [c, p]
                case .curve(let a, let b, let p): kinds.append(3); points += [a, b, p]
                case .close: kinds.append(4); fresh = true
                }
            }
            words += [3, UInt32(kinds.count), UInt32(points.count)]
            put(kinds)
            for p in points { put(p.x, p.y) }
        }
    }
    private func put(_ ink: Ink, _ smooth: Bool) {
        let kind = words.count
        defer { if !smooth { words[kind] |= 0x100 } }
        func rest(_ stops: [Ink.Stop], _ before: Bool, _ after: Bool, _ t: CGAffineTransform) {
            put(t)
            words += [(before ? 1 : 0) | (after ? 2 : 0), UInt32(stops.count)]
            for s in stops { put(s.at); put(s.color) }
        }
        switch ink {
        case .color(let c): if let (i, t) = c.pattern?.picture { return put(.tiles(i, t), smooth) }; words.append(0); put(c)
        case .linear(let stops, let a, let b, let before, let after, let t): words.append(1); put(a.x, a.y, b.x, b.y); rest(stops, before, after, t)
        case .radial(let stops, let a, let r, let b, let s, let before, let after, let t): words.append(2); put(a.x, a.y, r); put(b.x, b.y, s); rest(stops, before, after, t)
        case .angular(let stops, let c, let from, let t): words.append(3); put(c.x, c.y, from); rest(stops, true, true, t)
        case .tiles(let image, let t): words += [4, name(image), ListSampling.steps.number]; put(t)
        case .below(let filters, let room): words.append(5); put(filters); put(room)
        }
    }
    private func put(_ all: [ListFilter]) {
        words.append(UInt32(all.count))
        for one in all {
            switch one {
            case .blur(let s): words.append(0); put(s)
            case .colors(let m):
                words.append(1)
                for x in m { put(x) }
                // The most and the least that a row makes of colours from 0 to 1.
                for r in 0..<3 where m.count >= 15 { let row = m[5 * r..<5 * r + 3], more = m[5 * r + 4]; if row.reduce(more, { $0 + max(0, $1) }) > 1.001 || row.reduce(more, { $0 + min(0, $1) }) < -0.001 { isBeyond = true } }
            case .shadow(let by, let s, let c): words.append(2); put(by.width, by.height, s); put(c)
            case .luminance: words.append(3)
            case .tone(let t): words.append(4); put(t)
            case .threshold(let a, let b): words.append(5); put(a, b)
            case .toLinear: words.append(6)
            case .fromLinear: words.append(7)
            case .firmBlur(let s): words.append(9); put(s)
            case .withAlpha: words.append(10)
            case .withoutAlpha: words.append(11)
            case .shade(let by, let s, let c, let blend, let above, let only, let inverted): words.append(8); put(by.width, by.height, s); put(c); put(blend); words.append((above ? 1 : 0) | (only ? 2 : 0) | (inverted ? 4 : 0))
            }
        }
    }
    private func put(_ t: ListTone) { put(t.chroma); for x in t.curve { put(x) }; for x in t.add { put(x) } }
    private func op(_ code: UInt32, _ body: () -> Void) {
        words += [code, 0]
        let from = words.count
        body()
        words[from - 1] = UInt32(words.count - from)
    }
    private func name(_ image: CGImage) -> UInt32 { let id = image.listNumber; images[id] = image; if image.kind.isBeyond { isBeyond = true }; return id }

    /// Somebody who wants to know where things are as they are drawn.
    public private(set) var follower: AnyObject?
    private var stands: [(CGAffineTransform, CGFloat)] = []
    public func follow(_ f: AnyObject) { (follower, stands) = (f, [(.identity, 1)]) }
    /// From the space that is here now to that of the list, and how opaque it is, for who follows it.
    public var standing: (CGAffineTransform, CGFloat) { stands.last ?? (.identity, 1) }
    private func stand(_ share: CGFloat = 1) { if let (t, k) = stands.last { stands.append((t, k * share)) } }

    public func save() { open += 1; stand(); op(1) {} }
    public func restore() { open -= 1; if stands.count > 1 { stands.removeLast() }; if groups.last == open { groups.removeLast() }; op(2) {} }
    public func transform(_ t: CGAffineTransform) { if !t.isIdentity { if let n = stands.last { stands[stands.count - 1].0 = t.concatenating(n.0) }; op(3) { put(t) } } }
    /// What comes now is turned over from side to side in this room.
    public func mirror(in r: CGRect) { transform(CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: r.minX + r.maxX, ty: 0)) }
    public func clip(_ s: Outline, _ rule: CGPathFillRule = .winding, smooth: Bool = true) { op(4) { put(rule); if !smooth { words[words.count - 1] |= 0x100 }; put(s) } }
    /// What follows until `restore` is drawn by itself, and laid down as a whole.
    public func layer(opacity: CGFloat = 1, blend: CGBlendMode = .normal, bounds: CGRect? = nil, filters: [ListFilter] = []) { groups.append(open); open += 1; stand(opacity); op(5) { put(blend); put(opacity); words.append(bounds == nil ? 0 : 1); if let bounds { put(bounds) }; put(filters) } }
    /// What follows until `restore` is drawn on a picture with these bounds, and that is laid down through a matrix of three rows.
    public func turned(_ bounds: CGRect, _ m: [CGFloat], smooth: Bool = true) { groups.append(open); open += 1; stand(); op(6) { put(bounds); for x in m { put(x) }; words.append(smooth ? 1 : 0) } }
    public func backdrop(_ filters: [ListFilter], in s: Outline, _ rule: CGPathFillRule = .winding) { op(7) { put(filters); put(rule); put(s) } }
    public func glass(_ g: ListGlass, in s: Outline) {
        op(14) {
            put(g.wide, g.narrow, g.up, g.down, g.tone.chroma, g.soft)
            for x in g.tone.curve + g.tone.add { put(x) }
            put(g.reach, g.bend, g.line, g.glow, g.more.0, g.more.1, g.side.0, g.side.1, g.cap.0, g.cap.1)
            words.append((g.away == nil ? 0 : 1) | (g.tint == nil ? 0 : 2))
            if let a = g.away { put(a.blur, a.out); for x in a.share { put(x) }; put(a.light) }
            if let t = g.tint { put(t.share); words.append(t.hair ? 1 : 0); for x in t.low + t.high { put(x) }; put(t.from, t.way, t.chroma) }
            put(s)
        }
    }
    /// Keeps what is painted there so far for a veil to come, over `c` where that is seen through, and blurred.
    public func putBy(_ id: UInt32, _ r: CGRect, over c: CGColor, blur: CGFloat) { op(22) { words.append(id); put(r.minX, r.minY, r.width, r.height); let c = c.rgba; put(c.0, c.1, c.2, blur) } }
    public func veil(_ v: ListVeil, in r: CGRect) {
        op(17) {
            put(r.minX, r.minY, r.width, r.height, v.wide, v.up, v.down, v.tone.chroma)
            for x in v.tone.curve + v.tone.add { put(x) }
            put(v.share)
            words.append(v.behind?.id ?? 0); put(v.behind?.own ?? 0, v.behind?.light ?? 0)
            words.append(UInt32(v.blurs.count))
            for b in v.blurs { put(b) }
            words.append(UInt32(v.stops.count))
            for s in v.stops { put(s.at, s.plain, s.deep, s.glass, s.tone) }
        }
    }
    public func fill(_ s: Outline, _ ink: Ink, rule: CGPathFillRule = .winding, blend: CGBlendMode = .normal, opacity: CGFloat = 1, smooth: Bool = true) { op(8) { put(rule); put(blend); put(opacity); put(ink, smooth); put(s) } }
    public func stroke(_ s: Outline, _ ink: Ink, _ line: ListLine, blend: CGBlendMode = .normal, opacity: CGFloat = 1, smooth: Bool = true) {
        guard line.width > 0 else { return }
        let s = line.dash.isEmpty ? s : .path(s.path)
        op(9) {
            put(line.width, line.miter)
            words += [UInt32(line.cap.rawValue), UInt32(line.join.rawValue)]
            put(line.phase)
            words.append(UInt32(line.dash.count))
            for x in line.dash { put(x) }
            put(blend); put(opacity); put(ink, smooth); put(s)
        }
    }
    /// `hollow` leaves out what lies under the shape.
    /// What falls into a hole with this edge: dark all around it, as far as four sigmas from its box. Who wants it within something clips.
    public func shade(around s: Outline, _ by: CGSize, sigma: CGFloat, _ c: CGColor) { op(10) { put(by.width, by.height, sigma); put(c); words.append(2); put(CGPathFillRule.winding); put(s) } }
    public func shadow(_ s: Outline, _ by: CGSize, sigma: CGFloat, _ c: CGColor, hollow: Bool = false, rule: CGPathFillRule = .winding) { op(10) { put(by.width, by.height, sigma); put(c); words.append(hollow ? 1 : 0); put(rule); put(s) } }
    /// What of a picture is shown where what lies between its edges is stretched to so many of its px: from the middle of the first one to that of the last, so that they get no wider at the ends.
    @_spi(Modules) public static func stretched(_ from: CGRect, of whole: CGRect, to s: CGSize) -> CGRect {
        func cut(_ part: CGFloat, _ all: CGFloat, _ to: CGFloat) -> CGFloat { part > 1 && part < all && abs(to - part) > 0.01 ? 0.5 : 0 }
        return from.insetBy(dx: cut(from.width, whole.width, s.width), dy: cut(from.height, whole.height, s.height))
    }
    /// `from` counts in px of the image. With a `tint` only the image's opacity counts. `larger` is for a picture that doesn't get smaller, if that goes another way. With `beyond` it goes on past its edges with its last px, for a clip that lies on them and makes them smooth by itself.
    public func image(_ image: CGImage, from: CGRect? = nil, to: CGRect, by way: ListSampling = .linear, larger: ListSampling? = nil, blend: CGBlendMode = .normal, opacity: CGFloat = 1, tint: CGColor? = nil, smooth: Bool = true, beyond: Bool = false) {
        let isWhole = from == nil, from = from ?? CGRect(x: 0, y: 0, width: image.width, height: image.height)
        guard !from.isEmpty, !to.isEmpty else { return }
        var way = way, larger = larger, smooth = smooth
        if isOfContext {
            // There an edge between two px is smooth, and a whole picture of a layer is cut off by its own room as well.
            if !smooth, isWhole { save(); clip(.rect(to)); defer { restore() }; return self.image(image, from: from, to: to, by: way, larger: larger, blend: blend, opacity: opacity, tint: tint, beyond: beyond) }
            smooth = true
            if case .linear = way { way = .weighed } else if case .halves = way { way = .weighed }
            if case .linear? = larger { larger = .weighed }
        }
        op(11) {
            words.append(name(image)); put(from); put(to)
            words.append(way.number | (smooth ? 0 : 0x100) | (beyond ? 0x200 : 0) | (larger.map { ($0.number + 1) << 16 } ?? 0))
            if case .halves(let further) = way { put(further) }
            put(blend); put(opacity)
            words.append(tint == nil ? 0 : 1)
            if let tint { put(tint) }
        }
    }
    /// How letters stand, until `restore` or until it is said anew: at the nearest px as on an iPhone, where their pens are, or on whole px however small they are.
    public enum Stand: UInt32, Sendable { case near, exact, whole }
    /// `fine`: how many px a unit has here in the picture that a layer keeps of what comes now. Letters stand on those px, and are laid down with them.
    public func stand(_ how: Stand, fine: CGFloat = 0) { op(21) { words.append(how.rawValue); put(fine) } }
    /// What a layer draws, which stands on the px of its own picture.
    @_spi(Modules) public func kept(fine: CGFloat, _ body: () -> Void) {
        let from = words.count
        save()
        stand(.near, fine: fine)
        let begun = words.count
        body()
        let isNothing = words.count == begun
        restore()
        if isNothing { words.removeLast(words.count - from) }
    }
    public func letters(_ font: any ListFont, size: CGFloat, _ all: [ListLetter], _ ink: Ink, line: CGFloat? = nil, blend: CGBlendMode = .normal, opacity: CGFloat = 1, smooth: Bool = true) {
        var letters: [ListLetter] = [], pictures: [ListLetter] = []
        for one in all where !one.text.isEmpty {
            guard let b = font.listPicture(one.text) else { letters.append(one); continue }
            // What is an emoji here may be no more than a sign to the font that has it.
            pictures.append(ListLetter(one.text.utf16.count == 1 ? one.text + "\u{FE0F}" : one.text, x: one.x + b.minX, y: one.y - b.minY, advance: b.width))
        }
        if !letters.isEmpty { self.letters(font, size, letters, ink, line, false, blend, opacity, smooth) }
        if !pictures.isEmpty { self.letters(font, size, pictures, ink, line, true, blend, opacity, true) }
    }
    /// `pictures`: each is in a square whose left end and foot are at its place, and which is as wide as it is.
    private func letters(_ font: any ListFont, _ size: CGFloat, _ all: [ListLetter], _ ink: Ink, _ line: CGFloat?, _ pictures: Bool, _ blend: CGBlendMode, _ opacity: CGFloat, _ smooth: Bool) {
        op(12) {
            words.append(number(font)); put(size)
            words.append((font.listKind == 0 ? 0 : 1) | (line == nil ? 0 : 2) | (pictures ? 4 : 0))
            if let line { put(line) }
            put(blend); put(opacity); put(ink, smooth)
            words.append(UInt32(all.count))
            var text: [UInt8] = []
            for one in all { let bytes = Array(one.text.utf8); words.append(UInt32(bytes.count)); put(one.x, one.y, one.advance); text += bytes }
            put(text)
        }
    }
    public func glyphs(_ font: any ListFont, size: CGFloat, _ all: [(CGGlyph, CGPoint)], _ ink: Ink, blend: CGBlendMode = .normal, opacity: CGFloat = 1, smooth: Bool = true) {
        guard !all.isEmpty else { return }
        op(13) { words.append(number(font)); put(size); put(blend); put(opacity); put(ink, smooth); words.append(UInt32(all.count)); for (g, p) in all { words.append(UInt32(g)); put(p.x, p.y) } }
    }
    private func number(_ font: any ListFont) -> UInt32 { let id = Painter.number(font.listName); fonts[id] = font; return id }
    /// Another list, painted here.
    public func append(_ other: DisplayList) {
        if other.open != 0 { unready("a part of a drawing that doesn't end") }
        save()
        words += other.words
        fonts.merge(other.fonts) { a, _ in a }
        images.merge(other.images) { a, _ in a }
        if other.isBeyond { isBeyond = true }
        restore()
    }

    /// Another whose parts are faint each by itself, where they lie over each other too. Something that sees through what is behind it can't be: then all of it is faint as one.
    public func append(_ other: DisplayList, each share: CGFloat) {
        guard share < 1 else { return append(other) }
        let first = words.count, had = open
        append(other)
        // After the `save` that is around it
        var i = first + 2, inside = [false]
        func faint(_ at: Int) { words[i + 2 + at] = (Float(bitPattern: words[i + 2 + at]) * Float(share)).bitPattern }
        while i < words.count {
            let code = words[i], n = Int(words[i + 1]), isIn = inside.last!
            switch code {
            case 1: inside.append(isIn)
            case 2: if inside.count > 1 { inside.removeLast() }
            case 5: if !isIn { faint(1) }; inside.append(true)
            case 6: inside.append(isIn)
            case 7, 14:
                guard !isIn else { break }
                words.removeSubrange(first...)
                open = had
                layer(opacity: share)
                append(other)
                return restore()
            case 8: if !isIn { faint(2) }
            case 9: if !isIn { faint(7 + Int(words[i + 7])) }
            case 10: if !isIn { faint(6) }
            case 11: if !isIn { faint(11) }
            case 12: if !isIn { faint(words[i + 4] & 2 == 0 ? 4 : 5) }
            case 13: if !isIn { faint(3) }
            default: break
            }
            i += 2 + n
        }
    }

    /// Another whose parts go through filters, each by itself: a shadow of one falls on those below it.
    public func append(_ other: DisplayList, each share: CGFloat, _ filters: [ListFilter]) {
        guard !filters.isEmpty else { return append(other, each: share) }
        if other.open != 0 { unready("a part of a drawing that doesn't end") }
        fonts.merge(other.fonts) { a, _ in a }
        images.merge(other.images) { a, _ in a }
        if other.isBeyond { isBeyond = true }
        // What is said of the place and the clip of what comes now, for each `save` that is open.
        var said: [[UInt32]] = [[]], i = 0
        while i < other.words.count {
            let code = other.words[i], from = i
            i += 2 + Int(other.words[i + 1])
            switch code {
            case 1: said.append([])
            case 2: if said.count > 1 { said.removeLast() }
            case 3, 4: said[said.count - 1] += other.words[from..<i]
            default:
                if code == 5 || code == 6 {
                    var deep = 1
                    while deep > 0 {
                        let c = other.words[i]
                        if c == 1 || c == 5 || c == 6 { deep += 1 } else if c == 2 { deep -= 1 }
                        i += 2 + Int(other.words[i + 1])
                    }
                } else if code == 15 {
                    // Two ways to go on, of which the painter takes one
                    i += Int(other.words[i - 1])
                    i += 2 + Int(other.words[i + 1])
                    i += Int(other.words[i - 1])
                }
                layer(opacity: share, filters: filters)
                for s in said { words += s }
                words += other.words[from..<i]
                restore()
            }
        }
    }

    /// A part of another, as it is there: who takes it in parts takes all of it in the end.
    public func append(_ other: DisplayList, from: Int, to: Int) {
        if from == 0 {
            if other.open != 0 { unready("a part of a drawing that doesn't end") }
            if !other.fonts.isEmpty { fonts.merge(other.fonts) { a, _ in a } }
            if !other.images.isEmpty { images.merge(other.images) { a, _ in a } }
        }
        if from < to { words += other.words[from..<to] }
        if other.isBeyond { isBeyond = true }
    }

    /// One of two lists, by how bright it is there before either is painted: the painter alone knows.
    public func byLight(in r: CGRect, over limit: CGFloat, _ bright: DisplayList, else dark: DisplayList) {
        op(15) { put(r); put(limit); words.append(0) }
        let first = words.count
        append(bright)
        op(16) { words.append(0) }
        let second = words.count
        words[first - 1] = UInt32(second - first)
        append(dark)
        words[second - 1] = UInt32(words.count - second)
    }

    /// A glyph of a shaped text: the byte where its cluster starts, how far the pen goes on after it, and how far from the pen it is, y up.
    public struct Shaped { public var glyph: CGGlyph, byte: Int, advance: CGFloat, x: CGFloat, y: CGFloat }
    /// The glyphs that a text gets in a font that has a file, left to right, with these features besides the usual ones.
    public static func shape(_ font: any ListFont, size: CGFloat, _ features: [(tag: UInt32, value: UInt32)], _ text: String) -> [Shaped] {
        let id = introduced(font)
        var problem = "", ask = Painter.four(id) + Painter.four(Float(size).bitPattern) + Painter.four(UInt32(features.count))
        for f in features { ask += Painter.four(f.tag) + Painter.four(f.value) }
        guard let a = Painter.ask(.shape, ask + Array(text.utf8), problem: &problem) else { unready("the glyphs of a text: \(problem)") }
        func number(_ at: Int) -> CGFloat { CGFloat(Float(bitPattern: Painter.number(a, at))) }
        return stride(from: 0, to: a.count, by: 20).map { Shaped(glyph: CGGlyph(truncatingIfNeeded: Painter.number(a, $0)), byte: Int(Painter.number(a, $0 + 4)), advance: number($0 + 8), x: number($0 + 12), y: number($0 + 16)) }
    }
    /// The level of each UTF-16 unit of a paragraph, odd for what goes to the left; above its eight bits, what is written there instead.
    public static func levels(_ units: [UInt16], _ way: UInt32) -> [UInt32] {
        var problem = ""
        guard let a = Painter.ask(.levels, Painter.four(way) + Array(String(decoding: units, as: UTF16.self).utf8), problem: &problem), a.count == units.count * 4 else { unready("the way that words go: \(problem)") }
        return stride(from: 0, to: a.count, by: 4).map { Painter.number(a, $0) }
    }
    /// The number of a font that the painter knows: it gets to know them with lists.
    private static func introduced(_ font: any ListFont) -> UInt32 {
        let list = DisplayList(), id = list.number(font)
        if !Painter.knows(id) { _ = list.image(width: 1, height: 1, scale: 1) }
        return id
    }
    /// A picture that is a letter, in the middle of a square a fifth larger than `size`.
    func pictures(_ font: any ListFont, _ text: String, _ size: CGFloat) { letters(font, size, [ListLetter(text, x: size / 10, y: size * 1.1, advance: size)], .color(.black), nil, true, .normal, 1, true) }
    /// The shapes of letters as they are drawn, y up, each as wide as it says unless that is 0; nothing for one that is a picture.
    static func clusters(_ font: any ListFont, size: CGFloat, _ all: [(text: String, wide: CGFloat)]) -> [CGPath?] {
        var problem = ""
        let ask = Painter.four(introduced(font)) + Painter.four(Float(size).bitPattern) + Painter.four(UInt32(all.count)) + all.flatMap { Painter.four(Float($0.wide).bitPattern) } + all.flatMap { Array($0.text.utf8) + [0xFF] }
        guard let a = Painter.ask(.clusters, ask, problem: &problem) else { unready("the shapes of letters: \(problem)") }
        var at = 0
        return all.map { _ in
            if Painter.number(a, at) == .max { at += 4; return nil }
            return shape(a, &at)
        }
    }
    /// How many words, and the steps in them.
    private static func shape(_ a: [UInt8], _ at: inout Int) -> CGPath {
        func word() -> UInt32 { at += 4; return Painter.number(a, at - 4) }
        func point() -> CGPoint { let x = CGFloat(Float(bitPattern: word())); return CGPoint(x: x, y: CGFloat(Float(bitPattern: word()))) }
        let p = CGMutablePath(), end = Int(word()) * 4 + at
        while at < end {
            switch word() {
            case 0: p.move(to: point())
            case 1: p.addLine(to: point())
            case 2: let c = point(); p.addQuadCurve(to: point(), control: c)
            case 3: let c = point(), d = point(); p.addCurve(to: point(), control1: c, control2: d)
            default: p.closeSubpath()
            }
        }
        return p
    }
    /// The shapes of glyphs of a font, y up. In a font of the system a glyph is a letter, and `wide` says how wide each is.
    public static func outlines(_ font: any ListFont, size: CGFloat, _ glyphs: [CGGlyph], wide: [CGFloat]? = nil) -> [CGPath] {
        let id = introduced(font)
        var problem = ""
        let ask = Painter.four(id) + Painter.four(Float(size).bitPattern) + glyphs.enumerated().flatMap { i, g in Painter.four(UInt32(g)) + (wide.map { Painter.four(Float($0[i]).bitPattern) } ?? []) }
        guard let a = Painter.ask(.outlines, ask, problem: &problem) else { unready("the shapes of glyphs: \(problem)") }
        var at = 0
        return glyphs.map { _ in shape(a, &at) }
    }

    // MARK: To pixels

    /// The bytes for `width` by `height` px.
    func bytes(_ width: Int, _ height: Int, scale: CGFloat, opaque: Bool, bringing fonts: [UInt32: any ListFont]) -> [UInt8] {
        if open != 0 { unready("a drawing that doesn't end") }
        let whole = DisplayList()
        whole.words = [0x4C53_4F49, 1, UInt32(width), UInt32(height), Float(scale).bitPattern, opaque ? 1 : 0]
        for (id, f) in fonts {
            whole.op(20) {
                whole.words += [id, f.listKind]
                whole.put(f.listWeight, f.listSlant)
                whole.words.append(UInt32(f.listAxes.count))
                for a in f.listAxes { whole.words.append(a.tag); whole.put(a.value) }
                let file = f.listFile
                whole.words.append(UInt32(file.count))
                whole.put(file)
            }
        }
        let all = [whole.words, words]
        return [UInt8](unsafeUninitializedCapacity: (all[0].count + all[1].count) * 4) { to, made in
            for part in all { part.withUnsafeBytes { if let from = $0.baseAddress { (UnsafeMutableRawPointer(to.baseAddress!) + made).copyMemory(from: from, byteCount: $0.count); made += $0.count } } }
        }
    }
    /// Whether a picture of it would be the same as that of another one.
    public func isSame(as other: DisplayList) -> Bool { words == other.words }
    /// Where another list begins to be another, for who looks for a fault.
    public func difference(_ other: DisplayList) -> String { let i = zip(words, other.words).enumerated().first { $0.element.0 != $0.element.1 }?.offset ?? min(words.count, other.words.count); return "\(i) of \(words.count) and \(other.words.count)" }
    /// Shows it to whoever looks at the screen of `blinkrun ios run`.
    public func show(width: Int, height: Int) { Painter.show(self, width, height) }
    public func image(width: Int, height: Int, scale: CGFloat, opaque: Bool = false) -> CGImage {
        CGImage(painted: Painter.paint(self, width, height, scale, opaque), width: width, height: height)
    }
    /// One that lies in a space of its own, with twice as much room for each colour if it is `wide`.
    @_spi(Modules) public func image(width: Int, height: Int, opaque: Bool, wide: Bool, _ space: CFString) -> CGImage {
        var k = wide ? PixelKind.drawn(opaque: opaque, wide: true) : PixelKind(bits: 8, each: 32, info: CGBitmapInfo(rawValue: (opaque ? CGImageAlphaInfo.noneSkipLast : .premultipliedLast).rawValue), space: nil)
        k.space = CGColorSpace(name: space)
        return CGImage(painted: Painter.paint(self, width, height, 1, opaque), width: width, height: height, k)
    }
}
