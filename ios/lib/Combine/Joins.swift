// Several publishers that become one.

/// Hears one of several and says to the whole which of them it is.
final class Side<Input, Failure: Error>: Subscriber {
    let began: (any Subscription) -> Void, heard: (Input) -> Subscribers.Demand, ended: (Subscribers.Completion<Failure>) -> Void
    init(_ began: @escaping (any Subscription) -> Void, _ heard: @escaping (Input) -> Subscribers.Demand, _ ended: @escaping (Subscribers.Completion<Failure>) -> Void) { (self.began, self.heard, self.ended) = (began, heard, ended) }
    func receive(subscription s: any Subscription) { began(s) }
    func receive(_ v: Input) -> Subscribers.Demand { heard(v) }
    func receive(completion c: Subscribers.Completion<Failure>) { ended(c) }
}
/// The one that several run into. Everything in it happens under its lock.
class Junction<Down: Subscriber>: Subscription, CustomStringConvertible {
    final var down: Down?, wanted = Subscribers.Demand.none, links: [Int: any Subscription] = [:]
    final let lock = NSRecursiveLock()
    let description: String
    init(_ down: Down, _ name: String) { (self.down, description) = (down, name) }
    final func locked<T>(_ body: () -> T) -> T { lock.lock(); defer { lock.unlock() }; return body() }
    func request(_ d: Subscribers.Demand) {}
    func cancel() { let all: [any Subscription] = locked { down = nil; let l = links.keys.sorted().map { links[$0]! }; links = [:]; return l }; for l in all { l.cancel() } }
    /// The end of the whole: who still speaks is told to stop.
    final func finish(_ c: Subscribers.Completion<Down.Failure>) { let to = down; cancel(); to?.receive(completion: c) }
    final func give(_ v: Down.Input) { guard let to = down else { return }; wanted -= 1; wanted += to.receive(v) }
}

// ---- merge ----

final class Merged<Down: Subscriber>: Junction<Down> {
    /// Without an endless demand each one is asked for one at a time, and what comes too early waits.
    private var waiting: [(from: Int, value: Down.Input)] = [], open: Int
    init(_ down: Down, _ n: Int) { open = n; super.init(down, "Merge") }
    func side(_ i: Int) -> Side<Down.Input, Down.Failure> {
        Side({ s in
            let first = self.locked { () -> Subscribers.Demand in self.links[i] = s; return self.wanted == .unlimited ? .unlimited : .max(1) }
            if self.down == nil { s.cancel() } else { s.request(first) }
        }, { v in
            self.locked {
                guard self.down != nil else { return .none }
                if self.wanted == .unlimited { _ = self.down!.receive(v); return .none }
                guard self.wanted > 0 else { self.waiting.append((i, v)); return .none }
                self.give(v)
                return .max(1)
            }
        }, { c in
            self.locked {
                self.links[i] = nil
                self.open -= 1
                if case .failure = c { self.finish(c) } else if self.open == 0, self.waiting.isEmpty { self.finish(c) }
            }
        })
    }
    override func request(_ d: Subscribers.Demand) {
        locked {
            wanted += d
            while wanted > 0, !waiting.isEmpty, down != nil {
                let one = waiting.removeFirst()
                give(one.value)
                links[one.from]?.request(.max(1))
            }
            if open == 0, waiting.isEmpty { finish(.finished) } else if wanted == .unlimited { for l in links.values { l.request(.unlimited) } }
        }
    }
}
extension Publishers {
    public struct MergeMany<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let publishers: [Upstream]
        public init(_ upstream: Upstream...) { publishers = upstream }
        public init<S: Swift.Sequence>(_ upstream: S) where S.Element == Upstream { publishers = Array(upstream) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure {
            guard !publishers.isEmpty else { s.receive(subscription: Subscriptions.empty); s.receive(completion: .finished); return }
            let all = Merged(s, publishers.count)
            s.receive(subscription: all)
            for (i, p) in publishers.enumerated() { p.subscribe(all.side(i)) }
        }
        public func merge(with other: Upstream) -> MergeMany { MergeMany(publishers + [other]) }
    }
    public struct Merge<A: Publisher, B: Publisher>: Publisher where A.Output == B.Output, A.Failure == B.Failure {
        public typealias Output = A.Output
        public typealias Failure = A.Failure
        public let a: A, b: B
        public init(_ a: A, _ b: B) { (self.a, self.b) = (a, b) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { let all = Merged(s, 2); s.receive(subscription: all); a.subscribe(all.side(0)); b.subscribe(all.side(1)) }
    }
    public struct Merge3<A: Publisher, B: Publisher, C: Publisher>: Publisher where A.Output == B.Output, A.Failure == B.Failure, C.Output == A.Output, C.Failure == A.Failure {
        public typealias Output = A.Output
        public typealias Failure = A.Failure
        public let a: A, b: B, c: C
        public init(_ a: A, _ b: B, _ c: C) { (self.a, self.b, self.c) = (a, b, c) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { let all = Merged(s, 3); s.receive(subscription: all); a.subscribe(all.side(0)); b.subscribe(all.side(1)); c.subscribe(all.side(2)) }
    }
}
extension Publisher {
    public typealias _Same = AnyPublisher<Output, Failure>
    public func merge<P: Publisher>(with p: P) -> Publishers.Merge<Self, P> where P.Output == Output, P.Failure == Failure { .init(self, p) }
    public func merge(with other: Self) -> Publishers.MergeMany<Self> { .init(self, other) }
    public func merge<B: Publisher, C: Publisher>(with b: B, _ c: C) -> Publishers.Merge3<Self, B, C> where B.Output == Output, B.Failure == Failure, C.Output == Output, C.Failure == Failure { .init(self, b, c) }
    public func merge<B: Publisher, C: Publisher, D: Publisher>(with b: B, _ c: C, _ d: D) -> Publishers.MergeMany<_Same> where B.Output == Output, B.Failure == Failure, C.Output == Output, C.Failure == Failure, D.Output == Output, D.Failure == Failure { .init(_Same(self), _Same(b), _Same(c), _Same(d)) }
    public func merge<B: Publisher, C: Publisher, D: Publisher, E: Publisher>(with b: B, _ c: C, _ d: D, _ e: E) -> Publishers.MergeMany<_Same> where B.Output == Output, B.Failure == Failure, C.Output == Output, C.Failure == Failure, D.Output == Output, D.Failure == Failure, E.Output == Output, E.Failure == Failure { .init(_Same(self), _Same(b), _Same(c), _Same(d), _Same(e)) }
    public func merge<B: Publisher, C: Publisher, D: Publisher, E: Publisher, F: Publisher>(with b: B, _ c: C, _ d: D, _ e: E, _ f: F) -> Publishers.MergeMany<_Same> where B.Output == Output, B.Failure == Failure, C.Output == Output, C.Failure == Failure, D.Output == Output, D.Failure == Failure, E.Output == Output, E.Failure == Failure, F.Output == Output, F.Failure == Failure { .init(_Same(self), _Same(b), _Same(c), _Same(d), _Same(e), _Same(f)) }
    public func merge<B: Publisher, C: Publisher, D: Publisher, E: Publisher, F: Publisher, G: Publisher>(with b: B, _ c: C, _ d: D, _ e: E, _ f: F, _ g: G) -> Publishers.MergeMany<_Same> where B.Output == Output, B.Failure == Failure, C.Output == Output, C.Failure == Failure, D.Output == Output, D.Failure == Failure, E.Output == Output, E.Failure == Failure, F.Output == Output, F.Failure == Failure, G.Output == Output, G.Failure == Failure { .init(_Same(self), _Same(b), _Same(c), _Same(d), _Same(e), _Same(f), _Same(g)) }
    public func merge<B: Publisher, C: Publisher, D: Publisher, E: Publisher, F: Publisher, G: Publisher, H: Publisher>(with b: B, _ c: C, _ d: D, _ e: E, _ f: F, _ g: G, _ h: H) -> Publishers.MergeMany<_Same> where B.Output == Output, B.Failure == Failure, C.Output == Output, C.Failure == Failure, D.Output == Output, D.Failure == Failure, E.Output == Output, E.Failure == Failure, F.Output == Output, F.Failure == Failure, G.Output == Output, G.Failure == Failure, H.Output == Output, H.Failure == Failure { .init(_Same(self), _Same(b), _Same(c), _Same(d), _Same(e), _Same(f), _Same(g), _Same(h)) }
}

// ---- combineLatest and zip ----

/// What one of them said and nobody has used yet: its newest, or all of it in order
final class Slot<T> { var all: [T] = []; let newest: Bool; init(newest: Bool) { self.newest = newest }; func put(_ v: T) { if newest { all = [v] } else { all.append(v) } } }

/// Says something when each of them has: `make` puts their values together, or gives nil when one lacks.
final class Joined<Down: Subscriber>: Junction<Down> {
    private let count: Int, newest: Bool, make: () -> Down.Input?, empty: (Int) -> Bool
    private var ended: Set<Int> = [], busy = false
    init(_ down: Down, _ n: Int, newest: Bool, make: @escaping () -> Down.Input?, empty: @escaping (Int) -> Bool) { (count, self.newest, self.make, self.empty) = (n, newest, make, empty); super.init(down, newest ? "CombineLatest" : "Zip") }
    func side<T>(_ i: Int, _ slot: Slot<T>) -> Side<T, Down.Failure> {
        Side({ s in
            let all = self.locked { self.links[i] = s; return self.links.count + self.ended.count == self.count }
            if self.down == nil { s.cancel() } else if all { self.down?.receive(subscription: self) }
        }, { v in
            self.locked {
                guard self.down != nil else { return .none }
                slot.put(v)
                guard !self.busy, self.wanted > 0 || !self.newest, let out = self.make() else { return .none }
                self.wanted -= 1
                self.busy = true
                let more = self.down!.receive(out)
                self.busy = false
                self.wanted += more
                if more > 0 { for (k, l) in self.links where k != i { l.request(more) } }
                self.look()
                return more
            }
        }, { c in
            self.locked {
                if case .failure = c { self.finish(c); return }
                self.ended.insert(i)
                self.links[i] = nil
                self.look()
            }
        })
    }
    /// Of the newest the end comes with the last of them; of pairs, when one has ended that has nothing left.
    private func look() { if newest ? ended.count == count : ended.contains(where: empty) { finish(.finished) } }
    override func request(_ d: Subscribers.Demand) { locked { wanted += d; for k in links.keys.sorted() { links[k]?.request(d) } } }
}
extension Publishers {
    public struct CombineLatest<A: Publisher, B: Publisher>: Publisher where A.Failure == B.Failure {
        public typealias Output = (A.Output, B.Output)
        public typealias Failure = A.Failure
        public let a: A, b: B
        public init(_ a: A, _ b: B) { (self.a, self.b) = (a, b) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { join(s, newest: true, a, b) }
    }
    public struct CombineLatest3<A: Publisher, B: Publisher, C: Publisher>: Publisher where A.Failure == B.Failure, B.Failure == C.Failure {
        public typealias Output = (A.Output, B.Output, C.Output)
        public typealias Failure = A.Failure
        public let a: A, b: B, c: C
        public init(_ a: A, _ b: B, _ c: C) { (self.a, self.b, self.c) = (a, b, c) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { join(s, newest: true, a, b, c) }
    }
    public struct CombineLatest4<A: Publisher, B: Publisher, C: Publisher, D: Publisher>: Publisher where A.Failure == B.Failure, B.Failure == C.Failure, C.Failure == D.Failure {
        public typealias Output = (A.Output, B.Output, C.Output, D.Output)
        public typealias Failure = A.Failure
        public let a: A, b: B, c: C, d: D
        public init(_ a: A, _ b: B, _ c: C, _ d: D) { (self.a, self.b, self.c, self.d) = (a, b, c, d) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { join(s, newest: true, a, b, c, d) }
    }
    public struct Zip<A: Publisher, B: Publisher>: Publisher where A.Failure == B.Failure {
        public typealias Output = (A.Output, B.Output)
        public typealias Failure = A.Failure
        public let a: A, b: B
        public init(_ a: A, _ b: B) { (self.a, self.b) = (a, b) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { join(s, newest: false, a, b) }
    }
    public struct Zip3<A: Publisher, B: Publisher, C: Publisher>: Publisher where A.Failure == B.Failure, B.Failure == C.Failure {
        public typealias Output = (A.Output, B.Output, C.Output)
        public typealias Failure = A.Failure
        public let a: A, b: B, c: C
        public init(_ a: A, _ b: B, _ c: C) { (self.a, self.b, self.c) = (a, b, c) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { join(s, newest: false, a, b, c) }
    }
    public struct Zip4<A: Publisher, B: Publisher, C: Publisher, D: Publisher>: Publisher where A.Failure == B.Failure, B.Failure == C.Failure, C.Failure == D.Failure {
        public typealias Output = (A.Output, B.Output, C.Output, D.Output)
        public typealias Failure = A.Failure
        public let a: A, b: B, c: C, d: D
        public init(_ a: A, _ b: B, _ c: C, _ d: D) { (self.a, self.b, self.c, self.d) = (a, b, c, d) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { join(s, newest: false, a, b, c, d) }
    }
}
/// The first of each, which goes when it was one of a pair
private func take<T>(_ s: Slot<T>) -> T { s.newest ? s.all[0] : s.all.removeFirst() }
private func join<A: Publisher, B: Publisher, S: Subscriber>(_ s: S, newest: Bool, _ a: A, _ b: B) where S.Input == (A.Output, B.Output), A.Failure == S.Failure, B.Failure == S.Failure {
    let p = Slot<A.Output>(newest: newest), q = Slot<B.Output>(newest: newest)
    let all = Joined(s, 2, newest: newest, make: { p.all.isEmpty || q.all.isEmpty ? nil : (take(p), take(q)) }, empty: { $0 == 0 ? p.all.isEmpty : q.all.isEmpty })
    a.subscribe(all.side(0, p))
    b.subscribe(all.side(1, q))
}
private func join<A: Publisher, B: Publisher, C: Publisher, S: Subscriber>(_ s: S, newest: Bool, _ a: A, _ b: B, _ c: C) where S.Input == (A.Output, B.Output, C.Output), A.Failure == S.Failure, B.Failure == S.Failure, C.Failure == S.Failure {
    let p = Slot<A.Output>(newest: newest), q = Slot<B.Output>(newest: newest), r = Slot<C.Output>(newest: newest)
    let all = Joined(s, 3, newest: newest, make: { p.all.isEmpty || q.all.isEmpty || r.all.isEmpty ? nil : (take(p), take(q), take(r)) }, empty: { $0 == 0 ? p.all.isEmpty : $0 == 1 ? q.all.isEmpty : r.all.isEmpty })
    a.subscribe(all.side(0, p))
    b.subscribe(all.side(1, q))
    c.subscribe(all.side(2, r))
}
private func join<A: Publisher, B: Publisher, C: Publisher, D: Publisher, S: Subscriber>(_ s: S, newest: Bool, _ a: A, _ b: B, _ c: C, _ d: D) where S.Input == (A.Output, B.Output, C.Output, D.Output), A.Failure == S.Failure, B.Failure == S.Failure, C.Failure == S.Failure, D.Failure == S.Failure {
    let p = Slot<A.Output>(newest: newest), q = Slot<B.Output>(newest: newest), r = Slot<C.Output>(newest: newest), t = Slot<D.Output>(newest: newest)
    let all = Joined(s, 4, newest: newest, make: { p.all.isEmpty || q.all.isEmpty || r.all.isEmpty || t.all.isEmpty ? nil : (take(p), take(q), take(r), take(t)) }, empty: { $0 == 0 ? p.all.isEmpty : $0 == 1 ? q.all.isEmpty : $0 == 2 ? r.all.isEmpty : t.all.isEmpty })
    a.subscribe(all.side(0, p))
    b.subscribe(all.side(1, q))
    c.subscribe(all.side(2, r))
    d.subscribe(all.side(3, t))
}
extension Publisher {
    public func combineLatest<P: Publisher>(_ p: P) -> Publishers.CombineLatest<Self, P> where P.Failure == Failure { .init(self, p) }
    public func combineLatest<P: Publisher, T>(_ p: P, _ f: @escaping (Output, P.Output) -> T) -> Publishers.Map<Publishers.CombineLatest<Self, P>, T> where P.Failure == Failure { combineLatest(p).map { f($0.0, $0.1) } }
    public func combineLatest<P: Publisher, Q: Publisher>(_ p: P, _ q: Q) -> Publishers.CombineLatest3<Self, P, Q> where P.Failure == Failure, Q.Failure == Failure { .init(self, p, q) }
    public func combineLatest<P: Publisher, Q: Publisher, T>(_ p: P, _ q: Q, _ f: @escaping (Output, P.Output, Q.Output) -> T) -> Publishers.Map<Publishers.CombineLatest3<Self, P, Q>, T> where P.Failure == Failure, Q.Failure == Failure { combineLatest(p, q).map { f($0.0, $0.1, $0.2) } }
    public func combineLatest<P: Publisher, Q: Publisher, R: Publisher>(_ p: P, _ q: Q, _ r: R) -> Publishers.CombineLatest4<Self, P, Q, R> where P.Failure == Failure, Q.Failure == Failure, R.Failure == Failure { .init(self, p, q, r) }
    public func combineLatest<P: Publisher, Q: Publisher, R: Publisher, T>(_ p: P, _ q: Q, _ r: R, _ f: @escaping (Output, P.Output, Q.Output, R.Output) -> T) -> Publishers.Map<Publishers.CombineLatest4<Self, P, Q, R>, T> where P.Failure == Failure, Q.Failure == Failure, R.Failure == Failure { combineLatest(p, q, r).map { f($0.0, $0.1, $0.2, $0.3) } }
    public func zip<P: Publisher>(_ p: P) -> Publishers.Zip<Self, P> where P.Failure == Failure { .init(self, p) }
    public func zip<P: Publisher, T>(_ p: P, _ f: @escaping (Output, P.Output) -> T) -> Publishers.Map<Publishers.Zip<Self, P>, T> where P.Failure == Failure { zip(p).map { f($0.0, $0.1) } }
    public func zip<P: Publisher, Q: Publisher>(_ p: P, _ q: Q) -> Publishers.Zip3<Self, P, Q> where P.Failure == Failure, Q.Failure == Failure { .init(self, p, q) }
    public func zip<P: Publisher, Q: Publisher, T>(_ p: P, _ q: Q, _ f: @escaping (Output, P.Output, Q.Output) -> T) -> Publishers.Map<Publishers.Zip3<Self, P, Q>, T> where P.Failure == Failure, Q.Failure == Failure { zip(p, q).map { f($0.0, $0.1, $0.2) } }
    public func zip<P: Publisher, Q: Publisher, R: Publisher>(_ p: P, _ q: Q, _ r: R) -> Publishers.Zip4<Self, P, Q, R> where P.Failure == Failure, Q.Failure == Failure, R.Failure == Failure { .init(self, p, q, r) }
    public func zip<P: Publisher, Q: Publisher, R: Publisher, T>(_ p: P, _ q: Q, _ r: R, _ f: @escaping (Output, P.Output, Q.Output, R.Output) -> T) -> Publishers.Map<Publishers.Zip4<Self, P, Q, R>, T> where P.Failure == Failure, Q.Failure == Failure, R.Failure == Failure { zip(p, q, r).map { f($0.0, $0.1, $0.2, $0.3) } }
}

// ---- publishers out of values ----

/// The publishers that come from above, all at once or only the newest of them
final class Flat<From: Error, Inner: Publisher, Down: Subscriber>: Junction<Down> where Inner.Output == Down.Input {
    private let most: Subscribers.Demand, newest: Bool, same: (Inner.Failure) -> Down.Failure
    private var above: (any Subscription)?, next = 0, over = false, waiting: [(from: Int, value: Down.Input)] = [], begun = false
    // What makes them, and what it holds, stays as long as this does.
    private var makes: Any?
    init(_ down: Down, _ most: Subscribers.Demand, newest: Bool, same: @escaping (Inner.Failure) -> Down.Failure) { (self.most, self.newest, self.same) = (most, newest, same); super.init(down, newest ? "SwitchToLatest" : "FlatMap") }
    func top<T>(_ same: @escaping (From) -> Down.Failure, _ make: @escaping (T) -> Inner) -> Side<T, From> {
        makes = make
        return Side({ s in
            guard self.above == nil, self.down != nil else { s.cancel(); return }
            self.above = s
            self.down?.receive(subscription: self)
            self.above?.request(self.most)
        }, { v in self.open(make(v)); return .none }, { c in
            self.locked {
                self.above = nil
                self.over = true
                switch c { case .failure(let e): self.finish(.failure(same(e))); case .finished: self.look() }
            }
        })
    }
    private func open(_ p: Inner) {
        let i: Int? = locked {
            guard down != nil else { return nil }
            next += 1
            if newest { let old = links; links = [:]; for l in old.values { l.cancel() } }
            running.insert(next)
            if newest { running = [next] }
            return next
        }
        guard let i else { return }
        p.subscribe(Side<Inner.Output, Inner.Failure>({ s in
            let d: Subscribers.Demand? = self.locked { guard self.running.contains(i) else { return nil }; self.links[i] = s; return self.newest || self.wanted == .unlimited ? self.wanted : .max(1) }
            if let d { if d > 0 { s.request(d) } } else { s.cancel() }
        }, { v in
            self.locked {
                guard self.down != nil, self.running.contains(i) else { return .none }
                if self.newest { self.wanted -= 1; let more = self.down!.receive(v); self.wanted += more; return more }
                if self.wanted == .unlimited { _ = self.down!.receive(v); return .none }
                guard self.wanted > 0 else { self.waiting.append((i, v)); return .none }
                self.give(v)
                return .max(1)
            }
        }, { c in
            self.locked {
                guard self.running.remove(i) != nil else { return }
                self.links[i] = nil
                if case .failure(let e) = c { self.finish(.failure(self.same(e))); return }
                if !self.newest, self.most != .unlimited { self.above?.request(.max(1)) }
                self.look()
            }
        }))
    }
    private var running: Set<Int> = []
    private func look() { if over, running.isEmpty, waiting.isEmpty { finish(.finished) } }
    override func request(_ d: Subscribers.Demand) {
        locked {
            wanted += d
            if newest { for l in links.values { l.request(d) }; return }
            while wanted > 0, !waiting.isEmpty, down != nil {
                let one = waiting.removeFirst()
                give(one.value)
                links[one.from]?.request(.max(1))
            }
            if wanted == .unlimited { for l in links.values { l.request(.unlimited) } }
            look()
        }
    }
    override func cancel() { let a = above; above = nil; running = []; waiting = []; super.cancel(); a?.cancel() }
}
extension Publishers {
    public struct FlatMap<NewPublisher: Publisher, Upstream: Publisher>: Publisher where NewPublisher.Failure == Upstream.Failure {
        public typealias Output = NewPublisher.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, maxPublishers: Subscribers.Demand, transform: (Upstream.Output) -> NewPublisher
        public init(upstream: Upstream, maxPublishers: Subscribers.Demand, transform: @escaping (Upstream.Output) -> NewPublisher) { (self.upstream, self.maxPublishers, self.transform) = (upstream, maxPublishers, transform) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.subscribe(Flat<Upstream.Failure, NewPublisher, S>(s, maxPublishers, newest: false, same: { $0 }).top({ $0 }, transform)) }
    }
    public struct SwitchToLatest<P: Publisher, Upstream: Publisher>: Publisher where P == Upstream.Output, P.Failure == Upstream.Failure {
        public typealias Output = P.Output
        public typealias Failure = P.Failure
        public let upstream: Upstream
        public init(upstream: Upstream) { self.upstream = upstream }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.subscribe(Flat<Upstream.Failure, P, S>(s, .unlimited, newest: true, same: { $0 }).top({ $0 }) { $0 }) }
    }
    /// One after the other
    public struct Concatenate<Prefix: Publisher, Suffix: Publisher>: Publisher where Prefix.Output == Suffix.Output, Prefix.Failure == Suffix.Failure {
        public typealias Output = Suffix.Output
        public typealias Failure = Suffix.Failure
        public let prefix: Prefix, suffix: Suffix
        public init(prefix: Prefix, suffix: Suffix) { (self.prefix, self.suffix) = (prefix, suffix) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { prefix.subscribe(Then<Prefix.Failure, Suffix, S>(s, "Concatenate") { c in if case .finished = c { return .go(suffix) }; return .end(c) }) }
    }
    public struct Catch<Upstream: Publisher, NewPublisher: Publisher>: Publisher where Upstream.Output == NewPublisher.Output {
        public typealias Output = Upstream.Output
        public typealias Failure = NewPublisher.Failure
        public let upstream: Upstream, handler: (Upstream.Failure) -> NewPublisher
        public init(upstream: Upstream, handler: @escaping (Upstream.Failure) -> NewPublisher) { (self.upstream, self.handler) = (upstream, handler) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.subscribe(Then<Upstream.Failure, NewPublisher, S>(s, "Catch") { [handler] c in switch c { case .finished: return .end(.finished); case .failure(let e): return .go(handler(e)) } }) }
    }
    public struct TryCatch<Upstream: Publisher, NewPublisher: Publisher>: Publisher where Upstream.Output == NewPublisher.Output {
        public typealias Output = Upstream.Output
        public typealias Failure = any Error
        public let upstream: Upstream, handler: (Upstream.Failure) throws -> NewPublisher
        public init(upstream: Upstream, handler: @escaping (Upstream.Failure) throws -> NewPublisher) { (self.upstream, self.handler) = (upstream, handler) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == any Error {
            upstream.subscribe(Then<Upstream.Failure, MapError<NewPublisher, any Error>, S>(s, "TryCatch") { [handler] c in
                switch c {
                case .finished: return .end(.finished)
                case .failure(let e): do { return .go(MapError(upstream: try handler(e)) { $0 }) } catch { return .end(.failure(error)) }
                }
            })
        }
    }
    public struct Retry<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, retries: Int?
        public init(upstream: Upstream, retries: Int?) { (self.upstream, self.retries) = (upstream, retries) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure {
            var left = retries
            upstream.subscribe(Then<Failure, Upstream, S>(s, "Retry", again: true) { [upstream] c in
                guard case .failure = c, left != 0 else { return .end(c) }
                left = left.map { $0 - 1 }
                return .go(upstream)
            })
        }
    }
    enum Turn<Next: Publisher, Failure: Error> { case go(Next), end(Subscribers.Completion<Failure>) }
    /// Where the first one ends another goes on, with what is still asked for.
    final class Then<From: Error, Next: Publisher, Down: Subscriber>: Subscriber, Subscription, CustomStringConvertible where Next.Output == Down.Input, Next.Failure == Down.Failure {
        typealias Input = Down.Input
        typealias Failure = From
        private var down: Down?, link: (any Subscription)?, wanted = Subscribers.Demand.none, turn: ((Subscribers.Completion<From>) -> Turn<Next, Down.Failure>)?
        private let lock = NSRecursiveLock(), again: Bool
        private var begun = false
        let description: String
        init(_ down: Down, _ name: String, again: Bool = false, _ turn: @escaping (Subscribers.Completion<From>) -> Turn<Next, Down.Failure>) { (self.down, description, self.again, self.turn) = (down, name, again, turn) }
        func receive(subscription s: any Subscription) {
            guard down != nil, link == nil else { s.cancel(); return }
            link = s
            if !begun { begun = true; down?.receive(subscription: self) } else if wanted > 0 { s.request(wanted) }
        }
        func receive(_ v: Input) -> Subscribers.Demand {
            guard let to = down else { return .none }
            wanted -= 1
            let more = to.receive(v)
            wanted += more
            return more
        }
        func receive(completion c: Subscribers.Completion<From>) {
            guard down != nil, let turn else { return }
            link = nil
            if !again { self.turn = nil }
            switch turn(c) {
            case .end(let c): end(c)
            case .go(let next): next.subscribe(Side({ self.receive(subscription: $0) }, { self.receive($0) }, { c in if self.again { self.receive(completion: c as! Subscribers.Completion<From>) } else { self.end(c) } }))
            }
        }
        private func end(_ c: Subscribers.Completion<Down.Failure>) { let to = down; (down, link, turn) = (nil, nil, nil); to?.receive(completion: c) }
        func request(_ d: Subscribers.Demand) { lock.lock(); defer { lock.unlock() }; wanted += d; link?.request(d) }
        func cancel() { let l = link; (down, link, turn) = (nil, nil, nil); l?.cancel() }
    }
    public struct DropUntilOutput<Upstream: Publisher, Other: Publisher>: Publisher where Upstream.Failure == Other.Failure {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, other: Other
        public init(upstream: Upstream, other: Other) { (self.upstream, self.other) = (upstream, other) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { let u = Until<S, Other.Output>(s, "DropUntilOutput", opens: true); u.watch(other); upstream.subscribe(u) }
    }
    public struct PrefixUntilOutput<Upstream: Publisher, Other: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, other: Other
        public init(upstream: Upstream, other: Other) { (self.upstream, self.other) = (upstream, other) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { let u = Until<S, Other.Output>(s, "PrefixUntilOutput", opens: false); u.watch(other); upstream.subscribe(u) }
    }
    final class Until<Down: Subscriber, Sign>: Between<Down.Input, Down.Failure, Down> {
        private let opens: Bool
        private var other: (any Subscription)?, signed = false
        init(_ down: Down, _ name: String, opens: Bool) { self.opens = opens; super.init(down, name) }
        func watch<P: Publisher>(_ p: P) where P.Output == Sign {
            p.subscribe(Side<Sign, P.Failure>({ s in self.other = s; s.request(.max(1)) }, { _ in
                guard !self.ended, !self.signed else { return .none }
                self.signed = true
                self.letGo()
                if !self.opens { self.up?.cancel(); self.over(); self.down.receive(completion: .finished) }
                return .none
            }, { c in
                // Who would open it has gone without a word.
                guard self.opens, !self.signed, !self.ended else { return }
                self.up?.cancel()
                self.over()
                if case .failure(let e) = c, let e = e as? Down.Failure { self.down.receive(completion: .failure(e)) } else { self.down.receive(completion: .finished) }
            }))
        }
        private func letGo() { let o = other; other = nil; o?.cancel() }
        override func receive(_ v: Down.Input) -> Subscribers.Demand { ended ? .none : signed == opens ? down.receive(v) : opens ? .max(1) : .none }
        override func receive(completion c: Subscribers.Completion<Down.Failure>) { guard !ended else { return }; over(); letGo(); down.receive(completion: c) }
        override func cancel() { super.cancel(); letGo() }
    }
}
extension Publisher {
    public func flatMap<P: Publisher>(maxPublishers: Subscribers.Demand = .unlimited, _ f: @escaping (Output) -> P) -> Publishers.FlatMap<P, Self> where P.Failure == Failure { .init(upstream: self, maxPublishers: maxPublishers, transform: f) }
    public func flatMap<P: Publisher>(maxPublishers: Subscribers.Demand = .unlimited, _ f: @escaping (Output) -> P) -> Publishers.FlatMap<Publishers.SetFailureType<P, Failure>, Self> where P.Failure == Never { .init(upstream: self, maxPublishers: maxPublishers) { f($0).setFailureType(to: Failure.self) } }
    public func append<P: Publisher>(_ p: P) -> Publishers.Concatenate<Self, P> where P.Output == Output, P.Failure == Failure { .init(prefix: self, suffix: p) }
    public func append(_ all: Output...) -> Publishers.Concatenate<Self, Publishers.Sequence<[Output], Failure>> { append(all) }
    public func append<S: Sequence>(_ all: S) -> Publishers.Concatenate<Self, Publishers.Sequence<S, Failure>> where S.Element == Output { .init(prefix: self, suffix: .init(sequence: all)) }
    public func prepend<P: Publisher>(_ p: P) -> Publishers.Concatenate<P, Self> where P.Output == Output, P.Failure == Failure { .init(prefix: p, suffix: self) }
    public func prepend(_ all: Output...) -> Publishers.Concatenate<Publishers.Sequence<[Output], Failure>, Self> { prepend(all) }
    public func prepend<S: Sequence>(_ all: S) -> Publishers.Concatenate<Publishers.Sequence<S, Failure>, Self> where S.Element == Output { .init(prefix: .init(sequence: all), suffix: self) }
    public func `catch`<P: Publisher>(_ f: @escaping (Failure) -> P) -> Publishers.Catch<Self, P> where P.Output == Output { .init(upstream: self, handler: f) }
    public func tryCatch<P: Publisher>(_ f: @escaping (Failure) throws -> P) -> Publishers.TryCatch<Self, P> where P.Output == Output { .init(upstream: self, handler: f) }
    public func retry(_ n: Int) -> Publishers.Retry<Self> { .init(upstream: self, retries: n) }
    public func drop<P: Publisher>(untilOutputFrom p: P) -> Publishers.DropUntilOutput<Self, P> where P.Failure == Failure { .init(upstream: self, other: p) }
    public func prefix<P: Publisher>(untilOutputFrom p: P) -> Publishers.PrefixUntilOutput<Self, P> { .init(upstream: self, other: p) }
}
extension Publisher where Failure == Never {
    public func flatMap<P: Publisher>(maxPublishers: Subscribers.Demand = .unlimited, _ f: @escaping (Output) -> P) -> Publishers.FlatMap<P, Publishers.SetFailureType<Self, P.Failure>> { .init(upstream: setFailureType(to: P.Failure.self), maxPublishers: maxPublishers, transform: f) }
    public func flatMap<P: Publisher>(maxPublishers: Subscribers.Demand = .unlimited, _ f: @escaping (Output) -> P) -> Publishers.FlatMap<P, Self> where P.Failure == Never { .init(upstream: self, maxPublishers: maxPublishers, transform: f) }
}
extension Publisher where Output: Publisher {
    public func switchToLatest() -> Publishers.SwitchToLatest<Output, Self> where Output.Failure == Failure { .init(upstream: self) }
    public func switchToLatest() -> Publishers.SwitchToLatest<Publishers.SetFailureType<Output, Failure>, Publishers.Map<Self, Publishers.SetFailureType<Output, Failure>>> where Output.Failure == Never { .init(upstream: map { $0.setFailureType(to: Failure.self) }) }
}
extension Publisher where Output: Publisher, Failure == Never {
    public func switchToLatest() -> Publishers.SwitchToLatest<Output, Publishers.SetFailureType<Self, Output.Failure>> { .init(upstream: setFailureType(to: Output.Failure.self)) }
    public func switchToLatest() -> Publishers.SwitchToLatest<Output, Self> where Output.Failure == Never { .init(upstream: self) }
}
