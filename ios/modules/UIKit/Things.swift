@_spi(Modules) import Accessibility
import CoreGraphics
@_spi(Modules) import Foundation

// What a test of the interface finds on the screen: each view and element with its kind, its words and its place, one in the
// other as Xcode's tests have them. It is made when somebody asks.

/// The kinds of `XCUIElement.ElementType` that something here is.
@_spi(Modules) public enum Kind: UInt {
    case other = 1, application = 2, window = 4, sheet = 5, alert = 7, button = 9, keyboard = 19, key = 20, navigationBar = 21, tabBar = 22, toolbar = 24, table = 26, collectionView = 32, slider = 33, pageIndicator = 34, progressIndicator = 35, activityIndicator = 36, segmentedControl = 37, picker = 38, pickerWheel = 39, `switch` = 40, link = 42, image = 43, searchField = 45, scrollView = 46, staticText = 48, textField = 49, secureTextField = 50, datePicker = 51, textView = 52, menuItem = 54, map = 57, webView = 58, popover = 18, colorWell = 67, cell = 75, stepper = 79
}
/// What an element says of itself only to a test.
@_spi(Modules) public struct AskedPart {
    public var kind: Kind?
    /// What is in it, when that isn't what VoiceOver goes through
    public var inside: [NSObject]?
    /// What is in it goes by where it is, and not by who made it first.
    public var byPlace = false
    public var frame: CGRect?
    /// What is told right before all that fills a window, and isn't in it
    public var before: [NSObject]?
    /// The name of its picture, for one that has no identifier
    public var symbol: String?
    public var placeholder: String?
    /// Somebody writes in it.
    public var hasFocus = false
    /// What the keys of a keyboard would go to first, as a page of the web tells of all that is in it
    public var isFocused = false
    /// Something else of what has it is over its middle.
    public var isCovered = false
    /// Where a finger goes for it, when that isn't its middle
    public var point: CGPoint?
    /// How far along it is, of a slider
    public var along: CGFloat?
    /// It is on though what it is in is off.
    public var isOn = false
    /// Its line is read from the right.
    public var isTurned: Bool?
    /// In a row of a list it is as large as the row.
    public var fillsRow = false
    /// It lies beside what it is a part of, which has the identifier that was given to both.
    public var isBeside = false
    /// It stays what it is, whatever an app says of it: a name, a trait or a group around it is of this one, and what is in it is still found.
    public var isLone = false
    /// How far what is in it is moved aside, and what comes after its scroll bars
    var aside: CGFloat = 0, after: [NSObject] = []
    public init(_ k: Kind? = nil, _ inside: [NSObject]? = nil, byPlace: Bool = false, frame: CGRect? = nil, symbol: String? = nil) { (kind, self.inside, self.byPlace, self.frame, self.symbol) = (k, inside, byPlace, frame, symbol) }
}
/// An element that only a test finds: there is no view for it.
final class AskedPiece: UIAccessibilityElement {
    private var own: AskedPart
    override var part: AskedPart? { own }
    /// The same, with something else in it
    func holds(_ inside: [NSObject]) -> AskedPiece { own.inside = inside; return self }
    /// The same, without a place
    func nowhere() -> AskedPiece { own.frame = .zero; return self }
    convenience init(_ of: UIView, _ k: Kind, _ frame: CGRect, in inside: [NSObject]) { self.init(of, k, nil, frame, in: inside) }
    init(_ of: UIView, _ k: Kind, _ label: String?, value: String? = nil, name: String? = nil, _ frame: CGRect? = nil, in inside: [NSObject] = [], byPlace: Bool = false, enabled: Bool = true, selected: Bool = false, point: CGPoint? = nil, isOn: Bool = false) {
        var p = AskedPart(k, inside, byPlace: byPlace, frame: of.convert(frame ?? of.bounds, to: nil))
        (p.point, p.isOn) = (point, isOn)
        own = p
        super.init(accessibilityContainer: of)
        (accessibilityLabel, accessibilityValue, accessibilityIdentifier) = (label, value, name)
        if !enabled { accessibilityTraits.insert(.notEnabled) }
        if selected { accessibilityTraits.insert(.selected) }
    }
}
/// A view that SwiftUI's things are in
@_spi(Modules) public protocol AskedHost: UIView {}
@_spi(Modules) public enum Asked {
    /// A test asks, not somebody who hears the screen: what things are in is told too.
    @MainActor public static var isOn = false
    /// Another process asks, which finds all that Apple's puts around the things of an app too, though nobody sees or hears it.
    @MainActor public static var isDeep = false
    /// What lies under a menu or a sheet, or beside what takes all of one's attention, is told too. Whoever looks for an element finds it there;
    /// only a snapshot is without it.
    @MainActor static var seesBelow = false
    /// What a test of the interface would find: how deep it is, its kind, what it says, where it is, what the app calls it and its value
    @MainActor public static func tree() -> [(depth: Int, kind: Kind, label: String, frame: CGRect, name: String, value: String)] {
        var out: [(depth: Int, kind: Kind, label: String, frame: CGRect, name: String, value: String)] = []
        func go(_ t: Thing, _ d: Int) { out.append((d, t.kind, t.label, t.frame, t.identifier, t.value ?? "")); for k in t.kids { go(k, d + 1) } }
        go(Thing.whole(), 0)
        return out
    }
}

@MainActor final class Thing {
    var who: NSObject
    var before: [Thing] = []
    var kind = Kind.other, identifier = "", label = "", title = "", value: String?, placeholder: String?, frame = CGRect.zero, isEnabled = true, isSelected = false, hasFocus = false, isFocused = false, isTurned = false, isTwin = false, kids: [Thing] = []
    /// Where its window begins.
    private var corner = CGPoint.zero
    init(_ w: NSObject) { who = w }

    /// Those of a window are found in it, and told by where they are on the screen.
    private static func all(_ w: UIWindow) -> [Thing] { of(w, true).map { $0.moved(w.frame.origin) } }
    private func moved(_ by: CGPoint) -> Thing {
        guard by != .zero else { return self }
        (corner, frame, kids) = (by, frame.offsetBy(dx: by.x, dy: by.y), kids.map { $0.moved(by) })
        return self
    }
    static func whole() -> Thing {
        Asked.seesBelow = true
        defer { Asked.seesBelow = false }
        return app()
    }
    static func app() -> Thing {
        (Asked.isOn, AccessibilityRequest.asked) = (true, .automation)
        defer { (Asked.isOn, AccessibilityRequest.asked) = (false, nil) }
        let t = Thing(UIApplication.shared), info = Bundle.main
        (t.kind, t.frame) = (.application, UIScreen.main.bounds)
        t.label = info.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? info.object(forInfoDictionaryKey: "CFBundleName") as? String ?? ""
        // What the app has over the keys is in a window of its own before theirs, which is there without it too.
        func over() -> Thing { let w = Thing(UIApplication.shared); (w.kind, w.frame) = (.window, t.frame); w.kids = Keyboard.over.map { of($0, true) } ?? []; return w }
        let seen = UIWindow.seen.filter { !($0 is Board.Pane) }
        if Asked.isDeep {
            // That of the effects is over the app's usual windows, and under what it has over those.
            let own = seen.filter { $0 !== Keyboard.window }
            t.kids = own.filter { $0.windowLevel.rawValue < 10 }.flatMap { all($0) } + (Shells.hasEffects ? [Shells.effects(t.frame)] : []) + own.filter { $0.windowLevel.rawValue >= 10 }.flatMap { all($0) } + seen.filter { $0 === Keyboard.window }.flatMap { all($0) }
            return t.deepened()
        }
        t.kids = seen.flatMap { ($0 === Keyboard.window && !$0.isHidden ? [over()] : []) + all($0) }
        // What points at something comes with a window of its own, which has nothing, and so does a menu.
        if Menus.now?.isWhole == true { let w = Thing(UIApplication.shared), a = Thing(UIApplication.shared), b = Thing(UIApplication.shared); (w.kind, w.frame, a.frame, b.frame, a.kids, w.kids) = (.window, t.frame, t.frame, t.frame, [b], [a]); t.kids.append(w) }
        if UIWindow.seen.contains(where: { $0.subviews.contains { ($0 as? Stage)?.points == true } }) { let w = Thing(UIApplication.shared); (w.kind, w.frame) = (.window, t.frame); t.kids.append(w) }
        return t
    }
    /// A row by itself, in its own room
    static func told(of c: UITableViewCell) -> Thing {
        ground = c
        defer { ground = nil }
        return of(c, true).first ?? Thing(c)
    }
    private static weak var ground: UIView?
    /// The phone's own: what it asks over the app
    static func board() -> Thing {
        if Board.banner != nil, Board.pane == nil { unready("what a test finds of a notification's banner in com.apple.springboard") }
        Asked.isOn = true
        defer { Asked.isOn = false }
        let t = Thing(UIApplication.shared)
        (t.kind, t.frame, t.label) = (.application, UIScreen.main.bounds, " ")
        t.kids = Board.pane.map { of($0, true) } ?? []
        // What keeps the camera and the like has its own names for what it asks, and each of its buttons has another one in it.
        if let name = Board.service {
            func go(_ t: Thing) {
                if t.kind == .alert { t.identifier = name + "-alert" }
                guard t.kind == .button else { return t.kids.forEach(go) }
                t.identifier = answer(t.label)
                let inner = Thing(t.who)
                (inner.kind, inner.identifier, inner.label, inner.frame) = (t.kind, t.identifier, t.label, t.frame)
                t.kids = [inner]
            }
            go(t)
        }
        return t
    }
    private static func inWindow(_ o: NSObject) -> CGRect { let c = ((o as? UIAccessibilityElement)?.accessibilityContainer as? UIView)?.window?.frame.origin ?? .zero; return o.accessibilityFrame.offsetBy(dx: -c.x, dy: -c.y) }
    /// What one of its buttons is found by
    private static func answer(_ title: String) -> String { Board.mark(title) ?? title }
    private static func isGone(_ o: NSObject) -> Bool { o.accessibilityElementsHidden || (o as? UIView).map { $0.isHidden || $0.alpha < 0.01 } == true }
    /// It, or what is in it where it is nothing by itself.
    static func of(_ o: NSObject, _ enabled: Bool) -> [Thing] {
        if let r = o as? FarRow { return [r.now(isNext: r.isNext)] }
        guard !isGone(o) else { return [] }
        let t = Thing(o), view = o as? UIView, part = (o as? UIResponder)?.part, traits = o.accessibilityTraits, reads = o.isAccessibilityElement
        t.kind = part?.kind ?? kind(view, traits, reads)
        t.frame = part?.frame ?? (view.map { v in v.window.map { v.convert(v.bounds, to: $0) } ?? ground.map { v.convert(v.bounds, to: $0) } ?? v.frame } ?? inWindow(o))
        t.identifier = (o as? any UIAccessibilityIdentification)?.accessibilityIdentifier ?? part?.symbol ?? ""
        t.isEnabled = part?.isOn == true || enabled && !traits.contains(.notEnabled) && (o as? UIControl)?.isEnabled != false && !((o as? UITextView)?.isUserInteractionEnabled == false)
        t.isSelected = traits.contains(.selected)
        if reads || part?.kind != nil || t.kind != .other {
            // What only keeps two words together isn't told.
            t.label = (o.accessibilityLabel ?? "").replacingOccurrences(of: "\u{2060}", with: "")
            t.value = o.accessibilityValue.flatMap { $0.isEmpty ? nil : $0 }
        }
        (t.placeholder, t.hasFocus, t.isFocused) = (part?.placeholder, part?.hasFocus == true, part?.isFocused == true)
        switch o {
        case let s as UISwitch: t.frame.size.width = max(63, s.bounds.width)
        case let f as UITextField where f.isSecureTextEntry: (t.placeholder, t.hasFocus, t.label) = (f.placeholder, f.isFirstResponder, ""); t.value = (f.text ?? "").isEmpty ? nil : String(repeating: "•", count: f.text!.count)
        case is UISearchTextField: break
        case let f as UITextField: (t.placeholder, t.hasFocus) = (f.placeholder, f.isFirstResponder); if (f.text ?? "").isEmpty { t.value = nil }; if t.label == t.placeholder || t.label == f.text { t.label = "" }
        case let i as UIImageView: if t.identifier.isEmpty { t.identifier = i.image?.accessibilityIdentifier ?? "" }; if t.label.isEmpty { t.label = i.image?.accessibilityLabel ?? "" }
        case let a as UITextView: t.hasFocus = a.isFirstResponder; if a.isField { if a.text.isEmpty { t.placeholder = t.label }; t.label = "" } else if t.label == a.text { t.label = "" }; if t.value == nil, !a.text.isEmpty { t.value = a.text }
        case let l as UITableView: if t.label.isEmpty, l.isBare { t.label = String(system: "Empty list") }
        default: break
        }
        // A field that somebody writes in has the focus too in a question of the system's, and nowhere else.
        if t.hasFocus, let v = view, sequence(first: v, next: \.superview).contains(where: { $0 is QuestionView }) { t.isFocused = true }
        var over: [NSObject]?
        if Asked.seesBelow {} else if let w = view as? UIWindow, let i = w.subviews.lastIndex(where: { ($0 as? Stage)?.hidesBelow == true || ($0 as? MenuStage)?.isWhole == true || ($0.next as? UIViewController)?.hidesAll == true }) { over = Array(w.subviews[i...]) }
        // What an app says takes all of one's attention hides those beside it.
        else if part?.inside == nil, let v = view?.subviews.last(where: { $0.accessibilityViewIsModal && !isGone($0) }) { over = [v] }
        let inside = over ?? part?.inside ?? (reads && !(view is UITextField) ? (view is UIButton || view is UIScrollView ? view!.subviews.filter { !(view is UIButton && ($0 is UIActivityIndicatorView || ($0 as? UIImageView).map { $0.image?.symbolName == nil || (view as! UIButton).configuration == nil || (view as! UIButton).currentTitle == nil } == true)) } as [NSObject] : []) : ((o.automationElements ?? o.accessibilityElements) as? [NSObject] ?? view?.subviews ?? []))
        // The words of a button that is off aren't.
        t.kids = inside.flatMap { of($0, t.isEnabled || enabled && (o is UIButton || (o as? UIResponder)?.standsFor is UIMenuElement)) }
        // Measured: a second piece of glass in what stands on one, if it has a colour, and something as large as the window under all of it while a menu is open.
        if let view, Asked.isOn, view.isDye || view is UIWindow && Menus.now?.isWhole == true && Menus.now?.superview === view { let low = Thing(UIApplication.shared); low.frame = t.frame; t.kids.insert(low, at: 0) }
        t.isTurned = part?.isTurned ?? (view?.effectiveUserInterfaceLayoutDirection == .rightToLeft)
        if part?.byPlace ?? (view.map(isPlain) == true && !t.kids.contains { [.navigationBar, .tabBar, .toolbar].contains($0.kind) }) { sort(&t.kids, line: t.kind == .navigationBar ? 21 : view is UITableViewCell ? .infinity : 8); if t.kind == .navigationBar, let i = t.kids.firstIndex(where: { $0.identifier == "BackButton" }), i > 0 { t.kids.insert(t.kids.remove(at: i), at: 0) }; if part != nil, t.kids.contains(where: { $0.kind == .pageIndicator }) { t.kids = t.kids.filter { $0.kind != .pageIndicator } + t.kids.filter { $0.kind == .pageIndicator } } }
        // What comes over others has its colour in a view of its own, if it is UIKit's.
        if Asked.isDeep, let v = view, v.backgroundColor != nil, isPlain(v), (v.superview?.superview as? Stage)?.shown?.viewIfLoaded === v {
            let back = Thing(v)
            back.frame = t.frame
            t.kids.insert(back, at: 0)
        }
        if let by = part?.aside, by != 0 { t.kids.forEach { $0.move(by) } }
        if let s = view as? UIScrollView, t.kind != .pickerWheel {
            if Asked.isDeep, !(s is UITableView || s is UITextView || s.delegate is UIPageViewController) { t.fades(s) }
            if Asked.isDeep, let a = s as? UITextView, a.isFirstResponder { t.kids.insert(grips(a), at: 0) }
            t.bars(s)
        }
        if let after = part?.after { t.kids += after.flatMap { of($0, t.isEnabled) } }
        t.before = (part?.before ?? []).flatMap { of($0, t.isEnabled) }
        return [t]
    }
    /// A view that only keeps others, an app's own or not: those are read by where they lie, and not as they were put in.
    private static func isPlain(_ v: UIView) -> Bool {
        guard v.part == nil, v.accessibilityElements == nil, v.automationElements == nil, !(v is UIScrollView || v is UIControl || v is UIWindow) else { return false }
        if type(of: v) == UIView.self || type(of: v) == UIStackView.self { return true }
        let name = NSStringFromClass(type(of: v))
        return name.contains(".") && !name.hasPrefix("SwiftUI.")
    }
    private func move(_ by: CGFloat) { frame.origin.x += by; kids.forEach { $0.move(by) } }
    /// From the top to the bottom, and those of a line from one side to the other. A row of a table is one line, whatever it has over each other; one of SwiftUI's isn't.
    private static func sort(_ all: inout [Thing], line: CGFloat) {
        all.sort { goes($0, before: $1, line: line) }
    }
    static func goes(_ a: Thing, before b: Thing, line: CGFloat) -> Bool {
        // What scrolls begins where nothing covers it.
        func top(_ t: Thing) -> CGFloat { t.frame.minY + max(0, (t.who as? UIScrollView)?.adjustedContentInset.top ?? 0) }
        let over = top(a) - top(b), aside = a.isTurned && b.isTurned ? b.frame.minX - a.frame.minX : a.frame.minX - b.frame.minX
        // Of two that begin at one place, the lower one in height comes first, but not in a row.
        return abs(over) >= line ? over < 0 : abs(aside) > 1e-9 ? aside < 0 : abs(over) > 1e-9 ? over < 0 : line < .infinity && a.frame.height < b.frame.height - 0.01
    }
    private static func kind(_ v: UIView?, _ traits: UIAccessibilityTraits, _ reads: Bool) -> Kind {
        switch v {
        case is UIWindow: return .window
        case let l as UILabel: return l.isPressed ? .button : .staticText
        case is UIImageView: return .image
        case let f as UITextField: return f.isSecureTextEntry ? .secureTextField : .textField
        case let a as UITextView: return a.isField ? .textField : .textView
        case is UISwitch: return .switch
        case is UISlider: return .slider
        case is UIActivityIndicatorView: return .activityIndicator
        case is UIDatePicker: return .datePicker
        case is UIPickerView: return .picker
        case is UINavigationBar: return .navigationBar
        case is UIToolbar: return .toolbar
        case is UIButton: return .button
        default: break
        }
        guard reads else { return v is UIScrollView ? .scrollView : .other }
        if traits.contains(.toggleButton) { return .switch }
        for (trait, kind) in [(UIAccessibilityTraits.keyboardKey, Kind.key), (.link, .link), (.searchField, .searchField), (.button, .button), (.adjustable, .slider), (.staticText, .staticText), (.header, .staticText), (.image, .image)] where traits.contains(trait) { return kind }
        return v is UIScrollView ? .scrollView : .other
    }
    /// The bars that say how far a view has scrolled: Xcode's tests see each of them twice, but for those of tables and of text.
    private func bars(_ s: UIScrollView) {
        let i = s.insetsOfBars, size = s is UITextView && !s.isScrollEnabled ? s.bounds.size : s.contentSize, r = frame, room = CGSize(width: r.width - i.left - i.right, height: r.height - i.top - i.bottom)
        guard room.width > 0, room.height > 0 else { return }
        let turned = s.effectiveUserInterfaceLayoutDirection == .rightToLeft
        var isSecond = false
        func bar(_ name: String, across: Bool = false, _ full: CGFloat, _ long: CGFloat, _ room: CGFloat, _ at: CGFloat, _ place: CGRect, _ thumb: (CGFloat, CGFloat) -> CGRect = { _, _ in .zero }, short: CGFloat = 0, past: CGFloat = 0) {
            let t = Thing(s), pages = max(1, Int(full.rounded(.up))), left = long - room
            t.frame = place
            // The part of it that is seen, three points from its ends: as long as what is seen is of the whole. Until somebody scrolls it is as it was with nothing in it.
            if s.isPaper && left <= 0 || !(s is UITableView || s is UITextView) && !s.hasShownBars && (s.isRows || s is UICollectionView || (left > 0 || s.isOfSwiftUI) && s.adjustedContentInset == .zero) {
                // Rows that all fit under a large title are past their end by less. Measured.
                let size = s.isRows && !across && (left <= 0 || s.isSearched) && s.loose.top >= 52 ? max(7, max(place.width, place.height) - 6 - (r.height - i.top - i.bottom)) : 7, k = Thing(s)
                k.frame = thumb(max(place.width, place.height) - 3 - size + past, size)
                t.kids = [k]
            } else if left > 0 {
                // Past an end it gets shorter by as much as that is.
                let track = max(place.width, place.height) - 6 - short, out = max(0, -at, at - left), size = (max(out > 0 ? 7 : 36, max(36, track * room / long) - out) * 3).rounded() / 3, k = Thing(s)
                k.frame = thumb(((track - size) * max(0, min(1, at / left)) * 3).rounded() / 3 + 3, size)
                if k.frame.width > 0 { t.kids = [k] }
            } else {
                // What is smaller than its room is past its end where it begins: nowhere to scroll to is at the other end of the room.
                let track = max(place.width, place.height) - 6 - short, past = max(0, at - left), size = s is UITextView ? max(7, (max(36, track) - past).rounded(.up)) : max(7, track - past), k = Thing(s)
                k.frame = thumb(track - size + 3, size)
                if k.frame.width > 0 { t.kids = [k] }
            }
            t.label = name + ", " + String(system: "{0} pages", one: "{0} page", pages)
            let part = left > 0 ? max(0, min(1, at / left)) : 0
            // From right to left the beginning is at the right.
            t.value = String(systemPercent: Int(((across && turned ? 1 - part : part) * 100).rounded()))
            t.isTwin = isSecond
            kids.append(t)
        }
        // A sheet may be a little smaller than it is laid out.
        let (beside, under) = s.barRoom(), k = s.bounds.width > 0 ? r.width / s.bounds.width : 1, rows = s is UITableView || s is UITextView || s.isPaper
        for turn in 0..<(rows ? 1 : 2) {
            isSecond = turn == 1
            if s.showsVerticalScrollIndicator, size.height > 0 || s is UITableView || s.isPaper, (s as? UITextView)?.isField != true {
                let w = min(30 * k, r.width / 2), y = r.minY + beside.top * k
                // All of it is as far to the left of the bar as ever, be that outside of what it belongs to; that of a text is there altogether.
                let over = s.layer.isMirrored, x = over ? r.maxX - (beside.left + 6) * k : turned ? r.minX + (beside.left + (s is UITextView ? -6 : 3)) * k : r.maxX - (beside.right + 6) * k
                // That of rows that begin below the top of the screen doesn't heed the corners yet.
                let past = (s.isRows || s is UICollectionView) && s.convert(s.bounds, to: nil).minY > 0.5 ? max(0, beside.bottom - i.bottom) * k : 0
                bar(String(system: "Vertical scroll bar"), size.height / room.height, size.height + r.height - room.height, r.height, s.contentOffset.y + i.top, CGRect(x: over ? x : x + 3 * k - w, y: y, width: w, height: r.height - (beside.top + beside.bottom) * k), { CGRect(x: x, y: y + $0, width: 3 * k, height: $1) }, past: past)
            }
            if s.showsHorizontalScrollIndicator, size.width > 0 || s.isPaper {
                let short: CGFloat = under.right == 0 && s.showsVerticalScrollIndicator && (size.height > room.height || !(s is UITextView) && size.width > room.width) ? 3 : 0, x = r.minX + under.left * k, y = r.maxY - under.bottom * k
                bar(String(system: "Horizontal scroll bar"), across: true, size.width / room.width, size.width + r.width - room.width, r.width, s.contentOffset.x + i.left, CGRect(x: x, y: y - 3 * k - min(30 * k, r.height / 2), width: r.width - (under.left + under.right) * k, height: min(30 * k, r.height / 2)), { CGRect(x: x + (turned ? short : 0) + $0, y: y - 6 * k, width: $1, height: 3 * k) }, short: short)
            }
        }
    }

    // MARK: For who asks

    private var own: UIView? { who as? UIView ?? (who as? UIAccessibilityElement)?.accessibilityContainer as? UIView }
    /// How much room there is, which only a view knows: nothing that SwiftUI tells of without having a view for it, and no row of its lists.
    private func sizes(inRow: Bool) -> Int {
        let isView: Bool = switch kind {
        case .application, .key, .pickerWheel, .map: false
        case .cell: who is UIView
        case .window, .sheet, .alert, .keyboard, .navigationBar, .tabBar, .toolbar, .table, .collectionView, .pageIndicator, .picker, .searchField, .scrollView, .textField, .secureTextField, .datePicker, .textView, .stepper, .slider: true
        default: who is UIView || who is AskedPiece || kind == .other && !inRow && !who.isAccessibilityElement
        }
        guard isView else { return 0 }
        let t = own?.traitCollection ?? UIScreen.main.traitCollection
        return t.horizontalSizeClass.rawValue * 10 + t.verticalSizeClass.rawValue
    }
    /// What lies over it and waits for an answer: whose it is, its name, and the answer that only makes it go, by its identifier where it has one.
    var over: String {
        func words(_ whose: String, _ q: UIAlertController, _ id: String) -> String { let a = q.leaves, t = a?.title ?? ""; return [whose, id, q.title ?? "", whose == "board" ? Self.answer(t) : t, a?.style == .cancel ? "no" : ""].joined(separator: "\u{1F}") }
        if let q = Board.question { return words("board", q, Board.service.map { $0 + "-alert" } ?? "") }
        for w in UIWindow.seen.reversed() {
            guard let s = w.subviews.last(where: { ($0 as? Stage)?.way == .question }) as? Stage, let q = s.shown as? UIAlertController, q.preferredStyle == .alert else { continue }
            return own?.isDescendant(of: s) == true ? "" : words("alert", q, q.view.accessibilityIdentifier ?? "")
        }
        return ""
    }
    func write(_ depth: Int, _ out: inout [UInt8], _ all: inout [Thing], inRow: Bool = false) {
        all.append(self)
        func n(_ v: CGFloat) -> String { "\(Double(v))" }
        let marks = (isEnabled ? 1 : 0) | (isSelected ? 2 : 0) | (hasFocus ? 4 : 0) | (isFocused ? 8 : 0) | (isTwin ? 16 : 0)
        let words = ["\(depth)", "\(kind.rawValue)", "\(marks)", n(frame.minX), n(frame.minY), n(frame.width), n(frame.height), identifier, label, title, value.map { "s" + $0 } ?? "", placeholder.map { "s" + $0 } ?? "", "\(sizes(inRow: inRow))"]
        out += Array(words.joined(separator: "\u{1F}").utf8)
        out.append(0x1E)
        for k in kids { k.write(depth + 1, &out, &all, inRow: inRow || kind == .cell) }
    }
    /// Where a finger would be on it: its middle, or what shows of it.
    func hit() -> CGPoint? {
        if who is FarRow || part?.isCovered == true || kind == .image && ((who as? UIView)?.superview as? UISearchTextField)?.leftView === who { return nil }
        if let p = part?.point { return CGPoint(x: p.x + corner.x, y: p.y + corner.y) }
        let whole = UIScreen.main.bounds
        var seen = frame.intersection(whole)
        // What lies in something that scrolls shows only within that.
        var up = (who as? UIView)?.superview ?? (who as? UIAccessibilityElement)?.accessibilityContainer as? UIView
        while let v = up { if let s = v as? UIScrollView, s !== who { let i = s.coveredInset, r = s.convert(s.bounds, to: nil).offsetBy(dx: corner.x, dy: corner.y); seen = seen.intersection(CGRect(x: r.minX + i.left, y: r.minY + i.top, width: r.width - i.left - i.right, height: r.height - i.top - i.bottom)) }; up = v.superview }
        guard !seen.isNull, seen.width >= 1, seen.height >= 1 else { return nil }
        // A slider is touched on its thumb.
        if let k = part?.along ?? (who as? UISlider)?.along { let p = CGPoint(x: frame.minX + Thumb.middle(k, frame.width), y: seen.midY); return seen.contains(p) && isUnder(p) ? p : nil }
        let p = (who as? UIResponder)?.isAccessibilityElement == true && seen.contains(who.accessibilityActivationPoint) && part?.frame == nil ? who.accessibilityActivationPoint : CGPoint(x: seen.midX, y: seen.midY)
        return isUnder(p) ? p : nil
    }
    private var part: AskedPart? { (who as? UIResponder)?.part }
    /// Nothing of another window or sheet is over it there.
    private func isUnder(_ p: CGPoint) -> Bool {
        guard let own = who as? UIView ?? (who as? UIAccessibilityElement)?.accessibilityContainer as? UIView, let w = own.window else { return true }
        guard let top = UIWindow.under(p) else { return false }
        guard top === w, let found = w.hitTest(w.inside(p), with: nil) else { return false }
        return found === own || found.isDescendant(of: own) || own.isDescendant(of: found)
    }
    /// Brings it to where it is seen.
    func reveal() -> Bool {
        if let r = who as? FarRow { r.reveal(); return true }
        var up = (who as? UIView)?.superview ?? (who as? UIAccessibilityElement)?.accessibilityContainer as? UIView, did = false
        while let v = up {
            if let s = v as? UIScrollView {
                let r = s.convert(frame.offsetBy(dx: -corner.x, dy: -corner.y), from: nil), was = s.contentOffset
                s.scrollRectToVisible(r, animated: false)
                if s.contentOffset != was { did = true }
            }
            up = v.superview
        }
        return did
    }
    /// How far along a slider is
    var part_: CGFloat? { part?.along ?? (who as? UISlider)?.along ?? value.flatMap { $0.hasSuffix("%") ? Double($0.dropLast()).map { CGFloat($0 / 100) } : nil } }
    func turnWheel(to v: String) -> Bool {
        guard let w = who as? Wheel, let p = w.superview as? UIPickerView else { return false }
        return p.turn(w, to: v)
    }
}
