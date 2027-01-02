// What code speaks into: subjects, a model's properties, and publishers that several share.

/// One that hears a subject
class Conduit<Output, Failure: Error>: Subscription, CustomStringConvertible {
    let description: String
    init(_ name: String) { description = name }
    func offer(_ v: Output) {}
    func finish(_ c: Subscribers.Completion<Failure>) {}
    func request(_ d: Subscribers.Demand) {}
    func cancel() {}
}
/// They hear in the order in which they came.
final class Conduits<Output, Failure: Error> {
    let lock = NSRecursiveLock()
    private(set) var all: [Conduit<Output, Failure>] = []
    private(set) var end: Subscribers.Completion<Failure>?
    /// Says no when it's over already.
    func add(_ c: Conduit<Output, Failure>) -> Bool { lock.withLock { guard end == nil else { return false }; all.append(c); return true } }
    func remove(_ c: Conduit<Output, Failure>) { lock.withLock { all.removeAll { $0 === c } } }
    func offer(_ v: Output) { for c in lock.withLock({ all }) { c.offer(v) } }
    func finish(_ c: Subscribers.Completion<Failure>) {
        for one in lock.withLock({ () -> [Conduit<Output, Failure>] in guard end == nil else { return [] }; end = c; let a = all; all = []; return a }) { one.finish(c) }
    }
}
/// What isn't wanted at its moment is lost, but for the newest value of who has one (`latest`).
final class Ear<Down: Subscriber>: Conduit<Down.Input, Down.Failure> {
    private var down: Down?, wanted = Subscribers.Demand.none, missed = false
    private var from: Conduits<Down.Input, Down.Failure>?, keeps: AnyObject?
    private let latest: (() -> Down.Input)?
    /// What the subject does once one below wants something
    private var asked: (() -> Void)?
    private let lock = NSRecursiveLock()
    init(_ down: Down, _ from: Conduits<Down.Input, Down.Failure>, of subject: AnyObject?, _ name: String, asked: (() -> Void)? = nil, latest: (() -> Down.Input)? = nil) { self.asked = asked; (self.down, self.from, keeps, self.latest, missed) = (down, from, subject, latest, latest != nil); super.init(name) }
    override func offer(_ v: Down.Input) {
        lock.lock()
        defer { lock.unlock() }
        guard let to = down else { return }
        guard wanted > 0 else { missed = latest != nil; return }
        (wanted, missed) = (wanted - 1, false)
        wanted += to.receive(v)
    }
    override func finish(_ c: Subscribers.Completion<Down.Failure>) { let to = down; over(); to?.receive(completion: c) }
    override func request(_ d: Subscribers.Demand) {
        lock.lock()
        defer { lock.unlock() }
        guard down != nil else { return }
        wanted += d
        if missed, let latest { offer(latest()) }
        if let asked { self.asked = nil; asked() }
    }
    override func cancel() { from?.remove(self); over() }
    private func over() { (down, from, keeps, asked, missed) = (nil, nil, nil, nil, false) }
}

public final class PassthroughSubject<Output, Failure: Error>: Subject, @unchecked Sendable {
    private let hearers = Conduits<Output, Failure>()
    private var above: [any Subscription] = [], wanted = false
    public init() {}
    deinit { for s in above { s.cancel() } }
    public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure {
        // What is above is asked only when one below wants something: until then it would be lost.
        let ear = Ear(s, hearers, of: self, "PassthroughSubject", asked: { self.ask() })
        if hearers.add(ear) { s.receive(subscription: ear) } else { s.receive(subscription: Subscriptions.empty); s.receive(completion: hearers.end!) }
    }
    private func ask() { if !wanted { wanted = true; for a in above { a.request(.unlimited) } } }
    public func send(_ v: Output) { hearers.offer(v) }
    public func send(completion c: Subscribers.Completion<Failure>) { above = []; hearers.finish(c) }
    public func send(subscription s: any Subscription) { above.append(s); if wanted { s.request(.unlimited) } }
}
public final class CurrentValueSubject<Output, Failure: Error>: Subject, @unchecked Sendable {
    private let hearers = Conduits<Output, Failure>()
    private var above: [any Subscription] = [], now: Output
    public init(_ value: Output) { now = value }
    deinit { for s in above { s.cancel() } }
    /// What is put there stays there after the end too, when nobody hears of it.
    public var value: Output { get { hearers.lock.withLock { now } } set { hearers.lock.withLock { now = newValue }; send(newValue) } }
    public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure {
        let ear = Ear(s, hearers, of: self, "CurrentValueSubject") { self.value }
        if hearers.add(ear) { s.receive(subscription: ear) } else { s.receive(subscription: Subscriptions.empty); s.receive(completion: hearers.end!) }
    }
    public func send(_ v: Output) { let open = hearers.lock.withLock { guard hearers.end == nil else { return false }; now = v; return true }; if open { hearers.offer(v) } }
    public func send(completion c: Subscribers.Completion<Failure>) { above = []; hearers.finish(c) }
    public func send(subscription s: any Subscription) { above.append(s); s.request(.unlimited) }
}

// ---- models ----

public final class ObservableObjectPublisher: Publisher, @unchecked Sendable {
    public typealias Output = Void
    public typealias Failure = Never
    private let hearers = Conduits<Void, Never>()
    public init() {}
    public func receive<S: Subscriber>(subscriber s: S) where S.Input == Void, S.Failure == Never { let ear = Ear(s, hearers, of: self, "ObservableObjectPublisher"); _ = hearers.add(ear); s.receive(subscription: ear) }
    public func send() { hearers.offer(()) }
}
public protocol ObservableObject: AnyObject {
    associatedtype ObjectWillChangePublisher: Publisher = ObservableObjectPublisher where ObjectWillChangePublisher.Failure == Never
    var objectWillChange: ObjectWillChangePublisher { get }
}
nonisolated(unsafe) private var changes = NSMapTable<AnyObject, ObservableObjectPublisher>.weakToStrongObjects()
private let changesLock = NSLock()
extension ObservableObject where ObjectWillChangePublisher == ObservableObjectPublisher {
    public var objectWillChange: ObservableObjectPublisher { changesLock.withLock { if let p = changes.object(forKey: self) { return p }; let p = ObservableObjectPublisher(); changes.setObject(p, forKey: self); return p } }
}
/// Its publisher speaks before the value is set: who asks the model then still reads the old one.
@propertyWrapper public struct Published<Value> {
    final class Own {
        let hearers = Conduits<Value, Never>()
        var now: Value, links: [AnyCancellable] = []
        init(_ v: Value) { now = v }
        func set(_ v: Value) { hearers.offer(v); now = v }
    }
    public struct Publisher: Combine.Publisher {
        public typealias Output = Value
        public typealias Failure = Never
        fileprivate let own: Own
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Value, S.Failure == Never { let ear = Ear(s, own.hearers, of: own, "PublishedSubject") { [own] in own.now }; _ = own.hearers.add(ear); s.receive(subscription: ear) }
    }
    private let own: Own
    public init(wrappedValue: Value) { own = Own(wrappedValue) }
    public init(initialValue: Value) { self.init(wrappedValue: initialValue) }
    public var projectedValue: Publisher { mutating get { Publisher(own: own) } set {} }
    @available(*, unavailable, message: "@Published is only available on properties of classes") public var wrappedValue: Value { get { fatalError() } set { fatalError() } }
    public static subscript<T: ObservableObject>(_enclosingInstance on: T, wrapped wrapped: ReferenceWritableKeyPath<T, Value>, storage storage: ReferenceWritableKeyPath<T, Self>) -> Value {
        get { on[keyPath: storage].own.now }
        set { (on.objectWillChange as? ObservableObjectPublisher)?.send(); on[keyPath: storage].own.set(newValue) }
    }
    /// In a class that is no model, whose own changes nobody hears of
    public static subscript<T: AnyObject>(_enclosingInstance on: T, wrapped wrapped: ReferenceWritableKeyPath<T, Value>, storage storage: ReferenceWritableKeyPath<T, Self>) -> Value {
        get { on[keyPath: storage].own.now }
        set { on[keyPath: storage].own.set(newValue) }
    }
}
extension Publisher where Failure == Never {
    /// Lasts as long as the property does: there is nothing to cancel.
    public func assign(to published: inout Published<Output>.Publisher) { let own = published.own; own.links.append(sink { [weak own] in own?.set($0) }) }
}

// ---- shared ----

extension Publishers {
    public final class Multicast<Upstream: Publisher, SubjectType: Subject>: ConnectablePublisher where SubjectType.Output == Upstream.Output, SubjectType.Failure == Upstream.Failure {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, createSubject: () -> SubjectType
        private lazy var subject = createSubject()
        public init(upstream: Upstream, createSubject: @escaping () -> SubjectType) { (self.upstream, self.createSubject) = (upstream, createSubject) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { subject.subscribe(Steps(s, "Multicast", same: { $0 }) { .give($0) }) }
        public func connect() -> any Cancellable { upstream.subscribe(subject) }
    }
    public struct Autoconnect<Upstream: ConnectablePublisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream
        private let shared: Shared<Upstream>
        public init(upstream: Upstream) { (self.upstream, shared) = (upstream, Shared(upstream, again: false)) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { shared.take(s, "Autoconnect") }
    }
    public final class Share<Upstream: Publisher>: Publisher, Equatable {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream
        private let shared: Shared<Multicast<Upstream, PassthroughSubject<Output, Failure>>>
        public init(upstream: Upstream) { (self.upstream, shared) = (upstream, Shared(Multicast(upstream: upstream) { .init() }, again: true)) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { shared.take(s, "Multicast") }
        public static func == (a: Share, b: Share) -> Bool { a === b }
    }
    /// Connects with the first who comes and lets go after the last one went.
    final class Shared<From: ConnectablePublisher> {
        private let from: From, lock = NSRecursiveLock()
        private var count = 0, link: (any Cancellable)?
        init(_ f: From, again: Bool) { from = f }
        func take<S: Subscriber>(_ s: S, _ name: String) where S.Input == From.Output, S.Failure == From.Failure {
            from.subscribe(Counted(s, name, self))
            let first = lock.withLock { count += 1; return count == 1 }
            if first { let c = from.connect(); lock.withLock { link = c } }
        }
        func leave() { let last: (any Cancellable)? = lock.withLock { count -= 1; guard count == 0 else { return nil }; let l = link; link = nil; return l }; last?.cancel() }
    }
    final class Counted<From: ConnectablePublisher, Down: Subscriber>: Between<From.Output, From.Failure, Down> where Down.Input == From.Output, Down.Failure == From.Failure {
        private var shared: Shared<From>?
        init(_ down: Down, _ name: String, _ s: Shared<From>) { shared = s; super.init(down, name) }
        override func receive(_ v: From.Output) -> Subscribers.Demand { ended ? .none : down.receive(v) }
        override func receive(completion c: Subscribers.Completion<From.Failure>) { guard !ended else { return }; over(); shared = nil; down.receive(completion: c) }
        override func cancel() { guard !ended else { return }; super.cancel(); let s = shared; shared = nil; s?.leave() }
    }
    public struct MakeConnectable<Upstream: Publisher>: ConnectablePublisher where Upstream.Failure == Never {
        public typealias Output = Upstream.Output
        public typealias Failure = Never
        private let inner: Multicast<Upstream, PassthroughSubject<Output, Never>>
        public init(upstream: Upstream) { inner = Multicast(upstream: upstream) { .init() } }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Never { inner.subscribe(s) }
        public func connect() -> any Cancellable { inner.connect() }
    }
}
extension Publisher {
    public func multicast<S: Subject>(_ make: @escaping () -> S) -> Publishers.Multicast<Self, S> where S.Output == Output, S.Failure == Failure { .init(upstream: self, createSubject: make) }
    public func multicast<S: Subject>(subject: S) -> Publishers.Multicast<Self, S> where S.Output == Output, S.Failure == Failure { .init(upstream: self) { subject } }
    public func share() -> Publishers.Share<Self> { .init(upstream: self) }
}
extension Publisher where Failure == Never { public func makeConnectable() -> Publishers.MakeConnectable<Self> { .init(upstream: self) } }
extension ConnectablePublisher { public func autoconnect() -> Publishers.Autoconnect<Self> { .init(upstream: self) } }
