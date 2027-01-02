@_spi(Modules) import UIKit

// What a view keeps and what it is given. Outside a tree a state is a box of its own, and the environment has the usual values.

@preconcurrency public protocol DynamicProperty { mutating func update() }
extension DynamicProperty { public mutating func update() {} }
final class Box_<T> { var value: T; init(_ v: T) { value = v } }

@propertyWrapper public struct State<Value>: DynamicProperty {
    var own: Cell<Value>
    public init(wrappedValue: Value) { own = Cell(wrappedValue) }
    public init(initialValue: Value) { own = Cell(initialValue) }
    /// What the compiler calls for `@State var x = value`: the value is made once, when the view is first shown, however often the view itself is made.
    public init(_later make: @autoclosure @escaping () -> Value) { own = Cell(later: make) }
    public var wrappedValue: Value { get { own.value } nonmutating set { own.value = newValue } }
    public var projectedValue: Binding<Value> { Binding(of: own, get: { [own] in own.value }, set: { [own] in own.value = $0 }) }
}
/// A state whose first value is made once, when the view is first shown, however often the view itself is made. A `@State` of
/// SwiftUI's is that today; adapt.py makes this of those that nobody else gives a value to.
@propertyWrapper public struct LateState<Value>: DynamicProperty {
    var own: Cell<Value>
    public init(wrappedValue: @autoclosure @escaping () -> Value) { own = Cell(later: wrappedValue) }
    public var wrappedValue: Value { get { own.value } nonmutating set { own.value = newValue } }
    public var projectedValue: Binding<Value> { Binding(of: own, get: { [own] in own.value }, set: { [own] in own.value = $0 }) }
}
extension LateState: @unchecked Sendable where Value: Sendable {}
extension State where Value: ExpressibleByNilLiteral { public init() { self.init(wrappedValue: nil) } }
extension State: @unchecked Sendable where Value: Sendable {}

/// Where a value is that somebody else keeps: in what, and by which way from there. Two that say the same are the same, whoever
/// made them, so a view that is given a binding again isn't asked again for it. Nobody knows where it is if an app has its own way.
class Source {
    let of: AnyObject?, steps: [AnyHashable]
    init(_ of: AnyObject?, _ steps: [AnyHashable]) { (self.of, self.steps) = (of, steps) }
    final func same(_ o: AnyObject) -> Bool { self === o || of != nil && (o as? Source).map { $0.of === of && $0.steps == steps && says(as: $0) } ?? false }
    func says(as o: Source) -> Bool { true }
}
final class Place<Value>: Source {
    let get: () -> Value, put: (Value, Transaction) -> Void
    /// What was there when it was made, where nobody notes who reads it: an ObservableObject only says that something in it changes. Who is given
    /// another value is asked again.
    let seen: Value?
    init(_ of: AnyObject?, _ steps: [AnyHashable], _ get: @escaping () -> Value, _ put: @escaping (Value, Transaction) -> Void, seen: Value? = nil) { (self.get, self.put, self.seen) = (get, put, seen); super.init(of, steps) }
    override func says(as o: Source) -> Bool { guard let seen else { return true }; return (o as? Place<Value>)?.seen.map { alike($0, seen) } ?? false }
}
@propertyWrapper @dynamicMemberLookup public struct Binding<Value>: DynamicProperty {
    let place: Place<Value>
    public var transaction = Transaction()
    public init(get: @escaping () -> Value, set: @escaping (Value) -> Void) { place = Place(nil, [], get) { v, _ in set(v) } }
    public init(get: @escaping () -> Value, set: @escaping (Value, Transaction) -> Void) { place = Place(nil, [], get, set) }
    init(of: AnyObject?, _ steps: [AnyHashable] = [], seen: Value? = nil, get: @escaping () -> Value, set: @escaping (Value) -> Void) { place = Place(of, steps, get, { v, _ in set(v) }, seen: seen) }
    public static func constant(_ v: Value) -> Binding { Binding(get: { v }, set: { _ in }) }
    public var wrappedValue: Value { get { place.get() } nonmutating set { if transaction.animation != nil { withTransaction(transaction) { place.put(newValue, transaction) } } else { place.put(newValue, transaction) } } }
    public var projectedValue: Binding<Value> { self }
    public init(projectedValue: Binding<Value>) { self = projectedValue }
    /// What a part of it is in. One that changes its value in a way of its own isn't the same as the one that doesn't.
    fileprivate var place_: AnyObject? { transaction.animation == nil ? place.of : nil }
    public subscript<T>(dynamicMember path: WritableKeyPath<Value, T>) -> Binding<T> { Binding<T>(of: place_, place.steps + [path], seen: place.seen.map { $0[keyPath: path] }, get: { wrappedValue[keyPath: path] }, set: { wrappedValue[keyPath: path] = $0 }) }
    public func transaction(_ t: Transaction) -> Binding { var b = self; b.transaction = t; return b }
    public func animation(_ a: Animation? = .default) -> Binding { var b = self; b.transaction.animation = a; return b }
    public init<V>(_ b: Binding<V>) where Value == V? { self.init(get: { b.wrappedValue }, set: { if let v = $0 { b.wrappedValue = v } }) }
    public init?(_ b: Binding<Value?>) { guard let now = b.wrappedValue else { return nil }; self.init(get: { b.wrappedValue ?? now }, set: { b.wrappedValue = $0 }) }
    public init<V: Hashable>(_ b: Binding<V>) where Value == AnyHashable { self.init(get: { b.wrappedValue }, set: { b.wrappedValue = $0.base as! V }) }
}
extension Binding: @unchecked Sendable where Value: Sendable {}
extension Binding: Identifiable where Value: Identifiable { public var id: Value.ID { wrappedValue.id } }
extension Binding where Value: MutableCollection {
    public subscript(i: Value.Index) -> Binding<Value.Element> {
        let at = i as? AnyHashable, seen = place.seen.flatMap { i >= $0.startIndex && i < $0.endIndex ? $0[i] : nil }
        return Binding<Value.Element>(of: at == nil || seen == nil && place.seen != nil ? nil : place_, place.steps + (at.map { [$0] } ?? []), seen: seen, get: { wrappedValue[i] }, set: { wrappedValue[i] = $0 })
    }
}
/// A way to several things is several ways, one to each of them.
extension Binding: Sequence where Value: MutableCollection { public typealias Element = Binding<Value.Element>; public typealias Iterator = IndexingIterator<Binding<Value>>; public typealias SubSequence = Slice<Binding<Value>> }
extension Binding: Collection where Value: MutableCollection {
    public typealias Index = Value.Index
    public typealias Indices = Value.Indices
    public var startIndex: Value.Index { wrappedValue.startIndex }
    public var endIndex: Value.Index { wrappedValue.endIndex }
    public var indices: Value.Indices { wrappedValue.indices }
    public func index(after i: Value.Index) -> Value.Index { wrappedValue.index(after: i) }
    public func formIndex(after i: inout Value.Index) { wrappedValue.formIndex(after: &i) }
}
extension Binding: BidirectionalCollection where Value: BidirectionalCollection, Value: MutableCollection {
    public func index(before i: Value.Index) -> Value.Index { wrappedValue.index(before: i) }
    public func formIndex(before i: inout Value.Index) { wrappedValue.formIndex(before: &i) }
}
extension Binding: RandomAccessCollection where Value: MutableCollection, Value: RandomAccessCollection {}

extension Bindable: Identifiable where Value: Identifiable { public var id: Value.ID { wrappedValue.id } }
@propertyWrapper @dynamicMemberLookup public struct Bindable<Value> {
    public var wrappedValue: Value
    public init(wrappedValue: Value) where Value: AnyObject & Observable { self.wrappedValue = wrappedValue }
    public init(_ v: Value) where Value: AnyObject & Observable { wrappedValue = v }
    public init(projectedValue: Bindable<Value>) where Value: AnyObject & Observable { self = projectedValue }
    public var projectedValue: Bindable<Value> { self }
    public subscript<T>(dynamicMember path: ReferenceWritableKeyPath<Value, T>) -> Binding<T> where Value: AnyObject { let on = wrappedValue; return Binding(of: on, [path], get: { on[keyPath: path] }, set: { on[keyPath: path] = $0 }) }
}
@propertyWrapper public struct StateObject<ObjectType: ObservableObject>: DynamicProperty {
    let make: () -> ObjectType
    var own = Box_<ObjectType?>(nil)
    public init(wrappedValue: @autoclosure @escaping () -> ObjectType) { make = wrappedValue }
    public var wrappedValue: ObjectType { if let v = own.value { return v }; let v = make(); own.value = v; return v }
    public var projectedValue: ObservedObject<ObjectType>.Wrapper { ObservedObject.Wrapper(on: wrappedValue) }
}
@propertyWrapper public struct ObservedObject<ObjectType: ObservableObject>: DynamicProperty {
    @dynamicMemberLookup public struct Wrapper { let on: ObjectType; public subscript<V>(dynamicMember path: ReferenceWritableKeyPath<ObjectType, V>) -> Binding<V> { let on = on; return Binding(of: on, [path], seen: on[keyPath: path], get: { on[keyPath: path] }, set: { on[keyPath: path] = $0 }) } }
    public var wrappedValue: ObjectType
    public init(wrappedValue: ObjectType) { self.wrappedValue = wrappedValue }
    public init(initialValue: ObjectType) { wrappedValue = initialValue }
    public var projectedValue: Wrapper { Wrapper(on: wrappedValue) }
}
@propertyWrapper public struct EnvironmentObject<ObjectType: ObservableObject>: DynamicProperty { public typealias Wrapper = ObservedObject<ObjectType>.Wrapper; var given: ObjectType?; public init() {}; public var wrappedValue: ObjectType { given ?? { fatalError("No ObservableObject of type \(ObjectType.self) found. A View.environmentObject(_:) for \(ObjectType.self) may be missing as an ancestor of this view.") }() }; public var projectedValue: Wrapper { Wrapper(on: wrappedValue) } }

// MARK: The environment

public protocol EnvironmentKey { associatedtype Value; static var defaultValue: Value { get } }
public struct EnvironmentValues: CustomStringConvertible {
    private var own: [ObjectIdentifier: Any] = [:]
    var told: [String: [Any]] = [:]
    /// Two with the same stamp say the same. Two with the same `looks` may have other things to do, but nobody sees it.
    private(set) var stamp = 0, looks = 0
    mutating func changed(acts: Bool = false) { stamp = Self.next(); if !acts { looks = stamp } }
    nonisolated(unsafe) private static var last = 0
    static func next() -> Int { last += 1; return last }
    @discardableResult private mutating func put<T>(_ key: ObjectIdentifier, _ was: T, _ v: T) -> Bool { if alike(was, v) { return false }; own[key] = v; changed(acts: Self.acting.contains(key)); return true }
    /// What keys that UIKit's traits have too say to those, and the stamp from when one of them said otherwise.
    private(set) var bridges: [ObjectIdentifier: (inout any UIMutableTraits) -> Void] = [:], bridged = 0
    /// The traits around all of it, which such a key is read from where nothing here says it
    var outside: UITraitCollection?
    nonisolated(unsafe) private static var known: [ObjectIdentifier: (any UITraitBridgedEnvironmentKey.Type)?] = [:]
    private static func bridge<K: EnvironmentKey>(_ k: K.Type) -> (any UITraitBridgedEnvironmentKey.Type)? {
        if let was = known[ObjectIdentifier(k)] { return was }
        let b = k as? any UITraitBridgedEnvironmentKey.Type
        known[ObjectIdentifier(k)] = .some(b)
        return b
    }
    private static func writer<K: UITraitBridgedEnvironmentKey>(_ k: K.Type, _ v: Any) -> (inout any UIMutableTraits) -> Void { { t in if let v = v as? K.Value { K.write(to: &t, value: v) } } }
    private static func read<K: UITraitBridgedEnvironmentKey>(_ k: K.Type, _ t: UITraitCollection) -> Any { K.read(from: t) }
    public init() {}
    public subscript<K: EnvironmentKey>(key: K.Type) -> K.Value {
        get {
            if let v = own[ObjectIdentifier(key)] { return v as? K.Value ?? K.defaultValue }
            guard let outside, let b = Self.bridge(key) else { return K.defaultValue }
            return Self.read(b, outside) as? K.Value ?? K.defaultValue
        }
        set { if put(ObjectIdentifier(key), self[key], newValue), let b = Self.bridge(key) { bridges[ObjectIdentifier(key)] = Self.writer(b, newValue); bridged = stamp } }
    }
    public subscript<T: AnyObject & Observable>(type: T.Type) -> T? { get { own[ObjectIdentifier(type)] as? T } set { if own[ObjectIdentifier(type)] as? T !== newValue { own[ObjectIdentifier(type)] = newValue; changed() } } }
    subscript<T: AnyObject>(objectOf type: T.Type) -> T? { get { own[ObjectIdentifier(type)] as? T } set { if own[ObjectIdentifier(type)] as? T !== newValue { own[ObjectIdentifier(type)] = newValue; changed() } } }
    public var description: String { "\(own)" }
    /// Itself, or the one from before if that says the same. Who gets the same stamp as the last time has nothing to do.
    func kept(_ before: EnvironmentValues) -> EnvironmentValues {
        guard stamp != before.stamp, own.count == before.own.count, told.count == before.told.count else { return self }
        if outside !== before.outside, Self.known.values.contains(where: { $0 != nil }), outside?.isEqual(before.outside) != true { return self }
        var new = self, same = true
        for (k, v) in told { guard let was = before.told[k] else { return self }; if !alikeAll(v, was) { if Self.tellingWhatToDo.contains(k) { same = false } else { return self } } }
        for (k, v) in own { guard let was = before.own[k] else { return self }; if !alikeAny(v, was) { if Self.acting.contains(k) { same = false } else { return self } } }
        new.looks = before.looks
        return same ? before : new
    }
    /// What it says otherwise than `e`, by name; nil for what it says no more.
    func beyond(_ e: EnvironmentValues) -> Beyond? {
        guard stamp != e.stamp else { return nil }
        var out = Beyond()
        for k in Set(own.keys).union(e.own.keys) { if let a = own[k], let b = e.own[k], alikeAny(a, b) { continue }; out.own[k] = .some(own[k]) }
        for k in Set(told.keys).union(e.told.keys) { if let a = told[k], let b = e.told[k], alikeAll(a, b) { continue }; out.told[k] = .some(told[k]) }
        return out.own.isEmpty && out.told.isEmpty ? nil : out
    }
    /// The same for who was in `e` and is where `b` came from now. What was said on the way from `e` to this one counts more.
    mutating func take(_ b: Beyond, from e: EnvironmentValues) {
        for (k, v) in b.own { switch (own[k], e.own[k]) { case (nil, nil): own[k] = v; case (let x?, let y?) where alikeAny(x, y): own[k] = v; default: break } }
        for (k, v) in b.told { switch (told[k], e.told[k]) { case (nil, nil): told[k] = v; case (let x?, let y?) where alikeAll(x, y): told[k] = v; default: break } }
        changed()
    }
    struct Beyond {
        var own: [ObjectIdentifier: Any?] = [:], told: [String: [Any]?] = [:]
        func says(_ b: Beyond) -> Bool {
            own.count == b.own.count && told.count == b.told.count
                && own.allSatisfy { k, v in b.own[k].map { w in v == nil && w == nil || v != nil && w != nil && alikeAny(v!, w!) } == true }
                && told.allSatisfy { k, v in b.told[k].map { w in v == nil && w == nil || v != nil && w != nil && alikeAll(v!, w!) } == true }
        }
    }
    subscript<T>(own name: OwnKey<T>) -> T { get { own[ObjectIdentifier(name)] as? T ?? name.usual } set { put(ObjectIdentifier(name), self[own: name], newValue) } }
}
final class OwnKey<T>: @unchecked Sendable { let usual: T; init(_ u: T) { usual = u } }

@propertyWrapper public struct Environment<Value>: DynamicProperty {
    enum Own { case path(KeyPath<EnvironmentValues, Value>), object((EnvironmentValues) -> Value) }
    let own: Own
    var given: EnvironmentValues?
    public init(_ path: KeyPath<EnvironmentValues, Value>) { own = .path(path) }
    public init(_ type: Value.Type) where Value: AnyObject & Observable { own = .object { $0[type] ?? { fatalError("No Observable object of type \(type) found. A View.environmentObject(_:) for \(type) may be missing as an ancestor of this view.") }() } }
    public init<T: AnyObject & Observable>(_ type: T.Type) where Value == T? { own = .object { $0[type] } }
    public var wrappedValue: Value { switch own { case .path(let p): (given ?? EnvironmentValues())[keyPath: p]; case .object(let get): get(given ?? EnvironmentValues()) } }
}

public enum ScenePhase: Int, Comparable, Sendable { case background, inactive, active; public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue } }
public enum ColorScheme: CaseIterable, Sendable { case light, dark; public init?(_ s: UIUserInterfaceStyle) { switch s { case .light: self = .light; case .dark: self = .dark; default: return nil } } }
public enum ColorSchemeContrast: CaseIterable, Sendable { case standard, increased; public init?(_ c: UIAccessibilityContrast) { switch c { case .normal: self = .standard; case .high: self = .increased; default: return nil } } }
public enum LayoutDirection: CaseIterable, Sendable { case leftToRight, rightToLeft }
public enum UserInterfaceSizeClass: Sendable { case compact, regular; public init?(_ c: UIUserInterfaceSizeClass) { switch c { case .compact: self = .compact; case .regular: self = .regular; default: return nil } } }
public enum LegibilityWeight: Sendable { case regular, bold; public init?(_ w: UILegibilityWeight) { switch w { case .regular: self = .regular; case .bold: self = .bold; default: return nil } } }
public enum DynamicTypeSize: Int, CaseIterable, Comparable, Hashable, Sendable {
    case xSmall, small, medium, large, xLarge, xxLarge, xxxLarge, accessibility1, accessibility2, accessibility3, accessibility4, accessibility5
    public var isAccessibilitySize: Bool { self >= .accessibility1 }
    public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }
    public init?(_ c: UIContentSizeCategory) { guard let i = UIContentSizeCategory.all.firstIndex(of: c) else { return nil }; self.init(rawValue: i) }
}
/// What `DynamicTypeSize` was called before, which apps still ask for.
public enum ContentSizeCategory: Hashable, CaseIterable, Sendable {
    case extraSmall, small, medium, large, extraLarge, extraExtraLarge, extraExtraExtraLarge, accessibilityMedium, accessibilityLarge, accessibilityExtraLarge, accessibilityExtraExtraLarge, accessibilityExtraExtraExtraLarge
    public init?(_ c: UIContentSizeCategory) { guard let s = DynamicTypeSize(c) else { return nil }; self = Self.allCases[s.rawValue] }
    var size: DynamicTypeSize { DynamicTypeSize(rawValue: Self.allCases.firstIndex(of: self)!)! }
    public var isAccessibilityCategory: Bool { size.isAccessibilitySize }
    public static func < (a: Self, b: Self) -> Bool { a.size < b.size }
    public static func <= (a: Self, b: Self) -> Bool { a.size <= b.size }
    public static func > (a: Self, b: Self) -> Bool { a.size > b.size }
    public static func >= (a: Self, b: Self) -> Bool { a.size >= b.size }
}
extension EnvironmentValues { public var sizeCategory: ContentSizeCategory { get { ContentSizeCategory.allCases[dynamicTypeSize.rawValue] } set { dynamicTypeSize = newValue.size } } }
extension UIContentSizeCategory { public init(_ s: ContentSizeCategory?) { self.init(s?.size) } }
extension UIContentSizeCategory { public init(_ s: DynamicTypeSize?) { self = s.map { Self.all[$0.rawValue] } ?? .unspecified } }
@MainActor @preconcurrency public struct DismissAction {
    final class Deed { let run: @MainActor () -> Void; init(_ f: @escaping @MainActor () -> Void) { run = f } }
    /// The one that was given on is the same as before, which two closures never are.
    private let deed: Deed?
    init() { deed = nil }
    init(_ f: @escaping @MainActor () -> Void) { deed = Deed(f) }
    public func callAsFunction() { nonisolated(unsafe) let deed = deed; MainActor.assumeIsolated { deed?.run() } }
}
public struct RefreshAction { let run: () async -> Void; public func callAsFunction() async { await run() } }
@MainActor @preconcurrency public struct OpenURLAction {
    public struct Result: Sendable { enum Own: Sendable { case handled, discarded, system(URL?), page(URL?) }; let own: Own; public static let handled = Self(own: .handled), discarded = Self(own: .discarded), systemAction = Self(own: .system(nil)); public static func systemAction(_ url: URL) -> Self { Self(own: .system(url)) }; public static func systemAction(_ url: URL? = nil, prefersInApp: Bool) -> Self { Self(own: prefersInApp ? .page(url) : .system(url)) } }
    let handler: (URL) -> Result
    public nonisolated init(handler: @escaping (URL) -> Result) { self.handler = handler }
    public func callAsFunction(_ url: URL) { callAsFunction(url) { _ in } }
    public func callAsFunction(_ url: URL, prefersInApp: Bool) { if prefersInApp { OpenURLAction { .systemAction($0, prefersInApp: true) }(url) } else { callAsFunction(url) } }
    public func callAsFunction(_ url: URL, completion: @escaping (Bool) -> Void) { switch handler(url).own { case .handled: completion(true); case .discarded: completion(false); case .system(let other): UIApplication.shared.open(other ?? url, completionHandler: completion); case .page(let other): if (other ?? url).scheme?.hasPrefix("http") == true { unready("a page of the web that an app opens in itself") as Void }; UIApplication.shared.open(other ?? url, completionHandler: completion) } }
}
/// A phone has one window, and asking for another does nothing there.
@MainActor @preconcurrency public struct OpenWindowAction { public func callAsFunction(id: String) {}; public func callAsFunction<D: Codable & Hashable>(value: D) {}; public func callAsFunction<D: Codable & Hashable>(id: String, value: D) {} }
@MainActor @preconcurrency public struct DismissWindowAction { public func callAsFunction() {}; public func callAsFunction(id: String) {}; public func callAsFunction<D: Codable & Hashable>(value: D) {}; public func callAsFunction<D: Codable & Hashable>(id: String, value: D) {} }
public struct ResetFocusAction { public func callAsFunction(in: Namespace.ID) {} }
public enum EditMode: Hashable, Sendable { case inactive, transient, active; public var isEditing: Bool { self != .inactive } }
public struct PresentationMode { public internal(set) var isPresented = false; var gone: DismissAction?; @MainActor public mutating func dismiss() { gone?() } }

private nonisolated(unsafe) let keys = (
    phase: OwnKey(ScenePhase.active), scheme: OwnKey(ColorScheme.light), contrast: OwnKey(ColorSchemeContrast.standard), way: OwnKey(LayoutDirection.leftToRight), across: OwnKey(UserInterfaceSizeClass?.some(.compact)), down: OwnKey(UserInterfaceSizeClass?.some(.regular)),
    type: OwnKey(DynamicTypeSize.large), scale: OwnKey(CGFloat(3)), locale: OwnKey(Locale.current), calendar: OwnKey(Calendar.current), zone: OwnKey(TimeZone.current), weight: OwnKey(LegibilityWeight?.none),
    enabled: OwnKey(true), focused: OwnKey(false), font: OwnKey(Font?.none), limit: OwnKey(Int?.none), spacing: OwnKey(CGFloat(0)), least: OwnKey(CGFloat(1)), align: OwnKey(TextAlignment.leading), truncation: OwnKey(Text.TruncationMode.tail), scrolls: OwnKey(true), dismiss: OwnKey(DismissAction()), refresh: OwnKey(RefreshAction?.none), presented: OwnKey(false),
    url: OwnKey(OpenURLAction { _ in .systemAction }), window: OwnKey(OpenWindowAction()), close: OwnKey(DismissWindowAction()), focus: OwnKey(ResetFocusAction()), undo: OwnKey(UndoManager?.none), redacted: OwnKey(RedactionReasons()), size: OwnKey(ControlSize.regular), several: OwnKey(false), header: OwnKey(CGFloat?.none), row: OwnKey(52 + UIFont.room(.body)), bottom: OwnKey(EdgeInsets()), show: OwnKey(PresentationMode()))
private struct Settings: Equatable { var motion: Bool?, transparency: Bool?, voice: Bool?, differentiate: Bool?, switcher: Bool?, invert: Bool?, animated: Bool?, helped: Bool?, fades: Bool? }
extension EnvironmentValues {
    /// What a view can do, and nothing that it looks like.
    fileprivate static let acting: Set<ObjectIdentifier> = [ObjectIdentifier(keys.dismiss), ObjectIdentifier(keys.refresh), ObjectIdentifier(keys.url), ObjectIdentifier(keys.window), ObjectIdentifier(keys.close), ObjectIdentifier(keys.focus), ObjectIdentifier(keys.undo), ObjectIdentifier(keys.presented), ObjectIdentifier(keys.phase)]
    static let tellingWhatToDo: Set<String> = ["onSubmit", "refreshable", "onScrollPhaseChange"]
}
private nonisolated(unsafe) let editing = OwnKey(Binding<EditMode>?.none)
private nonisolated(unsafe) let settings = OwnKey(Settings())
private func now(_ get: @MainActor (UIAccessibility.Type) -> Bool) -> Bool { MainActor.assumeIsolated { get(UIAccessibility.self) } }
extension EnvironmentValues {
    public var editMode: Binding<EditMode>? { get { self[own: editing] } set { self[own: editing] = newValue } }
    public var scenePhase: ScenePhase { get { self[own: keys.phase] } set { self[own: keys.phase] = newValue } }
    public var colorScheme: ColorScheme { get { self[own: keys.scheme] } set { self[own: keys.scheme] = newValue } }
    public var colorSchemeContrast: ColorSchemeContrast { get { self[own: keys.contrast] } set { self[own: keys.contrast] = newValue } }
    public var _colorSchemeContrast: ColorSchemeContrast { get { colorSchemeContrast } set { colorSchemeContrast = newValue } }
    public var layoutDirection: LayoutDirection { get { self[own: keys.way] } set { if newValue == .rightToLeft { Self.everTurned = true }; self[own: keys.way] = newValue } }
    /// Whether words go from right to left here.
    var isTurned: Bool { Self.everTurned && layoutDirection == .rightToLeft }
    /// Whether anything was ever laid out from the right: most apps never are, and don't pay for it.
    nonisolated(unsafe) static var everTurned = false
    public var horizontalSizeClass: UserInterfaceSizeClass? { get { self[own: keys.across] } set { self[own: keys.across] = newValue } }
    public var verticalSizeClass: UserInterfaceSizeClass? { get { self[own: keys.down] } set { self[own: keys.down] = newValue } }
    public var dynamicTypeSize: DynamicTypeSize { get { self[own: keys.type] } set { self[own: keys.type] = newValue } }
    public var displayScale: CGFloat { get { self[own: keys.scale] } set { self[own: keys.scale] = newValue } }
    public var pixelLength: CGFloat { 1 / displayScale }
    public var locale: Locale { get { self[own: keys.locale] } set { self[own: keys.locale] = newValue } }
    public var calendar: Calendar { get { self[own: keys.calendar] } set { self[own: keys.calendar] = newValue } }
    public var timeZone: TimeZone { get { self[own: keys.zone] } set { self[own: keys.zone] = newValue } }
    public var legibilityWeight: LegibilityWeight? { get { self[own: keys.weight] } set { self[own: keys.weight] = newValue } }
    public var isEnabled: Bool { get { self[own: keys.enabled] } set { self[own: keys.enabled] = newValue } }
    public var isFocused: Bool { get { self[own: keys.focused] } set { self[own: keys.focused] = newValue } }
    public var font: Font? { get { self[own: keys.font] } set { self[own: keys.font] = newValue } }
    public var lineLimit: Int? { get { self[own: keys.limit] } set { self[own: keys.limit] = newValue } }
    public var lineSpacing: CGFloat { get { self[own: keys.spacing] } set { self[own: keys.spacing] = newValue } }
    public var minimumScaleFactor: CGFloat { get { self[own: keys.least] } set { self[own: keys.least] = newValue } }
    public var multilineTextAlignment: TextAlignment { get { self[own: keys.align] } set { self[own: keys.align] = newValue } }
    public var truncationMode: Text.TruncationMode { get { self[own: keys.truncation] } set { self[own: keys.truncation] = newValue } }
    public var isScrollEnabled: Bool { get { self[own: keys.scrolls] } set { self[own: keys.scrolls] = newValue } }
    public internal(set) var dismiss: DismissAction { get { self[own: keys.dismiss] } set { self[own: keys.dismiss] = newValue } }
    public internal(set) var refresh: RefreshAction? { get { self[own: keys.refresh] } set { self[own: keys.refresh] = newValue } }
    public internal(set) var isPresented: Bool { get { self[own: keys.presented] } set { self[own: keys.presented] = newValue } }
    public var presentationMode: Binding<PresentationMode> { .constant(PresentationMode(isPresented: isPresented, gone: dismiss)) }
    public var openURL: OpenURLAction { get { self[own: keys.url] } set { self[own: keys.url] = newValue } }
    public var openWindow: OpenWindowAction { self[own: keys.window] }
    public var dismissWindow: DismissWindowAction { self[own: keys.close] }
    public var resetFocus: ResetFocusAction { self[own: keys.focus] }
    /// The window's own, as UIKit has it
    public var undoManager: UndoManager? { self[own: keys.undo] ?? (Thread.isMainThread ? MainActor.assumeIsolated { UIApplication.shared.keyWindow?.undoManager } : nil) }
    public var redactionReasons: RedactionReasons { get { self[own: keys.redacted] } set { self[own: keys.redacted] = newValue } }
    public var controlSize: ControlSize { get { self[own: keys.size] } set { self[own: keys.size] = newValue } }
    public var supportsMultipleWindows: Bool { self[own: keys.several] }
    public var defaultMinListRowHeight: CGFloat { get { self[own: keys.row] } set { self[own: keys.row] = newValue } }
    /// What a row has at least: what an app said, or what goes by the size of the text.
    var leastRow: CGFloat { own[ObjectIdentifier(keys.row)] as? CGFloat ?? [49, 50, 51, 52, 54, 56, 59][min(6, DynamicTypeSize.allCases.firstIndex(of: dynamicTypeSize) ?? 3)] }
    public var headerProminence: Prominence { get { told("headerProminence") ?? .standard } set { self[told: "headerProminence"] = [newValue] } }
    public var defaultMinListHeaderHeight: CGFloat? { get { self[own: keys.header] } set { self[own: keys.header] = newValue } }
    // What VoiceOver and the settings say, unless a test puts its own.
    public var accessibilityReduceMotion: Bool { self[own: settings].motion ?? now { $0.isReduceMotionEnabled } }
    public var _accessibilityReduceMotion: Bool { get { accessibilityReduceMotion } set { self[own: settings].motion = newValue } }
    public var accessibilityReduceTransparency: Bool { self[own: settings].transparency ?? now { $0.isReduceTransparencyEnabled } }
    public var _accessibilityReduceTransparency: Bool { get { accessibilityReduceTransparency } set { self[own: settings].transparency = newValue } }
    public var accessibilityVoiceOverEnabled: Bool { self[own: settings].voice ?? now { $0.isVoiceOverRunning } }
    public var _accessibilityVoiceOverEnabled: Bool { get { accessibilityVoiceOverEnabled } set { self[own: settings].voice = newValue } }
    public var accessibilityDifferentiateWithoutColor: Bool { self[own: settings].differentiate ?? now { $0.shouldDifferentiateWithoutColor } }
    public var _accessibilityDifferentiateWithoutColor: Bool { get { accessibilityDifferentiateWithoutColor } set { self[own: settings].differentiate = newValue } }
    public var accessibilitySwitchControlEnabled: Bool { self[own: settings].switcher ?? now { $0.isSwitchControlRunning } }
    public var accessibilityInvertColors: Bool { self[own: settings].invert ?? now { $0.isInvertColorsEnabled } }
    public var accessibilityPlayAnimatedImages: Bool { self[own: settings].animated ?? true }
    public var accessibilityShowButtonShapes: Bool { now { $0.buttonShapesEnabled } }
    /// Somebody who helps is on.
    public var accessibilityEnabled: Bool { get { self[own: settings].helped ?? now { $0.isVoiceOverRunning || $0.isSwitchControlRunning || AccessibilitySettings.isApplicationAccessibilityEnabled } } set { self[own: settings].helped = newValue } }
    public var accessibilityPrefersCrossFadeTransitions: Bool { get { self[own: settings].fades ?? now { $0.isReduceMotionEnabled && $0.prefersCrossFadeTransitions } } set { self[own: settings].fades = newValue } }
    public var accessibilityShowBorders: Bool { AccessibilitySettings.showBordersEnabled }
    public var accessibilityReduceHighlightingEffects: Bool { AccessibilitySettings.isReduceHighlightingEffectsEnabled }
    public var accessibilityAssistiveAccessEnabled: Bool { AccessibilitySettings.isAssistiveAccessEnabled }
    public var accessibilityLargeContentViewerEnabled: Bool { now { _ in UILargeContentViewerInteraction.isEnabled } }
    // Nobody can turn these on here.
    public var accessibilityDimFlashingLights: Bool { false }
    public var accessibilityQuickActionsEnabled: Bool { false }
}

/// A key of UIKit's traits and SwiftUI's environment at once.
public protocol UITraitBridgedEnvironmentKey: EnvironmentKey { associatedtype Trait: UITraitDefinition = Never; static func read(from: UITraitCollection) -> Value; static func write(to: inout any UIMutableTraits, value: Value) }
extension Never: UITraitDefinition { public static var defaultValue: Never { fatalError() } }

extension View {
    public nonisolated func environment<V>(_ path: WritableKeyPath<EnvironmentValues, V>, _ value: V) -> some View { kept("environment", Env { $0[keyPath: path] = value }) }
    public nonisolated func environment<T: AnyObject & Observable>(_ object: T?) -> some View { kept("environment", Env { $0[T.self] = object }) }
    public nonisolated func environmentObject<T: ObservableObject>(_ object: T) -> some View { kept("environmentObject", Env { $0[objectOf: T.self] = object }) }
    public nonisolated func transformEnvironment<V>(_ path: WritableKeyPath<EnvironmentValues, V>, transform: @escaping (inout V) -> Void) -> some View { kept("transformEnvironment", Env { transform(&$0[keyPath: path]) }) }
}

// MARK: Others a view may keep

/// What one says is asked for: it is said once a view has the focus by it. As on Apple's, asking for what is there already is nothing,
/// and doesn't take back what was asked before.
final class FocusCell<V: Hashable> {
    let now: Cell<V>, asked = Cell<V?>(nil)
    /// The view that has the focus by it.
    weak var owner: Node?
    /// The view that it is a state of.
    weak var home: Node?
    init(_ v: V) { now = Cell(v) }
    /// What it says while nobody has the focus, where there is such a value.
    static var none: V? { (V.self as? any Emptiable.Type)?.empty as? V }
    var value: V {
        get { now.value }
        set { if newValue != now.quiet { asked.value = newValue } else if newValue != Self.none, owner != nil { Returning.stays = true } }
    }
}
/// A field loses the focus to the return key once the app has heard of that. Who says meanwhile that it has the focus gives it back.
enum Returning {
    nonisolated(unsafe) static var stays = false
    @MainActor static func ends(_ f: UITextField, _ tell: () -> Void) {
        stays = false
        tell()
        let stays = stays
        f.resignFirstResponder()
        if stays, f.window != nil { f.becomeFirstResponder() }
    }
}
@propertyWrapper public struct FocusState<Value: Hashable>: DynamicProperty {
    @propertyWrapper public struct Binding { let own: FocusCell<Value>; public var wrappedValue: Value { get { own.value } nonmutating set { own.value = newValue } }; public var projectedValue: Binding { self } }
    var own: FocusCell<Value>
    public init() where Value == Bool { own = FocusCell(false) }
    public init<T: Hashable>() where Value == T? { own = FocusCell(nil) }
    public var wrappedValue: Value { get { own.value } nonmutating set { own.value = newValue } }
    public var projectedValue: Binding { Binding(own: own) }
}
@propertyWrapper public struct AccessibilityFocusState<Value: Hashable>: DynamicProperty {
    @propertyWrapper public struct Binding { let own: Cell<Value>; public var wrappedValue: Value { get { own.value } nonmutating set { own.value = newValue } }; public var projectedValue: Binding { self } }
    var own: Cell<Value>
    public init() where Value == Bool { own = Cell(false) }
    public init<T: Hashable>() where Value == T? { own = Cell(nil) }
    // None of them is ever on here.
    public init(for technologies: AccessibilityTechnologies) where Value == Bool { self.init() }
    public init<T: Hashable>(for technologies: AccessibilityTechnologies) where Value == T? { self.init() }
    public var wrappedValue: Value { get { own.value } nonmutating set { own.value = newValue } }
    public var projectedValue: Binding { Binding(own: own) }
}
@propertyWrapper public struct ScaledMetric<Value: BinaryFloatingPoint>: DynamicProperty {
    let base: Value, style: Font.TextStyle
    var given = EnvironmentValues()
    public init(wrappedValue: Value) { (base, style) = (wrappedValue, .body) }
    public init(wrappedValue: Value, relativeTo: Font.TextStyle) { (base, style) = (wrappedValue, relativeTo) }
    public var wrappedValue: Value { Value(UIFontMetrics(forTextStyle: style.uiKit).scaledValue(for: CGFloat(base), compatibleWith: UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(given.dynamicTypeSize)))) }
}
@propertyWrapper public struct Namespace: DynamicProperty { public struct ID: Hashable, Sendable { let own: UUID }; var id = ID(own: UUID()); public init() {}; public var wrappedValue: ID { id } }
@propertyWrapper public struct AppStorage<Value>: DynamicProperty {
    /// The one that it was made with. Else it is the one that is said to the views around, or that of the app.
    let named: UserDefaults?
    var given: UserDefaults?
    private let read: (UserDefaults) -> Value, write: (UserDefaults, Value) -> Void
    @_spi(Modules) public init(_ s: UserDefaults?, _ r: @escaping (UserDefaults) -> Value, _ w: @escaping (UserDefaults, Value) -> Void) { (named, read, write) = (s, r, w) }
    var store: UserDefaults { named ?? given ?? .standard }
    /// Reads it anew each time.
    var reader: () -> Value { { [store, read] in read(store) } }
    public var wrappedValue: Value { get { read(store) } nonmutating set { write(store, newValue) } }
    public var projectedValue: Binding<Value> { Binding(get: reader, set: { [store, write] in write(store, $0) }) }
    /// What is kept as something else is read as `UserDefaults` reads it: "YES" is true, and 2.5 the number 2.
    private static func plain(_ usual: Value, _ key: String, _ store: UserDefaults?, _ read: ((UserDefaults) -> Value)? = nil) -> Self { Self(store, { let o = $0.object(forKey: key); return o as? Value ?? (o == nil ? nil : read?($0)) ?? usual }, { $0.set($1, forKey: key) }) }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == Bool { self = Self.plain(wrappedValue, key, store) { $0.bool(forKey: key) } }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == Int { self = Self.plain(wrappedValue, key, store) { $0.integer(forKey: key) } }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == Double { self = Self.plain(wrappedValue, key, store) { $0.double(forKey: key) } }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == String { self = Self.plain(wrappedValue, key, store) { $0.string(forKey: key) ?? wrappedValue } }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == Data { self = Self.plain(wrappedValue, key, store) }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value: RawRepresentable, Value.RawValue == String { self.init(store, { $0.string(forKey: key).flatMap(Value.init) ?? wrappedValue }, { $0.set($1.rawValue, forKey: key) }) }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value: RawRepresentable, Value.RawValue == Int { self.init(store, { ($0.object(forKey: key) as? Int).flatMap(Value.init) ?? wrappedValue }, { $0.set($1.rawValue, forKey: key) }) }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == Date { self = Self.plain(wrappedValue, key, store) }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == URL { self.init(store, { $0.url(forKey: key) ?? wrappedValue }, { $0.set($1, forKey: key) }) }
    /// As the JSON of what somebody changed of the tabs
    public init(wrappedValue: Value = TabViewCustomization(), _ key: String, store: UserDefaults? = nil) where Value == TabViewCustomization { self.init(store, { $0.data(forKey: key).flatMap { try? JSONDecoder().decode(TabViewCustomization.self, from: $0) } ?? wrappedValue }, { $0.set(try? JSONEncoder().encode($1), forKey: key) }) }
    public init<RowValue: Identifiable>(wrappedValue: Value = TableColumnCustomization<RowValue>(), _ key: String, store: UserDefaults? = nil) where Value == TableColumnCustomization<RowValue> { self.init(store, { $0.data(forKey: key).flatMap { try? JSONDecoder().decode(Value.self, from: $0) } ?? wrappedValue }, { $0.set(try? JSONEncoder().encode($1), forKey: key) }) }
    /// What isn't there is nil, and nil takes it away.
    private static func maybe<T>(_ key: String, _ store: UserDefaults?, _ read: @escaping (UserDefaults) -> T?) -> Self where Value == T? { Self(store, read, { $0.set($1, forKey: key) }) }
    public init(_ key: String, store: UserDefaults? = nil) where Value == Bool? { self = Self.maybe(key, store) { $0.object(forKey: key) == nil ? nil : $0.bool(forKey: key) } }
    public init(_ key: String, store: UserDefaults? = nil) where Value == Int? { self = Self.maybe(key, store) { $0.object(forKey: key) == nil ? nil : $0.integer(forKey: key) } }
    public init(_ key: String, store: UserDefaults? = nil) where Value == Double? { self = Self.maybe(key, store) { $0.object(forKey: key) == nil ? nil : $0.double(forKey: key) } }
    public init(_ key: String, store: UserDefaults? = nil) where Value == String? { self = Self.maybe(key, store) { $0.string(forKey: key) } }
    public init(_ key: String, store: UserDefaults? = nil) where Value == Data? { self = Self.maybe(key, store) { $0.object(forKey: key) as? Data } }
    public init(_ key: String, store: UserDefaults? = nil) where Value == Date? { self = Self.maybe(key, store) { $0.object(forKey: key) as? Date } }
    public init(_ key: String, store: UserDefaults? = nil) where Value == URL? { self = Self.maybe(key, store) { $0.url(forKey: key) } }
    public init<R: RawRepresentable>(_ key: String, store: UserDefaults? = nil) where Value == R?, R.RawValue == String { self.init(store, { $0.string(forKey: key).flatMap(R.init) }, { $0.set($1?.rawValue, forKey: key) }) }
    public init<R: RawRepresentable>(_ key: String, store: UserDefaults? = nil) where Value == R?, R.RawValue == Int { self.init(store, { ($0.object(forKey: key) as? Int).flatMap(R.init) }, { $0.set($1?.rawValue, forKey: key) }) }
}
extension View {
    /// Where the `@AppStorage`s inside keep what they have, if they don't say it themselves
    public nonisolated func defaultAppStorage(_ s: UserDefaults) -> some View { kept("defaultAppStorage", s) }
}
/// What the scene keeps: views that name the same key have the same value, and who comes back finds it. It isn't kept for the next launch.
@propertyWrapper public struct SceneStorage<Value>: DynamicProperty {
    var own: Cell<Value>
    let key: String
    private init(_ v: Value, _ k: String) { (own, key) = (Cell(v), k) }
    public init(wrappedValue: Value, _ key: String) { self.init(wrappedValue, key) }
    public init<T>(_ key: String) where Value == T? { self.init(nil, key) }
    public init(wrappedValue: Value = TabViewCustomization(), _ key: String, store: UserDefaults? = nil) where Value == TabViewCustomization { self.init(wrappedValue, key) }
    public init<RowValue: Identifiable>(wrappedValue: Value = TableColumnCustomization<RowValue>(), _ key: String) where Value == TableColumnCustomization<RowValue> { self.init(wrappedValue, key) }
    public var wrappedValue: Value { get { own.value } nonmutating set { own.value = newValue } }
    public var projectedValue: Binding<Value> { Binding(get: { own.value }, set: { own.value = $0 }) }
}
/// By key and type
@MainActor var sceneKept: [String: AnyObject] = [:]
public protocol ContainerValueKey { associatedtype Value; static var defaultValue: Value { get } }
/// What a view says to the container that it is in, which reads it of a `Subview`.
public struct ContainerValues { var tagged: Any?, isExact = false, named: AnyHashable?; private var own: [ObjectIdentifier: Any] = [:]; public subscript<K: ContainerValueKey>(key: K.Type) -> K.Value { get { own[ObjectIdentifier(key)] as? K.Value ?? K.defaultValue } set { own[ObjectIdentifier(key)] = newValue } } }
@MainActor @propertyWrapper public struct UIApplicationDelegateAdaptor<DelegateType: NSObject & UIApplicationDelegate>: DynamicProperty { public let wrappedValue: DelegateType
    public init(_ type: DelegateType.Type = DelegateType.self) { wrappedValue = type.init(); UIApplication.shared.own = wrappedValue } }
extension UIApplicationDelegateAdaptor where DelegateType: ObservableObject { public var projectedValue: ObservedObject<DelegateType>.Wrapper { ObservedObject(wrappedValue: wrappedValue).projectedValue } }

public protocol PreferenceKey { associatedtype Value; static var defaultValue: Value { get }; static func reduce(value: inout Value, nextValue: () -> Value) }
extension PreferenceKey where Value: ExpressibleByNilLiteral { public static var defaultValue: Value { nil } }
public struct _PreferenceValue<K: PreferenceKey> {}
extension View {
    public nonisolated func preference<K: PreferenceKey>(key: K.Type = K.self, value: K.Value) -> some View { K.self == PreferredColorSchemeKey.self ? kept("preferredColorScheme", value as Any) : kept("preference", Prefers(key) { $0 = value }) }
    public nonisolated func transformPreference<K: PreferenceKey>(_ key: K.Type = K.self, _ change: @escaping (inout K.Value) -> Void) -> some View { kept("transformPreference", Prefers(key) { var v = $0 ?? K.defaultValue; change(&v); $0 = v }) }
    public nonisolated func anchorPreference<A, K: PreferenceKey>(key: K.Type = K.self, value: Anchor<A>.Source, transform: @escaping (Anchor<A>) -> K.Value) -> some View { kept("anchorPreference", Anchors<A, K>(value) { $0 = transform($1) }) }
    public nonisolated func transformAnchorPreference<A, K: PreferenceKey>(key: K.Type = K.self, value: Anchor<A>.Source, transform: @escaping (inout K.Value, Anchor<A>) -> Void) -> some View { kept("transformAnchorPreference", Anchors<A, K>(value) { var v = $0 ?? K.defaultValue; transform(&v, $1); $0 = v }) }
    public nonisolated func onPreferenceChange<K: PreferenceKey>(_ key: K.Type = K.self, perform: @escaping (K.Value) -> Void) -> some View where K.Value: Equatable { kept("onPreferenceChange", HearsPreference(key, perform)) }
    public nonisolated func overlayPreferenceValue<K: PreferenceKey, V: View>(_ key: K.Type = K.self, alignment: Alignment = .center, @ViewBuilder _ content: @escaping (K.Value) -> V) -> some View { kept("overlayPreferenceValue", WithPreference(key, alignment, front: true, content)) }
    public nonisolated func backgroundPreferenceValue<K: PreferenceKey, V: View>(_ key: K.Type = K.self, alignment: Alignment = .center, @ViewBuilder _ content: @escaping (K.Value) -> V) -> some View { kept("backgroundPreferenceValue", WithPreference(key, alignment, front: false, content)) }
}
public struct Anchor<Value>: @unchecked Sendable { public struct Source: @unchecked Sendable { let name: String, values: [Any] }; let source: Source, spot: GeometryProxy.Spot, at: CGRect }
extension Anchor.Source {
    /// Several places at once, or perhaps none.
    public init<T>(_ array: [Anchor<T>.Source]) where Value == [T] { self.init { g, spot, at in array.map { g[Anchor<T>(source: $0, spot: spot, at: at)] } } }
    public init<T>(_ anchor: Anchor<T>.Source?) where Value == T? { self.init { g, spot, at in anchor.map { g[Anchor<T>(source: $0, spot: spot, at: at)] } } }
    private init(_ each: @escaping (GeometryProxy, GeometryProxy.Spot, CGRect) -> Value) { self.init(name: "each", values: [each]) }
}
extension Anchor: Equatable where Value: Equatable { public static func == (a: Self, b: Self) -> Bool { a.at == b.at && a.spot.same(b.spot) } }
extension Anchor: Hashable where Value: Hashable { public func hash(into h: inout Hasher) { h.combine(at) } }
extension Anchor.Source where Value == CGRect { public static var bounds: Self { Self(name: "bounds", values: []) }; public static func rect(_ r: CGRect) -> Self { Self(name: "rect", values: [r]) } }
extension Anchor.Source where Value == CGPoint { public static func point(_ p: CGPoint) -> Self { Self(name: "point", values: [p]) }; public static func unitPoint(_ p: UnitPoint) -> Self { Self(name: "unitPoint", values: [p]) }; public static var center: Self { unitPoint(.center) }; public static var topLeading: Self { unitPoint(.topLeading) }
    public static var top: Self { unitPoint(.top) }; public static var topTrailing: Self { unitPoint(.topTrailing) }; public static var leading: Self { unitPoint(.leading) }; public static var trailing: Self { unitPoint(.trailing) }
    public static var bottomLeading: Self { unitPoint(.bottomLeading) }; public static var bottom: Self { unitPoint(.bottom) }; public static var bottomTrailing: Self { unitPoint(.bottomTrailing) }
}
