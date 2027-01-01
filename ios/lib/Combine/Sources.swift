// Publishers that begin something: one value, a list, a failure, what is known only later.

/// Gives the elements of a list, as many as are asked for; the end comes right behind the last one.
final class Listed<I: IteratorProtocol, Down: Subscriber>: Subscription, CustomStringConvertible where Down.Input == I.Element {
    private var down: Down?, rest: I, next: I.Element?, wanted = Subscribers.Demand.none, busy = false
    private let end: Subscribers.Completion<Down.Failure>, name: () -> String
    private let lock = NSRecursiveLock()
    var description: String { name() }
    init(_ down: Down, _ all: I, _ end: Subscribers.Completion<Down.Failure>, _ name: @escaping () -> String) {
        (self.down, rest, self.end, self.name) = (down, all, end, name)
        next = rest.next()
    }
    /// What has nothing ends at once, without being asked.
    static func start(_ down: Down, _ all: I, _ end: Subscribers.Completion<Down.Failure> = .finished, name: @escaping @autoclosure () -> String) {
        let own = Listed(down, all, end, name)
        if own.next == nil { down.receive(subscription: Subscriptions.empty); down.receive(completion: end) } else { down.receive(subscription: own) }
    }
    func request(_ d: Subscribers.Demand) {
        lock.lock()
        defer { lock.unlock() }
        wanted += d
        guard !busy else { return }
        busy = true
        defer { busy = false }
        while let to = down, wanted > 0, let v = next {
            wanted -= 1
            next = rest.next()
            wanted += to.receive(v)
            if next == nil, down != nil { down = nil; to.receive(completion: end) }
        }
    }
    func cancel() { down = nil; next = nil }
}

public struct Just<Output>: Publisher {
    public typealias Failure = Never
    public let output: Output
    public init(_ output: Output) { self.output = output }
    public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Never { Listed.start(s, CollectionOfOne(output).makeIterator(), name: "Just") }
}
extension Just: Equatable where Output: Equatable {}
public struct Fail<Output, Failure: Error>: Publisher {
    public let error: Failure
    public init(error: Failure) { self.error = error }
    public init(outputType: Output.Type, failure: Failure) { error = failure }
    public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { s.receive(subscription: Subscriptions.empty); s.receive(completion: .failure(error)) }
}
extension Fail: Equatable where Failure: Equatable {}
public struct Empty<Output, Failure: Error>: Publisher, Equatable {
    public let completeImmediately: Bool
    public init(completeImmediately: Bool = true) { self.completeImmediately = completeImmediately }
    public init(completeImmediately: Bool = true, outputType: Output.Type, failureType: Failure.Type) { self.completeImmediately = completeImmediately }
    public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { s.receive(subscription: Subscriptions.empty); if completeImmediately { s.receive(completion: .finished) } }
}
public struct Deferred<DeferredPublisher: Publisher>: Publisher {
    public typealias Output = DeferredPublisher.Output
    public typealias Failure = DeferredPublisher.Failure
    public let createPublisher: () -> DeferredPublisher
    public init(createPublisher: @escaping () -> DeferredPublisher) { self.createPublisher = createPublisher }
    public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { createPublisher().subscribe(s) }
}
public struct Record<Output, Failure: Error>: Publisher {
    public struct Recording {
        public private(set) var output: [Output] = [], completion: Subscribers.Completion<Failure> = .finished
        private var ended = false
        public typealias Input = Output
        public init() {}
        public init(output: [Output], completion: Subscribers.Completion<Failure> = .finished) { (self.output, self.completion, ended) = (output, completion, true) }
        public mutating func receive(_ v: Output) { precondition(!ended, "Receiving values after completion is not allowed"); output.append(v) }
        public mutating func receive(completion: Subscribers.Completion<Failure>) { precondition(!ended, "Receiving values after completion is not allowed"); (self.completion, ended) = (completion, true) }
    }
    public let recording: Recording
    public init(record: (inout Recording) -> Void) { var r = Recording(); record(&r); recording = r }
    public init(recording: Recording) { self.recording = recording }
    public init(output: [Output], completion: Subscribers.Completion<Failure>) { recording = Recording(output: output, completion: completion) }
    public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { Listed.start(s, recording.output.makeIterator(), recording.completion, name: recording.output.description) }
}
extension Record.Recording: Codable where Output: Codable, Failure: Codable {
    private enum CodingKeys: String, CodingKey { case output, completion, error }
    public init(from d: any Decoder) throws { let c = try d.container(keyedBy: CodingKeys.self); self.init(output: try c.decode([Output].self, forKey: .output), completion: try c.decodeIfPresent(Failure.self, forKey: .error).map { .failure($0) } ?? .finished) }
    public func encode(to e: any Encoder) throws { var c = e.container(keyedBy: CodingKeys.self); try c.encode(output, forKey: .output); if case .failure(let e) = completion { try c.encode(e, forKey: .error) } }
}
extension Record: Codable where Output: Codable, Failure: Codable {}

/// Its work begins when it is made, not when somebody subscribes, and its one result is kept for who comes late.
public final class Future<Output, Failure: Error>: Publisher, @unchecked Sendable {
    public typealias Promise = (Result<Output, Failure>) -> Void
    private let lock = NSRecursiveLock()
    private var result: Result<Output, Failure>?, waiting: [Ticket] = []
    private final class Ticket { let tell: (Result<Output, Failure>) -> Void; init(_ t: @escaping (Result<Output, Failure>) -> Void) { tell = t } }
    public init(_ work: @escaping (@escaping Promise) -> Void) { work { self.keep($0) } }
    private func keep(_ r: Result<Output, Failure>) {
        let all: [Ticket] = lock.withLock { guard result == nil else { return [] }; result = r; let w = waiting; waiting = []; return w }
        for one in all { one.tell(r) }
    }
    public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure {
        let own = Later(s)
        s.receive(subscription: own)
        let known: Result<Output, Failure>? = lock.withLock { if result == nil { waiting.append(Ticket { [weak own] in own?.take($0) }); own.keeps = self }; return result }
        if let known { own.take(known) }
    }
    private final class Later<Down: Subscriber>: Subscription, CustomStringConvertible where Down.Input == Output, Down.Failure == Failure {
        private var down: Down?, asked = false, known: Output?
        var keeps: Future?
        var description: String { "Future" }
        init(_ d: Down) { down = d }
        func take(_ r: Result<Output, Failure>) {
            guard let to = down else { return }
            switch r {
            case .success(let v): if asked { give(v, to) } else { known = v }
            case .failure(let e): cancel(); to.receive(completion: .failure(e))
            }
        }
        private func give(_ v: Output, _ to: Down) { cancel(); _ = to.receive(v); to.receive(completion: .finished) }
        func request(_ d: Subscribers.Demand) { asked = true; if let v = known, let to = down { give(v, to) } }
        func cancel() { (down, known, keeps) = (nil, nil, nil) }
    }
}

extension Publishers {
    public struct Sequence<Elements: Swift.Sequence, Failure: Error>: Publisher {
        public typealias Output = Elements.Element
        public let sequence: Elements
        public init(sequence: Elements) { self.sequence = sequence }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { Listed.start(s, sequence.makeIterator(), name: "\(sequence)") }
    }
}
extension Publishers.Sequence: Equatable where Elements: Equatable {}
extension Swift.Sequence { public var publisher: Publishers.Sequence<Self, Never> { .init(sequence: self) } }
extension Optional {
    public struct Publisher: Combine.Publisher {
        public typealias Output = Wrapped
        public typealias Failure = Never
        public let output: Wrapped?
        public init(_ output: Wrapped?) { self.output = output }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Wrapped, S.Failure == Never { Listed.start(s, [output].lazy.compactMap { $0 }.makeIterator(), name: "Optional") }
    }
    public var publisher: Publisher { Publisher(self) }
}
extension Result {
    public typealias _Wrong = Failure
    public struct Publisher: Combine.Publisher {
        public typealias Output = Success
        public typealias Failure = _Wrong
        public let result: Result<Success, Failure>
        public init(_ result: Result<Success, Failure>) { self.result = result }
        public init(_ output: Success) { result = .success(output) }
        public init(_ failure: Failure) { result = .failure(failure) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Success, S.Failure == Failure {
            switch result { case .success(let v): Listed.start(s, CollectionOfOne(v).makeIterator(), name: "Once"); case .failure(let e): s.receive(subscription: Subscriptions.empty); s.receive(completion: .failure(e)) }
        }
    }
    public var publisher: Publisher { Publisher(self) }
}
