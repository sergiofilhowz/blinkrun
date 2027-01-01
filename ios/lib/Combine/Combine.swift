@_exported import Foundation

// Values that arrive over time. A publisher hands a subscription to who subscribes; who subscribes asks by it for as many values as it
// wants (its demand), and nobody is handed more than that.

public protocol Publisher<Output, Failure> {
    associatedtype Output
    associatedtype Failure: Error
    func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Failure
}
extension Publisher {
    public func subscribe<S: Subscriber>(_ s: S) where S.Input == Output, S.Failure == Failure { receive(subscriber: s) }
    public func subscribe<S: Subject>(_ s: S) -> AnyCancellable where S.Output == Output, S.Failure == Failure {
        let between = IntoSubject(s)
        receive(subscriber: between)
        return AnyCancellable(between)
    }
    public func eraseToAnyPublisher() -> AnyPublisher<Output, Failure> { AnyPublisher(self) }
}
public protocol Subscriber<Input, Failure>: CustomCombineIdentifierConvertible {
    associatedtype Input
    associatedtype Failure: Error
    func receive(subscription: any Subscription)
    func receive(_ input: Input) -> Subscribers.Demand
    func receive(completion: Subscribers.Completion<Failure>)
}
extension Subscriber where Input == () { public func receive() -> Subscribers.Demand { receive(()) } }
public protocol Cancellable { func cancel() }
public protocol Subscription: Cancellable, CustomCombineIdentifierConvertible { func request(_ demand: Subscribers.Demand) }
public protocol Subject<Output, Failure>: Publisher, AnyObject {
    func send(_ value: Output)
    func send(completion: Subscribers.Completion<Failure>)
    func send(subscription: any Subscription)
}
extension Subject where Output == Void { public func send() { send(()) } }
public protocol ConnectablePublisher<Output, Failure>: Publisher { func connect() -> any Cancellable }
public protocol TopLevelEncoder<Output> { associatedtype Output; func encode<T: Encodable>(_ value: T) throws -> Output }
public protocol TopLevelDecoder<Input> { associatedtype Input; func decode<T: Decodable>(_ type: T.Type, from: Input) throws -> T }

public protocol CustomCombineIdentifierConvertible { var combineIdentifier: CombineIdentifier { get } }
extension CustomCombineIdentifierConvertible where Self: AnyObject { public var combineIdentifier: CombineIdentifier { CombineIdentifier(self) } }
public struct CombineIdentifier: Hashable, CustomStringConvertible, Sendable {
    nonisolated(unsafe) private static var count: UInt = 0
    private static let lock = NSLock()
    private let own: UInt
    public init() { own = Self.lock.withLock { Self.count += 1; return Self.count } }
    public init(_ object: AnyObject) { own = UInt(bitPattern: ObjectIdentifier(object).hashValue) }
    public var description: String { "0x" + String(own, radix: 16) }
}

public enum Publishers {}
public enum Subscribers {
    @frozen public enum Completion<Failure: Error> { case finished, failure(Failure) }
    @frozen public struct Demand: Hashable, Comparable, Codable, CustomStringConvertible, Sendable {
        /// Past what any count reaches there is no limit.
        let count: UInt
        private static let endless = UInt(Int.max) + 1
        private init(count: UInt) { self.count = Swift.min(count, Self.endless) }
        public static let unlimited = Demand(count: endless), none = Demand(count: 0)
        public static func max(_ n: Int) -> Demand { precondition(n >= 0, "a demand below zero"); return Demand(count: UInt(n)) }
        public var max: Int? { self == .unlimited ? nil : Int(count) }
        public var description: String { max.map { "max(\($0))" } ?? "unlimited" }
        public static func + (a: Demand, b: Demand) -> Demand { a == .unlimited || b == .unlimited ? .unlimited : Demand(count: a.count + b.count) }
        public static func - (a: Demand, b: Demand) -> Demand { a == .unlimited ? .unlimited : b.count >= a.count ? .none : Demand(count: a.count - b.count) }
        public static func * (a: Demand, n: Int) -> Demand { a == .unlimited ? .unlimited : { let (v, over) = a.count.multipliedReportingOverflow(by: UInt(n)); return over ? .unlimited : Demand(count: v) }() }
        public static func + (a: Demand, n: Int) -> Demand { a == .unlimited ? a : .max(Int(a.count) + n) }
        public static func - (a: Demand, n: Int) -> Demand { a == .unlimited ? a : .max(Swift.max(0, Int(a.count) - n)) }
        public static func += (a: inout Demand, b: Demand) { a = a + b }
        public static func -= (a: inout Demand, b: Demand) { a = a - b }
        public static func += (a: inout Demand, n: Int) { a = a + n }
        public static func -= (a: inout Demand, n: Int) { a = a - n }
        public static func *= (a: inout Demand, n: Int) { a = a * n }
        public static func < (a: Demand, b: Demand) -> Bool { a.count < b.count }
        public static func < (a: Demand, n: Int) -> Bool { n > 0 && a.count < UInt(n) }
        public static func <= (a: Demand, n: Int) -> Bool { n >= 0 && a.count <= UInt(n) }
        public static func > (a: Demand, n: Int) -> Bool { n < 0 || a.count > UInt(n) }
        public static func >= (a: Demand, n: Int) -> Bool { n <= 0 || a.count >= UInt(n) }
        public static func < (n: Int, a: Demand) -> Bool { a > n }
        public static func <= (n: Int, a: Demand) -> Bool { a >= n }
        public static func > (n: Int, a: Demand) -> Bool { a < n }
        public static func >= (n: Int, a: Demand) -> Bool { a <= n }
        public static func == (a: Demand, n: Int) -> Bool { n >= 0 && a.count == UInt(n) }
        public static func != (a: Demand, n: Int) -> Bool { !(a == n) }
        public static func == (n: Int, a: Demand) -> Bool { a == n }
        public static func != (n: Int, a: Demand) -> Bool { !(a == n) }
    }

    public final class Sink<Input, Failure: Error>: Subscriber, Cancellable, CustomStringConvertible {
        public private(set) final var receiveValue: (Input) -> Void
        public private(set) final var receiveCompletion: (Completion<Failure>) -> Void
        private var link: (any Subscription)?, ended = false
        public var description: String { "Sink" }
        public init(receiveCompletion: @escaping (Completion<Failure>) -> Void, receiveValue: @escaping (Input) -> Void) { (self.receiveValue, self.receiveCompletion) = (receiveValue, receiveCompletion) }
        public func receive(subscription: any Subscription) {
            guard link == nil, !ended else { subscription.cancel(); return }
            link = subscription
            subscription.request(.unlimited)
        }
        public func receive(_ value: Input) -> Demand { receiveValue(value); return .none }
        public func receive(completion: Completion<Failure>) { let tell = receiveCompletion; over(); tell(completion) }
        public func cancel() { let link = link; over(); link?.cancel() }
        /// Nobody is told any more, and what the closures held can go.
        private func over() { (link, ended, receiveValue, receiveCompletion) = (nil, true, { _ in }, { _ in }) }
    }
    public final class Assign<Root, Input>: Subscriber, Cancellable, CustomStringConvertible {
        public typealias Failure = Never
        public private(set) final var object: Root?
        public let keyPath: ReferenceWritableKeyPath<Root, Input>
        private var link: (any Subscription)?
        public var description: String { "Assign \(Root.self)" }
        public init(object: Root, keyPath: ReferenceWritableKeyPath<Root, Input>) { (self.object, self.keyPath) = (object, keyPath) }
        public func receive(subscription: any Subscription) {
            guard link == nil, object != nil else { subscription.cancel(); return }
            link = subscription
            subscription.request(.unlimited)
        }
        public func receive(_ value: Input) -> Demand { object?[keyPath: keyPath] = value; return .none }
        public func receive(completion: Completion<Never>) { cancel() }
        public func cancel() { let s = link; (link, object) = (nil, nil); s?.cancel() }
    }
}
extension Subscribers.Completion: Equatable where Failure: Equatable {}
extension Subscribers.Completion: Hashable where Failure: Hashable {}
extension Subscribers.Completion: Sendable {}

extension Publisher {
    public func sink(receiveCompletion: @escaping (Subscribers.Completion<Failure>) -> Void, receiveValue: @escaping (Output) -> Void) -> AnyCancellable {
        let sink = Subscribers.Sink<Output, Failure>(receiveCompletion: receiveCompletion, receiveValue: receiveValue)
        subscribe(sink)
        return AnyCancellable(sink)
    }
}
extension Publisher where Failure == Never {
    public func sink(receiveValue: @escaping (Output) -> Void) -> AnyCancellable { sink(receiveCompletion: { _ in }, receiveValue: receiveValue) }
    public func assign<Root>(to keyPath: ReferenceWritableKeyPath<Root, Output>, on object: Root) -> AnyCancellable {
        let assign = Subscribers.Assign(object: object, keyPath: keyPath)
        subscribe(assign)
        return AnyCancellable(assign)
    }
}

public final class AnyCancellable: Cancellable, Hashable, @unchecked Sendable {
    private var stop: (() -> Void)?
    public init(_ stop: @escaping () -> Void) { self.stop = stop }
    public init<C: Cancellable>(_ c: C) { stop = { c.cancel() } }
    public func cancel() { let s = stop; stop = nil; s?() }
    deinit { stop?() }
    public func store(in set: inout Set<AnyCancellable>) { set.insert(self) }
    public func store<C: RangeReplaceableCollection>(in all: inout C) where C.Element == AnyCancellable { all.append(self) }
    public static func == (a: AnyCancellable, b: AnyCancellable) -> Bool { a === b }
    public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
}
extension Cancellable {
    public func store(in set: inout Set<AnyCancellable>) { AnyCancellable(self).store(in: &set) }
    public func store<C: RangeReplaceableCollection>(in all: inout C) where C.Element == AnyCancellable { AnyCancellable(self).store(in: &all) }
}

@frozen public struct AnyPublisher<Output, Failure: Error>: Publisher, CustomStringConvertible {
    private let start: (AnySubscriber<Output, Failure>) -> Void
    public var description: String { "AnyPublisher" }
    public init<P: Publisher>(_ p: P) where P.Output == Output, P.Failure == Failure {
        if let own = p as? AnyPublisher<Output, Failure> { self = own } else { start = { p.receive(subscriber: $0) } }
    }
    public func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Failure { start(AnySubscriber(subscriber)) }
}
@frozen public struct AnySubscriber<Input, Failure: Error>: Subscriber, CustomStringConvertible {
    private let began: ((any Subscription) -> Void)?, heard: ((Input) -> Subscribers.Demand)?, ended: ((Subscribers.Completion<Failure>) -> Void)?
    public let combineIdentifier: CombineIdentifier
    public let description: String
    public init<S: Subscriber>(_ s: S) where S.Input == Input, S.Failure == Failure {
        if let own = s as? AnySubscriber<Input, Failure> { self = own; return }
        (began, heard, ended) = ({ s.receive(subscription: $0) }, { s.receive($0) }, { s.receive(completion: $0) })
        (combineIdentifier, description) = (s.combineIdentifier, (s as? any CustomStringConvertible)?.description ?? "\(type(of: s))")
    }
    public init<S: Subject>(_ s: S) where S.Output == Input, S.Failure == Failure { self.init(IntoSubject(s)) }
    public init(receiveSubscription: ((any Subscription) -> Void)? = nil, receiveValue: ((Input) -> Subscribers.Demand)? = nil, receiveCompletion: ((Subscribers.Completion<Failure>) -> Void)? = nil) {
        (began, heard, ended, combineIdentifier, description) = (receiveSubscription, receiveValue, receiveCompletion, CombineIdentifier(), "Anonymous AnySubscriber")
    }
    public func receive(subscription: any Subscription) { began?(subscription) }
    public func receive(_ value: Input) -> Subscribers.Demand { heard?(value) ?? .none }
    public func receive(completion: Subscribers.Completion<Failure>) { ended?(completion) }
}
/// What a publisher says goes on to a subject.
final class IntoSubject<S: Subject>: Subscriber, Cancellable {
    private var subject: S?, link: (any Subscription)?
    init(_ s: S) { subject = s }
    func receive(subscription: any Subscription) {
        guard link == nil, let subject else { subscription.cancel(); return }
        link = subscription
        subject.send(subscription: subscription)
    }
    func receive(_ v: S.Output) -> Subscribers.Demand { subject?.send(v); return .none }
    func receive(completion: Subscribers.Completion<S.Failure>) { let s = subject; (subject, link) = (nil, nil); s?.send(completion: completion) }
    func cancel() { let l = link; (subject, link) = (nil, nil); l?.cancel() }
}

public enum Subscriptions {
    /// One that gives nothing
    public static let empty: any Subscription = Nothing()
    private final class Nothing: Subscription, CustomStringConvertible, @unchecked Sendable {
        var description: String { "Empty" }
        func request(_ demand: Subscribers.Demand) {}
        func cancel() {}
    }
}
