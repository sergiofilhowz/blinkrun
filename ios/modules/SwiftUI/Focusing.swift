@_spi(Modules) import UIKit
import Observation

// What views say of themselves for as long as they have the focus (`focusedValue`) or are on the screen (`focusedSceneValue`), and
// those who read it: `@FocusedValue`, `@FocusedBinding` and `@FocusedObject`.
//
// A page of a stack, a tab and a sheet have values of their own, as on Apple's, where each is a controller: who reads there sees
// what is said inside of it, and who is around a stack or tabs sees what the page that shows says too. Who is nearest to the focus
// comes before what the scene says, and of that the first in the tree counts. They are worked out again when the focus moves and
// when somebody says something else. That a view has gone is no reason, as on Apple's: what it said stays until the next time.
// Nothing of this is here before somebody reads.

public protocol FocusedValueKey { associatedtype Value }
extension FocusedValues: Equatable {
    public static func == (a: Self, b: Self) -> Bool {
        func same<V: Equatable>(_ x: V, _ y: Any) -> Bool { y as? V == x }
        return a.own.count == b.own.count && a.own.allSatisfy { k, v in b.own[k].map { w in (v as? any Equatable).map { same($0, w) } ?? (type(of: v) is AnyClass && v as AnyObject === w as AnyObject) } ?? false }
    }
}
public struct FocusedValues {
    private var own: [ObjectIdentifier: Any] = [:]
    public subscript<K: FocusedValueKey>(key: K.Type) -> K.Value? { get { own[ObjectIdentifier(key)].flatMap { $0 as? K.Value } } set { own[ObjectIdentifier(key)] = newValue } }
    subscript<T: AnyObject>(object type: ObjectIdentifier) -> T? { get { own[type].flatMap { $0 as? T } } set { own[type] = newValue } }
}
/// The key that `@Entry` makes for one of them: how it is at first says what its value is.
public protocol FocusedEntryKey__: FocusedValueKey { associatedtype Value; static var defaultValue: Value? { get } }

extension View {
    public nonisolated func focusedValue<V>(_ path: WritableKeyPath<FocusedValues, V?>, _ v: V) -> some View { kept("focusedValue", Claim(path, v, always: false)) }
    public nonisolated func focusedValue<V>(_ path: WritableKeyPath<FocusedValues, V?>, _ v: V?) -> some View { kept("focusedValue", Claim(path, v, always: false)) }
    public nonisolated func focusedSceneValue<V>(_ path: WritableKeyPath<FocusedValues, V?>, _ v: V) -> some View { kept("focusedSceneValue", Claim(path, v, always: true)) }
    public nonisolated func focusedSceneValue<V>(_ path: WritableKeyPath<FocusedValues, V?>, _ v: V?) -> some View { kept("focusedSceneValue", Claim(path, v, always: true)) }
    public nonisolated func focusedValue<T: AnyObject & Observable>(_ object: T?) -> some View { kept("focusedValue", Claim(\.[object: ObjectIdentifier(T.self)], object, always: false)) }
    public nonisolated func focusedSceneValue<T: AnyObject & Observable>(_ object: T?) -> some View { kept("focusedSceneValue", Claim(\.[object: ObjectIdentifier(T.self)], object, always: true)) }
    public nonisolated func focusedObject<T: ObservableObject>(_ object: T) -> some View { kept("focusedValue", Claim(\.[object: ObjectIdentifier(T.self)], object, always: false)) }
    public nonisolated func focusedObject<T: ObservableObject>(_ object: T?) -> some View { kept("focusedValue", Claim(\.[object: ObjectIdentifier(T.self)], object, always: false)) }
    public nonisolated func focusedSceneObject<T: ObservableObject>(_ object: T) -> some View { kept("focusedSceneValue", Claim(\.[object: ObjectIdentifier(T.self)], object, always: true)) }
    public nonisolated func focusedSceneObject<T: ObservableObject>(_ object: T?) -> some View { kept("focusedSceneValue", Claim(\.[object: ObjectIdentifier(T.self)], object, always: true)) }
}

@propertyWrapper public struct FocusedValue<Value>: DynamicProperty {
    let of: (FocusedValues) -> Value?
    var given: Value?
    public init(_ path: KeyPath<FocusedValues, Value?>) { of = { $0[keyPath: path] } }
    public init(_ type: Value.Type) where Value: AnyObject & Observable { of = { $0[object: ObjectIdentifier(type)] } }
    public var wrappedValue: Value? { given }
}
@propertyWrapper public struct FocusedBinding<Value>: DynamicProperty {
    let of: (FocusedValues) -> Binding<Value>?
    var given: Binding<Value>?
    public init(_ path: KeyPath<FocusedValues, Binding<Value>?>) { of = { $0[keyPath: path] } }
    public var wrappedValue: Value? { get { given?.wrappedValue } nonmutating set { if let newValue { given?.wrappedValue = newValue } } }
    public var projectedValue: Binding<Value?> { Binding(get: { wrappedValue }, set: { wrappedValue = $0 }) }
}
@MainActor @propertyWrapper @preconcurrency public struct FocusedObject<ObjectType: ObservableObject>: DynamicProperty {
    @MainActor @dynamicMemberLookup @preconcurrency public struct Wrapper {
        let own: ObjectType
        public subscript<T>(dynamicMember path: ReferenceWritableKeyPath<ObjectType, T>) -> Binding<T> { Binding(get: { own[keyPath: path] }, set: { own[keyPath: path] = $0 }) }
    }
    var given: ObjectType?
    public nonisolated init() {}
    public nonisolated init(_ type: ObjectType.Type) {}
    public var wrappedValue: ObjectType? { given }
    public var projectedValue: Wrapper? { given.map { Wrapper(own: $0) } }
}
extension FocusedValue: Kept__ {}
extension FocusedValue: Installed { mutating func install(_ node: Node, _ slot: inout AnyObject?) { given = Reads.by(node, &slot, of).now } }
extension FocusedBinding: Kept__ {}
extension FocusedBinding: Installed { mutating func install(_ node: Node, _ slot: inout AnyObject?) { given = Reads.by(node, &slot, of).now } }
extension FocusedObject: Kept__ {}
extension FocusedObject: Installed {
    mutating func install(_ node: Node, _ slot: inout AnyObject?) {
        let r = Reads<ObjectType>.by(node, &slot) { $0[object: ObjectIdentifier(ObjectType.self)] }
        given = r.now
        if let given { follow(given, node, &r.link) } else { r.link = nil }
    }
}

/// One place where something is read.
@MainActor class Reader {
    final weak var node: Node?
    /// What tells of changes inside of what was read.
    final var link: AnyObject?
    init(_ n: Node) { node = n }
    func hear(_ all: FocusedValues) {}
}
final class Reads<V>: Reader {
    private var of: (FocusedValues) -> V?
    private(set) var now: V?
    private init(_ n: Node, _ f: @escaping (FocusedValues) -> V?) { of = f; super.init(n) }
    static func by(_ n: Node, _ slot: inout AnyObject?, _ f: @escaping (FocusedValues) -> V?) -> Reads {
        if let r = slot as? Reads { r.of = f; return r }
        let r = Reads(n, f)
        slot = r
        if let h = n.host { r.now = h.hears(r).flatMap(f) }
        return r
    }
    override func hear(_ all: FocusedValues) {
        let new = of(all)
        if !alike(now, new) { now = new; node?.changed() }
    }
}
/// What a view says.
@MainActor protocol Claims: Doing { var always: Bool { get }; func say(_ all: inout FocusedValues) }
final class Claim<V>: Doing, Claims {
    let path: WritableKeyPath<FocusedValues, V?>, value: V?, always: Bool
    nonisolated init(_ path: WritableKeyPath<FocusedValues, V?>, _ v: V?, always: Bool) { (self.path, value, self.always) = (path, v, always) }
    override func began(after old: Doing?) { if let old = old as? Claim<V>, old.path == path, alike(old.value, value) { return }; node?.host?.focusing?.isOld = true }
    func say(_ all: inout FocusedValues) { if let value, case nil = all[keyPath: path] { all[keyPath: path] = value } }
}
extension Told { func claim(always: Bool) -> (any Claims)? { (toldValues.first as? any Claims).flatMap { $0.always == always ? $0 : nil } } }

/// What is said in one tree, for those who read it there.
@MainActor final class Focusing {
    private struct One { weak var reader: Reader? }
    private struct Room { weak var node: Node?; var values: FocusedValues }
    private var readers: [One] = [], rooms: [ObjectIdentifier: Room] = [:]
    private weak var holder: UIResponder?
    private weak var focused: Node?
    var isOld = true
    /// Who reads and says in the same body would go on for ever: a few times for one frame are enough, as on Apple's.
    private var turn = 0, times = 0

    /// What there is for one who reads from now on. In a new place it is worked out once all is there.
    func add(_ r: Reader) -> FocusedValues? {
        readers.append(One(reader: r))
        for up in r.node!.ups() {
            if let known = rooms[ObjectIdentifier(up)], known.node === up { return known.values }
            if up.up is any Covers { break }
        }
        isOld = true
        return nil
    }
    private func room(_ n: Node, _ h: Host) -> Node { for up in n.ups() { if let c = up.up as? any Covers, let s = c.screen(of: n) { return s } }; return h.root }

    func settle(_ h: Host) {
        let now = h.view.window?.holder
        if now !== holder || h.focused !== focused { (holder, focused, isOld) = (now, h.focused, true) }
        guard isOld else { return }
        if turn == h.turn { times += 1; if times > 4 { return } } else { (turn, times) = (h.turn, 0) }
        isOld = false
        readers.removeAll { $0.reader?.node?.gone != false }
        rooms = rooms.filter { $0.value.node?.gone == false }
        let all = readers.compactMap { one in one.reader.map { r in (r, at: room(r.node!, h)) } }, from = h.hearer.map { Array($0.ups()) } ?? []
        for (_, at) in all { rooms[ObjectIdentifier(at)] = Room(node: at, values: FocusedValues()) }
        for (k, one) in rooms { rooms[k]!.values = work(one.node!, from) }
        for (r, at) in all { r.hear(rooms[ObjectIdentifier(at)]!.values) }
    }
    private func work(_ room: Node, _ from: [Node]) -> FocusedValues {
        var all = FocusedValues()
        if let end = from.firstIndex(where: { $0 === room }) { for n in from[...end] { (n as? any Told)?.claim(always: false)?.say(&all) } }
        func look(_ n: Node) {
            (n as? any Told)?.claim(always: true)?.say(&all)
            for k in n.kids where (n as? any Covers)?.covers(k) != true { look(k) }
        }
        look(room)
        return all
    }
}
