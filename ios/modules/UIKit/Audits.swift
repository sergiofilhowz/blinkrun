import CoreGraphics
import Foundation

// What an app's own screen has that is hard for who can't see or touch well, as the audit of Xcode's tests finds it.

@MainActor enum Audit {
    struct Found { let at: Int, type: UInt64, compact: String, detail: String }

    /// Of all that is on the screen now, each before what is in it
    static func of(_ all: [Thing], _ types: UInt64) -> [Found] {
        let room = UIScreen.main.bounds
        // Nobody uses what lies under a sheet. What has no view is another object each time, so they are known by what they say and where they are.
        func said(_ t: Thing) -> String { "\(t.kind.rawValue) \(t.frame) \(t.identifier)\u{1F}\(t.label)" }
        var front: Set<String> = []
        func go(_ t: Thing) { front.insert(said(t)); t.kids.forEach(go) }
        go(Thing.app())
        let seen = all.enumerated().filter { $1.isAudited && $1.frame.intersects(room) && front.contains(said($1)) }
        var out: [Found] = []
        func look(_ type: UInt64, _ f: (Thing) -> (String, String)?) {
            guard types & type != 0 else { return }
            for (at, t) in seen { if let (compact, detail) = f(t) { out.append(Found(at: at, type: type, compact: compact, detail: detail)) } }
        }
        let picture = types & 1 != 0 ? Shot() : nil
        look(1) { t in picture.flatMap { contrast(t, $0) } }
        look(1 << 2) { t in
            guard t.isTouched, t.frame.width < 20 || t.frame.height < 20 else { return nil }
            return ("Hit area is too small", "The size of this \(t.made) is too small for user to interact.")
        }
        look(1 << 3) { t in
            guard t.kind == .button else { return nil }
            if t.label.isEmpty, t.value?.isEmpty ?? true { return ("Element has no description", "This \(t.made) is missing useful accessibility information.") }
            let end = t.label.lowercased().split(separator: ".").last.map(String.init) ?? ""
            guard t.label.contains("."), ["png", "jpg", "jpeg", "gif", "pdf", "svg", "heic"].contains(end) else { return nil }
            return ("Label not human-readable", "The accessibilityLabel of this \(t.made) is not human-readable.")
        }
        if types & (1 << 16 | 1 << 17) != 0 {
            let now = Self.letters(), (big, most) = grown()
            look(1 << 16) { t in
                guard let k = now.keys[ObjectIdentifier(t.who)], let a = now.all[k], let b = big[k], let c = most[k], a.count == b.count, a.count == c.count, !a.isEmpty else { return nil }
                let grows = a.indices.filter { c[$0].size > a[$0].size + 0.01 }, ends = grows.filter { c[$0].size < b[$0].size + 0.01 }
                if grows.isEmpty { return ("Dynamic Type font sizes are unsupported", "User will not be able to change the font size of this \(t.made)") }
                return grows.count == a.count && ends.isEmpty ? nil : ("Dynamic Type font sizes are partially unsupported", "User will not be able to change the font size of this \(t.made)")
            }
            look(1 << 17) { t in
                guard let k = now.keys[ObjectIdentifier(t.who)], let c = most[k], c.contains(where: \.isCut) else { return nil }
                return ("Text clipped", "Text of this \(t.made) may be clipped at larger Dynamic Type sizes.")
            }
        }
        return out
    }

    /// Which one of those that say the same of themselves: what shows it may be another object when all is laid out again.
    private struct Key: Hashable { let kind: UInt, identifier: String, label: String, n: Int }
    /// The letters of all that is there now
    private static func letters() -> (all: [Key: [Lettering]], keys: [ObjectIdentifier: Key]) {
        var all: [Key: [Lettering]] = [:], keys: [ObjectIdentifier: Key] = [:], n: [Key: Int] = [:]
        func go(_ t: Thing) {
            let plain = Key(kind: t.kind.rawValue, identifier: t.identifier, label: t.label, n: 0), k = Key(kind: plain.kind, identifier: plain.identifier, label: plain.label, n: n[plain, default: 0])
            n[plain, default: 0] += 1
            if t.isAudited, let l = t.who as? any Lettered { all[k] = l.lettering; keys[ObjectIdentifier(t.who)] = k }
            t.kids.forEach(go)
        }
        go(Thing.app())
        return (all, keys)
    }
    /// The same with the largest letters but one, and with the largest that people may ask for. The app is asked for them as by Settings, and then for its own again.
    private static func grown() -> ([Key: [Lettering]], [Key: [Lettering]]) {
        let screen = UIScreen.main, own = screen.words
        func at(_ c: UIContentSizeCategory) -> [Key: [Lettering]] {
            UIView.performWithoutAnimation { screen.words = c; for w in UIWindow.seen { w.layoutIfNeeded() } }
            return letters().all
        }
        defer { UIView.performWithoutAnimation { screen.words = own; for w in UIWindow.seen { w.layoutIfNeeded() } } }
        return (at(.accessibilityExtraExtraLarge), at(.accessibilityExtraExtraExtraLarge))
    }

    /// Letters of 18 pt, or bold ones of 14, need three times the light of what is behind them, smaller ones four and a half.
    private static func contrast(_ t: Thing, _ s: Shot) -> (String, String)? {
        guard let (back, front) = s.colors(t.frame) else { return nil }
        if let l = t.who as? UILabel {
            let c = l.isEnabled ? l.textColor ?? .black : .lightGray, ratio = Shot.ratio(Shot.light(Shot.over(c.resolvedColor(with: l.traitCollection), back)), Shot.light(back))
            let size = l.font.pointSize, isLarge = size >= 18 || size >= 14 && l.font.fontDescriptor.symbolicTraits.contains(.traitBold)
            if ratio < 3 { return ("Contrast failed", "Contrast failed for \(t.made)") }
            return ratio < 4.5 && !isLarge ? ("Contrast nearly passed", "Contrast is not high enough for \(t.made) unless font size is larger.") : nil
        }
        guard t.kind == .button, !(t.who is UIView), Shot.ratio(Shot.light(front), Shot.light(back)) < 3 else { return nil }
        return ("Contrast failed", "Contrast failed for \(t.made)")
    }

    /// The screen, for the colours in it
    @MainActor private struct Shot {
        typealias Color = (r: Double, g: Double, b: Double)
        private let bytes: [UInt8], row: Int, wide: Int, high: Int, scale: CGFloat
        init?() {
            guard let p = UIScreen.main.picture().cgImage, let d = p.dataProvider?.data else { return nil }
            (bytes, row, wide, high, scale) = ([UInt8](d as Data), p.bytesPerRow, p.width, p.height, UIScreen.main.scale)
        }
        /// What is behind it, which most of it has, and what stands out most from that
        func colors(_ r: CGRect) -> (Color, Color)? {
            let r = CGRect(x: r.minX * scale, y: r.minY * scale, width: r.width * scale, height: r.height * scale).integral.intersection(CGRect(x: 0, y: 0, width: wide, height: high))
            guard r.width >= 1, r.height >= 1 else { return nil }
            var count: [UInt32: Int] = [:]
            for y in Int(r.minY)..<Int(r.maxY) { for x in Int(r.minX)..<Int(r.maxX) { let i = y * row + x * 4; count[UInt32(bytes[i]) << 16 | UInt32(bytes[i + 1]) << 8 | UInt32(bytes[i + 2]), default: 0] += 1 } }
            func color(_ v: UInt32) -> Color { (Double(v >> 16) / 255, Double(v >> 8 & 255) / 255, Double(v & 255) / 255) }
            guard let back = count.max(by: { $0.value < $1.value })?.key else { return nil }
            let light = Self.light(color(back)), front = count.keys.max { Self.ratio(Self.light(color($0)), light) < Self.ratio(Self.light(color($1)), light) } ?? back
            return (color(back), color(front))
        }
        static func over(_ c: UIColor, _ back: Color) -> Color {
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 1
            c.getRed(&r, green: &g, blue: &b, alpha: &a)
            func mix(_ v: CGFloat, _ w: Double) -> Double { Double(min(1, max(0, v)) * a) + w * Double(1 - a) }
            return (mix(r, back.r), mix(g, back.g), mix(b, back.b))
        }
        static func light(_ c: Color) -> Double {
            func line(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
            return 0.2126 * line(c.r) + 0.7152 * line(c.g) + 0.0722 * line(c.b)
        }
        static func ratio(_ a: Double, _ b: Double) -> Double { (max(a, b) + 0.05) / (min(a, b) + 0.05) }
    }
}
/// Some words: how large their letters are, and whether all of them are to be seen
@_spi(Modules) public struct Lettering { let size: CGFloat, isCut: Bool; public init(size: CGFloat, isCut: Bool) { (self.size, self.isCut) = (size, isCut) } }
/// What has words, for an audit
@_spi(Modules) @MainActor public protocol Lettered: NSObject { var lettering: [Lettering] { get } }
extension UILabel: Lettered {
    public var lettering: [Lettering] {
        guard let t = text, !t.isEmpty, let font else { return [] }
        let all = sizeThatFits(CGSize(width: bounds.width, height: .infinity)), k = adjustsFontSizeToFitWidth && numberOfLines == 1 ? max(minimumScaleFactor, min(1, bounds.width / max(1, all.width))) : 1
        return [Lettering(size: font.pointSize, isCut: all.width * k > bounds.width + 0.5 || all.height * k > bounds.height + 0.5)]
    }
}
extension UIButton: Lettered { public var lettering: [Lettering] { currentTitle == nil && currentAttributedTitle == nil && configuration?.title == nil ? [] : titleLabel?.lettering ?? [] } }
// What is written in them may be longer than they are.
extension UITextField: Lettered { public var lettering: [Lettering] { (font?.pointSize).map { [Lettering(size: $0, isCut: false)] } ?? [] } }
extension UITextView: Lettered { public var lettering: [Lettering] { text.isEmpty ? [] : (font?.pointSize).map { [Lettering(size: $0, isCut: false)] } ?? [] } }

extension Thing {
    /// Who can't see hears of it, or a finger is for it.
    fileprivate var isAudited: Bool { who.isAccessibilityElement || isTouched }
    fileprivate var isTouched: Bool { [.button, .link].contains(kind) }
    /// What it is made of, as an audit calls it
    fileprivate var made: String { who is UIView ? String(describing: type(of: who)) : "SwiftUI.AccessibilityNode" }
}
