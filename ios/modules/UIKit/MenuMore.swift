@_spi(Modules) import Foundation

// What few ask of menus: elements that are made once the menu is open, commands under other keys, and the menu of the whole app.

/// An element that isn't there before the menu is open: a wheel turns in its place until the app has it.
@MainActor @preconcurrency open class UIDeferredMenuElement: UIMenuElement {
    private let make: (@escaping ([UIMenuElement]) -> Void) -> Void, keeps: Bool
    /// What came of it the last time, if it is asked for no more than once.
    private(set) var kept: [UIMenuElement]?
    private init(keeps: Bool, _ make: @escaping (@escaping ([UIMenuElement]) -> Void) -> Void) { (self.make, self.keeps) = (make, keeps); super.init(String(system: "Loading…"), nil) }
    public convenience init(_ elementProvider: @escaping (@escaping ([UIMenuElement]) -> Void) -> Void) { self.init(keeps: true, elementProvider) }
    public class func uncached(_ elementProvider: @escaping (@escaping ([UIMenuElement]) -> Void) -> Void) -> UIDeferredMenuElement { UIDeferredMenuElement(keeps: false, elementProvider) }
    public nonisolated struct Identifier: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ rawValue: String) { self.rawValue = rawValue }
    }
    /// Who has elements for one that asks who has the focus.
    @MainActor @preconcurrency open class Provider: NSObject {
        let make: (@escaping ([UIMenuElement]) -> Void) -> Void
        public init(_ elementProvider: @escaping (@escaping ([UIMenuElement]) -> Void) -> Void) { make = elementProvider; super.init() }
    }
    public private(set) var identifier = Identifier("")
    /// Its elements come from the first one that has some, from who takes the keys on up.
    public class func usingFocus(identifier: Identifier, shouldCacheItems: Bool) -> UIDeferredMenuElement {
        weak var made: UIDeferredMenuElement?
        let one = UIDeferredMenuElement(keeps: shouldCacheItems) { done in
            var at: UIResponder? = UIApplication.shared.keyWindow?.first ?? UIApplication.shared
            while let r = at, let made { if let p = r.provider(for: made) { return p.make(done) }; at = r.next }
            done([])
        }
        (made, one.identifier) = (one, identifier)
        return one
    }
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
    var sender: Any? { get }
    func performWithSender(_ sender: Any?, target: Any?)
}
extension UIAction {
    open func performWithSender(_ sender: Any?, target: Any?) { from = sender as AnyObject?; handler(self) }
}
extension UICommand {
    public var sender: Any? { nil }
    open func performWithSender(_ sender: Any?, target: Any?) { if let action { UIApplication.shared.sendAction(action, to: target, from: sender ?? self, for: nil) } }
    public convenience init(title: String = "", image: UIImage? = nil, selectedImage: UIImage? = nil, action: Selector, propertyList: Any? = nil, alternates: [UICommandAlternate] = [], discoverabilityTitle: String? = nil, attributes: UIMenuElement.Attributes = [], state: UIMenuElement.State = .off) {
        self.init(title: title, image: image, action: action, propertyList: propertyList)
        (self.selectedImage, self.alternates, self.discoverabilityTitle, self.attributes, self.state) = (selectedImage, alternates, discoverabilityTitle, attributes, state)
    }
}
@MainActor @preconcurrency open class UICommandAlternate: NSObject {
    public let title: String, action: Selector, modifierFlags: UIKeyModifierFlags
    public init(title: String, action: Selector, modifierFlags: UIKeyModifierFlags) { (self.title, self.action, self.modifierFlags) = (title, action, modifierFlags) }
}
@MainActor @preconcurrency open class UIMenuDisplayPreferences: NSObject { open var maximumNumberOfTitleLines = 0; public override init() {} }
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
    var seen: UIImage? { (isOn ? (self as? any UIMenuLeaf)?.selectedImage : nil) ?? image }
}

// MARK: The menu of the whole app

/// The bar of menus over an app with a keyboard or a pointer. No phone shows it; what an app puts there is kept, for whoever asks.
@MainActor @preconcurrency open class UIMenuSystem: NSObject {
    private static let bar = UIMenuSystem(), words = UIMenuSystem()
    public class var main: UIMenuSystem { bar }
    public class var context: UIMenuSystem { words }
    private var due = true
    /// Nobody sees it, so it is never made again.
    open func setNeedsRebuild() { due = true }
    open func setNeedsRevalidate() {}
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
}
