@_spi(Modules) import UIKit

// Views of UIKit in the tree: an app's own (`UIViewRepresentable`), and the ones that a field or a switch is made of.

/// Room for a view of UIKit, which is put in the canvas.
final class HostedBox: Box {
    let view: UIView, of: (ProposedViewSize) -> CGSize
    init(_ v: UIView, _ n: Node, _ of: @escaping (ProposedViewSize) -> CGSize) { (view, self.of) = (v, of); super.init(n) }
    override func measure(_ p: ProposedViewSize) -> CGSize { of(p) }
    /// What is around the view, and how much of it on each side
    var edge: (view: UIView, by: CGSize)?
    /// Told how large the view is before it goes in
    var fits: ((CGSize) -> Void)?
    /// It scrolls and goes on under bars and the keyboard, as lists do. Under a large title it ends, since that wouldn't go away.
    var bleeds = false
    /// Whether the view is where the box is, and not where the app has put it since
    var isHere: Bool { canvas?.isAway(view) != true }
    override func place(_ g: Ground) {
        if g.canvas.isAway(view) { return g.canvas.add(view, frame, g) }
        surround(view, g)
        if bleeds, let s = view as? UIScrollView {
            // Over the keys it ends.
            let room = bled(frame, g, env.told("largeTitle") == true ? .bottom : .vertical, .container), k = max(1, env.displayScale)
            let top = (room.minY * k).rounded() / k, was = s.adjustedContentInset
            s.contentInsetAdjustmentBehavior = .always
            s.keepsClear(of: UIEdgeInsets(top: room.minY < frame.minY ? frame.minY - top : 0, left: 0, bottom: max(0, room.maxY - frame.maxY), right: 0))
            let now = s.adjustedContentInset
            if was != now, s.contentOffset.y <= -was.top + 0.01 { s.contentOffset.y = -now.top }
            return g.canvas.add(s, CGRect(x: (room.minX * k).rounded() / k, y: top, width: room.width, height: room.maxY - top), g)
        }
        if let bare = g.bare {
            let clear = bare.intersection(g.safe)
            let e = UIEdgeInsets(top: max(0, clear.minY - frame.minY), left: max(0, clear.minX - frame.minX), bottom: max(0, frame.maxY - clear.maxY), right: max(0, frame.maxX - clear.maxX))
            view.keepsClear(of: e == .zero ? nil : e)
        } else { view.keepsClear(of: nil) }
        if let edge { surround(edge.view, g); g.canvas.add(edge.view, frame, g) }
        // It begins on a whole px.
        let k = max(1, env.displayScale), all = edge.map { frame.insetBy(dx: $0.by.width, dy: $0.by.height) } ?? frame, f = CGRect(x: (all.minX * k + 1e-4).rounded() / k, y: (all.minY * k + 1e-4).rounded() / k, width: all.width, height: all.height)
        fits?(f.size)
        g.canvas.add(view, f, g)
    }
    override func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? {
        if let t = view as? UITextView, t.isField, let f = t.font {
            let edge = edge?.by.height ?? 0
            if id == VerticalAlignment.firstTextBaseline.id { return edge + f.ascender }
            if id == VerticalAlignment.lastTextBaseline.id { return size(p).height - edge + f.descender }
        }
        guard let f = (view as? UITextField)?.font, id == VerticalAlignment.firstTextBaseline.id || id == VerticalAlignment.lastTextBaseline.id else { return nil }
        return size(p).height / 2 + (f.ascender + f.descender) / 2
    }
}
extension Box {
    func surround(_ v: UIView, _ g: Ground) { v.stands(in: env, g.canvas.view) }
}
extension UIView {
    /// Tells it of what the environment has other than the view that it goes in.
    func stands(in e: EnvironmentValues, _ v: UIView) {
        let around = v.traitCollection, style: UIUserInterfaceStyle = e.colorScheme == .dark ? .dark : .light
        surroundings = around.userInterfaceStyle == style && (around.layoutDirection == .rightToLeft) == e.isTurned && e.bridges.isEmpty ? nil : Surroundings(style, e.isTurned ? .rightToLeft : .leftToRight, Array(e.bridges.values), e.bridged)
    }
    /// What it takes of a proposal by its own size and by how it holds on to it.
    func taken(_ p: ProposedViewSize) -> CGSize {
        let own = intrinsicContentSize
        func one(_ own: CGFloat, _ p: CGFloat?, _ a: NSLayoutConstraint.Axis) -> CGFloat {
            if own < 0 { return p ?? 10 }
            guard let p else { return own }
            let least = contentCompressionResistancePriority(for: a).rawValue >= 750 ? own : 0, most = contentHuggingPriority(for: a).rawValue >= 750 ? own : .infinity
            return max(least, min(most, p))
        }
        return CGSize(width: one(own.width, p.width, .horizontal), height: one(own.height, p.height, .vertical))
    }
}
extension UIViewRepresentable { static func viewNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { ViewNode<Self>(Self.self, up, host, env) } }
final class ViewNode<V: UIViewRepresentable>: Node {
    private var view: V?, coordinator: V.Coordinator?, own: V.UIViewType?, slots: [AnyObject?] = []
    private var context: V.Context { var c = V.Context(coordinator: coordinator!); (c.environment, c.transaction) = (env, host?.transaction(for: self) ?? Transaction()); return c }
    override func take(_ v: Any, _ env: EnvironmentValues) {
        // One that is as it was, with the same around it, isn't told again.
        if let view, !waiting, env.stamp == self.env.stamp, alike(view, v as! V) { return }
        self.env = env
        view = (v as! V)
        waiting = false
        again()
    }
    override func again() {
        guard var v = view else { return }
        ask(&v, &slots) { v in
            if own == nil {
                coordinator = v.makeCoordinator()
                own = v.makeUIView(context: context)
                own!.tellsOfSize { [weak self] in if let self, host?.isBusy == false { resize() } }
            }
            // It is in its place, and like it, before it is told what to show: measured.
            if let host { own!.stands(in: env, host.view) }
            v.updateUIView(own!, context: context)
        }
        view = v
        resize()
    }
    override func makeBoxes() -> [Box] {
        guard let own else { return [] }
        return [HostedBox(own, self) { [weak self, own] p in
            guard let self, let view = self.view else { return own.taken(p) }
            if let s = view.sizeThatFits(p, uiView: own, context: self.context) { return s }
            var s = own.taken(p)
            view._overrideSizeThatFits(&s, in: _ProposedSize(width: p.width, height: p.height), uiView: own)
            return s
        }]
    }
    override func ended() { own?.tellsOfSize(nil); if let own, let coordinator { V.dismantleUIView(own, coordinator: coordinator) }; (own, coordinator, view, slots) = (nil, nil, nil, []) }
}
extension UIViewControllerRepresentable { static func controllerNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { ControllerNode<Self>(Self.self, up, host, env) } }
final class ControllerNode<V: UIViewControllerRepresentable>: Node {
    private var view: V?, coordinator: V.Coordinator?, own: V.UIViewControllerType?, slots: [AnyObject?] = []
    private var context: V.Context { var c = V.Context(coordinator: coordinator!); (c.environment, c.transaction) = (env, host?.transaction(for: self) ?? Transaction()); return c }
    override func take(_ v: Any, _ env: EnvironmentValues) { if let view, !waiting, env.stamp == self.env.stamp, alike(view, v as! V) { return }; self.env = env; view = (v as! V); waiting = false; again() }
    override func again() {
        guard var v = view else { return }
        ask(&v, &slots) { v in
            if own == nil { coordinator = v.makeCoordinator(); own = v.makeUIViewController(context: context); own!.stack = ups().lazy.compactMap { ($0 as? any Stacked)?.controller }.first { _ in true }; if let c = host?.controller { c.addChild(own!); own!.didMove(toParent: c) } }
            if let host { own!.viewIfLoaded?.stands(in: env, host.view) }
            v.updateUIViewController(own!, context: context)
        }
        view = v
        resize()
    }
    override func makeBoxes() -> [Box] {
        guard let own else { return [] }
        return [HostedBox(own.view, self) { [weak self, own] p in self.flatMap { n in n.view?.sizeThatFits(p, uiViewController: own, context: n.context) } ?? (own.preferredContentSize != .zero ? own.preferredContentSize : own.view.taken(p)) }]
    }
    override func ended() {
        if let own, let coordinator { V.dismantleUIViewController(own, coordinator: coordinator); own.willMove(toParent: nil); own.view.removeFromSuperview(); own.removeFromParent() }
        (own, coordinator, view, slots) = (nil, nil, nil, [])
    }
}

// MARK: Fields

/// What a field takes from the environment, whichever view of UIKit it is made of.
@MainActor private func dress(_ v: any UITextInputTraits, _ e: EnvironmentValues) {
    if let t: UIKeyboardType = e.told("keyboardType") { v.keyboardType = t }
    if let t: UITextContentType = e.told("textContentType") { v.textContentType = t }
    if let t: TextInputAutocapitalization = e.told("textInputAutocapitalization") { v.autocapitalizationType = t.own }
    if let d: Bool = e.told("autocorrectionDisabled") { v.autocorrectionType = d ? .no : .default }
    if let l: SubmitLabel = e.told("submitLabel") { v.returnKeyType = l.own }
    if e[told: "searchField"] != nil {
        (v.enablesReturnKeyAutomatically, v.returnKeyType) = (e.told("searchField") != true, e.told("submitLabel").map { (l: SubmitLabel) in l.own } ?? .search)
        // No words are guessed for it.
        if e.told["autocorrectionDisabled"] == nil { v.autocorrectionType = .no }
    }
}
/// A search field tells those that asked for searches, and all others those that asked for text.
@MainActor func submit(_ e: EnvironmentValues, _ kind: SubmitTriggers? = nil) {
    let all = e[told: "onSubmit"] ?? [], kind = kind ?? (e[told: "searchField"] != nil ? .search : .text)
    for i in stride(from: 1, to: all.count, by: 2) where (all[i - 1] as? SubmitTriggers)?.contains(kind) != false { (all[i] as? () -> Void)?() }
}
extension TextSelection {
    init(_ r: NSRange, in s: String) { self.init(range: Range(r, in: s) ?? s.endIndex..<s.endIndex) }
    func range(in s: String) -> NSRange? { if case .selection(let r) = indices, r.upperBound <= s.endIndex { return NSRange(r, in: s) }; return nil }
}
@MainActor private func same(_ a: UIFont?, _ b: UIFont) -> Bool { a == b }

/// A field of one line. SwiftUI makes it of a `UITextField` too.
final class FieldNode: Node, UITextFieldDelegate_ {
    struct Given { let text: Binding<String>, selection: Binding<TextSelection?>?, prompt: Text?, label: any View, secret: Bool, told: FieldTold? }
    let field: UITextField
    /// Something stands before its first letter, and goes when that is where letters are taken away.
    private final class Wiped: UITextField {
        var wipes: (() -> Bool)?
        override func deleteBackward() {
            if let r = selectedTextRange, r.isEmpty, offset(from: beginningOfDocument, to: r.start) == 0, wipes?() == true { return }
            super.deleteBackward()
        }
    }
    private let of: (Any) -> Given
    private lazy var ear = FieldEar(self)
    private var given: Given!
    init(_ kind: Any.Type, _ up: Node?, _ host: Host?, _ env: EnvironmentValues, _ of: @escaping (Any) -> Given) {
        self.of = of
        field = env[told: "wipes"] != nil ? Wiped(frame: .zero) : UITextField(frame: .zero)
        super.init(kind, up, host, env)
        field.delegate = ear
        field.addAction(UIAction { [weak self] _ in self?.typed() }, for: .editingChanged)
    }
    override func take(_ v: Any, _ env: EnvironmentValues) { given = of(v); self.env = env; waiting = false; again() }
    override func again() {
        var text = "", picked: TextSelection?
        Reading.by(self) { withObservationTracking { text = words; picked = given.selection?.wrappedValue } onChange: { [weak self] in self?.changedFromAnywhere() } }
        dress(field, env)
        (field as? Wiped)?.wipes = env.told("wipes")
        field.isSecureTextEntry = given.secret
        field.isEnabled = env.isEnabled
        field.borderStyle = (env.told("textFieldStyle") as (any BorderLook)?) != nil ? .roundedRect : .none
        let f = env.words
        if !same(field.font, f) { field.font = f; resize() }
        let label = firstWords(of: given.label), prompt = given.prompt ?? label
        field.placeholder = prompt?.words
        field.attributedPlaceholder = prompt?.asked(env)
        (field.isAccessibilityElement, field.accessibilityLabel, field.accessibilityValue) = (true, label?.words ?? given.prompt?.words, text)
        field.textAlignment = env.writingSide(text)
        telling = true
        let other = field.text != text
        if other { field.text = text }
        if let r = picked?.range(in: text), let a = field.position(from: field.beginningOfDocument, offset: r.location), let b = field.position(from: a, offset: r.length), field.offset(from: field.beginningOfDocument, to: field.selectedTextRange?.start ?? field.beginningOfDocument) != r.location || field.selectedTextRange.map({ field.offset(from: $0.start, to: $0.end) }) != r.length { field.selectedTextRange = field.textRange(from: a, to: b) }
        telling = false
        moved(other, picked)
    }
    /// The app wrote other words into it: where the caret is in those is heard after them.
    private func moved(_ other: Bool, _ was: TextSelection?) {
        guard other, field.isFirstResponder, let s = given.selection else { return }
        host?.settled { [weak self] in if let self, s.wrappedValue == was { picked() } }
    }
    private var telling = false
    /// What was typed for a value, until the editing ends. Then the value says itself again what it is called.
    private var draft: String?
    private var words: String { let own = given.told?.worth?.words() ?? given.text.wrappedValue; return draft ?? own }
    private func typed() {
        let now = field.text ?? ""
        guard !telling else { return }
        if let w = given.told?.worth { if now != words { draft = now; if w.atOnce { w.take(now) } }; return }
        if given.text.wrappedValue != now { given.text.wrappedValue = now; if given.text.wrappedValue != now { changed() } }
    }
    private func settled() { guard let w = given.told?.worth, let d = draft else { return }; if !w.atOnce { w.take(d) }; draft = nil; changed() }
    func picked() { guard !telling, let s = given.selection, let r = field.selectedTextRange else { return }; typed(); s.wrappedValue = TextSelection(NSRange(location: field.offset(from: field.beginningOfDocument, to: r.start), length: field.offset(from: r.start, to: r.end)), in: field.text ?? "") }
    func focus() { host?.view.setNeedsLayout() }
    func edits(_ now: Bool) { if !now { settled() } else if given.selection != nil { picked() }; given.told?.editing(now) }
    func entered() { settled(); given.told?.commit(); submit(env) }
    override func makeBoxes() -> [Box] {
        [HostedBox(field, self) { [weak self] p in
            guard let self else { return .zero }
            let f = env.words, px = env.displayScale, up = { (v: CGFloat) in (v * px - 0.002).rounded(.up) / px }, more: CGFloat = field.borderStyle == .roundedRect ? 1 : 0
            let words = NSAttributedString(string: field.text?.isEmpty ?? true ? field.placeholder ?? "" : field.text!, attributes: [.font: f]).size().width
            let third = { (v: CGFloat) in (v * px).rounded() / px }, line = up(f.lineHeight), empty = field.text?.isEmpty ?? true
            // No lower than a line of its style, and than UIKit's field
            let own = empty ? field.empty : given.secret ? line : third(line + 5 / 3), h = empty || given.secret ? own : max(up(f.lineHeight + max(0, f.leading)), own)
            // A border takes eight points more. The sum is a hair too large at some sizes, which makes a pixel of it, as with Apple's.
            let high = more == 0 ? h : max(34, third(h + 8), empty || given.secret ? 0 : h + 8)
            return CGSize(width: p.width ?? (words == 0 ? NSAttributedString(string: " ", attributes: [.font: f]).size().width.rounded(.up) + 28 * more : third(up(words) + 28 * more)), height: high)
        }]
    }
    override func ended() { if field.isFirstResponder { field.resignFirstResponder() }; field.removeFromSuperview() }
}
@MainActor protocol UITextFieldDelegate_: AnyObject { func picked(); func focus(); func edits(_ now: Bool); func entered() }
private final class FieldEar: NSObject, UITextFieldDelegate {
    weak var node: (any UITextFieldDelegate_)?
    init(_ n: any UITextFieldDelegate_) { node = n }
    func textFieldDidBeginEditing(_ f: UITextField) { node?.focus(); node?.edits(true) }
    func textFieldDidEndEditing(_ f: UITextField) { node?.focus(); node?.edits(false) }
    func textFieldDidChangeSelection(_ f: UITextField) { node?.picked() }
    func textFieldShouldReturn(_ f: UITextField) -> Bool { Returning.ends(f) { node?.entered() }; return true }
}
/// Words over many lines: an editor, or a field that grows.
final class AreaNode: Node {
    struct Given { let text: Binding<String>, selection: Binding<TextSelection?>?, prompt: Text?; var label: (any View)?; let grows: Bool; var rich: RichWords? }
    private let area = UITextView(frame: .zero), of: (Any) -> Given
    private lazy var ear = AreaEar(self)
    private var given: Given!, telling = false, spaced: CGFloat = 0
    init(_ kind: Any.Type, _ up: Node?, _ host: Host?, _ env: EnvironmentValues, _ of: @escaping (Any) -> Given) { self.of = of; super.init(kind, up, host, env); area.delegate = ear; area.backgroundColor = .clear }
    override func take(_ v: Any, _ env: EnvironmentValues) { given = of(v); self.env = env; waiting = false; again() }
    override func again() {
        var text = "", picked: TextSelection?, rich: (text: AttributedString, at: AttributedTextSelection?)?
        Reading.by(self) { withObservationTracking { text = given.text.wrappedValue; picked = given.selection?.wrappedValue; rich = given.rich.map { ($0.text.wrappedValue, $0.selection?.wrappedValue) } } onChange: { [weak self] in self?.changedFromAnywhere() } }
        let asks = given.prompt ?? given.label.flatMap { firstWords(of: $0) }
        dress(area, env)
        (area.isEditable, area.allowsEditingTextAttributes) = (env.isEnabled, given.rich != nil)
        // An editor has a ground of its own, but for a plain one and one in a row with a ground.
        let isBare = given.grows || inList && !(env.told["listStyle"]?.first.map { $0 is PlainListStyle || $0 is InsetListStyle || $0 is SidebarListStyle } ?? false) || (env.told("scrollContentBackground") as Visibility?) == .hidden || env.told["textEditorStyle"]?.first is PlainTextEditorStyle
        area.backgroundColor = isBare ? .clear : .systemBackground
        (area.isAccessibilityElement, area.accessibilityLabel, area.accessibilityValue, area.isField) = (true, asks?.words, text, given.grows)
        // Nothing of it is seen outside of it, the ends of its caret neither.
        if given.grows { area.textContainerInset = .zero; area.textContainer.lineFragmentPadding = 0; area.isScrollEnabled = false; area.clipsToBounds = true }
        area.showsHorizontalScrollIndicator = given.grows
        let f = env.words
        if !same(area.font, f) { area.font = f; resize() }
        telling = true
        if let rich {
            let t = looks(rich.text)
            if area.attributedText != t { let at = area.selectedRange; area.attributedText = t; area.selectedRange = at; resize() }
        } else if area.text != text { area.text = text; resize() }
        let side = env.writingSide(text)
        if rich == nil, spaced != env.lineSpacing || area.textAlignment != side { (spaced, area.textAlignment) = (env.lineSpacing, side); resize() }
        if rich == nil, spaced > 0 {
            let p = NSMutableParagraphStyle()
            (p.lineSpacing, p.alignment) = (spaced, side)
            area.typingAttributes[.paragraphStyle] = p
            area.textStorage.addAttribute(.paragraphStyle, value: p, range: NSRange(location: 0, length: area.textStorage.length))
        }
        if let r = picked?.range(in: text) ?? rich.flatMap({ r in r.at.map { RichWords.range($0, in: r.text) } }), area.selectedRange != r { area.selectedRange = r }
        if let rich { writes(rich.at ?? here(rich.text), rich.text) }
        area.prompt = asks.map { prompted($0, side) }
        telling = false
        if !given.grows { finds() }
    }
    private func finds() {
        area.isFindInteractionEnabled = env.canFind
        area.keepsWords = env[told: "replaceDisabled"] != nil
        reading { env.finds(with: area.findInteraction) { [weak self] in self?.gone == false } }
    }
    /// What is chosen in the editor, as a selection in an attributed text
    private func here(_ t: AttributedString) -> AttributedTextSelection { Range(area.selectedRange, in: t).map { AttributedTextSelection(range: $0) } ?? AttributedTextSelection() }
    /// The next letters look as the selection says.
    private func writes(_ s: AttributedTextSelection, _ t: AttributedString) { area.typingAttributes = looks(AttributedString("x", attributes: s.typingAttributes(in: t))).attributes(at: 0, effectiveRange: nil) }
    /// A text with looks as the view has it, where every paragraph has a style.
    private func looks(_ t: AttributedString) -> NSAttributedString {
        let m = NSMutableAttributedString(attributedString: Text(t).attributed(env)), s = m.string as NSString, side = env.writingSide(m.string)
        m.enumerateAttribute(.foregroundColor, in: NSRange(location: 0, length: m.length)) { c, r, _ in if c == nil { m.addAttribute(.foregroundColor, value: UIColor.label, range: r) } }
        var at = 0
        while at < s.length {
            let r = s.paragraphRange(for: NSRange(location: at, length: 0)), p = NSMutableParagraphStyle(), own = m.attribute(.paragraph, at: at, effectiveRange: nil) as? HeldParagraph
            (p.alignment, p.lineSpacing, p.baseWritingDirection) = (own?.side.map { $0 == 0 ? .left : $0 == 1 ? .right : .center } ?? side, env.lineSpacing, own?.way ?? .natural)
            switch own?.pitch {
            case .exact(let h)?: (p.minimumLineHeight, p.maximumLineHeight) = (h, h)
            case .sizes(let k, let more)?: if more == 0 { p.lineHeightMultiple = k } else { p.lineSpacing = more }
            case nil: break
            }
            m.addAttribute(.paragraphStyle, value: p, range: r)
            at = NSMaxRange(r)
        }
        return m
    }
    private func typed(_ r: RichWords) {
        let old = r.text.wrappedValue, now = area.text ?? ""
        var new = String(old.characters) == now ? old : RichWords.written(now, in: old, (r.selection?.wrappedValue ?? AttributedTextSelection(insertionPoint: old.endIndex)).typingAttributes(in: old))
        new = dressed(new)
        if new != old {
            // With the first change by hand all of the text gets looks that it may have here.
            if let b: Bounds = env.told("attributedTextFormattingDefinition") { new = new.held(by: b) }
            r.text.wrappedValue = new
            if String(r.text.wrappedValue.characters) != now { changed() }
        }
        resize()
    }
    /// A text with what somebody did to its looks in the editor: bold letters, leaning ones, lines under them, other sizes.
    private func dressed(_ t: AttributedString) -> AttributedString {
        let want = looks(t), has = area.attributedText!, whole = NSRange(location: 0, length: want.length)
        guard whole.length > 0, has.length == want.length else { return t }
        var out = t
        has.enumerateAttributes(in: whole) { a, r, _ in
            want.enumerateAttributes(in: r) { b, r, _ in
                guard let f = a[.font] as? UIFont, let g = b[.font] as? UIFont, let at = Range(r, in: t) else { return }
                let now = f.fontDescriptor.symbolicTraits, was = g.fontDescriptor.symbolicTraits
                func lined(_ k: NSAttributedString.Key) -> Text.LineStyle?? { let n = a[k] as? Int ?? 0; return n == b[k] as? Int ?? 0 ? nil : .some(n == 0 ? nil : .init(nsUnderlineStyle: NSUnderlineStyle(rawValue: n))) }
                var font = t[at].font ?? env.font ?? .default, isOther = false
                if now.contains(.traitBold) != was.contains(.traitBold) { (font, isOther) = (font.bold(now.contains(.traitBold)), true) }
                if now.contains(.traitItalic) != was.contains(.traitItalic) { (font, isOther) = (font.italic(now.contains(.traitItalic)), true) }
                if f.pointSize != g.pointSize { (font, isOther) = (font.pointSize(f.pointSize), true) }
                if isOther { out[at].font = font }
                if let l = lined(.underlineStyle) { out[at].underlineStyle = l }
                if let l = lined(.strikethroughStyle) { out[at].strikethroughStyle = l }
                if let p = (a[.paragraphStyle] as? NSParagraphStyle)?.alignment, p != (b[.paragraphStyle] as? NSParagraphStyle)?.alignment { out[at][AttributeScopes.CoreTextAttributes.TextAlignmentAttribute.self] = p == .left ? .left : p == .right ? .right : p == .center ? .center : nil }
            }
        }
        return out
    }
    func typed() { guard !telling else { return }; if let r = given.rich { return typed(r) }; let now = area.text ?? ""; if given.text.wrappedValue != now { given.text.wrappedValue = now; if given.text.wrappedValue != now { changed() } }; resize() }
    func picked() {
        if !telling, let r = given.rich {
            typed(r)
            let t = r.text.wrappedValue, s = here(t)
            if let to = r.selection, to.wrappedValue.indices(in: t) != s.indices(in: t) { to.wrappedValue = s }
            return writes(s, t)
        }
        guard !telling, let s = given.selection else { return }
        typed(); s.wrappedValue = TextSelection(area.selectedRange, in: area.text)
    }
    func focus() { host?.view.setNeedsLayout() }
    /// On a field that grows, Return is "done" when somebody waits for that.
    func enters(_ s: String) -> Bool { if given.grows, s == "\n", env[told: "submitLabel"] != nil, env[told: "onSubmit"] != nil { submit(env); return true }; return false }
    /// What an empty field shows, in its font and with what was said of these words alone; they stand as those of the field will.
    private func prompted(_ t: Text, _ side: NSTextAlignment) -> NSAttributedString {
        let m = NSMutableAttributedString(attributedString: t.asked(env)), p = NSMutableParagraphStyle()
        (p.lineSpacing, p.alignment) = (env.lineSpacing, side)
        m.addAttribute(.paragraphStyle, value: p, range: NSRange(location: 0, length: m.length))
        return m
    }
    private var around: UITextField?
    override func makeBoxes() -> [Box] {
        // The look with a border has it around the lines.
        let bordered = given.grows && (env.told("textFieldStyle") as (any BorderLook)?) != nil, by = bordered ? CGSize(width: 6, height: 4) : .zero
        if bordered { let b = around ?? UITextField(frame: .zero); (b.borderStyle, b.isUserInteractionEnabled, b.accessibilityElementsHidden, b.isEnabled) = (.roundedRect, false, true, env.isEnabled); around = b } else { around?.removeFromSuperview(); around = nil }
        let box = HostedBox(area, self) { [weak self] p in
            guard let self else { return .zero }
            // Where nobody says how high it is as high as its words, but as a row if it is in a list.
            if !given.grows { return CGSize(width: p.width ?? 0, height: p.height ?? (inList ? 44 : area.sizeThatFits(CGSize(width: p.width ?? .greatestFiniteMagnitude, height: .greatestFiniteMagnitude)).height)) }
            // An empty one that is asked what it would like wants nothing.
            if p.width == nil, p.height == nil, area.text.isEmpty, !bordered { return .zero }
            let (s, least) = high(p.width.map { $0.isFinite ? max(0, $0 - 2 * by.width) : .infinity } ?? .infinity)
            return CGSize(width: p.width ?? s.width + 2 * by.width, height: max(least, min(s.height, (p.height ?? .infinity) - 2 * by.height)) + 2 * by.height)
        }
        box.edge = around.map { ($0, by) }
        box.bleeds = !given.grows
        // What has more lines than there is room for scrolls.
        if given.grows { box.fits = { [weak self] s in self.map { n in n.area.isScrollEnabled = n.high(s.width, all: true).whole.height > s.height + 0.5 } } }
        return [box]
    }
    /// How tall so many lines are, and how tall at least, whatever it is offered. Each has the space to the next one, the last one too, and it all
    /// ends at a whole point; but where lines are counted, the last one goes without, and nothing is rounded.
    private func high(_ width: CGFloat, all: Bool = false) -> (whole: CGSize, least: CGFloat) {
        let f = env.words
        func lines(_ s: String, _ width: CGFloat) -> TextLines { NSAttributedString(string: s, attributes: [.font: f]).lines(width: width, font: f) }
        let s = lines(area.text, width), count = CGFloat(max(1, s.lines.count)), one = lines("x", .infinity).size.height, next = max(f.lineHeight, lines("x\nx", .infinity).size.height - one)
        func counted(_ n: Int) -> CGFloat { one + CGFloat(n - 1) * (next + spaced) }
        var h = (count * next + (count - 1) * spaced - 0.001).rounded(.up)
        let least: Int? = env.told("leastLines")
        if !all {
            if let least { h = max(h, counted(least)) }
            if let most = env.lineLimit { h = min(h, counted(most)) }
        }
        return (CGSize(width: s.size.width, height: h), least.map(counted) ?? 0)
    }
    override func ended() { if area.isFirstResponder { area.resignFirstResponder() }; area.removeFromSuperview() }
}
private final class AreaEar: NSObject, UITextViewDelegate {
    weak var node: AreaNode?
    init(_ n: AreaNode) { node = n }
    func textViewDidChange(_ v: UITextView) { node?.typed() }
    func textViewDidChangeSelection(_ v: UITextView) { node?.picked() }
    func textViewDidBeginEditing(_ v: UITextView) { node?.focus() }
    func textViewDidEndEditing(_ v: UITextView) { node?.focus() }
    func textView(_ v: UITextView, shouldChangeTextIn: NSRange, replacementText s: String) -> Bool { !(node?.enters(s) ?? false) }
}

// MARK: Who has the keyboard

extension Node {
    /// What a field asks for where nobody said: the first words of its label, whatever else that has.
    func firstWords(of v: any View) -> Text? {
        if let t = v as? Text { return t }
        if v is EmptyView { return nil }
        func first(_ n: Node) -> Text? { if let l = n as? any Leafy { return l.leaf as? Text }; for k in n.kids { if let t = first(k) { return t } }; return nil }
        let n = growAny(nil, v, env)
        defer { n.end() }
        return first(n)
    }
    /// The first field under it, or a view of the app's that can take the keyboard.
    var firstField: UIResponder? {
        for b in boxes { if let v = b.field { return v } }
        return nil
    }
}
extension Box {
    var field: UIResponder? {
        if let h = self as? HostedBox { return h.view.keyboardTaker }
        for b in inside { if let f = b.field { return f } }
        return nil
    }
}
extension UIView { var keyboardTaker: UIView? { if canBecomeFirstResponder { return self }; for v in subviews { if let f = v.keyboardTaker { return f } }; return nil } }
final class Focuses<V: Hashable>: Doing {
    let to: FocusCell<V>, name: V
    private var had = false
    nonisolated init(_ b: FocusState<V>.Binding, _ v: V) { (to, name) = (b.own, v) }
    override func began(after old: Doing?) { had = (old as? Focuses<V>)?.had ?? false }
    /// What lies over a screen knows nothing of the focus that a view under it keeps, and that view hears nothing of who has it there.
    private func reaches(_ h: Host) -> Bool {
        guard let home = to.home?.host, home !== h else { return true }
        func stage(_ h: Host) -> UIViewController? {
            guard var c = sequence(first: h.view as UIResponder, next: \.next).lazy.compactMap({ $0 as? UIViewController }).first(where: { _ in true }) else { return nil }
            while let up = c.parent { c = up }
            return c
        }
        guard let a = stage(h), let b = stage(home) else { return true }
        return a === b
    }
    override func settle(_ h: Host) {
        guard let node, h.view.window != nil, reaches(h) else { return }
        if let asked = reading({ to.asked.value }) {
            let at = node.focus(h), none = FocusCell<V>.none
            if asked == name {
                // One that isn't on the screen yet is given it when it comes; who can't have it doesn't get it later.
                if let v = at.field as? UIView, v.window == nil { return }
                // Who had it is off the screen: that is said first.
                if let none, to.now.quiet != none, to.owner?.focus(h).has == false { to.now.value = none; return h.again() }
                to.asked.value = nil
                if !at.has { if let field = at.field { _ = field.becomeFirstResponder() } else if let seat = at.seat { h.focus(seat) }; h.focusMoved() }
            } else if asked == none, at.has {
                to.asked.value = nil
                if let field = at.field { _ = field.resignFirstResponder() } else { h.focus(nil) }
                h.focusMoved()
            }
        }
        look(h)
    }
    override func look(_ h: Host) {
        guard let node, h.view.window != nil, reaches(h) else { return }
        let now = node.focus(h).has
        defer { had = now }
        if now { if !had { (to.owner, to.now.value) = (node, name) } } else if to.now.quiet == name, to.owner == nil || to.owner === node, to.asked.quiet != name, let none = FocusCell<V>.none { to.now.value = none }
    }
    override func leaves() { if had, to.now.quiet == name, let none = FocusCell<V>.none { to.now.value = none } }
}
extension Node {
    /// What in it would take the focus, and whether it has it.
    func focus(_ h: Host) -> (field: UIResponder?, seat: Node?, has: Bool) {
        let field = firstField, seat = field == nil ? focusSeat : nil
        return (field, seat, field?.isFirstResponder ?? (seat.map { h.focused === $0 } ?? false))
    }
}
/// An empty value of an optional kind.
protocol Emptiable { static var empty: Self { get } }
extension Optional: Emptiable { static var empty: Self { nil } }
extension Bool: Emptiable { static var empty: Bool { false } }
