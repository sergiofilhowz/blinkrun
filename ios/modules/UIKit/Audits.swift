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
            guard t.isEnabled, t.kind != .staticText, t.kind != .image, t.frame.width < 20 || t.frame.height < 20 else { return nil }
            return ("Hit area is too small", "The size of this \(t.made) is too small for user to interact.")
        }
        look(1 << 3) { t in
            if t.label.isEmpty, t.value?.isEmpty ?? true, t.placeholder?.isEmpty ?? true { return ("Element has no description", "This \(t.made) is missing useful accessibility information.") }
            return isOfMachines(t.label) ? ("Label not human-readable", "The accessibilityLabel of this \(t.made) is not human-readable.") : nil
        }
        // A voice says by itself that it is a button.
        look(1 << 18) { t in t.kind == .button && t.label.lowercased().hasSuffix("button") ? ("Label duplicates traits", "The accessibilityLabel of this \(t.made) duplicates information that is available in the traits.") : nil }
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

    /// The name of a file, of a place in the net or of a camera's picture, and no words.
    private static func isOfMachines(_ s: String) -> Bool {
        guard !s.contains(where: \.isWhitespace) else { return false }
        if s.hasPrefix("IMG_"), s.count > 4, s.dropFirst(4).allSatisfy(\.isNumber) { return true }
        guard let dot = s.lastIndex(of: "."), dot > s.startIndex else { return false }
        let end = s[s.index(after: dot)...]
        return (2...5).contains(end.count) && end.first?.isLetter == true && end.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber) }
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

    /// Letters of 18 points need three times the light of what is behind them, smaller ones four and a half, bold or not. UIKit's words say their colour,
    /// of which the audit sees neither how thin it is nor that they are off, and it passes over the title of a button; for SwiftUI's words it takes the two
    /// colours that most of their place has.
    private static func contrast(_ t: Thing, _ s: Shot) -> (String, String)? {
        guard !t.isTitle, let (back, front) = s.colors((t.who as? any Lettered)?.wordsAt ?? t.frame) else { return nil }
        let ratio: Double, size: CGFloat
        func of(_ c: UIColor?) -> Double { Shot.ratio(Shot.light(Shot.plain((c ?? .black).resolvedColor(with: (t.who as? UIView)?.traitCollection ?? .current))), Shot.light(back)) }
        switch t.who {
        case let l as UILabel: (ratio, size) = (of(l.textColor), l.font.pointSize)
        case let f as UITextField where f.text?.isEmpty == false: (ratio, size) = (of(f.textColor), f.font?.pointSize ?? 17)
        case let v as UITextView where !v.text.isEmpty: (ratio, size) = (of(v.textColor), v.font?.pointSize ?? 12)
        case is UIView: return nil
        default:
            guard t.kind != .switch, let l = (t.who as? any Lettered)?.lettering.first else { return nil }
            (ratio, size) = (Shot.ratio(Shot.light(front), Shot.light(back)), l.size)
        }
        if ratio < 3 { return ("Contrast failed", "Contrast failed for \(t.made)") }
        return ratio < 4.5 && size < 18 ? ("Contrast nearly passed", "Contrast is not high enough for \(t.made) unless font size is larger.") : nil
    }

    /// The screen, for the colours in it
    @MainActor private struct Shot {
        typealias Color = (r: Double, g: Double, b: Double)
        private let bytes: [UInt8], row: Int, wide: Int, high: Int, scale: CGFloat
        init?() {
            guard let p = UIScreen.main.picture().cgImage, let d = p.dataProvider?.data else { return nil }
            (bytes, row, wide, high, scale) = ([UInt8](d as Data), p.bytesPerRow, p.width, p.height, UIScreen.main.scale)
        }
        /// What is behind it, which most of it has, and what most of the rest has
        func colors(_ r: CGRect) -> (Color, Color)? {
            let r = CGRect(x: r.minX * scale, y: r.minY * scale, width: r.width * scale, height: r.height * scale).integral.intersection(CGRect(x: 0, y: 0, width: wide, height: high))
            guard r.width >= 1, r.height >= 1 else { return nil }
            var count: [UInt32: Int] = [:]
            for y in Int(r.minY)..<Int(r.maxY) { for x in Int(r.minX)..<Int(r.maxX) { let i = y * row + x * 4; count[UInt32(bytes[i]) << 16 | UInt32(bytes[i + 1]) << 8 | UInt32(bytes[i + 2]), default: 0] += 1 } }
            func color(_ v: UInt32) -> Color { (Double(v >> 16) / 255, Double(v >> 8 & 255) / 255, Double(v & 255) / 255) }
            func most() -> UInt32? { count.max { ($0.value, $0.key) < ($1.value, $1.key) }?.key }
            guard let back = most() else { return nil }
            count[back] = nil
            let front = most() ?? back
            return (color(back), color(front))
        }
        static func plain(_ c: UIColor) -> Color {
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 1
            c.getRed(&r, green: &g, blue: &b, alpha: &a)
            func cut(_ v: CGFloat) -> Double { Double(min(1, max(0, v))) }
            return (cut(r), cut(g), cut(b))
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
@_spi(Modules) @MainActor public protocol Lettered: NSObject {
    var lettering: [Lettering] { get }
    /// Where on the screen its colours are looked for, if that isn't all of it
    var wordsAt: CGRect? { get }
}
extension Lettered { public var wordsAt: CGRect? { nil } }
extension UILabel: Lettered {
    public var lettering: [Lettering] {
        guard let t = text, !t.isEmpty, let font else { return [] }
        // That it may shrink isn't seen.
        let all = sizeThatFits(CGSize(width: bounds.width, height: .infinity))
        return [Lettering(size: font.pointSize, isCut: all.width > bounds.width + 0.5 || all.height > bounds.height + 0.5)]
    }
}
extension UITextField: Lettered {
    public var lettering: [Lettering] {
        guard let font, let words = text.flatMap({ $0.isEmpty ? nil : $0 }) ?? placeholder, !words.isEmpty else { return [] }
        let all = (words as NSString).size(withAttributes: [.font: font])
        return [Lettering(size: font.pointSize, isCut: all.width > bounds.width + 0.5 || all.height > bounds.height + 0.5)]
    }
}
// What is written in it may be longer than it is.
extension UITextView: Lettered { public var lettering: [Lettering] { text.isEmpty ? [] : (font?.pointSize).map { [Lettering(size: $0, isCut: false)] } ?? [] } }
extension UILabel {
    /// Words that a tap does something to are a button for a test.
    var isPressed: Bool { accessibilityTraits.contains(.button) || isUserInteractionEnabled && gestureRecognizers?.contains { ($0 as? UITapGestureRecognizer)?.isEnabled == true } == true }
}

extension Thing {
    /// Who can't see hears of it, or a finger is for it.
    fileprivate var isAudited: Bool { !(kind == .other && (who is UIScrollView || (who as? UIResponder)?.part?.kind == .other) || kind == .image && label.isEmpty && !(who is UIView)) && (who.isAccessibilityElement || isTouched || who is UILabel) }
    /// The words of a button of UIKit's
    fileprivate var isTitle: Bool { (who as? UILabel)?.superview is UIButton }
    fileprivate var isTouched: Bool { [.button, .link].contains(kind) }
    /// What it is made of, as an audit calls it
    fileprivate var made: String { isTitle ? "UIButtonLabel" : who is UIView ? String(describing: type(of: who)) : "SwiftUI.AccessibilityNode" }
}
