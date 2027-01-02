// Operators that look at one value at a time, and those that hear all of them before they say one thing.

/// Hears the one above and is what the one below asks and cancels.
class Between<Input, Above: Error, Down: Subscriber>: Subscriber, Subscription, CustomStringConvertible {
    typealias Failure = Above
    let down: Down, description: String
    private(set) final var up: (any Subscription)?
    final var ended = false
    init(_ down: Down, _ name: String) { (self.down, description) = (down, name) }
    func receive(subscription s: any Subscription) {
        guard up == nil, !ended else { s.cancel(); return }
        up = s
        begin()
    }
    func begin() { down.receive(subscription: self) }
    func receive(_ v: Input) -> Subscribers.Demand { .none }
    func receive(completion c: Subscribers.Completion<Above>) {}
    func request(_ d: Subscribers.Demand) { up?.request(d) }
    func cancel() { ended = true; let s = up; up = nil; s?.cancel() }
    /// The one above has ended by itself.
    final func over() { (ended, up) = (true, nil) }
    /// It wants no more of the one above, and isn't done with the one below.
    final func lets() { let s = up; up = nil; s?.cancel() }
}

/// What becomes of a value
enum Step<Output> { case give(Output), skip, last(Output), end
    /// Not given, and no other one asked for: it was counted before.
    case lost }

final class Steps<Input, Above: Error, Down: Subscriber>: Between<Input, Above, Down> {
    private let step: (Input) throws -> Step<Down.Input>, wrong: (any Error) -> Down.Failure, same: (Above) -> Down.Failure
    /// The one below gets the subscription from above as it is: what never ends by itself needs no place between.
    private let passes: Bool
    /// How many more than it is asked for it asks for, the first time
    private var ahead: Int
    /// What failed and is still told values goes on, where its source doesn't hear that it was cancelled.
    private let goesOn: Bool
    private var failed = false
    init(_ down: Down, _ name: String, passes: Bool = false, ahead: Int = 0, goesOn: Bool = false, same: @escaping (Above) -> Down.Failure, wrong: @escaping (any Error) -> Down.Failure = { fatalError("\($0)") }, _ step: @escaping (Input) throws -> Step<Down.Input>) {
        (self.step, self.wrong, self.same, self.passes, self.ahead, self.goesOn) = (step, wrong, same, passes, ahead, goesOn)
        super.init(down, name)
    }
    override func receive(subscription s: any Subscription) { if passes { down.receive(subscription: s) } else { super.receive(subscription: s) } }
    override func request(_ d: Subscribers.Demand) { let more = ahead; ahead = 0; super.request(more > 0 ? d + more : d) }
    override func receive(_ v: Input) -> Subscribers.Demand {
        guard !ended || failed else { return .none }
        do {
            switch try step(v) {
            case .give(let o): return down.receive(o)
            case .skip: return .max(1)
            case .lost: break
            case .last(let o):
                ended = true
                _ = down.receive(o)
                // Who has it may have had enough by then.
                if up != nil { cancel(); down.receive(completion: .finished) }
            case .end: cancel(); down.receive(completion: .finished)
            }
        } catch {
            if !failed { cancel(); failed = goesOn; down.receive(completion: .failure(wrong(error))) }
        }
        return .none
    }
    override func receive(completion c: Subscribers.Completion<Above>) {
        guard !ended else { return }
        over()
        switch c { case .finished: down.receive(completion: .finished); case .failure(let e): down.receive(completion: .failure(same(e))) }
    }
}

/// Hears all that is above, or as much as it needs; the one thing that it says waits until it's asked for.
final class Sums<Input, Above: Error, Down: Subscriber>: Between<Input, Above, Down> {
    private let step: (Input) throws -> Bool, total: () throws -> Down.Input?, wrong: (any Error) -> Down.Failure, same: (Above) -> Down.Failure
    private var asked = false, ready: Down.Input?
    /// `step` says whether more is needed, `total` what it comes to, nil for nothing.
    init(_ down: Down, _ name: String, same: @escaping (Above) -> Down.Failure, wrong: @escaping (any Error) -> Down.Failure = { fatalError("\($0)") }, total: @escaping () throws -> Down.Input?, _ step: @escaping (Input) throws -> Bool) {
        (self.step, self.total, self.wrong, self.same) = (step, total, wrong, same)
        super.init(down, name)
    }
    override func begin() { down.receive(subscription: self); up?.request(.unlimited) }
    override func receive(_ v: Input) -> Subscribers.Demand {
        guard !ended else { return .none }
        do { if try !step(v) { cancel(); finish() } } catch { cancel(); down.receive(completion: .failure(wrong(error))) }
        return .none
    }
    override func receive(completion c: Subscribers.Completion<Above>) {
        guard !ended else { return }
        over()
        switch c { case .finished: finish(); case .failure(let e): down.receive(completion: .failure(same(e))) }
    }
    private func finish() {
        do {
            guard let v = try total() else { down.receive(completion: .finished); return }
            if asked { give(v) } else { ready = v }
        } catch { down.receive(completion: .failure(wrong(error))) }
    }
    private func give(_ v: Down.Input) { _ = down.receive(v); down.receive(completion: .finished) }
    override func request(_ d: Subscribers.Demand) {
        asked = true
        if let v = ready { ready = nil; give(v) }
    }
    override func cancel() { ready = nil; super.cancel() }
}

extension Publishers {
    public struct Map<Upstream: Publisher, Output>: Publisher {
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, transform: (Upstream.Output) -> Output
        public init(upstream: Upstream, transform: @escaping (Upstream.Output) -> Output) { (self.upstream, self.transform) = (upstream, transform) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.subscribe(Steps(s, "Map", passes: true, same: { $0 }) { [transform] in .give(transform($0)) }) }
    }
    public struct MapError<Upstream: Publisher, Failure: Error>: Publisher {
        public typealias Output = Upstream.Output
        public let upstream: Upstream, transform: (Upstream.Failure) -> Failure
        public init(upstream: Upstream, transform: @escaping (Upstream.Failure) -> Failure) { (self.upstream, self.transform) = (upstream, transform) }
        public init(upstream: Upstream, _ map: @escaping (Upstream.Failure) -> Failure) { (self.upstream, transform) = (upstream, map) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.subscribe(Steps(s, "MapError", passes: true, same: transform) { .give($0) }) }
    }
    public struct SetFailureType<Upstream: Publisher, Failure: Error>: Publisher where Upstream.Failure == Never {
        public typealias Output = Upstream.Output
        public let upstream: Upstream
        public init(upstream: Upstream) { self.upstream = upstream }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.subscribe(Steps(s, "SetFailureType", passes: true, same: { switch $0 {} }) { .give($0) }) }
        public func setFailureType<E: Error>(to: E.Type) -> SetFailureType<Upstream, E> { .init(upstream: upstream) }
    }
    /// Who looks at each value, by a closure that is made anew for each that subscribes: so what it counts is its own.
    public struct _Each<Upstream: Publisher, Output, Failure: Error>: Publisher {
        public let upstream: Upstream
        let name: String, passes: Bool, ahead: Int, goesOn: Bool, same: (Upstream.Failure) -> Failure, wrong: (any Error) -> Failure, make: () -> (Upstream.Output) throws -> Step<Output>
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.subscribe(Steps(s, name, passes: passes, ahead: ahead, goesOn: goesOn, same: same, wrong: wrong, make())) }
    }
    /// Who says one thing at the end
    public struct _Whole<Upstream: Publisher, Output, Failure: Error>: Publisher {
        public let upstream: Upstream
        let name: String, same: (Upstream.Failure) -> Failure, wrong: (any Error) -> Failure, make: () -> (step: (Upstream.Output) throws -> Bool, total: () throws -> Output?)
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { let own = make(); upstream.subscribe(Sums(s, name, same: same, wrong: wrong, total: own.total, own.step)) }
    }
    // By the names that Apple gives them, for who writes them down
    public typealias Filter<U: Publisher> = _Each<U, U.Output, U.Failure>
    public typealias CompactMap<U: Publisher, T> = _Each<U, T, U.Failure>
    public typealias RemoveDuplicates<U: Publisher> = _Each<U, U.Output, U.Failure>
    public typealias Scan<U: Publisher, T> = _Each<U, T, U.Failure>
    public typealias Drop<U: Publisher> = _Each<U, U.Output, U.Failure>
    public typealias DropWhile<U: Publisher> = _Each<U, U.Output, U.Failure>
    public typealias PrefixWhile<U: Publisher> = _Each<U, U.Output, U.Failure>
    public typealias TryMap<U: Publisher, T> = _Each<U, T, any Error>
    public typealias TryFilter<U: Publisher> = _Each<U, U.Output, any Error>
    public typealias TryCompactMap<U: Publisher, T> = _Each<U, T, any Error>
    public typealias TryScan<U: Publisher, T> = _Each<U, T, any Error>
    public typealias TryRemoveDuplicates<U: Publisher> = _Each<U, U.Output, any Error>
    public typealias TryDropWhile<U: Publisher> = _Each<U, U.Output, any Error>
    public typealias TryPrefixWhile<U: Publisher> = _Each<U, U.Output, any Error>
    public typealias Encode<U: Publisher, C: TopLevelEncoder> = _Each<U, C.Output, any Error> where U.Output: Encodable
    public typealias Decode<U: Publisher, T: Decodable, C: TopLevelDecoder> = _Each<U, T, any Error> where U.Output == C.Input
    public typealias Collect<U: Publisher> = _Whole<U, [U.Output], U.Failure>
    public typealias Count<U: Publisher> = _Whole<U, Int, U.Failure>
    public typealias Reduce<U: Publisher, T> = _Whole<U, T, U.Failure>
    public typealias Comparison<U: Publisher> = _Whole<U, U.Output, U.Failure>
    public typealias Contains<U: Publisher> = _Whole<U, Bool, U.Failure>
    public typealias ContainsWhere<U: Publisher> = _Whole<U, Bool, U.Failure>
    public typealias AllSatisfy<U: Publisher> = _Whole<U, Bool, U.Failure>
    public typealias First<U: Publisher> = _Whole<U, U.Output, U.Failure>
    public typealias FirstWhere<U: Publisher> = _Whole<U, U.Output, U.Failure>
    public typealias Last<U: Publisher> = _Whole<U, U.Output, U.Failure>
    public typealias LastWhere<U: Publisher> = _Whole<U, U.Output, U.Failure>
    public typealias TryReduce<U: Publisher, T> = _Whole<U, T, any Error>
    public typealias TryComparison<U: Publisher> = _Whole<U, U.Output, any Error>
    public typealias TryContainsWhere<U: Publisher> = _Whole<U, Bool, any Error>
    public typealias TryAllSatisfy<U: Publisher> = _Whole<U, Bool, any Error>
    public typealias TryFirstWhere<U: Publisher> = _Whole<U, U.Output, any Error>
    public typealias TryLastWhere<U: Publisher> = _Whole<U, U.Output, any Error>
}

extension Publisher {
    func each<T>(_ name: String, passes: Bool = false, ahead: Int = 0, _ make: @escaping () -> (Output) -> Step<T>) -> Publishers._Each<Self, T, Failure> { .init(upstream: self, name: name, passes: passes, ahead: ahead, goesOn: false, same: { $0 }, wrong: { fatalError("\($0)") }, make: make) }
    func eachTry<T>(_ name: String, goesOn: Bool = false, _ make: @escaping () -> (Output) throws -> Step<T>) -> Publishers._Each<Self, T, any Error> { .init(upstream: self, name: name, passes: false, ahead: 0, goesOn: goesOn, same: { $0 }, wrong: { $0 }, make: make) }
    func whole<T>(_ name: String, _ make: @escaping () -> (step: (Output) -> Bool, total: () -> T?)) -> Publishers._Whole<Self, T, Failure> { .init(upstream: self, name: name, same: { $0 }, wrong: { fatalError("\($0)") }, make: { let m = make(); return (m.step, m.total) }) }
    func wholeTry<T>(_ name: String, _ make: @escaping () -> (step: (Output) throws -> Bool, total: () throws -> T?)) -> Publishers._Whole<Self, T, any Error> { .init(upstream: self, name: name, same: { $0 }, wrong: { $0 }, make: make) }

    public func map<T>(_ transform: @escaping (Output) -> T) -> Publishers.Map<Self, T> { .init(upstream: self, transform: transform) }
    public func map<T>(_ path: KeyPath<Output, T>) -> Publishers.Map<Self, T> { .init(upstream: self) { $0[keyPath: path] } }
    public func map<A, B>(_ a: KeyPath<Output, A>, _ b: KeyPath<Output, B>) -> Publishers.Map<Self, (A, B)> { .init(upstream: self) { ($0[keyPath: a], $0[keyPath: b]) } }
    public func map<A, B, C>(_ a: KeyPath<Output, A>, _ b: KeyPath<Output, B>, _ c: KeyPath<Output, C>) -> Publishers.Map<Self, (A, B, C)> { .init(upstream: self) { ($0[keyPath: a], $0[keyPath: b], $0[keyPath: c]) } }
    public func tryMap<T>(_ f: @escaping (Output) throws -> T) -> Publishers._Each<Self, T, any Error> { eachTry("TryMap", goesOn: true) { { .give(try f($0)) } } }
    public func mapError<E: Error>(_ f: @escaping (Failure) -> E) -> Publishers.MapError<Self, E> { .init(upstream: self, transform: f) }
    public func replaceNil<T>(with v: T) -> Publishers.Map<Self, T> where Output == T? { .init(upstream: self) { $0 ?? v } }
    public func scan<T>(_ first: T, _ f: @escaping (T, Output) -> T) -> Publishers._Each<Self, T, Failure> { each("Scan", passes: true) { var now = first; return { now = f(now, $0); return .give(now) } } }
    public func tryScan<T>(_ first: T, _ f: @escaping (T, Output) throws -> T) -> Publishers._Each<Self, T, any Error> { eachTry("TryScan", goesOn: true) { var now = first; return { now = try f(now, $0); return .give(now) } } }

    public func filter(_ keep: @escaping (Output) -> Bool) -> Publishers._Each<Self, Output, Failure> { each("Filter", passes: true) { { keep($0) ? .give($0) : .skip } } }
    public func tryFilter(_ keep: @escaping (Output) throws -> Bool) -> Publishers._Each<Self, Output, any Error> { eachTry("TryFilter") { { try keep($0) ? .give($0) : .skip } } }
    public func compactMap<T>(_ f: @escaping (Output) -> T?) -> Publishers._Each<Self, T, Failure> { each("CompactMap", passes: true) { { f($0).map { .give($0) } ?? .skip } } }
    public func tryCompactMap<T>(_ f: @escaping (Output) throws -> T?) -> Publishers._Each<Self, T, any Error> { eachTry("TryCompactMap") { { try f($0).map { .give($0) } ?? .skip } } }
    public func removeDuplicates(by same: @escaping (Output, Output) -> Bool) -> Publishers._Each<Self, Output, Failure> { each("RemoveDuplicates") { var last: Output?; return { v in if let l = last, same(l, v) { return .skip }; last = v; return .give(v) } } }
    public func tryRemoveDuplicates(by same: @escaping (Output, Output) throws -> Bool) -> Publishers._Each<Self, Output, any Error> { eachTry("TryRemoveDuplicates") { var last: Output?; return { v in if let l = last, try same(l, v) { return .skip }; last = v; return .give(v) } } }
    public func dropFirst(_ n: Int = 1) -> Publishers._Each<Self, Output, Failure> { precondition(n >= 0, "count must not be negative"); return each("Drop", ahead: n) { var left = n; return { if left > 0 { left -= 1; return .lost }; return .give($0) } } }
    public func drop(while f: @escaping (Output) -> Bool) -> Publishers._Each<Self, Output, Failure> { each("DropWhile") { var open = false; return { if !open, f($0) { return .skip }; open = true; return .give($0) } } }
    public func tryDrop(while f: @escaping (Output) throws -> Bool) -> Publishers._Each<Self, Output, any Error> { eachTry("TryDropWhile") { var open = false; return { if !open, try f($0) { return .skip }; open = true; return .give($0) } } }
    public func prefix(while f: @escaping (Output) -> Bool) -> Publishers._Each<Self, Output, Failure> { each("PrefixWhile") { { f($0) ? .give($0) : .end } } }
    public func tryPrefix(while f: @escaping (Output) throws -> Bool) -> Publishers._Each<Self, Output, any Error> { eachTry("TryPrefixWhile") { { try f($0) ? .give($0) : .end } } }
    public func prefix(_ n: Int) -> Publishers.Output<Self> { output(in: ..<n) }
    public func output(at i: Int) -> Publishers.Output<Self> { output(in: i...i) }
    public func output<R: RangeExpression>(in r: R) -> Publishers.Output<Self> where R.Bound == Int { .init(upstream: self, range: r.relative(to: 0..<Int.max)) }

    public func collect() -> Publishers._Whole<Self, [Output], Failure> { whole("Collect") { var all: [Output] = []; return ({ all.append($0); return true }, { all }) } }
    public func ignoreOutput() -> Publishers.IgnoreOutput<Self> { .init(upstream: self) }
    public func count() -> Publishers._Whole<Self, Int, Failure> { whole("Count") { var n = 0; return ({ _ in n += 1; return true }, { n }) } }
    public func reduce<T>(_ first: T, _ f: @escaping (T, Output) -> T) -> Publishers._Whole<Self, T, Failure> { whole("Reduce") { var now = first; return ({ now = f(now, $0); return true }, { now }) } }
    public func tryReduce<T>(_ first: T, _ f: @escaping (T, Output) throws -> T) -> Publishers._Whole<Self, T, any Error> { wholeTry("TryReduce") { var now = first; return ({ now = try f(now, $0); return true }, { now }) } }
    public func max(by less: @escaping (Output, Output) -> Bool) -> Publishers._Whole<Self, Output, Failure> { whole("Comparison") { var best: Output?; return ({ if best.map { b in less($0, b) } != true { best = $0 }; return true }, { best }) } }
    public func min(by less: @escaping (Output, Output) -> Bool) -> Publishers._Whole<Self, Output, Failure> { whole("Comparison") { var best: Output?; return ({ v in if best.map({ less(v, $0) }) != false { best = v }; return true }, { best }) } }
    public func tryMax(by less: @escaping (Output, Output) throws -> Bool) -> Publishers._Whole<Self, Output, any Error> { wholeTry("TryComparison") { var best: Output?; return ({ v in if let b = best, try less(v, b) { return true }; best = v; return true }, { best }) } }
    public func tryMin(by less: @escaping (Output, Output) throws -> Bool) -> Publishers._Whole<Self, Output, any Error> { wholeTry("TryComparison") { var best: Output?; return ({ v in if let b = best, try !less(v, b) { return true }; best = v; return true }, { best }) } }
    public func contains(where f: @escaping (Output) -> Bool) -> Publishers._Whole<Self, Bool, Failure> { whole("ContainsWhere") { var found = false; return ({ found = f($0); return !found }, { found }) } }
    public func tryContains(where f: @escaping (Output) throws -> Bool) -> Publishers._Whole<Self, Bool, any Error> { wholeTry("TryContainsWhere") { var found = false; return ({ found = try f($0); return !found }, { found }) } }
    public func allSatisfy(_ f: @escaping (Output) -> Bool) -> Publishers._Whole<Self, Bool, Failure> { whole("AllSatisfy") { var all = true; return ({ all = f($0); return all }, { all }) } }
    public func tryAllSatisfy(_ f: @escaping (Output) throws -> Bool) -> Publishers._Whole<Self, Bool, any Error> { wholeTry("TryAllSatisfy") { var all = true; return ({ all = try f($0); return all }, { all }) } }
    public func first() -> Publishers._Whole<Self, Output, Failure> { whole("First") { var one: Output?; return ({ one = $0; return false }, { one }) } }
    public func first(where f: @escaping (Output) -> Bool) -> Publishers._Whole<Self, Output, Failure> { whole("TryFirst") { var one: Output?; return ({ guard f($0) else { return true }; one = $0; return false }, { one }) } }
    public func tryFirst(where f: @escaping (Output) throws -> Bool) -> Publishers._Whole<Self, Output, any Error> { wholeTry("TryFirstWhere") { var one: Output?; return ({ guard try f($0) else { return true }; one = $0; return false }, { one }) } }
    public func last() -> Publishers._Whole<Self, Output, Failure> { whole("Last") { var one: Output?; return ({ one = $0; return true }, { one }) } }
    public func last(where f: @escaping (Output) -> Bool) -> Publishers._Whole<Self, Output, Failure> { whole("LastWhere") { var one: Output?; return ({ if f($0) { one = $0 }; return true }, { one }) } }
    public func tryLast(where f: @escaping (Output) throws -> Bool) -> Publishers._Whole<Self, Output, any Error> { wholeTry("TryLastWhere") { var one: Output?; return ({ if try f($0) { one = $0 }; return true }, { one }) } }
}
extension Publisher where Failure == Never {
    public func setFailureType<E: Error>(to: E.Type) -> Publishers.SetFailureType<Self, E> { .init(upstream: self) }
}
extension Publisher where Output: Equatable {
    public func removeDuplicates() -> Publishers._Each<Self, Output, Failure> { removeDuplicates(by: ==) }
    public func contains(_ v: Output) -> Publishers._Whole<Self, Bool, Failure> { whole("Contains") { var found = false; return ({ found = $0 == v; return !found }, { found }) } }
}
extension Publisher where Output: Comparable {
    public func max() -> Publishers._Whole<Self, Output, Failure> { max(by: <) }
    public func min() -> Publishers._Whole<Self, Output, Failure> { min(by: <) }
}
extension Publisher where Output: Encodable {
    public func encode<C: TopLevelEncoder>(encoder: C) -> Publishers._Each<Self, C.Output, any Error> { eachTry("Encode") { { .give(try encoder.encode($0)) } } }
}
extension Publisher {
    public func decode<T: Decodable, C: TopLevelDecoder>(type: T.Type, decoder: C) -> Publishers._Each<Self, T, any Error> where Output == C.Input { eachTry("Decode") { { .give(try decoder.decode(type, from: $0)) } } }
}
extension JSONEncoder: TopLevelEncoder {}
extension JSONDecoder: TopLevelDecoder {}
extension PropertyListEncoder: TopLevelEncoder {}
extension PropertyListDecoder: TopLevelDecoder {}

// ---- with a count of their own ----

extension Publishers {
    public struct Output<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, range: CountableRange<Int>
        public init(upstream: Upstream, range: CountableRange<Int>) { (self.upstream, self.range) = (upstream, range) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure {
            var i = -1
            upstream.subscribe(Steps(s, "Output", same: { $0 }) { [range] in i += 1; return i < range.lowerBound ? .skip : i + 1 >= range.upperBound ? (range.isEmpty ? .end : .last($0)) : .give($0) })
        }
    }
    public struct IgnoreOutput<Upstream: Publisher>: Publisher {
        public typealias Output = Never
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream
        public init(upstream: Upstream) { self.upstream = upstream }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Never, S.Failure == Failure { upstream.subscribe(Deaf(s)) }
    }
    /// Who is below has the subscription of who is above; all of it is asked for besides.
    final class Deaf<Input, Down: Subscriber>: Subscriber {
        private let down: Down
        init(_ d: Down) { down = d }
        func receive(subscription s: any Subscription) { down.receive(subscription: s); s.request(.unlimited) }
        func receive(_ v: Input) -> Subscribers.Demand { .none }
        func receive(completion c: Subscribers.Completion<Down.Failure>) { down.receive(completion: c) }
    }
    public struct CollectByCount<Upstream: Publisher>: Publisher {
        public typealias Output = [Upstream.Output]
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, count: Int
        public init(upstream: Upstream, count: Int) { (self.upstream, self.count) = (upstream, count) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.subscribe(Bunches(s, count)) }
    }
    final class Bunches<Input, Down: Subscriber>: Between<Input, Down.Failure, Down> where Down.Input == [Input] {
        private let count: Int
        private var all: [Input] = []
        init(_ down: Down, _ n: Int) { count = n; super.init(down, "CollectByCount") }
        override func receive(_ v: Input) -> Subscribers.Demand {
            guard !ended else { return .none }
            all.append(v)
            guard all.count == count else { return .none }
            let full = all
            all = []
            return down.receive(full) * count
        }
        override func receive(completion c: Subscribers.Completion<Down.Failure>) {
            guard !ended else { return }
            over()
            if case .finished = c, !all.isEmpty { _ = down.receive(all) }
            all = []
            down.receive(completion: c)
        }
        override func request(_ d: Subscribers.Demand) { super.request(d * count) }
    }
    public struct ReplaceEmpty<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let output: Output, upstream: Upstream
        public init(upstream: Upstream, output: Output) { (self.upstream, self.output) = (upstream, output) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.subscribe(Instead(s, "ReplaceEmpty", output, ofErrors: false)) }
    }
    public struct ReplaceError<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Never
        public let output: Output, upstream: Upstream
        public init(upstream: Upstream, output: Output) { (self.upstream, self.output) = (upstream, output) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Never { upstream.subscribe(Instead(s, "ReplaceError", output, ofErrors: true)) }
    }
    /// One value takes the place of an end that came too early; it waits until it's asked for.
    final class Instead<Above: Error, Down: Subscriber>: Between<Down.Input, Above, Down> {
        private let other: Down.Input, ofErrors: Bool
        private var some = false, wanted = Subscribers.Demand.none, waits = false
        init(_ down: Down, _ name: String, _ v: Down.Input, ofErrors: Bool) { (other, self.ofErrors) = (v, ofErrors); super.init(down, name) }
        override func begin() { down.receive(subscription: self); if !ofErrors { up?.request(.unlimited) } }
        override func receive(_ v: Down.Input) -> Subscribers.Demand {
            guard !ended else { return .none }
            some = true
            wanted -= 1
            let more = down.receive(v)
            wanted += more
            return more
        }
        override func receive(completion c: Subscribers.Completion<Above>) {
            guard !ended else { return }
            over()
            switch c {
            case .finished where ofErrors || some: down.receive(completion: .finished)
            case .failure(let e) where !ofErrors: down.receive(completion: .failure(e as! Down.Failure))
            default: if wanted > 0 { give() } else { waits = true }
            }
        }
        private func give() { _ = down.receive(other); down.receive(completion: .finished) }
        override func request(_ d: Subscribers.Demand) {
            wanted += d
            if waits { waits = false; give() } else { super.request(d) }
        }
        override func cancel() { waits = false; super.cancel() }
    }
    public struct HandleEvents<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream
        public var receiveSubscription: ((any Subscription) -> Void)?, receiveOutput: ((Output) -> Void)?, receiveCompletion: ((Subscribers.Completion<Failure>) -> Void)?, receiveCancel: (() -> Void)?, receiveRequest: ((Subscribers.Demand) -> Void)?
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.subscribe(Told(s, "HandleEvents", .init(receiveSubscription: receiveSubscription, receiveOutput: receiveOutput, receiveCompletion: receiveCompletion, receiveCancel: receiveCancel, receiveRequest: receiveRequest))) }
    }
    /// What `handleEvents` tells, without the publisher above it: nobody below keeps that.
    struct Events<Output, Failure: Error> {
        let receiveSubscription: ((any Subscription) -> Void)?, receiveOutput: ((Output) -> Void)?, receiveCompletion: ((Subscribers.Completion<Failure>) -> Void)?, receiveCancel: (() -> Void)?, receiveRequest: ((Subscribers.Demand) -> Void)?
    }
    final class Told<Down: Subscriber>: Between<Down.Input, Down.Failure, Down> {
        private var on: Events<Down.Input, Down.Failure>?
        init(_ down: Down, _ name: String, _ on: Events<Down.Input, Down.Failure>) { self.on = on; super.init(down, name) }
        override func receive(subscription s: any Subscription) { on?.receiveSubscription?(s); super.receive(subscription: s) }
        override func receive(_ v: Down.Input) -> Subscribers.Demand {
            guard !ended else { return .none }
            on?.receiveOutput?(v)
            let more = down.receive(v)
            if more > 0 { on?.receiveRequest?(more) }
            return more
        }
        override func receive(completion c: Subscribers.Completion<Down.Failure>) { guard !ended else { return }; on?.receiveCompletion?(c); on = nil; over(); down.receive(completion: c) }
        override func request(_ d: Subscribers.Demand) { on?.receiveRequest?(d); super.request(d) }
        override func cancel() { let on = on; self.on = nil; on?.receiveCancel?(); super.cancel() }
    }
    public struct Print<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let prefix: String, upstream: Upstream, stream: (any TextOutputStream)?
        public init(upstream: Upstream, prefix: String, to stream: (any TextOutputStream)? = nil) { (self.upstream, self.stream, self.prefix) = (upstream, stream, prefix.isEmpty ? "" : prefix + ": ") }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.subscribe(Printed(s, prefix, stream)) }
    }
    final class Printed<Down: Subscriber>: Between<Down.Input, Down.Failure, Down> {
        private let prefix: String
        private var stream: (any TextOutputStream)?
        init(_ down: Down, _ prefix: String, _ stream: (any TextOutputStream)?) { (self.prefix, self.stream) = (prefix, stream); super.init(down, "Print") }
        private func say(_ s: String) { if stream != nil { Swift.print(prefix + s, to: &stream!) } else { Swift.print(prefix + s) } }
        private func say(_ d: Subscribers.Demand, _ rest: String = "") { say((d.max.map { "request max: (\($0))" } ?? "request unlimited") + rest) }
        override func receive(subscription s: any Subscription) { say("receive subscription: (\(s))"); super.receive(subscription: s) }
        override func receive(_ v: Down.Input) -> Subscribers.Demand {
            say("receive value: (\(v))")
            guard !ended else { return .none }
            let more = down.receive(v)
            if more > 0 { say(more, " (synchronous)") }
            return more
        }
        override func receive(completion c: Subscribers.Completion<Down.Failure>) {
            switch c { case .finished: say("receive finished"); case .failure(let e): say("receive error: (\(e))") }
            guard !ended else { return }
            over()
            down.receive(completion: c)
        }
        override func request(_ d: Subscribers.Demand) { say(d); super.request(d) }
        override func cancel() { say("receive cancel"); super.cancel() }
    }
}
extension Publisher {
    public func collect(_ n: Int) -> Publishers.CollectByCount<Self> { .init(upstream: self, count: n) }
    public func replaceEmpty(with v: Output) -> Publishers.ReplaceEmpty<Self> { .init(upstream: self, output: v) }
    public func replaceError(with v: Output) -> Publishers.ReplaceError<Self> { .init(upstream: self, output: v) }
    public func handleEvents(receiveSubscription: ((any Subscription) -> Void)? = nil, receiveOutput: ((Output) -> Void)? = nil, receiveCompletion: ((Subscribers.Completion<Failure>) -> Void)? = nil, receiveCancel: (() -> Void)? = nil, receiveRequest: ((Subscribers.Demand) -> Void)? = nil) -> Publishers.HandleEvents<Self> {
        .init(upstream: self, receiveSubscription: receiveSubscription, receiveOutput: receiveOutput, receiveCompletion: receiveCompletion, receiveCancel: receiveCancel, receiveRequest: receiveRequest)
    }
    public func print(_ prefix: String = "", to stream: (any TextOutputStream)? = nil) -> Publishers.Print<Self> { .init(upstream: self, prefix: prefix, to: stream) }
    public func assertNoFailure(_ prefix: String = "", file: StaticString = #file, line: UInt = #line) -> Publishers.AssertNoFailure<Self> { .init(upstream: self, prefix: prefix, file: file, line: line) }
    // Nobody debugs here: there is nobody to stop for.
    public func breakpoint(receiveSubscription: ((any Subscription) -> Bool)? = nil, receiveOutput: ((Output) -> Bool)? = nil, receiveCompletion: ((Subscribers.Completion<Failure>) -> Bool)? = nil) -> Publishers.HandleEvents<Self> {
        func stop() { raise(SIGTRAP) }
        return handleEvents(receiveSubscription: { if receiveSubscription?($0) == true { stop() } }, receiveOutput: { if receiveOutput?($0) == true { stop() } }, receiveCompletion: { if receiveCompletion?($0) == true { stop() } })
    }
    public func breakpointOnError() -> Publishers.HandleEvents<Self> { breakpoint(receiveCompletion: { if case .failure = $0 { return true }; return false }) }
}
extension Publishers {
    public struct AssertNoFailure<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Never
        public let upstream: Upstream, prefix: String, file: StaticString, line: UInt
        public init(upstream: Upstream, prefix: String, file: StaticString, line: UInt) { (self.upstream, self.prefix, self.file, self.line) = (upstream, prefix, file, line) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Never { upstream.subscribe(Steps(s, "AssertNoFailure", passes: true, same: { [prefix, file, line] in fatalError("\(prefix.isEmpty ? "" : prefix + ": ")\($0)", file: file, line: line) }) { .give($0) }) }
    }
}
