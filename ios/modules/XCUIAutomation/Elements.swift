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
    /// What is typed goes to it, which isn't what `hasFocus` says.
    var hasKeys = false
    /// Nothing was written in it: its value is what stands there instead, and a line about it doesn't tell of that.
    var isHollow = false
    /// Which process, of an app; the window that is the app's own.
    var pid: pid_t = 0, isMain = false
    /// The same as one before it, which a picture of the tree has twice and a query once
    var isTwin = false
    weak var up: Seen?
    var horizontalSizeClass = XCUIElement.SizeClass.unspecified, verticalSizeClass = XCUIElement.SizeClass.unspecified
    var children: [any XCUIElementSnapshot] { kids }
    init(_ look: Int, _ at: Int) { (self.look, self.at) = (look, at) }
    /// What its name in a step is: `"Say" Button`
    var words: String { ([identifier, title, label, value.map { "\($0)" } ?? ""].first { !$0.isEmpty }.map { "\"\($0)\" " } ?? "") + elementType.words }
    /// The same one, or one that says the same of itself
    func isAlike(_ s: Seen) -> Bool { (elementType, identifier, label, title) == (s.elementType, s.identifier, s.label, s.title) }
    /// What it may be called
    var names: [String] { [identifier, label, title, value as? String ?? "", placeholderValue ?? ""] }
    func walk(_ f: (Seen) -> Void) { for k in kids { f(k); k.walk(f) } }
    /// What holds something may be that itself: a button that is called so holds something called so.
    func withAll(_ f: (Seen) -> Void) { f(self); walk(f) }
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
        case "hasFocus": return NSNumber(value: hasFocus)
        case "hasKeyboardFocus": return NSNumber(value: hasKeys)
        case "identifiers": return names.filter { !$0.isEmpty }
        case "exists": return true
        case "frame": return frame
        default: return super.value(forKey: key)
        }
    }
    var dictionaryRepresentation: [XCUIElement.AttributeName: Any] {
        var d: [XCUIElement.AttributeName: Any] = [.identifier: identifier, .label: label, .title: title, .elementType: Int(elementType.rawValue), .enabled: NSNumber(value: isEnabled), .selected: NSNumber(value: isSelected), .hasFocus: NSNumber(value: hasFocus), .horizontalSizeClass: horizontalSizeClass.rawValue, .verticalSizeClass: verticalSizeClass.rawValue, .init(rawValue: "displayID"): 1, .init(rawValue: "windowContextID"): Int(pid) + 1, .frame: frame.dictionaryRepresentation]
        if let value, !isHollow { d[.value] = value }
        if let placeholderValue { d[.placeholderValue] = placeholderValue }
        if !kids.isEmpty { d[.children] = kids.map(\.dictionaryRepresentation) }
        return d
    }
    /// What it is, in a line: `Button, {{20.0, 62.0}, {78.0, 36.0}}, label: 'Say'`. `hollow`: also what stands in it instead of a value
    func line(frame: Bool = true, place: Bool = false, named: Bool = true, hollow: Bool = false) -> String {
        func n(_ v: CGFloat) -> String { String(format: "%.1f", Double(v)) }
        var s = elementType.words + (isMain ? " (Main)" : "")
        if place { s += String(format: ", 0x%lx", Int(bitPattern: Unmanaged.passUnretained(self).toOpaque())) }
        if elementType == .application { s += ", pid: \(pid)" } else if frame { s += ", {{\(n(self.frame.minX)), \(n(self.frame.minY))}, {\(n(self.frame.width)), \(n(self.frame.height))}}" }
        if named {
            if !identifier.isEmpty { s += ", identifier: '\(identifier)'" }
            if !title.isEmpty { s += ", title: '\(title)'" }
            if !label.isEmpty { s += ", label: '\(label)'" }
            if let p = placeholderValue, !p.isEmpty { s += ", placeholderValue: '\(p)'" }
            if let value, hollow || !isHollow { let all = "\(value)"; s += ", value: " + (all.count > 21 ? all.prefix(18) + "..." : all) }
        }
        if !isEnabled { s += ", Disabled" }
        if isSelected { s += ", Selected" }
        if hasKeys { s += ", Keyboard Focused" }
        if hasFocus { s += ", Focused" }
        return s
    }
    private func lines(_ depth: Int, _ hollow: Bool) -> [String] { [(depth == 0 ? " →" : String(repeating: " ", count: depth * 2 + 2)) + line(place: true, hollow: hollow)] + kids.flatMap { $0.lines(depth + 1, hollow) } }
    /// All of it, and the way to it from the app.
    var whole: String {
        var way = [self]
        let hollow = up != nil
        while let up = way[0].up { way.insert(up, at: 0) }
        let path = way.enumerated().map { ($0 == 0 ? " →" : String(repeating: " ", count: $0 + 1) + "↳") + $1.line(place: true, hollow: hollow) }
        return "Attributes: \(line(place: true, hollow: hollow))\nElement subtree:\n\(lines(0, hollow).joined(separator: "\n"))\nPath to element:\n\(path.joined(separator: "\n"))\n"
    }
    /// Only what leads to some of those in it; a dot goes on down to the next one beside it.
    func sparse(_ all: [Seen], named: Bool) -> String {
        var on = Set<Int>()
        for one in all { var at: Seen? = one; while let s = at, on.insert(s.at).inserted { at = s.up } }
        var out: [String] = []
        func deeper(_ s: Seen, _ depth: Int, _ before: [Character]) {
            let inside = s.kids.filter { on.contains($0.at) }
            var line = before
            while line.count < (depth + 1) * 2 { line.append(" ") }
            for (i, k) in inside.enumerated() {
                out.append(String(line) + "↳" + k.line(frame: false, named: named))
                deeper(k, depth + 1, i + 1 < inside.count ? line + ["⋅"] : line)
            }
        }
        out.append("→" + line(frame: false, named: named))
        deeper(self, 0, [])
        return out.joined(separator: "\n")
    }
}

/// The way from an app to some of its elements.
indirect enum Way {
    case app, below(Way, XCUIElement.ElementType), among(Way, XCUIElement.ElementType), where_(Way, NSPredicate), kind(Way, XCUIElement.ElementType), named(Way, XCUIElement.ElementType, String), holding(Way, NSPredicate?, XCUIElement.ElementType, String?), item(Way, Int), first(Way), same(Way, Seen, Int)
    /// What it is a step from
    var before: Way? {
        switch self {
        case .app: nil
        case .below(let w, _), .among(let w, _), .where_(let w, _), .kind(let w, _), .named(let w, _, _), .holding(let w, _, _, _), .item(let w, _), .first(let w), .same(let w, _, _): w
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
                level = level.flatMap(\.kids).filter { !$0.isTwin && known.insert($0.at).inserted }
                out += level.filter { isIt($0, t) }
            }
            return out
        case .among(_, let t): return all.flatMap { $0.kids.filter { isIt($0, t) } }
        case .where_(_, let p): return all.filter { p.evaluate(with: $0) }
        case .kind(_, let t): return all.filter { isIt($0, t) }
        case .named(_, let t, let name): return all.filter { isIt($0, t) && $0.names.contains(name) }
        case .holding(_, let p, let t, let name): return all.filter { one in var has = false; one.withAll { if !has, isIt($0, t), p?.evaluate(with: $0) ?? true, name.map($0.names.contains) ?? true { has = true } }; return has }
        case .item(_, let i): return i >= 0 && i < all.count ? [all[i]] : []
        case .first: return Array(all.prefix(1))
        case .same(_, let s, let i): let alike = all.filter { $0.isAlike(s) }; return i < alike.count ? [alike[i]] : []
        }
    }
    /// The step in words
    var said: String {
        switch self {
        case .app: return "Target Application"
        case .below(_, let t): return "Descendants matching type \(t.words)"
        case .among(_, let t): return "Children matching type \(t.words)"
        case .where_(_, let p): return "Elements matching predicate '\(p.predicateFormat)'"
        case .kind(_, let t): return "Elements matching predicate '\(t == .any ? "TRUEPREDICATE" : "elementType == \(t.rawValue)")'"
        case .named(_, let t, let n): return "Elements matching predicate '\(t == .any ? "" : "elementType == \(t.rawValue) AND ")\"\(n)\" IN identifiers'"
        case .holding(_, let p, let t, let n): return "Elements containing elements matching " + (p.map { "predicate '\($0.predicateFormat)'" } ?? "type \(t.words)\(n.map { " with identifier '\($0)'" } ?? "")")
        case .item(_, let i): return "Element at index \(i)"
        case .first: return "First Match"
        case .same(_, let s, _): return "Descendant with identity binding to \(s.words)"
        }
    }
    private var type: XCUIElement.ElementType {
        switch self { case .app: .application; case .below(_, let t), .among(_, let t), .kind(_, let t): t; default: before!.type }
    }
    /// What is looked for, as a name for it: `"Say" Button`
    var words: String {
        switch self {
        case .app: "Application"
        case .first(let w), .item(let w, _): if case .named = w { w.words } else { "\(type.words) (\(said))" }
        case .named(let w, .any, let n): "\"\(n)\" \(w.type.words)"
        case .named(_, let t, let n): "\"\(n)\" \(t.words)"
        default: "\(type.words) (\(said))"
        }
    }
    private var steps: [Way] { var all = [self]; while let b = all[0].before { all.insert(b, at: 0) }; return all }
    /// Whether what somebody calls a thing matters for it: only then does a failure say how those are called that there are.
    private var byName: Bool { steps.contains { switch $0 { case .named, .where_, .holding: true; default: false } } }
    func many(_ root: Seen, _ all: [Seen], of q: XCUIElementQuery) -> String { "Find single matching element. Multiple matching elements found for \(q).\nSparse tree of matches:\n\(root.sparse(all, named: byName))" }
    /// Why nothing is found there.
    @MainActor func lacks(_ root: Seen) -> String {
        let all = steps
        if let first = all.firstIndex(where: { if case .first = $0 { true } else { false } }) {
            return "No matches found for first query match sequence: \(all[1..<first].map { "`\($0.said)`" }.joined(separator: " -> ")), given input App element pid: \(root.pid)"
        }
        var now = [root]
        for w in all.dropFirst() {
            let next = w.step(now)
            if next.isEmpty { return "No matches found for \(w.said) from input {(\n\(now.map { "    " + $0.line(frame: false, named: byName) }.joined(separator: ",\n"))\n)}" }
            now = next
        }
        return "No matches found for \(said)"
    }
    /// Each step, and what it came to.
    @MainActor func chain(_ root: Seen, _ app: String, hollow: Bool = false) -> String {
        var now = [root], out = ""
        for (i, w) in steps.enumerated() {
            if i > 0 { now = w.step(now) }
            let room = String(repeating: " ", count: i * 2)
            out += "\(room)\(i == 0 ? "" : "↪︎")Find: \(i == 0 ? app : w.said)\n\(room)  Output: {\n\(now.map { "\(room)    \($0.line(place: true, hollow: hollow))\n" }.joined())\(room)  }\n"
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
    init(_ a: XCUIApplication, _ w: Way, _ t: XCUIElement.ElementType) {
        (app, way, type) = (a, w, t)
    }
    private func with(_ w: Way) -> XCUIElementQuery { XCUIElementQuery(app, w, type) }
    private func one(_ w: Way) -> XCUIElement { XCUIElement(app, w) }
    private func named(_ t: XCUIElement.ElementType, _ name: String) -> Way {
        if name.utf16.count > 128 { _XCTException("Invalid query - string identifier '\(name)' exceeds maximum length of 128 characters. You can work around this limitation by constructing a query with a custom NSPredicate that specifies the property (label, title, value, placeholderValue, or identifier) to match against.", "NSInternalInconsistencyException") }
        return .named(way, t, name)
    }
    public func _every(_ t: XCUIElement.ElementType) -> XCUIElementQuery { descendants(matching: t) }

    /// What there is of them now. Without an app the test fails.
    private func all(_ doing: String) -> [Seen] {
        for turn in 0..<3 {
            _step("\(doing): " + (turn == 0 ? way.said : "\(self) (retry \(turn))"))
            if let root = app.look() { return way.found(root) }
        }
        _fail("Failed to get matching snapshots: Application \(app.name) is not running")
        return []
    }
    public var element: XCUIElement { one(way) }
    public var firstMatch: XCUIElement { one(.first(way)) }
    public var count: Int { all("Get number of matches for").count }
    public var elementType: XCUIElement.ElementType { type }
    public func element(boundBy i: Int) -> XCUIElement { one(.item(way, i)) }
    public func element(at i: Int) -> XCUIElement { element(boundBy: i) }
    public func element(matching p: NSPredicate) -> XCUIElement { one(.where_(way, p)) }
    public func element(matching t: XCUIElement.ElementType, identifier: String?) -> XCUIElement { matching(t, identifier: identifier).element }
    public subscript(_ name: String) -> XCUIElement { one(named(.any, name)) }
    public var allElementsBoundByIndex: [XCUIElement] { all("Get all elements bound by index for").indices.map { one(.item(way, $0)) } }
    public var allElementsBoundByAccessibilityElement: [XCUIElement] {
        let all = all("Get all elements bound by accessibility element for")
        return all.map { one in XCUIElement(app, .same(way, one, all.prefix { $0 !== one }.count { $0.isAlike(one) }), one.words) }
    }
    public func descendants(matching t: XCUIElement.ElementType) -> XCUIElementQuery { XCUIElementQuery(app, .below(way, t), t) }
    public func children(matching t: XCUIElement.ElementType) -> XCUIElementQuery { XCUIElementQuery(app, .among(way, t), t) }
    public func matching(_ p: NSPredicate) -> XCUIElementQuery { with(.where_(way, p)) }
    public func matching(_ t: XCUIElement.ElementType, identifier: String?) -> XCUIElementQuery { XCUIElementQuery(app, identifier.map { named(t, $0) } ?? .kind(way, t), t) }
    public func matching(identifier: String) -> XCUIElementQuery { with(named(.any, identifier)) }
    public func containing(_ p: NSPredicate) -> XCUIElementQuery { with(.holding(way, p, .any, nil)) }
    public func containing(_ t: XCUIElement.ElementType, identifier: String?) -> XCUIElementQuery { with(.holding(way, nil, t, identifier)) }
    public override var description: String { String(format: "<XCUIElementQuery: 0x%lx>", Int(bitPattern: Unmanaged.passUnretained(self).toOpaque())) }
    public override var debugDescription: String { app.look().map { way.chain($0, app.words) } ?? description }
}

/// Why something isn't done to an app
struct Trouble: Error {
    /// The app isn't open; what it is to be done to isn't there, or not alone; something lies over it; no event can be made of it.
    enum Kind { case closed, missing, covered, event }
    let kind: Kind, words: String
    init(_ k: Kind, _ w: String) { (kind, words) = (k, w) }
    static func closed(_ app: XCUIApplication) -> Trouble { Trouble(.closed, "Application \(app.name) is not running") }
}

@MainActor @preconcurrency open class XCUIElement: NSObject, XCUIElementAttributes, XCUIElementTypeQueryProvider, XCUIElementSnapshotProviding, XCUIScreenshotProviding {
    private let of: XCUIApplication?, way: Way
    /// What it is called since it was found: that may be something else than what it was looked for by.
    private var known: String?
    /// Nobody is told of each look at it.
    private var isQuiet = false
    init(_ a: XCUIApplication, _ w: Way, _ k: String? = nil) { (of, way, known) = (a, w, k); super.init() }
    /// An app itself
    override init() { (of, way) = (nil, .app); super.init() }
    var app: XCUIApplication { of ?? self as! XCUIApplication }
    /// Its name in a step
    var words: String { known ?? way.words }
    private func say(_ s: String) { if !isQuiet { _step(s) } }

    public func _every(_ t: ElementType) -> XCUIElementQuery { descendants(matching: t) }
    public var firstMatch: XCUIElement { XCUIElement(app, .first(way)) }
    public func descendants(matching t: ElementType) -> XCUIElementQuery { XCUIElementQuery(app, .below(way, t), t) }
    public func children(matching t: ElementType) -> XCUIElementQuery { XCUIElementQuery(app, .among(way, t), t) }

    // MARK: What it is

    /// It, as Xcode's looks for it: what is missing three times within two seconds. Whoever does something to an app that isn't open
    /// tries all of that again, and only looks once.
    private func find(once: Bool = false) throws -> Seen {
        say("Find the \(words)")
        XCTContext._deeper(1)
        defer { XCTContext._deeper(-1) }
        var why = Trouble.closed(app)
        for turn in 0..<3 {
            if turn > 0 {
                if why.kind != .closed { _ = until(1) { isThere } }
                say("Find the \(words) (retry \(turn))")
            }
            guard let root = app.look() else { if once { break }; why = .closed(app); continue }
            let all = way.found(root)
            if all.count == 1 { if !way.isApp { known = all[0].words }; return all[0] }
            if !all.isEmpty { throw Trouble(.missing, way.many(root, all, of: XCUIElementQuery(app, way, .any))) }
            why = Trouble(.missing, way.lacks(root))
        }
        throw why
    }
    /// It as it is now, if it is there: nobody waits for it, and nothing fails.
    private var now: Seen? { app.look().flatMap { way.found($0).first } }
    private var isThere: Bool { now != nil }
    private func asked<T>(_ f: (Seen) -> T, _ none: T) -> T {
        do { return f(try find()) } catch { let t = error as? Trouble ?? Trouble(.missing, "\(error)"); fail(t, "get matching snapshot: \(t.words)") }
        return none
    }
    /// The test ends with that. What was on the screen goes with it.
    private func fail(_ t: Trouble, _ words: String) { _fail("Failed to \(words)", t.kind == .closed ? [] : [("App UI hierarchy for \(app.name)", Data(app.debugDescription.utf8), "public.plain-text")]) }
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
        // It has nothing that lies under a menu or a sheet, unless it is asked of that itself.
        do { let s = try find(); return app.look(front: true).map(way.found).flatMap { $0.count == 1 ? $0[0] : nil } ?? s } catch { throw XCUIError(why: (error as? Trouble)?.words ?? "\(error)") }
    }
    public var exists: Bool {
        guard let root = app.look() else { return false }
        say("Checking existence of `\(words)`")
        return !way.found(root).isEmpty
    }
    public var isHittable: Bool { (try? find()).map { app.hit($0) != nil } ?? false }
    /// Waits as long as it says for something of it, which is told of once a second.
    private func wait(_ most: TimeInterval, _ predicate: String, _ look: String, _ f: () -> Bool) -> Bool {
        let begun = ProcessInfo.processInfo.systemUptime
        var told = -1, first = true
        let did = until(most) {
            let is_ = f(), second = Int(ProcessInfo.processInfo.systemUptime - begun)
            if is_ || second > told { told = second; _step("Checking `Expect predicate `\(predicate)` for object \(words)`") { _step("\(look) \(look.hasSuffix("the") ? words : "`\(words)`")") } }
            if !is_ { first = false }
            return is_
        }
        // What comes as something moves is there when that is over.
        if did, !first { app.settle(aloud: false) }
        return did
    }
    private func until(_ most: TimeInterval, _ f: () -> Bool) -> Bool {
        let end = ProcessInfo.processInfo.systemUptime + most
        while true {
            if f() { return true }
            if ProcessInfo.processInfo.systemUptime >= end { return false }
            app.stir(0.1)
        }
    }
    @discardableResult public func waitForExistence(timeout: TimeInterval) -> Bool { _step("Waiting \(String(format: "%.1f", timeout))s for \(words) to exist") { wait(timeout, "existsNoRetry == 1", "Checking existence of") { isThere } } }
    @discardableResult public func waitForNonExistence(timeout: TimeInterval) -> Bool { _step("Waiting \(String(format: "%.1f", timeout))s for \(words) to not exist") { wait(timeout, "existsNoRetry == 0", "Checking existence of") { !isThere } } }
    /// Until then it may be missing; the test fails if it still is at the end.
    @discardableResult public func wait<V: Equatable>(for path: KeyPath<XCUIElement, V>, toEqual v: V, timeout: TimeInterval) -> Bool {
        func has() -> Bool {
            isQuiet = true
            defer { isQuiet = false }
            switch path as AnyKeyPath {
            case \XCUIElement.exists: return isThere as? V == v
            case \XCUIElement.isHittable: return (now.map { app.hit($0) != nil } ?? false) as? V == v
            default: return isThere && self[keyPath: path] == v
            }
        }
        return wait(timeout, "BLOCKPREDICATE(\(String(format: "0x%lx", Int(bitPattern: Unmanaged.passUnretained(self).toOpaque()))))", "Find the", has) || self[keyPath: path] == v
    }
    public override func value(forKey key: String) -> Any? {
        switch key {
        case "exists", "existsNoRetry": return NSNumber(value: exists)
        case "hittable", "isHittable": return NSNumber(value: isHittable)
        default: return now?.value(forKey: key)
        }
    }
    public override var description: String { words }
    public override var debugDescription: String {
        guard let root = app.look() else { return "Application \(app.name) is not running" }
        guard let one = way.found(root).first else { return way.lacks(root) }
        return one.whole + "Query chain:\n →" + way.chain(root, app.words, hollow: one.up != nil)
    }

    // MARK: Fingers and keys

    /// Something that is done to it, as Xcode's does it: once the app is at rest, and nothing lies over it. What can't be done though it is there is
    /// tried three times. `reads`: for what it is done with, more is to be known of it than where it is, and a failure says that.
    func act(_ words: String, reads: Bool = false, _ f: (Seen) throws -> Void) {
        let trouble: Trouble? = _step(words) {
            var left = 2
            while true {
                do {
                    if left == 2 { try once(f) } else { try _step("Retrying `\(words)` (attempt #\(3 - left))") { try once(f) } }
                    return nil
                } catch let t as Trouble {
                    guard left > 0, t.kind == .closed || t.kind == .event else { return t }
                    if t.kind == .event { app.stir(1) }
                    left -= 1
                } catch { return Trouble(.event, "\(error)") }
            }
        }
        func low(_ s: String) -> String { s.prefix(1).lowercased() + s.dropFirst() }
        guard let t = trouble else { return }
        fail(t, t.kind == .closed || t.kind == .event ? low(t.words) : "\(t.kind == .missing && reads ? "get matching snapshot" : low(words)): \(t.words)")
    }
    private func once(_ f: (Seen) throws -> Void) throws {
        app.settle()
        var s = try find(once: true)
        if try Monitors.clear(self, s), let again = now { s = again }
        do { try _step("Synthesize event") { try f(s) } } catch { if (error as? Trouble)?.kind == .event { app.settle() }; throw error }
        app.settle()
    }
    /// Where a finger goes. What lies outside of what is seen of a list is brought there.
    private func point(_ s: Seen) throws -> CGPoint {
        if let p = app.hit(s) { return p }
        if app.reveal(s) {
            app.settle(aloud: false)
            if let again = now, let p = app.hit(again) { return p }
        } else if s.frame.isEmpty || !s.frame.intersects(app.room) {
            // No list has it: no finger gets there.
            let why = "Error kAXErrorFailure performing AXAction kAXScrollToVisibleAction on element AX element pid: \(app.process), elementOrHash.elementID: \(s.at)"
            throw Trouble(.event, "Failed to scroll to visible (by AX action) \(s.line()), error: \(why). (Underlying Error: \(why))")
        }
        return CGPoint(x: s.frame.midX, y: s.frame.midY)
    }
    public func coordinate(withNormalizedOffset o: CGVector) -> XCUICoordinate { XCUICoordinate(self, o, .zero) }
    open func tap() { act("Tap \(words)") { app.tap(try point($0)) } }
    open func doubleTap() { act("Double tap \(words)") { app.tap(try point($0), times: 2) } }
    open func twoFingerTap() { act("Two finger tap \(words)") { app.tap(try point($0), fingers: 2, in: $0.frame.intersection(app.room)) } }
    open func tap(withNumberOfTaps n: Int, numberOfTouches: Int) { act("Tap \(words) \(n) time\(n == 1 ? "" : "s") with \(numberOfTouches) finger\(numberOfTouches == 1 ? "" : "s")") { app.tap(try point($0), times: n, fingers: numberOfTouches, in: $0.frame.intersection(app.room)) } }
    open func press(forDuration d: TimeInterval) { act("Press \(words) for \(d) seconds") { app.press(try point($0), for: d) } }
    open func press(forDuration d: TimeInterval, thenDragTo to: XCUIElement) { press(forDuration: d, thenDragTo: to, withVelocity: .default, thenHoldForDuration: 0) }
    open func press(forDuration d: TimeInterval, thenDragTo to: XCUIElement, withVelocity v: XCUIGestureVelocity, thenHoldForDuration hold: TimeInterval) {
        act(v.dragging(words, d, to.words, hold), reads: true) {
            let r = to.frame
            app.drag(try point($0), to: CGPoint(x: r.midX, y: r.midY), after: d, speed: v.drags, then: hold)
        }
    }
    private func swipe(_ where_: String, _ x: CGFloat, _ y: CGFloat, _ v: XCUIGestureVelocity) {
        act("Swipe \(where_) \(words)") { s in
            // Two hundred points about the middle of what is seen of it, or all of it but five at each end
            let r = s.frame.intersection(app.room), far = CGPoint(x: x * max(0, min(200, r.width - 10)) / 2, y: y * max(0, min(200, r.height - 10)) / 2)
            app.drag(CGPoint(x: r.midX - far.x, y: r.midY - far.y), to: CGPoint(x: r.midX + far.x, y: r.midY + far.y), after: 0, speed: v.swipes, then: 0, swipes: true)
        }
    }
    open func swipeUp() { swipeUp(velocity: .default) }
    open func swipeDown() { swipeDown(velocity: .default) }
    open func swipeLeft() { swipeLeft(velocity: .default) }
    open func swipeRight() { swipeRight(velocity: .default) }
    open func swipeUp(velocity v: XCUIGestureVelocity) { swipe("up", 0, -1, v) }
    open func swipeDown(velocity v: XCUIGestureVelocity) { swipe("down", 0, 1, v) }
    open func swipeLeft(velocity v: XCUIGestureVelocity) { swipe("left", -1, 0, v) }
    open func swipeRight(velocity v: XCUIGestureVelocity) { swipe("right", 1, 0, v) }
    open func pinch(withScale s: CGFloat, velocity: CGFloat) {
        act("Pinch with scale \(String(format: "%g", Double(s))), velocity \(String(format: "%g", Double(velocity))) in \(words)") { if let wrong = app.pinch($0.frame.intersection(app.room), s, velocity) { _fail("Failed to synthesize event: \(wrong)") } }
    }
    open func rotate(_ angle: CGFloat, withVelocity v: CGFloat) {
        act("Rotate \(String(format: "%g", Double(angle))) radians, velocity \(String(format: "%g", Double(v))) in \(words)") { app.turn($0.frame.intersection(app.room), angle, v) }
    }
    /// Somebody writes in it, or in something that is in it.
    private func isWrittenIn(_ s: Seen) -> Bool {
        if s.hasKeys { return true }
        _step("Get number of matches for: Elements containing elements matching predicate 'hasKeyboardFocus == 1'")
        var does = false
        s.walk { if $0.hasKeys { does = true } }
        return does
    }
    open func typeText(_ text: String) {
        act("Type '\(text)' into \(words)", reads: true) { s in
            if isWrittenIn(s), app.type(text) { return }
            let why = "Neither element nor any descendant has keyboard focus. Event dispatch snapshot: \(s.line(hollow: true))\nElement debug description:\n\(debugDescription)"
            _step("Failed: \(why)")
            throw Trouble(.event, "Synthesize event: \(why)")
        }
    }
    open func typeKey(_ key: XCUIKeyboardKey, modifierFlags held: KeyModifierFlags) {
        act("Type \(key.words) with \(held.isEmpty ? "no modifiers" : "modifiers \(held.words)")", reads: true) { _ in app.key(key, held) }
    }
    open func typeKey(_ key: String, modifierFlags held: KeyModifierFlags) { typeKey(XCUIKeyboardKey(rawValue: key), modifierFlags: held) }
    /// Keys that are typed meanwhile are typed with them.
    open class func perform(withKeyModifiers held: KeyModifierFlags, block: () -> Void) {
        _step("Perform with modifiers \(held.words)") {
            _step("Set modifier keys")
            let was = XCUIApplication.held
            XCUIApplication.held = was.union(held)
            defer { XCUIApplication.held = was }
            block()
            _step("Restore modifier keys")
        }
    }
    /// A phone has no mouse.
    private func point() { _fail("Pointer events are not supported for this device.") }
    open func click() { point() }
    open func click(forDuration d: TimeInterval, thenDragTo to: XCUIElement) { point() }
    open func click(forDuration d: TimeInterval, thenDragTo to: XCUIElement, withVelocity v: XCUIGestureVelocity, thenHoldForDuration hold: TimeInterval) { point() }
    open func doubleClick() { point() }
    open func rightClick() { point() }
    open func hover() { point() }
    open func scroll(byDeltaX x: CGFloat, deltaY y: CGFloat) { point() }
    /// The thumb goes there, as a finger brings it.
    open func adjust(toNormalizedSliderPosition to: CGFloat) {
        act("Set normalized position of \(words) to \(String(format: "%.2f", Double(to)))", reads: true) { s in
            guard s.elementType == .slider else { return _XCTException("Can only adjust position of slider elements, not valid for \(words).", "NSInvalidArgumentException") }
            app.slide(s, to: to)
        }
    }
    open var normalizedSliderPosition: CGFloat { now.flatMap { app.part(of: $0) } ?? 0 }
    open func adjust(toPickerWheelValue v: String) {
        act("Set value of \(words) to \(v)", reads: true) { s in
            guard s.elementType == .pickerWheel else { return _XCTException("-[XCUIElement(XCUIElementTypePickerWheel) adjustToPickerWheelValue:]_block_invoke can only be called with elements of type XCUIElementTypePickerWheel, not valid for \(words).", "NSInvalidArgumentException") }
            if !app.turnWheel(s, to: v) { _fail("Failed to adjust \(words) to picker wheel value '\(v)'") }
        }
    }
    public func screenshot() -> XCUIScreenshot {
        if way.isApp { _step("Find the \(words)"); return app.picture("Screenshot of \(words)").app() }
        _step("Checking existence of `\(words)`")
        let all = app.picture("Screenshot of \(words)")
        return (try? find()).map { all.part($0.frame) } ?? all
    }
}
extension Way { var isApp: Bool { if case .app = self { return true }; return false } }
struct XCUIError: Error, CustomStringConvertible, LocalizedError, CustomNSError {
    let why: String
    static var errorDomain: String { "com.apple.dt.xctest.ui-testing.error" }
    var errorCode: Int { 10008 }
    var description: String { why }
    var errorDescription: String? { why }
}

/// A point that is known by an element: it is where that is when a finger goes there.
@MainActor @preconcurrency public final class XCUICoordinate: NSObject, NSCopying {
    public let referencedElement: XCUIElement
    private let part: CGVector, more: CGVector
    init(_ e: XCUIElement, _ p: CGVector, _ m: CGVector) { (referencedElement, part, more) = (e, p, m) }
    public nonisolated func copy(with zone: NSZone? = nil) -> Any { self }
    public func withOffset(_ o: CGVector) -> XCUICoordinate { XCUICoordinate(referencedElement, part, CGVector(dx: more.dx + o.dx, dy: more.dy + o.dy)) }
    public var screenPoint: CGPoint { let r = referencedElement.frame; return CGPoint(x: r.minX + r.width * part.dx + more.dx, y: r.minY + r.height * part.dy + more.dy) }
    private var app: XCUIApplication { referencedElement.app }
    private func touch(_ words: String, _ f: (CGPoint) -> Void) { referencedElement.act(words, reads: true) { _ in f(screenPoint) } }
    public override var description: String {
        "\(referencedElement)" + String(format: "[%.2f, %.2f]", Double(part.dx), Double(part.dy)) + (more == .zero ? "" : String(format: " -> (%.1f, %.1f)", Double(more.dx), Double(more.dy)))
    }
    public func tap() { touch("Tap \(self)") { app.tap($0) } }
    public func doubleTap() { touch("Double tap \(self)") { app.tap($0, times: 2) } }
    public func press(forDuration d: TimeInterval) { touch("Press \(self) for \(d) seconds") { app.press($0, for: d) } }
    public func press(forDuration d: TimeInterval, thenDragTo to: XCUICoordinate) { press(forDuration: d, thenDragTo: to, withVelocity: .default, thenHoldForDuration: 0) }
    public func press(forDuration d: TimeInterval, thenDragTo to: XCUICoordinate, withVelocity v: XCUIGestureVelocity, thenHoldForDuration hold: TimeInterval) { touch(v.dragging("\(self)", d, "\(to)", hold)) { app.drag($0, to: to.screenPoint, after: d, speed: v.drags, then: hold) } }
    private func point() { _fail("Pointer events are not supported for this device.") }
    public func click() { point() }
    public func click(forDuration d: TimeInterval, thenDragTo to: XCUICoordinate) { point() }
    public func click(forDuration d: TimeInterval, thenDragTo to: XCUICoordinate, withVelocity v: XCUIGestureVelocity, thenHoldForDuration hold: TimeInterval) { point() }
    public func doubleClick() { point() }
    public func rightClick() { point() }
    public func hover() { point() }
    public func scroll(byDeltaX x: CGFloat, deltaY y: CGFloat) { point() }
}
extension XCUIGestureVelocity {
    func dragging(_ what: String, _ d: TimeInterval, _ to: String, _ hold: TimeInterval) -> String { "Press \(what) for \(d) seconds, drag to \(to) with velocity of \(String(format: "%.2f", Double(drags))) pixels per second, and then hold for \(hold) seconds" }
}
extension XCUIElement.KeyModifierFlags {
    /// As a step has them: `'⇧' (0x02)`
    var words: String { "'" + [(Self.capsLock, "⇪"), (.function, "fn"), (.control, "⌃"), (.option, "⌥"), (.shift, "⇧"), (.command, "⌘")].filter { contains($0.0) }.map(\.1).joined() + "' " + String(format: "(0x%02lx)", Int(rawValue)) }
}
extension XCUIKeyboardKey {
    /// As a step has it: `'a' key`, or for one with a name `'⌫' key (XCUIKeyboardKeyDelete)`
    var words: String {
        if let (sign, name) = Self.signs[rawValue] { return "'\(sign)' key (XCUIKeyboardKey\(name))" }
        if let n = rawValue.unicodeScalars.first?.value, rawValue.unicodeScalars.count == 1, (0xF704...0xF716).contains(n) { return "'F\(n - 0xF703)' key (XCUIKeyboardKeyF\(n - 0xF703))" }
        return "'\(rawValue)' key"
    }
    private static let signs: [String: (String, String)] = [Self.delete.rawValue: ("⌫", "Delete"), Self.return.rawValue: ("↩", "Return"), Self.enter.rawValue: ("⌤", "Enter"), Self.tab.rawValue: ("⇥", "Tab"), Self.space.rawValue: (" ", "Space"), Self.escape.rawValue: ("⎋", "Escape"), Self.upArrow.rawValue: ("↑", "UpArrow"), Self.downArrow.rawValue: ("↓", "DownArrow"), Self.leftArrow.rawValue: ("←", "LeftArrow"), Self.rightArrow.rawValue: ("→", "RightArrow"), Self.forwardDelete.rawValue: ("⌦", "ForwardDelete"), Self.home.rawValue: ("↖", "Home"), Self.end.rawValue: ("↘", "End"), Self.pageUp.rawValue: ("⇞", "PageUp"), Self.pageDown.rawValue: ("⇟", "PageDown"), Self.clear.rawValue: ("⌧", "Clear"), Self.help.rawValue: ("?⃝", "Help")]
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
    var swipes: CGFloat { points(750, 1000, 1250) }
}
@_foreign public struct XCUIKeyboardKey: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(_ rawValue: String) { self.rawValue = rawValue }
    public static let delete = Self(rawValue: "\u{7F}"), `return` = Self(rawValue: "\r"), enter = Self(rawValue: "\u{3}"), tab = Self(rawValue: "\t"), space = Self(rawValue: " "), escape = Self(rawValue: "\u{1B}"), upArrow = Self(rawValue: "\u{2191}"), downArrow = Self(rawValue: "\u{2193}"), leftArrow = Self(rawValue: "\u{2190}"), rightArrow = Self(rawValue: "\u{2192}"), forwardDelete = Self(rawValue: "\u{F728}"), home = Self(rawValue: "\u{F729}"), end = Self(rawValue: "\u{F72B}"), pageUp = Self(rawValue: "\u{F72C}"), pageDown = Self(rawValue: "\u{F72D}"), clear = Self(rawValue: "\u{F739}"), help = Self(rawValue: "\u{F746}"), capsLock = Self(rawValue: "\u{F880}"), shift = Self(rawValue: "\u{F881}"), control = Self(rawValue: "\u{F882}"), option = Self(rawValue: "\u{F883}"), command = Self(rawValue: "\u{F884}"), rightShift = Self(rawValue: "\u{F885}"), rightControl = Self(rawValue: "\u{F886}"), rightOption = Self(rawValue: "\u{F887}"), rightCommand = Self(rawValue: "\u{F888}"), secondaryFn = Self(rawValue: "\u{F889}")
    public static let F1 = Self(rawValue: "\u{F704}"), F2 = Self(rawValue: "\u{F705}"), F3 = Self(rawValue: "\u{F706}"), F4 = Self(rawValue: "\u{F707}"), F5 = Self(rawValue: "\u{F708}"), F6 = Self(rawValue: "\u{F709}"), F7 = Self(rawValue: "\u{F70A}"), F8 = Self(rawValue: "\u{F70B}"), F9 = Self(rawValue: "\u{F70C}"), F10 = Self(rawValue: "\u{F70D}"), F11 = Self(rawValue: "\u{F70E}"), F12 = Self(rawValue: "\u{F70F}")
    public static let F13 = Self(rawValue: "\u{F710}"), F14 = Self(rawValue: "\u{F711}"), F15 = Self(rawValue: "\u{F712}"), F16 = Self(rawValue: "\u{F713}"), F17 = Self(rawValue: "\u{F714}"), F18 = Self(rawValue: "\u{F715}"), F19 = Self(rawValue: "\u{F716}")
}
