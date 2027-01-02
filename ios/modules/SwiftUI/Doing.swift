// What the modifiers do. Most say something by name, and `Kept` has the name and the values: those that size or place put a
// box around what they modify, those that a view inherits go down in the environment, and the look is kept for whoever draws.

/// A modifier with a part in the life of the tree. Made with each view; it takes over what the one before it knew.
@MainActor class Doing: @unchecked Sendable {
    final weak var node: Node?
    nonisolated init() {}
    /// What those inside it see of the environment.
    func environment(_ e: inout EnvironmentValues) {}
    func began(after old: Doing?) {}
    /// The preference that it says something of
    var key: ObjectIdentifier? { nil }
    /// Every place is known, and the frame isn't over.
    func settle(_ host: Host) {}
    /// Says that a value changed, if it did, before anything that came or went is told of.
    @discardableResult func hears() -> Bool { false }
    func ended() {}
    /// It was on the screen and went before its turn to be told came: it hears both.
    func missed() {}
    /// The focus is elsewhere. All that say who has it know that before a view is asked again.
    func look(_ host: Host) {}
    /// Whether it is an action of the app's: of several, what was said first of a view is done first, and what is inside before what is around it.
    var acts: Bool { false }
    /// Whether it reads how large something is, and so hears of each room that a new screen has.
    var measures: Bool { false }
    /// How many lists, pages and screens of stacks it is in.
    var inTrees: Int { node.map { $0.ups().dropFirst().reduce(0) { $0 + ($1 is any Listing || $1 is any Tabbed || $1 is any Navigates ? 1 : 0) } } ?? 0 }
    /// Whether the app hears of it once all have heard that they came, the last of all first.
    var isTold: Bool { false }
    var isShown: Bool { false }
    /// The screen that it is on goes.
    func leaves() {}
    /// What it says as it goes: after all who came.
    final func parts(_ f: @escaping () -> Void) { if let h = node?.host { h.parts(f) } else { f() } }
    /// Reads something that it is told of again when that changes.
    final func reading<T>(_ f: () -> T) -> T {
        guard let node else { return f() }
        var out: T?
        Reading.by(node) { withObservationTracking { out = f() } onChange: { [weak node] in node?.changedFromAnywhere() } }
        return out!
    }
    /// Something that it read has changed.
    func again() { if let h = node?.host { settle(h) } }
    func wrap(_ b: Box, _ n: Node) -> Box { b }
    /// Another node that it needs, besides what it modifies.
    var others: [Node] { [] }
}
/// The values of two modifiers of the same name.
func alikeAll(_ a: [Any], _ b: [Any]) -> Bool { a.count == b.count && zip(a, b).allSatisfy { alikeAny($0, $1) } }
func alikeAny(_ a: Any, _ b: Any) -> Bool {
    func one<T>(_ x: T, _ y: Any) -> Bool { (y as? T).map { alike(x, $0) } ?? false }
    return one(a, b)
}

/// The same of a value that somebody watches, whose own `==` says when it is another.
func equals(_ a: Any, _ b: Any) -> Bool {
    func one<T: Equatable>(_ x: T, _ y: Any) -> Bool { (y as? T).map { $0 == x } ?? false }
    return (a as? any Equatable).map { one($0, b) } ?? alikeAny(a, b)
}

final class KeptNode<Content: View>: Node {
    private var name = "", values: [Any] = [], kid: Node?, side: [Node] = []
    /// Around several, what lies behind or before is there for each of them: the first has `side`, the others one more.
    private final class Shared { var first: ObjectIdentifier?, more: [ObjectIdentifier: Node] = [:] }
    private var shared: Shared?
    /// Kept for a transition of modifiers, which change around it.
    private var content: Content?, now: TransitionPhase?
    private var doing: Doing? { values.first as? Doing }
    override var comesAndGoes: Bool { name == "id" }
    override var standsApart: Bool? { name == "holding" ? values[1] as? Bool : nil }
    override var opens: Bool { name == "popover" || name == "id" && isAlone }
    override var begins: Bool { name == "popover" }
    override var kids: [Node] { let own = kid.map { [$0] } ?? []; return own + side + (shared.map { Array($0.more.values) } ?? []) + (doing?.others ?? []) }

    private(set) var toldTurn = 0
    private weak var borrower: Node?
    override func lent() {
        guard side.contains(where: { $0.made == nil }), let n = borrower else { return }
        isLent = false
        n.reshaped()
        isLent = true
    }
    override func take(_ v: Any, _ env: EnvironmentValues) {
        let v = v as? Kept<Content> ?? (v as! ModifiedContent<Content, AccessibilityAttachmentModifier>).kept, old = doing
        let first = name.isEmpty, same = name == v.name && alikeAll(values, v.values)
        if name == "id", !same, let was = kid { lose(was, UUID()); kid = nil }
        if !same || self.env.stamp != env.stamp, !first, name == v.name, isStirred, onTheWay.contains(name) { for (i, new) in v.values.enumerated() where i < values.count { set(i, from: values[i], self.env, to: new, env) } }
        if name == "animation", !first, let a = v.values[0] as? Animation?, v.values.count == 1 || !equals(values[1], v.values[1]) { host?.moves(under: self, a) }
        if name == "transaction", !first, let f = v.values.last as? (inout Transaction) -> Void, v.values.count == 1 || !equals(values[0], v.values[0]) { host?.change(under: self, f) }
        let other = !first && name != v.name
        (name, values, self.env) = (v.name, v.values, env)
        if !same { toldTurn += 1 }
        if other { kid?.each { if $0 is any Sleeper { $0.reshaped() } } }
        if let doing { doing.node = self; doing.began(after: old); if let k = doing.key { Node.said.insert(k) }; host?.watch(self) }
        var inner = env
        (doing.map { $0.environment(&inner) }) ?? tell(name, values, &inner, content: v.content)
        if name == "transition", case let t = AnyTransition.of(values[0]), t.isMade {
            content = v.content
            if now == nil { now = comes(alone: t.goesAlone) ? .willAppear : .identity; if now == .willAppear { host?.settled(self) } }
            kid = growAny(kid, t.around(v.content, now!), inner)
        } else { kid = grow(kid, v.content, inner, self) }
        // A view given among the values has a place of its own.
        let views = Self.sided[name].map { n in v.values.indices.contains(n) ? [v.values[n]] : [] } ?? []
        var k = 0, aside = inner
        if name == "toolbar" || name == "searchable" { aside.dress(forBar: .automatic) }
        for one in views { if let view = one as? any View { let had = k < side.count ? side[k] : nil; let n = Self.growAny(had, view, aside, self); if k < side.count { side[k] = n } else { side.append(n) }; k += 1 } }
        while side.count > k { lose(side.removeLast()) }
        if let s = shared { if let view = values[0] as? any View, !side.isEmpty { for (i, n) in s.more { s.more[i] = Self.growAny(n, view, aside, self) } } else { s.more.values.forEach { lose($0) }; shared = nil } }
        if !same { reshaped() }
        if doing == nil, afterwards.contains(name) { host?.watch(self) }
    }
    private static var sided: [String: Int] { ["background": 0, "overlay": 0, "mask": 0, "listRowBackground": 0, "safeAreaInset": 3, "safeAreaBar": 3, "toolbar": 0, "searchable": 0, "tabItem": 0, "accessibilityRepresentation": 0, "accessibilityChildren": 0, "accessibilityActions": 0] }
    static func growAny(_ old: Node?, _ v: any View, _ env: EnvironmentValues, _ up: Node) -> Node { func open<V: View>(_ v: V) -> Node { grow(old, v, env, up) }; return open(v) }
    /// It has none yet while that is being made, which asks for it already.
    override func passes(_ from: Node) -> Bool { kid == nil || from === kid }
    override func makeBoxes() -> [Box] {
        guard let kid else { return [] }
        return boxes(around: kid.boxes)
    }
    override var aroundNothing: [Box] {
        guard name != "id", let kid else { return [] }
        let inner = kid.aroundNothing
        return boxes(around: inner.isEmpty ? [Pile(.center, [], self)] : inner)
    }
    private func boxes(around all: [Box]) -> [Box] {
        if name == "background" || name == "overlay" || name == "mask", values.count > 1, let a = values[1] as? Alignment {
            let bleeds = name == "background" && values[0] is Color
            share(all)
            return all.map { b in b.core is LateBox ? b : Layered(layer(of: b), front: name == "overlay", a, wide: bleeds ? .all : [], b, self) }
        }
        // It lies under all of the row, which puts it there. A section's rows have one each.
        if name == "listRowBackground", !side.isEmpty {
            share(all.flatMap { $0.section?.rows ?? [$0] })
            return all.map { b in
                if b.core is LateBox { return b }
                guard let s = b.section else { return Layered(layer(of: b), front: false, .center, b, self) }
                let l = Layered([], front: false, .center, b, self)
                for r in s.rows where !(r.core is LateBox) { l.ofRows[ObjectIdentifier(r)] = layer(of: r) }
                return l
            }
        }
        // What is only seen, touched or heard isn't needed where nobody sees, touches or hears.
        if doing == nil, marks.contains(name), !ofRows.contains(name) { return all.map { $0.core is LateBox ? $0 : wrap(name, values, $0, side.flatMap(\.boxes), self) } }
        let whole = name == "safeAreaInset" || name == "safeAreaBar"
        return all.map { b in doing.map { $0.wrap(b, self) } ?? wrap(name, values, b, side.flatMap { whole ? $0.alone : $0.boxes }, self) }
    }
    private func share(_ all: [Box]) {
        let keys = all.compactMap { $0.core is LateBox ? nil : $0.core.node.map { ObjectIdentifier($0) } }
        guard keys.count > 1 || shared != nil, let view = values[0] as? any View, !side.isEmpty else { return }
        let s = shared ?? Shared(), now = Set(keys)
        shared = s
        if s.first == nil || !now.contains(s.first!) {
            s.first = keys.first
            if let k = keys.first, let n = s.more.removeValue(forKey: k) { lose(side[0]); side[0] = n }
        }
        for (k, n) in s.more where !now.contains(k) { s.more[k] = nil; lose(n) }
        // They come with what they are around of, and not on their own.
        let was = host?.isWaking == true
        host?.isWaking = true
        for k in keys where k != s.first && s.more[k] == nil { s.more[k] = Self.growAny(nil, view, side[0].env, self) }
        host?.isWaking = was
    }
    private func layer(of b: Box) -> [Box] { let n = shared.flatMap { s in b.core.node.flatMap { s.more[ObjectIdentifier($0)] } }; return n?.alone ?? side.flatMap(\.alone) }
    override func again() { waiting = false; if now == .willAppear { phase(.identity) } else { doing?.again() } }
    func settle(_ h: Host) { doing?.settle(h) }
    func hears() { doing?.hears() }
    var acts: Bool { doing?.acts == true }
    var measures: Bool { doing?.measures == true }
    var inTrees: Int { doing?.inTrees ?? 0 }
    var isTold: Bool { doing?.isTold == true }
    var isShown: Bool { doing?.isShown == true }
    func misses() { doing?.missed() }
    var tells: Bool { name == "onChange" }
    override func ended() { doing?.ended() }
    override func preference<K: PreferenceKey>(_ key: K.Type) -> K.Value? {
        var own = kid?.preference(key)
        if let d = doing as? any Preferring { own = d.change(key, own) }
        var beside: K.Value?
        for n in side { if let v = n.preference(key) { if beside == nil { beside = v } else { K.reduce(value: &beside!) { v } } } }
        // What lies behind says it first.
        if name == "background" { swap(&own, &beside) }
        guard var all = own else { return beside }
        if let beside { K.reduce(value: &all) { beside } }
        return all
    }
}
/// `tells` of a value that changed, not that a view came or went.
@MainActor protocol Settling: Node { func settle(_ h: Host); func hears(); func misses(); var acts: Bool { get }; var measures: Bool { get }; var inTrees: Int { get }; var isTold: Bool { get }; var tells: Bool { get }; /* it has said that it shows */ var isShown: Bool { get } }
extension Settling { func hears() {}; func misses() {}; var acts: Bool { false }; var measures: Bool { false }; var inTrees: Int { 0 }; var isTold: Bool { false }; var tells: Bool { false }; var isShown: Bool { false } }
extension KeptNode: Settling {}
extension KeptNode: Phased {
    func phase(_ p: TransitionPhase) {
        guard let content, now != p else { return }
        now = p
        kid = growAny(kid, AnyTransition.of(values[0]).around(content, p), env)
    }
}
/// Those whose values are somewhere between two while they change.
private let onTheWay: Set<String> = [
    "opacity", "scaleEffect", "rotationEffect", "rotation3DEffect", "transformEffect", "projectionEffect", "blur", "shadow", "brightness", "contrast", "saturation", "grayscale", "colorMultiply", "hueRotation",
    "cornerRadius", "clipShape", "border", "background", "overlay", "visualEffect",
]
extension KeptNode: Sided { func lends(to n: Node) { (borrower, isLent) = (n, true) }; var beside: [Box] { side.flatMap(\.boxes) }; var sides: [Node] { side }; var inner: Node? { kid } }
extension KeptNode: Told { var toldName: String { name }; var toldValues: [Any] { values } }
extension Told {
    var keyed: [Any]? { toldName == "onKeyPress" ? toldValues : nil }
    var shortcut: KeyboardShortcut? { toldName == "keyboardShortcut" ? toldValues[0] as? KeyboardShortcut : nil }
    var seats: Bool { toldName == "focusable" && toldValues[0] as? Bool == true }
}
@MainActor protocol Preferring: Doing { func change<K: PreferenceKey>(_ key: K.Type, _ now: K.Value?) -> K.Value? }
/// Those read after each frame by what they were given.
private let afterwards: Set<String> = ["accessibilityFocused"]

// MARK: What goes down

/// Said for all the views inside, by the modifier's name.
extension EnvironmentValues {
    subscript(told name: String) -> [Any]? { get { told[name] } set { if let v = newValue { if let was = told[name], alikeAll(v, was) { return } } else if told[name] == nil { return }; told[name] = newValue; changed(acts: Self.tellingWhatToDo.contains(name)) } }
    func told<T>(_ name: String, _ i: Int = 0) -> T? { told[name].flatMap { i < $0.count ? $0[i] as? T : nil } }
    @_spi(Modules) public var canFind: Bool { told["findDisabled"] == nil }
    /// The bar that finds words comes and goes as the app says, which hears it when somebody puts it away.
    @_spi(Modules) public func finds(with i: UIFindInteraction?, while isHere: @escaping () -> Bool) {
        guard let shown: Binding<Bool> = told("findNavigator") else { return }
        let wants = shown.wrappedValue
        i?.arrows = 28
        i?.turned = { now in if shown.wrappedValue != now { shown.wrappedValue = now } }
        guard let i, wants != i.isFindNavigatorVisible else { return }
        DispatchQueue.main.async {
            guard isHere(), shown.wrappedValue == wants else { return }
            if wants { i.presentFindNavigator(showingReplace: false) } else { i.dismissFindNavigator() }
        }
    }
}
private let inherited: Set<String> = [
    "contentTransition", "fontWeight", "fontDesign", "fontWidth", "italic", "monospaced", "monospacedDigit", "underline", "strikethrough", "kerning", "tracking", "baselineOffset", "textCase", "lineHeight", "allowsTightening", "textScale", "textVariant", "multilineTextAlignmentStrategy", "writingDirectionStrategy", "attributedTextFormattingDefinition", "textSelection", "typesettingLanguage", "textRenderer",
    "foregroundStyle", "foregroundColor", "tint", "backgroundStyle", "buttonStyle", "arrangementViewStyle", "inspected", "navigationSplitViewStyle", "tableStyle", "buttonBorderShape", "buttonRepeatBehavior", "labelStyle", "labelSpacing", "labelRoom", "menuStays", "paletteSelectionEffect", "linkSign", "sectionIndexLabel", "indexVisibility", "tableColumnHeaders", "indexViewStyle", "toggleStyle", "sliderThumbVisibility", "pickerStyle", "datePickerStyle", "textFieldStyle", "textEditorStyle", "textInputBorderShape", "textInputFormattingControlVisibility", "listStyle", "tabViewStyle", "labelsHidden", "progressViewStyle", "inStack", "oldStack", "boxes", "inColumns", "navigationViewStyle", "gaugeStyle", "groupBoxStyle", "controlGroupStyle", "formStyle", "listItemTint", "disclosureGroupStyle", "labeledContentStyle", "menuStyle",
    "keyboardType", "textContentType", "textInputAutocapitalization", "autocorrectionDisabled", "submitLabel", "writingToolsBehavior", "symbolRenderingMode", "symbolVariableValueMode", "symbolColorRenderingMode", "symbolVariant", "symbolEffect", "symbolEffectsRemoved", "imageScale", "scrollClipDisabled", "scrollContentBackground",
    "textSelectionAffinity", "glassTransition", "defaultAppStorage", "fileDialogDefaultDirectory", "fileDialogBrowserOptions", "fileDialogURLEnabled", "scrollTargetBehavior", "contentMargins", "hoverEffectDisabled", "defaultHoverEffect", "scrollInputBehavior", "webViewScrollInputBehavior", "springLoadingBehavior", "listRowSpacing", "listSectionSpacing", "listSectionMargins", "speechSpellsOutCharacters", "searchFocused", "searchToolbarBehavior", "searchSelection", "searchField", "searchScopes", "searchSuggestions", "suggestionsHidden", "scopes", "wipes", "tabAccessory", "tabBarMinimizeBehavior", "tabViewSearchActivation", "privacySensitive", "speechAlwaysIncludesPunctuation", "speechAnnouncementsQueued", "speechAdjustedPitch",
]
/// Said of the one view that is the first to ask: a scroll view, a list.
private let forNext: Set<String> = ["itemMenu", "defaultScrollAnchor", "onScrollPhaseChange", "refreshable", "sectionActions"]
@MainActor private func tell(_ name: String, _ v: [Any], _ e: inout EnvironmentValues, content: some View) {
    if name == "foregroundColor" || name == "foregroundStyle" {
        // A level is one below what was said around it, in an `AnyShapeStyle` too, and paler than the first also if a second was said.
        e[told: "foregroundStyle"] = v[0] is ForegroundStyle ? e.told["foregroundStyle"] : v.map { one in (one as? any ShapeStyle).flatMap(Deeper.named).map(e.named) ?? one }
        return
    }
    // No weight leaves the one that was said, and not bold only takes bold away.
    if name == "fontWeight", !(v[0] is Font.Weight) {
        if let on = v[0] as? Bool, on || e.told(name) == true { e[told: name] = on ? v : nil }
        return
    }
    if name.hasPrefix("symbol"), e.tell(symbol: name, v) { return }
    if inherited.contains(name) || forNext.contains(name) {
        // Said twice, both stay: a button's own style over the list's, an anchor for each role.
        if name == "contentMargins" || name == "listSectionMargins" || name == "defaultScrollAnchor" || name == "onScrollPhaseChange" { e[told: name] = (e[told: name] ?? []) + [v] } else { e[told: name] = EnvironmentValues.nested.contains(name) ? v + (e[told: name] ?? []) : v }
        return
    }
    switch name {
    // What is on a material takes its light from it.
    case "background": if let m = (v[0] as? AnyShapeStyle)?.own as? Material ?? v[0] as? Material { e.backgroundMaterial = m }
    case "font": e.font = v[0] as? Font
    case "lineLimit":
        if v.count == 2 { e.lineLimit = v[0] as? Int; e[told: "leastLines"] = (v[1] as? Bool) == true ? [v[0]] : nil }
        else if let r = v[0] as? ClosedRange<Int> { e.lineLimit = r.upperBound; e[told: "leastLines"] = [r.lowerBound] }
        else if let r = v[0] as? PartialRangeThrough<Int> { e.lineLimit = r.upperBound }
        else if let r = v[0] as? PartialRangeFrom<Int> { e.lineLimit = nil; e[told: "leastLines"] = [r.lowerBound] }
        else { e.lineLimit = v[0] as? Int }
    case "lineSpacing": e.lineSpacing = v[0] as! CGFloat
    case "multilineTextAlignment": e.multilineTextAlignment = v[0] as! TextAlignment
    case "minimumScaleFactor": e.minimumScaleFactor = v[0] as! CGFloat
    case "truncationMode": e.truncationMode = v[0] as! Text.TruncationMode
    case "dynamicTypeSize":
        if let s = v[0] as? DynamicTypeSize { e.dynamicTypeSize = s }
        else if let r = v[0] as? ClosedRange<DynamicTypeSize> { e.dynamicTypeSize = min(r.upperBound, max(r.lowerBound, e.dynamicTypeSize)) }
        else if let r = v[0] as? PartialRangeThrough<DynamicTypeSize> { e.dynamicTypeSize = min(r.upperBound, e.dynamicTypeSize) }
        else if let r = v[0] as? PartialRangeFrom<DynamicTypeSize> { e.dynamicTypeSize = max(r.lowerBound, e.dynamicTypeSize) }
        else { unready("dynamicTypeSize(\(v[0]))") as Void }
    case "redacted": e.redactionReasons.formUnion(v[0] as! RedactionReasons)
    case "unredacted": e.redactionReasons = []
    case "scrollIndicators": let on = v[0] as! ScrollIndicatorVisibility, a = v[1] as! Axis.Set; if a.contains(.horizontal) { e.horizontalScrollIndicatorVisibility = on }; if a.contains(.vertical) { e.verticalScrollIndicatorVisibility = on }
    case "scrollBounceBehavior": let b = v[0] as! ScrollBounceBehavior, a = v[1] as! Axis.Set; if a.contains(.horizontal) { e.horizontalScrollBounceBehavior = b }; if a.contains(.vertical) { e.verticalScrollBounceBehavior = b }
    case "scrollDismissesKeyboard": e.scrollDismissesKeyboardMode = v[0] as! ScrollDismissesKeyboardMode
    case "controlSize": e.controlSize = v[0] as! ControlSize
    case "labelsVisibility": e.labelsVisibility = v[0] as! Visibility
    case "keyboardShortcut": e[told: "shortcut"] = (v[0] as? KeyboardShortcut).map { [$0] }
    case "findNavigator": e[told: name] = v
    case "findDisabled", "replaceDisabled": if v[0] as! Bool { e[told: name] = v }
    case "scrollDisabled": if v[0] as! Bool { e.isScrollEnabled = false }
    case "disabled": if v[0] as! Bool { e.isEnabled = false }
    case "focusEffectDisabled": if v[0] as! Bool { e.isFocusEffectEnabled = false }
    case "toolbarItem": let own = (v[0] as! ToolbarItemPlacement).own; e[told: "inBar"] = [own]; if own == .confirm { e.font = .system(size: e.barWords, weight: .semibold) }
    case "onSubmit": e[told: name] = (e[told: name] ?? []) + v
    case "submitScope": if v[0] as! Bool { e[told: "onSubmit"] = nil }
    case "holding": e[told: "placeholder"] = [v[0]] + (e[told: "placeholder"] ?? [])
    default: break
    }
}

// MARK: The boxes they put

/// What it says doesn't change where anything is: the look, the voice and the touch of what is inside. Found by name.
private let turners: Set<String> = ["scaleEffect", "rotationEffect", "transformEffect", "rotation3DEffect", "projectionEffect", "visualEffect", "scrollTransition", "flipsForRightToLeftLayoutDirection", "layoutDirectionBehavior"]
final class Marked: Around {
    override func inner(_ p: CGPoint) -> CGPoint? { turns ? beforeTurning(p) : p }
    let name: String, values: [Any]
    override var turns: Bool { isTurning }
    private let isTurning: Bool
    override var turning3: CATransform3D? { asTurned }
    override var isBending: Bool { isTurning && node?.ways?.values.contains { $0.isMoving } == true }
    /// How far a background that goes on under the edges of the screen reaches.
    private(set) var wide: CGRect?
    init(_ name: String, _ values: [Any], _ own: Box, _ n: Node) { (self.name, self.values, isTurning) = (name, values, turners.contains(name)); super.init(own, n) }
    override func place(_ g: Ground) {
        var g = g
        if name == "opacity" { g.alpha *= CGFloat(max(0, min(1, values[0] as! Double))) } else if name == "hidden" { g.alpha = 0; g.hidden = true }
        if name == "background" || name == "overlay", values.count > 1, let e = values[1] as? Edge.Set {
            let r = bled(frame, g, e), d = CGRect(x: r.minX - frame.minX, y: r.minY - frame.minY, width: r.width - frame.width, height: r.height - frame.height)
            wide = r
            if let beyond { beyond.put(d) } else if d != .zero { beyond = Reach(d) }
        }
        if name == "onDrag" { node?.host?.givesSome() }
        own.put(isTurning && (name != "visualEffect" || asTurned != nil) ? onPixels.origin : frame.origin, proposal, g, by: self)
    }
}
private let marks: Set<String> = [
    "matchedTransitionSource", "navigationTransition", "tabRole", "tabPlacement", "labelled", "toggled", "badged", "glassed", "glassID", "geometryGroup", "glassPool", "glassUnion", "opens", "kind", "one", "gauge", "stepper", "choice", "pick", "along", "segment", "menu", "sign", "worth", "value", "well", "sought", "token", "named", "menuPart", "menuTitle", "menuInside",
    "speaks", "opacity", "hidden", "border", "cornerRadius", "clipShape", "clipped", "mask", "shadow", "blur", "brightness", "contrast", "saturation", "grayscale", "colorInvert", "luminanceToAlpha", "colorMultiply", "hueRotation", "blendMode", "compositingGroup", "drawingGroup",
    "scaleEffect", "rotationEffect", "rotation3DEffect", "transformEffect", "projectionEffect", "visualEffect", "scrollTransition", "layoutDirectionBehavior", "contentShape", "allowsHitTesting", "contextMenu", "onDrag", "reorders", "copyable", "cuttable", "pasteDestination", "onDrop", "dragContainer", "dragContainerSelection", "dragConfiguration", "dropConfiguration", "onDragSessionUpdated", "onDropSessionUpdated", "tag", "id", "coordinateSpace", "containerShape",
    "gesture", "highPriorityGesture", "simultaneousGesture", "onTapGesture", "menuHeld", "onLongPressGesture", "onHover", "onContinuousHover", "hoverEffect", "onPencilDoubleTap", "onPencilSqueeze", "handGestureShortcut", "onKeyPress", "keyboardShortcut", "focusable", "focused", "focusedValue", "focusedSceneValue", "defaultFocus", "focusSection", "focusScope",
    "accessibilityElement", "accessibilityChildren", "accessibilityRepresentation", "accessibilityLabel", "accessibilityHint", "accessibilityValue", "accessibilityIdentifier", "accessibilityInputLabels", "accessibilityHidden", "accessibilityAddTraits", "accessibilityRemoveTraits", "accessibilitySortPriority",
    "accessibilityHeading", "accessibilityAction", "accessibilityActions", "accessibilityAdjustableAction", "accessibilityScrollAction", "accessibilityZoomAction", "accessibilityActivationPoint", "accessibilityFocused", "accessibilityRespondsToUserInteraction", "accessibilityShowsLargeContentViewer",
    "accessibilityIgnoresInvertColors", "accessibilityTextContentType", "accessibilityLinkedGroup", "accessibilityDirectTouch", "accessibilityCustomContent", "accessibilityLabeledPair", "accessibilityDefaultFocus", "accessibilityDragPoint", "accessibilityDropPoint", "accessibilityScrollStatus", "accessibilityOff", "listRowInsets", "listRowBackground", "containerValue", "gridCellColumns", "gridCellAnchor", "gridCellUnsizedAxes", "gridColumnAlignment", "listRowSeparator", "listRowSeparatorTint", "listSectionSeparator", "listSectionSeparatorTint", "swipeActions", "onDelete", "onMove", "onInsert", "deleteDisabled", "moveDisabled", "badge", "tabItem", "help", "scrollTargetLayout", "matchedGeometryEffect", "background", "overlay",
    "toolbarTitleMenu", "toolbarMinimizationBehavior", "toolbarMinimizationRestoration", "toolbarMinimizationSafeAreaAdjustment", "toolbarRole", "toolbarTitleAlignment", "spilled", "shown", "ofBar", "searchPresentationToolbarBehavior", "navigationSubtitle", "toolbarRemoving", "toolbarPart", "smallSeek", "presentationDetents", "presentationDragIndicator", "presentationBackground", "presentationCornerRadius", "presentationCompactAdaptation", "presentationContentInteraction", "presentationBackgroundInteraction", "interactiveDismissDisabled", "navigationTitle", "selectionDisabled", "navigationSplitViewColumnWidth", "leads", "edits", "navigationBarTitleDisplayMode", "navigationBarHidden", "navigationBarBackButtonHidden", "navigationDestination", "toolbar", "searchable", "toolbarItem", "page", "toolbarBackground", "toolbarColorScheme", "statusBarHidden", "persistentSystemOverlays", "preferredColorScheme",
    "transition", "sensoryFeedback", "flipsForRightToLeftLayoutDirection", "defersSystemGestures", "onOpenURL", "onContinueUserActivity", "userActivity", "handlesExternalEvents", "fileImporter", "fileExporter", "scrollIndicatorsFlash",
]
/// Those that a row asleep goes by too, for how long it is.
private let ofRows: Set<String> = ["listRowInsets", "listRowSeparator", "listRowSeparatorTint", "swipeActions", "onDelete", "onMove", "onInsert", "deleteDisabled", "moveDisabled"]
/// They say nothing about what is inside: how it moves, what Xcode's canvas calls it.
private let quiet: Set<String> = ["isDetailLink", "focusEffectDisabled", "scrollIndicators", "scrollBounceBehavior", "scrollDismissesKeyboard", "animation", "transaction", "holding", "previewDisplayName", "redacted", "unredacted", "font", "lineLimit", "lineSpacing", "multilineTextAlignment", "minimumScaleFactor", "truncationMode", "dynamicTypeSize", "controlSize", "findNavigator", "findDisabled", "replaceDisabled", "scrollDisabled", "disabled", "onSubmit", "submitScope", "labelsVisibility", "presentationSizing", "inspectorColumnWidth"]

@MainActor func wrap(_ name: String, _ v: [Any], _ b: Box, _ side: [Box], _ n: Node) -> Box {
    func number(_ i: Int) -> CGFloat? { v[i] as? CGFloat }
    func edges(_ e: Edge.Set, _ by: CGFloat) -> EdgeInsets { EdgeInsets(top: e.contains(.top) ? by : 0, leading: e.contains(.leading) ? by : 0, bottom: e.contains(.bottom) ? by : 0, trailing: e.contains(.trailing) ? by : 0) }
    /// A length for some edges, for all of them, or one for each.
    func insets() -> EdgeInsets { v[0] as? EdgeInsets ?? (v[0] as? CGFloat).map { edges(.all, $0) } ?? edges(v[0] as! Edge.Set, number(1) ?? 16) }
    func said(_ f: (Said) -> Void) -> Box { let s = Said(b, n); f(s); return s }
    switch name {
    case "frame": return v.count == 3 ? Fixed(number(0), number(1), v[2] as! Alignment, b, n) : Flexible(.init(least: number(0), ideal: number(1), most: number(2)), .init(least: number(3), ideal: number(4), most: number(5)), v[6] as! Alignment, b, n)
    case "padding": return Padded(insets(), b, n)
    case "marginGuide": return Guided(v[0] as! Edge.Set, b, n)
    case "safeAreaPadding": return SafePadded(insets(), b, n)
    case "safeAreaInset", "safeAreaBar":
        if let e = v[0] as? VerticalEdge { return Inset(side, e == .top ? .top : .bottom, Alignment(horizontal: v[1] as! HorizontalAlignment, vertical: .center), number(2), b, n, isBar: name == "safeAreaBar") }
        return Inset(side, v[0] as! HorizontalEdge == .leading ? .leading : .trailing, Alignment(horizontal: .center, vertical: v[1] as! VerticalAlignment), number(2), b, n, isBar: name == "safeAreaBar")
    case "ignoresSafeArea": return Bleeding(v[1] as! Edge.Set, v[0] as! SafeAreaRegions, v.count > 2 ? v[2] as? Alignment : nil, b, n)
    case "ofControl": return said { $0.isOfControl = true }
    case "fixedSize": return FixedSize(v[0] as! Bool, v[1] as! Bool, b, n)
    case "aspectRatio": return Aspect(number(0), fill: v[1] as! ContentMode == .fill, b, n)
    case "offset": return Moved(v[0] as! CGSize, b, n)
    case "position": return Centred(v[0] as! CGPoint, b, n)
    case "layoutPriority": return said { $0.rank = v[0] as? Double }
    case "zIndex": return said { $0.over_ = v[0] as? Double }
    case "layoutValue": func key<K>(_ k: K) -> ObjectIdentifier { ObjectIdentifier(v[0] as! Any.Type) }; return said { $0.values[ObjectIdentifier(v[0] as! Any.Type)] = v[1] }
    case "alignmentGuide":
        let f = v[1] as! (ViewDimensions) -> CGFloat
        if let g = v[0] as? HorizontalAlignment { usesAcross(g); return said { $0.guides = [(g.id, f)] } }
        return said { $0.guides = [((v[0] as! VerticalAlignment).id, f)] }
    case "containerRelativeFrame": return Relative(v, b, n)
    case "matchedGeometryEffect": return Matching(v, b, n)
    case _ where marks.contains(name): return Marked(name, v, b, n)
    case _ where quiet.contains(name) || inherited.contains(name) || forNext.contains(name): return b
    default: unready("the modifier \(name)")
    }
}
/// A part of the window or of the scroll view it is in.
final class Relative: Around {
    let v: [Any]
    init(_ v: [Any], _ own: Box, _ n: Node) { self.v = v; super.init(own, n) }
    private func length(_ a: Axis) -> CGFloat? {
        guard (v[0] as! Axis.Set).contains(a == .horizontal ? .horizontal : .vertical) else { return nil }
        let whole = node?.host.map { $0.room(for: self)[a] } ?? 0
        if v.count == 5 { let count = CGFloat(v[1] as! Int), span = CGFloat(v[2] as! Int), gap = v[3] as! CGFloat; return (whole - gap * (count - 1)) / count * span + gap * (span - 1) }
        return v.count == 3 ? (v[2] as! (CGFloat, Axis) -> CGFloat)(whole, a) : whole
    }
    private func inner(_ p: ProposedViewSize) -> ProposedViewSize { ProposedViewSize(width: length(.horizontal) ?? p.width, height: length(.vertical) ?? p.height) }
    override func measure(_ p: ProposedViewSize) -> CGSize { let s = own.size(inner(p)); return CGSize(width: length(.horizontal) ?? s.width, height: length(.vertical) ?? s.height) }
    override func place(_ g: Ground) { let q = inner(proposal), a = (v.count == 5 ? v[4] : v[1]) as! Alignment, d = aligned(own.dimensions(q), frame.size, a); own.put(CGPoint(x: frame.minX + d.x, y: frame.minY + d.y), q, g, by: self) }
}

// MARK: With a part in the life of the tree

final class Env: Doing {
    let change: (inout EnvironmentValues) -> Void
    nonisolated init(_ f: @escaping (inout EnvironmentValues) -> Void) { change = f }
    override func environment(_ e: inout EnvironmentValues) { change(&e) }
}
final class Appears: Doing {
    override var acts: Bool { true }
    let come: (() -> Void)?, go: (() -> Void)?
    private var shown = false
    override var isShown: Bool { shown }
    nonisolated init(_ come: (() -> Void)?, _ go: (() -> Void)?) { (self.come, self.go) = (come, go) }
    override func began(after old: Doing?) { if let old = old as? Appears { shown = old.shown } }
    override func settle(_ h: Host) { if let node, h.appears(node) != shown { shown.toggle(); if shown { come?() } else if let go { if h.goesLast(node) { h.parts(go) } else { go() } } } }
    override func ended() { if shown { shown = false; if let go { parts(go) } } }
    override func missed() { come?(); if let go { parts(go) } }
}
final class Working: Doing {
    override var acts: Bool { true }
    let same: (Working) -> Bool, start: () -> Task<Void, Never>, id: Any?
    /// What runs is that of the place, and not of one of the views that are made for it: a task begins at once, and may have the view made anew.
    private final class Run { var task: Task<Void, Never>? }
    private var run: Run?, shown = false
    override var isShown: Bool { shown }
    nonisolated init(id: Any?, same: @escaping (Working) -> Bool, _ start: @escaping () -> Task<Void, Never>) { (self.id, self.same, self.start) = (id, same, start) }
    private var restart = false
    override func began(after old: Doing?) { guard let old = old as? Working else { return }; (run, shown) = (old.run, old.shown); restart = old.restart || shown && !same(old) }
    override func settle(_ h: Host) {
        guard let node else { return }
        let now = h.appears(node)
        guard now != shown || restart && now else { return }
        (restart, shown) = (false, now)
        let run = run ?? Run()
        self.run = run
        if let old = run.task { if now { old.cancel() } else { h.parts { old.cancel() } } }
        run.task = nil
        if now { run.task = start() }
    }
    override func ended() { if let task = run?.task { parts { task.cancel() } }; run?.task = nil; shown = false }
    /// Of a tree that goes with its window, and never said that it ended.
    isolated deinit { if node?.gone != false { run?.task?.cancel() } }
}
final class Changes<V: Equatable>: Doing {
    override var acts: Bool { true }
    let value: V, first: Bool, tell_: (V, V) -> Void
    private var was: V?
    nonisolated init(_ v: V, first: Bool, _ f: @escaping (V, V) -> Void) { (value, self.first, tell_) = (v, first, f) }
    /// What it was when its view was first made is what it changes from, also where that is made anew before anybody was told of anything.
    override func began(after old: Doing?) { if let old = old as? Changes<V> { (was, shown) = (old.was, old.shown) } else { was = value } }
    private var shown = false
    override func settle(_ h: Host) {
        // Who wants it from the beginning hears it each time that the view comes, as with `onAppear`.
        let comes = first && node.map { h.appears($0) } == true, new = comes && !shown
        // Before it tells: what it says may have the view made anew, and the next one goes on from here.
        shown = comes
        if !hears(), new { tell_(value, value) }
    }
    @discardableResult override func hears() -> Bool {
        let from = was
        was = value
        guard let from, from != value else { return false }
        tell_(from, value)
        return true
    }
}
final class Hears<P: Publisher>: Doing where P.Failure == Never {
    let from: P, tell_: (P.Output) -> Void
    private final class Ear { var tell: ((P.Output) -> Void)?; var link: AnyCancellable? }
    private var ear: Ear?
    nonisolated init(_ p: P, _ f: @escaping (P.Output) -> Void) { (from, tell_) = (p, f) }
    override func began(after old: Doing?) {
        ear = (old as? Hears<P>)?.ear
        // Another publisher takes the place of the last one: one that is the same object or value is still being heard.
        if let old = old as? Hears<P>, !alike(old.from, from) { ear?.link = nil }
        let e = ear ?? Ear()
        e.tell = tell_
        if e.link == nil { e.link = from.sink { [weak e] v in e?.tell?(v) } }
        ear = e
    }
    override func ended() { ear?.link = nil; ear = nil }
}
final class Prefers<Key: PreferenceKey>: Doing, Preferring {
    let own: (inout Key.Value?) -> Void
    nonisolated init(_ k: Key.Type, _ f: @escaping (inout Key.Value?) -> Void) { own = f }
    override var key: ObjectIdentifier? { ObjectIdentifier(Key.self) }
    func change<K: PreferenceKey>(_ key: K.Type, _ now: K.Value?) -> K.Value? {
        guard K.self == Key.self else { return now }
        var v = now as! Key.Value?
        own(&v)
        return v as! K.Value?
    }
}
final class HearsPreference<K: PreferenceKey>: Doing where K.Value: Equatable {
    let tell_: (K.Value) -> Void
    private var was: K.Value?
    nonisolated init(_ k: K.Type, _ f: @escaping (K.Value) -> Void) { tell_ = f }
    override func began(after old: Doing?) { was = (old as? HearsPreference<K>)?.was }
    override func settle(_ h: Host) { guard let node else { return }; let now = node.kids.first?.said(K.self) ?? K.defaultValue; if was != now { let first = was == nil; was = now; if !first || now != K.defaultValue || node.kids.contains(where: \.hasGrid) { tell_(now) } } }
}
/// A view made out of what those inside said, behind or before them.
final class WithPreference<K: PreferenceKey, V: View>: Doing {
    let alignment: Alignment, front: Bool, make: (K.Value) -> V
    private var side: Node?
    nonisolated init(_ k: K.Type, _ a: Alignment, front: Bool, _ f: @escaping (K.Value) -> V) { (alignment, self.front, make) = (a, front, f) }
    override var others: [Node] { side.map { [$0] } ?? [] }
    override func began(after old: Doing?) { side = (old as? WithPreference<K, V>)?.side; stale = true }
    private var stale = true, was: K.Value?
    override func settle(_ h: Host) {
        guard let node else { return }
        let now = node.kids.first?.said(K.self) ?? K.defaultValue
        if !stale, let was, alike(was, now) { return }
        (stale, was) = (false, now)
        var view: V?
        node.reading { view = make(now) }
        let fresh = side == nil
        side = grow(side, view!, node.env, node)
        if fresh { node.reshaped() }
    }
    override func wrap(_ b: Box, _ n: Node) -> Box { Layered(side?.boxes ?? [], front: front, alignment, b, n) }
}
/// Reads something of where it is, and tells when that is another thing.
final class Measures<T: Equatable>: Doing {
    let of: (GeometryProxy) -> T, tell_: (T, T) -> Void
    private var was: T?
    override var measures: Bool { true }
    private var isOut = false
    private weak var box: Box?
    private var safe = EdgeInsets()
    private lazy var inTrees_ = super.inTrees
    override var inTrees: Int { inTrees_ }
    nonisolated init(_ of: @escaping (GeometryProxy) -> T, _ f: @escaping (T, T) -> Void) { (self.of, tell_) = (of, f) }
    override func began(after old: Doing?) { if let old = old as? Measures<T> { (was, box, safe, isOut) = (old.was, old.box, old.safe, old.isOut) } }
    override func wrap(_ b: Box, _ n: Node) -> Box {
        let m = Said(b, n)
        m.hears = { [weak self, unowned m] g in self?.safe = g.covered(m.frame, m.env.layoutDirection == .rightToLeft) }
        box = m
        return m
    }
    override func settle(_ h: Host) {
        guard let box, box.canvas != nil else { return }
        // One of a lazy stack that was only measured, and never in sight, says nothing. One that goes says where it is once more, and nothing after that.
        // One that comes says so once it is certain that it does: until all is in its place, it may go again.
        if let node, let isHidden = node.isOutOfSight {
            if isHidden { if isOut || was == nil { isOut = true; return }; isOut = true }
            else if isOut || was == nil { return h.back.append { [weak self, weak h] in if let self, let h, self.node?.gone == false { isOut = false; says(h) } } }
        }
        says(h)
    }
    private func says(_ h: Host) {
        guard let box, box.canvas != nil else { return }
        // Nor does one on a page that was never in sight.
        if was == nil, let page = sequence(first: box as Box, next: \.over).lazy.compactMap({ $0 as? PageBox }).first, !page.isSeen { return }
        // Where something in what turns or grows is, is told with each picture of that; what only moves is told where it goes.
        if box.isOnItsWay { h.measures(node!) }
        let now = of(GeometryProxy(box, safe))
        if let was, was == now { return }
        let old = was ?? now
        was = now
        tell_(old, now)
    }
}

// MARK: An app's own modifier

final class ModifierNode<Content: View, M: ViewModifier>: Node, Modifying {
    var by: ObjectIdentifier { ObjectIdentifier(M.self) }
    private var view: ModifiedContent<Content, M>?, kid: Node?, slots: [AnyObject?] = [], last: M.Body?
    private let kept = Kept_.of(M.self)
    override var kids: [Node] { kid.map { [$0] } ?? [] }
    override func take(_ v: Any, _ env: EnvironmentValues) {
        let v = v as! ModifiedContent<Content, M>
        if let view, isStirred, M.self is any Animatable.Type { set(0, from: view.modifier, self.env, to: v.modifier, env) }
        view = v; self.env = env; waiting_ = false
        again()
    }
    override func makeBoxes() -> [Box] { let all = super.makeBoxes(); return (view?.modifier as? any GeometryEffect).map { e in all.map { Effected(e, $0, self) } } ?? all }
    private var waiting_ = false
    override func again() {
        guard var view else { return }
        if ways != nil { view.modifier = now(0, view.modifier); if ways != nil { host?.beat(self) } }
        if M.self is any GeometryEffect.Type { kid = grow(kid, view.content, env, self); return reshaped() }
        if M.Body.self == Never.self { if let by = view.modifier as? any EnvironmentalModifier { kid = growAny(kid, by.apply(view.content, env), env) } else if let two = view.modifier as? any TwoModifiers { kid = growAny(kid, two.apply(view.content), env) } else { kid = grow(kid, view.content, env, self) }; return }
        var i = 0
        withUnsafeMutableBytes(of: &view.modifier) { if let base = $0.baseAddress { Kept_.install(kept, base, self, &slots, &i) } }
        let given = _ViewModifier_Content<M>(own: AnyView(view.content)), m = view.modifier
        var body: M.Body?
        Reading.by(self) { withObservationTracking { body = m.body(content: given) } onChange: { [weak self] in self?.changedFromAnywhere() } }
        host?.bodies += 1
        kid = grow(kid, body!, env, self)
    }
    override func ended() { slots = []; view = nil }
}
