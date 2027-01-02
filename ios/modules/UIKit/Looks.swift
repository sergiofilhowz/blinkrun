import CoreGraphics
@_spi(Modules) import QuartzCore

// What the system's own controls look like, in the sizes and colours that Apple's simulator shows (iOS 27.2). A view of UIKit and
// the control of SwiftUI that is made of it write the same.

@_spi(Modules) @MainActor public enum Looks {
    public static func ink(_ c: UIColor, _ t: UITraitCollection, _ share: CGFloat = 1) -> CGColor { let c = c.resolvedColor(with: t).cgColor; return share == 1 ? c : c.copy(alpha: c.alpha * share)! }
    /// What is made of the glass below it: that much darker, or lighter in the dark, by the same for every colour. In something that
    /// is still fading it is laid over it instead, which comes near.
    @_spi(Modules) public static func lit(_ by: CGFloat, dark: Bool, into list: DisplayList, _ draw: (CGColor) -> Void) {
        if list.isApart { return draw(CGColor(gray: dark ? 1 : 0, alpha: by)) }
        list.layer(blend: dark ? .plusLighter : .difference)
        draw(CGColor(gray: by, alpha: 1))
        list.restore()
    }
    /// Ends as round as they can be, with the system's softer curve.
    public static func capsule(_ r: CGRect) -> Outline { let n = min(r.width, r.height) / 2; return .rounded(r, [n, n, n, n], smooth: true) }
    /// Half of it is left where a control is off.
    static func dimmed(_ list: DisplayList, _ on: Bool, _ draw: () -> Void) { if on { draw() } else { list.layer(opacity: 0.5); draw(); list.restore() } }

    /// What each material does with what lies below it: 0 ultra thin, thin, regular, thick, ultra thick, 5 a bar's, and UIKit's old 6 extra light, 7 light, 8 dark.
    public static func material(_ level: Int, dark: Bool) -> [ListFilter] {
        switch level {
        case 0: [.blur(22.5), .tone(ListTone(0.549, dark ? [0.122, 0.491, 0.109, -0.028] : [0.346, 0.64, 0.022, -0.05]))]
        case 1: [.blur(29.5), .tone(ListTone(0.54, dark ? [0.12, 0.429, -0.243, 0.183] : [0.555, 0.589, -0.325, 0.141]))]
        case 2: [.blur(29.5), .tone(ListTone(0.375, dark ? [0.12, 0.474, -0.575, 0.306] : [0.776, 0.099, 0.347, -0.259]))]
        case 5: [.blur(22.5), .tone(ListTone(dark ? 0.497 : 0.275, dark ? [0.075, 0.89, -1.196, 0.575] : [0.699, 0.474, 0.229, -0.434]))]
        case 6: [.blur(20), .saturation(1.8), .colors(mixed(0.97, 0.82))]
        case 7: [.blur(30), .saturation(1.8), .colors(mixed(1, 0.3))]
        case 8: [.blur(20), .saturation(1.8), .colors(mixed(0.11, 0.73))]
        default: [.blur(43), .tone(ListTone(0.18, dark ? [0.122, 0.183, -0.218, 0.058] : [0.916, 0.006, 0.206, -0.169]))]
        }
    }
    /// What is seen in the light of a material: words by their levels, and shapes, which are another thing by the same names.
    public enum Lit: Int { case label, second, third, fourth, fill, secondFill, thirdFill, line }
    /// What each makes of the material it lies on. On the two thin ones words of the middle levels are paler in colour. Measured on a blue and an orange ground in both looks;
    /// by how light it is, each comes out within 3 levels of a line.
    public static func lit(_ what: Lit, on level: Int, dark: Bool) -> [ListFilter] {
        func tone(_ chroma: CGFloat, _ from: CGFloat, _ by: CGFloat) -> [ListFilter] { [.tone(ListTone(chroma, [from / 255, by, 0, 0]))] }
        let thin = level < 2
        return switch what {
        case .label: dark ? tone(0.03, 246, 0.02) : tone(0.05, 0, 0.042)
        case .second: dark ? tone(thin ? 1.03 : 1.5, 144.2, 0.345) : thin ? tone(1.1, 20, 0.51) : tone(2.1, 20.6, 0.46)
        case .third: dark ? tone(thin ? 1.18 : 1.7, 74.2, 0.72) : tone(thin ? 1 : 1.75, 10.6, 0.697)
        case .fourth, .secondFill: dark ? tone(1.41, 45.4, 0.818) : tone(1.4, 1.2, 0.844)
        case .fill: dark ? tone(1.74, 127.5, 0.49) : tone(1.95, 19.2, 0.355)
        case .thirdFill: dark ? tone(1.12, 28.5, 1) : tone(1.28, -20.3, 1)
        case .line: dark ? tone(1.73, 78.5, 0.63) : tone(1.73, 0, 0.745)
        }
    }
    private static func mixed(_ grey: CGFloat, _ share: CGFloat) -> [CGFloat] { let k = 1 - share, g = grey * share; return [k, 0, 0, 0, g, 0, k, 0, 0, g, 0, 0, k, 0, g, 0, 0, 0, 1, 0] }
    /// The words and signs of a bar's button that can't be pressed.
    public static func offInk(loud: Bool, dark: Bool) -> CGColor { dark ? CGColor(gray: 1, alpha: loud ? 0.28 : 0.245) : CGColor(gray: 0, alpha: loud ? 0.37 : 0.31) }
    /// UIKit makes its own plain ones pale twice.
    static func offItemInk(loud: Bool, dark: Bool) -> CGColor { let c = offInk(loud: loud, dark: dark); return loud ? c : c.copy(alpha: c.alpha * c.alpha)! }
    /// What a tint makes of glass: in the light it gets darker the darker that is, in the dark lighter the lighter it is. Its light and its saturation are those of HSL; a grey has neither hue nor that, and goes another way.
    static func tinted(_ c: [CGFloat], _ share: CGFloat, clear: Bool, dark: Bool) -> ListTint {
        let most = c.max()!, least = c.min()!, l = (most + least) / 2, isDark = dark && !clear
        let (from, way): (CGFloat, CGFloat) = isDark ? (-0.213, 1.7) : (-0.143, 1.134)
        if most - least < 1e-3 {
            let low = 1.18 * l - 0.209
            return ListTint(share: share, hair: !dark, low: [low, low, low], high: [CGFloat](repeating: low + (isDark ? 0.174 : 0.271), count: 3), from: from, way: way, chroma: 0.3)
        }
        let light: CGFloat = isDark ? 1.092 : 0.59, full: CGFloat = isDark ? 0.956 : 1.21
        let to = l * light, k = full * (1 - abs(2 * to - 1)) / (1 - abs(2 * l - 1))
        let other = c.map { max(0, min(1, to + ($0 - l) * k)) }
        return ListTint(share: share, hair: !dark, low: isDark ? c : other, high: isDark ? other : c, from: from, way: way)
    }
    /// The system's glass with its shadow.
    /// Small glass is another than large glass, and between 60 and 160 points the one becomes the other: in large glass hardly anything is sharp, its colour comes from farther away too, and its shadow is wide.
    /// `small`: how high it counts as, if not as high or wide as it is. `melted`: a container draws its pieces, each look of them over the one before; only the first has a shadow. `body`: the plate without its arrow.
    public static func glass(into list: DisplayList, _ s: Outline, clear: Bool = false, tint: CGColor? = nil, off: Bool = false, sheet: Bool = false, small: CGFloat? = nil, shade: Bool = true, melted: Int? = nil, body: Outline? = nil, dark: Bool) {
        if melted == nil, let pool = list.follower as? GlassPool { return pool.add(s, GlassPool.Look(clear: clear, tint: tint, off: off, dark: dark), list) }
        let small = small ?? min(s.bounds.width, s.bounds.height), isFirst = melted ?? 0 == 0
        let size = clear ? 0 : sheet ? 1 : max(0, min(1, (small - 60) / 100)), tone = dark && !sheet ? max(0, min(1, (small - 64) / 40)) : size
        func of(_ small: CGFloat, _ large: CGFloat, _ k: CGFloat) -> CGFloat { small + (large - small) * k }
        func tones(_ small: [CGFloat], _ large: [CGFloat]) -> [CGFloat] { zip(small, large).map { of($0, $1, tone) } }
        if shade, isFirst, !clear { list.shadow(s, CGSize(width: 0, height: 8), sigma: of(2.75, 17, size), CGColor(gray: 0, alpha: of(0.0125, dark ? 0.18 : 0.12, size)), hollow: true) }
        var g = clear ? ListGlass(wide: 1.3, narrow: 1.3, up: 1, down: 1, tone: ListTone(1.061, [0.125, 0.953, 0.002, 0.002]), dark: true)
            : dark ? ListGlass(wide: 15.5, narrow: of(0.35, 5.5, size), up: 0.05, down: 0.49, tone: ListTone(of(1.3, 1.34, tone), tones([0.1255, 0.979, -0.3455, -0.0335], [0.1264, 0.9, -0.4486, -0.103])), dark: true)
            : ListGlass(wide: 15.5, narrow: of(0.35, 5.7, size), up: 0.505, down: 0.05, tone: ListTone(of(0.945, 0.925, tone), tones([0.5216, 0.4739, 0.0483, -0.0517], [0.5328, 0.5418, 0.0158, -0.0953])), dark: false)
        if clear { (g.line, g.glow, g.more) = (0.264, 0.111, (1.54, 1.54)) } else { g.soft = dark ? of(0.42, 0.758, tone) : of(0, -0.114, tone) }
        if sheet {
            (g.wide, g.narrow, g.up, g.down) = dark ? (16, 7, 0.08, 0.5) : (16, 7, 0.5, 0.1)
            (g.tone, g.soft) = dark ? (ListTone(1.29, [0.1256, 0.9809, -0.5868, -0.0485]), 0.58) : (ListTone(0.95, [0.5215, 0.4972, -0.021, 0]), 0)
        } else if size > 0 {
            // The brighter it is there in the light, and the darker in the dark, the more of its colour comes from far away.
            g.away = (96, 100, (dark ? [0.331, -0.949, 1.078, -0.369] : [0.065, 0.142, 0.305, 0.04]).map { $0 * size }, dark ? 0.492 : 0.242)
        }
        if let c = tint?.rgba, c.3 > 0 { g.tint = tinted([c.0, c.1, c.2], c.3, clear: clear, dark: dark) }
        // What would have a tint, and can't be pressed.
        if off { g.soft = 0; g.away = nil; g.tint = nil; g.tone = dark ? ListTone(0, [0.231, 0.75, 0, 0]) : ListTone(0, [0.53, 0.31, 0, 0]); if !dark { (g.side, g.cap) = ((0.36, 0), (0.21, 0)) } }
        // The lens at its edge, which shows what lies farther in: it goes by how high the glass is up to a height.
        (g.reach, g.bend) = clear ? (16, 28.4) : sheet ? (18, 45) : (min(24, small / 4), min(45, small / 2))
        list.glass(g, in: s)
        // Its rim throws a pale shadow into it, farther from above, but not on a colour.
        let bare = 1 - (g.tint?.share ?? 0)
        if !clear, isFirst, bare > 0, case .rounded(let r, let corners, _) = body ?? s, r.width > 16, r.height > 16 {
            list.save()
            list.clip(s)
            list.shade(around: .rounded(r.insetBy(dx: 8, dy: 8), corners.map { max(0, $0 - 8) }, smooth: false), CGSize(width: 0, height: 7.5), sigma: of(2.6, 5, size), CGColor(gray: 0, alpha: of(0.0175, 0.02, size) * bare))
            list.restore()
        }
    }

    /// The glass of a loupe, over what it makes larger.
    static func lens(into list: DisplayList, _ s: Outline, dark: Bool) {
        var g = ListGlass(wide: 0, narrow: 0, up: 1, down: 1, tone: dark ? ListTone(1, [0.063, 0.937, 0, 0]) : ListTone(1, [0.03, 0.965, 0, 0]), dark: true)
        (g.reach, g.bend) = (13.5, 22)
        list.glass(g, in: s)
    }
    /// A piece of glass that a finger may be on: it is larger then, always by as much, and bright around the finger.
    @MainActor public final class Lift {
        public init() {}
        /// Where the finger is, as the piece is drawn.
        public var at = CGPoint.zero
        private var down = false, was: CGFloat = 0, swing: Swing?
        private var part: CGFloat { let to: CGFloat = down ? 1 : 0; return swing.map { was + (to - was) * $0.part } ?? to }
        public var isUp: Bool { down || swing?.isMoving == true }
        public func press(_ d: Bool) { if d != down { (was, down, swing) = (part, d, .toggle) } }
        /// Draws what lies on the piece `r`, and the light over it. `held`: this is what the finger is on.
        public func paint(_ r: CGRect, dark: Bool, tinted: Bool, bar: Bool = false, held: Bool = true, into list: DisplayList, _ own: () -> Void) {
            let part = part
            guard abs(part) > 0.001, r.width > 0 else { return own() }
            let k = 1 + 16 * part / r.width
            list.save()
            list.transform(CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: r.midX * (1 - k), ty: r.midY * (1 - k)))
            own()
            if held {
                list.save()
                list.clip(Looks.capsule(r))
                let far: CGFloat = 110, on = max(0, min(1, part))
                func light(_ most: CGFloat, _ all: CGFloat) -> Ink { .radial((0...10).map { i in let d = far * CGFloat(i) / 10; return (CGColor(gray: 1, alpha: on * (all + most * exp(-d * d / 3300))), CGFloat(i) / 10) }, at, 0, at, far / k) }
                list.fill(.rect(r), light(tinted || bar ? 0.3 : 0.33, 0))
                if tinted || bar {
                    list.layer(blend: .plusLighter)
                    list.fill(.rect(r), light(0.07, tinted ? 0 : 0.07))
                    list.restore()
                }
                list.restore()
            }
            list.restore()
        }
    }

    /// The light around a finger on a menu or a question, over all that is on that.
    final class Glow: UIView {
        private let alpha_: CGFloat, spread: CGFloat
        private var at: CGPoint?
        init(_ a: CGFloat, spread: CGFloat) { (alpha_, self.spread) = (a, spread); super.init(frame: .zero) }
        required init?(coder: NSCoder) { unready() }
        /// `p`: in the window; none takes it away.
        func show(_ p: CGPoint?, on v: UIView, _ corners: CGFloat) {
            guard let p else { at = nil; return removeFromSuperview() }
            v.addSubview(self)
            frame = v.bounds
            (layer.cornerRadius, layer.cornerCurve) = (corners, .continuous)
            at = convert(p, from: nil)
            setNeedsDisplay()
        }
        override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? { nil }
        override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
            guard let at else { return }
            let far = 2.4 * spread, stops: [Ink.Stop] = (0...10).map { i in let d = far * CGFloat(i) / 10; return (CGColor(gray: 1, alpha: alpha_ * exp(-d * d / (2 * spread * spread))), CGFloat(i) / 10) }
            list.fill(.rounded(bounds, layer.cornerRadius, smooth: true), .radial(stops, at, 0, at, far))
        }
    }

    public static let switchSize = CGSize(width: 63, height: 28)
    public static func toggle(into list: DisplayList, at p: CGPoint, on: Bool, _ swing: Swing? = nil, enabled: Bool, tint: CGColor?, thumb: CGColor? = nil, _ t: UITraitCollection) {
        dimmed(list, enabled) {
            let r = CGRect(origin: p, size: switchSize)
            list.fill(capsule(r), .color(ink(.tertiaryLabel, t)))
            // The thumb is there before the track has all of its colour, and of the colour's going nothing is seen for long.
            let part = swing?.part ?? 1, at = on ? part : 1 - part, full = swing.map { on ? 1 - pow(1 - $0.part(from: 0, to: 0.4, even: true), 1.5) : 1 - $0.part(from: 0, to: 0.2, even: true) } ?? (on ? 1 : 0)
            if full > 0 { let c = tint ?? ink(.systemGreen, t); list.fill(capsule(r), .color(full < 1 ? c.copy(alpha: c.alpha * full)! : c)) }
            list.fill(capsule(CGRect(x: p.x + 2 + 22 * at, y: p.y + 2, width: 37, height: 24)), .color(thumb ?? .white))
        }
    }
    /// 31 points high; the part of the track up to the thumb has the tint.
    /// `from`: where its colour begins, if that isn't its beginning. `bare`: it has no thumb, and is full at its end.
    public static func slider(into list: DisplayList, in r: CGRect, from: CGFloat? = nil, part: CGFloat, bare: Bool = false, enabled: Bool, tint: CGColor, rest: CGColor? = nil, thumb ink: CGColor? = .white, _ t: UITraitCollection) {
        dimmed(list, enabled) {
            let part = max(0, min(1, part)), thick: CGFloat = bare ? 7 : 6, track = CGRect(x: r.minX, y: r.midY - thick / 2, width: r.width, height: thick), x = (r.width - 37) * part
            list.save()
            list.clip(capsule(track))
            list.fill(.rect(track), .color(rest ?? CGColor(gray: t.userInterfaceStyle == .dark ? 1 : 0, alpha: 0.1)))
            // It ends under the middle of the thumb, but at both ends it is all or nothing.
            if let from {
                let a = (bare ? r.width * from : (r.width - 37) * from + 18.5), b = bare ? r.width * part : x + 18.5
                list.fill(capsule(CGRect(x: track.minX + min(a, b), y: track.minY, width: abs(b - a), height: thick)), .color(tint))
            } else if bare { list.fill(capsule(CGRect(x: track.minX, y: track.minY, width: r.width * part, height: thick)), .color(tint)) }
            else if part > 0 { list.fill(capsule(CGRect(x: track.minX, y: track.minY, width: part == 1 ? r.width : x + 18.5, height: 6)), .color(tint)) }
            list.restore()
            guard let ink else { return }
            let thumb = capsule(CGRect(x: r.minX + x.rounded(), y: r.minY + (r.height / 2 - 12).rounded(), width: 37, height: 24))
            list.shadow(thumb, CGSize(width: 0, height: 1), sigma: 5, CGColor(gray: 0, alpha: 0.14))
            list.fill(thumb, .color(ink))
        }
    }
    /// The dots under a slider, where its thumb may stand.
    public static func dots(into list: DisplayList, in r: CGRect, at all: [CGFloat], _ scale: CGFloat, _ t: UITraitCollection) {
        guard !all.isEmpty else { return }
        let ink = self.ink(.tertiaryLabel, t)
        for p in all {
            // Each is a view of its own, and no more of it is seen than has room there.
            let at = CGRect(x: r.minX + 16.5 + (r.width - 37) * p, y: r.minY + 22.5, width: 3, height: 3)
            list.save()
            list.clip(.rect(CGRect(x: (at.minX * scale).rounded(.down) / scale, y: (at.minY * scale).rounded(.down) / scale, width: 3, height: 3)))
            list.fill(.ellipse(at), .color(ink))
            list.restore()
        }
    }
    /// The ground of a field with a rounded border.
    public static func field(into list: DisplayList, in r: CGRect, enabled: Bool, ground: CGColor? = nil, _ t: UITraitCollection) {
        let shape = Outline.rounded(r, 5), px = 1 / max(1, t.displayScale), dark = t.userInterfaceStyle == .dark
        list.fill(shape, .color(ground ?? (dark ? CGColor(gray: enabled ? 0 : 0.11, alpha: 1) : CGColor(gray: enabled ? 1 : 0.98, alpha: 1))))
        list.stroke(.rounded(r.insetBy(dx: px / 2, dy: px / 2), 5 - px / 2), .color(CGColor(gray: dark ? 1 : 0, alpha: enabled ? 0.2 : 0.17)), ListLine(px))
    }
    /// The tint that the app gave, or the system's own for this, which isn't that of its buttons.
    static func caretInk(_ v: UIView) -> CGColor { isBlue(v) ? CGColor(red: 66.0 / 255, green: 107.0 / 255, blue: 242.0 / 255, alpha: 1) : ink(v.tintColor, v.traitCollection) }
    /// The ground of what is chosen, and the ink of its two handles. Those of the system's blue are darker than it.
    public static func choice(_ v: UIView) -> CGColor {
        let dark = v.traitCollection.userInterfaceStyle == .dark
        return isBlue(v) ? CGColor(srgbRed: 0, green: 0.345, blue: 0.69, alpha: dark ? 0.33 : 0.2) : ink(v.tintColor, v.traitCollection, dark ? 0.33 : 0.2)
    }
    /// The plate under words that are carried away: the ground of their text, or if it has none a paler or darker shade of what shows that they are chosen.
    static func plate(_ v: UIView) -> CGColor {
        let t = v.traitCollection, dark = t.userInterfaceStyle == .dark
        if let own = v.backgroundColor.map({ ink($0, t) }), own.alpha > 0 { return own }
        if isBlue(v) { return dark ? CGColor(srgbRed: 11 / 255, green: 41 / 255, blue: 76 / 255, alpha: 1) : CGColor(srgbRed: 179 / 255, green: 200 / 255, blue: 223 / 255, alpha: 1) }
        let c = ink(v.tintColor.resolvedColor(with: t), t), k: CGFloat = dark ? 0.33 : 0.3, all = c.components ?? [0, 0, 0, 1], rest: CGFloat = dark ? 0 : 1 - k
        func part(_ i: Int) -> CGFloat { all[all.count > 2 ? i : 0] * k + rest }
        return CGColor(srgbRed: part(0), green: part(1), blue: part(2), alpha: 1)
    }
    /// How far the middle of a handle's dot is from its line
    public static let handleOff: CGFloat = 5.08
    static let handleRound: CGFloat = 16.5
    /// A line and a dot at both ends of words that are chosen, by the lines
    public static func handles(into list: DisplayList, _ a: CGRect?, _ b: CGRect?, of v: UIView, _ scale: CGFloat) {
        if let a { handle(into: list, a, first: true, handleInk(v), scale) }
        if let b { handle(into: list, b, first: false, handleInk(v), scale) }
    }
    static func handle(into list: DisplayList, _ at: CGRect, first: Bool, _ ink: CGColor, _ scale: CGFloat) {
        let r = CGRect(x: (at.minX * scale).rounded() / scale, y: at.minY, width: at.width, height: at.height), y = first ? at.minY - handleOff : at.maxY + handleOff
        let dot = Outline.ellipse(CGRect(x: r.midX - handleRound / 2, y: y - handleRound / 2, width: handleRound, height: handleRound))
        list.shadow(dot, CGSize(width: 0, height: 2), sigma: 8, CGColor(gray: 0, alpha: 0.28), hollow: false)
        list.fill(capsule(r), .color(ink))
        list.fill(dot, .color(ink))
    }
    static func handleInk(_ v: UIView) -> CGColor { isBlue(v) ? CGColor(srgbRed: 20 / 255, green: 111 / 255, blue: 225 / 255, alpha: 1) : ink(v.tintColor, v.traitCollection) }
    private static func isBlue(_ v: UIView) -> Bool { let c = v.tintColor.resolvedColor(with: v.traitCollection).cgColor; return c == UIColor.tintColor.resolvedColor(with: v.traitCollection).cgColor || c == UIColor.systemBlue.resolvedColor(with: v.traitCollection).cgColor }
    /// The line where the next letter goes, in a view.
    public static func caret(into list: DisplayList, in r: CGRect, of v: UIView) {
        let seen = Blink.seen(v, r), c = caretInk(v)
        if seen > 0 { list.fill(capsule(CGRect(x: r.minX - 1, y: r.minY, width: 2, height: r.height)), .color(seen < 1 ? c.copy(alpha: c.alpha * seen)! : c)) }
    }
    public static let stepperSize = CGSize(width: 94, height: 32)
    public static func stepper(into list: DisplayList, at p: CGPoint, less: Bool, more: Bool, _ t: UITraitCollection) {
        let r = CGRect(x: p.x + 2 / 3, y: p.y, width: 93, height: 32), line = ListLine(1.77, cap: .round)
        list.fill(capsule(r), .color(ink(.quaternaryLabel, t, 0.5)))
        list.fill(capsule(CGRect(x: p.x + 140 / 3, y: p.y + 4, width: 1, height: 24)), .color(ink(.tertiaryLabel, t)))
        func bar(_ x: CGFloat, _ on: Bool, up: Bool) {
            let c = ink(on ? .label : .tertiaryLabel, t), y = p.y + 16 + 0.12, m = CGMutablePath(), n = 6.5 - 0.88
            m.move(to: CGPoint(x: x - n, y: y)); m.addLine(to: CGPoint(x: x + n, y: y))
            if up { m.move(to: CGPoint(x: x, y: y - n)); m.addLine(to: CGPoint(x: x, y: y + n)) }
            // Two lines that cross are one shape, whatever shows through them.
            list.layer(opacity: c.alpha)
            list.stroke(.path(m), .color(c.copy(alpha: 1)!), line)
            list.restore()
        }
        bar(p.x + 23.5, less, up: false)
        bar(p.x + 70.2, more, up: true)
    }
    /// The ground of what is beside each other to choose from, and the plate under the one that is chosen.
    public static func segments(into list: DisplayList, in r: CGRect, on: CGRect?, ink own: CGColor? = nil, ground: CGColor? = nil, _ t: UITraitCollection) {
        if let ground { list.fill(capsule(r), .color(ground)) }
        list.fill(capsule(r), .color(ink(.tertiarySystemFill, t)))
        guard let on else { return }
        list.fill(capsule(on.insetBy(dx: 2, dy: 2)), .color(own ?? (t.userInterfaceStyle == .dark ? CGColor(red: 90 / 255, green: 90 / 255, blue: 95 / 255, alpha: 1) : CGColor(gray: 1, alpha: 1))))
    }
    public static func scopes(into list: DisplayList, in r: CGRect, on: CGRect?, dark: Bool) {
        glass(into: list, capsule(r), dark: dark)
        if let on { list.fill(capsule(on.insetBy(dx: 4, dy: 4)), .color(CGColor(gray: 0, alpha: dark ? 0.7 : 0.078))) }
    }
    public static let tabPicture = Symbol.Look(size: 18, weight: UIFont.Weight.medium.rawValue, scale: .large), tabMiddle: CGFloat = 20
    /// The tabs at the bottom lie a little over each other, and `over` says how far. All are as wide as the longest of their names asks, or wider where there are four or five,
    /// which take all the room; where that leaves too little, each has the room of its own name, more or less of it as the screen has more or less. Measured with 91 bars.
    public static func tabs(_ names: [String], picture: CGFloat = 0, in room: CGFloat = 352, font own: UIFont? = nil) -> (wide: [CGFloat], over: CGFloat) {
        let font = own ?? .systemFont(ofSize: 10, weight: .medium), words = names.map { (NSAttributedString(string: $0, attributes: [.font: font]).size().width * 3).rounded(.up) / 3 }, n = CGFloat(names.count), widest = max(54, words.max() ?? 0)
        func even(_ w: CGFloat) -> ([CGFloat], CGFloat) { (names.map { _ in w }, n > 1 ? max(8, (n * w - room) / (n - 1)) : 0) }
        if n < 2 { return even(min(widest + 40, room - 48)) }
        let most = (room + 8 * (n - 1)) / n
        if n < 4 { return even(min(widest + 40, most)) }
        let own = words.map { max(54, $0 + 12) }, all = own.reduce(0, +), loose = room - 28 >= 1.2 * all
        if loose {
            // All the room, and a little more where four have short names.
            let full = most + (n > 4 ? 0.2 : widest > 54 || picture > 32 ? 1 : 4), w = n > 4 ? full : max(widest + 40, full)
            if n > 4 ? widest + 20 <= w : (n * w - room) / (n - 1) < 24 { return even(w) }
        }
        let over: CGFloat = loose ? 28 : 20, free = room - over
        return (own.map { over + (all < free ? $0 * free / all : $0 - (all - free) / n) }, over)
    }
    /// Those beside one to search in that stands apart: three or four take all the room that leaves, and two where the row is `full`.
    public static func tabsBeside(_ names: [String], full: Bool, in room: CGFloat = 282) -> (wide: [CGFloat], over: CGFloat) {
        if names.count == 2, full { return ([room / 2, room / 2], 0) }
        if names.count == 3 { return fullTabs(3, in: room) }
        let font = UIFont.systemFont(ofSize: 10, weight: .medium)
        if names.count > 3, !names.contains(where: { NSAttributedString(string: $0, attributes: [.font: font]).size().width > 56 }) { return (names.map { _ in 76 }, (76 * CGFloat(names.count) - room) / CGFloat(names.count - 1)) }
        return tabs(names, in: room)
    }
    /// Under what an app has over them, few tabs are as wide as that.
    public static func fullTabs(_ n: Int, in room: CGFloat = 352) -> (wide: [CGFloat], over: CGFloat) {
        guard n > 1 else { return ([CGFloat](repeating: room, count: n), 0) }
        let w = (room + 8 * CGFloat(n - 1)) / CGFloat(n) + 4 / 3
        return ([CGFloat](repeating: w, count: n), (CGFloat(n) * w - room) / CGFloat(n - 1))
    }
    /// On a phone that lies on its side a name is beside its picture, and a tab is as wide as the two of them.
    public static let tabPictureLying = Symbol.Look(size: 17.2, weight: UIFont.Weight.regular.rawValue, scale: .medium)
    public static func tab(lying name: String, _ picture: CGFloat?) -> CGFloat {
        let font = UIFont.systemFont(ofSize: 12), wide = NSAttributedString(string: name, attributes: [.font: font]).lines(font: font).size.width
        return max(66, (picture.map { $0 + 8 } ?? 7) + (wide * 3).rounded(.up) / 3 + 18)
    }
    /// What lies under the one that shows
    public static func tabOn(into list: DisplayList, _ r: CGRect, dark: Bool) {
        list.backdrop([.colors(dark ? [0.852, 0, 0, 0, -0.068, 0, 0.852, 0, 0, -0.068, 0, 0, 0.852, 0, -0.068, 0, 0, 0, 1, 0] : [1.137, 0, 0, 0, -0.204, 0, 1.137, 0, 0, -0.204, 0, 0, 1.137, 0, -0.204, 0, 0, 0, 1, 0])], in: capsule(r))
    }
    /// Where a picture is that has the middle of what it is lined up by at a point: a symbol's line of letters, and not all of its room.
    static func place(_ i: UIImage, middle c: CGPoint, scale: CGFloat) -> CGRect {
        func px(_ v: CGFloat) -> CGFloat { (v * scale).rounded() / scale }
        let s = i.size, e = i.alignmentRectInsets
        return CGRect(x: px(c.x - (s.width + e.left - e.right) / 2), y: px(c.y - (s.height + e.top - e.bottom) / 2), width: s.width, height: s.height)
    }
    /// What a tab says at its corner. Without a font it is that of a bar whose app says nothing of looks.
    struct Badge { var words: String?, font: UIFont?, ink = CGColor(gray: 1, alpha: 1), ground: CGColor, by = UIOffset.zero, wordsBy = UIOffset.zero
        init(words: String?, ground: CGColor) { (self.words, self.ground) = (words, ground) } }
    static func tab(into list: DisplayList, in r: CGRect, _ picture: UIImage?, turned: Bool, flip: Bool = false, _ name: String, badge: Badge, on: Bool, ink: CGColor, words: CGColor, font own: UIFont?, by: UIOffset = .zero, isRound: Bool = false, scale: CGFloat) {
        func px(_ v: CGFloat) -> CGFloat { (v * scale).rounded() / scale }
        // A picture that lies there without a name isn't quite in the middle.
        let lies = r.height < 50, isBare = name.isEmpty && picture != nil, across = lies && !isRound ? isBare ? r.midX + 3.167 : picture.map { r.minX + 6 + $0.size.width / 2 } ?? r.midX : r.midX, down = lies || isRound ? r.midY : tabMiddle
        if let picture {
            let at = place(picture, middle: CGPoint(x: across, y: down), scale: scale)
            if turned { list.mirror(in: at) }
            picture.write(into: list, in: at, tint: picture.renderingMode == .alwaysOriginal ? nil : ink)
            if turned { list.mirror(in: at) }
        }
        /// Too long a line has its letters nearer to each other. Without a middle from top to bottom it ends at the foot of its room.
        func line(_ t: String, _ f: UIFont, _ c: CGColor, middle x: CGFloat, _ y: CGFloat? = nil, foot: CGFloat = 0, _ room: CGFloat) -> CGFloat {
            var s = NSAttributedString(string: t, attributes: [.font: f]), l = s.lines(width: room, atMost: 1, font: f)
            if l.truncated, let one = s.tightened(l, room, f) { s = one; l = s.lines(width: room, atMost: 1, font: f) }
            let wide = min(room, l.size.width)
            s.write(l, at: CGPoint(x: px(x - wide / 2), y: px(y.map { $0 - l.size.height / 2 } ?? foot - (l.size.height * 3).rounded(.up) / 3)), font: f, color: c, into: list)
            return wide
        }
        // Of more lines there is the first one.
        let from = picture.map { r.minX + 14 + $0.size.width } ?? r.minX + 15, mid = (lies ? isBare ? across + picture!.size.width / 2 + 8 : (from + r.maxX - 12) / 2 : r.midX) + by.horizontal
        let long = isRound ? 0 : line(name.prefix { !$0.isNewline }.description, own ?? .systemFont(ofSize: lies ? 12 : 10, weight: on ? .semibold : lies ? .regular : .medium), words, middle: mid, lies ? r.midY + by.vertical : nil, foot: 47 + by.vertical, lies ? r.width : max(54, r.width - 22))
        if let t = badge.words {
            // At the picture's corner where a line ends, and no further out of the tab than the glass goes
            let f = badge.font ?? .systemFont(ofSize: 12, weight: .medium), size = NSAttributedString(string: t, attributes: [.font: f]).size(), high = (size.height * 3).rounded(.up) / 3 + 4, w = min(64, max(high, (size.width * 3).rounded(.up) / 3 + 8))
            // On its side it stands at the end of the name.
            var b = CGRect(x: px(min(lies && !isRound ? mid + long / 2 - 5 : r.midX + (picture?.size.width ?? 0) / 2 - 5, r.maxX + 4 - w)), y: lies && !isRound ? 0 : 2, width: w, height: high).offsetBy(dx: badge.by.horizontal, dy: badge.by.vertical)
            if flip { b.origin.x = r.minX + r.maxX - b.maxX }
            list.fill(capsule(b), .color(badge.ground))
            _ = line(t, f, badge.ink, middle: b.midX + badge.wordsBy.horizontal, b.midY + badge.wordsBy.vertical, w - 7.9)
        }
    }
    /// The dots of pages: how far from one another, how large, and the room of each. `less`: how many at each end are smaller, for there are more of them than are seen.
    public static let dotRoom: CGFloat = 29 / 3.0
    /// How wide the room of a dot is with text of this size; the next one is 8 points on.
    static func dotRoom(_ t: UITraitCollection) -> CGFloat { let i = t.preferredContentSizeCategory.place; return i == 3 ? dotRoom : i < 3 ? 26 / 3.0 : i == 4 ? 11 : 12 }
    static func dot(into list: DisplayList, _ r: CGRect, _ ink: CGColor, part: CGFloat = 1) { let s = r.width * 0.786 * part; list.fill(.ellipse(CGRect(x: r.midX - s / 2, y: r.midY - s / 2, width: s, height: s)), .color(ink)) }
    public static func progress(into list: DisplayList, in r: CGRect, part: CGFloat, tint: CGColor, track: CGColor? = nil, round: Bool = true, _ t: UITraitCollection) {
        func bar(_ w: CGFloat) -> Outline { let r = CGRect(x: r.minX, y: r.minY, width: w, height: r.height); return round ? capsule(r) : .rect(r) }
        list.fill(bar(r.width), .color(track ?? ink(.systemFill, t)))
        // However little it is, it can be seen.
        let p = max(0, min(1, part)), w = round && p > 0 ? max(2 * r.height, r.width * p) : r.width * p
        if w > 0 { list.fill(bar(min(w, r.width)), .color(tint)) }
    }
    /// Eight strokes, one brighter than the next. It is seen at one moment of its turn, always the same.
    public static func spinner(into list: DisplayList, in r: CGRect, _ color: CGColor, large: Bool? = nil) {
        let k = min(r.width, r.height), large = large ?? (k > 28), out: CGFloat = large ? 17.5 * k / 37 : k / 2, long: CGFloat = large ? 12.67 * k / 37 : k / 3, wide: CGFloat = large ? 5 * k / 37 : 2.67 * k / 20
        // Round once a second, from one of the eight to the next.
        let step = Frame.spinsNot ? 0 : Int((Frame.time * 8).rounded(.down).truncatingRemainder(dividingBy: 8))
        if !Frame.spinsNot { Frame.moves = true }
        for i in 0..<8 {
            let a = CGFloat(i + step) * .pi / 4 - .pi / 2, p = CGMutablePath()
            p.move(to: CGPoint(x: r.midX + cos(a) * (out - long + wide / 2), y: r.midY + sin(a) * (out - long + wide / 2)))
            p.addLine(to: CGPoint(x: r.midX + cos(a) * (out - wide / 2), y: r.midY + sin(a) * (out - wide / 2)))
            list.stroke(.path(p), .color(color.copy(alpha: color.alpha * [0.27, 0.27, 0.27, 0.417, 0.56, 0.705, 0.85, 0.27][i])!), ListLine(wide, cap: .round))
        }
    }
    /// What takes so much of every colour
    static func darker(_ k: CGFloat) -> [CGFloat] { [k, 0, 0, 0, 0, 0, k, 0, 0, 0, 0, 0, k, 0, 0, 0, 0, 0, 1, 0] }
    /// The round well of a colour picker, 28 points wide.
    /// The wheel of all colours, paler towards the middle. With a colour only its edge is left, and nothing is between the two.
    /// It is as large as its room, and never more than 36 points.
    public static func well(into list: DisplayList, in r: CGRect, _ color: CGColor?) {
        let c = CGPoint(x: r.midX, y: r.midY), wheel = CGMutablePath(), all = min(18, r.width / 2, r.height / 2)
        func round(_ n: CGFloat) -> CGRect { CGRect(x: c.x - n, y: c.y - n, width: 2 * n, height: 2 * n) }
        wheel.addEllipse(in: round(all))
        if color != nil { wheel.addEllipse(in: round(all - 3)) }
        list.fill(.path(wheel), .angular(ring.enumerated().map { ($1, CGFloat($0) / 24) } + [(ring[0], 1)], c, 0), rule: .evenOdd)
        list.fill(.path(wheel), .radial([(CGColor(gray: 0.91, alpha: 1), 0), (CGColor(gray: 0.91, alpha: 0), 1)], c, 0, c, all), rule: .evenOdd)
        if let color { list.fill(.ellipse(round(all - 5)), .color(color)) }
    }
    private static let ring: [CGColor] = [0xE83632, 0xD93C6D, 0xC5389F, 0xB733D0, 0x9D38D8, 0x803ADF, 0x6339E8, 0x576CE8, 0x4498E8, 0x37C0E5, 0x37CFC6, 0x3ADAA2, 0x36E783, 0x54E867, 0x6BE849, 0x82E737, 0xA0E439, 0xC1E438, 0xE3E234, 0xE8CF3B, 0xE8B638, 0xE89F38, 0xE88338, 0xE8633A].map { CGColor(red: CGFloat($0 >> 16 & 255) / 255, green: CGFloat($0 >> 8 & 255) / 255, blue: CGFloat($0 & 255) / 255, alpha: 1) }
}
