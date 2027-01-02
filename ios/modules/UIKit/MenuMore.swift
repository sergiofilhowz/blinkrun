@_spi(Modules) import Foundation

// What few ask of menus: elements that are made once the menu is open, commands under other keys, and the menu of the whole app.

/// An element that isn't there before the menu is open: a wheel turns in its place until the app has it.
@MainActor @preconcurrency open class UIDeferredMenuElement: UIMenuElement {
    private let make: (@escaping ([UIMenuElement]) -> Void) -> Void, keeps: Bool
    /// What came of it the last time, if it is asked for no more than once.
    private(set) var kept: [UIMenuElement]?
    public nonisolated struct Identifier: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ raw: String) { rawValue = raw } }
    /// What somebody who has the focus puts in the place of an element that asks for it
    @MainActor @preconcurrency public final class Provider: NSObject { let make: (@escaping ([UIMenuElement]) -> Void) -> Void; public init(_ elementProvider: @escaping (@escaping ([UIMenuElement]) -> Void) -> Void) { make = elementProvider } }
    public private(set) var identifier = Identifier("")
    public class func usingFocus(identifier i: Identifier, shouldCacheItems: Bool = true) -> UIDeferredMenuElement {
        weak var made: UIDeferredMenuElement?
        let d = UIDeferredMenuElement(keeps: shouldCacheItems) { then in
            var at = UIApplication.shared.keyWindow?.first ?? UIApplication.shared.keyWindow?.topmost
            while let r = at, let made { if let p = r.provider(for: made) { return p.make(then) }; at = r.next }
            then([])
        }
        (d.identifier, made) = (i, d)
        return d
    }
    public convenience init(provider elementProvider: @escaping (@escaping ([UIMenuElement]) -> Void) -> Void) { self.init(elementProvider) }
    public convenience init(uncachedProvider elementProvider: @escaping (@escaping ([UIMenuElement]) -> Void) -> Void) { self.init(keeps: false, elementProvider) }
    public required init?(coder: NSCoder) { unready("an element of a menu out of an archive") }
    private init(keeps: Bool, _ make: @escaping (@escaping ([UIMenuElement]) -> Void) -> Void) { (self.make, self.keeps) = (make, keeps); super.init(String(system: "Loading…"), nil) }
    public convenience init(_ elementProvider: @escaping (@escaping ([UIMenuElement]) -> Void) -> Void) { self.init(keeps: true, elementProvider) }
    public class func uncached(_ elementProvider: @escaping (@escaping ([UIMenuElement]) -> Void) -> Void) -> UIDeferredMenuElement { UIDeferredMenuElement(keeps: false, elementProvider) }
    func ask(_ then: @escaping ([UIMenuElement]) -> Void) {
        make { [weak self] all in
            if let self, keeps { kept = all }
            then(all)
        }
    }
}
/// What does something when it is chosen.
@MainActor @preconcurrency public protocol UIMenuLeaf: NSObjectProtocol {
    var title: String { get set }
    var image: UIImage? { get set }
    var selectedImage: UIImage? { get set }
    var discoverabilityTitle: String? { get set }
    var attributes: UIMenuElement.Attributes { get set }
    var state: UIMenuElement.State { get set }
    var repeatBehavior: UIMenuElement.RepeatBehavior { get set }
    var subtitle: String? { get set }
    var preferredImageVisibility: UIMenuElement.ImageVisibility { get set }
    /// Where something may point to that it opens
    var presentationSourceItem: (any UIPopoverPresentationControllerSourceItem)? { get }
    var sender: Any? { get }
    func performWithSender(_ sender: Any?, target: Any?)
}
public typealias UIActionHandler = (UIAction) -> Void
extension UIAction {
    public var presentationSourceItem: (any UIPopoverPresentationControllerSourceItem)? { of as? any UIPopoverPresentationControllerSourceItem }
    public class func captureTextFromCamera(responder: any UIResponder & UIKeyInput, identifier: Identifier?) -> UIAction {
        UIAction(title: String(system: "Scan Text"), image: UIImage(systemName: "text.viewfinder"), identifier: identifier) { [weak responder] a in responder?.captureTextFromCamera(a) }
    }
    open func performWithSender(_ sender: Any?, target: Any?) { from = sender as AnyObject?; handler(self) }
}
extension UICommand {
    public var sender: Any? { of }
    public var presentationSourceItem: (any UIPopoverPresentationControllerSourceItem)? { of as? any UIPopoverPresentationControllerSourceItem }
    open func performWithSender(_ sender: Any?, target: Any?) { if let action { UIApplication.shared.sendAction(action, to: target, from: sender ?? self, for: nil) } }
    public convenience init(title: String = "", subtitle: String? = nil, image: UIImage? = nil, selectedImage: UIImage? = nil, preferredImageVisibility: ImageVisibility = .automatic, action: Selector, propertyList: Any? = nil, alternates: [UICommandAlternate] = [], discoverabilityTitle: String? = nil, attributes: UIMenuElement.Attributes = [], state: UIMenuElement.State = .off) {
        self.init(title: title, image: image, action: action, propertyList: propertyList)
        (self.selectedImage, self.alternates, self.discoverabilityTitle, self.attributes, self.state) = (selectedImage, alternates, discoverabilityTitle, attributes, state)
        (self.subtitle, self.preferredImageVisibility) = (subtitle, preferredImageVisibility)
    }
}
@MainActor @preconcurrency open class UICommandAlternate: NSObject {
    public let title: String, action: Selector, modifierFlags: UIKeyModifierFlags
    public init(title: String, action: Selector, modifierFlags: UIKeyModifierFlags) { (self.title, self.action, self.modifierFlags) = (title, action, modifierFlags) }
    public required init?(coder: NSCoder) { unready("a command out of an archive") }
}
@MainActor @preconcurrency open class UIMenuDisplayPreferences: NSObject { open var maximumNumberOfTitleLines = 0; public override init() {}; public required init?(coder: NSCoder) { maximumNumberOfTitleLines = coder.decodeInteger(forKey: "maximumNumberOfTitleLines") } }
extension UIMenu {
    /// The ones that are on, those of its groups too.
    open var selectedElements: [UIMenuElement] { children.flatMap { e -> [UIMenuElement] in if let m = e as? UIMenu { return m.options.contains(.displayInline) ? m.selectedElements : [] }; return e.isOn ? [e] : [] } }
    /// All of the group in which that is one, if no more than one of them is on.
    func only(_ e: UIMenuElement) -> [UIMenuElement]? {
        func flat(_ m: UIMenu) -> [UIMenuElement] { m.children.flatMap { c -> [UIMenuElement] in if let i = c as? UIMenu { return i.options.contains(.displayInline) ? flat(i) : [] }; return [c] } }
        if options.contains(.singleSelection) { let all = flat(self); return all.contains { $0 === e } ? all : nil }
        for c in children { if let m = c as? UIMenu, m.options.contains(.displayInline), let all = m.only(e) { return all } }
        return nil
    }
}
extension UIMenuElement {
    /// Its picture, which may be another while it is on.
    var seen: UIImage? { preferredImageVisibility == .hidden ? nil : (isOn ? (self as? any UIMenuLeaf)?.selectedImage : nil) ?? image }
}

// MARK: The menu of the whole app

/// The bar of menus over an app with a keyboard or a pointer, which no phone shows, and what is offered for words that are chosen.
@MainActor @preconcurrency open class UIMenuSystem: NSObject {
    @_foreign public nonisolated enum ElementGroupPreference: Int, Sendable { case automatic, removed, included }
    @MainActor @preconcurrency public final class FindElementGroupConfiguration: NSObject { @_foreign public nonisolated enum Style: Int, Sendable { case automatic, search, nonEditableText, editableText }; public var style = Style.automatic }
    public class var main: UIMenuSystem { UIMainMenuSystem.shared }
    public class var context: UIMenuSystem { UIContextMenuSystem.shared }
    /// The bar isn't seen, and the other is made each time that it is.
    open func setNeedsRebuild() {}
    open func setNeedsRevalidate() {}
}
@MainActor @preconcurrency public final class UIContextMenuSystem: UIMenuSystem { public static let shared = UIContextMenuSystem() }
@MainActor @preconcurrency public final class UIMainMenuSystem: UIMenuSystem {
    public static let shared = UIMainMenuSystem()
    @MainActor @preconcurrency public final class Configuration: NSObject {
        public var newScenePreference = ElementGroupPreference.automatic, documentPreference = ElementGroupPreference.automatic, printingPreference = ElementGroupPreference.automatic, findingPreference = ElementGroupPreference.automatic
        public var toolbarPreference = ElementGroupPreference.automatic, sidebarPreference = ElementGroupPreference.automatic, inspectorPreference = ElementGroupPreference.automatic, textFormattingPreference = ElementGroupPreference.automatic
        public let findingConfiguration = FindElementGroupConfiguration()
    }
    /// What the bar of a screen with one would have
    private var wanted: Configuration?, fills: ((any UIMenuBuilder) -> Void)?
    public func setBuildConfiguration(_ c: Configuration, buildHandler: ((any UIMenuBuilder) -> Void)? = nil) { (wanted, fills) = (c, buildHandler) }
}
/// What comes before others in a menu of tags: "share" is the one that the system itself has
public nonisolated let UICommandTagShare = "com.apple.command-tag.share"

/// Goes through everybody who may have something to say of a menu, from who has the focus to the app.
@MainActor final class MenuMaker: UIMenuBuilder {
    let system: UIMenuSystem
    private(set) var root: UIMenu
    init(_ s: UIMenuSystem, _ all: [UIMenuElement]) { (system, root) = (s, UIMenu(identifier: .root, children: all)) }
    /// What the system does for who has the focus while a menu is made, whatever its class says; an app's own that says no to all has none of it.
    private(set) static var offers: (who: UIResponder, what: Set<String>)?
    /// The bar as the app left it. No phone shows one, but its keys are felt.
    private static var bar: UIMenu?
    /// It is made once, as soon as the app has begun, for who has something to say of it.
    static func buildsBar() {
        guard let d = UIApplication.shared.delegate as? UIResponder, let has = Selector("buildMenuWithBuilder:")._holder(in: d), has != UIResponder.self else { return }
        let m = MenuMaker(.main, EditMenu.bar(Bundle.main.infoDictionary?["CFBundleDisplayName"] as? String ?? Bundle.main.infoDictionary?["CFBundleName"] as? String ?? ProcessInfo.processInfo.processName))
        d.buildMenu(with: m)
        bar = m.root
    }
    static var keys: [UIKeyCommand] {
        func all(_ m: UIMenu) -> [UIKeyCommand] { m.children.flatMap { e -> [UIKeyCommand] in if let i = e as? UIMenu { return all(i) }; return (e as? UIKeyCommand).map { $0 is SystemKey ? [] : [$0] } ?? [] } }
        return bar.map(all) ?? []
    }
    /// `offers`: what the system would do; `but`: what isn't to be seen now, though somebody could do it.
    static func asked(_ first: UIResponder?, _ all: [UIMenuElement], offers names: Set<String> = [], but: Set<String> = []) -> [UIMenuElement] {
        let m = MenuMaker(.context, all)
        offers = first.map { ($0, names) }
        defer { offers = nil }
        var at = first
        while let r = at { r.buildMenu(with: m); at = r.next }
        return kept(m.root.children, but) { first?.target(forAction: $0, withSender: $1) as? UIResponder }
    }
    /// A menu without the commands that nobody can do, neither from who has the focus on nor from who it is of.
    static func kept(_ m: UIMenu, of who: UIResponder) -> UIMenu {
        func has(_ m: UIMenu) -> Bool { m.children.contains { ($0 as? UICommand)?.action != nil || ($0 as? UIMenu).map(has) == true } }
        let w = (who as? UIView)?.window
        return has(m) ? m.replacingChildren(kept(m.children) { (w?.first?.target(forAction: $0, withSender: $1) ?? who.target(forAction: $0, withSender: $1)) as? UIResponder }) : m
    }
    private static func kept(_ all: [UIMenuElement], _ but: Set<String> = [], _ target: (Selector, UICommand) -> UIResponder?) -> [UIMenuElement] {
        func kept(_ all: [UIMenuElement]) -> [UIMenuElement] {
            all.compactMap { e in
                if let i = e as? UIMenu { let k = kept(i.children); return k.isEmpty ? nil : i.replacingChildren(k) }
                guard let c = e as? UICommand, let a = c.action else { return e }
                guard !but.contains(a.name), let who = target(a, c) else { return nil }
                if a.name != "promptForReplace:" { who.validate(c) }
                return c
            }
        }
        return kept(all)
    }
    /// Puts others in the place of the first that fits.
    private func change(_ fits: (UIMenuElement) -> Bool, _ others: (UIMenuElement) -> [UIMenuElement]) {
        func walk(_ m: UIMenu) -> UIMenu? {
            for (i, e) in m.children.enumerated() {
                var all = m.children
                if fits(e) { all.replaceSubrange(i...i, with: others(e)) } else if let k = e as? UIMenu, let new = walk(k) { all[i] = new } else { continue }
                return m.replacingChildren(all)
            }
            return nil
        }
        if fits(root) { if let m = others(root).first as? UIMenu { root = m } } else if let m = walk(root) { root = m }
    }
    private func found(_ fits: (UIMenuElement) -> Bool) -> UIMenuElement? {
        func walk(_ m: UIMenu) -> UIMenuElement? { for e in m.children { if fits(e) { return e }; if let k = e as? UIMenu, let f = walk(k) { return f } }; return nil }
        return fits(root) ? root : walk(root)
    }
    private func isMenu(_ i: UIMenu.Identifier) -> (UIMenuElement) -> Bool { { ($0 as? UIMenu)?.identifier == i } }
    private func isAction(_ i: UIAction.Identifier) -> (UIMenuElement) -> Bool { { ($0 as? UIAction)?.identifier == i } }
    private func isCommand(_ s: Selector, _ p: Any?) -> (UIMenuElement) -> Bool { { guard let c = $0 as? UICommand, c.action == s else { return false }; return p == nil ? c.propertyList == nil : (c.propertyList as? NSObject)?.isEqual(p) == true } }
    func menu(for i: UIMenu.Identifier) -> UIMenu? { found(isMenu(i)) as? UIMenu }
    func action(for i: UIAction.Identifier) -> UIAction? { found(isAction(i)) as? UIAction }
    func command(for s: Selector, propertyList p: Any?) -> UICommand? { found(isCommand(s, p)) as? UICommand }
    func replace(menu i: UIMenu.Identifier, with m: UIMenu) { change(isMenu(i)) { _ in [m] } }
    func replace(menu i: UIMenu.Identifier, with all: [UIMenuElement]) { change(isMenu(i)) { _ in all } }
    func replace(action i: UIAction.Identifier, with all: [UIMenuElement]) { change(isAction(i)) { _ in all } }
    func replace(command s: Selector, propertyList p: Any?, with all: [UIMenuElement]) { change(isCommand(s, p)) { _ in all } }
    func replaceChildren(ofMenu i: UIMenu.Identifier, from f: ([UIMenuElement]) -> [UIMenuElement]) { change(isMenu(i)) { let m = $0 as! UIMenu; return [m.replacingChildren(f(m.children))] } }
    func insertElements(_ e: [UIMenuElement], beforeMenu i: UIMenu.Identifier) { change(isMenu(i)) { e + [$0] } }
    func insertElements(_ e: [UIMenuElement], afterMenu i: UIMenu.Identifier) { change(isMenu(i)) { [$0] + e } }
    func insertElements(_ e: [UIMenuElement], beforeAction i: UIAction.Identifier) { change(isAction(i)) { e + [$0] } }
    func insertElements(_ e: [UIMenuElement], afterAction i: UIAction.Identifier) { change(isAction(i)) { [$0] + e } }
    func insertElements(_ e: [UIMenuElement], beforeCommand s: Selector, propertyList p: Any?) { change(isCommand(s, p)) { e + [$0] } }
    func insertElements(_ e: [UIMenuElement], afterCommand s: Selector, propertyList p: Any?) { change(isCommand(s, p)) { [$0] + e } }
    func insertElements(_ e: [UIMenuElement], atStartOfMenu i: UIMenu.Identifier) { replaceChildren(ofMenu: i) { e + $0 } }
    func insertElements(_ e: [UIMenuElement], atEndOfMenu i: UIMenu.Identifier) { replaceChildren(ofMenu: i) { $0 + e } }
    func insertSibling(_ m: UIMenu, beforeMenu i: UIMenu.Identifier) { insertElements([m], beforeMenu: i) }
    func insertSibling(_ m: UIMenu, afterMenu i: UIMenu.Identifier) { insertElements([m], afterMenu: i) }
    func insertChild(_ m: UIMenu, atStartOfMenu i: UIMenu.Identifier) { insertElements([m], atStartOfMenu: i) }
    func insertChild(_ m: UIMenu, atEndOfMenu i: UIMenu.Identifier) { insertElements([m], atEndOfMenu: i) }
    func remove(menu i: UIMenu.Identifier) { change(isMenu(i)) { _ in [] } }
    func remove(action i: UIAction.Identifier) { change(isAction(i)) { _ in [] } }
    func remove(command s: Selector, propertyList p: Any?) { change(isCommand(s, p)) { _ in [] } }
}
@MainActor @preconcurrency public protocol UIMenuBuilder: AnyObject {
    var system: UIMenuSystem { get }
    func menu(for: UIMenu.Identifier) -> UIMenu?
    func action(for: UIAction.Identifier) -> UIAction?
    func command(for: Selector, propertyList: Any?) -> UICommand?
    func replace(menu: UIMenu.Identifier, with: UIMenu)
    func replaceChildren(ofMenu: UIMenu.Identifier, from: ([UIMenuElement]) -> [UIMenuElement])
    func insertSibling(_ menu: UIMenu, beforeMenu: UIMenu.Identifier)
    func insertSibling(_ menu: UIMenu, afterMenu: UIMenu.Identifier)
    func insertChild(_ menu: UIMenu, atStartOfMenu: UIMenu.Identifier)
    func insertChild(_ menu: UIMenu, atEndOfMenu: UIMenu.Identifier)
    func insertElements(_ e: [UIMenuElement], beforeMenu: UIMenu.Identifier)
    func insertElements(_ e: [UIMenuElement], afterMenu: UIMenu.Identifier)
    func insertElements(_ e: [UIMenuElement], atStartOfMenu: UIMenu.Identifier)
    func insertElements(_ e: [UIMenuElement], atEndOfMenu: UIMenu.Identifier)
    func remove(menu: UIMenu.Identifier)
    func remove(action: UIAction.Identifier)
    func insertElements(_ e: [UIMenuElement], beforeAction: UIAction.Identifier)
    func insertElements(_ e: [UIMenuElement], afterAction: UIAction.Identifier)
    func insertElements(_ e: [UIMenuElement], beforeCommand: Selector, propertyList: Any?)
    func insertElements(_ e: [UIMenuElement], afterCommand: Selector, propertyList: Any?)
    func replace(menu: UIMenu.Identifier, with: [UIMenuElement])
    func replace(action: UIAction.Identifier, with: [UIMenuElement])
    func replace(command: Selector, propertyList: Any?, with: [UIMenuElement])
    func remove(command: Selector, propertyList: Any?)
}
extension UIMenuBuilder {
    public func command(for s: Selector) -> UICommand? { command(for: s, propertyList: nil) }
    public func insertElements(_ e: [UIMenuElement], beforeCommand s: Selector) { insertElements(e, beforeCommand: s, propertyList: nil) }
    public func insertElements(_ e: [UIMenuElement], afterCommand s: Selector) { insertElements(e, afterCommand: s, propertyList: nil) }
    public func replace(command s: Selector, with e: [UIMenuElement]) { replace(command: s, propertyList: nil, with: e) }
    public func remove(command s: Selector) { remove(command: s, propertyList: nil) }
}
