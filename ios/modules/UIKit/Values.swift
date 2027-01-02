@_exported import CoreGraphics
@_exported import CoreVideo
@_exported import QuartzCore
@_exported import CoreText
@_exported @_spi(Modules) import DeveloperToolsSupport
@_exported import UniformTypeIdentifiers
@_exported import UserNotifications
@_exported import CoreLocation
@_exported import ImageIO
@_exported import CoreImage
@_exported import Metal
@_exported import Security
@_exported import Symbols

// Colours, fonts, pictures and measures. The module is on the main actor by default; these aren't.

@_foreign public nonisolated enum UIUserInterfaceStyle: Int, Sendable { case unspecified, light, dark }
@_foreign public nonisolated enum UIUserInterfaceSizeClass: Int, Sendable { case unspecified, compact, regular }
@_foreign public nonisolated enum UIUserInterfaceIdiom: Int, Sendable { case unspecified = -1, phone, pad, tv, carPlay, mac = 5, vision }
@_foreign public nonisolated enum UIUserInterfaceLayoutDirection: Int, Sendable { case leftToRight, rightToLeft }
@_foreign public nonisolated enum UITraitEnvironmentLayoutDirection: Int, Sendable { case unspecified = -1, leftToRight, rightToLeft; init(_ d: UIUserInterfaceLayoutDirection) { self = d == .rightToLeft ? .rightToLeft : .leftToRight } }
@_foreign public nonisolated enum UIAccessibilityContrast: Int, Sendable { case unspecified = -1, normal, high }
/// What kind of list something is in
@_foreign public nonisolated enum UIListEnvironment: Int, Sendable { case unspecified, none, plain, grouped, insetGrouped, sidebar, sidebarPlain }
@_foreign public nonisolated enum UIUserInterfaceLevel: Int, Sendable { case unspecified = -1, base, elevated }
@_foreign public nonisolated enum UILegibilityWeight: Int, Sendable { case unspecified = -1, regular, bold }
@_foreign public nonisolated enum UIDisplayGamut: Int, Sendable { case unspecified = -1, SRGB, P3 }

@_foreign public nonisolated struct UIContentSizeCategory: NamedText, Hashable, Sendable, Comparable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    private init(_ s: String) { rawValue = "UICTContentSizeCategory\(s)" }
    public static let unspecified = Self(rawValue: "_UICTContentSizeCategoryUnspecified"), extraSmall = Self("XS"), small = Self("S"), medium = Self("M"), large = Self("L"), extraLarge = Self("XL"), extraExtraLarge = Self("XXL"), extraExtraExtraLarge = Self("XXXL")
    public static let accessibilityMedium = Self("AccessibilityM"), accessibilityLarge = Self("AccessibilityL"), accessibilityExtraLarge = Self("AccessibilityXL"), accessibilityExtraExtraLarge = Self("AccessibilityXXL"), accessibilityExtraExtraExtraLarge = Self("AccessibilityXXXL")
    public static let all: [Self] = [.extraSmall, .small, .medium, .large, .extraLarge, .extraExtraLarge, .extraExtraExtraLarge, .accessibilityMedium, .accessibilityLarge, .accessibilityExtraLarge, .accessibilityExtraExtraLarge, .accessibilityExtraExtraExtraLarge]
    public var isAccessibilityCategory: Bool { rawValue.contains("Accessibility") }
    public static func < (a: Self, b: Self) -> Bool { (all.firstIndex(of: a) ?? 3) < (all.firstIndex(of: b) ?? 3) }
    public static let didChangeNotification = Notification.Name("UIContentSizeCategoryDidChangeNotification"), newValueUserInfoKey = "UIContentSizeCategoryNewValueKey"
    /// By the end of its name, or as AX1 to AX5
    init?(short s: String) { let n = s.uppercased(), i = ["AX1", "AX2", "AX3", "AX4", "AX5"].firstIndex(of: n).map { $0 + 7 } ?? ["XS", "S", "M", "L", "XL", "XXL", "XXXL"].firstIndex(of: n); guard let i else { return nil }; self = Self.all[i] }
    var place: Int { Self.all.firstIndex(of: self) ?? 3 }
}

// MARK: Traits

public nonisolated protocol UITraitDefinition { associatedtype Value; static var defaultValue: Value { get }; static var identifier: String { get }; static var name: String { get }; static var affectsColorAppearance: Bool { get } }
extension UITraitDefinition { public static var identifier: String { "\(Self.self)" }; public static var name: String { "\(Self.self)" }; public static var affectsColorAppearance: Bool { false } }
// Where nothing is said of one of the system's, it is none of its values: measured.
public nonisolated enum UITraitUserInterfaceStyle: UITraitDefinition { public static let defaultValue = UIUserInterfaceStyle.unspecified }
public nonisolated enum UITraitDisplayScale: UITraitDefinition { public static let defaultValue: CGFloat = 0 }
public nonisolated enum UITraitPreferredContentSizeCategory: UITraitDefinition { public static let defaultValue = UIContentSizeCategory.unspecified }
public nonisolated enum UITraitHorizontalSizeClass: UITraitDefinition { public static let defaultValue = UIUserInterfaceSizeClass.unspecified }
public nonisolated enum UITraitVerticalSizeClass: UITraitDefinition { public static let defaultValue = UIUserInterfaceSizeClass.unspecified }
public nonisolated enum UITraitUserInterfaceIdiom: UITraitDefinition { public static let defaultValue = UIUserInterfaceIdiom.unspecified }
public nonisolated enum UITraitLayoutDirection: UITraitDefinition { public static let defaultValue = UITraitEnvironmentLayoutDirection.unspecified }
public nonisolated enum UITraitAccessibilityContrast: UITraitDefinition { public static let defaultValue = UIAccessibilityContrast.unspecified }
public nonisolated enum UITraitUserInterfaceLevel: UITraitDefinition { public static let defaultValue = UIUserInterfaceLevel.unspecified }
public nonisolated enum UITraitListEnvironment: UITraitDefinition { public static let defaultValue = UIListEnvironment.unspecified }
public nonisolated enum UITraitTabAccessoryEnvironment: UITraitDefinition { public static let defaultValue = UITabAccessory.Environment.unspecified }
public nonisolated enum UITraitLegibilityWeight: UITraitDefinition { public static let defaultValue = UILegibilityWeight.unspecified }

public nonisolated protocol UIMutableTraits {
    subscript<T: UITraitDefinition>(trait: T.Type) -> T.Value { get set }
}
extension UIMutableTraits {
    public var listEnvironment: UIListEnvironment { get { self[UITraitListEnvironment.self] } set { self[UITraitListEnvironment.self] = newValue } }
    public var tabAccessoryEnvironment: UITabAccessory.Environment { get { self[UITraitTabAccessoryEnvironment.self] } set { self[UITraitTabAccessoryEnvironment.self] = newValue } }
    public var userInterfaceLevel: UIUserInterfaceLevel { get { self[UITraitUserInterfaceLevel.self] } set { self[UITraitUserInterfaceLevel.self] = newValue } }
    public var userInterfaceStyle: UIUserInterfaceStyle { get { self[UITraitUserInterfaceStyle.self] } set { self[UITraitUserInterfaceStyle.self] = newValue } }
    public var displayScale: CGFloat { get { self[UITraitDisplayScale.self] } set { self[UITraitDisplayScale.self] = newValue } }
    public var preferredContentSizeCategory: UIContentSizeCategory { get { self[UITraitPreferredContentSizeCategory.self] } set { self[UITraitPreferredContentSizeCategory.self] = newValue } }
    public var horizontalSizeClass: UIUserInterfaceSizeClass { get { self[UITraitHorizontalSizeClass.self] } set { self[UITraitHorizontalSizeClass.self] = newValue } }
    public var verticalSizeClass: UIUserInterfaceSizeClass { get { self[UITraitVerticalSizeClass.self] } set { self[UITraitVerticalSizeClass.self] = newValue } }
}

private nonisolated struct TraitValues: UIMutableTraits {
    var own: [ObjectIdentifier: Any] = [:]
    subscript<T: UITraitDefinition>(trait: T.Type) -> T.Value { get { own[ObjectIdentifier(trait)] as? T.Value ?? T.defaultValue } set { own[ObjectIdentifier(trait)] = newValue; if T.affectsColorAppearance { Self.dyes.insert(ObjectIdentifier(trait)) } } }
    /// Those of an app's own that its colours go by
    nonisolated(unsafe) static var dyes: Set<ObjectIdentifier> = []
    func dyes(as o: TraitValues) -> Bool {
        Self.dyes.allSatisfy { k in
            switch (own[k], o.own[k]) { case (nil, nil): true; case (let a?, let b?): (a as? any Equatable).map { same($0, b) } ?? false; default: false }
        }
    }
    private func same<T: Equatable>(_ a: T, _ b: Any) -> Bool { a == b as? T }
}
public nonisolated final class UITraitCollection: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public func copy(with zone: NSZone? = nil) -> Any { self }
    private let values: TraitValues
    private init(_ values: TraitValues) { self.values = values }
    public override convenience init() { self.init(TraitValues()) }
    /// One trait, or none if nothing is said of it
    convenience init<T: UITraitDefinition>(_ t: T.Type, _ v: T.Value) where T.Value: Equatable { var all = TraitValues(); if v != T.defaultValue { all[t] = v }; self.init(all) }
    public convenience init(mutations: (inout any UIMutableTraits) -> Void) { var all: any UIMutableTraits = TraitValues(); mutations(&all); self.init(all as! TraitValues) }
    public convenience init(userInterfaceStyle s: UIUserInterfaceStyle) { self.init(UITraitUserInterfaceStyle.self, s) }
    public convenience init(preferredContentSizeCategory c: UIContentSizeCategory) { self.init(UITraitPreferredContentSizeCategory.self, c) }
    public convenience init(displayScale s: CGFloat) { self.init(UITraitDisplayScale.self, s) }
    public convenience init(horizontalSizeClass c: UIUserInterfaceSizeClass) { self.init(UITraitHorizontalSizeClass.self, c) }
    public convenience init(traitsFrom all: [UITraitCollection]) { self.init(TraitValues(own: all.reduce(into: [:]) { $0.merge($1.values.own) { $1 } })) }
    /// Out of an archive: what the system's own traits say there. An app's own aren't in it.
    public static var supportsSecureCoding: Bool { true }
    public convenience init?(coder c: NSCoder) { var all = TraitValues(); for t in Self.kept { t.take(c, &all.own) }; self.init(all) }
    public func encode(with c: NSCoder) { for t in Self.kept { t.write(c, values.own) } }
    public func modifyingTraits(_ change: (inout any UIMutableTraits) -> Void) -> UITraitCollection { var all: any UIMutableTraits = values; change(&all); let t = UITraitCollection(all as! TraitValues); t.isWhole = isWhole; return t }
    public subscript<T: UITraitDefinition>(trait: T.Type) -> T.Value { values[trait] }
    public var userInterfaceStyle: UIUserInterfaceStyle { values.userInterfaceStyle }
    public var displayScale: CGFloat { values.displayScale }
    public var preferredContentSizeCategory: UIContentSizeCategory { values.preferredContentSizeCategory }
    public var horizontalSizeClass: UIUserInterfaceSizeClass { values.horizontalSizeClass }
    public var verticalSizeClass: UIUserInterfaceSizeClass { values.verticalSizeClass }
    public var userInterfaceIdiom: UIUserInterfaceIdiom { values[UITraitUserInterfaceIdiom.self] }
    public var layoutDirection: UITraitEnvironmentLayoutDirection { values[UITraitLayoutDirection.self] }
    public var accessibilityContrast: UIAccessibilityContrast { values[UITraitAccessibilityContrast.self] }
    public var userInterfaceLevel: UIUserInterfaceLevel { values[UITraitUserInterfaceLevel.self] }
    public var legibilityWeight: UILegibilityWeight { values[UITraitLegibilityWeight.self] }
    public var listEnvironment: UIListEnvironment { values[UITraitListEnvironment.self] }
    public var tabAccessoryEnvironment: UITabAccessory.Environment { values[UITraitTabAccessoryEnvironment.self] }
    public func hasDifferentColorAppearance(comparedTo other: UITraitCollection?) -> Bool { userInterfaceStyle != other?.userInterfaceStyle || accessibilityContrast != other?.accessibilityContrast || userInterfaceLevel != other?.userInterfaceLevel || !TraitValues.dyes.isEmpty && !values.dyes(as: other?.values ?? TraitValues()) }
    /// Where no view is being drawn or laid out it is the screen's, in tests without an app too. Each thread has its own.
    public nonisolated static var current: UITraitCollection {
        get { Thread.isMainThread ? now ?? MainActor.assumeIsolated { UIScreen.main.traitCollection } : Thread.current.threadDictionary[place] as? UITraitCollection ?? usual }
        set { if Thread.isMainThread { now = newValue.whole } else { Thread.current.threadDictionary[place] = newValue.whole } }
    }
    nonisolated(unsafe) private static var now: UITraitCollection?
    private static let place = "UITraitCollection", usual = UITraitCollection().whole
    /// Whoever asks what is current hears how it looks, which way one reads and how large and how sharp things are, also where `self` says nothing of that: measured.
    private var whole: UITraitCollection {
        if isWhole { return self }
        var all = values, isSame = true
        func least<T: UITraitDefinition>(_ t: T.Type, _ v: T.Value) where T.Value: Equatable { if all[t] == T.defaultValue { all[t] = v; isSame = false } }
        least(UITraitUserInterfaceStyle.self, .light)
        least(UITraitPreferredContentSizeCategory.self, .large)
        least(UITraitLayoutDirection.self, .leftToRight)
        least(UITraitDisplayScale.self, Phone.current.scale)
        least(UITraitUserInterfaceLevel.self, .base)
        let t = isSame ? self : UITraitCollection(all)
        t.isWhole = true
        return t
    }
    nonisolated(unsafe) private var isWhole = false
    /// Does something while this is current.
    func asCurrent<T>(_ body: () -> T) -> T {
        guard Thread.isMainThread else { let was = Self.current; Self.current = self; defer { Self.current = was }; return body() }
        let was = Self.now
        Self.now = whole
        defer { Self.now = was }
        return body()
    }
    /// Whether all that the other one says is so here too
    public func containsTraits(in t: UITraitCollection?) -> Bool { (t?.values.own ?? [:]).allSatisfy { k, v in values.own[k].map { same($0, v) } ?? false } }
    public func replacing<T: UITraitDefinition>(_ t: T.Type, value v: T.Value) -> UITraitCollection { var all = values; all[t] = v; return UITraitCollection(all) }
    /// What is said otherwise there, of the system's own traits and of those that an app looks for
    public func changedTraits(from t: UITraitCollection?) -> Set<ObjectIdentifier> { Set(values.own.keys).union((t?.values.own ?? [:]).keys).filter { k in !same(values.own[k] as Any, t?.values.own[k] as Any) } }
    private func same(_ a: Any, _ b: Any) -> Bool { if let a = a as? AnyHashable, let b = b as? AnyHashable { return a == b }; return "\(a)" == "\(b)" }
    func says(_ t: any UITraitDefinition.Type, otherThan o: UITraitCollection) -> Bool { !same(values.own[ObjectIdentifier(t)] as Any, o.values.own[ObjectIdentifier(t)] as Any) }
    public override func isEqual(_ o: Any?) -> Bool { guard let o = o as? UITraitCollection else { return false }; return o === self || containsTraits(in: o) && o.containsTraits(in: self) }
    public override var hash: Int { values.own.count }
    public func performAsCurrent(_ body: () -> Void) { asCurrent(body) }
    public static var systemTraitsAffectingColorAppearance: [any UITraitDefinition.Type] { [UITraitUserInterfaceStyle.self, UITraitAccessibilityContrast.self, UITraitUserInterfaceLevel.self] }
}
@MainActor @preconcurrency public protocol UITraitEnvironment: NSObjectProtocol { var traitCollection: UITraitCollection { get }; func traitCollectionDidChange(_ previous: UITraitCollection?) }
@MainActor @preconcurrency public protocol UITraitChangeRegistration: NSObjectProtocol, NSCopying {}
@MainActor @preconcurrency public final class TraitWatch: NSObject, UITraitChangeRegistration { public nonisolated func copy(with zone: NSZone? = nil) -> Any { self }; let traits: [any UITraitDefinition.Type], told: (AnyObject, UITraitCollection) -> Void; init(_ t: [any UITraitDefinition.Type], _ told: @escaping (AnyObject, UITraitCollection) -> Void) { (traits, self.told) = (t, told) } }
/// A view, or a controller, that says when something around it is another.
@MainActor @preconcurrency public protocol UITraitChangeObservable: AnyObject {
    @_spi(Modules) func watch(_ w: TraitWatch)
    @_spi(Modules) func unwatch(_ r: any UITraitChangeRegistration)
}
extension UITraitChangeObservable {
    public typealias TraitChangeHandler<TraitEnvironment> = (_ traitEnvironment: TraitEnvironment, _ previousTraitCollection: UITraitCollection) -> Void
    @discardableResult public func registerForTraitChanges<T: UITraitChangeObservable>(_ traits: [any UITraitDefinition.Type], handler: @escaping TraitChangeHandler<T>) -> any UITraitChangeRegistration { let w = TraitWatch(traits) { handler($0 as! T, $1) }; watch(w); return w }
    @discardableResult public func registerForTraitChanges(_ traits: [any UITraitDefinition.Type], handler: @escaping TraitChangeHandler<Self>) -> any UITraitChangeRegistration { let w = TraitWatch(traits) { handler($0 as! Self, $1) }; watch(w); return w }
    @discardableResult public func registerForTraitChanges(_ traits: [any UITraitDefinition.Type], action: Selector) -> any UITraitChangeRegistration { let w = TraitWatch(traits) { on, was in action.send(to: on, on, was) }; watch(w); return w }
    @discardableResult public func registerForTraitChanges(_ traits: [any UITraitDefinition.Type], target: Any, action: Selector) -> any UITraitChangeRegistration { let w = TraitWatch(traits) { [weak to = target as AnyObject] on, was in if let to { action.send(to: to, on, was) } }; watch(w); return w }
    public func unregisterForTraitChanges(_ r: any UITraitChangeRegistration) { unwatch(r) }
}
extension UIView: UITraitChangeObservable {}
extension UIViewController: UITraitChangeObservable {
    func watch(_ w: TraitWatch) { watches.append(w) }
    func unwatch(_ r: any UITraitChangeRegistration) { watches.removeAll { $0 === r as AnyObject } }
}

// MARK: Colours

public nonisolated final class UIColor: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    private let own: CGColor?, asked: ((UITraitCollection) -> UIColor)?, kind: Kind
    /// How much of itself it is, as `withProminence` made it
    var stands = Prominence.primary
    /// What it was made of, which is what it says of itself.
    private final class Mark {}
    private enum Kind { case core, rgb, gray, p3, asked(Mark), tint, of(AnyHashable), named(String), paler(UIColor, CGFloat), kept(String, String) }
    private init(_ c: CGColor, _ k: Kind) { (own, asked, kind) = (c, nil, k) }
    private init(_ k: Kind, _ f: @escaping (UITraitCollection) -> UIColor) { (own, asked, kind) = (nil, f, k) }
    public init(cgColor: CGColor) { (own, asked, kind) = (cgColor, nil, .core) }
    /// Nothing that could be seen
    public override convenience init() { self.init(white: 0, alpha: 0) }
    @_spi(Modules) public init(_ c: UIColor) { (own, asked, kind) = (c.own, c.asked, c.kind) }
    /// A catalogue's, for light, for dark, and for both with more contrast, by its name and the folder that it is in
    init?(_ looks: [UIColor?], _ name: String, _ of: String) { guard let first = looks[0] ?? looks[1] else { return nil }; (own, kind) = (nil, .kept(name, of)); asked = { t in looks[Catalogue.look(t)] ?? first } }
    // Apple's has two of each such thing, not one with defaults: `names.compactMap(UIColor.init(named:))`.
    public convenience init?(named n: String) { self.init(named: n, in: nil, compatibleWith: nil) }
    public convenience init?(named n: String, in b: Bundle?, compatibleWith: UITraitCollection?) { guard let c = Catalogue.of(b).colour(n) else { return nil }; self.init(c) }
    public init(dynamicProvider: @escaping (UITraitCollection) -> UIColor) { (own, asked, kind) = (nil, dynamicProvider, .asked(Mark())) }
    /// Another module's colour, made anew each time: two of the same one are equal.
    @_spi(Modules) public init(of: AnyHashable, _ f: @escaping (UITraitCollection) -> UIColor) { (own, asked, kind) = (nil, f, .of(of)) }
    public convenience init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { self.init(CGColor(srgbRed: red, green: green, blue: blue, alpha: alpha), .rgb) }
    public convenience init(white: CGFloat, alpha: CGFloat) { self.init(CGColor(gray: white, alpha: alpha), .gray) }
    public convenience init(displayP3Red red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { self.init(CGColor(colorSpace: CGColorSpace(name: CGColorSpace.displayP3)!, components: [red, green, blue, alpha])!, .p3) }
    public convenience init(hue h: CGFloat, saturation s: CGFloat, brightness v: CGFloat, alpha: CGFloat) {
        func part(_ n: CGFloat) -> CGFloat { let k = (n + h * 6).truncatingRemainder(dividingBy: 6); return v - v * s * max(0, min(k, 4 - k, 1)) }
        self.init(red: part(5), green: part(3), blue: part(1), alpha: alpha)
    }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) { let c = cgColor.rgba; for (k, v) in [("r", c.red), ("g", c.green), ("b", c.blue), ("a", c.alpha)] { coder.encode(Double(v), forKey: k) } }
    public convenience init?(coder: NSCoder) { let c = ["r", "g", "b", "a"].map { CGFloat(coder.decodeDouble(forKey: $0)) }; self.init(red: c[0], green: c[1], blue: c[2], alpha: c[3]) }
    public func copy(with zone: NSZone? = nil) -> Any { self }

    /// Whoever says it is given what it was asked for, and finds that as what is current: measured.
    public func resolvedColor(with traits: UITraitCollection) -> UIColor { asked.map { say in traits.asCurrent { say(traits) }.resolvedColor(with: traits) } ?? self }
    public var cgColor: CGColor { own ?? resolvedColor(with: .current).cgColor }
    public func withAlphaComponent(_ a: CGFloat) -> UIColor { asked.map { asked in UIColor(.paler(self, a)) { asked($0).withAlphaComponent(a) } } ?? UIColor(own!.copy(alpha: a)!, kind) }
    @discardableResult public func getRed(_ r: UnsafeMutablePointer<CGFloat>?, green g: UnsafeMutablePointer<CGFloat>?, blue b: UnsafeMutablePointer<CGFloat>?, alpha a: UnsafeMutablePointer<CGFloat>?) -> Bool {
        guard cgColor.pattern == nil else { return false }
        let c = cgColor.rgba
        r?.pointee = c.red; g?.pointee = c.green; b?.pointee = c.blue; a?.pointee = c.alpha
        return true
    }
    @discardableResult public func getHue(_ h: UnsafeMutablePointer<CGFloat>?, saturation s: UnsafeMutablePointer<CGFloat>?, brightness v: UnsafeMutablePointer<CGFloat>?, alpha a: UnsafeMutablePointer<CGFloat>?) -> Bool {
        guard cgColor.pattern == nil else { return false }
        let c = cgColor.rgba, top = max(c.red, c.green, c.blue), span = top - min(c.red, c.green, c.blue)
        let turn = span == 0 ? 0 : top == c.red ? (c.green - c.blue) / span : top == c.green ? 2 + (c.blue - c.red) / span : 4 + (c.red - c.green) / span
        h?.pointee = (turn < 0 ? turn + 6 : turn) / 6; s?.pointee = top == 0 ? 0 : span / top; v?.pointee = top; a?.pointee = c.alpha
        return true
    }
    @discardableResult public func getWhite(_ w: UnsafeMutablePointer<CGFloat>?, alpha a: UnsafeMutablePointer<CGFloat>?) -> Bool {
        let c = cgColor.rgba
        guard cgColor.pattern == nil else { return false }
        a?.pointee = c.alpha
        // A colour is as light as a grey of the same light, which a printer's white measures.
        func light(_ v: CGFloat) -> CGFloat { let v = max(0, v); return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        let y = 0.222495 * light(c.red) + 0.716895 * light(c.green) + 0.06061 * light(c.blue)
        w?.pointee = c.red == c.green && c.green == c.blue ? c.red : y <= 0.0031308 ? 12.92 * y : 1.055 * pow(y, 1 / 2.4) - 0.055
        return true
    }
    @MainActor public func setFill() { UIGraphicsGetCurrentContext()?.setFillColor(cgColor) }
    @MainActor public func setStroke() { UIGraphicsGetCurrentContext()?.setStrokeColor(cgColor) }
    @MainActor public func set() { setFill(); setStroke() }
    public override func isEqual(_ other: Any?) -> Bool { guard let other = other as? UIColor else { return false }; if case .kept(let a, let b) = kind, case .kept(let c, let d) = other.kind { return a == c && b == d }; if case .of(let a) = kind, case .of(let b) = other.kind { return a == b }; if case .named(let a) = kind, case .named(let b) = other.kind { return a == b }; if case .asked(let a) = kind, case .asked(let b) = other.kind { return a === b }; return self === other || own != nil && own == other.own }
    public override var hash: Int { switch kind { case .kept(let n, _): n.hashValue; case .of(let c): c.hashValue; case .named(let n): n.hashValue; default: own.hashValue } }
    public override var description: String {
        func all(_ space: String, _ v: [CGFloat]) -> String { ([space] + v.map { String(format: "%g", Double($0)) }).joined(separator: " ") }
        func thing(_ name: String, _ more: String = "") -> String { "<\(name): 0x\(String(UInt(bitPattern: ObjectIdentifier(self)), radix: 16))\(more)>" }
        let c = own?.components ?? []
        switch kind {
        case .rgb: return all("UIExtendedSRGBColorSpace", c)
        case .gray: return all("UIExtendedGrayColorSpace", c)
        case .p3: return all("UIDisplayP3ColorSpace", c)
        case .core where own?.pattern != nil: return "kCGColorSpaceModelPattern 0x\(String(UInt(bitPattern: ObjectIdentifier(own!.pattern!)), radix: 16))"
        case .core: return all(c.count == 2 ? "kCGColorSpaceModelMonochrome" : "kCGColorSpaceModelRGB", c)
        case .asked, .of: return thing("UIDynamicProviderColor")
        case .tint: return thing("UITintColor")
        case .named(let n): return thing(Self.plain.contains(n) ? "UIDynamicSystemColor" : "UIDynamicCatalogSystemColor", "; name = \(n)Color")
        case .kept(let n, _): return thing("UIDynamicCatalogColor", "; name = \(n)")
        case .paler(let from, let a): return thing("UIDynamicModifiedColor", "; alpha = \(String(format: "%g", Double(a))), baseColor = \(from)")
        }
    }
    /// Those of the system that aren't in its catalogue.
    private static let plain: Set<String> = ["systemGray2", "systemGray3", "systemGray4", "systemGray5", "systemGray6", "link", "separator", "opaqueSeparator", "systemBackground", "secondarySystemBackground", "tertiarySystemBackground", "systemGroupedBackground", "secondarySystemGroupedBackground", "tertiarySystemGroupedBackground", "systemFill", "secondarySystemFill", "tertiarySystemFill", "quaternarySystemFill"]

    /// The system's own, as red, green, blue and alpha: light and dark, both again for who asked for more contrast, and in the dark on what lies above the rest, a sheet say. Alphas are as they come out in pixels, of 255 steps.
    private static func system(_ name: String, _ light: UInt32, _ dark: UInt32, _ lightClear: UInt32, _ darkClear: UInt32, elevated: UInt32? = nil) -> UIColor {
        func of(_ hex: UInt32) -> UIColor { UIColor(cgColor: CGColor(srgbRed: CGFloat(hex >> 24 & 255) / 255, green: CGFloat(hex >> 16 & 255) / 255, blue: CGFloat(hex >> 8 & 255) / 255, alpha: CGFloat(hex & 255) / 255)) }
        let l = of(light), d = of(dark), lc = of(lightClear), dc = of(darkClear), up = elevated.map(of)
        return UIColor(name == "tint" ? .tint : .named(name)) { t in
            if t.userInterfaceStyle != .dark { return t.accessibilityContrast == .high ? lc : l }
            if let up, t.userInterfaceLevel == .elevated { return up }
            return t.accessibilityContrast == .high ? dc : d
        }
    }
    public static let black = UIColor(white: 0, alpha: 1), white = UIColor(white: 1, alpha: 1), clear = UIColor(white: 0, alpha: 0), gray = UIColor(white: 0.5, alpha: 1), lightGray = UIColor(white: 2 / 3, alpha: 1), darkGray = UIColor(white: 1 / 3, alpha: 1)
    public static let red = UIColor(red: 1, green: 0, blue: 0, alpha: 1), green = UIColor(red: 0, green: 1, blue: 0, alpha: 1), blue = UIColor(red: 0, green: 0, blue: 1, alpha: 1), yellow = UIColor(red: 1, green: 1, blue: 0, alpha: 1), orange = UIColor(red: 1, green: 0.5, blue: 0, alpha: 1)
    public static let purple = UIColor(red: 0.5, green: 0, blue: 0.5, alpha: 1), cyan = UIColor(red: 0, green: 1, blue: 1, alpha: 1), magenta = UIColor(red: 1, green: 0, blue: 1, alpha: 1), brown = UIColor(red: 0.6, green: 0.4, blue: 0.2, alpha: 1)
    // Read off Apple's simulator, iOS 27.2.
    public static let label = system("label", 0x000000FF, 0xFFFFFFFF, 0x000000FF, 0xFFFFFFFF), secondaryLabel = system("secondaryLabel", 0x3C3C4399, 0xEBEBF599, 0x3C3C43CC, 0xEBEBF5B2), tertiaryLabel = system("tertiaryLabel", 0x3C3C434C, 0xEBEBF54C, 0x3C3C43B2, 0xEBEBF58C), quaternaryLabel = system("quaternaryLabel", 0x3C3C432D, 0xEBEBF528, 0x3C3C438C, 0xEBEBF566), placeholderText = system("placeholderText", 0x3C3C434C, 0xEBEBF54C, 0x3C3C43B2, 0xEBEBF58C)
    public static let systemBackground = system("systemBackground", 0xFFFFFFFF, 0x000000FF, 0xFFFFFFFF, 0x000000FF, elevated: 0x1C1C1EFF), secondarySystemBackground = system("secondarySystemBackground", 0xF2F2F7FF, 0x1C1C1EFF, 0xEBEBF0FF, 0x242426FF, elevated: 0x2C2C2EFF), tertiarySystemBackground = system("tertiarySystemBackground", 0xFFFFFFFF, 0x2C2C2EFF, 0xFFFFFFFF, 0x363638FF, elevated: 0x3A3A3CFF)
    public static let systemGroupedBackground = system("systemGroupedBackground", 0xF2F2F7FF, 0x000000FF, 0xEBEBF0FF, 0x000000FF, elevated: 0x1C1C1EFF), secondarySystemGroupedBackground = system("secondarySystemGroupedBackground", 0xFFFFFFFF, 0x1C1C1EFF, 0xFFFFFFFF, 0x242426FF, elevated: 0x2C2C2EFF), tertiarySystemGroupedBackground = system("tertiarySystemGroupedBackground", 0xF2F2F7FF, 0x2C2C2EFF, 0xEBEBF0FF, 0x363638FF, elevated: 0x3A3A3CFF)
    public static let separator = system("separator", 0x3C3C431F, 0x54545880, 0x3C3C431F, 0x54545880), opaqueSeparator = system("opaqueSeparator", 0xE7E7E8FF, 0x2A2A2CFF, 0xE7E7E8FF, 0x2A2A2CFF), link = system("link", 0x007AFFFF, 0x0984FFFF, 0x007AFFFF, 0x0984FFFF)
    public static let systemFill = system("systemFill", 0x78788033, 0x7878805C, 0x78788047, 0x78788070), secondarySystemFill = system("secondarySystemFill", 0x78788029, 0x78788052, 0x7878803D, 0x78788066), tertiarySystemFill = system("tertiarySystemFill", 0x7676801F, 0x7676803D, 0x76768033, 0x76768052), quaternarySystemFill = system("quaternarySystemFill", 0x74748014, 0x7676802E, 0x74748029, 0x76768042)
    public static let systemRed = system("systemRed", 0xFF383CFF, 0xFF4245FF, 0xE9152DFF, 0xFF6165FF), systemOrange = system("systemOrange", 0xFF8D28FF, 0xFF9230FF, 0xC55300FF, 0xFFA056FF), systemYellow = system("systemYellow", 0xFFCC00FF, 0xFFD600FF, 0xA16A00FF, 0xFEDF43FF), systemGreen = system("systemGreen", 0x34C759FF, 0x30D158FF, 0x008932FF, 0x4AD968FF)
    public static let systemMint = system("systemMint", 0x00C8B3FF, 0x00DAC3FF, 0x008575FF, 0x54DFCBFF), systemTeal = system("systemTeal", 0x00C3D0FF, 0x00D2E0FF, 0x008198FF, 0x3BDDECFF), systemCyan = system("systemCyan", 0x00C0E8FF, 0x3CD3FEFF, 0x007EAEFF, 0x6DD9FFFF), systemBlue = system("systemBlue", 0x0088FFFF, 0x0091FFFF, 0x1E6EF4FF, 0x5CB8FFFF)
    /// As bright as it is, without its colour, and a fifth of it let through: what a tint is behind an alert. By the light that it gives, as its profile has it.
    final var greyed: UIColor {
        UIColor { t in
            let c = self.resolvedColor(with: t).cgColor.rgba
            func light(_ v: CGFloat) -> CGFloat { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
            let y = 0.2225 * light(c.0) + 0.7169 * light(c.1) + 0.0606 * light(c.2)
            return UIColor(white: y <= 0.0031308 ? 12.92 * y : 1.055 * pow(y, 1 / 2.4) - 0.055, alpha: 0.8 * c.3)
        }
    }
    public static let systemIndigo = system("systemIndigo", 0x6155F5FF, 0x6D7CFFFF, 0x564ADEFF, 0xA7AAFFFF), systemPurple = system("systemPurple", 0xCB30E0FF, 0xDB34F2FF, 0xB02FC2FF, 0xEA8DFFFF), systemPink = system("systemPink", 0xFF2D55FF, 0xFF375FFF, 0xE7124DFF, 0xFF8AC4FF), systemBrown = system("systemBrown", 0xAC7F5EFF, 0xB78A66FF, 0x956D51FF, 0xDBA679FF), tintColor = Catalogue.accent ?? system("tint", 0x0088FFFF, 0x0091FFFF, 0x1E6EF4FF, 0x5CB8FFFF)
    public static let systemGray = system("systemGray", 0x8E8E93FF, 0x8E8E93FF, 0x6C6C70FF, 0xAEAEB2FF), systemGray2 = system("systemGray2", 0xAEAEB2FF, 0x636366FF, 0x8E8E93FF, 0x7C7C80FF), systemGray3 = system("systemGray3", 0xC7C7CCFF, 0x48484AFF, 0xAEAEB2FF, 0x545456FF)
    public static let systemGray4 = system("systemGray4", 0xD1D1D6FF, 0x3A3A3CFF, 0xBCBCC0FF, 0x444446FF), systemGray5 = system("systemGray5", 0xE5E5EAFF, 0x2C2C2EFF, 0xD8D8DCFF, 0x363638FF), systemGray6 = system("systemGray6", 0xF2F2F7FF, 0x1C1C1EFF, 0xEBEBF0FF, 0x242426FF)
    /// One of these by the name that a catalogue has for it
    static func ofSystem(_ n: String) -> UIColor? {
        switch n {
        case "labelColor": label
        case "linkColor": link
        case "opaqueSeparatorColor": opaqueSeparator
        case "placeholderTextColor": placeholderText
        case "quaternaryLabelColor": quaternaryLabel
        case "quaternarySystemFillColor": quaternarySystemFill
        case "secondaryLabelColor": secondaryLabel
        case "secondarySystemBackgroundColor": secondarySystemBackground
        case "secondarySystemFillColor": secondarySystemFill
        case "secondarySystemGroupedBackgroundColor": secondarySystemGroupedBackground
        case "separatorColor": separator
        case "systemBackgroundColor": systemBackground
        case "systemBlueColor": systemBlue
        case "systemBrownColor": systemBrown
        case "systemCyanColor": systemCyan
        case "systemFillColor": systemFill
        case "systemGrayColor": systemGray
        case "systemGray2Color": systemGray2
        case "systemGray3Color": systemGray3
        case "systemGray4Color": systemGray4
        case "systemGray5Color": systemGray5
        case "systemGray6Color": systemGray6
        case "systemGreenColor": systemGreen
        case "systemGroupedBackgroundColor": systemGroupedBackground
        case "systemIndigoColor": systemIndigo
        case "systemMintColor": systemMint
        case "systemOrangeColor": systemOrange
        case "systemPinkColor": systemPink
        case "systemPurpleColor": systemPurple
        case "systemRedColor": systemRed
        case "systemTealColor": systemTeal
        case "systemYellowColor": systemYellow
        case "tertiaryLabelColor": tertiaryLabel
        case "tertiarySystemBackgroundColor": tertiarySystemBackground
        case "tertiarySystemFillColor": tertiarySystemFill
        case "tertiarySystemGroupedBackgroundColor": tertiarySystemGroupedBackground
        case "systemWhiteColor", "whiteColor": white
        case "systemBlackColor", "blackColor": black
        default: nil
        }
    }
    public static let lightText = UIColor(white: 1, alpha: 0.6), darkText = UIColor(white: 0, alpha: 1)
}

// MARK: Fonts

public typealias UIFont = CTFont
public typealias UIFontDescriptor = CTFontDescriptor
extension CTFont {
    @_foreign("UIFontWeight") public nonisolated struct Weight: Hashable, Comparable, Sendable, RawRepresentable {
        public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }
        public let rawValue: CGFloat
        public init(rawValue: CGFloat) { self.rawValue = rawValue }
        public init(_ rawValue: CGFloat) { self.rawValue = rawValue }
        public static let ultraLight = Self(rawValue: -0.800000011920929), thin = Self(rawValue: -0.6000000238418579), light = Self(rawValue: -0.4000000059604645), regular = Self(rawValue: 0), medium = Self(rawValue: 0.23000000417232513), semibold = Self(rawValue: 0.30000001192092896), bold = Self(rawValue: 0.4000000059604645), heavy = Self(rawValue: 0.5600000023841858), black = Self(rawValue: 0.6200000047683716)
    }
    @_foreign("UIFontTextStyle") public nonisolated struct TextStyle: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let largeTitle = Self(rawValue: "UICTFontTextStyleTitle0"), title1 = Self(rawValue: "UICTFontTextStyleTitle1"), title2 = Self(rawValue: "UICTFontTextStyleTitle2"), title3 = Self(rawValue: "UICTFontTextStyleTitle3"), headline = Self(rawValue: "UICTFontTextStyleHeadline"), subheadline = Self(rawValue: "UICTFontTextStyleSubhead")
        public static let extraLargeTitle = Self(rawValue: "UICTFontTextStyleExtraLargeTitle"), extraLargeTitle2 = Self(rawValue: "UICTFontTextStyleExtraLargeTitle2")
        public static let body = Self(rawValue: "UICTFontTextStyleBody"), callout = Self(rawValue: "UICTFontTextStyleCallout"), footnote = Self(rawValue: "UICTFontTextStyleFootnote"), caption1 = Self(rawValue: "UICTFontTextStyleCaption1"), caption2 = Self(rawValue: "UICTFontTextStyleCaption2")
        /// Measured: how large its letters are in each category, from the smallest on, and how far its lines are from each other then
        private nonisolated static let table: [Self: (points: [CGFloat], lines: [CGFloat])] = [
            .extraLargeTitle2: ([25, 26, 27, 28, 30, 32, 34, 36, 38, 40, 42, 44], [31, 32, 33, 34, 36, 38, 40, 42, 44, 46, 48, 50]),
            .extraLargeTitle: ([33, 34, 35, 36, 38, 40, 42, 44, 46, 48, 50, 52], [39, 40, 41, 42, 44, 46, 48, 50, 52, 54, 56, 58]),
            .largeTitle: ([31, 32, 33, 34, 36, 38, 40, 44, 48, 52, 56, 60], [38, 39, 40, 41, 43, 46, 48, 52, 57, 61, 66, 70]),
            .title1: ([25, 26, 27, 28, 30, 32, 34, 38, 43, 48, 53, 58], [31, 32, 33, 34, 36, 38, 41, 46, 51, 57, 61, 68]),
            .title2: ([19, 20, 21, 22, 24, 26, 28, 34, 39, 44, 50, 56], [24, 25, 26, 28, 30, 32, 34, 41, 47, 52, 59, 66]),
            .title3: ([17, 18, 19, 20, 22, 24, 26, 31, 37, 43, 49, 55], [22, 23, 24, 25, 28, 30, 32, 38, 44, 51, 58, 65]),
            .headline: ([14, 15, 16, 17, 19, 21, 23, 28, 33, 40, 47, 53], [19, 20, 21, 22, 24, 26, 29, 34, 40, 48, 51, 62]),
            .body: ([14, 15, 16, 17, 19, 21, 23, 28, 33, 40, 47, 53], [19, 20, 21, 22, 24, 26, 29, 34, 40, 48, 56, 62]),
            .callout: ([13, 14, 15, 16, 18, 20, 22, 26, 32, 38, 44, 51], [18, 19, 20, 21, 23, 25, 28, 32, 39, 46, 52, 60]),
            .subheadline: ([12, 13, 14, 15, 17, 19, 21, 25, 30, 36, 42, 49], [16, 18, 19, 20, 22, 24, 26, 31, 36, 43, 50, 58]),
            .footnote: ([12, 12, 12, 13, 15, 17, 19, 23, 27, 33, 38, 44], [16, 16, 16, 18, 20, 22, 24, 29, 33, 40, 46, 52]),
            .caption1: ([11, 11, 11, 12, 14, 16, 18, 22, 26, 32, 37, 43], [13, 13, 13, 16, 19, 21, 23, 27, 32, 39, 44, 51]),
            .caption2: ([11, 11, 11, 11, 13, 15, 17, 20, 24, 29, 34, 40], [13, 13, 13, 13, 18, 20, 22, 25, 29, 35, 41, 48]),
        ]
        private nonisolated var own: (points: [CGFloat], lines: [CGFloat]) { Self.table[self] ?? Self.table[.body]! }
        nonisolated func points(_ c: UIContentSizeCategory = .large) -> CGFloat { own.points[c.place] }
        nonisolated func line(_ c: UIContentSizeCategory = .large) -> CGFloat { own.lines[c.place] }
    }
    private nonisolated static func system(_ size: CGFloat, _ weight: Weight) -> CTFont { CTFont(.system(weight.rawValue), size: size) }
    public nonisolated class func systemFont(ofSize size: CGFloat) -> CTFont { system(size, .regular) }
    public nonisolated class func systemFont(ofSize size: CGFloat, weight: Weight) -> CTFont { system(size, weight) }
    public nonisolated class func boldSystemFont(ofSize size: CGFloat) -> CTFont { CTFont(CTFontDescriptor([CTFontDescriptor.usage: "CTFontEmphasizedUsage"]), size: size) }
    public nonisolated class func italicSystemFont(ofSize size: CGFloat) -> CTFont { CTFont(CTFontDescriptor([CTFontDescriptor.usage: "CTFontObliqueUsage", kCTFontTraitsAttribute: [kCTFontSymbolicTrait: UInt32(1)] as [NSString: Any]]), size: size) }
    public nonisolated class func monospacedSystemFont(ofSize size: CGFloat, weight: Weight) -> CTFont { CTFont(.system(weight.rawValue, mono: true), size: size) }
    public nonisolated class func monospacedDigitSystemFont(ofSize size: CGFloat, weight: Weight) -> CTFont { system(size, weight).withEvenDigits }
    /// This font with digits as wide as each other.
    public nonisolated var withEvenDigits: CTFont { let had = descriptor.attributes[kCTFontFeatureSettingsAttribute] as? [[AnyHashable: Any]] ?? []; return CTFont(descriptor.adding([kCTFontFeatureSettingsAttribute: had + [[AnyHashable(kCTFontFeatureTypeIdentifierKey): 6, AnyHashable(kCTFontFeatureSelectorIdentifierKey): 0]]]), size: size, matrix: matrix) }
    /// This font at another weight, if its file has them all.
    public nonisolated func atWeight(_ w: CGFloat) -> CTFont {
        if let face { return Faces.like(face, weight: w, traits: face.traits).map { $0 === face ? self : CTFont(CTFontDescriptor([kCTFontNameAttribute: $0.postScript]), size: size, matrix: matrix) } ?? self }
        let wght: UInt32 = 0x7767_6874
        guard let file, file.axes.contains(where: { $0.tag == wght }) else { return self }
        let all: [(CGFloat, CGFloat)] = [(-0.8, 100), (-0.6, 200), (-0.4, 300), (0, 400), (0.23, 500), (0.3, 600), (0.4, 700), (0.56, 800), (0.62, 900)], i = max(1, all.firstIndex { $0.0 >= w - 0.001 } ?? all.count - 1), (a, b) = (all[i - 1], all[i])
        let css = a.1 + (b.1 - a.1) * max(0, min(1, (w - a.0) / (b.0 - a.0)))
        // An axis is named by an `NSNumber` or by a number of Swift's: they are equal, and don't always hash alike.
        var v: [AnyHashable: Any] = [:]
        for (k, x) in descriptor.attributes[kCTFontVariationAttribute] as? [AnyHashable: Any] ?? [:] { v[(k.base as? NSNumber).map { AnyHashable($0.intValue) } ?? k] = x }
        v[AnyHashable(Int(wght))] = css
        return CTFont(descriptor.adding([kCTFontVariationAttribute: v]), size: size, matrix: matrix)
    }
    public nonisolated class func preferredFont(forTextStyle style: TextStyle) -> CTFont { preferredFont(forTextStyle: style, compatibleWith: nil) }
    public nonisolated class func preferredFont(forTextStyle style: TextStyle, compatibleWith traits: UITraitCollection?) -> CTFont {
        let c = (traits ?? .current).preferredContentSizeCategory, size = style.points(c)
        // Each text asks for its own again and again, and from any thread. Two categories may have letters of one size, and not lines.
        if let f = asking.withLock({ preferred[style] }), f.category == c { return f.font }
        let usual = CTFont(CTFontDescriptor([CTFontDescriptor.usage: style.rawValue, CTFontDescriptor.category: c.place]), size: size), f = (c == .large ? usual : usual.leaded(style, c)).grown(style.rawValue, style.points())
        asking.withLock { preferred[style] = (c, f) }
        return f
    }
    /// A test lets the app speak a language whose letters need higher lines (none: as its own).
    @_spi(Modules) public nonisolated static func speaks(_ l: String?) { CTFont.spoken = l; asking.withLock { preferred = [:] } }
    private nonisolated static let asking = NSLock()
    private nonisolated(unsafe) static var preferred: [TextStyle: (category: UIContentSizeCategory, font: CTFont)] = [:]
    private nonisolated func grown(_ style: String, _ from: CGFloat, _ most: CGFloat = .infinity) -> CTFont { grows = (style, from, most); return self }
    /// As it is for other traits: a font of a text style, or one that the style's metrics made
    nonisolated func again(_ t: UITraitCollection) -> CTFont? {
        guard let g = grows else { return nil }
        let s = TextStyle(rawValue: g.style), c = t.preferredContentSizeCategory
        if isOfStyle { return s.points(c) == size ? nil : CTFont(descriptor.adding([CTFontDescriptor.category: c.place]), size: s.points(c)).leaded(s, c).grown(g.style, g.from) }
        let to = min(g.most, UIFontMetrics(forTextStyle: s).scaledValue(for: g.from, compatibleWith: t))
        return to == size ? nil : withSize(to)
    }
    fileprivate nonisolated func scaled(_ style: TextStyle, _ most: CGFloat, _ t: UITraitCollection?) -> CTFont { CTFont(descriptor, size: min(most, UIFontMetrics(forTextStyle: style).scaledValue(for: size, compatibleWith: t)), matrix: matrix).grown(style.rawValue, size, most) }
    /// With the room between lines that a text style has.
    @_spi(Modules) public nonisolated func leaded(_ s: TextStyle, _ c: UIContentSizeCategory = .large) -> CTFont {
        let usual = c == .large ? CTFont.room(ofStyle: s.rawValue) : 0
        return CTFont(descriptor.adding([CTFont.leadingKey: usual != 0 ? usual : s.line(c) / s.points(c) - 2444 / 2048, CTFont.styleKey: String(s.rawValue.dropFirst(17))]), size: size)
    }
    /// The one of a style in another weight, or with its lines nearer to each other: it goes with the size of the text as the style does.
    nonisolated class func of(_ s: TextStyle, _ w: Weight? = nil, near: Bool = false) -> CTFont {
        let c = UITraitCollection.current.preferredContentSizeCategory, f = preferredFont(forTextStyle: s)
        if w == nil && !near { return f }
        let d = w.map { CTFontDescriptor.system($0.rawValue) } ?? f.descriptor
        return CTFont(near ? d.withSymbolicTraits(.traitTightLeading) ?? d : d, size: f.size).leaded(s, c).grown(s.rawValue, s.points())
    }
    /// What UIKit's own pieces are written with: a style in a size that the piece says, with the lines that the language of the app needs.
    @_spi(Modules) public nonisolated class func own(_ s: TextStyle, _ w: Weight = .regular, size: CGFloat? = nil) -> CTFont { systemFont(ofSize: size ?? s.points(), weight: w).leaded(s) }
    /// How much higher the language of the app has the lines of a style: whole points.
    @_spi(Modules) public nonisolated class func room(_ s: TextStyle, size: CGFloat? = nil) -> CGFloat { let f = own(s, size: size); return (f.lineHeight - systemFont(ofSize: f.size).lineHeight).rounded() }
    /// The same letters in lines that no language has higher.
    nonisolated var evenLines: CTFont { CTFont(descriptor.adding([CTFont.leadingKey: leadingOfFile / size, CTFont.styleKey: ""]), size: size) }
    /// With lines so much further from each other.
    @_spi(Modules) public nonisolated func spread(_ by: CGFloat) -> CTFont { CTFont(descriptor.adding([CTFont.leadingKey: (leadingOfFile - nearer + by) / size, CTFont.spreadKey: by / size]), size: size) }
    public nonisolated convenience init?(name: String, size: CGFloat) { guard name.hasPrefix(".") || FontShelf.named(name) != nil || Faces.named(name) != nil else { return nil }; self.init(CTFontDescriptor([kCTFontNameAttribute: name]), size: size) }
    public nonisolated convenience init(descriptor: CTFontDescriptor, size: CGFloat) { self.init(descriptor, size: size) }
    public nonisolated var fontDescriptor: CTFontDescriptor { CTFontCopyFontDescriptor(self) }
    public nonisolated var pointSize: CGFloat { size }
    public nonisolated var fontName: String { names.postScript }
    public nonisolated var familyName: String { names.family }
    public nonisolated var ascender: CGFloat { ascentOfFile }
    public nonisolated var descender: CGFloat { -descentOfFile }
    public nonisolated var leading: CGFloat { leadingOfFile }
    public nonisolated var xHeight: CGFloat { xHeightOfFile }
    public nonisolated var capHeight: CGFloat { capHeightOfFile }
    public nonisolated var lineHeight: CGFloat { ascentOfFile + descentOfFile }
    public nonisolated func withSize(_ size: CGFloat) -> CTFont { let f = CTFont(descriptor, size: size); f.grows = grows; return f }
    public nonisolated class var familyNames: [String] { Set(FontShelf.families + Faces.families).sorted { $0.lowercased() < $1.lowercased() } }
    public nonisolated class func fontNames(forFamilyName family: String) -> [String] { let own = FontShelf.members(of: family); return own.isEmpty ? Faces.members(of: family).map(\.postScript) : own }
    public nonisolated class var systemFontSize: CGFloat { 14 }
    public nonisolated class var labelFontSize: CGFloat { 17 }
}
extension CTFontDescriptor {
    @_foreign("UIFontDescriptorAttributeName") public nonisolated struct AttributeName: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let name = Self(rawValue: "NSFontNameAttribute"), family = Self(rawValue: "NSFontFamilyAttribute"), size = Self(rawValue: "NSFontSizeAttribute"), featureSettings = Self(rawValue: "NSCTFontFeatureSettingsAttribute"), cascadeList = Self(rawValue: "NSCTFontCascadeListAttribute"), traits = Self(rawValue: "NSCTFontTraitsAttribute"), face = Self(rawValue: "NSFontFaceAttribute"), visibleName = Self(rawValue: "NSFontVisibleNameAttribute"), textStyle = Self(rawValue: "NSCTFontUIUsageAttribute"), fixedAdvance = Self(rawValue: "NSCTFontFixedAdvanceAttribute"), characterSet = Self(rawValue: "NSCTFontCharacterSetAttribute"), matrix = Self(rawValue: "NSCTFontMatrixAttribute"), symbolic = Self(rawValue: "NSCTFontSymbolicTrait")
    }
    @_foreign("UIFontDescriptorTraitKey") public nonisolated struct TraitKey: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let symbolic = Self(rawValue: "NSCTFontSymbolicTrait"), weight = Self(rawValue: "NSCTFontWeightTrait"), width = Self(rawValue: "NSCTFontProportionTrait"), slant = Self(rawValue: "NSCTFontSlantTrait")
    }
    @_foreign("UIFontDescriptorFeatureKey") public nonisolated struct FeatureKey: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ rawValue: String) { self.rawValue = rawValue }
        public static let type = Self(rawValue: "CTFeatureTypeIdentifier"), selector = Self(rawValue: "CTFeatureSelectorIdentifier"), featureIdentifier = type, typeIdentifier = selector
    }
    /// Traits and features may be named by UIKit's own keys: here they are all CoreText's.
    private nonisolated static func plain(_ a: [AttributeName: Any]) -> [NSString: Any] {
        func value(_ v: Any) -> Any { if let w = v as? UIFont.Weight { return w.rawValue }; if let s = v as? SymbolicTraits { return s.rawValue }; return v }
        var out: [NSString: Any] = [:]
        for (k, v) in a {
            if let t = v as? [TraitKey: Any] { out[k.rawValue as NSString] = Dictionary(uniqueKeysWithValues: t.map { ($0.key.rawValue as NSString, value($0.value)) }) as [NSString: Any] }
            else if let all = v as? [[FeatureKey: Any]] { out[k.rawValue as NSString] = all.map { one in Dictionary(uniqueKeysWithValues: one.map { (AnyHashable($0.key.rawValue as NSString), $0.value) }) as [AnyHashable: Any] } }
            else { out[k.rawValue as NSString] = v }
        }
        return out
    }
    public nonisolated convenience init(fontAttributes a: [AttributeName: Any]) { self.init(Self.plain(a)) }
    public nonisolated convenience init(name: String, matrix: CGAffineTransform) { self.init([kCTFontNameAttribute: name, kCTFontMatrixAttribute: NSValue(cgAffineTransform: matrix)]) }
    public nonisolated convenience init(name: String, size: CGFloat) { self.init([kCTFontNameAttribute: name, kCTFontSizeAttribute: size]) }
    @_foreign("UIFontDescriptorSymbolicTraits") public nonisolated struct SymbolicTraits: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let traitItalic = Self(rawValue: 1), traitBold = Self(rawValue: 2), traitExpanded = Self(rawValue: 32), traitCondensed = Self(rawValue: 64), traitMonoSpace = Self(rawValue: 1024)
        public static let traitVertical = Self(rawValue: 1 << 11), traitUIOptimized = Self(rawValue: 1 << 12), traitTightLeading = Self(rawValue: 1 << 15), traitLooseLeading = Self(rawValue: 1 << 16)
        public static let classMask = Self(rawValue: 0xF000_0000), classOldStyleSerifs = Self(rawValue: 1 << 28), classTransitionalSerifs = Self(rawValue: 2 << 28), classModernSerifs = Self(rawValue: 3 << 28), classClarendonSerifs = Self(rawValue: 4 << 28), classSlabSerifs = Self(rawValue: 5 << 28)
        public static let classFreeformSerifs = Self(rawValue: 7 << 28), classSansSerif = Self(rawValue: 8 << 28), classOrnamentals = Self(rawValue: 9 << 28), classScripts = Self(rawValue: 10 << 28), classSymbolic = Self(rawValue: 12 << 28)
    }
    public nonisolated var symbolicTraits: SymbolicTraits { SymbolicTraits(rawValue: signs) }
    @_foreign("UIFontDescriptorSystemDesign") public nonisolated struct SystemDesign: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let `default` = Self(rawValue: "NSCTFontUIFontDesignDefault"), rounded = Self(rawValue: "NSCTFontUIFontDesignRounded"), monospaced = Self(rawValue: "NSCTFontUIFontDesignMonospaced"), serif = Self(rawValue: "NSCTFontUIFontDesignSerif")
    }
    /// The system's font in another of its forms. A font of a file has no other.
    public nonisolated func withDesign(_ d: SystemDesign) -> CTFontDescriptor? {
        guard file == nil, face == nil else { return nil }
        // Of a name that the system's fonts have no more is left than how heavy they are.
        let w = CTFont(self, size: 12).weight, plain = name == nil && family == nil ? self : CTFontDescriptor.system(w).adding(size.map { [kCTFontSizeAttribute: $0] } ?? [:])
        return plain.adding([kCTFontTraitsAttribute: (plain.attributes[kCTFontTraitsAttribute] as? [NSString: Any] ?? [:]).merging([CTFontDescriptor.design: d.rawValue]) { $1 }])
    }
    /// The same family with these traits. Nil when a family of files has no such member.
    public nonisolated func withSymbolicTraits(_ t: SymbolicTraits) -> CTFontDescriptor? { with(signs: t.rawValue) }
    public nonisolated func withSize(_ size: CGFloat) -> CTFontDescriptor { adding([kCTFontSizeAttribute: size]) }
    public nonisolated func withFamily(_ f: String) -> CTFontDescriptor { CTFontDescriptor(attributes.filter { ![kCTFontNameAttribute, CTFontDescriptor.style].contains($0.key) }).adding([kCTFontFamilyNameAttribute: f]) }
    /// The one of its family that is called so: "Bold".
    public nonisolated func withFace(_ f: String) -> CTFontDescriptor {
        let named = file?.family ?? face?.family ?? family
        return CTFontDescriptor(attributes.filter { $0.key != kCTFontNameAttribute }).adding([kCTFontFamilyNameAttribute: named ?? "", CTFontDescriptor.style: f])
    }
    public nonisolated class func preferredFontDescriptor(withTextStyle s: UIFont.TextStyle, compatibleWith t: UITraitCollection? = nil) -> CTFontDescriptor { let f = UIFont.preferredFont(forTextStyle: s, compatibleWith: t); return f.descriptor.withSize(f.size) }
    public nonisolated var pointSize: CGFloat { size ?? 0 }
    public nonisolated var postscriptName: String { CTFont(self, size: 12).names.postScript }
    public nonisolated var fontAttributes: [AttributeName: Any] { Dictionary(uniqueKeysWithValues: attributes.map { (AttributeName(rawValue: $0.key as String), ($0.value as? String).map { $0 as NSString } ?? ($0.value as? CGFloat).map { NSNumber(value: Double($0)) } ?? $0.value) }) }
    /// What was said of it, or what the font that it finds says.
    public nonisolated func object(forKey k: AttributeName) -> Any? {
        if k == .traits { return CTFontCopyTraits(CTFont(self, size: 12)) }
        if let it = attributes[k.rawValue as NSString] { return it }
        let n = CTFont(self, size: 12).names
        return switch k { case .name: n.postScript; case .family: n.family; case .face: n.style; case .visibleName: n.full; case .size: pointSize; default: nil }
    }
    public nonisolated func matchingFontDescriptors(withMandatoryKeys keys: Set<AttributeName>?) -> [CTFontDescriptor] { found }
    public nonisolated func withMatrix(_ m: CGAffineTransform) -> CTFontDescriptor { adding([kCTFontMatrixAttribute: NSValue(holding: m)]) }
    public nonisolated func addingAttributes(_ a: [AttributeName: Any] = [:]) -> CTFontDescriptor { adding(Self.plain(a)) }
}
public nonisolated final class UIFontMetrics: NSObject, @unchecked Sendable {
    let style: UIFont.TextStyle
    public init(forTextStyle style: UIFont.TextStyle) { self.style = style }
    public static let `default` = UIFontMetrics(forTextStyle: .body)
    /// As the lines of its style grow, and not its letters
    public func scaledValue(for v: CGFloat) -> CGFloat { scaledValue(for: v, compatibleWith: nil) }
    public func scaledFont(for f: UIFont) -> UIFont { scaledFont(for: f, compatibleWith: nil) }
    public func scaledValue(for v: CGFloat, compatibleWith traits: UITraitCollection?) -> CGFloat { let c = (traits ?? .current).preferredContentSizeCategory; let k = Phone.current.scale; return c == .large ? v : (v * style.line(c) / style.line() * k).rounded() / k }
    public func scaledFont(for f: UIFont, compatibleWith traits: UITraitCollection?) -> UIFont { f.scaled(style, .infinity, traits) }
    public func scaledFont(for f: UIFont, maximumPointSize most: CGFloat, compatibleWith traits: UITraitCollection? = nil) -> UIFont { f.scaled(style, most, traits) }
}

// MARK: Measures

@_foreign public nonisolated struct UIEdgeInsets: Hashable, Sendable {
    public var top: CGFloat, left: CGFloat, bottom: CGFloat, right: CGFloat
    public init() { (top, left, bottom, right) = (0, 0, 0, 0) }
    public init(top: CGFloat, left: CGFloat, bottom: CGFloat, right: CGFloat) { (self.top, self.left, self.bottom, self.right) = (top, left, bottom, right) }
    public static let zero = Self()
}
@_foreign public nonisolated struct NSDirectionalRectEdge: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let top = Self(rawValue: 1), leading = Self(rawValue: 2), bottom = Self(rawValue: 4), trailing = Self(rawValue: 8), all = Self(rawValue: 15) }
@_foreign public nonisolated struct NSDirectionalEdgeInsets: Hashable, Sendable {
    public var top: CGFloat, leading: CGFloat, bottom: CGFloat, trailing: CGFloat
    public init(top: CGFloat = 0, leading: CGFloat = 0, bottom: CGFloat = 0, trailing: CGFloat = 0) { (self.top, self.leading, self.bottom, self.trailing) = (top, leading, bottom, trailing) }
    public static let zero = Self()
}
extension CGRect {
    public nonisolated func inset(by i: UIEdgeInsets) -> CGRect { CGRect(x: minX + i.left, y: minY + i.top, width: width - i.left - i.right, height: height - i.top - i.bottom) }
}
@_foreign public nonisolated struct UIOffset: Hashable, Sendable { public var horizontal: CGFloat, vertical: CGFloat; public init(horizontal: CGFloat = 0, vertical: CGFloat = 0) { (self.horizontal, self.vertical) = (horizontal, vertical) }; public static let zero = Self() }
extension UIEdgeInsets: _Structure { public nonisolated var _numbers: String? { _written(top, left, bottom, right) } }
extension NSDirectionalEdgeInsets: _Structure { public nonisolated var _numbers: String? { _written(top, leading, bottom, trailing) } }
extension UIOffset: _Structure { public nonisolated var _numbers: String? { _written(horizontal, vertical) } }
extension NSValue {
    public nonisolated convenience init(uiEdgeInsets i: UIEdgeInsets) { self.init(holding: i) }
    public nonisolated convenience init(directionalEdgeInsets i: NSDirectionalEdgeInsets) { self.init(holding: i) }
    public nonisolated convenience init(uiOffset o: UIOffset) { self.init(holding: o) }
    public nonisolated var uiEdgeInsetsValue: UIEdgeInsets { held as? UIEdgeInsets ?? .zero }
    public nonisolated var directionalEdgeInsetsValue: NSDirectionalEdgeInsets { held as? NSDirectionalEdgeInsets ?? .zero }
    public nonisolated var uiOffsetValue: UIOffset { held as? UIOffset ?? UIOffset() }
}
@_foreign public nonisolated struct UIRectEdge: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let top = Self(rawValue: 1), left = Self(rawValue: 2), bottom = Self(rawValue: 4), right = Self(rawValue: 8), all: Self = [.top, .left, .bottom, .right]
}
@_foreign public nonisolated struct UIRectCorner: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let topLeft = Self(rawValue: 1), topRight = Self(rawValue: 2), bottomLeft = Self(rawValue: 4), bottomRight = Self(rawValue: 8), allCorners = Self(rawValue: .max)
}
@_foreign public nonisolated struct UIAxis: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let horizontal = Self(rawValue: 1), vertical = Self(rawValue: 2), both: Self = [.horizontal, .vertical] }

// MARK: Drawing

open nonisolated class UIBezierPath: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    private var own = CGMutablePath()
    open var lineWidth: CGFloat = 1, lineCapStyle = CGLineCap.butt, lineJoinStyle = CGLineJoin.miter, miterLimit: CGFloat = 10, usesEvenOddFillRule = false, flatness: CGFloat = 0.6
    open override func isEqual(_ o: Any?) -> Bool {
        guard let o = o as? UIBezierPath else { return false }
        return o === self || own == o.own && lineWidth == o.lineWidth && lineCapStyle == o.lineCapStyle && lineJoinStyle == o.lineJoinStyle && miterLimit == o.miterLimit && usesEvenOddFillRule == o.usesEvenOddFillRule && flatness == o.flatness && dash == o.dash
    }
    private var dash: (lengths: [CGFloat], phase: CGFloat) = ([], 0)
    public override init() { super.init() }
    open func copy(with zone: NSZone? = nil) -> Any {
        let p = UIBezierPath()
        (p.own, p.lineWidth, p.lineCapStyle, p.lineJoinStyle, p.miterLimit, p.usesEvenOddFillRule, p.flatness, p.dash) = (own.mutableCopy()!, lineWidth, lineCapStyle, lineJoinStyle, miterLimit, usesEvenOddFillRule, flatness, dash)
        return p
    }
    public class var supportsSecureCoding: Bool { true }
    /// Each step by its number, and its points after that.
    open func encode(with c: NSCoder) {
        var all: [Double] = []
        for s in own.steps {
            let (n, points): (Double, [CGPoint]) = switch s { case .move(let p): (0, [p]); case .line(let p): (1, [p]); case .quad(let p, let a): (2, [p, a]); case .curve(let a, let b, let p): (3, [a, b, p]); case .close: (4, []) }
            all.append(n)
            for p in points { all += [Double(p.x), Double(p.y)] }
        }
        c.encode(all.map { NSNumber(value: $0) } as NSArray, forKey: "UIBezierPathSteps")
        c.encode([lineWidth, CGFloat(lineCapStyle.rawValue), CGFloat(lineJoinStyle.rawValue), miterLimit, usesEvenOddFillRule ? 1 : 0, flatness, dash.phase].map { NSNumber(value: Double($0)) } as NSArray, forKey: "UIBezierPathLooks")
        c.encode(dash.lengths.map { NSNumber(value: Double($0)) } as NSArray, forKey: "UIBezierPathDash")
    }
    public required init?(coder c: NSCoder) {
        super.init()
        func read(_ key: String) -> [CGFloat]? { (c.decodeObject(of: [NSArray.self, NSNumber.self], forKey: key) as? [NSNumber])?.map { CGFloat($0.doubleValue) } }
        guard let all = read("UIBezierPathSteps"), let looks = read("UIBezierPathLooks"), looks.count == 7 else { return nil }
        var i = 0
        func point() -> CGPoint { i += 2; return i <= all.count ? CGPoint(x: all[i - 2], y: all[i - 1]) : .zero }
        while i < all.count {
            i += 1
            switch all[i - 1] {
            case 0: own.move(to: point())
            case 1: own.addLine(to: point())
            case 2: let p = point(); own.addQuadCurve(to: p, control: point())
            case 3: let a = point(), b = point(); own.addCurve(to: point(), control1: a, control2: b)
            default: own.closeSubpath()
            }
        }
        (lineWidth, lineCapStyle, lineJoinStyle, miterLimit, usesEvenOddFillRule, flatness) = (looks[0], CGLineCap(rawValue: Int32(looks[1])) ?? .butt, CGLineJoin(rawValue: Int32(looks[2])) ?? .miter, looks[3], looks[4] != 0, looks[5])
        dash = (read("UIBezierPathDash") ?? [], looks[6])
    }
    public convenience init(rect: CGRect) { self.init(); own.addRect(rect) }
    public convenience init(ovalIn r: CGRect) { self.init(); own.addEllipse(in: r) }
    public convenience init(cgPath: CGPath) { self.init(); own.addPath(cgPath) }
    /// The system's own corners where they fit, and plain circles where they don't.
    public convenience init(roundedRect r: CGRect, cornerRadius c: CGFloat) { self.init(); let most = min(r.width, r.height) / 2; if c * 1.528665 <= most { own.addSmoothRect(r, radii: [c, c, c, c]) } else { own.addRoundedRect(in: r, cornerWidth: min(c, most), cornerHeight: min(c, most)) } }
    public convenience init(roundedRect r: CGRect, byRoundingCorners which: UIRectCorner, cornerRadii c: CGSize) {
        self.init()
        let k = min(c.width, r.width / 2, r.height / 2), at: [(CGPoint, CGPoint, UIRectCorner)] = [(CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.maxX, y: r.maxY), .topRight), (CGPoint(x: r.maxX, y: r.maxY), CGPoint(x: r.minX, y: r.maxY), .bottomRight), (CGPoint(x: r.minX, y: r.maxY), r.origin, .bottomLeft), (r.origin, CGPoint(x: r.maxX, y: r.minY), .topLeft)]
        own.move(to: CGPoint(x: r.midX, y: r.minY))
        for (corner, next, one) in at { if which.contains(one) { own.addArc(tangent1End: corner, tangent2End: next, radius: k) } else { own.addLine(to: corner) } }
        own.closeSubpath()
    }
    public convenience init(arcCenter: CGPoint, radius: CGFloat, startAngle: CGFloat, endAngle: CGFloat, clockwise: Bool) { self.init(); addArc(withCenter: arcCenter, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: clockwise) }
    open var cgPath: CGPath { get { own.copy()! } set { own = newValue.mutableCopy()! } }
    open func move(to p: CGPoint) { own.move(to: p) }
    open func addLine(to p: CGPoint) { own.addLine(to: p) }
    open func addCurve(to p: CGPoint, controlPoint1 a: CGPoint, controlPoint2 b: CGPoint) { own.addCurve(to: p, control1: a, control2: b) }
    open func addQuadCurve(to p: CGPoint, controlPoint c: CGPoint) { own.addQuadCurve(to: p, control: c) }
    /// Here `clockwise` is as it looks on the screen, with y going down.
    open func addArc(withCenter c: CGPoint, radius: CGFloat, startAngle: CGFloat, endAngle: CGFloat, clockwise: Bool) { own.addArc(center: c, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: !clockwise) }
    open func close() { own.closeSubpath() }
    open func removeAllPoints() { own = CGMutablePath() }
    open func append(_ p: UIBezierPath) { own.addPath(p.own) }
    open func apply(_ t: CGAffineTransform) { own = own.mutableCopy(using: [t])! }
    open func setLineDash(_ p: UnsafePointer<CGFloat>?, count: Int, phase: CGFloat) { dash = (p.map { Array(UnsafeBufferPointer(start: $0, count: count)) } ?? [], phase) }
    open func getLineDash(_ p: UnsafeMutablePointer<CGFloat>?, count: UnsafeMutablePointer<Int>?, phase: UnsafeMutablePointer<CGFloat>?) {
        if let p { for (i, x) in dash.0.enumerated() { p[i] = x } }
        count?.pointee = dash.0.count
        phase?.pointee = dash.1
    }
    open var isEmpty: Bool { own.isEmpty }
    open var bounds: CGRect { own.boundingBoxOfPath }
    open var currentPoint: CGPoint { own.currentPoint }
    open func contains(_ p: CGPoint) -> Bool { own.contains(p, using: usesEvenOddFillRule ? .evenOdd : .winding) }
    @MainActor private func within(_ body: (CGContext) -> Void) { guard let ctx = UIGraphicsGetCurrentContext() else { return }; ctx.saveGState(); ctx.beginPath(); ctx.addPath(own); body(ctx); ctx.restoreGState() }
    @MainActor open func fill() { within { $0.fillPath(using: usesEvenOddFillRule ? .evenOdd : .winding) } }
    @MainActor open func stroke() { within { $0.setLineWidth(lineWidth); $0.setLineCap(lineCapStyle); $0.setLineJoin(lineJoinStyle); $0.setMiterLimit(miterLimit); $0.setLineDash(phase: dash.phase, lengths: dash.lengths); $0.strokePath() } }
    @MainActor open func addClip() { guard let ctx = UIGraphicsGetCurrentContext() else { return }; ctx.beginPath(); ctx.addPath(own); ctx.clip(using: usesEvenOddFillRule ? .evenOdd : .winding) }
}

nonisolated(unsafe) private var contexts: [CGContext] = []
public nonisolated func UIGraphicsGetCurrentContext() -> CGContext? { contexts.last }
// There is one list for all threads: no other has its turn while one draws.
public nonisolated func UIGraphicsPushContext(_ c: CGContext) { _uncut(1); contexts.append(c) }
public nonisolated func UIGraphicsPopContext() { contexts.removeLast(); _uncut(-1) }
/// The marks of a drawing begun here, and its scale: nil outside of one.
nonisolated(unsafe) private var drawings: [(CGContext, CGFloat)] = []
public nonisolated func UIGraphicsBeginImageContextWithOptions(_ s: CGSize, _ opaque: Bool, _ scale: CGFloat) { let k = scale == 0 ? UIScreen.main.scale : scale, c = CGContext(marksIn: CGSize(width: s.width * k, height: s.height * k), opaque: opaque); c.scaleBy(x: k, y: k); c.base = c.pen.transform; drawings.append((c, k)); UIGraphicsPushContext(c) }
public nonisolated func UIGraphicsBeginImageContext(_ s: CGSize) { UIGraphicsBeginImageContextWithOptions(s, false, 1) }
public nonisolated func UIGraphicsGetImageFromCurrentImageContext() -> UIImage? { drawings.last.map { UIImage(marks: $0.0.still, scale: $0.1) } }
public nonisolated func UIGraphicsEndImageContext() { if drawings.popLast() != nil { UIGraphicsPopContext() } }
public nonisolated func UIRectFill(_ r: CGRect) { UIGraphicsGetCurrentContext()?.fill(r) }

public nonisolated final class UIImage: NSObject, NSSecureCoding, @unchecked Sendable {
    @_foreign public enum Orientation: Int, Sendable { case up, down, left, right, upMirrored, downMirrored, leftMirrored, rightMirrored }
    @_foreign public enum RenderingMode: Int, Sendable { case automatic, alwaysOriginal, alwaysTemplate }
    @_foreign public enum ResizingMode: Int, Sendable { case tile, stretch }
    @_foreign("UIImageSymbolVariableValueMode") public enum SymbolVariableValueMode: Int, Sendable { case automatic, color, draw }
    @_foreign("UIImageSymbolColorRenderingMode") public enum SymbolColorRenderingMode: Int, Sendable { case automatic, flat, gradient }
    @_foreign public enum SymbolScale: Int, Sendable { case `default` = -1, unspecified, small, medium, large }
    @_foreign public enum DynamicRange: Int, Sendable { case unspecified = -1, standard, constrainedHigh, high }
    @_foreign public enum SymbolWeight: Int, Sendable { case unspecified, ultraLight, thin, light, regular, medium, semibold, bold, heavy, black; public func fontWeight() -> UIFont.Weight { UIFont.Weight(rawValue: value) }; var value: CGFloat { [0, -0.8, -0.6, -0.4, 0, 0.23, 0.3, 0.4, 0.56, 0.62][rawValue] } }
    public class Configuration: NSObject, NSCopying, @unchecked Sendable {
        public internal(set) var traitCollection: UITraitCollection?, locale: Locale?
        public override init() { super.init() }
        public required init?(coder: NSCoder) { unready("how a picture is drawn out of an archive") }
        public convenience init(traitCollection t: UITraitCollection) { self.init(); traitCollection = t }
        public convenience init(locale l: Locale?) { self.init(); locale = l }
        /// What the other one says, and for the rest what this one does
        public func applying(_ other: Configuration?) -> Self { with(other?.traitCollection ?? traitCollection, other?.locale ?? locale) }
        public func withTraitCollection(_ t: UITraitCollection?) -> Self { with(t, locale) }
        public func withLocale(_ l: Locale?) -> Self { with(traitCollection, l) }
        /// Another one: who has this one keeps it as it is.
        fileprivate func with(_ t: UITraitCollection?, _ l: Locale?) -> Self { let c = twin() as! Self; (c.traitCollection, c.locale) = (t, l); return c }
        fileprivate func twin() -> Configuration { Configuration() }
        public func copy(with zone: NSZone?) -> Any { self }
    }
    public final class SymbolConfiguration: Configuration, @unchecked Sendable {
        public let pointSize: CGFloat, weight: SymbolWeight, scale: SymbolScale
        public required init?(coder: NSCoder) { unready("how a symbol is drawn out of an archive") }
        public init(pointSize: CGFloat, weight: SymbolWeight = .unspecified, scale: SymbolScale = .default) { (self.pointSize, self.weight, self.scale) = (pointSize, weight, scale) }
        public convenience init(textStyle s: UIFont.TextStyle, scale: SymbolScale = .default) { self.init(font: UIFont.preferredFont(forTextStyle: s), scale: Self.scale(scale)); isOfStyle = true }
        /// Beside very large words it isn't larger than they are, and beside the largest it is smaller.
        private static func scale(_ s: SymbolScale) -> SymbolScale { let i = UITraitCollection.current.preferredContentSizeCategory.place; return i > 8 ? .small : i > 6 && s == .large ? .medium : s }
        /// As large as the font's letters, and as bold
        public convenience init(font f: UIFont, scale: SymbolScale = .default) { self.init(pointSize: f.pointSize, weight: (1...9).compactMap(SymbolWeight.init).min { abs($0.value - f.weight) < abs($1.value - f.weight) }!, scale: scale) }
        /// Without the size and weight that it has of a style of words
        public func configurationWithoutTextStyle() -> Self { isOfStyle ? Self.init(0, .unspecified, scale, way, isMany, draws, isSoft).with(traitCollection, locale) : self }
        private var isOfStyle = false
        public convenience init(scale: SymbolScale) { self.init(pointSize: 0, scale: scale) }
        public convenience init(weight: SymbolWeight) { self.init(pointSize: 0, weight: weight) }
        public class var unspecified: SymbolConfiguration { SymbolConfiguration(pointSize: 0) }
        /// In one colour, in one that gets weaker towards the back (the tint where none is said), or in one for each layer
        enum Way: Equatable { case plain, tiers(UIColor?), each([UIColor]) }
        /// And whether it is rather in the colours that it has itself
        private(set) var way: Way?, isMany = false
        public convenience init(hierarchicalColor c: UIColor) { self.init(pointSize: 0); way = .tiers(c) }
        public convenience init(paletteColors c: [UIColor]) { self.init(pointSize: 0); way = c.isEmpty ? nil : .each(c) }
        public class func preferringMulticolor() -> SymbolConfiguration { let c = SymbolConfiguration(pointSize: 0); c.isMany = true; return c }
        public class func preferringMonochrome() -> SymbolConfiguration { let c = SymbolConfiguration(pointSize: 0); c.way = .plain; return c }
        public class func preferringHierarchical() -> SymbolConfiguration { let c = SymbolConfiguration(pointSize: 0); c.way = .tiers(nil); return c }
        var inOneWay: SymbolConfiguration { isMany ? Self.init(pointSize, weight, scale, way, false, draws, isSoft).with(traitCollection, locale) : self }
        /// Whether a variable value draws a line, where there is one, and doesn't light steps
        private(set) var draws: Bool?
        public convenience init(variableValueMode m: SymbolVariableValueMode) { self.init(pointSize: 0); draws = m == .automatic ? nil : m == .draw }
        public convenience init(colorRenderingMode m: SymbolColorRenderingMode) { self.init(pointSize: 0); isSoft = m == .automatic ? nil : m == .gradient }
        /// Whether each colour is in a gradient of its own
        private(set) var isSoft: Bool?
        /// What of its size, weight and scale it says: 17 points aren't the same as nothing.
        var given: Int { (pointSize > 0 ? 1 : 0) | (weight == .unspecified ? 0 : 2) | (scale.rawValue < 1 ? 0 : 4) }
        public func configurationWithoutPointSizeAndWeight() -> Self { Self.init(0, .unspecified, scale, way, isMany, draws, isSoft).with(traitCollection, locale) }
        public func configurationWithoutWeight() -> Self { Self.init(pointSize, .unspecified, scale, way, isMany, draws, isSoft).with(traitCollection, locale) }
        public func configurationWithoutScale() -> Self { Self.init(pointSize, weight, .default, way, isMany, draws, isSoft).with(traitCollection, locale) }
        fileprivate override func twin() -> Configuration { Self.init(pointSize, weight, scale, way, isMany, draws, isSoft) }
        required init(_ p: CGFloat, _ w: SymbolWeight, _ s: SymbolScale, _ i: Way?, _ m: Bool, _ d: Bool?, _ g: Bool?) { (pointSize, weight, scale) = (p, w, s); super.init(); (way, isMany, draws, isSoft) = (i, m, d, g) }
        /// What the other one says, and for the rest what this one does. The weight of a style of words goes after one that somebody said.
        public override func applying(_ other: Configuration?) -> Self {
            guard let o = other as? SymbolConfiguration else { return super.applying(other) }
            return Self.init(o.pointSize > 0 ? o.pointSize : pointSize, o.weight == .unspecified || o.isOfStyle && weight != .unspecified && !isOfStyle ? weight : o.weight, o.scale.rawValue < 1 ? scale : o.scale, o.way ?? way, o.isMany || isMany && o.way != .plain, o.draws ?? draws, o.isSoft ?? isSoft).with(o.traitCollection ?? traitCollection, o.locale ?? locale)
        }
        public func isEqual(to o: SymbolConfiguration?) -> Bool { o.map { $0.pointSize == pointSize && $0.weight == weight && $0.scale == scale && $0.way == way && $0.isMany == isMany && $0.draws == draws && $0.isSoft == isSoft } ?? false }
        public override func isEqual(_ o: Any?) -> Bool { isEqual(to: o as? SymbolConfiguration) }
        public override var hash: Int { Int(pointSize) &* 31 &+ weight.rawValue &* 7 &+ scale.rawValue }
        var look: Symbol.Look { over(Symbol.Look()) }
        /// What it says, and for the rest what was said before.
        func over(_ l: Symbol.Look) -> Symbol.Look { .init(size: pointSize > 0 ? pointSize : l.size, weight: weight == .unspecified ? l.weight : weight.value, scale: scale == .small ? .small : scale == .large ? .large : scale == .medium ? .medium : l.scale) }
    }
    // In an archive: a symbol by its name and size, anything else by its pixels
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) {
        c.encode(renderingMode.rawValue, forKey: "mode")
        if let n = symbolName { c.encode(n as NSString, forKey: "symbol"); if let s = more?.said { c.encode(Double(s.pointSize), forKey: "size"); c.encode(s.weight.rawValue, forKey: "weight"); c.encode(s.scale.rawValue, forKey: "scale") }; return }
        if more?.frames != nil { unready("an archive of a picture that moves") }
        c.encode(Double(scale), forKey: "px")
        if let d = pngData() { c.encode(d as NSData, forKey: "data") }
    }
    public convenience init?(coder c: NSCoder) {
        let i: UIImage
        if let n = c.decodeObject(of: NSString.self, forKey: "symbol") as String? {
            guard let s = UIImage(systemName: n, withConfiguration: c.containsValue(forKey: "size") ? SymbolConfiguration(pointSize: CGFloat(c.decodeDouble(forKey: "size")), weight: SymbolWeight(rawValue: c.decodeInteger(forKey: "weight")) ?? .unspecified, scale: SymbolScale(rawValue: c.decodeInteger(forKey: "scale")) ?? .default) : nil) else { return nil }
            i = s
        } else if let d = c.decodeObject(of: NSData.self, forKey: "data") as Data? { guard let p = UIImage(data: d, scale: CGFloat(c.decodeDouble(forKey: "px"))) else { return nil }; i = p } else { i = UIImage() }
        self.init(as: i.withRenderingMode(RenderingMode(rawValue: c.decodeInteger(forKey: "mode")) ?? .automatic))
    }
    enum Own { case pixels(CGImage), marks(CGContext), symbol(String), lines(Vector), none }
    let own: Own
    private let points: CGSize?
    public let scale: CGFloat, imageOrientation: Orientation, renderingMode: RenderingMode
    init(_ own: Own, points: CGSize?, scale: CGFloat, orientation: Orientation = .up, mode: RenderingMode = .automatic) { (self.own, self.points, self.scale, imageOrientation, renderingMode) = (own, points, scale, orientation, mode) }
    /// As large as its px are.
    convenience init(marks: CGContext, scale: CGFloat) { self.init(.marks(marks), points: CGSize(width: CGFloat(marks.width) / scale, height: CGFloat(marks.height) / scale), scale: scale) }
    public override convenience init() { self.init(.none, points: .zero, scale: 1) }
    public convenience init(cgImage: CGImage) { self.init(cgImage: cgImage, scale: 1, orientation: .up) }
    public convenience init(cgImage c: CGImage, scale: CGFloat, orientation: Orientation) {
        let scale = scale > 0 ? scale : 1, turned = [.left, .right, .leftMirrored, .rightMirrored].contains(orientation), w = CGFloat(c.width) / scale, h = CGFloat(c.height) / scale
        self.init(.pixels(c), points: turned ? CGSize(width: h, height: w) : CGSize(width: w, height: h), scale: scale, orientation: orientation)
    }
    public convenience init?(data: Data) { self.init(data: data, scale: 1) }
    public convenience init?(data: Data, scale: CGFloat) {
        guard let s = CGImageSourceCreateWithData(data as CFData, nil), let c = CGImageSourceCreateImageAtIndex(s, 0, nil) else { return nil }
        let turned = Int(number((CGImageSourceCopyPropertiesAtIndex(s, 0, nil) as NSDictionary?)?["Orientation"]) ?? 1)
        self.init(cgImage: c, scale: scale, orientation: [.up, .upMirrored, .down, .downMirrored, .leftMirrored, .right, .rightMirrored, .left][max(1, min(8, turned)) - 1])
    }
    public convenience init?(contentsOfFile path: String) { guard let data = FileManager.default.contents(atPath: path) else { return nil }; self.init(data: data) }
    /// What a catalogue calls it, and the bundle that is of
    @_spi(Modules) public internal(set) var named: (name: String, bundle: String)?
    /// Made of a catalogue's: tests still find it by its name, but it doesn't say it.
    private var isCopy = false
    func call(_ n: String, of bundle: String) { (named, isCopy) = ((n, bundle), false) }
    public override var description: String {
        let mode = switch renderingMode { case .automatic: isSymbolImage ? "automatic(template)" : "automatic(original)"; case .alwaysOriginal: "alwaysOriginal"; case .alwaysTemplate: "alwaysTemplate" }
        let name = named.flatMap { n in symbolName != nil ? "symbol(\(n.bundle): \(n.name))" : isCopy ? nil : "named(\(n.bundle.isEmpty ? "" : n.bundle + ": ")\(n.name))" } ?? symbolName.map { "symbol(system: \($0))" } ?? "anonymous"
        let kind = more?.frames != nil ? "_UIAnimatedImage" : edges != nil ? "_UIResizableImage" : "UIImage", stands = symbolName == nil && alignmentRectInsets != .zero ? " alignmentRectInsets=" + NSCoder.string(for: alignmentRectInsets) : ""
        return "<\(kind):0x\(String(UInt(bitPattern: ObjectIdentifier(self)), radix: 16)) \(name) \(NSCoder.string(for: size))\(stands) renderingMode=\(mode)>"
    }
    /// Another one that is the same
    convenience init(as i: UIImage) { self.init(i.own, points: i.points, scale: i.scale, orientation: i.imageOrientation, mode: i.renderingMode); (symbolLook, tint, edges, looks, named, more, isCopy) = (i.symbolLook, i.tint, i.edges, i.looks, i.named, i.more, true) }
    /// What few pictures have: Pictures.swift
    struct More { var frames: [UIImage]?, lasts = 0.0, align: UIEdgeInsets?, base: CGFloat?, flips = false, said: SymbolConfiguration?, value: Double?, asset: UIImageAsset?, recipe: AnyObject?, label: String?, sign: String?, traits: UITraitCollection? }
    var more: More?
    func with(more change: (inout More) -> Void) -> UIImage { let i = with(); var m = more ?? More(); change(&m); i.more = m; return i }
    /// What a catalogue has for light, for dark, and for both with more contrast, when they aren't the same. It is one of them, and what an
    /// app makes of it is of that one alone: it has no others.
    var looks: [UIImage]?
    func with(traits t: UITraitCollection) { var m = more ?? More(); m.traits = t; more = m }
    /// The one that a view shows where these hold
    @_spi(Modules) public func seen(_ t: UITraitCollection) -> UIImage { looks?[Catalogue.look(t)] ?? more?.asset?.image(with: t) ?? self }
    /// Nil for a name that Apple has no symbol for. Its drawings are its own and aren't here: Symbols.swift has ours, and says how large each is.
    public convenience init?(systemName: String, withConfiguration c: Configuration?) { guard Symbol.isKnown(systemName) else { return nil }; self.init(.symbol(systemName), points: nil, scale: 3); if let c = c as? SymbolConfiguration { say(c) } }
    /// Two symbols are equal when nobody could see which is which.
    public override func isEqual(_ o: Any?) -> Bool {
        guard let o = o as? UIImage, o !== self else { return o as? UIImage === self }
        switch (own, o.own) {
        case (.symbol(let a), .symbol(let b)): guard a == b, symbolLook == o.symbolLook, (more?.said?.given ?? 0) == (o.more?.said?.given ?? 0) else { return false }
        // Of pixels, those of the same picture are, and not those that only look like them.
        case (.pixels(let a), .pixels(let b)): guard a === b, scale == o.scale, imageOrientation == o.imageOrientation, alignmentRectInsets == o.alignmentRectInsets, capInsets == o.capInsets, resizingMode == o.resizingMode else { return false }
        default: guard isNothing, o.isNothing else { return false }
        }
        return renderingMode == o.renderingMode && tint == o.tint && more?.value == o.more?.value && more?.said?.way == o.more?.said?.way && (more?.said?.isMany ?? false) == (o.more?.said?.isMany ?? false)
    }
    public override var hash: Int { switch own { case .symbol: Int(size.width * 3) &* 1009 &+ Int(size.height * 3) &+ (more?.value.map(\.hashValue) ?? 0); case .pixels(let c): ObjectIdentifier(c).hashValue; case .none: 0; default: isNothing ? 0 : super.hash } }
    /// Also one that was drawn without any room
    private var isNothing: Bool { switch own { case .none: true; case .marks(let c): c.width == 0 || c.height == 0; default: false } }
    func take(_ c: Configuration) { if let c = c as? SymbolConfiguration { say(c) } }
    func take(_ a: UIImageAsset) { var m = more ?? More(); m.asset = a; more = m }
    private func say(_ c: SymbolConfiguration) { symbolLook = c.over(symbolLook); var m = more ?? More(); m.said = m.said?.applying(c) ?? c; more = m }
    public private(set) var symbolLook = Symbol.Look()
    /// A symbol as somebody wants it who shows it: what it says itself goes before that, and its colours also before those that the symbol has.
    func shown(by c: SymbolConfiguration) -> UIImage {
        guard symbolName != nil, more?.said != nil || symbolLook == Symbol.Look() else { return self }
        let i = with(look: c.look), own = more?.said
        i.more?.said = nil
        i.say(own.map { (own?.way == nil ? c : c.inOneWay).applying($0) } ?? c)
        return i
    }
    public var size: CGSize { points ?? symbolName.map { Symbol($0).size(symbolLook) } ?? .zero }
    public var symbolName: String? { if case .symbol(let name) = own { name } else { nil } }
    /// Of one of Core Image: its px are made when it is drawn, and who asks for them gets none.
    @_spi(Modules) public convenience init(recipe: AnyObject, px: CGImage, scale: CGFloat, orientation: Orientation) { self.init(cgImage: px, scale: scale, orientation: orientation); more = More(recipe: recipe) }
    @_spi(Modules) public var recipe: AnyObject? { more?.recipe }
    public var cgImage: CGImage? { switch own { case .pixels(let c): recipe == nil ? c : nil; case .none: nil; case .marks(let ctx): ctx.makeImage(); case .symbol(let name): MainActor.assumeIsolated { bare(Symbol(name)) }; case .lines: MainActor.assumeIsolated { pixels() } } }
    /// Its px as it is seen: a symbol has its colours and its room there.
    @_spi(Modules) public var seenImage: CGImage? { symbolName == nil ? cgImage : MainActor.assumeIsolated { pixels() } }
    public func withRenderingMode(_ m: RenderingMode) -> UIImage { m == renderingMode ? self : with(m) }
    func with(_ m: RenderingMode? = nil, look: Symbol.Look? = nil) -> UIImage { let i = UIImage(own, points: points, scale: scale, orientation: imageOrientation, mode: m ?? renderingMode); (i.symbolLook, i.tint, i.edges, i.looks, i.named, i.more) = (look ?? symbolLook, tint, edges, nil, named, more); i.more?.asset = nil; i.isCopy = true; return i }
    public func withConfiguration(_ c: Configuration) -> UIImage {
        let of = c.traitCollection.map(seen) ?? self
        guard let c = c as? SymbolConfiguration else { let i = of.with(); if let t = c.traitCollection { i.with(traits: t) }; return i }
        let i = of.with(look: Symbol.Look()); i.more?.said = nil; i.say(c); return i
    }
    public func applyingSymbolConfiguration(_ c: SymbolConfiguration) -> UIImage? { let i = with(); i.say(c); return i }
    private(set) var edges: Edges?
    public var capInsets: UIEdgeInsets { edges?.caps ?? .zero }
    /// Whoever made it said how it is stretched.
    @_spi(Modules) public var isStretched: Bool { edges != nil }
    public var resizingMode: ResizingMode { edges.map { $0.tiles ? .tile : .stretch } ?? .tile }
    public var isSymbolImage: Bool { symbolName != nil }
    /// The colour it is drawn in, which `withTintColor` gave it.
    @_spi(Modules) public private(set) var tint: UIColor?
    public func withTintColor(_ c: UIColor, renderingMode m: RenderingMode = .automatic) -> UIImage { let i = with(m); i.tint = c; return i }
    public func withTintColor(_ c: UIColor) -> UIImage { withTintColor(c, renderingMode: .automatic) }
    /// A picture is made on any thread, as its bytes are; what draws it here is the main actor's by name only.
    private func anywhere<T>(_ make: @MainActor () -> T) -> T { withoutActuallyEscaping(make) { unsafeBitCast($0, to: (() -> T).self)() } }
    /// As large as it fits into that.
    public func preparingThumbnail(of room: CGSize) -> UIImage? {
        guard size.width > 0, size.height > 0, room.width > 0, room.height > 0 else { return nil }
        let k = min(room.width / size.width, room.height / size.height), to = CGSize(width: max(1, (size.width * k * scale).rounded()) / scale, height: max(1, (size.height * k * scale).rounded()) / scale)
        return anywhere { pixels(to, scale: scale) }.map { i in if let own = cgImage { i.asShown(of: own) }; return UIImage(cgImage: i, scale: scale, orientation: .up) }
    }
    public func byPreparingThumbnail(ofSize size: CGSize) async -> UIImage? { await MainActor.run { preparingThumbnail(of: size) } }
    public func preparingForDisplay() -> UIImage? { UIImage(as: self) }
    public func resizableImage(withCapInsets c: UIEdgeInsets, resizingMode m: ResizingMode = .tile) -> UIImage { let i = with(); i.edges = Edges(caps: c, tiles: m == .tile); return i }
    /// The px go into the file as they lie, and the turn and how many there are for a point are written down beside them.
    func file(_ kind: String, _ looks: [CFString: Any] = [:]) -> Data? {
        let d = NSMutableData()
        var (c, way): (CGImage?, Int) = (nil, 1)
        if case .pixels(let i) = own, tint == nil, edges == nil { (c, way) = (i, exif) } else if case .marks(let m) = own, tint == nil, edges == nil, let i = m.makeImage(), i.bitsPerComponent == 16 { (c, way) = (i, exif) } else { c = anywhere { pixels() } }
        // What has room for more colours than sRGB goes into a PNG in those of Display P3.
        if kind == "public.png", let i = c, i.colorSpace?.name == CGColorSpace.extendedSRGB, let p3 = CGContext(data: nil, width: i.width, height: i.height, bitsPerComponent: 16, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.displayP3)!, bitmapInfo: (i.alphaInfo == .noneSkipLast ? CGImageAlphaInfo.noneSkipLast : .premultipliedLast).rawValue) {
            p3.draw(i, in: CGRect(x: 0, y: 0, width: i.width, height: i.height))
            c = p3.makeImage()
        }
        guard let c, let to = CGImageDestinationCreateWithData(d, kind as CFString, 1, nil) else { return nil }
        let inch: [CFString: Any] = [kCGImagePropertyTIFFXResolution: 72 * scale, kCGImagePropertyTIFFYResolution: 72 * scale, kCGImagePropertyTIFFResolutionUnit: 2, kCGImagePropertyTIFFOrientation: way]
        CGImageDestinationAddImage(to, c, looks.merging([kCGImagePropertyOrientation: way, kCGImagePropertyDPIWidth: 72 * scale, kCGImagePropertyDPIHeight: 72 * scale, kCGImagePropertyTIFFDictionary: inch]) { $1 } as CFDictionary)
        return CGImageDestinationFinalize(to) ? d as Data : nil
    }
    public func pngData() -> Data? { file("public.png") }
    public func jpegData(compressionQuality q: CGFloat) -> Data? { file("public.jpeg", [kCGImageDestinationLossyCompressionQuality: q]) }
    @MainActor public func draw(in r: CGRect) { draw(in: r, blendMode: .normal, alpha: 1) }
    @MainActor public func draw(in r: CGRect, blendMode: CGBlendMode, alpha: CGFloat) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let list = DisplayList()
        // Drawn by an app, one that looks the other way from right to left does that too.
        if UITraitCollection.current.layoutDirection == .rightToLeft, turns { list.mirror(in: r) }
        // A template is a shape for the colour that one fills with here.
        put(into: list, in: r, tint: renderingMode == .alwaysTemplate ? ctx.pen.fill : nil, blend: blendMode, opacity: alpha, by: ctx.interpolationQuality.way, per: edges == nil || ctx.base.a <= 0 ? nil : ctx.base.a)
        ctx.add(.list(list))
    }
    /// It looks the other way where one reads from the right.
    var turns: Bool { flipsForRightToLeftLayoutDirection || symbolName.map { Symbol($0).turns } == true }
    @MainActor public func draw(at p: CGPoint) { draw(in: CGRect(origin: p, size: size)) }
    @MainActor public func draw(at p: CGPoint, blendMode: CGBlendMode, alpha: CGFloat) { draw(in: CGRect(origin: p, size: size), blendMode: blendMode, alpha: alpha) }
}

// MARK: What Xcode shows as a swatch or a picture in the code

public func _macro_colorLiteral(red r: Float, green g: Float, blue b: Float, alpha a: Float) -> UIColor { UIColor(red: CGFloat(r), green: CGFloat(g), blue: CGFloat(b), alpha: CGFloat(a)) }
@_disfavoredOverload public func _macro_colorLiteral(red r: Float, green g: Float, blue b: Float, alpha a: Float) -> CGColor { CGColor(srgbRed: CGFloat(r), green: CGFloat(g), blue: CGFloat(b), alpha: CGFloat(a)) }
public func _macro_imageLiteral(resourceName n: String) -> UIImage { guard let i = UIImage(named: n) else { fatalError("Unexpectedly found nil while unwrapping an Optional value: there is no picture \(n)") }; return i }

/// Points, sizes and the like as texts, as an archive has them
extension NSCoder {
    private class func text(_ all: [CGFloat]) -> String { all.map { String(format: "%.17g", Double($0)) }.joined(separator: ", ") }
    public class func string(for p: CGPoint) -> String { "{\(text([p.x, p.y]))}" }
    public class func string(for s: CGSize) -> String { "{\(text([s.width, s.height]))}" }
    public class func string(for v: CGVector) -> String { "{\(text([v.dx, v.dy]))}" }
    public class func string(for r: CGRect) -> String { "{\(string(for: r.origin)), \(string(for: r.size))}" }
    public class func string(for o: UIOffset) -> String { "{\(text([o.horizontal, o.vertical]))}" }
    public class func string(for i: UIEdgeInsets) -> String { "{\(text([i.top, i.left, i.bottom, i.right]))}" }
    public class func string(for i: NSDirectionalEdgeInsets) -> String { "{\(text([i.top, i.leading, i.bottom, i.trailing]))}" }
    public class func string(for t: CGAffineTransform) -> String { "[\(text([t.a, t.b, t.c, t.d, t.tx, t.ty]))]" }
    /// What isn't such a text is all zeros.
    private class func numbers(_ s: String, _ n: Int) -> [CGFloat] { let all = s.split { !"0123456789.-+e".contains($0) }.map { CGFloat(Double($0) ?? 0) }; return all.count == n ? all : Array(repeating: 0, count: n) }
    public class func cgPoint(for s: String) -> CGPoint { let n = numbers(s, 2); return CGPoint(x: n[0], y: n[1]) }
    public class func cgSize(for s: String) -> CGSize { let n = numbers(s, 2); return CGSize(width: n[0], height: n[1]) }
    public class func cgVector(for s: String) -> CGVector { let n = numbers(s, 2); return CGVector(dx: n[0], dy: n[1]) }
    public class func cgRect(for s: String) -> CGRect { let n = numbers(s, 4); return CGRect(x: n[0], y: n[1], width: n[2], height: n[3]) }
    public class func uiOffset(for s: String) -> UIOffset { let n = numbers(s, 2); return UIOffset(horizontal: n[0], vertical: n[1]) }
    public class func uiEdgeInsets(for s: String) -> UIEdgeInsets { let n = numbers(s, 4); return UIEdgeInsets(top: n[0], left: n[1], bottom: n[2], right: n[3]) }
    public class func nsDirectionalEdgeInsets(for s: String) -> NSDirectionalEdgeInsets { let n = numbers(s, 4); return NSDirectionalEdgeInsets(top: n[0], leading: n[1], bottom: n[2], trailing: n[3]) }
    public class func cgAffineTransform(for s: String) -> CGAffineTransform { let n = numbers(s, 6); return CGAffineTransform(a: n[0], b: n[1], c: n[2], d: n[3], tx: n[4], ty: n[5]) }
}
