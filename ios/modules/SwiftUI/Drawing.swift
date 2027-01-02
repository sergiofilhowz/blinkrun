@_spi(Modules) import UIKit

// How a tree looks: its boxes write themselves into a list, in the space of the view they are on, where they were last put.

/// What is written to, and what of it can be seen.
@MainActor struct Pen {
    var list: DisplayList
    let scale: CGFloat
    /// The part of the view that isn't cut off: rows outside of it aren't written.
    var seen: CGRect?
    /// What the view that is being written says and hasn't come to yet.
    var node: Node?
    /// The moves of the symbol that is being written
    var moving: SymbolMoving?
    /// Whether what is written now is a gradient alone that something is cut out of.
    var isCut = false
    /// Whether what is below can't be seen: in a `drawingGroup`.
    var isAlone = false
    /// How far a glass that is written has come, and how.
    var onGlass: (way: GlassWay, part: CGFloat, goes: Bool)?
    /// Where its glass is then, if not under it, and how much of its tint it has.
    var glassAt: CGRect?, glassTint: CGFloat?
    /// How opaque the container of glass is that is being written: what fades things in it doesn't fade the glasses.
    var pool: CGFloat?
    /// How opaque each thing is put down. What fades a group fades each part of it by itself, unless something makes them one.
    var fade: CGFloat = 1
    /// How far each thing is blurred: each by itself as well, unless something makes them one.
    var smear: (far: CGFloat, isOpaque: Bool)?
    /// The changes of colours around what is written, from the inside out: they are made at once with its own, and by each thing for itself.
    var tints: [ListFilter] = []
    func cut(_ b: Box) {
        var one = b, p = self
        while one.inside.count == 1 { one = one.inside[0] }
        p.isCut = (one.node as? any Leafy)?.leaf is AngularGradient
        b.write(p)
    }
    /// The parts as one: faded together.
    func layer(blend: CGBlendMode = .normal, filters: [ListFilter] = [], bounds: CGRect? = nil, _ body: (Pen) -> Void) {
        var p = self
        p.fade = 1
        p.tints = []
        let filters = tints.isEmpty ? filters : ListFilter.joined(filters + tints)
        if let s = smear, !s.isOpaque { list.layer(opacity: fade, blend: blend, bounds: bounds, filters: filters + [.blur(s.far)]); p.smear = nil } else { list.layer(opacity: fade, blend: blend, bounds: bounds, filters: filters) }
        body(p)
        list.restore()
    }
    /// One thing alone.
    func one(_ body: (Pen) -> Void) { if fade < 1 || smear?.isOpaque == false || !tints.isEmpty { layer(body) } else { body(self) } }
    /// Half a px goes up, whatever the last digits of its sum are.
    func snap(_ v: CGFloat) -> CGFloat { (v * scale + 1e-4).rounded() / scale }
    /// To whole px, as the system puts everything that has edges.
    func snap(_ r: CGRect) -> CGRect { guard r.width.isFinite, r.height.isFinite else { return r }; let x = snap(r.minX), y = snap(r.minY); return CGRect(x: x, y: y, width: snap(r.maxX) - x, height: snap(r.maxY) - y) }
}

// MARK: Inks

/// What a style comes to where it is used.
struct Dye {
    enum Own { case color(CGColor), room((CGRect) -> Ink), material([ListFilter]) }
    var own: Own, opacity: CGFloat = 1, blend = BlendMode.normal, shadows: [ShadowStyle] = []
    /// A net of colours ends where its room does: of a line along the edge only the inner half is there.
    var ends = false
    /// A gradient is a layer of its own where it fills a box or an ellipse, and is drawn by another hand along lines, in letters and in other shapes: in 8 straight steps from colour to colour, and a turn around a point isn't stretched to the room there.
    /// Where something is cut out of a turn (`isCut`) it is the layer's but for that.
    var apart: ((CGRect, Bool) -> Ink)?
    /// In letters a turn is stretched all the same, to what they cover.
    var written: ((CGRect) -> Ink)?
    /// What shapes have instead, where that isn't what words have: the levels on a material.
    var shape: [ListFilter]?
    func ink(_ r: CGRect, isCut: Bool = false) -> Ink { if let apart { apart(r, isCut) } else { layer(r) } }
    func words(_ r: CGRect) -> Ink { written?(r) ?? ink(r) }
    func layer(_ r: CGRect) -> Ink {
        switch own {
        case .color(let c): return .color(opacity == 1 ? c : c.copy(alpha: c.alpha * opacity)!)
        case .room(let f): return f(r)
        case .material(let all): return .below(all, r)
        }
    }
    /// How opaque it is laid down: a colour has that in it.
    var share: CGFloat { if case .color = own { 1 } else { opacity } }
    /// Whether it changes with the room that it is in.
    var isSpread: Bool { if case .room = own { true } else { false } }
    /// The one colour of it, for what takes no other: the tint of a picture.
    var color: CGColor? { if case .color(let c) = own { c.copy(alpha: c.alpha * opacity) } else { nil } }
}
/// A style some levels below another one: secondary, tertiary.
struct Deeper: ShapeStyle {
    let level: Int, of: [any ShapeStyle]
    /// Said by name around what is drawn, `.foregroundStyle(.secondary)`: who says a name within that starts anew from the same ink.
    var isNamed = false
    /// `.secondary` by its name, and `.placeholder`, which is the same
    static func named(_ s: any ShapeStyle) -> Int? {
        switch s {
        case let a as AnyShapeStyle: named(a.own)
        case let h as HierarchicalShapeStyle: h.level
        case is PlaceholderTextShapeStyle: 1
        case let d as Deeper: d.of.first is HierarchicalShapeStyle ? d.level : nil
        default: nil
        }
    }
    /// `.red.secondary`. A level is said once: `.red.secondary.tertiary` is `.red.tertiary`.
    static func said(_ level: Int, of one: any ShapeStyle) -> Self {
        switch one {
        case let a as AnyShapeStyle: said(level, of: a.own)
        case let d as Deeper: Self(level: level, of: d.of)
        case is HierarchicalShapeStyle, is PlaceholderTextShapeStyle: Self(level: level, of: [HierarchicalShapeStyle.primary])
        default: Self(level: level, of: [one])
        }
    }
}
protocol Changed { var base: any ShapeStyle { get }; var change: (name: String, values: [any Sendable]) { get } }
extension ChangedStyle: Changed { var base: any ShapeStyle { own }; var change: (name: String, values: [any Sendable]) { (name, values) } }

extension EnvironmentValues {
    /// What `foregroundStyle` said, for each level that it said something for.
    var foregrounds: [any ShapeStyle] { told["inSegment"] != nil ? [Color(uiColor: segmentInk)] : told["foregroundStyle"]?.compactMap { $0 as? any ShapeStyle } ?? [] }
    var tint_: any ShapeStyle { told["tint"]?.first as? any ShapeStyle ?? Color.accentColor }
    /// How things are where this holds, for what UIKit is asked.
    var traits: UITraitCollection { UITraitCollection.current.modifyingTraits { $0.userInterfaceStyle = colorScheme == .dark ? .dark : .light; $0.displayScale = displayScale; $0[UITraitAccessibilityContrast.self] = colorSchemeContrast == .increased ? .high : .normal; for b in bridges.values { b(&$0) } } }

    /// What `.foregroundStyle(.secondary)` says here: a paler first, whatever was said for the second level.
    func named(_ level: Int) -> Deeper {
        let first = foregrounds.first
        if let d = first as? Deeper, d.isNamed { return Deeper(level: level, of: d.of, isNamed: true) }
        return Deeper(level: level, of: first.map { [$0] } ?? [], isNamed: true)
    }
    private func changed(_ c: any Changed, _ base: Dye) -> Dye {
        var d = base
        switch c.change.name {
        case "opacity": d.opacity *= CGFloat(c.change.values[0] as! Double)
        case "blendMode": d.blend = c.change.values[0] as! BlendMode
        // Its places are those of a room that the app says, as the shape has it.
        case "in": if case .room(let f) = d.own { let all = c.change.values[0] as! CGRect; d.own = .room { r in f(all.offsetBy(dx: r.minX, dy: r.minY)) } }
        default: d.shadows.append(c.change.values[0] as! ShadowStyle)
        }
        return d
    }
    func dye(_ s: any ShapeStyle) -> Dye {
        func plain(_ c: UIColor) -> Dye { Dye(own: .color(c.resolvedColor(with: traits).cgColor)) }
        /// A level of the words that nobody gave another ink.
        func words(_ level: Int) -> Dye {
            guard let m = backgroundMaterial else { return plain(Self.words[min(4, level)]) }
            let dark = colorScheme == .dark, shape = Looks.lit([.fill, .secondFill, .thirdFill][min(2, level)], on: m.level, dark: dark)
            // The first is nearly the same on all of them.
            return level == 0 ? Dye(own: .color(CGColor(gray: dark ? 0.971 : 0.033, alpha: 1)), shape: shape) : Dye(own: .material(Looks.lit([.second, .third, .fourth, .thirdFill][min(4, level) - 1], on: m.level, dark: dark)), shape: shape)
        }
        switch s {
        case let c as Color: return Dye(own: .color(c.seen(in: self)))
        case let c as Color.Resolved: return Dye(own: .color(c.cgColor))
        case let a as AnyShapeStyle: return dye(a.own)
        case let c as any Changed: return changed(c, dye(c.base))
        case is ForegroundStyle: return dye(Deeper(level: 0, of: foregrounds))
        // What is filled with `.secondary` has the second of several that were said, and the last one for all levels below.
        case let h as HierarchicalShapeStyle: return foregrounds.count > 1 ? dye(foregrounds[min(h.level, foregrounds.count - 1)]) : dye(named(h.level))
        case let d as Deeper:
            // What is said in a row of a list is black made paler, elsewhere the words' own colours.
            guard let first = d.of.first ?? (told["inList"] != nil && told["inHead"] == nil ? Color(uiColor: .label) : nil) else { return words(d.level) }
            if d.level < d.of.count { return dye(d.of[d.level]) }
            switch first {
            case is ForegroundStyle: return foregrounds.count > 1 ? dye(foregrounds[min(d.level, foregrounds.count - 1)]) : dye(Deeper(level: d.level, of: foregrounds))
            // A level is said once: `.secondary.tertiary` is the third.
            case is HierarchicalShapeStyle: return dye(HierarchicalShapeStyle(level: d.level))
            case is PlaceholderTextShapeStyle: return dye(HierarchicalShapeStyle(level: max(d.level, 1)))
            case let c as Color where c.own == .primary || c.own == .secondary: return plain(Self.words[min(4, max(d.level, c.own == .primary ? 0 : 1))])
            case let b as Deeper: return dye(Deeper(level: d.level + b.level, of: b.of))
            case let a as AnyShapeStyle: return dye(Deeper(level: d.level, of: [a.own]))
            // A level that was said below the change is counted with this one.
            case let c as any Changed: return changed(c, dye(Deeper(level: d.level, of: [c.base])))
            // The system's own, each with its name
            case is BackgroundStyle where told["backgroundStyle"] == nil: return plain(Self.grounds[min(4, d.level)])
            case is FillShapeStyle: return plain([UIColor.systemFill, .secondarySystemFill, .tertiarySystemFill, .quaternarySystemFill][min(3, d.level)])
            default: break
            }
            var under = dye(first)
            under.opacity *= [1, 0.5, 0.25, 0.18, 0.18][min(4, d.level)]
            return under
        case is BackgroundStyle: return (told["backgroundStyle"]?.first as? any ShapeStyle).map { dye($0) } ?? plain(.systemBackground)
        case is FillShapeStyle: return backgroundMaterial.map { Dye(own: .material(Looks.lit(.fill, on: $0.level, dark: colorScheme == .dark))) } ?? plain(.systemFill)
        case is TintShapeStyle: return dye(tint_)
        // Whatever the tint is
        case is SelectionShapeStyle: return dye(Color.accentColor)
        case is PlaceholderTextShapeStyle: return dye(HierarchicalShapeStyle.secondary)
        case is LinkShapeStyle: return plain(.link)
        case is WindowBackgroundShapeStyle: return plain(.systemBackground)
        // Stronger than UIKit's and than a `Divider`
        case is SeparatorShapeStyle: return backgroundMaterial.map { Dye(own: .material(Looks.lit(.line, on: $0.level, dark: colorScheme == .dark))) } ?? plain(Self.line)
        case let m as Material: return Dye(own: .material(Looks.material(m.level, dark: colorScheme == .dark)))
        case let g as Gradient: return dye(LinearGradient(gradient: g, startPoint: .top, endPoint: .bottom))
        case let g as AnyGradient: return dye(LinearGradient(any: g, startPoint: .top, endPoint: .bottom))
        // One without a length is all its last colour.
        case let g as LinearGradient: return both(g.gradient) { stops, r in let a = r.at(g.from, self), b = r.at(g.to, self); return a == b ? .color(stops.last?.color ?? .clear) : .linear(stops, a, b) }
        case let g as RadialGradient: return both(g.gradient) { stops, r in g.from == g.to ? .color(stops.last?.color ?? .clear) : .radial(stops, r.at(g.center, self), g.from, r.at(g.center, self), g.to) }
        case let g as EllipticalGradient: return both(g.gradient) { stops, r in stretched(r) { s, t in g.from == g.to ? .color(stops.last?.color ?? .clear) : .radial(stops, s.at(g.center, self), g.from, s.at(g.center, self), g.to, t) } }
        case let g as AngularGradient:
            let stops = around(g.gradient, g.from, g.to)
            return Dye(own: .room { r in stretched(r) { s, t in .angular(stops, s.at(g.center, self), g.from.radians, t) } }, apart: { r, isCut in .angular(isCut ? stops : around(g.gradient, g.from, g.to, apart: true), r.at(g.center, self), g.from.radians) },
                written: { r in stretched(r) { s, t in .angular(around(g.gradient, g.from, g.to, apart: true), s.at(g.center, self), g.from.radians, t) } })
        case let g as MeshGradient: return Dye(own: .room { r in g.ink(r, self) }, ends: true)
        case let p as ImagePaint: return Dye(own: .room { r in tiles(p.image, at: r.origin, p.sourceRect, p.scale) })
        default:
            let own = s.resolve(in: self) as any ShapeStyle
            return dye(own)
        }
    }
    private static func own(_ light: (CGFloat, CGFloat, CGFloat, CGFloat), _ dark: (CGFloat, CGFloat, CGFloat, CGFloat)) -> UIColor {
        UIColor { let c = $0.userInterfaceStyle == .dark ? dark : light; return UIColor(red: c.0 / 255, green: c.1 / 255, blue: c.2 / 255, alpha: c.3) }
    }
    /// The colours of words and of grounds by their levels: the last ones UIKit has no name for.
    private static let words: [UIColor] = [.label, .secondaryLabel, .tertiaryLabel, .quaternaryLabel, own((60, 60, 67, 0.086), (235, 235, 245, 0.077))]
    private static let grounds: [UIColor] = [.systemBackground, .secondarySystemBackground, .tertiarySystemBackground, UIColor { $0.userInterfaceStyle == .dark ? .systemGray4 : .systemGray6 }, UIColor { $0.userInterfaceStyle == .dark ? .systemGray4 : .white }]
    private static let line = own((60, 60, 67, 0.29), (84, 84, 88, 0.6))
    /// What is drawn into a square that is then stretched to the room.
    private func stretched(_ r: CGRect, _ f: (CGRect, CGAffineTransform) -> Ink) -> Ink {
        r.isEmpty ? .color(.clear) : f(CGRect(x: 0, y: 0, width: 1, height: 1), CGAffineTransform(a: r.width, b: 0, c: 0, d: r.height, tx: r.minX, ty: r.minY))
    }
    private func both(_ g: AnyGradient, _ f: @escaping ([Ink.Stop], CGRect) -> Ink) -> Dye {
        let own = stops(g)
        return Dye(own: .room { f(own, $0) }, apart: { r, isCut in f(isCut ? own : stops(g, apart: true), r) })
    }
    /// Between two colours SwiftUI goes the way that the eye takes to be even, in Oklab. A list goes straight, so it is given steps on that way: as many as it takes to be no further than half a level off.
    func stops(_ any: AnyGradient, apart: Bool = false) -> [Ink.Stop] {
        let g = any.shown(self), all = any.space == .device ? straight(g) : steps(g, apart ? 8 : nil)
        if apart { return all }
        // A gradient is kept as 256 colours, each in the middle of its place: beyond the ends there is the outermost one.
        guard let first = all.first, let last = all.last, first.at >= 0, last.at <= 1, last.at > first.at else { return all }
        let end = 0.5 / Self.places, a = Self.color(all, at: end), b = Self.color(all, at: 1 - end)
        return [(a, 0), (a, end)] + all.filter { $0.at > end && $0.at < 1 - end } + [(b, 1 - end), (b, 1)]
    }
    private static let places: CGFloat = 256
    /// The colour of a gradient at a place.
    static func color(_ all: [Ink.Stop], at: CGFloat) -> CGColor {
        guard let i = all.firstIndex(where: { $0.at >= at }) else { return all.last!.color }
        guard i > 0, all[i].at > all[i - 1].at else { return all[i].color }
        let (a, b) = (all[i - 1].color.rgba, all[i].color.rgba), t = (at - all[i - 1].at) / (all[i].at - all[i - 1].at)
        return CGColor(srgbRed: a.0 + (b.0 - a.0) * t, green: a.1 + (b.1 - a.1) * t, blue: a.2 + (b.2 - a.2) * t, alpha: a.3 + (b.3 - a.3) * t)
    }
    private func steps(_ g: Gradient, _ count: Int?) -> [Ink.Stop] {
        let all = g.stops.map { (c: $0.color.resolve(in: self), at: $0.location) }
        var out: [Ink.Stop] = []
        for (i, one) in all.enumerated() {
            out.append((one.c.cgColor, one.at))
            guard i + 1 < all.count, all[i + 1].at > one.at, all[i + 1].c != one.c else { continue }
            let to = all[i + 1]
            if let count { for k in 1..<count { let t = CGFloat(k) / CGFloat(count); out.append((Color.Resolved.between(one.c, to.c, Float(t)).cgColor, one.at + (to.at - one.at) * t)) }; continue }
            func go(_ a: CGFloat, _ from: Color.Resolved, _ b: CGFloat, _ end: Color.Resolved, _ deep: Int) {
                let t = (a + b) / 2, c = Color.Resolved.shaded(one.c, to.c, Float(t))
                let off = [c.red - (from.red + end.red) / 2, c.green - (from.green + end.green) / 2, c.blue - (from.blue + end.blue) / 2, c.opacity - (from.opacity + end.opacity) / 2].map(abs).max()!
                guard deep < 2 || off * 255 > 0.5 && deep < 8 else { return }
                go(a, from, t, c, deep + 1)
                out.append((c.cgColor, one.at + (to.at - one.at) * t))
                go(t, c, b, end, deep + 1)
            }
            go(0, one.c, 1, to.c, 0)
        }
        return out
    }
    /// A canvas mixes colours as they are written.
    func straight(_ g: Gradient) -> [Ink.Stop] { g.stops.map { ($0.color.seen(in: self), $0.location) } }
    /// Around a point there is a whole turn: what an angle leaves free is half of the last colour and half of the first, and of one that is more than a turn the end is seen.
    func around(_ g: AnyGradient, _ a: Angle, _ b: Angle, apart: Bool = false) -> [Ink.Stop] {
        let part = CGFloat((b.radians - a.radians) / (2 * .pi)), own = stops(g, apart: apart)
        guard let first = own.first, let last = own.last else { return own }
        var all = own.map { ($0.color, $0.at * part) }
        if part > 1.0001 {
            let whole = part.rounded(.down), left = part - whole
            func piece(_ from: CGFloat, _ to: CGFloat, _ at: CGFloat) -> [Ink.Stop] { to - from < 1e-6 ? [] : [(Self.color(all, at: from), at)] + all.filter { $0.1 > from && $0.1 < to }.map { ($0.0, $0.1 - from + at) } + [(Self.color(all, at: to), at + to - from)] }
            all = piece(whole, part, 0) + piece(whole - 1 + left, whole, left)
        } else if part < 0.9999 {
            // One that ends before it begins has no way between its colours.
            if part < 0 { all = [(last.color, 0)] }
            let half = max(0, (1 + part) / 2)
            all += [(last.color, half), (first.color, half), (first.color, 1)]
        }
        return apart ? all : seamless(all, device: g.space == .device)
    }
    /// A turn is kept as 256 colours as well, and mixed from two between them: where one colour meets another, that is how wide the way is.
    private func seamless(_ all: [Ink.Stop], device: Bool) -> [Ink.Stop] {
        let half = 0.5 / Self.places
        func resolved(_ c: CGColor) -> Color.Resolved { let (r, g, b, a) = c.rgba; return Color.Resolved(red: Float(r), green: Float(g), blue: Float(b), opacity: Float(a)) }
        func way(_ a: CGColor, _ b: CGColor, _ at: CGFloat, _ range: ClosedRange<Int>) -> [Ink.Stop] {
            if device { return range.map { k in (Self.color([(a, 0), (b, 8)], at: CGFloat(k)), at + half * (CGFloat(k) / 4 - 1)) } }
            let (a, b) = (resolved(a), resolved(b)); return range.map { k in (Color.Resolved.straight(a, b, Float(k) / 8).cgColor, at + half * (CGFloat(k) / 4 - 1)) }
        }
        func meets(_ a: CGColor, _ b: CGColor) -> Bool { let (p, q) = (a.rgba, b.rgba); return max(abs(p.0 - q.0), abs(p.1 - q.1), abs(p.2 - q.2), abs(p.3 - q.3)) < 0.004 }
        var out: [Ink.Stop] = []
        for (i, one) in all.enumerated() {
            if i > 0, one.at - all[i - 1].at < 1e-6, one.at > half, one.at < 1 - half, !meets(all[i - 1].color, one.color) {
                while let l = out.last, l.at >= one.at - half { out.removeLast() }
                out += way(Self.color(Array(all[..<i]), at: one.at - half), Self.color(Array(all[i...]), at: one.at + half), one.at, 0...8)
            } else if one.at > (out.last?.at ?? -1) || i == 0 { out.append(one) }
        }
        guard let first = out.first, let last = out.last, !meets(last.color, first.color) else { return out }
        let a = Self.color(out, at: 1 - half), b = Self.color(out, at: half)
        return way(a, b, 0, 4...8) + out.filter { $0.at > half && $0.at < 1 - half } + way(a, b, 1, 0...4)
    }
    func tiles(_ i: Image, at p: CGPoint, _ part: CGRect, _ scale: CGFloat) -> Ink {
        guard let (c, points) = MainActor.assumeIsolated({ i.pixels(self) }) else { return .color(.clear) }
        let whole = part == CGRect(x: 0, y: 0, width: 1, height: 1) ? c : c.cropping(to: CGRect(x: part.minX * CGFloat(c.width), y: part.minY * CGFloat(c.height), width: part.width * CGFloat(c.width), height: part.height * CGFloat(c.height))) ?? c
        let k = points.width / CGFloat(c.width) * scale
        return .tiles(whole, CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: p.x, ty: p.y))
    }
}
extension CGRect {
    func at(_ p: UnitPoint) -> CGPoint { CGPoint(x: minX + width * p.x, y: minY + height * p.y) }
    /// The leading end is the right one for words that go to the left.
    func at(_ p: UnitPoint, _ e: EnvironmentValues) -> CGPoint { let q = at(p); return e.isTurned ? CGPoint(x: minX + maxX - q.x, y: q.y) : q }
}
extension BlendMode {
    var core: CGBlendMode {
        switch self {
        case .normal: .normal; case .multiply: .multiply; case .screen: .screen; case .overlay: .overlay; case .darken: .darken; case .lighten: .lighten; case .colorDodge: .colorDodge; case .colorBurn: .colorBurn
        case .softLight: .softLight; case .hardLight: .hardLight; case .difference: .difference; case .exclusion: .exclusion; case .hue: .hue; case .saturation: .saturation; case .color: .color; case .luminosity: .luminosity
        case .sourceAtop: .sourceAtop; case .destinationOver: .destinationOver; case .destinationOut: .destinationOut; case .plusDarker: .plusDarker; case .plusLighter: .plusLighter
        }
    }
}
extension [ShadowStyle] {
    /// For what is drawn through them. An inner one is the shadow of all that lies around, on the thing alone, and so it is there before any other falls.
    func filters(_ e: EnvironmentValues) -> [ListFilter] {
        (filter(\.inner) + filter { !$0.inner }).map { one in
            let by = CGSize(width: one.x, height: one.y), c = one.color.seen(in: e)
            return one.inner ? .shade(by, one.radius, c, .sourceAtop, above: true, only: false, inverted: true) : .shadow(by, one.radius, c)
        }
    }
}
extension DisplayList {
    /// What is drawn with the shadows of its style, which its blend is for as well.
    func shaded(_ d: Dye, _ e: EnvironmentValues, _ body: () -> Void) {
        if !d.shadows.isEmpty { layer(blend: d.blend.core, filters: d.shadows.filters(e)) }
        body()
        if !d.shadows.isEmpty { restore() }
    }
}
extension Pen {
    /// Words and signs in a style are laid down as one: its shadows, its blend and its share. Says whether there is a layer for that, which has to be ended.
    func lay(_ d: Dye, _ e: EnvironmentValues) -> Bool {
        guard d.share < 1 || d.blend != .normal || !d.shadows.isEmpty else { return false }
        list.layer(opacity: d.share, blend: d.blend.core, filters: d.shadows.filters(e))
        return true
    }
    /// The style of the view that is being written, or what it is on the way to it.
    func dye(_ s: any ShapeStyle, _ e: EnvironmentValues) -> Dye { if let w = node?.ways?[0], let now = w.now() as? any ShapeStyle { return e.dye(now) }; return e.dye(s) }
    func fill(_ s: Outline, in room: CGRect, _ d: Dye, _ e: EnvironmentValues, rule: CGPathFillRule = .winding, smooth: Bool = true) {
        for one in d.shadows where !one.inner { list.shadow(s, CGSize(width: one.x, height: one.y), sigma: one.radius, one.color.seen(in: e), rule: rule) }
        if let all = d.shape { material(all, in: s, rule, d.opacity * fade) }
        else if case .material(let all) = d.own { material(all, in: s, rule, d.opacity * fade) }
        else {
            let isBox = if case .path = s { false } else { !isCut }
            within(room, d) { list.fill(s, isBox ? d.layer(room) : d.ink(room, isCut: isCut), rule: rule, blend: d.blend.core, opacity: d.share, smooth: smooth) }
        }
        for one in d.shadows where one.inner {
            // The shadow of all that lies around it, on it alone.
            let around = CGMutablePath(), far = 4 * one.radius + abs(one.x) + abs(one.y) + 16
            around.addRect(s.bounds.insetBy(dx: -far, dy: -far))
            around.addPath(s.path)
            list.save()
            list.clip(s, rule)
            list.shadow(.path(around), CGSize(width: one.x, height: one.y), sigma: one.radius, one.color.seen(in: e), rule: .evenOdd)
            list.restore()
        }
    }
    /// Half gone it is mixed with what it was made from.
    func material(_ all: [ListFilter], in s: Outline, _ rule: CGPathFillRule, _ share: CGFloat) {
        if isAlone { return list.fill(s, .color(.black), rule: rule, opacity: share) }
        if share < 1 { list.layer(opacity: share, bounds: s.bounds) }
        list.backdrop(all, in: s, rule)
        if share < 1 { list.restore() }
    }
    func stroke(_ s: Outline, in room: CGRect, _ d: Dye, _ line: StrokeStyle, _ e: EnvironmentValues, smooth: Bool = true) {
        within(room, d) { list.shaded(d, e) { list.stroke(s, d.shape.map { .below($0, room) } ?? d.ink(room), ListLine(line), blend: d.shadows.isEmpty ? d.blend.core : .normal, opacity: d.share, smooth: smooth) } }
    }
    private func within(_ room: CGRect, _ d: Dye, _ body: () -> Void) {
        guard d.ends else { return body() }
        list.save()
        list.clip(.rect(room), .winding)
        body()
        list.restore()
    }
}
extension ListLine { init(_ s: StrokeStyle) { self.init(s.lineWidth, cap: s.lineCap, join: s.lineJoin, miter: s.miterLimit, dash: s.dash, phase: s.dashPhase) } }
// MARK: Boxes

/// A view without others in it that shows something: a colour, a shape.
@MainActor protocol Painted { func paint(_ r: CGRect, _ e: EnvironmentValues, _ pen: Pen); var wash: (any ShapeStyle)? { get }; func room(_ r: CGRect, _ e: EnvironmentValues) -> CGRect }
extension Painted {
    /// All it is painted with, if that is one thing.
    var wash: (any ShapeStyle)? { self as? any ShapeStyle }
    /// All that it may paint, in a room
    func room(_ r: CGRect, _ e: EnvironmentValues) -> CGRect { r }
}
/// A node with one of these.
@MainActor protocol Leafy: Node { var leaf: any View { get } }
extension LeafNode: Leafy { var leaf: any View { view } }

extension Color: Painted { func paint(_ r: CGRect, _ e: EnvironmentValues, _ pen: Pen) { pen.fill(.rect(pen.snap(r)), in: r, pen.dye(self, e), e) } }
extension LinearGradient: Painted { func paint(_ r: CGRect, _ e: EnvironmentValues, _ pen: Pen) { pen.fill(.rect(pen.snap(r)), in: pen.snap(r), pen.dye(self, e), e) } }
extension RadialGradient: Painted { func paint(_ r: CGRect, _ e: EnvironmentValues, _ pen: Pen) { pen.fill(.rect(pen.snap(r)), in: pen.snap(r), e.dye(self), e) } }
extension EllipticalGradient: Painted { func paint(_ r: CGRect, _ e: EnvironmentValues, _ pen: Pen) { pen.fill(.rect(pen.snap(r)), in: pen.snap(r), e.dye(self), e) } }
extension AngularGradient: Painted { func paint(_ r: CGRect, _ e: EnvironmentValues, _ pen: Pen) { pen.fill(.rect(pen.snap(r)), in: pen.snap(r), e.dye(self), e) } }

extension Box {
    /// Writes it and all that is in it.
    final func write(_ pen: Pen) {
        // One that nobody put anywhere, as those of a tab that isn't shown.
        guard canvas != nil else { return }
        if !(self is Arranged) { for one in left { one.write(pen) } }
        guard let c = coming else { return draw(pen) }
        c.look(self, pen) { draw($0) }
        if !c.goes, !c.isMoving { coming = nil }
    }
    /// Nothing comes or goes here.
    final var isStill: Bool { coming == nil && left.isEmpty }
    /// Those that were in it and are on their way out.
    private var left: [Box] { guard let host = node?.host, !host.leaving.isEmpty else { return [] }; return host.leaving.filter { $0.was(in: self) }.flatMap(\.boxes) }
    /// An opaque blur takes each thing by itself, and that fills its room: where there is anything left of a colour it is there wholly, and where there isn't it is black. So words are a box in their ink.
    fileprivate final func smeared(_ pen: Pen, _ room: CGRect? = nil, _ body: (Pen) -> Void) {
        let r = pen.snap(room ?? frame)
        if (self as? Filling)?.clear == true || r.isEmpty { return }
        var p = pen
        p.smear = nil
        p.list.save()
        p.list.clip(.rect(r))
        p.layer(filters: [.blur(pen.smear!.far), .colors([1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 1])], bounds: r, body)
        p.list.restore()
    }
    /// Where its ink is: a line around a shape is beyond it, and a symbol has room around it.
    private final var ink: CGRect {
        if let b = self as? PictureBox, !b.image.stretches, let s = b.image.sign(env) { let free = s.free(env.symbolLook), all = b.image.natural(env), (l, t) = b.image.sides(env); return CGRect(x: frame.minX - l + free.left, y: frame.minY - t + free.top, width: all.width - free.left - free.right, height: all.height - free.top - free.bottom) }
        return self is Filling ? ((node as? any Leafy)?.leaf as? any Painted)?.room(frame, env) ?? frame : frame
    }
    /// Whether a change of its colours meets another one in it, with nothing between them that makes one thing of several. They are made at once then: what is too bright in between isn't cut off.
    fileprivate final var holdsTint: Bool {
        var some = false
        func goes(_ b: Box) -> Bool {
            guard b.isStill else { return false }
            switch b {
            case let m as Marked:
                if m.isTint { some = true; return true }
                if ["blur", "shadow", "cornerRadius", "clipShape", "clipped", "projectionEffect", "rotation3DEffect", "blendMode", "compositingGroup", "drawingGroup", "luminanceToAlpha"].contains(m.name) { return true }
                return !["glassPool", "glassed", "glassUnion", "matchedTransitionSource", "visualEffect", "scrollTransition"].contains(m.name) && goes(m.own)
            case is PressBox, is RowBox, is LentBox, is LazyStack, is Filling_, is Inset, is HostedBox, is ScrollNode.ScrollBox, is any Drawn: return false
            case let l as Layered where (l.node as? any Told)?.toldName == "mask": return true
            default: return b.inside.allSatisfy(goes)
            }
        }
        return goes(self) && some
    }
    private final func draw(_ pen: Pen) {
        switch self {
        case _ where pen.smear?.isOpaque == true && (self is Filling || self is TextBox || self is PictureBox || self is InkBox): smeared(pen, ink) { draw($0) }
        case let b as PressBox where b.node?.isAway == true: break
        case _ where MenuReader.hides(self): break
        case let b as Marked: b.look(pen)
        case let b as any Drawn: b.look(pen)
        case let b as RowBox: b.look(pen)
        case is RunBox: break
        case is LentBox: break
        case let b as Layered where (b.node as? any Told)?.toldName == "listRowBackground": b.own.write(pen)
        case let b as Layered where (b.node as? any Told)?.toldName == "mask":
            pen.layer { pen in
                pen.cut(b.own)
                pen.layer(blend: .destinationIn) { pen in for one in b.other { one.write(pen) } }
            }
        case let b as Arranged:
            // One that is going is under all others, if it wasn't said to be over them.
            for (_, one) in (b.left + b.all).enumerated().sorted(by: { ($0.element.depth, $0.offset) < ($1.element.depth, $1.offset) }) { one.write(pen) }
        case let b as LazyStack:
            for one in b.own.left { one.write(pen) }
            func each(_ one: Box) { if let seen = pen.seen, !one.frame.insetBy(dx: -80, dy: -80).intersects(seen) { return }; if one.depth == 0 { one.write(pen) } }
            if let gap = (b.node as? ListNode)?.gap, gap.isOn { gap.write(b.own.all, pen, each) } else { b.own.all.forEach(each) }
            for (_, one) in b.own.all.enumerated().filter({ $0.element.depth != 0 }).sorted(by: { ($0.element.depth, $0.offset) < ($1.element.depth, $1.offset) }) { one.write(pen) }
        case let b as Filling_: b.all.first?.write(pen)
        case let b as Inset where b.isBar:
            b.own.write(pen)
            pen.live { [weak b] in b?.veil($0) }
            for one in b.bar { one.write(pen) }
        case let b as HostedBox: b.lent(pen) { $0.live { [weak b] in guard let b, b.view.layer.isWrittenAbove else { return }; b.edge?.view.layer.write(into: $0.list, scale: $0.scale); b.view.layer.write(into: $0.list, scale: $0.scale) } }
        case let b as ScrollNode.ScrollBox:
            // Its ground goes on under the edges of the screen, on its way too.
            pen.one { $0.live { [weak b] in
                guard let b, b.going?.flow.isMoving == true, !b.spot.contains(b.view.frame), let c = b.view.backgroundColor else { return }
                $0.list.fill(.rect(b.view.frame), .color(c.resolvedColor(with: b.env.traits).cgColor))
            } }
            b.lent(pen) { $0.live { [weak b] in b?.view.layer.write(into: $0.list, scale: $0.scale) } }
            pen.live { [weak b] in b?.fades($0) }
        case let b as TextBox: pen.one { b.paint($0) }
        case let b as PictureBox: pen.one { b.paint($0) }
        case let b as InkBox: pen.one { b.paint($0) }
        case is LineBox: pen.one { $0.fill(.rect($0.snap(frame)), in: frame, env.dye(Color(uiColor: .separator)), env) }
        case is Filling: if let leaf = (node as? any Leafy)?.leaf as? any Painted { pen.one { var p = $0; p.node = node; leaf.paint(frame, env, p) } }
        default: for one in inside { one.write(pen) }
        }
    }
    /// A view of UIKit is where it is to be: it is drawn where it is now.
    private final func lent(_ pen: Pen, _ body: (Pen) -> Void) {
        guard going != nil else { return pen.one(body) }
        let d = CGPoint(x: frame.minX - spot.minX, y: frame.minY - spot.minY)
        pen.list.save()
        pen.list.transform(CGAffineTransform(translationX: d.x, y: d.y))
        pen.one(body)
        pen.list.restore()
    }
    /// All that it and those in it may draw on.
    final var reach: CGRect {
        var r = frame
        for one in inside { r = r.union(one.reach) }
        if let m = self as? Marked {
            switch m.name {
            case "shadow": let far = 3 * (m.values[1] as! CGFloat); r = r.union(r.offsetBy(dx: m.values[2] as! CGFloat, dy: m.values[3] as! CGFloat).insetBy(dx: -far, dy: -far))
            case "blur" where !(m.values[1] as! Bool): let far = -3 * (m.values[0] as! CGFloat); r = r.insetBy(dx: far, dy: far)
            default: break
            }
        }
        return r
    }
}

// MARK: What modifiers do to the look

extension Around {
    /// What is inside, seen through a turn in space.
    final func turn3(_ own3: CATransform3D, _ pen: Pen) { turn3(own3, pen) { own.write(pen) } }
    final func turn3(_ own3: CATransform3D, _ pen: Pen, _ inner: () -> Void) {
        let t = mirrored(own3)
        if t.isFlat { pen.list.save(); pen.list.transform(t.flat) } else { pen.list.turned(own.reach, t.onPlane) }
        inner()
        pen.list.restore()
    }
    /// Where the leading end is the right one all of a turn is seen in a mirror.
    final func mirrored(_ t: CATransform3D) -> CATransform3D {
        guard turned else { return t }
        var mirror = CATransform3DMakeScale(-1, 1, 1)
        mirror.m41 = frame.minX + frame.maxX
        return mirror.then(t).then(mirror)
    }
}
extension CGPoint {
    /// Where it is once it is turned, as the one who looks sees it.
    func after(_ t: CATransform3D) -> CGPoint {
        let w = x * t.m14 + y * t.m24 + t.m44, k = abs(w) < 0.0001 ? 1 : 1 / w
        return CGPoint(x: (x * t.m11 + y * t.m21 + t.m41) * k, y: (x * t.m12 + y * t.m22 + t.m42) * k)
    }
    /// Where it was before it was turned. Nothing: the plane is seen from its edge, or nothing is left of it.
    func before(_ t: CATransform3D) -> CGPoint? {
        // x and y of the plane, out of the two lines that say where they are seen.
        let (a, b, c, d) = (t.m11 - x * t.m14, t.m21 - x * t.m24, t.m12 - y * t.m14, t.m22 - y * t.m24), (e, f) = (x * t.m44 - t.m41, y * t.m44 - t.m42), k = a * d - b * c
        return abs(k) < 1e-9 ? nil : CGPoint(x: (e * d - b * f) / k, y: (a * f - e * c) / k)
    }
}
extension Marked {
    /// It changes the colours of what is in it, and nothing else.
    fileprivate var isTint: Bool { ["brightness", "contrast", "saturation", "grayscale", "colorInvert", "colorMultiply", "hueRotation"].contains(name) }
    private static func tint(_ name: String, _ v: Any?) -> ListFilter? {
        let n = v as? CGFloat ?? (v as? Double).map { CGFloat($0) } ?? 0
        func even(_ k: CGFloat, _ by: CGFloat) -> ListFilter { .colors([k, 0, 0, 0, by, 0, k, 0, 0, by, 0, 0, k, 0, by, 0, 0, 0, 1, 0]) }
        return switch name {
        case "brightness": even(1, n)
        case "contrast": even(n, (1 - n) / 2)
        case "saturation": .saturation(n)
        case "grayscale": .saturation(1 - max(0, min(1, n)))
        case "colorInvert": even(-1, 1)
        case "hueRotation": .hue((v as! Angle).radians)
        default: nil
        }
    }
    private func blurred(_ n: CGFloat, _ opaque: Bool, _ pen: Pen, _ body: (Pen) -> Void) {
        var p = pen
        if n > 0 { p.smear = (n, opaque) }
        // One that is in another is done first.
        if n > 0, pen.smear != nil { pen.layer { var p = $0; p.smear = (n, opaque); body(p) } } else { body(p) }
    }
    /// All that a background covers that goes on under the edges, as far as it is on its way.
    var reachWide: CGRect {
        guard wide != nil, let beyond else { return frame }
        let now = frame, d = Box.isDrawn ? beyond.now : beyond.end
        return CGRect(x: now.minX + d.minX, y: now.minY + d.minY, width: now.width + d.width, height: now.height + d.height)
    }
    func look(_ pen: Pen) {
        let v = node?.ways == nil ? values : node!.now(values), list = pen.list, e = env
        func change(_ f: ListFilter) {
            var p = pen
            p.tints = [f] + pen.tints
            if f.isTint ? own.holdsTint : (own as? Marked)?.isTint == true && own.isStill { own.write(p) } else { p.layer { own.write($0) } }
        }
        func number(_ i: Int) -> CGFloat { v[i] as? CGFloat ?? CGFloat(v[i] as! Double) }
        /// What this one itself puts there
        func alone(_ pen: Pen, _ r: CGRect, _ body: (Pen) -> Void) { if pen.smear?.isOpaque == true { smeared(pen, r) { $0.one(body) } } else { pen.one(body) } }
        if let t = turning {
            guard t.a * t.d != t.b * t.c else { return }
            func turned(_ pen: Pen) { list.save(); list.transform(t); own.write(pen); list.restore() }
            return pen.smear.map { !$0.isOpaque } ?? false ? pen.layer(turned) : pen.smear != nil ? smeared(pen, nil, turned) : turned(pen)
        }
        // What is cut or turned is one thing by then.
        if let s = pen.smear, effect != nil || ["cornerRadius", "clipShape", "clipped", "projectionEffect", "rotation3DEffect", "compositingGroup", "drawingGroup"].contains(name) { return s.isOpaque ? smeared(pen) { look($0) } : pen.layer { look($0) } }
        if !pen.tints.isEmpty, ["blur", "cornerRadius", "clipShape", "clipped", "projectionEffect", "rotation3DEffect"].contains(name) { return pen.layer { look($0) } }
        switch name {
        case "hidden": break
        case "onDrag": if !Reorder.hides(self) { own.write(pen) }
        case "matchedTransitionSource": pen.live { [weak self] in if let self, v[0] as? ZoomKey != ZoomSource.away || ZoomSource.away == nil { own.write($0) } }
        case "glassPool": let near = number(0); pen.live { [own] in $0.one { pen in GlassPool.draw(into: pen.list, spacing: near) { var p = pen; (p.list, p.pool) = ($0, p.fade); own.write(p) } } }
        case "glassed":
            var p = pen
            if let f = pen.pool { (p.fade, p.pool) = (f, nil) }
            p.onGlass = nil
            if let g = pen.onGlass { g.way.write(self, p, g.part, goes: g.goes) } else { own.write(p) }
        case "glassUnion":
            guard let pool = list.follower as? GlassPool, let id = v[0] as? [AnyHashable] else { return own.write(pen) }
            let before = pool.union
            pool.union = AnyHashable(id)
            own.write(pen)
            pool.union = before
        case "opacity": let o = max(0, min(1, number(0))); if o > 0 { var p = pen; p.fade *= o; own.write(p) }
        case "background" where v.count > 1, "overlay" where v.count > 1:
            guard let s = v[0] as? any ShapeStyle else { return own.write(pen) }
            if name == "overlay" { own.write(pen) }
            let r = pen.snap(v[1] is Edge.Set ? reachWide : frame), d = e.dye(s)
            alone(pen, r) { pen in
                if let shape = v[1] as? any Shape { let f = v[2] as? FillStyle ?? FillStyle(); pen.fill(shape.lies(in: r, e.layoutDirection, by: self).outline, in: r, d, e, rule: f.isEOFilled ? .evenOdd : .winding) } else { pen.fill(.rect(r), in: r, d, e) }
            }
            if name == "background" { own.write(pen) }
        case "border":
            own.write(pen)
            let w = number(1), r = pen.snap(frame)
            alone(pen, r) { $0.stroke(.rect(r.insetBy(dx: w / 2, dy: w / 2)), in: r, e.dye(v[0] as! any ShapeStyle), StrokeStyle(lineWidth: w), e) }
        case "cornerRadius", "clipShape", "clipped":
            let r = pen.snap(frame), f = name == "clipShape" ? v[1] as? FillStyle ?? FillStyle() : FillStyle()
            list.save()
            list.clip(name == "clipped" ? .rect(r) : name == "cornerRadius" ? .rounded(r, number(0)) : (v[0] as! any Shape).lies(in: r, e.layoutDirection, by: self).outline, f.isEOFilled ? .evenOdd : .winding)
            pen.cut(own)
            list.restore()
        case "shadow": change(.shadow(CGSize(width: number(2), height: number(3)), number(1), (v[0] as! Color).seen(in: e)))
        case "blur": if number(0) > 0 { blurred(number(0), v[1] as! Bool, pen) { own.write($0) } } else { own.write(pen) }
        case "luminanceToAlpha": change(.lightness)
        case "colorMultiply": let c = (v[0] as! Color).resolve(in: e); change(.colors([CGFloat(c.red), 0, 0, 0, 0, 0, CGFloat(c.green), 0, 0, 0, 0, 0, CGFloat(c.blue), 0, 0, 0, 0, 0, CGFloat(c.opacity), 0]))
        case _ where isTint: change(Self.tint(name, v.first)!)
        case "blendMode": pen.layer(blend: (v[0] as! BlendMode).core) { own.write($0) }
        case "compositingGroup": pen.layer { own.write($0) }
        // It is drawn where nothing is below: a material finds only the dark there.
        case "drawingGroup": pen.layer { var p = $0; p.isAlone = true; if v[0] as! Bool { p.list.fill(.rect(p.snap(frame)), .color(.black)) }; own.write(p) }
        case "projectionEffect", "rotation3DEffect":
            if let t = solid { turn3(t, pen) } else { own.write(pen) }
        default: if let effect { seen(effect, pen) } else { own.write(pen) }
        }
    }
    func beforeTurning(_ p: CGPoint) -> CGPoint? { asTurned.map { p.before($0) } ?? p }
    /// How what is in it is turned, on the plane or in space.
    var asTurned: CATransform3D? { turning.map(CATransform3DMakeAffineTransform) ?? solid.map(mirrored) ?? effect.flatMap(seenTurning) }
    private func seenTurning(_ e: any VisualEffect) -> CATransform3D? {
        guard let c = e as? any Affecting else { return nil }
        let v = c.affects.values, own = seenTurning(c.inner)
        func number(_ i: Int) -> CGFloat { v[i] as? CGFloat ?? CGFloat(v[i] as! Double) }
        func flat(_ t: CGAffineTransform, _ at: CGPoint) -> CATransform3D { CATransform3DMakeAffineTransform(around(t, at)) }
        let t: CATransform3D
        switch c.affects.name {
        case "offset": let s = v[0] as! CGSize; t = flat(CGAffineTransform(translationX: s.width, y: s.height), .zero)
        case "scaleEffect": let two = v.count == 3, x = number(0); t = flat(CGAffineTransform(scaleX: x, y: two ? number(1) : x), onPixels.at(v[two ? 2 : 1] as! UnitPoint))
        case "rotationEffect": t = flat(CGAffineTransform(rotationAngle: (v[0] as! Angle).radians), onPixels.at(v[1] as! UnitPoint))
        case "rotation3DEffect": guard let s = space(v[0] as! Turn3) else { return own }; t = mirrored(s)
        default: return own
        }
        return own.map { $0.then(t) } ?? t
    }
    private func space(_ r: Turn3) -> CATransform3D? {
        guard r.x != 0 || r.y != 0 || r.z != 0 else { return nil }
        let at = onPixels.at(r.anchor)
        var far = CATransform3DIdentity
        far.m34 = -r.perspective / max(1, max(frame.width, frame.height))
        return CATransform3DMakeTranslation(-at.x, -at.y, -r.deep).then(CATransform3DMakeRotation(r.angle.radians, r.x, r.y, r.z)).then(far).then(CATransform3DMakeTranslation(at.x, at.y, r.deep))
    }
    /// How it is turned in space, if it says so.
    private var solid: CATransform3D? {
        guard name == "projectionEffect" || name == "rotation3DEffect" else { return nil }
        let v = node?.ways == nil ? values : node!.now(values), t: CATransform3D
        if name == "projectionEffect" { let o = onPixels.origin; t = CATransform3DMakeTranslation(-o.x, -o.y, 0).then((v[0] as! ProjectionTransform).solid).then(CATransform3DMakeTranslation(o.x, o.y, 0)) }
        else {
            func number(_ i: Int) -> CGFloat { v[i] as? CGFloat ?? CGFloat(v[i] as! Double) }
            let axis = v[1] as! (x: CGFloat, y: CGFloat, z: CGFloat)
            return space(Turn3(angle: v[0] as! Angle, x: axis.x, y: axis.y, z: axis.z, anchor: v[2] as! UnitPoint, deep: number(3), perspective: number(4)))
        }
        return t
    }
    /// How it is made larger, turned or moved on the plane, if it says so: for what is drawn, and for a finger on it.
    var turning: CGAffineTransform? {
        guard ["scaleEffect", "rotationEffect", "transformEffect", "flipsForRightToLeftLayoutDirection", "layoutDirectionBehavior"].contains(name) else { return nil }
        let v = node?.ways == nil ? values : node!.now(values)
        switch name {
        case "scaleEffect": let k = v[0] as! CGSize; return around(CGAffineTransform(scaleX: k.width, y: k.height), onPixels.at(v[1] as! UnitPoint))
        case "rotationEffect": return around(CGAffineTransform(rotationAngle: (v[0] as! Angle).radians), onPixels.at(v[1] as! UnitPoint))
        case "transformEffect": return around(v[0] as! CGAffineTransform, onPixels.origin)
        case "layoutDirectionBehavior": if case .mirrors(let way) = v[0] as! LayoutDirectionBehavior, way == env.layoutDirection { return around(CGAffineTransform(scaleX: -1, y: 1), CGPoint(x: frame.midX, y: frame.midY)) }; return nil
        case "flipsForRightToLeftLayoutDirection": return v[0] as! Bool && turned ? around(CGAffineTransform(scaleX: -1, y: 1), CGPoint(x: frame.midX, y: frame.midY)) : nil
        default: return nil
        }
    }
    private var effect: (any VisualEffect)? {
        let v = node?.ways == nil ? values : node!.now(values)
        if name == "visualEffect" { return (v[0] as! (EmptyVisualEffect, GeometryProxy) -> any VisualEffect)(EmptyVisualEffect(), GeometryProxy(self)) }
        if name == "scrollTransition" { return (v[0] as! Crossing).effect(self) }
        return nil
    }
    /// The changes of an effect, the last one said around the others.
    /// A change around a place of the frame. Where the leading end is the right one all of it is seen in a mirror.
    private func around(_ t: CGAffineTransform, _ at: CGPoint) -> CGAffineTransform {
        let own = CGAffineTransform(translationX: -at.x, y: -at.y).concatenating(t).concatenating(CGAffineTransform(translationX: at.x, y: at.y))
        guard turned else { return own }
        let mirror = CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: frame.minX + frame.maxX, ty: 0)
        return mirror.concatenating(own).concatenating(mirror)
    }
    private func seen(_ effect: any VisualEffect, _ pen: Pen) {
        guard let c = effect as? any Affecting else { return own.write(pen) }
        let v = c.affects.values, list = pen.list
        func number(_ i: Int) -> CGFloat { v[i] as? CGFloat ?? CGFloat(v[i] as! Double) }
        func turn(_ t: CGAffineTransform, _ at: CGPoint) { list.save(); list.transform(around(t, at)); seen(c.inner, pen); list.restore() }
        switch c.affects.name {
        case "offset": let s = v[0] as! CGSize; turn(CGAffineTransform(translationX: s.width, y: s.height), .zero)
        case "opacity": let o = max(0, min(1, number(0))); if o > 0 { var p = pen; p.fade *= o; seen(c.inner, p) }
        case "transformEffect": turn(v[0] as! CGAffineTransform, onPixels.origin)
        case "blendMode": pen.layer(blend: (v[0] as! BlendMode).core) { seen(c.inner, $0) }
        case "scaleEffect": let two = v.count == 3, x = number(0), y = two ? number(1) : x; if x != 0, y != 0 { turn(CGAffineTransform(scaleX: x, y: y), onPixels.at(v[two ? 2 : 1] as! UnitPoint)) }
        case "rotationEffect": turn(CGAffineTransform(rotationAngle: (v[0] as! Angle).radians), onPixels.at(v[1] as! UnitPoint))
        case "rotation3DEffect": if let t = space(v[0] as! Turn3) { turn3(t, pen) { seen(c.inner, pen) } } else { seen(c.inner, pen) }
        case "blur": blurred(number(0), v[1] as! Bool, pen) { seen(c.inner, $0) }
        case "brightness", "contrast", "saturation", "hueRotation":
            var all: [ListFilter] = [], one = effect
            while let c = one as? any Affecting, let f = Self.tint(c.affects.name, c.affects.values.first) { all.insert(f, at: 0); one = c.inner }
            var p = pen
            p.tints = all + pen.tints
            if one is any Affecting || !own.holdsTint { p.layer { seen(one, $0) } } else { own.write(p) }
        default: unready("the visual effect \(c.affects.name)") as Void
        }
    }
}
@MainActor protocol Affecting { var inner: any VisualEffect { get }; var affects: (name: String, values: [any Sendable]) { get } }
extension ChangedEffect: Affecting { var inner: any VisualEffect { own }; var affects: (name: String, values: [any Sendable]) { (name, values) } }
extension ProjectionTransform { var solid: CATransform3D { var t = CATransform3DIdentity; (t.m11, t.m12, t.m14, t.m21, t.m22, t.m24, t.m41, t.m42, t.m44) = (m11, m12, m13, m21, m22, m23, m31, m32, m33); return t } }

// MARK: Words and pictures

extension TextBox {
    func paint(_ pen: Pen) {
        let e = env, (text, lines) = drawn(proposal)
        var p = pen
        p.node = node
        if let now = node?.ways?[4]?.now() as? any TextRenderer ?? e.renderer { return drawn(by: now, p) }
        let d = p.dye(ForegroundStyle(), e), now = frame
        // Letters aren't stretched on their way: they are in the middle of where they are to be.
        func room(_ s: CGSize) -> CGRect { going == nil && s == now.size ? now : CGRect(x: now.midX - s.width / 2, y: now.midY - s.height / 2, width: s.width, height: s.height) }
        guard let w = node?.ways?[3] as? MovesWords else { return paint(text, lines, room(spot.size), d, e, pen) }
        let k = w.part
        if !w.isMoving { node!.ways![3] = nil }
        if let w = w as? MovesDigits {
            guard w.lines.lines.count == 1, lines.lines.count == 1, w.isMoving else { return paint(text, lines, room(spot.size), d, e, pen) }
            let sign: CGFloat = w.down ? -1 : 1
            func roll(_ text: NSAttributedString, _ lines: TextLines, _ e: EnvironmentValues, _ from: CGPoint, new: Bool) {
                for i in 0..<text.length {
                    let part = text.attributedSubstring(from: NSRange(location: i, length: 1)), l = part.lines(width: .infinity, atMost: 1, font: e.words), first = l.lines.first?.baseline ?? 0
                    let x = from.x + lines.lines[0].x + lines.pens[i], y = from.y + lines.lines[0].baseline, size = ((part.attribute(.font, at: 0, effectiveRange: nil) as? UIFont) ?? e.words).pointSize
                    if new, let at = w.from[i] {
                        let was = CGPoint(x: w.spot.minX + w.lines.lines[0].x + w.lines.pens[at], y: w.spot.minY + w.lines.lines[0].baseline)
                        paint(part, l, CGRect(x: was.x + (x - was.x) * k, y: was.y + (y - was.y) * k - first, width: l.size.width, height: l.size.height), d, e, pen)
                        continue
                    }
                    if !new, w.stays[i] { continue }
                    let (p, s) = w.way(i, new: new), gone = new ? 1 - p : p, share = new ? s * s : (1 - s) * (1 - s)
                    guard share > 0.004 else { continue }
                    let z = 1 - 0.2 * max(0, min(1, gone)), up = (new ? 0.25 : -0.3) * gone * size * sign, mid = CGPoint(x: x + l.size.width / 2, y: y - size * 0.35)
                    pen.list.layer(opacity: share, filters: gone > 0.01 ? [.blur(0.05 * size * min(1, gone))] : [])
                    pen.list.transform(CGAffineTransform(a: z, b: 0, c: 0, d: z, tx: mid.x * (1 - z), ty: mid.y * (1 - z) + up))
                    paint(part, l, CGRect(x: x, y: y - first, width: l.size.width, height: l.size.height), d, e, pen)
                    pen.list.restore()
                }
            }
            roll(w.text, w.lines, w.env, w.spot.origin, new: false)
            return roll(text, lines, e, spot.origin, new: true)
        }
        if k >= 1 { return paint(text, lines, room(spot.size), d, e, pen) }
        if let between = w.between(text, k, e) {
            if w.lines.lines.count == 1, lines.lines.count == 1 { let l = between.lines(width: .infinity, atMost: 1, font: e.words); return paint(between, l, room(l.size), d, e, pen) }
            // In other lines than before.
            for one in w.pieces(lines.aligned(spot.width, e, turned), w.spot.origin, now.origin, k) {
                let part = between.attributedSubstring(from: one.range), l = part.lines(width: .infinity, atMost: 1, font: e.words)
                paint(part, l, CGRect(x: one.at.x, y: one.at.y - (l.lines.first?.baseline ?? 0), width: l.size.width, height: l.size.height), d, e, pen)
            }
            return
        }
        // Other words: each is where it was, or is to be.
        pen.list.layer()
        pen.list.layer(opacity: 1 - k, blend: .plusLighter)
        paint(w.text, w.lines, w.spot, d, w.env, pen)
        pen.list.restore()
        pen.list.layer(opacity: k, blend: .plusLighter)
        paint(text, lines, spot, d, e, pen)
        pen.list.restore()
        pen.list.restore()
    }
    private func paint(_ text: NSAttributedString, _ lines: TextLines, _ room: CGRect, _ d: Dye, _ e: EnvironmentValues, _ pen: Pen) {
        guard text.length > 0 else { return }
        let r = CGRect(x: pen.snap(room.minX), y: pen.snap(room.minY), width: room.width, height: room.height)
        // Words that are taken out leave a bar as wide as each line, from the letters' foot to a capital's head.
        if e.isBlank {
            var (r, lines) = (r, lines)
            // What is private keeps its room, and the cover lies in the middle of that.
            if !e.isTakenOut {
                lines = blank(text).measured(width: r.width, atMost: 0, font: e.words)
                r = CGRect(x: pen.snap(r.midX - lines.wide / 2), y: pen.snap(r.midY - lines.size.height / 2), width: lines.wide, height: lines.size.height)
            }
            let high = ((text.attribute(.font, at: 0, effectiveRange: nil) as? UIFont) ?? e.words).capHeight, round = high / 6
            for (i, one) in lines.lines.enumerated() {
                // What the words themselves said of their ink holds for their bar: each ink has one of its own, and that takes the letter before it in too.
                let w = isFull(i, lines) ? r.width : one.width, x = r.minX + (r.width - w) * lines.side(one, e, turned), part = NSRange(one.range.clamped(to: 0..<text.length))
                func ink(_ at: Int) -> (held: HeldInk?, color: UIColor?) { at < text.length ? (text.attribute(.heldInk, at: at, effectiveRange: nil) as? HeldInk, text.attribute(.foregroundColor, at: at, effectiveRange: nil) as? UIColor) : (nil, nil) }
                var from = part.location
                while from <= NSMaxRange(part) {
                    let its = ink(from)
                    var to = from + 1
                    while to < NSMaxRange(part), case let o = ink(to), o.held === its.held, o.color == its.color { to += 1 }
                    let low = from == part.location ? 0 : lines.pens[from - 1], up = to >= NSMaxRange(part) ? w : lines.pens[to] - TextBox.apart(e.words.pointSize)
                    let bar = pen.snap(CGRect(x: x + low, y: pen.snap(r.minY + one.baseline) - high, width: up - low, height: high))
                    pen.list.fill(.rounded(bar, [round, round, round, round], smooth: true), its.held.map { $0.make(r) } ?? its.color.map { .color($0.resolvedColor(with: e.traits).cgColor) } ?? d.ink(r), blend: d.blend.core, opacity: d.share * 0.16)
                    if to >= NSMaxRange(part) { break }
                    from = to
                }
            }
            return
        }
        let isLayer = pen.lay(d, e), lines = lines.aligned(r.width, e, turned)
        text.write(lines, at: r.origin, font: e.words, ink: d.words(d.isSpread ? text.inked(lines, at: r.origin, font: e.words, apart: true, scale: pen.scale) : r), tint: e.dye(TintShapeStyle()).color, apart: true, scale: pen.scale, into: pen.list)
        if isLayer { pen.list.restore() }
    }
}
extension PictureBox {
    func paint(_ pen: Pen) {
        var pen = pen
        pen.node = node
        let r = pen.snap(nudge == 0 ? frame : frame.offsetBy(dx: 0, dy: nudge))
        pen.moving = (node as? LeafNode<Image>)?.moving
        func put(_ i: Image, _ r: CGRect, _ e: EnvironmentValues, _ pen: Pen) { let (l, t) = i.sides(e); i.paint(CGRect(x: r.minX - l, y: r.minY, width: r.width + l + t, height: r.height), e, pen) }
        guard let w = node?.ways?[3] as? MovesPicture else { return put(image, r, env, pen) }
        let k = w.part
        if !w.isMoving { node!.ways![3] = nil }
        if k >= 1, !(w is SwapsSymbol) { return put(image, r, env, pen) }
        // Each as large as it is itself, both in the same middle.
        func room(_ s: CGSize) -> CGRect { pen.snap(CGRect(x: r.midX - s.width / 2, y: r.midY - s.height / 2, width: s.width, height: s.height)) }
        if let s = w as? SwapsSymbol {
            pen.moving = s.swap.goes
            put(w.image, room(w.size), w.env, pen)
            pen.moving = s.swap.comes
            return put(image, room(spot.size), env, pen)
        }
        pen.list.layer()
        pen.list.layer(opacity: 1 - k, blend: .plusLighter)
        put(w.image, room(w.size), w.env, pen)
        pen.list.restore()
        pen.list.layer(opacity: k, blend: .plusLighter)
        put(image, room(spot.size), env, pen)
        pen.list.restore()
        pen.list.restore()
    }
}
extension Image {
    /// Its px, and how large they are in points.
    @MainActor func pixels(_ e: EnvironmentValues) -> (CGImage, CGSize)? {
        switch own {
        case .pixels(let c, let s): return (c, CGSize(width: CGFloat(c.width) / s, height: CGFloat(c.height) / s))
        case .ui(let u) where u.symbolName == nil: return u.cgImage.map { ($0, u.size) }
        default:
            let s = natural(e), k = e.displayScale, list = DisplayList()
            list.transform(CGAffineTransform(scaleX: k, y: k))
            paint(CGRect(origin: .zero, size: s), e, Pen(list: list, scale: k))
            guard s.width > 0, s.height > 0 else { return nil }
            return (list.image(width: Int((s.width * k).rounded(.up)), height: Int((s.height * k).rounded(.up)), scale: 1), s)
        }
    }
    func look<T>(_ name: String) -> T? { looks.last { $0.0 == name }.flatMap { $0.1 as? T } }
    @MainActor func paint(_ r: CGRect, _ e: EnvironmentValues, _ pen: Pen) {
        guard !r.isEmpty else { return }
        let mode: TemplateRenderingMode? = look("renderingMode"), way: ListSampling = switch look("interpolation") ?? Interpolation.medium { case .none: .nearest; case .high: .four; default: .linear }
        let ink = pen.dye(ForegroundStyle(), e)
        if e.isBlank {
            let s = e.blankSymbol.side, r = symbolName == nil ? r : CGRect(x: r.midX - s / 2, y: r.midY - s / 2, width: s, height: s)
            return pen.list.fill(.rect(pen.snap(r)), ink.ink(r), blend: ink.blend.core, opacity: ink.share * 0.16)
        }
        // Nothing is where a symbol that there isn't would be.
        func symbol() { if let s = sign(e) { paintSymbol(s, r, e, pen) } }
        func catalogued(_ u: UIImage) {
            let u = mode == nil ? u : u.withRenderingMode(mode == .template ? .alwaysTemplate : .alwaysOriginal), shape = u.renderingMode == .alwaysTemplate
            picture(u, r, shape ? ink : nil, way, e, pen)
        }
        switch own {
        case .symbol: symbol()
        case .drawn(let size, let draw):
            var c = GraphicsContext()
            c.environment = e
            draw(&c)
            pen.list.save()
            pen.list.transform(CGAffineTransform(a: r.width / size.width, b: 0, c: 0, d: r.height / size.height, tx: r.minX, ty: r.minY))
            pen.list.clip(.rect(CGRect(origin: .zero, size: size)))
            GraphicsContext.write(c.marks.all, pen, e, in: CGRect(origin: .zero, size: size))
            pen.list.restore()
        case .ui(let u):
            if u.symbolName != nil, u.renderingMode != .alwaysOriginal { return symbol() }
            catalogued(u.seen(e.traits))
        case .pixels(let c, let s): picture(UIImage(cgImage: c, scale: s, orientation: .up), r, mode == .template ? ink : nil, way, e, pen)
        // What lies between the edges is stretched, also where the catalogue says to lay it again and again.
        case .named: if let u = kept?.seen(e.traits) { if u.symbolName != nil { return symbol() }; catalogued(u.resizingMode == .tile && u.isStretched ? u.resizableImage(withCapInsets: u.capInsets, resizingMode: .stretch) : u) }
        }
    }
    /// With an ink only where the picture is opaque counts.
    @MainActor private func picture(_ u: UIImage, _ r: CGRect, _ ink: Dye?, _ way: ListSampling, _ e: EnvironmentValues, _ pen: Pen) {
        var u = u
        // Of one that is askew, that is: its edges show their steps.
        let smooth = look("antialiased") ?? true
        if let (caps, way): (EdgeInsets, ResizingMode) = look("resizable"), caps != EdgeInsets() || way == .tile || u.isStretched { u = u.resizableImage(withCapInsets: UIEdgeInsets(top: caps.top, left: caps.leading, bottom: caps.bottom, right: caps.trailing), resizingMode: way == .tile ? .tile : .stretch) }
        guard let ink else { return u.write(into: pen.list, in: r, by: way, smooth: smooth) }
        if !ink.shadows.isEmpty { pen.list.layer(filters: ink.shadows.filters(e)) }
        defer { if !ink.shadows.isEmpty { pen.list.restore() } }
        if let c = ink.color { return u.withRenderingMode(.alwaysTemplate).write(into: pen.list, in: r, tint: c, blend: ink.blend.core, by: way, smooth: smooth) }
        pen.list.layer(opacity: ink.share, blend: ink.blend.core)
        pen.list.fill(.rect(r), ink.ink(r))
        pen.list.layer(blend: .destinationIn)
        u.write(into: pen.list, in: r, by: way, smooth: smooth)
        pen.list.restore()
        pen.list.restore()
    }
}
extension EnvironmentValues {
    /// Taken out: as all is, or as what is private.
    /// What is private is covered as it is; for a placeholder there are no words at all.
    var isTakenOut: Bool { redactionReasons.contains(.placeholder) }
    var isBlank: Bool { redactionReasons.contains(.placeholder) || redactionReasons.contains(.privacy) && told("privacySensitive") == true }
    /// The room of a symbol that is taken out, whichever it is, and the square that it leaves there.
    var blankSymbol: (room: CGFloat, side: CGFloat) {
        let l = symbolLook, (room, side): (CGFloat, CGFloat) = switch l.scale { case .small: (0.92, 0.78); case .medium: (1.162, 1); case .large: (1.51, 1.275) }
        return ((room * l.size * 3).rounded() / 3, (side * l.size * 3).rounded() / 3)
    }
}

// MARK: Canvases

extension InkBox {
    func paint(_ pen: Pen) {
        guard frame.width > 0, frame.height > 0 else { return }
        let r = pen.snap(frame)
        pen.list.save()
        pen.list.clip(.rect(r))
        pen.list.transform(CGAffineTransform(translationX: r.minX, y: r.minY))
        // What it mixes, it mixes with its own marks, not with what is below.
        let apart = marks.contains { if case .core(let c) = $0.mark, c.mixes { return true }; if case .fill(_, let s, _) = $0.mark, case .backdrop = s.own { return true }; return $0.blend != .normal }
        if apart { pen.list.layer(bounds: CGRect(origin: .zero, size: r.size)) }
        GraphicsContext.write(marks, pen, env, in: CGRect(origin: .zero, size: r.size))
        if apart { pen.list.restore() }
        pen.list.restore()
    }
}
extension GraphicsContext {
    /// `room`: the canvas, as far as it goes in the space that they are in. Something turned into it may come from as far beside it.
    @MainActor static func write(_ all: [Drawn], _ pen: Pen, _ e: EnvironmentValues, in room: CGRect) {
        let list = pen.list
        for one in all {
            list.save()
            var layers: [([Drawn], CGAffineTransform, Double, inverse: Bool)] = []
            for c in one.clips {
                switch c {
                case .path(let path, let evenOdd, false): list.clip(path.outline, evenOdd ? .evenOdd : .winding)
                case .path(let path, _, true): let p = CGMutablePath(); p.addRect(CGRect(x: -1e5, y: -1e5, width: 2e5, height: 2e5)); p.addPath(path.cgPath); list.clip(.path(p), .evenOdd)
                case .layer(let marks, let t, let share, let inverse): layers.append((marks, t, share, inverse))
                }
            }
            /// What the layers leave of it
            func finish() {
                if !layers.isEmpty {
                    for (marks, t, share, inverse) in layers {
                        list.layer(opacity: share, blend: inverse ? .destinationOut : .destinationIn)
                        list.transform(t)
                        write(marks, pen, e, in: room.applying(t.inverted()))
                        list.restore()
                    }
                    list.restore()
                }
                list.restore()
            }
            // How it is mixed with what is there is for what the layers leave of it.
            // A symbol is drawn as it is, whatever the mode.
            let isSymbol = if case .symbol = one.mark { true } else { false }, mode: CGBlendMode = isSymbol ? .normal : one.blend.own
            if !layers.isEmpty { list.layer(blend: mode) }
            // One shape alone needs no layer to be faint or to be mixed with what is there.
            let alone: Bool = switch one.mark { case .fill, .stroke, .image: one.filters.isEmpty; case .symbol: one.filters.allSatisfy { $0.turn == nil }; default: false }
            let blend = layers.isEmpty ? mode : .normal, layer = !alone && (!one.filters.isEmpty || one.opacity < 1 || blend != .normal) || { if case .layer = one.mark { true } else { false } }()
            // With what is behind it, and the filters are for that.
            if case .fill(let p, let s, let style) = one.mark, case .backdrop = s.own, layers.isEmpty, one.transform.isIdentity || one.clips.isEmpty {
                if one.opacity < 1 || blend != .normal { list.layer(opacity: one.opacity, blend: blend) }
                list.backdrop(one.filters.flatMap { $0.parts(e) }, in: p.applying(one.transform).outline, style.isEOFilled ? .evenOdd : .winding)
                if one.opacity < 1 || blend != .normal { list.restore() }
                list.restore()
                continue
            }
            // What is turned on the way is a picture of its own, and the filters before that are for what is in it.
            var turns = 0
            // Other colours are made of each mark of a layer, before they are mixed.
            if layer, case .layer(let marks) = one.mark, !one.filters.isEmpty, one.filters.allSatisfy({ $0.turn == nil && $0.parts(e).allSatisfy(\.isTint) }), marks.allSatisfy({ $0.blend == .normal }) {
                list.layer(opacity: one.opacity, blend: blend)
                list.transform(one.transform)
                write(marks.map { Drawn(mark: $0.mark, opacity: $0.opacity, blend: $0.blend, transform: $0.transform, clips: $0.clips, filters: $0.filters + one.filters) }, pen, e, in: room.applying(one.transform.inverted()))
                list.restore()
                finish()
                continue
            }
            if layer {
                let steps = one.filters.split(omittingEmptySubsequences: false) { $0.turn != nil }.map(Array.init), ways = one.filters.compactMap(\.turn)
                list.layer(opacity: one.opacity, blend: blend, filters: ListFilter.joined(steps.last!.flatMap { $0.parts(e) }))
                for (m, before) in zip(ways, steps).reversed() {
                    list.turned(room.insetBy(dx: -room.width, dy: -room.height), [m.m11, m.m21, m.m31, m.m12, m.m22, m.m32, m.m13, m.m23, m.m33])
                    list.layer(filters: ListFilter.joined(before.flatMap { $0.parts(e) }))
                    turns += 2
                }
            }
            else if !layers.isEmpty { list.save() }
            list.transform(one.transform)
            let share = layer ? 1 : CGFloat(one.opacity), mix = layer ? CGBlendMode.normal : blend
            switch one.mark {
            case .fill(let p, let s, let style):
                let d = dye(s, e), r = p.boundingRect
                if case .material(let all) = d.own { pen.material(all, in: p.outline, style.isEOFilled ? .evenOdd : .winding, share * d.share) }
                else { list.shaded(d, e) { list.fill(p.outline, d.ink(r), rule: style.isEOFilled ? .evenOdd : .winding, blend: mix, opacity: share * d.share, smooth: style.isAntialiased) } }
            case .stroke(let p, let s, let style): let d = dye(s, e); list.shaded(d, e) { list.stroke(p.outline, d.ink(p.boundingRect), ListLine(style), blend: mix, opacity: share * d.share) }
            case .text(let t, let r, let at, let anchor):
                let d = dye(t.shading, t.env)
                t.place(r, at, anchor) { text, lines, from, room in
                    list.shaded(d, e) { text.write(lines, at: from, font: t.env.words, ink: d.words(room), apart: true, scale: pen.scale, into: list) }
                }
            case .image(let i, let r, let at, let anchor):
                let size = r?.size ?? i.size, to = CGRect(origin: r?.origin ?? CGPoint(x: at.x - size.width * anchor.x, y: at.y - size.height * anchor.y), size: size)
                var e = i.env
                if let s = i.shading { e[told: "foregroundStyle"] = [AnyShapeStyle(Shaded(shading: s))] }
                if share < 1 || mix != .normal { list.layer(opacity: share, blend: mix) }
                i.own.paint(to, e, pen)
                if share < 1 || mix != .normal { list.restore() }
            case .layer(let marks): write(marks, pen, e, in: room.applying(one.transform.inverted()))
            case .symbol(let s, let r):
                guard s.size.width > 0, s.size.height > 0 else { break }
                // Each part of it is as faint as the canvas, and goes through its filters.
                let whole = DisplayList()
                whole.transform(CGAffineTransform(a: r.width / s.size.width, b: 0, c: 0, d: r.height / s.size.height, tx: r.minX, ty: r.minY))
                whole.append(s.list)
                list.append(whole, each: share, layer ? [] : one.filters.flatMap { $0.parts(e) })
            case .letters(let l, let units, let moved): l.write(units, moved, pen)
            case .core(let c): c.write(into: list)
            }
            for _ in 0..<turns { list.restore() }
            if layer || !layers.isEmpty { list.restore() }
            finish()
        }
    }
    /// A shading as a style, for what asks for one.
    struct Shaded: ShapeStyle { let shading: Shading; func resolve(in e: EnvironmentValues) -> AnyShapeStyle { if case .color(let c) = shading.own { AnyShapeStyle(c) } else if case .style(let s) = shading.own { AnyShapeStyle(s) } else { AnyShapeStyle(ForegroundStyle()) } } }
    /// The colours of a gradient. In linear light there are more of them between two that are far apart.
    private static func stops(_ g: Gradient, _ how: GradientOptions, _ e: EnvironmentValues) -> [Ink.Stop] {
        let all = e.straight(g)
        guard how.contains(.linearColor), all.count > 1 else { return all }
        func light(_ x: CGFloat) -> CGFloat { x <= 0.04045 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4) }
        func dark(_ x: CGFloat) -> CGFloat { x <= 0.0031308 ? x * 12.92 : 1.055 * pow(x, 1 / 2.4) - 0.055 }
        var out = [all[0]]
        for i in 1..<all.count {
            let (a, b) = (all[i - 1].color.rgba, all[i].color.rgba), from = all[i - 1].at, long = all[i].at - from
            for k in 1...16 {
                let t = CGFloat(k) / 16
                func part(_ x: CGFloat, _ y: CGFloat) -> CGFloat { dark(light(x) * (1 - t) + light(y) * t) }
                out.append((CGColor(srgbRed: part(a.0, b.0), green: part(a.1, b.1), blue: part(a.2, b.2), alpha: a.3 * (1 - t) + b.3 * t), from + long * t))
            }
        }
        return out
    }
    /// A gradient from 0 to 1 that goes on again and again, from one whole number before `low` to one after `high`.
    private static func again(_ stops: [Ink.Stop], _ low: CGFloat, _ high: CGFloat, _ how: GradientOptions) -> (all: [Ink.Stop], from: CGFloat, to: CGFloat) {
        let from = max(-500, low.rounded(.down)), to = min(500, max(high.rounded(.up), from + 1)), long = to - from
        var all: [Ink.Stop] = []
        for n in Int(from)..<Int(to) {
            let back = how.contains(.mirror) && n % 2 != 0, one = back ? stops.reversed().map { ($0.color, 1 - $0.at) } : stops.map { ($0.color, $0.at) }
            all += one.map { ($0.0, (CGFloat(n) + $0.1 - from) / long) }
        }
        return (all, from, to)
    }
    @MainActor private static func dye(_ s: Shading, _ e: EnvironmentValues) -> Dye {
        switch s.own {
        case .foreground: e.dye(ForegroundStyle())
        case .backdrop: unready("the backdrop of a canvas for anything but to fill a path, or under a layer that clips")
        case .color(let c): e.dye(c)
        case .style(let s): e.dye(s)
        case .palette(let all): all.first.map { dye($0, e) } ?? e.dye(ForegroundStyle())
        case .linear(let g, let a, let b, let how):
            { let stops = stops(g, how, e); return Dye(own: .room { r in
                let d = CGPoint(x: b.x - a.x, y: b.y - a.y), long = d.x * d.x + d.y * d.y
                guard how.again, long > 0 else { return .linear(stops, a, b) }
                // As often as the room is long along it.
                let at = [(r.minX, r.minY), (r.maxX, r.minY), (r.minX, r.maxY), (r.maxX, r.maxY)].map { (($0.0 - a.x) * d.x + ($0.1 - a.y) * d.y) / long }
                let (all, from, to) = again(stops, at.min()!, at.max()!, how)
                return .linear(all, CGPoint(x: a.x + d.x * from, y: a.y + d.y * from), CGPoint(x: a.x + d.x * to, y: a.y + d.y * to))
            }) }()
        case .radial(let g, let c, let a, let d, let b, let how):
            { let stops = (g as? AnyGradient).map { how.contains(.linearColor) ? stops($0.shown(e), how, e) : e.stops($0) } ?? stops(g as! Gradient, how, e); return Dye(own: .room { r in
                guard how.again, b > a else { return .radial(stops, c, a, d, b) }
                /// The circle that lies so far along the way from the first to the second.
                func circle(_ t: CGFloat) -> (CGPoint, CGFloat) { (CGPoint(x: c.x + (d.x - c.x) * t, y: c.y + (d.y - c.y) * t), a + (b - a) * t) }
                let far = hypot(max(abs(r.minX - c.x), abs(r.maxX - c.x)), max(abs(r.minY - c.y), abs(r.maxY - c.y))), apart = hypot(d.x - c.x, d.y - c.y)
                // Towards the middle too, until there is no circle left.
                let (all, from, to) = again(stops, -a / (b - a), (far - a) / max(b - a - apart, (b - a) / 8), how), (p, first) = circle(from), (q, last) = circle(to)
                guard first < 0 else { return .radial(all, p, first, q, last) }
                let cut = -first / (last - first)
                return .radial([(EnvironmentValues.color(all, at: cut), 0)] + all.filter { $0.at > cut }.map { ($0.color, ($0.at - cut) / (1 - cut)) }, circle(-a / (b - a)).0, 0, q, last)
            }) }()
        case .conic(let g, let c, let a, let how): { let stops = stops(g, how, e); return Dye(own: .room { _ in .angular(stops, c, a.radians) }) }()
        case .tiled(let i, let p, let r, let k): Dye(own: .room { _ in e.tiles(i, at: p, r, k) })
        }
    }
}
extension GraphicsContext.GradientOptions { var again: Bool { contains(.repeat) || contains(.mirror) } }
extension ListFilter {
    /// The colours turned around the greys, as style sheets do it too.
    static func hue(_ a: CGFloat) -> ListFilter {
        let c = cos(a), s = sin(a)
        return .colors([
            0.213 + c * 0.787 - s * 0.213, 0.715 - c * 0.715 - s * 0.715, 0.072 - c * 0.072 + s * 0.928, 0, 0,
            0.213 - c * 0.213 + s * 0.143, 0.715 + c * 0.285 + s * 0.140, 0.072 - c * 0.072 - s * 0.283, 0, 0,
            0.213 - c * 0.213 - s * 0.787, 0.715 - c * 0.715 + s * 0.715, 0.072 + c * 0.928 + s * 0.072, 0, 0, 0, 0, 0, 1, 0,
        ])
    }
}

// MARK: A picture of a view

/// A picture of a view.
@MainActor public final class ImageRenderer<Content: View>: ObservableObject, Observable {
    public let objectWillChange = PassthroughSubject<Void, Never>()
    public var content: Content { willSet { objectWillChange.send() } }
    public var proposedSize = ProposedViewSize.unspecified { willSet { objectWillChange.send() } }
    public var scale: CGFloat = 1 { willSet { objectWillChange.send() } }
    public var isOpaque = false { willSet { objectWillChange.send() } }
    public var colorMode = ColorRenderingMode.nonLinear { willSet { objectWillChange.send() } }
    /// Nothing that is drawn here is brighter than white.
    public var allowedDynamicRange: Image.DynamicRange? = .standard { willSet { objectWillChange.send() } }
    /// Whether who listens hears too that something which the last picture read is another.
    public var isObservationEnabled = false
    public init(content: Content) { self.content = content }
    private func drawn() -> (list: DisplayList, size: CGSize) {
        guard isObservationEnabled else { return taken() }
        return withObservationTracking(taken) { [weak self] in DispatchQueue.main.async { MainActor.assumeIsolated { self?.objectWillChange.send() } } }
    }
    /// The view by itself, in no window: it is as if it had just appeared.
    private func taken() -> (list: DisplayList, size: CGSize) {
        let v = HostView(frame: .zero), k = scale
        v.host.still = true
        v.host.more = { e in e.displayScale = k; e.colorScheme = .light }
        v.host.show(content)
        let size = v.host.size(proposedSize), list = DisplayList()
        v.frame = CGRect(origin: .zero, size: size)
        v.layoutIfNeeded()
        v.layer.writeOwn(into: list, scale: k)
        v.host.end()
        return (list, size)
    }
    public var cgImage: CGImage? {
        let (own, size) = drawn(), list = DisplayList()
        guard size.width > 0, size.height > 0 else { return nil }
        list.transform(CGAffineTransform(scaleX: scale, y: scale))
        list.append(own)
        // Colours that a screen of sRGB has lie in bytes; there is room for others only where there are some.
        let wide = list.isBeyond || colorMode == .extendedLinear
        return list.image(width: Int((size.width * scale).rounded(.up)), height: Int((size.height * scale).rounded(.up)), opaque: isOpaque, wide: wide, colorMode == .nonLinear ? wide ? CGColorSpace.extendedSRGB : CGColorSpace.sRGB : wide ? CGColorSpace.extendedLinearSRGB : CGColorSpace.linearSRGB)
    }
    public var uiImage: UIImage? { cgImage.map { UIImage(cgImage: $0, scale: scale, orientation: .up) } }
    public func render(rasterizationScale: CGFloat = 1, renderer: (CGSize, (CGContext) -> Void) -> Void) {
        let (list, size) = drawn()
        renderer(size) { c in
            // Its y goes down, and that of a context of Core Graphics up.
            c.saveGState()
            c.translateBy(x: 0, y: size.height)
            c.scaleBy(x: 1, y: -1)
            c.add(.list(list))
            c.restoreGState()
        }
    }
}
