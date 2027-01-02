@_spi(Modules) import Foundation
@_spi(Modules) import UIKit

// What VoiceOver finds on a screen: an element for each word, picture and control, with what the modifiers say of it. Tests
// find a button by its name here, and press it.

/// An element that a view of SwiftUI says.
final class Voiced: UIAccessibilityElement {
    weak var box: Box?
    var act: (() -> Void)?, step: ((AccessibilityAdjustmentDirection) -> Void)?, escape: (() -> Void)?
    /// What only a test is told.
    var more: AskedPart?
    /// It is the picture or the words of a `Label`.
    var isOfLabel = false
    /// It is the value of what it is in, and no thing of its own there.
    var isValue = false
    /// It goes with another: a picture with the words of its label, or what somebody who listens heard already.
    var isMore = false
    /// Where a finger is to be put for it, if not in its middle
    var active: CGPoint?
    override var accessibilityActivationPoint: CGPoint { get { active ?? super.accessibilityActivationPoint } set { active = newValue } }
    /// What else there is to say of it, each by its key
    var pieces: [(id: String, of: AXCustomContent)] = []
    override var part: AskedPart? {
        guard box?.env.isTurned == true else { return more }
        var p = more ?? AskedPart()
        p.isTurned = true
        return p
    }
    init(_ b: Box) { box = b; super.init(accessibilityContainer: b.canvas?.view ?? UIView()) }
    /// Which part of its box it is, if not all.
    var place: CGRect?
    override var accessibilityFrame: CGRect {
        get {
            guard let b = box else { return .zero }
            let r = place.map { $0.offsetBy(dx: b.frame.minX, dy: b.frame.minY) } ?? b.frame
            return b.seen(Asked.isOn && !(b is TextBox) && (accessibilityTraits.contains(.button) || b.words.isEmpty) ? b.whole(r) : r)
        }
        set {}
    }
    /// A button, as an action of what it is in.
    var pressed: UIAccessibilityCustomAction? {
        guard let act, let name = accessibilityLabel, accessibilityTraits.contains(.button), !accessibilityTraits.contains(.notEnabled) else { return nil }
        return UIAccessibilityCustomAction(name: name) { _ in act(); return true }
    }
    /// By its own action, or as a finger there would.
    override func accessibilityActivate() -> Bool {
        guard !accessibilityTraits.contains(.notEnabled) else { return false }
        if let act { act(); return true }
        guard let box, let host = box.node?.host else { return false }
        return host.tapped(CGPoint(x: box.frame.midX, y: box.frame.midY), from: box)
    }
    override func accessibilityIncrement() { step?(.increment) }
    override func accessibilityDecrement() { step?(.decrement) }
    override func accessibilityPerformEscape() -> Bool { guard let escape else { return false }; escape(); return true }
}
extension Voiced: AXCustomContentProvider { var accessibilityCustomContent: [AXCustomContent]! { get { pieces.map(\.of) } set { pieces = (newValue ?? []).map { ($0.label, $0) } } } }
extension Voiced: Lettered {
    var lettering: [Lettering] { box?.lettering ?? [] }
    /// A button is looked at as a whole, but for one that is a row.
    var wordsAt: CGRect? {
        guard let box, more?.kind != .button && !accessibilityTraits.contains(.button) || box.node?.inList == true else { return nil }
        let r = box.words.reduce(CGRect.null) { $0.union($1.seen($1.frame)) }
        return r.isNull ? nil : r
    }
}
extension Box {
    fileprivate var words: [Box] { self is TextBox ? [self] : inside.flatMap(\.words) }
    /// Of all the words in it
    fileprivate var lettering: [Lettering] {
        guard let t = self as? TextBox else { return inside.flatMap(\.lettering) }
        guard !t.env.isBlank, t.string.length > 0 else { return [] }
        let f = t.string.attribute(.font, at: 0, effectiveRange: nil) as? UIFont ?? t.env.words, room = CGSize(width: t.frame.width + 0.5, height: t.frame.height + 0.5)
        return [Lettering(size: f.pointSize, isCut: t.laid(ProposedViewSize(room)).truncated)]
    }
}
extension UIAccessibilityTraits {
    init(_ t: AccessibilityTraits) {
        self = []
        let both: [(AccessibilityTraits, UIAccessibilityTraits)] = [(.isButton, .button), (.isHeader, .header), (.isSelected, .selected), (.isLink, .link), (.isSearchField, .searchField), (.isImage, .image), (.playsSound, .playsSound), (.isKeyboardKey, .keyboardKey), (.isStaticText, .staticText), (.isSummaryElement, .summaryElement), (.updatesFrequently, .updatesFrequently), (.startsMediaSession, .startsMediaSession), (.allowsDirectInteraction, .allowsDirectInteraction), (.causesPageTurn, .causesPageTurn), (.isToggle, .toggleButton)]
        for (a, b) in both where t.contains(a) { insert(b) }
    }
}

extension PictureBox {
    /// A test is told where a symbol is without what is free around it, but for one that is stretched, and of another picture the px that it is on.
    fileprivate var drawn: CGRect? {
        guard Asked.isOn else { return nil }
        let sides = image.sides(env), flips = env.isTurned && image.sign(env)?.turns == true, all = (canvas?.view.convert(frame, to: nil) ?? frame).inset(by: UIEdgeInsets(top: 0, left: -sides.0, bottom: 0, right: -sides.1)), e = image.stretches || env.isBlank ? nil : image.sign(env)?.free(env.symbolLook), less = env.isBlank && image.symbolName != nil ? (env.blankSymbol.room - env.blankSymbol.side) / 2 : 0, r = e.map { all.inset(by: UIEdgeInsets(top: $0.top, left: flips ? $0.right : $0.left, bottom: $0.bottom, right: flips ? $0.left : $0.right)) } ?? all.insetBy(dx: less, dy: less)
        func px(_ v: CGFloat) -> CGFloat { (v * 3 + 1e-4).rounded() / 3 }
        return CGRect(x: px(r.minX), y: px(r.minY), width: px(r.width), height: px(r.height))
    }
}
extension Box {
    /// What is taken out isn't said either: a sign for each letter.
    private static func blank(_ s: String) -> String { String(repeating: "\u{100BB7}", count: s.count) }
    /// What a test finds of it while it is held up over a menu: a row with all that is in it, and of anything else only that it is there.
    func carried() -> [NSObject] { !Asked.isOn || self is RowBox ? spoken() : [piece(.other)] }
    /// The elements in it, in the order they are read.
    func spoken() -> [NSObject] {
        switch self {
        case let t as TextBox:
            let written = t.string.string
            if env.isTakenOut { return written.isEmpty ? [] : [voice { $0.accessibilityLabel = Self.blank(written); $0.accessibilityTraits = .staticText }] }
            // Small capitals are only drawn.
            let words = t.string.isInCapitals ? t.text.words : written.replacingOccurrences(of: "\u{FFFC}", with: "")
            let cover = Asked.isOn && env.isBlank ? t.blank(t.string).measured(width: t.frame.width, atMost: 0, font: env.words).wide : 0
            // One that says nothing is there all the same, for who looks at all of a screen.
            if (t.text.spoken ?? words).isEmpty { return Asked.isDeep && t.frame.height > 0 ? [t.piece(.staticText, "", at: t.seen(t.frame))] : [] }
            return [voice {
                $0.accessibilityLabel = t.text.spoken ?? words
                $0.accessibilityTraits = Asked.isOn && !env.isEnabled ? [.staticText, .notEnabled] : .staticText
                if t.text.looks.contains(where: { $0.name == "accessibilityHeading" }) { $0.accessibilityTraits.insert(.header) }
                // Who draws the words itself may ask for room around them.
                if Asked.isOn, let r = env.renderer { let m = r.displayPadding; $0.more = AskedPart(frame: t.seen(t.frame.inset(by: UIEdgeInsets(top: -m.top, left: -(t.turned ? m.trailing : m.leading), bottom: -m.bottom, right: -(t.turned ? m.leading : m.trailing))))) }
                if Asked.isOn { let links = t.links; if !links.isEmpty { $0.more = AskedPart(nil, links.map { l in t.piece(.link, l.words, name: l.to.absoluteString, at: t.seen(l.rects.reduce(.null) { $0.union($1) })) }, frame: $0.more?.frame) } }
            }] + (cover > 0 ? [t.piece(.staticText, Self.blank(words), at: t.seen(t.frame.insetBy(dx: (t.frame.width - cover) / 2, dy: 0)))] : [])
        case let t as TitleBox: return [voice { $0.accessibilityLabel = t.words; $0.accessibilityTraits = .header }]
        case let p as PictureBox:
            guard let name = p.image.spoken else { return Asked.isOn ? [voice { $0.more = AskedPart(.image, frame: p.drawn) }] : [] }
            return [voice { $0.accessibilityLabel = env.isTakenOut ? Self.blank(name) : name; $0.accessibilityTraits = p.image.symbol?.hasPrefix("checkmark") == true ? [.image, .selected] : .image; $0.more = AskedPart(frame: p.drawn, symbol: p.image.symbol) }]
        case let p as PressBox:
            let inside = p.own.spoken()
            return [voice { v in Self.merge(inside, into: v, under: true); v.accessibilityTraits.insert(.button); v.accessibilityTraits.remove(inside.count == 1 && (inside[0] as? Voiced)?.isOfLabel != true ? [.staticText, .image] : [.staticText, .image, .selected]); let n = p.pressed; v.act = { [weak n] in n?.fire() }; v.more = p.pressing(inside) }]
        case _ where Asked.isOn && told != nil: return told!
        case let h as HostedBox: return h.isHere ? [h.view] : []
        case let m as Marked: return m.marked()
        case let s as ScrollNode.ScrollBox: return (s.node as? ScrollNode)?.scroll.map { [$0] } ?? []
        default:
            var all = read.filter { !hides($0) && !($0.node.map { n in n.host?.shows(n) == false && n.host?.view.window != nil } ?? false) }.map { (rank: $0.voiceRank, of: $0.spoken()) }
            if all.contains(where: { $0.rank != 0 }) { all = all.enumerated().sorted { ($1.element.rank, $0.offset) < ($0.element.rank, $1.offset) }.map(\.element) }
            return around(all.flatMap(\.of))
        }
    }
    /// The element that this box has, dressed again each time it is asked for.
    func voice(_ dress: (Voiced) -> Void) -> Voiced {
        let v = voiced ?? Voiced(self)
        voiced = v
        (v.active, v.pieces) = (nil, [])
        (v.accessibilityLabel, v.accessibilityValue, v.accessibilityHint, v.accessibilityIdentifier, v.accessibilityTraits, v.act, v.step, v.accessibilityCustomActions, v.more, v.isOfLabel, v.isMore, v.isValue) = (nil, nil, nil, nil, env.isEnabled ? [] : .notEnabled, nil, nil, nil, nil, false, false, false)
        dress(v)
        return v
    }
    /// Several as one: their words one after the other, and the first action there is. The buttons in it, if more than one or `under` another, are actions of it.
    static func merge(_ all: [NSObject], into v: Voiced, under: Bool = false) {
        let all = all.flatMap(flat)
        var heard = all.filter { ($0 as? Voiced)?.isMore != true && $0.accessibilityLabel?.isEmpty == false }
        // A button with words goes by them, and not by the picture beside them.
        if under, Asked.isOn { let said = heard.filter { ($0 as? Voiced)?.more?.symbol == nil || !$0.accessibilityTraits.contains(.image) }; if !said.isEmpty { heard = said } }
        let words = heard.compactMap(\.accessibilityLabel)
        if !words.isEmpty { v.accessibilityLabel = words.joined(separator: String(system: ", ")) }
        let values = all.compactMap(\.accessibilityValue).filter { !$0.isEmpty }
        if !values.isEmpty { v.accessibilityValue = values.joined(separator: String(system: ", ")) }
        v.accessibilityHint = all.lazy.compactMap(\.accessibilityHint).first
        v.accessibilityIdentifier = all.lazy.filter { ($0 as? Voiced)?.isMore != true }.compactMap(\.accessibilityIdentifier).first
        for one in all { v.accessibilityTraits.formUnion(one.accessibilityTraits) }
        let own = all.compactMap { ($0 as? Voiced)?.pressed }
        let acts = all.compactMap { $0.accessibilityCustomActions }.flatMap { $0 } + (under || own.count > 1 ? own : [])
        if !acts.isEmpty { v.accessibilityCustomActions = acts }
        if let first = all.lazy.compactMap({ $0 as? Voiced }).first(where: { $0.act != nil }) { v.act = { [weak first] in first?.act?() } }
    }
    private static func flat(_ one: NSObject) -> [NSObject] {
        if one.isAccessibilityElement { return [one] }
        if one.accessibilityElementsHidden { return [] }
        if let inside = (one as? Voiced)?.more?.inside { return inside.flatMap(flat) }
        if let v = one as? UIView, v.isHidden || v.alpha < 0.01 { return [] }
        return (one.accessibilityElements as? [NSObject] ?? (one as? UIView)?.subviews ?? []).flatMap(flat)
    }
    var voiceRank: Double { for b in sequence(first: self, next: { ($0 as? Around)?.own }) { if let m = b as? Marked, m.name == "accessibilitySortPriority" { return m.values[0] as? Double ?? 0 } }; return 0 }
}
extension Marked {
    /// What this one says of the elements inside; a view that says nothing of itself becomes one.
    fileprivate func marked() -> [NSObject] {
        func each(_ f: (UIResponder) -> Void) -> [NSObject] {
            let all = own.spoken()
            func said(_ o: NSObject) -> Bool { o.isAccessibilityElement || (o as? Voiced)?.more?.isLone == true || !((o.accessibilityElements ?? (o as? UIView)?.subviews ?? []) as [Any]).isEmpty }
            // A plain view of UIKit says nothing: the words are of this box.
            if all.isEmpty || all.count == 1 && !said(all[0]) { return [voice { if own is TextBox { $0.accessibilityTraits.insert(.staticText) }; f($0) }] }
            for one in all { if let r = one as? UIResponder { f(r) } }
            return all
        }
        switch name {
        case "hidden": return []
        case "speaks":
            let all = parts() + own.spoken()
            guard values[1] as? Bool == true, !all.isEmpty else { return all }
            return [voice { v in
                (v.isAccessibilityElement, v.accessibilityElements) = (false, all)
                if Asked.isOn { v.more = AskedPart(.other, all, frame: seen(frame)) }
            }]
        case "opacity": return (values[0] as? Double ?? 1) < 0.01 ? [] : own.spoken()
        case "accessibilityHidden":
            guard values.allSatisfy({ $0 as? Bool == true }) else { return own.spoken() }
            // Rows that are made as they are needed are still found by a test, which can't touch the one that they are in.
            guard Asked.isOn, let v = own.spoken().lone as? Voiced else { return [] }
            v.more!.isCovered = true
            return [v]
        case "accessibilityElement":
            let how = values[0] as! AccessibilityChildBehavior, inside = own.spoken(), lone = Asked.isOn ? inside.lone : nil
            // A group: what is said of it is its own, and not of each one in it.
            if how == .contain {
                guard !inside.isEmpty else { return [] }
                if lone != nil { return inside }
                return [voice { v in
                    (v.isAccessibilityElement, v.accessibilityElements) = (false, inside)
                    if Asked.isOn { v.more = AskedPart(.other, inside, frame: inside.room) }
                }]
            }
            return [voice { v in
                if how == .combine { Self.merge(inside, into: v) }
                guard let lone else { return }
                // Rows that are made as they are needed stay to be found, in one that speaks for them all.
                let own = how == .combine ? (lone as? Voiced)?.more : nil
                v.more = AskedPart(own == nil ? .other : nil, own?.inside ?? inside, byPlace: true, frame: lone.asked)
            }]
        case "accessibilityRepresentation", "accessibilityChildren": let all = (node as? any Sided)?.beside.flatMap { $0.spoken() } ?? []; return all.isEmpty ? own.spoken() : all
        case "gauge":
            let all = (values[1] as! [any View]).compactMap { words($0) }.filter { !$0.isEmpty }, inside = own.spoken()
            return [voice { v in
                // A picture has no words of its own, but it is called something.
                if all.isEmpty { Self.merge(inside, into: v); v.accessibilityTraits.subtract([.image, .staticText]); v.more = (inside.first as? Voiced)?.more?.symbol.map { AskedPart(symbol: $0) } } else { v.accessibilityLabel = all.joined(separator: String(system: ", ")) }
                v.accessibilityValue = values[0] as? String
                if Asked.isOn, all.count > 1 { v.more = AskedPart(nil, all.map { piece(.staticText, $0, at: .zero) }) }
            }]
        case "kind", "one", "stepper", "choice", "pick", "along", "segment", "menu", "sign", "worth", "well", "sought", "token", "named": return Asked.isOn ? kinds() : own.spoken()
        case "value":
            let all = own.spoken()
            return [voice { $0.accessibilityValue = all.compactMap(\.accessibilityLabel).filter { !$0.isEmpty }.joined(separator: String(system: ", ")); $0.accessibilityTraits = .staticText; $0.isValue = true }]
        case "glassed" where Asked.isOn && values.isEmpty, "onDrag" where Asked.isOn, "onDrop" where Asked.isOn:
            // One thing on glass is as large as the glass, and one that is taken up, or takes something, as large as what the finger has of it.
            let all = own.spoken()
            if all.count == 1, let v = all[0] as? Voiced, v.more?.kind == nil { v.more = v.more ?? AskedPart(); v.more!.frame = seen(name == "glassed" ? frame : onPixels) }
            return all
        case "opens" where Asked.isOn:
            let all = own.spoken()
            for case let v as Voiced in all where v.accessibilityTraits.contains(.staticText) { v.more = v.more ?? AskedPart(); v.more!.frame = seen(frame) }
            return all
        case "badged" where Asked.isOn:
            // The number is the value of what it is beside.
            let all = own.spoken()
            if all.count == 2, let v = all.first as? Voiced { v.accessibilityValue = values[0] as? String; v.more = v.more ?? AskedPart(); v.more!.fillsRow = true }
            return all
        case "badge" where Asked.isOn && node?.inList != true:
            // Anywhere else it is the value of all there is in it.
            let all = own.spoken(), told = (values[0] as? Int).map { $0 == 0 ? "" : "\($0)" } ?? words(values[0]) ?? ""
            if !told.isEmpty { for case let v as Voiced in all where v.accessibilityValue?.isEmpty != false { v.accessibilityValue = told } }
            return all
        case "scaleEffect" where Asked.isOn, "rotationEffect" where Asked.isOn, "transformEffect" where Asked.isOn, "rotation3DEffect" where Asked.isOn, "projectionEffect" where Asked.isOn, "visualEffect" where Asked.isOn, "scrollTransition" where Asked.isOn: return turnedToo(own.spoken())
        case "labelled":
            if Asked.isOn { return labelled(words(values[0])) }
            let inside = own.spoken().filter { !$0.accessibilityTraits.contains(.image) }
            guard inside.isEmpty else { return inside }
            return [voice { v in v.accessibilityLabel = words(values[0]); v.accessibilityTraits.insert(.image) }]
        case "toggled":
            let on = values[0] as! Binding<Bool>, inside = own.spoken().filter { !($0 is UISwitch) }
            return [voice { v in
                Self.merge(inside, into: v)
                v.accessibilityTraits.remove(.staticText)
                v.accessibilityTraits.formUnion([.button, .toggleButton])
                v.accessibilityValue = on.wrappedValue ? "1" : "0"
                v.act = { on.wrappedValue.toggle() }
                guard Asked.isOn else { return }
                if v.accessibilityLabel == nil { v.accessibilityLabel = words(values[1]) }
                let all = own.spoken(), press = all.count == 1 ? (all[0] as? Voiced)?.more : nil
                v.more = AskedPart(.switch, press?.kind == .button ? press!.inside : all, byPlace: true, frame: all.contains { $0 is UISwitch } ? high(28) : press?.kind == .button && !on.wrappedValue ? seen(whole(frame.insetBy(dx: 12, dy: 7))) : nil)
            }]
        case "accessibilityLabel": return each { $0.accessibilityLabel = words(values[0]) }
        case "accessibilityValue": return each { $0.accessibilityValue = words(values[0]) }
        case "accessibilityHint": return each { $0.accessibilityHint = words(values[0]) }
        case "accessibilityIdentifier":
            return each {
                let name = values[0] as? String, more = ($0 as? Voiced)?.more
                guard more?.isBeside != true else { return }
                $0.accessibilityIdentifier = name
                guard more?.kind == .stepper, let name, !name.isEmpty else { return }
                for case let b as Voiced in more?.inside ?? [] { b.accessibilityIdentifier = "\(name)-\(b.accessibilityIdentifier ?? "")" }
            }
        case "accessibilityActivationPoint":
            // A part of what it is said of, or so far into it.
            return each {
                guard let v = $0 as? Voiced else { return }
                let r = v.accessibilityFrame
                let p = (values[0] as? UnitPoint).map { CGPoint(x: r.minX + r.width * $0.x, y: r.minY + r.height * $0.y) } ?? (values[0] as? CGPoint).map { CGPoint(x: r.minX + $0.x, y: r.minY + $0.y) }
                v.active = p
                if Asked.isOn { v.more = v.more ?? AskedPart(); v.more!.point = p }
            }
        case "accessibilityCustomContent":
            let key = values[0] as! AccessibilityCustomContentKey, value = values[1] as? Text
            return each {
                guard let v = $0 as? Voiced else { return }
                v.pieces.removeAll { $0.id == key.id }
                guard let value else { return }
                let one = AXCustomContent(label: key.label.words, value: value.words)
                one.importance = values[2] as! AXCustomContent.Importance
                v.pieces.append((key.id, one))
            }
        case "accessibilityInputLabels": return each { $0.accessibilityUserInputLabels = (values[0] as? [Text])?.map(\.words) }
        case "accessibilityAddTraits":
            let more = UIAccessibilityTraits(values[0] as! AccessibilityTraits)
            return each {
                $0.accessibilityTraits.formUnion(more)
                if let v = $0 as? Voiced, v.more?.isLone == true { v.more!.kind = more.contains(.button) ? .button : !more.isDisjoint(with: [.header, .staticText]) ? .staticText : more.contains(.image) ? .image : v.more!.kind }
            }
        case "accessibilityRemoveTraits": return each { $0.accessibilityTraits.subtract(UIAccessibilityTraits(values[0] as! AccessibilityTraits)) }
        case "accessibilityHeading": return each { $0.accessibilityTraits.insert(.header) }
        case "accessibilityRespondsToUserInteraction": return each { $0.accessibilityRespondsToUserInteraction = values[0] as? Bool ?? true }
        case "accessibilityAdjustableAction": return each { ($0 as? Voiced)?.step = values[0] as? (AccessibilityAdjustmentDirection) -> Void; $0.accessibilityTraits.insert(.adjustable) }
        case "accessibilityActions":
            let acts = ((node as? any Sided)?.beside.flatMap { $0.spoken() } ?? []).compactMap { ($0 as? Voiced)?.pressed }
            if values.count > 1, let c = values[1] as? AccessibilityActionCategory, !c.own.isEmpty { for a in acts { a.category = c.own } }
            return acts.isEmpty ? own.spoken() : each { $0.accessibilityCustomActions = ($0.accessibilityCustomActions ?? []) + acts }
        case "accessibilityAction":
            let f = values[1] as! () -> Void
            if let k = values[0] as? AccessibilityActionKind {
                if k == .default { return each { ($0 as? Voiced)?.act = f; $0.accessibilityTraits.insert(.button) } }
                return each { if k == .escape { ($0 as? Voiced)?.escape = f } }
            }
            let name = words(values[0]) ?? ""
            return each { $0.accessibilityCustomActions = ($0.accessibilityCustomActions ?? []) + [UIAccessibilityCustomAction(name: name) { _ in f(); return true }] }
        default: return own.spoken()
        }
    }
}
@MainActor protocol Sided: Node { func lends(to n: Node); var beside: [Box] { get }; var sides: [Node] { get }; var inner: Node? { get } }
extension Text {
    /// Words said in place of the ones written.
    var spoken: String? { looks.last { $0.name == "accessibilityLabel" }.flatMap { ($0.value as? Text)?.words } }
}
extension Image {
    var symbol: String? { if case .symbol(let n) = own { return n }; return nil }
    /// A symbol is read by its name, an iPhone has words of its own for some.
    var spoken: String? {
        if silent { return nil }
        if let given = label { return given.words }
        switch own {
        case .symbol(let n): return SymbolWords.of(n)
        case .named(let n, _): return n
        case .ui(let i): return i.accessibilityLabel
        default: return nil
        }
    }
}
extension CGRect { /// In the numbers that Apple's has what takes several together in
    var inFloat: CGRect { CGRect(x: CGFloat(Float(minX)), y: CGFloat(Float(minY)), width: CGFloat(Float(minX) + Float(width) - Float(minX)), height: CGFloat(Float(minY) + Float(height) - Float(minY))) } }
extension [NSObject] {
    /// What they take together, in the numbers that Apple's has it in
    var room: CGRect {
        if count == 1 { return self[0].asked }
        let all = map(\.asked).filter { !$0.isNull }.map { (x: Float($0.minX), y: Float($0.minY), right: Float($0.minX) + Float($0.width), low: Float($0.minY) + Float($0.height)) }
        guard let x = all.map(\.x).min(), let y = all.map(\.y).min(), let right = all.map(\.right).max(), let low = all.map(\.low).max() else { return .null }
        return CGRect(x: CGFloat(x), y: CGFloat(y), width: CGFloat(right - x), height: CGFloat(low - y))
    }
    /// The one thing there is, where that is one that an app's words are about and not what it has in it
    fileprivate var lone: NSObject? { count == 1 && (self[0] is UIScrollView || (self[0] as? Voiced)?.more?.isLone == true) ? self[0] : nil }
    /// The dots of pages are what a screen has last, and what a scroll view has.
    var dotsLast: [NSObject] {
        func isDots(_ o: NSObject) -> Bool { (o as? Voiced)?.more?.kind == .pageIndicator || o is UIPageControl }
        return contains(where: isDots) ? filter { !isDots($0) } + filter(isDots) : self
    }
}
extension CGRect {
    /// What lies on whole px but for what adding up loses, lies there.
    func tidy(_ k: CGFloat) -> CGRect {
        func at(_ v: CGFloat) -> CGFloat { let px = (v * k).rounded() / k; return abs(px - v) < 1e-9 ? px : v }
        return CGRect(x: at(minX), y: at(minY), width: at(width), height: at(height))
    }
}
