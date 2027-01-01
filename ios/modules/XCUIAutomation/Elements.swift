@_exported import XCTest
import Foundation
import UIKit

// Elements of an app that is another process, as a test of the interface looks for them: a query is a way through the tree of
// what the app says of itself, which is asked for each time that something is to be known.

@MainActor @preconcurrency public protocol XCUIElementAttributes {
    var identifier: String { get }
    var frame: CGRect { get }
    var value: Any? { get }
    var title: String { get }
    var label: String { get }
    var elementType: XCUIElement.ElementType { get }
    var isEnabled: Bool { get }
    var horizontalSizeClass: XCUIElement.SizeClass { get }
    var verticalSizeClass: XCUIElement.SizeClass { get }
    var placeholderValue: String? { get }
    var isSelected: Bool { get }
    var hasFocus: Bool { get }
}
@MainActor @preconcurrency public protocol XCUIElementSnapshot: XCUIElementAttributes {
    var children: [any XCUIElementSnapshot] { get }
    var dictionaryRepresentation: [XCUIElement.AttributeName: Any] { get }
}
@MainActor @preconcurrency public protocol XCUIElementSnapshotProviding { func snapshot() throws -> any XCUIElementSnapshot }
@MainActor @preconcurrency public protocol XCUIScreenshotProviding { func screenshot() -> XCUIScreenshot }

extension XCUIElement {
    @_foreign("XCUIElementType") public nonisolated enum ElementType: UInt, Sendable {
        case any, other, application, group, window, sheet, drawer, alert, dialog, button, radioButton, radioGroup, checkBox, disclosureTriangle, popUpButton, comboBox, menuButton, toolbarButton, popover, keyboard, key, navigationBar, tabBar, tabGroup, toolbar, statusBar, table, tableRow, tableColumn, outline, outlineRow, browser, collectionView, slider, pageIndicator, progressIndicator, activityIndicator, segmentedControl, picker, pickerWheel, `switch`, toggle, link, image, icon, searchField, scrollView, scrollBar, staticText, textField, secureTextField, datePicker, textView, menu, menuItem, menuBar, menuBarItem, map, webView, incrementArrow, decrementArrow, timeline, ratingIndicator, valueIndicator, splitGroup, splitter, relevanceIndicator, colorWell, helpTag, matte, dockItem, ruler, rulerMarker, grid, levelIndicator, cell, layoutArea, layoutItem, handle, stepper, tab, touchBar, statusItem
        /// As a description has it: `StaticText`
        var words: String { Int(rawValue) < Self.names.count ? Self.names[Int(rawValue)] : "Other" }
        private static let names = "Any Other Application Group Window Sheet Drawer Alert Dialog Button RadioButton RadioGroup CheckBox DisclosureTriangle PopUpButton ComboBox MenuButton ToolbarButton Popover Keyboard Key NavigationBar TabBar TabGroup Toolbar StatusBar Table TableRow TableColumn Outline OutlineRow Browser CollectionView Slider PageIndicator ProgressIndicator ActivityIndicator SegmentedControl Picker PickerWheel Switch Toggle Link Image Icon SearchField ScrollView ScrollBar StaticText TextField SecureTextField DatePicker TextView Menu MenuItem MenuBar MenuBarItem Map WebView IncrementArrow DecrementArrow Timeline RatingIndicator ValueIndicator SplitGroup Splitter RelevanceIndicator ColorWell HelpTag Matte DockItem Ruler RulerMarker Grid LevelIndicator Cell LayoutArea LayoutItem Handle Stepper Tab TouchBar StatusItem".split(separator: " ").map(String.init)
    }
    @_foreign("XCUIUserInterfaceSizeClass") public nonisolated enum SizeClass: Int, Sendable { case unspecified, compact, regular }
    public nonisolated struct AttributeName: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let identifier = Self(rawValue: "identifier"), frame = Self(rawValue: "frame"), value = Self(rawValue: "value"), title = Self(rawValue: "title"), label = Self(rawValue: "label"), elementType = Self(rawValue: "elementType"), enabled = Self(rawValue: "enabled"), horizontalSizeClass = Self(rawValue: "horizontalSizeClass"), verticalSizeClass = Self(rawValue: "verticalSizeClass"), placeholderValue = Self(rawValue: "placeholderValue"), selected = Self(rawValue: "selected"), hasFocus = Self(rawValue: "hasFocus"), children = Self(rawValue: "children")
    }
    @_foreign("XCUIKeyModifierFlags") public nonisolated struct KeyModifierFlags: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let capsLock = Self(rawValue: 1), shift = Self(rawValue: 2), control = Self(rawValue: 4), option = Self(rawValue: 8), alphaShift = capsLock, alternate = option, command = Self(rawValue: 16), function = Self(rawValue: 32)
    }
}

/// One thing that an app said of itself, at one moment.
final class Seen: NSObject, XCUIElementSnapshot {
    /// Which look at the app it is of, and its place there: what the app knows it by.
    let look: Int, at: Int
    var identifier = "", label = "", title = "", value: Any?, placeholderValue: String?, frame = CGRect.zero, elementType = XCUIElement.ElementType.other, isEnabled = true, isSelected = false, hasFocus = false, kids: [Seen] = []
    /// Nothing was written in it: its value is what stands there instead, and a line about it doesn't tell of that.
    var isHollow = false
    /// Which process, of an app; the window that is the app's own.
    var pid: pid_t = 0, isMain = false
    weak var up: Seen?
    var horizontalSizeClass = XCUIElement.SizeClass.unspecified, verticalSizeClass = XCUIElement.SizeClass.unspecified
    var children: [any XCUIElementSnapshot] { kids }
    init(_ look: Int, _ at: Int) { (self.look, self.at) = (look, at) }
    /// What it may be called
    var names: [String] { [identifier, label, title, value as? String ?? "", placeholderValue ?? ""] }
    func walk(_ f: (Seen) -> Void) { for k in kids { f(k); k.walk(f) } }
    override func value(forKey key: String) -> Any? {
        switch key {
        case "identifier": return identifier
        case "label": return label
        case "title": return title
        case "value", "wdValue": return value
        case "placeholderValue": return placeholderValue
        case "elementType": return Int(elementType.rawValue)
        case "enabled", "isEnabled": return NSNumber(value: isEnabled)
        case "selected", "isSelected": return NSNumber(value: isSelected)
        case "hasFocus", "hasKeyboardFocus": return NSNumber(value: hasFocus)
        case "identifiers": return names.filter { !$0.isEmpty }
        case "exists": return true
        case "frame": return frame
        default: return super.value(forKey: key)
        }
    }
    var dictionaryRepresentation: [XCUIElement.AttributeName: Any] {
        var d: [XCUIElement.AttributeName: Any] = [.identifier: identifier, .label: label, .title: title, .elementType: Int(elementType.rawValue), .enabled: isEnabled, .selected: isSelected, .hasFocus: hasFocus, .horizontalSizeClass: horizontalSizeClass.rawValue, .verticalSizeClass: verticalSizeClass.rawValue, .frame: ["X": Double(frame.minX), "Y": Double(frame.minY), "Width": Double(frame.width), "Height": Double(frame.height)]]
        if let value, !isHollow { d[.value] = value }
        if let placeholderValue { d[.placeholderValue] = placeholderValue }
        if !kids.isEmpty { d[.children] = kids.map(\.dictionaryRepresentation) }
        return d
    }
    /// What it is, in a line: `Button, {{20.0, 62.0}, {78.0, 36.0}}, label: 'Say'`
    func line(frame: Bool = true, place: Bool = false) -> String {
        func n(_ v: CGFloat) -> String { String(format: "%.1f", Double(v)) }
        var s = elementType.words + (isMain ? " (Main)" : "")
        if place { s += String(format: ", 0x%lx", Int(bitPattern: Unmanaged.passUnretained(self).toOpaque())) }
        if elementType == .application { s += ", pid: \(pid)" } else if frame { s += ", {{\(n(self.frame.minX)), \(n(self.frame.minY))}, {\(n(self.frame.width)), \(n(self.frame.height))}}" }
        if !identifier.isEmpty { s += ", identifier: '\(identifier)'" }
        if !title.isEmpty { s += ", title: '\(title)'" }
        if !label.isEmpty { s += ", label: '\(label)'" }
        if let p = placeholderValue, !p.isEmpty { s += ", placeholderValue: '\(p)'" }
        if let value, !isHollow { s += ", value: \(value)" }
        if !isEnabled { s += ", Disabled" }
        if isSelected { s += ", Selected" }
        if hasFocus { s += ", Keyboard Focused, Focused" }
        return s
    }
    private func lines(_ depth: Int) -> [String] { [(depth == 0 ? " →" : String(repeating: " ", count: depth * 2 + 2)) + line(place: true)] + kids.flatMap { $0.lines(depth + 1) } }
    /// All of it, and the way to it from the app.
    var whole: String {
        var way = [self]
        while let up = way[0].up { way.insert(up, at: 0) }
        let path = way.enumerated().map { ($0 == 0 ? " →" : String(repeating: " ", count: $0 + 1) + "↳") + $1.line(place: true) }
        return "Attributes: \(line(place: true))\nElement subtree:\n\(lines(0).joined(separator: "\n"))\nPath to element:\n\(path.joined(separator: "\n"))\n"
    }
    /// Only what leads to some of those in it; a dot goes on down to the next one beside it.
    func sparse(_ all: [Seen]) -> String {
        var on = Set<Int>()
        for one in all { var at: Seen? = one; while let s = at, on.insert(s.at).inserted { at = s.up } }
        var out: [String] = []
        func deeper(_ s: Seen, _ depth: Int, _ before: [Character]) {
            let inside = s.kids.filter { on.contains($0.at) }
            var line = before
            while line.count < (depth + 1) * 2 { line.append(" ") }
            for (i, k) in inside.enumerated() {
                out.append(String(line) + "↳" + k.line(frame: false))
                deeper(k, depth + 1, i + 1 < inside.count ? line + ["⋅"] : line)
            }
        }
        out.append("→" + line(frame: false))
        deeper(self, 0, [])
        return out.joined(separator: "\n")
    }
}

/// The way from an app to some of its elements.
indirect enum Way {
    case app, below(Way, XCUIElement.ElementType), among(Way, XCUIElement.ElementType), where_(Way, NSPredicate), named(Way, XCUIElement.ElementType, String), holding(Way, NSPredicate?, XCUIElement.ElementType, String?), item(Way, Int), first(Way)
    /// What it is a step from
    var before: Way? {
        switch self {
        case .app: nil
        case .below(let w, _), .among(let w, _), .where_(let w, _), .named(let w, _, _), .holding(let w, _, _, _), .item(let w, _), .first(let w): w
        }
    }
    @MainActor func found(_ root: Seen) -> [Seen] { before.map { step($0.found(root)) } ?? [root] }
    /// This step alone. Those below come level by level, as in Apple's: a button in a button is after all that are beside the first.
    @MainActor private func step(_ all: [Seen]) -> [Seen] {
        func isIt(_ s: Seen, _ t: XCUIElement.ElementType) -> Bool { t == .any || s.elementType == t }
        switch self {
        case .app: return all
        case .below(_, let t):
            var out: [Seen] = [], known = Set<Int>(), level = all
            while !level.isEmpty {
                level = level.flatMap(\.kids).filter { known.insert($0.at).inserted }
                out += level.filter { isIt($0, t) }
            }
            return out
        case .among(_, let t): return all.flatMap { $0.kids.filter { isIt($0, t) } }
        case .where_(_, let p): return all.filter { p.evaluate(with: $0) }
        case .named(_, let t, let name): return all.filter { isIt($0, t) && $0.names.contains(name) }
        case .holding(_, let p, let t, let name): return all.filter { one in var has = false; one.walk { if !has, isIt($0, t), p?.evaluate(with: $0) ?? true, name.map($0.names.contains) ?? true { has = true } }; return has }
        case .item(_, let i): return i >= 0 && i < all.count ? [all[i]] : []
        case .first: return Array(all.prefix(1))
        }
    }
    /// The step in words
    var said: String {
        func kind(_ t: XCUIElement.ElementType, _ n: String?) -> String { "elements matching type \(t.words)\(n.map { " with identifier '\($0)'" } ?? "")" }
        switch self {
        case .app: return "Target Application"
        case .below(_, let t): return "Descendants matching type \(t.words)"
        case .among(_, let t): return "Children matching type \(t.words)"
        case .where_(_, let p): return "Elements matching predicate '\(p.predicateFormat)'"
        case .named(_, .any, let n): return "Elements matching predicate '\"\(n)\" IN identifiers'"
        case .named(_, let t, let n): return "E" + kind(t, n).dropFirst()
        case .holding(_, let p, let t, let n): return "Elements containing " + (p.map { "elements matching predicate '\($0.predicateFormat)'" } ?? kind(t, n))
        case .item(_, let i): return "Element at index \(i)"
        case .first: return "First Match"
        }
    }
    private var type: XCUIElement.ElementType {
        switch self { case .app: .application; case .below(_, let t), .among(_, let t): t; default: before!.type }
    }
    /// What is looked for, as a name for it: `"Say" Button`
    var words: String {
        switch self {
        case .app: "Application"
        case .first(let w): w.words
        case .named(let w, .any, let n): "\"\(n)\" \(w.type.words)"
        case .named(_, let t, let n): "\"\(n)\" \(t.words)"
        default: "\(type.words) (\(said))"
        }
    }
    private var steps: [Way] { var all = [self]; while let b = all[0].before { all.insert(b, at: 0) }; return all }
    /// Why nothing is found there.
    @MainActor func lacks(_ root: Seen) -> String {
        let all = steps
        if let first = all.firstIndex(where: { if case .first = $0 { true } else { false } }) {
            return "No matches found for first query match sequence: \(all[1..<first].map { "`\($0.said)`" }.joined(separator: " -> ")), given input App element pid: \(root.pid)"
        }
        var now = [root]
        for w in all.dropFirst() {
            let next = w.step(now)
            if next.isEmpty { return "No matches found for \(w.said) from input {(\n\(now.map { "    " + $0.line(frame: false) }.joined(separator: ",\n"))\n)}" }
            now = next
        }
        return "No matches found for \(said)"
    }
    /// Each step, and what it came to.
    @MainActor func chain(_ root: Seen, _ bundle: String) -> String {
        var now = [root], out = "Query chain:\n"
        for (i, w) in steps.enumerated() {
            if i > 0 { now = w.step(now) }
            let room = String(repeating: " ", count: i * 2)
            out += "\(room)\(i == 0 ? " →" : "↪︎")Find: \(i == 0 ? "Target Application '\(bundle)'" : w.said)\n\(room)  Output: {\n\(now.map { "\(room)    \($0.line(place: true))\n" }.joined())\(room)  }\n"
        }
        return out
    }
}

@MainActor @preconcurrency public protocol XCUIElementTypeQueryProvider {
    var firstMatch: XCUIElement { get }
    /// What `buttons` and the like are
    func _every(_ t: XCUIElement.ElementType) -> XCUIElementQuery
}
extension XCUIElementTypeQueryProvider {
    public var touchBars: XCUIElementQuery { _every(.touchBar) }
    public var groups: XCUIElementQuery { _every(.group) }
    public var windows: XCUIElementQuery { _every(.window) }
    public var sheets: XCUIElementQuery { _every(.sheet) }
    public var drawers: XCUIElementQuery { _every(.drawer) }
    public var alerts: XCUIElementQuery { _every(.alert) }
    public var dialogs: XCUIElementQuery { _every(.dialog) }
    public var buttons: XCUIElementQuery { _every(.button) }
    public var radioButtons: XCUIElementQuery { _every(.radioButton) }
    public var radioGroups: XCUIElementQuery { _every(.radioGroup) }
    public var checkBoxes: XCUIElementQuery { _every(.checkBox) }
    public var disclosureTriangles: XCUIElementQuery { _every(.disclosureTriangle) }
    public var popUpButtons: XCUIElementQuery { _every(.popUpButton) }
    public var comboBoxes: XCUIElementQuery { _every(.comboBox) }
    public var menuButtons: XCUIElementQuery { _every(.menuButton) }
    public var toolbarButtons: XCUIElementQuery { _every(.toolbarButton) }
    public var popovers: XCUIElementQuery { _every(.popover) }
    public var keyboards: XCUIElementQuery { _every(.keyboard) }
    public var keys: XCUIElementQuery { _every(.key) }
    public var navigationBars: XCUIElementQuery { _every(.navigationBar) }
    public var tabBars: XCUIElementQuery { _every(.tabBar) }
    public var tabGroups: XCUIElementQuery { _every(.tabGroup) }
    public var toolbars: XCUIElementQuery { _every(.toolbar) }
    public var statusBars: XCUIElementQuery { _every(.statusBar) }
    public var tables: XCUIElementQuery { _every(.table) }
    public var tableRows: XCUIElementQuery { _every(.tableRow) }
    public var tableColumns: XCUIElementQuery { _every(.tableColumn) }
    public var outlines: XCUIElementQuery { _every(.outline) }
    public var outlineRows: XCUIElementQuery { _every(.outlineRow) }
    public var disclosedChildRows: XCUIElementQuery { _every(.outlineRow) }
    public var browsers: XCUIElementQuery { _every(.browser) }
    public var collectionViews: XCUIElementQuery { _every(.collectionView) }
    public var sliders: XCUIElementQuery { _every(.slider) }
    public var pageIndicators: XCUIElementQuery { _every(.pageIndicator) }
    public var progressIndicators: XCUIElementQuery { _every(.progressIndicator) }
    public var activityIndicators: XCUIElementQuery { _every(.activityIndicator) }
    public var segmentedControls: XCUIElementQuery { _every(.segmentedControl) }
    public var pickers: XCUIElementQuery { _every(.picker) }
    public var pickerWheels: XCUIElementQuery { _every(.pickerWheel) }
    public var switches: XCUIElementQuery { _every(.switch) }
    public var toggles: XCUIElementQuery { _every(.toggle) }
    public var links: XCUIElementQuery { _every(.link) }
    public var images: XCUIElementQuery { _every(.image) }
    public var icons: XCUIElementQuery { _every(.icon) }
    public var searchFields: XCUIElementQuery { _every(.searchField) }
    public var scrollViews: XCUIElementQuery { _every(.scrollView) }
    public var scrollBars: XCUIElementQuery { _every(.scrollBar) }
    public var staticTexts: XCUIElementQuery { _every(.staticText) }
    public var textFields: XCUIElementQuery { _every(.textField) }
    public var secureTextFields: XCUIElementQuery { _every(.secureTextField) }
    public var datePickers: XCUIElementQuery { _every(.datePicker) }
    public var textViews: XCUIElementQuery { _every(.textView) }
    public var menus: XCUIElementQuery { _every(.menu) }
    public var menuItems: XCUIElementQuery { _every(.menuItem) }
    public var menuBars: XCUIElementQuery { _every(.menuBar) }
    public var menuBarItems: XCUIElementQuery { _every(.menuBarItem) }
    public var maps: XCUIElementQuery { _every(.map) }
    public var webViews: XCUIElementQuery { _every(.webView) }
    public var steppers: XCUIElementQuery { _every(.stepper) }
    public var incrementArrows: XCUIElementQuery { _every(.incrementArrow) }
    public var decrementArrows: XCUIElementQuery { _every(.decrementArrow) }
    public var tabs: XCUIElementQuery { _every(.tab) }
    public var timelines: XCUIElementQuery { _every(.timeline) }
    public var ratingIndicators: XCUIElementQuery { _every(.ratingIndicator) }
    public var valueIndicators: XCUIElementQuery { _every(.valueIndicator) }
    public var splitGroups: XCUIElementQuery { _every(.splitGroup) }
    public var splitters: XCUIElementQuery { _every(.splitter) }
    public var relevanceIndicators: XCUIElementQuery { _every(.relevanceIndicator) }
    public var colorWells: XCUIElementQuery { _every(.colorWell) }
    public var helpTags: XCUIElementQuery { _every(.helpTag) }
    public var mattes: XCUIElementQuery { _every(.matte) }
    public var dockItems: XCUIElementQuery { _every(.dockItem) }
    public var rulers: XCUIElementQuery { _every(.ruler) }
    public var rulerMarkers: XCUIElementQuery { _every(.rulerMarker) }
    public var grids: XCUIElementQuery { _every(.grid) }
    public var levelIndicators: XCUIElementQuery { _every(.levelIndicator) }
    public var cells: XCUIElementQuery { _every(.cell) }
    public var layoutAreas: XCUIElementQuery { _every(.layoutArea) }
    public var layoutItems: XCUIElementQuery { _every(.layoutItem) }
    public var handles: XCUIElementQuery { _every(.handle) }
    public var otherElements: XCUIElementQuery { _every(.other) }
    public var statusItems: XCUIElementQuery { _every(.statusItem) }
}

@MainActor @preconcurrency public final class XCUIElementQuery: NSObject, XCUIElementTypeQueryProvider {
    let app: XCUIApplication, way: Way, type: XCUIElement.ElementType
    init(_ a: XCUIApplication, _ w: Way, _ t: XCUIElement.ElementType) { (app, way, type) = (a, w, t) }
    private func with(_ w: Way) -> XCUIElementQuery { XCUIElementQuery(app, w, type) }
    private func one(_ w: Way) -> XCUIElement { XCUIElement(app, w) }
    public func _every(_ t: XCUIElement.ElementType) -> XCUIElementQuery { descendants(matching: t) }

    public var element: XCUIElement { one(way) }
    public var firstMatch: XCUIElement { one(.first(way)) }
    public var count: Int { app.look().map { way.found($0).count } ?? 0 }
    public var elementType: XCUIElement.ElementType { type }
    public func element(boundBy i: Int) -> XCUIElement { one(.item(way, i)) }
    public func element(at i: Int) -> XCUIElement { element(boundBy: i) }
    public func element(matching p: NSPredicate) -> XCUIElement { one(.where_(way, p)) }
    public func element(matching t: XCUIElement.ElementType, identifier: String?) -> XCUIElement { matching(t, identifier: identifier).element }
    public subscript(_ name: String) -> XCUIElement { one(.named(way, .any, name)) }
    public var allElementsBoundByIndex: [XCUIElement] { (0..<count).map(element(boundBy:)) }
    public var allElementsBoundByAccessibilityElement: [XCUIElement] { allElementsBoundByIndex }
    public func descendants(matching t: XCUIElement.ElementType) -> XCUIElementQuery { XCUIElementQuery(app, .below(way, t), t) }
    public func children(matching t: XCUIElement.ElementType) -> XCUIElementQuery { XCUIElementQuery(app, .among(way, t), t) }
    public func matching(_ p: NSPredicate) -> XCUIElementQuery { with(.where_(way, p)) }
    public func matching(_ t: XCUIElement.ElementType, identifier: String?) -> XCUIElementQuery { with(identifier.map { .named(way, t, $0) } ?? .where_(way, NSPredicate { [t] o, _ in t == .any || MainActor.assumeIsolated { (o as? Seen)?.elementType == t } })) }
    public func matching(identifier: String) -> XCUIElementQuery { with(.named(way, .any, identifier)) }
    public func containing(_ p: NSPredicate) -> XCUIElementQuery { with(.holding(way, p, .any, nil)) }
    public func containing(_ t: XCUIElement.ElementType, identifier: String?) -> XCUIElementQuery { with(.holding(way, nil, t, identifier)) }
    public override var description: String { String(format: "<XCUIElementQuery: 0x%lx>", Int(bitPattern: Unmanaged.passUnretained(self).toOpaque())) }
    public override var debugDescription: String { app.look().map { way.chain($0, app.name) } ?? description }
}

@MainActor @preconcurrency open class XCUIElement: NSObject, XCUIElementAttributes, XCUIElementTypeQueryProvider, XCUIElementSnapshotProviding, XCUIScreenshotProviding {
    private let of: XCUIApplication?, way: Way
    init(_ a: XCUIApplication, _ w: Way) { (of, way) = (a, w); super.init() }
    /// An app itself
    override init() { (of, way) = (nil, .app); super.init() }
    var app: XCUIApplication { of ?? self as! XCUIApplication }

    public func _every(_ t: ElementType) -> XCUIElementQuery { descendants(matching: t) }
    public var firstMatch: XCUIElement { XCUIElement(app, .first(way)) }
    public func descendants(matching t: ElementType) -> XCUIElementQuery { XCUIElementQuery(app, .below(way, t), t) }
    public func children(matching t: ElementType) -> XCUIElementQuery { XCUIElementQuery(app, .among(way, t), t) }

    // MARK: What it is

    /// It, once it is there; what is missing is waited for as Xcode's does it, a few times for a second, or until it comes. The test
    /// fails without it.
    func itself(_ doing: String, wait: Bool = false) -> Seen? {
        var why = ""
        for turn in 0..<(wait ? 4 : 1) {
            if turn > 0 { _ = until(1) { isThere } }
            if wait { _step("Find the \(way.words)" + (turn > 0 ? " (retry \(turn))" : "")) }
            guard let root = app.look() else { _fail("Failed to application \(app.name) is not running"); return nil }
            let all = way.found(root)
            if all.count == 1 { return all[0] }
            why = all.isEmpty ? way.lacks(root) : "Find single matching element. Multiple matching elements found for \(XCUIElementQuery(app, way, .any)).\nSparse tree of matches:\n\(root.sparse(all))"
            if !all.isEmpty { break }
        }
        _fail("Failed to \(doing): \(why)")
        return nil
    }
    private func asked<T>(_ f: (Seen) -> T, _ none: T) -> T { itself("get matching snapshot").map(f) ?? none }
    public var identifier: String { asked({ $0.identifier }, "") }
    public var frame: CGRect { asked({ $0.frame }, .zero) }
    public var value: Any? { asked({ $0.value }, nil) }
    public var title: String { asked({ $0.title }, "") }
    public var label: String { asked({ $0.label }, "") }
    public var elementType: ElementType { asked({ $0.elementType }, .any) }
    public var isEnabled: Bool { asked({ $0.isEnabled }, false) }
    public var isSelected: Bool { asked({ $0.isSelected }, false) }
    public var hasFocus: Bool { asked({ $0.hasFocus }, false) }
    public var placeholderValue: String? { asked({ $0.placeholderValue }, nil) }
    public var horizontalSizeClass: SizeClass { asked({ $0.horizontalSizeClass }, .unspecified) }
    public var verticalSizeClass: SizeClass { asked({ $0.verticalSizeClass }, .unspecified) }
    public func snapshot() throws -> any XCUIElementSnapshot {
        guard let s = app.look().flatMap({ way.found($0).first }) else { throw XCUIError(why: "No matches found for \(way.words)") }
        return s
    }
    private var isThere: Bool { app.look().map { !way.found($0).isEmpty } ?? false }
    public var exists: Bool { _step("Checking existence of `\(way.words)`"); return isThere }
    public var isHittable: Bool {
        _step("Find the \(way.words)")
        guard let root = app.look(), let s = way.found(root).first else { return false }
        return app.hit(s) != nil
    }
    private func wait(_ most: TimeInterval, _ what: String, _ f: () -> Bool) -> Bool {
        _step("Waiting \(most)s for \(way.words) to \(what)")
        return until(most, f)
    }
    private func until(_ most: TimeInterval, _ f: () -> Bool) -> Bool {
        let end = ProcessInfo.processInfo.systemUptime + most
        while true {
            if f() { return true }
            if ProcessInfo.processInfo.systemUptime >= end { return false }
            app.stir(0.1)
        }
    }
    @discardableResult public func waitForExistence(timeout: TimeInterval) -> Bool { wait(timeout, "exist") { isThere } }
    @discardableResult public func waitForNonExistence(timeout: TimeInterval) -> Bool { wait(timeout, "not exist") { !isThere } }
    @discardableResult public func wait<V: Equatable>(for path: KeyPath<XCUIElement, V>, toEqual v: V, timeout: TimeInterval) -> Bool { wait(timeout, "have \(v)") { isThere && self[keyPath: path] == v } }
    public override func value(forKey key: String) -> Any? {
        switch key {
        case "exists": return NSNumber(value: exists)
        case "hittable", "isHittable": return NSNumber(value: isHittable)
        default: return app.look().flatMap { way.found($0).first }?.value(forKey: key)
        }
    }
    public override var description: String { way.words }
    public override var debugDescription: String {
        guard let root = app.look() else { return "Application \(app.name) is not running" }
        guard let one = way.found(root).first else { return way.lacks(root) }
        return one.whole + way.chain(root, app.name)
    }

    // MARK: Fingers and keys

    public func coordinate(withNormalizedOffset o: CGVector) -> XCUICoordinate { XCUICoordinate(self, o, .zero) }
    /// Where a finger goes, once it can be there.
    func target(_ doing: String) -> CGPoint? {
        app.settle()
        guard var s = itself("\(doing) \(way.words)", wait: true) else { return nil }
        if Monitors.clear(self, s) {
            app.settle()
            guard let again = itself("\(doing) \(way.words)", wait: true) else { return nil }
            s = again
        }
        if let p = app.hit(s) { return p }
        // What lies outside of what is seen of a list is brought there.
        if app.reveal(s) {
            app.settle()
            if let again = itself("\(doing) \(way.words)"), let p = app.hit(again) { return p }
        }
        return CGPoint(x: s.frame.midX, y: s.frame.midY)
    }
    private func touch(_ doing: String, _ said: String? = nil, _ f: (CGPoint) -> Void) {
        _step(said ?? "\(doing.prefix(1).uppercased())\(doing.dropFirst()) \(way.words)") { if let p = target(doing) { _step("Synthesize event"); f(p); app.settle() } }
    }
    /// What is seen of it.
    private var seen: CGRect { frame.intersection(app.frame) }
    open func tap() { touch("tap") { app.tap($0) } }
    open func doubleTap() { touch("double tap") { app.tap($0, times: 2) } }
    open func twoFingerTap() { touch("two-finger tap") { app.tap($0, fingers: 2, in: seen) } }
    open func tap(withNumberOfTaps n: Int, numberOfTouches: Int) { touch("tap") { app.tap($0, times: n, fingers: numberOfTouches, in: seen) } }
    open func press(forDuration d: TimeInterval) { touch("press") { app.press($0, for: d) } }
    open func press(forDuration d: TimeInterval, thenDragTo to: XCUIElement) { press(forDuration: d, thenDragTo: to, withVelocity: .default, thenHoldForDuration: 0) }
    open func press(forDuration d: TimeInterval, thenDragTo to: XCUIElement, withVelocity v: XCUIGestureVelocity, thenHoldForDuration hold: TimeInterval) {
        _step("Press \(way.words) for \(d)s and drag to \(to.way.words)") {
            guard let a = target("press"), let end = to.itself("drag to \(to.way.words)", wait: true) else { return }
            _step("Synthesize event")
            app.drag(a, to: CGPoint(x: end.frame.midX, y: end.frame.midY), after: d, speed: v.drags, then: hold)
            app.settle()
        }
    }
    private func swipe(_ x: CGFloat, _ y: CGFloat, _ v: XCUIGestureVelocity) {
        let doing = "swipe \(x < 0 ? "left" : x > 0 ? "right" : y < 0 ? "up" : "down") \(way.words)"
        _step("S" + doing.dropFirst()) { swipe(doing, x, y, v) }
    }
    private func swipe(_ doing: String, _ x: CGFloat, _ y: CGFloat, _ v: XCUIGestureVelocity) {
        app.settle()
        guard var s = itself(doing, wait: true) else { return }
        if Monitors.clear(self, s) { app.settle(); guard let again = itself(doing, wait: true) else { return }; s = again }
        _step("Synthesize event")
        // Two hundred points about the middle of what is seen of it, or all of it but five at each end
        let r = s.frame.intersection(UIScreen.main.bounds), far = CGPoint(x: x * max(0, min(200, r.width - 10)) / 2, y: y * max(0, min(200, r.height - 10)) / 2)
        app.drag(CGPoint(x: r.midX - far.x, y: r.midY - far.y), to: CGPoint(x: r.midX + far.x, y: r.midY + far.y), after: 0, speed: v.swipes, then: 0)
        app.settle()
    }
    open func swipeUp() { swipe(0, -1, .default) }
    open func swipeDown() { swipe(0, 1, .default) }
    open func swipeLeft() { swipe(-1, 0, .default) }
    open func swipeRight() { swipe(1, 0, .default) }
    open func swipeUp(velocity v: XCUIGestureVelocity) { swipe(0, -1, v) }
    open func swipeDown(velocity v: XCUIGestureVelocity) { swipe(0, 1, v) }
    open func swipeLeft(velocity v: XCUIGestureVelocity) { swipe(-1, 0, v) }
    open func swipeRight(velocity v: XCUIGestureVelocity) { swipe(1, 0, v) }
    open func pinch(withScale s: CGFloat, velocity: CGFloat) {
        touch("pinch", "Pinch \(way.words) with scale \(s) and velocity \(velocity)") { _ in if let wrong = app.pinch(seen, s, velocity) { _fail("Failed to synthesize event: \(wrong)") } }
    }
    open func rotate(_ angle: CGFloat, withVelocity v: CGFloat) {
        touch("rotate", "Rotate \(way.words) by \(angle) with velocity \(v)") { _ in app.turn(seen, angle, v) }
    }
    open func typeText(_ text: String) { _step("Type '\(text)' into \(way.words)") { write(text) } }
    private func write(_ text: String) {
        app.settle()
        guard itself("type into \(way.words)", wait: true) != nil else { return }
        _step("Synthesize event")
        if !app.type(text) { _fail("Failed to synthesize event: Neither element nor any descendant has keyboard focus. Event dispatch snapshot: \(app.look().flatMap { way.found($0).first }?.line() ?? way.words)\nElement debug description:\n\(debugDescription)") }
        app.settle()
    }
    open func typeKey(_ key: XCUIKeyboardKey, modifierFlags held: KeyModifierFlags) {
        _step("Type key '\(key.rawValue)' with modifiers '\(held.rawValue)' into \(way.words)") { app.settle(); _step("Synthesize event"); app.key(key, held); app.settle() }
    }
    open func typeKey(_ key: String, modifierFlags held: KeyModifierFlags) { typeKey(XCUIKeyboardKey(rawValue: key), modifierFlags: held) }
    /// Keys that are typed meanwhile are typed with them.
    open class func perform(withKeyModifiers held: KeyModifierFlags, block: () -> Void) {
        let was = XCUIApplication.held
        XCUIApplication.held = was.union(held)
        defer { XCUIApplication.held = was }
        block()
    }
    open func click() { tap() }
    open func click(forDuration d: TimeInterval, thenDragTo to: XCUIElement) { press(forDuration: d, thenDragTo: to) }
    open func click(forDuration d: TimeInterval, thenDragTo to: XCUIElement, withVelocity v: XCUIGestureVelocity, thenHoldForDuration hold: TimeInterval) { press(forDuration: d, thenDragTo: to, withVelocity: v, thenHoldForDuration: hold) }
    open func doubleClick() { doubleTap() }
    open func rightClick() { press(forDuration: 1) }
    open func hover() { unready("a pointer that hovers over \(way.words)") }
    open func scroll(byDeltaX x: CGFloat, deltaY y: CGFloat) {
        touch("scroll", "Scroll \(way.words) by (\(x), \(y))") { p in app.drag(p, to: CGPoint(x: p.x + x, y: p.y + y), after: 0, speed: 250, then: 0.1) }
    }
    /// The thumb goes there, as a finger brings it.
    open func adjust(toNormalizedSliderPosition to: CGFloat) {
        app.settle()
        guard let s = itself("adjust \(way.words)", wait: true) else { return }
        guard s.elementType == .slider else { return _XCTException("Can only adjust position of slider elements, not valid for \(way.words).", "NSInvalidArgumentException") }
        app.slide(s, to: to)
        app.settle()
    }
    open var normalizedSliderPosition: CGFloat { app.look().flatMap { way.found($0).first }.flatMap { app.part(of: $0) } ?? 0 }
    open func adjust(toPickerWheelValue v: String) {
        app.settle()
        guard let s = itself("adjust \(way.words)", wait: true) else { return }
        if !app.turnWheel(s, to: v) { _fail("Failed to adjust \(way.words) to picker wheel value '\(v)'") }
        app.settle()
    }
    public func screenshot() -> XCUIScreenshot {
        let all = app.picture(), r = itself("take a picture of \(way.words)")?.frame ?? .zero
        return way.isApp ? all : all.part(r)
    }
}
extension Way { var isApp: Bool { if case .app = self { return true }; return false } }
struct XCUIError: Error, CustomStringConvertible, LocalizedError { let why: String; var description: String { why }; var errorDescription: String? { why } }

/// A point that is known by an element: it is where that is when a finger goes there.
@MainActor @preconcurrency public final class XCUICoordinate: NSObject, NSCopying {
    public let referencedElement: XCUIElement
    private let part: CGVector, more: CGVector
    init(_ e: XCUIElement, _ p: CGVector, _ m: CGVector) { (referencedElement, part, more) = (e, p, m) }
    public nonisolated func copy(with zone: NSZone? = nil) -> Any { self }
    public func withOffset(_ o: CGVector) -> XCUICoordinate { XCUICoordinate(referencedElement, part, CGVector(dx: more.dx + o.dx, dy: more.dy + o.dy)) }
    public var screenPoint: CGPoint { let r = referencedElement.frame; return CGPoint(x: r.minX + r.width * part.dx + more.dx, y: r.minY + r.height * part.dy + more.dy) }
    private var app: XCUIApplication { referencedElement.app }
    private func touch(_ doing: String, _ f: (CGPoint) -> Void) {
        _step("\(doing) \(self)") {
            app.settle()
            if let s = referencedElement.itself("find \(referencedElement)", wait: true), Monitors.clear(referencedElement, s) { app.settle() }
            _step("Synthesize event")
            f(screenPoint)
            app.settle()
        }
    }
    public override var description: String {
        func n(_ v: CGFloat) -> String { String(format: "%.1f", Double(v)) }
        return "Coordinate {\(n(part.dx)), \(n(part.dy))} -> (\(n(more.dx)), \(n(more.dy))) of \(referencedElement)"
    }
    public func tap() { touch("Tap") { app.tap($0) } }
    public func doubleTap() { touch("Double tap") { app.tap($0, times: 2) } }
    public func press(forDuration d: TimeInterval) { touch("Press for \(d)s") { app.press($0, for: d) } }
    public func press(forDuration d: TimeInterval, thenDragTo to: XCUICoordinate) { press(forDuration: d, thenDragTo: to, withVelocity: .default, thenHoldForDuration: 0) }
    public func press(forDuration d: TimeInterval, thenDragTo to: XCUICoordinate, withVelocity v: XCUIGestureVelocity, thenHoldForDuration hold: TimeInterval) { touch("Press for \(d)s and drag to \(to) from") { app.drag($0, to: to.screenPoint, after: d, speed: v.drags, then: hold) } }
    public func click() { tap() }
    public func click(forDuration d: TimeInterval, thenDragTo to: XCUICoordinate) { press(forDuration: d, thenDragTo: to) }
    public func click(forDuration d: TimeInterval, thenDragTo to: XCUICoordinate, withVelocity v: XCUIGestureVelocity, thenHoldForDuration hold: TimeInterval) { press(forDuration: d, thenDragTo: to, withVelocity: v, thenHoldForDuration: hold) }
    public func doubleClick() { doubleTap() }
    public func rightClick() { press(forDuration: 1) }
    public func hover() { unready("a pointer that hovers over \(self)") }
    public func scroll(byDeltaX x: CGFloat, deltaY y: CGFloat) { touch("Scroll by (\(x), \(y))") { app.drag($0, to: CGPoint(x: $0.x + x, y: $0.y + y), after: 0, speed: 250, then: 0.1) } }
}
public struct XCUIGestureVelocity: RawRepresentable, Hashable, Sendable, ExpressibleByFloatLiteral, ExpressibleByIntegerLiteral {
    public let rawValue: CGFloat
    public init(rawValue: CGFloat) { self.rawValue = rawValue }
    public init(_ v: CGFloat) { rawValue = v }
    public init(floatLiteral v: Double) { rawValue = CGFloat(v) }
    public init(integerLiteral v: Int) { rawValue = CGFloat(v) }
    public static let `default` = Self(rawValue: -10), slow = Self(rawValue: -20), fast = Self(rawValue: -30)
    /// The ones with names are faster for a swipe than for what is dragged.
    private func points(_ slow: CGFloat, _ usual: CGFloat, _ fast: CGFloat) -> CGFloat { self == .slow ? slow : self == .default ? usual : self == .fast ? fast : rawValue }
    var drags: CGFloat { points(250, 500, 750) }
    var swipes: CGFloat { points(750, 1000, 1200) }
}
@_foreign public struct XCUIKeyboardKey: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let delete = Self(rawValue: "\u{8}"), `return` = Self(rawValue: "\r"), enter = Self(rawValue: "\u{3}"), tab = Self(rawValue: "\t"), space = Self(rawValue: " "), escape = Self(rawValue: "\u{1B}"), upArrow = Self(rawValue: "\u{F700}"), downArrow = Self(rawValue: "\u{F701}"), leftArrow = Self(rawValue: "\u{F702}"), rightArrow = Self(rawValue: "\u{F703}"), forwardDelete = Self(rawValue: "\u{F728}"), home = Self(rawValue: "\u{F729}"), end = Self(rawValue: "\u{F72B}"), pageUp = Self(rawValue: "\u{F72C}"), pageDown = Self(rawValue: "\u{F72D}"), clear = Self(rawValue: "\u{F739}"), help = Self(rawValue: "\u{F746}"), capsLock = Self(rawValue: "\u{F800}"), shift = Self(rawValue: "\u{F801}"), control = Self(rawValue: "\u{F802}"), option = Self(rawValue: "\u{F803}"), command = Self(rawValue: "\u{F804}"), rightShift = Self(rawValue: "\u{F805}"), rightControl = Self(rawValue: "\u{F806}"), rightOption = Self(rawValue: "\u{F807}"), rightCommand = Self(rawValue: "\u{F808}"), secondaryFn = Self(rawValue: "\u{F809}")
    public static let F1 = Self(rawValue: "\u{F704}"), F2 = Self(rawValue: "\u{F705}"), F3 = Self(rawValue: "\u{F706}"), F4 = Self(rawValue: "\u{F707}"), F5 = Self(rawValue: "\u{F708}"), F6 = Self(rawValue: "\u{F709}"), F7 = Self(rawValue: "\u{F70A}"), F8 = Self(rawValue: "\u{F70B}"), F9 = Self(rawValue: "\u{F70C}"), F10 = Self(rawValue: "\u{F70D}"), F11 = Self(rawValue: "\u{F70E}"), F12 = Self(rawValue: "\u{F70F}")
    public static let F13 = Self(rawValue: "\u{F710}"), F14 = Self(rawValue: "\u{F711}"), F15 = Self(rawValue: "\u{F712}"), F16 = Self(rawValue: "\u{F713}"), F17 = Self(rawValue: "\u{F714}"), F18 = Self(rawValue: "\u{F715}"), F19 = Self(rawValue: "\u{F716}")
}
