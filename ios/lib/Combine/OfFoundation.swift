// What Foundation's own things say over time: notifications, clocks, keys that are watched, requests. And values that are awaited.

/// Gives what it's told from outside, as much as was asked for; the rest is lost.
private final class Told<Down: Subscriber>: Subscription, CustomStringConvertible {
    private var down: Down?, wanted = Subscribers.Demand.none, stop: (() -> Void)?
    private let lock = NSRecursiveLock()
    let description: String
    init(_ down: Down, _ name: String) { (self.down, description) = (down, name) }
    /// `start` is called when the first value is asked for, or at once.
    var start: ((Told) -> () -> Void)?
    func begin() { if let start { self.start = nil; stop = start(self) } }
    func give(_ v: Down.Input) { lock.lock(); defer { lock.unlock() }; guard let to = down, wanted > 0 else { return }; wanted -= 1; wanted += to.receive(v) }
    func finish(_ c: Subscribers.Completion<Down.Failure>) { let to = down; cancel(); to?.receive(completion: c) }
    func request(_ d: Subscribers.Demand) { lock.lock(); wanted += d; lock.unlock(); if down != nil { begin() } }
    func cancel() { let s = stop; (down, stop, start) = (nil, nil, nil); s?() }
}

extension NotificationCenter {
    public struct Publisher: Combine.Publisher, Equatable {
        public typealias Output = Notification
        public typealias Failure = Never
        public let center: NotificationCenter, name: Notification.Name, object: AnyObject?
        public init(center: NotificationCenter, name: Notification.Name, object: AnyObject? = nil) { (self.center, self.name, self.object) = (center, name, object) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Notification, S.Failure == Never {
            let own = Told(s, "NotificationCenter Observer")
            own.start = { [center, name, object] own in
                let token = center.addObserver(forName: name, object: object, queue: nil) { [weak own] in own?.give($0) }
                return { center.removeObserver(token) }
            }
            own.begin()
            s.receive(subscription: own)
        }
        public static func == (a: Publisher, b: Publisher) -> Bool { a.center === b.center && a.name == b.name && a.object === b.object }
    }
    public func publisher(for name: Notification.Name, object: AnyObject? = nil) -> Publisher { Publisher(center: self, name: name, object: object) }
}
extension Timer {
    public final class TimerPublisher: ConnectablePublisher, @unchecked Sendable {
        public typealias Output = Date
        public typealias Failure = Never
        public let interval: TimeInterval, tolerance: TimeInterval?, runLoop: RunLoop, mode: RunLoop.Mode, options: RunLoop.SchedulerOptions?
        private let hearers = Conduits<Date, Never>()
        public init(interval: TimeInterval, tolerance: TimeInterval? = nil, runLoop: RunLoop, mode: RunLoop.Mode, options: RunLoop.SchedulerOptions? = nil) { (self.interval, self.tolerance, self.runLoop, self.mode, self.options) = (interval, tolerance, runLoop, mode, options) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Date, S.Failure == Never { let ear = Ear(s, hearers, of: self, "Timer"); _ = hearers.add(ear); s.receive(subscription: ear) }
        public func connect() -> any Cancellable {
            let clock = Timer(timeInterval: interval, repeats: true) { [hearers] in hearers.offer($0.fireDate) }
            if let tolerance { clock.tolerance = tolerance }
            runLoop.add(clock, forMode: mode)
            return AnyCancellable { clock.invalidate() }
        }
    }
    public static func publish(every interval: TimeInterval, tolerance: TimeInterval? = nil, on runLoop: RunLoop, in mode: RunLoop.Mode, options: RunLoop.SchedulerOptions? = nil) -> TimerPublisher { .init(interval: interval, tolerance: tolerance, runLoop: runLoop, mode: mode, options: options) }
}

public protocol _KeyPublishing: NSObject {}
extension NSObject: _KeyPublishing {
    public struct KeyValueObservingPublisher<Subject: NSObject, Value>: Combine.Publisher, Equatable {
        public typealias Output = Value
        public typealias Failure = Never
        public let object: Subject, keyPath: KeyPath<Subject, Value>, options: NSKeyValueObservingOptions
        public init(object: Subject, keyPath: KeyPath<Subject, Value>, options: NSKeyValueObservingOptions) { (self.object, self.keyPath, self.options) = (object, keyPath, options) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Value, S.Failure == Never {
            let own = Told(s, "KVOSubscription")
            own.start = { [object, keyPath, options] own in
                let token = object.observe(keyPath, options: options) { [weak own] object, _ in own?.give(object[keyPath: keyPath]) }
                return { token.invalidate() }
            }
            s.receive(subscription: own)
        }
        public func didChange() -> Publishers.Map<Self, Void> { map { _ in } }
        public static func == (a: Self, b: Self) -> Bool { a.object === b.object && a.keyPath == b.keyPath && a.options == b.options }
    }
}
extension _KeyPublishing {
    public func publisher<Value>(for path: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [.initial, .new]) -> NSObject.KeyValueObservingPublisher<Self, Value> { .init(object: self, keyPath: path, options: options) }
}

extension URLSession {
    public struct DataTaskPublisher: Combine.Publisher {
        public typealias Output = (data: Data, response: URLResponse)
        public typealias Failure = URLError
        public let request: URLRequest, session: URLSession
        public init(request: URLRequest, session: URLSession) { (self.request, self.session) = (request, session) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == URLError {
            let own = Told(s, "DataTaskPublisher")
            own.start = { [request, session] own in
                let task = session.dataTask(with: request) { data, response, error in
                    if let response, error == nil { own.give((data ?? Data(), response)); own.finish(.finished) } else { own.finish(.failure(error as? URLError ?? URLError(.unknown))) }
                }
                task.resume()
                return { task.cancel() }
            }
            s.receive(subscription: own)
        }
    }
    public func dataTaskPublisher(for url: URL) -> DataTaskPublisher { .init(request: URLRequest(url: url), session: self) }
    public func dataTaskPublisher(for request: URLRequest) -> DataTaskPublisher { .init(request: request, session: self) }
}

// ---- awaited ----

/// One value is asked for each time that one is awaited.
private final class Awaited<Input, Failure: Error>: Subscriber, @unchecked Sendable {
    private let lock = NSLock()
    private var link: (any Subscription)?, ready: [Input] = [], end: Subscribers.Completion<Failure>?, asked = 0, waiting: [CheckedContinuation<Result<Input?, Failure>, Never>] = []
    func receive(subscription s: any Subscription) { let n = lock.withLock { link = s; let n = asked; asked = 0; return n }; if n > 0 { s.request(.max(n)) } }
    func receive(_ v: Input) -> Subscribers.Demand {
        let one: CheckedContinuation<Result<Input?, Failure>, Never>? = lock.withLock { if waiting.isEmpty { ready.append(v); return nil }; return waiting.removeFirst() }
        one?.resume(returning: .success(v))
        return .none
    }
    func receive(completion c: Subscribers.Completion<Failure>) {
        let all = lock.withLock { end = c; link = nil; let w = waiting; waiting = []; return w }
        for (i, one) in all.enumerated() { if i == 0, case .failure(let e) = c { end = .finished; one.resume(returning: .failure(e)) } else { one.resume(returning: .success(nil)) } }
    }
    func next() async -> Result<Input?, Failure> {
        await withTaskCancellationHandler {
            await withCheckedContinuation { k in
                let (now, ask): (Result<Input?, Failure>?, (any Subscription)?) = lock.withLock {
                    if !ready.isEmpty { return (.success(ready.removeFirst()), nil) }
                    if let c = end { end = .finished; if case .failure(let e) = c { return (.failure(e), nil) }; return (.success(nil), nil) }
                    waiting.append(k)
                    if link == nil { asked += 1 }
                    return (nil, link)
                }
                if let now { k.resume(returning: now) } else { ask?.request(.max(1)) }
            }
        } onCancel: { stop() }
    }
    func stop() { let (l, w) = lock.withLock { let r = (link, waiting); (link, waiting, end) = (nil, [], .finished); return r }; l?.cancel(); for k in w { k.resume(returning: .success(nil)) } }
}
/// Nobody asks any more when the loop has gone.
private final class Loop<Input, Failure: Error> { let own = Awaited<Input, Failure>(); deinit { own.stop() } }

public struct AsyncPublisher<P: Publisher>: AsyncSequence where P.Failure == Never {
    public typealias Element = P.Output
    public struct Iterator: AsyncIteratorProtocol {
        private let loop = Loop<P.Output, Never>()
        init(_ p: P) { p.subscribe(loop.own) }
        public mutating func next() async -> P.Output? { switch await loop.own.next() { case .success(let v): return v } }
    }
    private let publisher: P
    public init(_ p: P) { publisher = p }
    public func makeAsyncIterator() -> Iterator { Iterator(publisher) }
}
public struct AsyncThrowingPublisher<P: Publisher>: AsyncSequence {
    public typealias Element = P.Output
    public struct Iterator: AsyncIteratorProtocol {
        private let loop = Loop<P.Output, P.Failure>()
        init(_ p: P) { p.subscribe(loop.own) }
        public mutating func next() async throws -> P.Output? { try await loop.own.next().get() }
    }
    private let publisher: P
    public init(_ p: P) { publisher = p }
    public func makeAsyncIterator() -> Iterator { Iterator(publisher) }
}
extension Publisher where Failure == Never { public var values: AsyncPublisher<Self> { .init(self) } }
extension Publisher { public var values: AsyncThrowingPublisher<Self> { .init(self) } }
extension Future where Failure == Never {
    public final var value: Output { get async { await withCheckedContinuation { k in let s = Once<Output, Never> { if case .success(let v) = $0 { k.resume(returning: v) } }; subscribe(s) } } }
}
extension Future {
    public final var value: Output { get async throws { try await withCheckedThrowingContinuation { k in subscribe(Once<Output, Failure> { k.resume(with: $0.mapError { $0 as any Error }) }) } } }
}
private final class Once<Input, Failure: Error>: Subscriber {
    private let tell: (Result<Input, Failure>) -> Void
    private var link: (any Subscription)?
    init(_ t: @escaping (Result<Input, Failure>) -> Void) { tell = t }
    func receive(subscription s: any Subscription) { link = s; s.request(.max(1)) }
    func receive(_ v: Input) -> Subscribers.Demand { tell(.success(v)); return .none }
    func receive(completion c: Subscribers.Completion<Failure>) { if case .failure(let e) = c { tell(.failure(e)) } }
}
