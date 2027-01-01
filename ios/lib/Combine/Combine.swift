@_exported import Foundation

// Values that arrive over time: the part of Combine that apps use, in memory and in order.

public enum Subscribers { public enum Completion<Failure: Error> { case finished, failure(Failure) } }
public protocol Cancellable { func cancel() }
public final class AnyCancellable: Cancellable, Hashable, @unchecked Sendable {
    private var stop: (() -> Void)?
    public init(_ stop: @escaping () -> Void) { self.stop = stop }
    public convenience init(_ c: some Cancellable) { self.init { c.cancel() } }
    public func cancel() { let s = stop; stop = nil; s?() }
    deinit { cancel() }
    public func store(in set: inout Set<AnyCancellable>) { set.insert(self) }
    public func store<C: RangeReplaceableCollection>(in all: inout C) where C.Element == AnyCancellable { all.append(self) }
    public static func == (a: AnyCancellable, b: AnyCancellable) -> Bool { a === b }
    public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
}

public protocol Publisher<Output, Failure> {
    associatedtype Output
    associatedtype Failure: Error
    /// Calls for each value and once at the end, until what it returns is cancelled.
    func hear(_ value: @escaping (Output) -> Void, end: @escaping (Subscribers.Completion<Failure>) -> Void) -> AnyCancellable
}
public struct AnyPublisher<Output, Failure: Error>: Publisher {
    private let start: (@escaping (Output) -> Void, @escaping (Subscribers.Completion<Failure>) -> Void) -> AnyCancellable
    public init<P: Publisher>(_ p: P) where P.Output == Output, P.Failure == Failure { start = p.hear }
    init(_ start: @escaping (@escaping (Output) -> Void, @escaping (Subscribers.Completion<Failure>) -> Void) -> AnyCancellable) { self.start = start }
    public func hear(_ value: @escaping (Output) -> Void, end: @escaping (Subscribers.Completion<Failure>) -> Void) -> AnyCancellable { start(value, end) }
}
public protocol Scheduler { func run(_ body: @escaping () -> Void) }
extension DispatchQueue: Scheduler { public func run(_ body: @escaping () -> Void) { nonisolated(unsafe) let body = body; async { body() } } }
extension RunLoop: Scheduler { public func run(_ body: @escaping () -> Void) { nonisolated(unsafe) let body = body; perform { body() } } }

extension Publisher {
    public func eraseToAnyPublisher() -> AnyPublisher<Output, Failure> { AnyPublisher(self) }
    public func sink(receiveCompletion: @escaping (Subscribers.Completion<Failure>) -> Void, receiveValue: @escaping (Output) -> Void) -> AnyCancellable { hear(receiveValue, end: receiveCompletion) }
    public func map<T>(_ f: @escaping (Output) -> T) -> AnyPublisher<T, Failure> { AnyPublisher { v, e in hear({ v(f($0)) }, end: e) } }
    public func compactMap<T>(_ f: @escaping (Output) -> T?) -> AnyPublisher<T, Failure> { AnyPublisher { v, e in hear({ if let t = f($0) { v(t) } }, end: e) } }
    public func filter(_ f: @escaping (Output) -> Bool) -> AnyPublisher<Output, Failure> { AnyPublisher { v, e in hear({ if f($0) { v($0) } }, end: e) } }
    public func receive<S: Scheduler>(on s: S) -> AnyPublisher<Output, Failure> { AnyPublisher { v, e in hear({ x in s.run { v(x) } }, end: { x in s.run { e(x) } }) } }
    public func subscribe<S: Scheduler>(on s: S) -> AnyPublisher<Output, Failure> { AnyPublisher(self) }
    public func dropFirst(_ n: Int = 1) -> AnyPublisher<Output, Failure> { AnyPublisher { v, e in var left = n; return hear({ if left > 0 { left -= 1 } else { v($0) } }, end: e) } }
    public func merge<P: Publisher>(with p: P) -> AnyPublisher<Output, Failure> where P.Output == Output, P.Failure == Failure { AnyPublisher { v, e in let a = hear(v, end: { _ in }), b = p.hear(v, end: e); return AnyCancellable { a.cancel(); b.cancel() } } }
}
extension Publisher where Failure == Never {
    public func sink(receiveValue: @escaping (Output) -> Void) -> AnyCancellable { hear(receiveValue, end: { _ in }) }
    public func assign<R: AnyObject>(to path: ReferenceWritableKeyPath<R, Output>, on root: R) -> AnyCancellable { sink { root[keyPath: path] = $0 } }
}
/// What reads values out of a text, and what writes them as one
public protocol TopLevelDecoder { associatedtype Input; func decode<T: Decodable>(_ type: T.Type, from: Input) throws -> T }
public protocol TopLevelEncoder { associatedtype Output; func encode<T: Encodable>(_ value: T) throws -> Output }
extension JSONDecoder: TopLevelDecoder { public typealias Input = Data }
extension JSONEncoder: TopLevelEncoder { public typealias Output = Data }
extension PropertyListDecoder: TopLevelDecoder { public typealias Input = Data }
extension PropertyListEncoder: TopLevelEncoder { public typealias Output = Data }
extension Publisher {
    /// Ends with the first error that `f` throws.
    public func tryMap<T>(_ f: @escaping (Output) throws -> T) -> AnyPublisher<T, any Error> {
        AnyPublisher { v, e in
            var over = false, own: AnyCancellable?
            own = hear({ x in
                if over { return }
                do { v(try f(x)) } catch { over = true; e(.failure(error)); own?.cancel() }
            }, end: { end in
                if over { return }
                switch end { case .finished: e(.finished); case .failure(let error): e(.failure(error)) }
            })
            return AnyCancellable { own?.cancel() }
        }
    }
    public func decode<T: Decodable, D: TopLevelDecoder>(type: T.Type, decoder: D) -> AnyPublisher<T, any Error> where D.Input == Output { tryMap { try decoder.decode(type, from: $0) } }
}
extension Publisher where Output: Encodable {
    public func encode<E: TopLevelEncoder>(encoder: E) -> AnyPublisher<E.Output, any Error> { tryMap { try encoder.encode($0) } }
}
extension Publisher where Output: Equatable {
    public func removeDuplicates() -> AnyPublisher<Output, Failure> { AnyPublisher { v, e in var last: Output?; return hear({ if $0 != last { last = $0; v($0) } }, end: e) } }
}
public struct Just<Output>: Publisher { let v: Output; public init(_ v: Output) { self.v = v }; public func hear(_ value: @escaping (Output) -> Void, end: @escaping (Subscribers.Completion<Never>) -> Void) -> AnyCancellable { value(v); end(.finished); return AnyCancellable {} } }

public protocol Subject<Output, Failure>: Publisher, AnyObject { func send(_ v: Output); func send(completion: Subscribers.Completion<Failure>) }
extension Subject where Output == Void { public func send() { send(()) } }
public class PassthroughSubject<Output, Failure: Error>: Subject, @unchecked Sendable {
    private var hearers: [(id: Int, value: (Output) -> Void, end: (Subscribers.Completion<Failure>) -> Void)] = [], next = 0
    private let lock = NSRecursiveLock()
    public init() {}
    public func hear(_ value: @escaping (Output) -> Void, end: @escaping (Subscribers.Completion<Failure>) -> Void) -> AnyCancellable {
        lock.withLock { next += 1; let id = next; hearers.append((id, value, end)); return AnyCancellable { [weak self] in self?.lock.withLock { self?.hearers.removeAll { $0.id == id } } } }
    }
    public func send(_ v: Output) { for one in lock.withLock({ hearers }) { one.value(v) } }
    public func send(completion: Subscribers.Completion<Failure>) { let all = lock.withLock { let h = hearers; hearers = []; return h }; for one in all { one.end(completion) } }
}
public final class CurrentValueSubject<Output, Failure: Error>: PassthroughSubject<Output, Failure>, @unchecked Sendable {
    private var now: Output
    public init(_ v: Output) { now = v }
    public var value: Output { get { now } set { send(newValue) } }
    public override func send(_ v: Output) { now = v; super.send(v) }
    public override func hear(_ value: @escaping (Output) -> Void, end: @escaping (Subscribers.Completion<Failure>) -> Void) -> AnyCancellable { value(now); return super.hear(value, end: end) }
}

public final class ObservableObjectPublisher: PassthroughSubject<Void, Never>, @unchecked Sendable {}
public protocol ObservableObject: AnyObject { associatedtype ObjectWillChangePublisher: Publisher = ObservableObjectPublisher where ObjectWillChangePublisher.Failure == Never; var objectWillChange: ObjectWillChangePublisher { get } }
nonisolated(unsafe) private var changes = NSMapTable<AnyObject, ObservableObjectPublisher>.weakToStrongObjects()
private let changesLock = NSLock()
extension ObservableObject where ObjectWillChangePublisher == ObservableObjectPublisher {
    public var objectWillChange: ObservableObjectPublisher { changesLock.withLock { if let p = changes.object(forKey: self) { return p }; let p = ObservableObjectPublisher(); changes.setObject(p, forKey: self); return p } }
}
@propertyWrapper public struct Published<Value> {
    private let own: CurrentValueSubject<Value, Never>
    public init(wrappedValue: Value) { own = CurrentValueSubject(wrappedValue) }
    public init(initialValue: Value) { self.init(wrappedValue: initialValue) }
    public var projectedValue: AnyPublisher<Value, Never> { own.eraseToAnyPublisher() }
    @available(*, unavailable, message: "@Published is only available on properties of classes") public var wrappedValue: Value { get { fatalError() } set { fatalError() } }
    public static subscript<T: ObservableObject>(_enclosingInstance on: T, wrapped wrapped: ReferenceWritableKeyPath<T, Value>, storage storage: ReferenceWritableKeyPath<T, Self>) -> Value {
        get { on[keyPath: storage].own.value }
        set { (on.objectWillChange as? ObservableObjectPublisher)?.send(()); on[keyPath: storage].own.send(newValue) }
    }
}

extension NotificationCenter {
    public struct Publisher: Combine.Publisher {
        let center: NotificationCenter, name: Notification.Name, object: AnyObject?
        public func hear(_ value: @escaping (Notification) -> Void, end: @escaping (Subscribers.Completion<Never>) -> Void) -> AnyCancellable {
            nonisolated(unsafe) let value = value
            let token = center.addObserver(forName: name, object: object, queue: nil) { value($0) }, center = center
            return AnyCancellable { center.removeObserver(token) }
        }
    }
    public func publisher(for name: Notification.Name, object: AnyObject? = nil) -> Publisher { Publisher(center: self, name: name, object: object) }
}
extension Timer {
    public final class TimerPublisher: Combine.Publisher, @unchecked Sendable {
        let every: TimeInterval, mode: RunLoop.Mode
        init(_ e: TimeInterval, _ m: RunLoop.Mode) { (every, mode) = (e, m) }
        public func hear(_ value: @escaping (Date) -> Void, end: @escaping (Subscribers.Completion<Never>) -> Void) -> AnyCancellable {
            nonisolated(unsafe) let value = value
            let t = Timer(timeInterval: every, repeats: true) { _ in value(Date()) }
            RunLoop.main.add(t, forMode: mode)
            nonisolated(unsafe) let own = t
            return AnyCancellable { own.invalidate() }
        }
        public func autoconnect() -> TimerPublisher { self }
    }
    public static func publish(every: TimeInterval, tolerance: TimeInterval? = nil, on: RunLoop, in mode: RunLoop.Mode) -> TimerPublisher { TimerPublisher(every, mode) }
}
