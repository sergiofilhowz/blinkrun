// Who reads a variable of an `@Observable` object hears of its next change. The class is written by the compiler, which
// calls the functions of the registrar that begin with `_`: a variable has a number, the same one that key paths have for it.

public protocol Observable {}

public struct ObservationRegistrar: Sendable {
    let heard = Heard()
    public init() {}

    public func access<Subject: Observable, Member>(_ subject: Subject, keyPath: KeyPath<Subject, Member>) { _observed(number(keyPath)) }
    public func willSet<Subject: Observable, Member>(_ subject: Subject, keyPath: KeyPath<Subject, Member>) { _changing(number(keyPath)) }
    public func didSet<Subject: Observable, Member>(_ subject: Subject, keyPath: KeyPath<Subject, Member>) {}
    public func withMutation<Subject: Observable, Member, T>(of subject: Subject, keyPath: KeyPath<Subject, Member>, _ mutation: () throws -> T) rethrows -> T {
        _changing(number(keyPath))
        return try mutation()
    }

    /// The variable is read.
    public func _observed(_ key: Int) { if let now = Reading.now { now.add(heard, key) } }
    /// The variable is about to change.
    public func _changing(_ key: Int) { if heard.isKnown { _beforeItChanges?() }; if !heard.waiting.isEmpty { heard.tell(key) } }
    /// Any of them may be different.
    public func _changingAll() { for key in Set(heard.waiting.map(\.key)) { heard.tell(key) } }
    /// It is set: to the same again, maybe.
    public func _changes<T: Equatable>(_ key: Int, _ old: T, _ new: T) { if heard.isKnown && old != new { _changing(key) } }
    public func _moves(_ key: Int, _ old: AnyObject, _ new: AnyObject) { if heard.isKnown && old !== new { _changing(key) } }

    private func number(_ path: AnyKeyPath) -> Int { path._parts.first?.what ?? 0 }
}
/// An object with one is as equal, and as easily encoded, as it would be without.
extension ObservationRegistrar: Hashable, Codable {
    public static func == (a: ObservationRegistrar, b: ObservationRegistrar) -> Bool { true }
    public func hash(into hasher: inout Hasher) {}
    public init(from decoder: any Decoder) throws { self.init() }
    public func encode(to encoder: any Encoder) throws {}
}

/// Whether anybody wants to hear of what is read now
public var _isReading: Bool { Reading.now != nil }

/// Done before anything that somebody has ever waited for changes, while who waits has heard of an earlier change and hasn't looked again yet
@_spi(Modules) nonisolated(unsafe) public var _beforeItChanges: (() -> Void)?

/// Who waits for a change of an object
final class Heard: @unchecked Sendable {
    var waiting: [(key: Int, who: Waiting)] = []
    /// Somebody has waited for it, now or before.
    var isKnown = false
    func tell(_ key: Int) {
        var all: [Waiting] = []
        for one in waiting where one.key == key { all.append(one.who) }
        for one in all { one.fire() }
    }
}
/// What is to be done at the first change of any of what was read
final class Waiting {
    private var change: (() -> Void)?, places: [WeakHeard] = []
    init(_ change: @escaping () -> Void) { self.change = change }
    func wait(_ at: [(heard: Heard, key: Int)]) {
        for one in at { one.heard.isKnown = true; one.heard.waiting.append((one.key, self)); places.append(WeakHeard(heard: one.heard)) }
    }
    func fire() {
        guard let change else { return }
        stop()
        change()
    }
    func stop() {
        change = nil
        for one in places { one.heard?.waiting.removeAll { $0.who === self } }
        places = []
    }
}
struct WeakHeard { weak var heard: Heard? }
/// What has been read by now
final class Reading {
    nonisolated(unsafe) static var now: Reading?
    var all: [(heard: Heard, key: Int)] = []
    func add(_ heard: Heard, _ key: Int) { if !all.contains(where: { $0.key == key && $0.heard === heard }) { all.append((heard, key)) } }
}

func tracked<T>(_ apply: () throws -> T) rethrows -> (T, Reading) {
    let before = Reading.now, own = Reading()
    _uncut(1)
    Reading.now = own
    defer {
        Reading.now = before
        _uncut(-1)
        if let before { for one in own.all { before.add(one.heard, one.key) } }
    }
    return (try apply(), own)
}
public func withObservationTracking<T>(_ apply: () -> T, onChange: @autoclosure () -> @Sendable () -> Void) -> T {
    let (value, read) = tracked(apply)
    if !read.all.isEmpty { Waiting(onChange()).wait(read.all) }
    return value
}

/// The values that a closure gives, one for each time that what it reads has changed
public struct Observations<Element: Sendable, Failure: Error>: AsyncSequence, Sendable {
    public enum Iteration: Sendable { case next(Element), finish }
    let emit: @Sendable () throws(Failure) -> Iteration
    public init(_ emit: @escaping @Sendable () throws(Failure) -> Element) { self.emit = { () throws(Failure) in .next(try emit()) } }
    init(all emit: @escaping @Sendable () throws(Failure) -> Iteration) { self.emit = emit }
    public static func untilFinished(_ emit: @escaping @Sendable () throws(Failure) -> Iteration) -> Observations { Observations(all: emit) }

    public struct Iterator: AsyncIteratorProtocol {
        let emit: @Sendable () throws(Failure) -> Iteration
        var changed: Change?, done = false
        public mutating func next() async throws -> Element? {
            guard !done else { return nil }
            if let changed {
                await changed.wait()
                if Task.isCancelled { done = true; return nil }
            }
            let (value, read) = try tracked(emit), next = Change()
            Waiting { next.happen() }.wait(read.all)
            changed = next
            if case .next(let value) = value { return value }
            done = true
            return nil
        }
        public mutating func next(isolation actor: isolated (any Actor)?) async throws(Failure) -> Element? {
            do { return try await next() } catch { throw error as! Failure }
        }
    }
    public func makeAsyncIterator() -> Iterator { Iterator(emit: emit) }
}
final class Change: @unchecked Sendable {
    private var happened = false, waiter: CheckedContinuation<Void, Never>?
    func happen() { happened = true; let one = waiter; waiter = nil; one?.resume() }
    func wait() async {
        await withTaskCancellationHandler {
            await withCheckedContinuation { if happened || Task.isCancelled { $0.resume() } else { waiter = $0 } }
        } onCancel: { happen() }
        // All that is set together is seen together.
        await Task.yield()
    }
}
/// For who looks at the same again and again: what was read the last time isn't waited for any more.
@_spi(Modules) public final class Hearing {
    let own: Waiting
    init(_ w: Waiting) { own = w }
    deinit { own.stop() }
    public static func track(_ h: inout Hearing?, _ apply: () -> Void, _ change: @escaping () -> Void) {
        let (_, read) = tracked(apply)
        if read.all.isEmpty { h = nil; return }
        let w = Waiting(change)
        h = Hearing(w)
        w.wait(read.all)
    }
}
