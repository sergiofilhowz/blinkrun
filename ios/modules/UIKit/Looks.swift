import CoreGraphics

// What the system's own controls look like, in the sizes and colours that Apple's simulator shows (iOS 27.2). A view of UIKit and
// the control of SwiftUI that is made of it write the same.

@_spi(Modules) @MainActor public enum Looks {
    public static func ink(_ c: UIColor, _ t: UITraitCollection, _ share: CGFloat = 1) -> CGColor { let c = c.resolvedColor(with: t).cgColor; return share == 1 ? c : c.copy(alpha: c.alpha * share)! }
    /// Ends as round as they can be, with the system's softer curve.
    public static func capsule(_ r: CGRect) -> Outline { let n = min(r.width, r.height) / 2; return .rounded(r, [n, n, n, n], smooth: true) }
    /// Half of it is left where a control is off.
    private static func dimmed(_ list: DisplayList, _ on: Bool, _ draw: () -> Void) { if on { draw() } else { list.layer(opacity: 0.5); draw(); list.restore() } }

    public static let switchSize = CGSize(width: 63, height: 28)
    public static func toggle(into list: DisplayList, at p: CGPoint, on: Bool, enabled: Bool, tint: CGColor?, thumb: CGColor? = nil, _ t: UITraitCollection) {
        dimmed(list, enabled) {
            let r = CGRect(origin: p, size: switchSize)
            list.fill(capsule(r), .color(ink(.tertiaryLabel, t)))
            if on { list.fill(capsule(r), .color(tint ?? ink(.systemGreen, t))) }
            list.fill(capsule(CGRect(x: p.x + (on ? 24 : 2), y: p.y + 2, width: 37, height: 24)), .color(thumb ?? .white))
        }
    }
    /// 31 points high; the part of the track up to the thumb has the tint.
    public static func slider(into list: DisplayList, in r: CGRect, part: CGFloat, enabled: Bool, tint: CGColor, _ t: UITraitCollection) {
        dimmed(list, enabled) {
            let part = max(0, min(1, part)), track = CGRect(x: r.minX, y: r.midY - 3, width: r.width, height: 6), x = (r.width - 37) * part
            list.save()
            list.clip(capsule(track))
            list.fill(.rect(track), .color(CGColor(gray: t.userInterfaceStyle == .dark ? 1 : 0, alpha: 0.1)))
            // It ends under the middle of the thumb, but at both ends it is all or nothing.
            if part > 0 { list.fill(capsule(CGRect(x: track.minX, y: track.minY, width: part == 1 ? r.width : x + 18.5, height: 6)), .color(tint)) }
            list.restore()
            let thumb = capsule(CGRect(x: r.minX + x.rounded(), y: r.minY + 4, width: 37, height: 24))
            list.shadow(thumb, CGSize(width: 0, height: 1), sigma: 5, CGColor(gray: 0, alpha: 0.14))
            list.fill(thumb, .color(.white))
        }
    }
    /// The ground of a field with a rounded border.
    public static func field(into list: DisplayList, in r: CGRect, enabled: Bool, _ t: UITraitCollection) {
        let shape = Outline.rounded(r, 5), px = 1 / max(1, t.displayScale), dark = t.userInterfaceStyle == .dark
        list.fill(shape, .color(dark ? CGColor(gray: enabled ? 0 : 0.11, alpha: 1) : CGColor(gray: enabled ? 1 : 0.98, alpha: 1)))
        list.stroke(.rounded(r.insetBy(dx: px / 2, dy: px / 2), 5 - px / 2), .color(CGColor(gray: dark ? 1 : 0, alpha: enabled ? 0.2 : 0.17)), ListLine(px))
    }
    /// The line where the next letter goes. A real one comes and goes; this one is there.
    public static func caret(into list: DisplayList, in r: CGRect, _ color: CGColor) { list.fill(capsule(CGRect(x: r.minX - 1, y: r.minY, width: 2, height: r.height)), .color(color)) }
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
    public static func progress(into list: DisplayList, in r: CGRect, part: CGFloat, tint: CGColor, _ t: UITraitCollection) {
        list.fill(capsule(r), .color(ink(.systemFill, t)))
        let w = r.width * max(0, min(1, part))
        if w > 0 { list.fill(capsule(CGRect(x: r.minX, y: r.minY, width: w, height: r.height)), .color(tint)) }
    }
    /// Eight strokes, one brighter than the next. It is seen at one moment of its turn, always the same.
    public static func spinner(into list: DisplayList, in r: CGRect, _ color: CGColor) {
        let k = min(r.width, r.height), large = k > 28, out: CGFloat = large ? 17.5 * k / 37 : k / 2, long: CGFloat = large ? 12.67 * k / 37 : k / 3, wide: CGFloat = large ? 5 * k / 37 : 2.67 * k / 20
        for i in 0..<8 {
            let a = CGFloat(i) * .pi / 4 - .pi / 2, p = CGMutablePath()
            p.move(to: CGPoint(x: r.midX + cos(a) * (out - long + wide / 2), y: r.midY + sin(a) * (out - long + wide / 2)))
            p.addLine(to: CGPoint(x: r.midX + cos(a) * (out - wide / 2), y: r.midY + sin(a) * (out - wide / 2)))
            list.stroke(.path(p), .color(color.copy(alpha: color.alpha * [0.27, 0.27, 0.27, 0.417, 0.56, 0.705, 0.85, 0.27][i])!), ListLine(wide, cap: .round))
        }
    }
    /// The round well of a colour picker, 28 points wide.
    public static func well(into list: DisplayList, in r: CGRect, _ color: CGColor, _ t: UITraitCollection) {
        let c = CGPoint(x: r.midX, y: r.midY)
        func round(_ n: CGFloat) -> Outline { .ellipse(CGRect(x: c.x - n, y: c.y - n, width: 2 * n, height: 2 * n)) }
        list.fill(round(14), .angular(ring.enumerated().map { ($1, CGFloat($0) / 24) } + [(ring[0], 1)], c, 0))
        // Paler towards the middle.
        list.fill(round(14), .radial([(CGColor(gray: 1, alpha: 0.17), 0), (CGColor(gray: 1, alpha: 0), 1)], c, 11, c, 13.8))
        list.fill(round(11), .color(ink(.systemBackground, t)))
        list.fill(round(9), .color(color))
    }
    private static let ring: [CGColor] = [0xE83632, 0xD93C6D, 0xC5389F, 0xB733D0, 0x9D38D8, 0x803ADF, 0x6339E8, 0x576CE8, 0x4498E8, 0x37C0E5, 0x37CFC6, 0x3ADAA2, 0x36E783, 0x54E867, 0x6BE849, 0x82E737, 0xA0E439, 0xC1E438, 0xE3E234, 0xE8CF3B, 0xE8B638, 0xE89F38, 0xE88338, 0xE8633A].map { CGColor(red: CGFloat($0 >> 16 & 255) / 255, green: CGFloat($0 >> 8 & 255) / 255, blue: CGFloat($0 & 255) / 255, alpha: 1) }
}
