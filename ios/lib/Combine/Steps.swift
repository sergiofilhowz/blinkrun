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
    // ---- who looks at each value: what it counts begins anew for each that subscribes ----

    public struct MapKeyPath<Upstream: Publisher, Output>: Publisher {
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, keyPath: KeyPath<Upstream.Output, Output>
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.each(s, "MapKeyPath", passes: true) { [keyPath] in .give($0[keyPath: keyPath]) } }
    }
    public struct MapKeyPath2<Upstream: Publisher, Output0, Output1>: Publisher {
        public typealias Output = (Output0, Output1)
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, keyPath0: KeyPath<Upstream.Output, Output0>, keyPath1: KeyPath<Upstream.Output, Output1>
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.each(s, "MapKeyPath2", passes: true) { [keyPath0, keyPath1] in .give(($0[keyPath: keyPath0], $0[keyPath: keyPath1])) } }
    }
    public struct MapKeyPath3<Upstream: Publisher, Output0, Output1, Output2>: Publisher {
        public typealias Output = (Output0, Output1, Output2)
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, keyPath0: KeyPath<Upstream.Output, Output0>, keyPath1: KeyPath<Upstream.Output, Output1>, keyPath2: KeyPath<Upstream.Output, Output2>
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.each(s, "MapKeyPath3", passes: true) { [keyPath0, keyPath1, keyPath2] in .give(($0[keyPath: keyPath0], $0[keyPath: keyPath1], $0[keyPath: keyPath2])) } }
    }
    public struct TryMap<Upstream: Publisher, Output>: Publisher {
        public typealias Failure = any Error
        public let upstream: Upstream, transform: (Upstream.Output) throws -> Output
        public init(upstream: Upstream, transform: @escaping (Upstream.Output) throws -> Output) { (self.upstream, self.transform) = (upstream, transform) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.eachTry(s, "TryMap", goesOn: true) { [transform] in .give(try transform($0)) } }
    }
    public struct Filter<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, isIncluded: (Upstream.Output) -> Bool
        public init(upstream: Upstream, isIncluded: @escaping (Upstream.Output) -> Bool) { (self.upstream, self.isIncluded) = (upstream, isIncluded) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.each(s, "Filter", passes: true) { [isIncluded] in isIncluded($0) ? .give($0) : .skip } }
    }
    public struct TryFilter<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = any Error
        public let upstream: Upstream, isIncluded: (Upstream.Output) throws -> Bool
        public init(upstream: Upstream, isIncluded: @escaping (Upstream.Output) throws -> Bool) { (self.upstream, self.isIncluded) = (upstream, isIncluded) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.eachTry(s, "TryFilter") { [isIncluded] in try isIncluded($0) ? .give($0) : .skip } }
    }
    public struct CompactMap<Upstream: Publisher, Output>: Publisher {
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, transform: (Upstream.Output) -> Output?
        public init(upstream: Upstream, transform: @escaping (Upstream.Output) -> Output?) { (self.upstream, self.transform) = (upstream, transform) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.each(s, "CompactMap", passes: true) { [transform] in transform($0).map { .give($0) } ?? .skip } }
    }
    public struct TryCompactMap<Upstream: Publisher, Output>: Publisher {
        public typealias Failure = any Error
        public let upstream: Upstream, transform: (Upstream.Output) throws -> Output?
        public init(upstream: Upstream, transform: @escaping (Upstream.Output) throws -> Output?) { (self.upstream, self.transform) = (upstream, transform) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.eachTry(s, "TryCompactMap") { [transform] in try transform($0).map { .give($0) } ?? .skip } }
    }
    public struct Scan<Upstream: Publisher, Output>: Publisher {
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, initialResult: Output, nextPartialResult: (Output, Upstream.Output) -> Output
        public init(upstream: Upstream, initialResult: Output, nextPartialResult: @escaping (Output, Upstream.Output) -> Output) { (self.upstream, self.initialResult, self.nextPartialResult) = (upstream, initialResult, nextPartialResult) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var now = initialResult; upstream.each(s, "Scan", passes: true) { [nextPartialResult] in now = nextPartialResult(now, $0); return .give(now) } }
    }
    public struct TryScan<Upstream: Publisher, Output>: Publisher {
        public typealias Failure = any Error
        public let upstream: Upstream, initialResult: Output, nextPartialResult: (Output, Upstream.Output) throws -> Output
        public init(upstream: Upstream, initialResult: Output, nextPartialResult: @escaping (Output, Upstream.Output) throws -> Output) { (self.upstream, self.initialResult, self.nextPartialResult) = (upstream, initialResult, nextPartialResult) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var now = initialResult; upstream.eachTry(s, "TryScan", goesOn: true) { [nextPartialResult] in now = try nextPartialResult(now, $0); return .give(now) } }
    }
    public struct RemoveDuplicates<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, predicate: (Upstream.Output, Upstream.Output) -> Bool
        public init(upstream: Upstream, predicate: @escaping (Upstream.Output, Upstream.Output) -> Bool) { (self.upstream, self.predicate) = (upstream, predicate) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var last: Output?; upstream.each(s, "RemoveDuplicates") { [predicate] v in if let l = last, predicate(l, v) { return .skip }; last = v; return .give(v) } }
    }
    public struct TryRemoveDuplicates<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = any Error
        public let upstream: Upstream, predicate: (Upstream.Output, Upstream.Output) throws -> Bool
        public init(upstream: Upstream, predicate: @escaping (Upstream.Output, Upstream.Output) throws -> Bool) { (self.upstream, self.predicate) = (upstream, predicate) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var last: Output?; upstream.eachTry(s, "TryRemoveDuplicates") { [predicate] v in if let l = last, try predicate(l, v) { return .skip }; last = v; return .give(v) } }
    }
    public struct Drop<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, count: Int
        public init(upstream: Upstream, count: Int) { (self.upstream, self.count) = (upstream, count) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var left = count; upstream.each(s, "Drop", ahead: count) { if left > 0 { left -= 1; return .lost }; return .give($0) } }
    }
    public struct DropWhile<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, predicate: (Upstream.Output) -> Bool
        public init(upstream: Upstream, predicate: @escaping (Upstream.Output) -> Bool) { (self.upstream, self.predicate) = (upstream, predicate) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var open = false; upstream.each(s, "DropWhile") { [predicate] in if !open, predicate($0) { return .skip }; open = true; return .give($0) } }
    }
    public struct TryDropWhile<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = any Error
        public let upstream: Upstream, predicate: (Upstream.Output) throws -> Bool
        public init(upstream: Upstream, predicate: @escaping (Upstream.Output) throws -> Bool) { (self.upstream, self.predicate) = (upstream, predicate) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var open = false; upstream.eachTry(s, "TryDropWhile") { [predicate] in if !open, try predicate($0) { return .skip }; open = true; return .give($0) } }
    }
    public struct PrefixWhile<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, predicate: (Upstream.Output) -> Bool
        public init(upstream: Upstream, predicate: @escaping (Upstream.Output) -> Bool) { (self.upstream, self.predicate) = (upstream, predicate) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.each(s, "PrefixWhile") { [predicate] in predicate($0) ? .give($0) : .end } }
    }
    public struct TryPrefixWhile<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = any Error
        public let upstream: Upstream, predicate: (Upstream.Output) throws -> Bool
        public init(upstream: Upstream, predicate: @escaping (Upstream.Output) throws -> Bool) { (self.upstream, self.predicate) = (upstream, predicate) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.eachTry(s, "TryPrefixWhile") { [predicate] in try predicate($0) ? .give($0) : .end } }
    }
    public struct Encode<Upstream: Publisher, Coder: TopLevelEncoder>: Publisher where Upstream.Output: Encodable {
        public typealias Output = Coder.Output
        public typealias Failure = any Error
        public let upstream: Upstream, encoder: Coder
        public init(upstream: Upstream, encoder: Coder) { (self.upstream, self.encoder) = (upstream, encoder) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.eachTry(s, "Encode") { [encoder] in .give(try encoder.encode($0)) } }
    }
    public struct Decode<Upstream: Publisher, Output: Decodable, Coder: TopLevelDecoder>: Publisher where Upstream.Output == Coder.Input {
        public typealias Failure = any Error
        public let upstream: Upstream, decoder: Coder
        public init(upstream: Upstream, decoder: Coder) { (self.upstream, self.decoder) = (upstream, decoder) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.eachTry(s, "Decode") { [decoder] in .give(try decoder.decode(Output.self, from: $0)) } }
    }

    // ---- who says one thing at the end ----

    public struct Collect<Upstream: Publisher>: Publisher {
        public typealias Output = [Upstream.Output]
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream
        public init(upstream: Upstream) { self.upstream = upstream }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var all: [Upstream.Output] = []; upstream.whole(s, "Collect", { all.append($0); return true }, { all }) }
    }
    public struct Count<Upstream: Publisher>: Publisher {
        public typealias Output = Int
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream
        public init(upstream: Upstream) { self.upstream = upstream }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var n = 0; upstream.whole(s, "Count", { _ in n += 1; return true }, { n }) }
    }
    public struct Reduce<Upstream: Publisher, Output>: Publisher {
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, initial: Output, nextPartialResult: (Output, Upstream.Output) -> Output
        public init(upstream: Upstream, initial: Output, nextPartialResult: @escaping (Output, Upstream.Output) -> Output) { (self.upstream, self.initial, self.nextPartialResult) = (upstream, initial, nextPartialResult) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var now = initial; upstream.whole(s, "Reduce", { [nextPartialResult] in now = nextPartialResult(now, $0); return true }, { now }) }
    }
    public struct TryReduce<Upstream: Publisher, Output>: Publisher {
        public typealias Failure = any Error
        public let upstream: Upstream, initial: Output, nextPartialResult: (Output, Upstream.Output) throws -> Output
        public init(upstream: Upstream, initial: Output, nextPartialResult: @escaping (Output, Upstream.Output) throws -> Output) { (self.upstream, self.initial, self.nextPartialResult) = (upstream, initial, nextPartialResult) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var now = initial; upstream.wholeTry(s, "TryReduce", { [nextPartialResult] in now = try nextPartialResult(now, $0); return true }, { now }) }
    }
    public struct Comparison<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, areInIncreasingOrder: (Upstream.Output, Upstream.Output) -> Bool
        /// Whether the new one goes in the place of the best until then: for the least only what is less, for the greatest also its like.
        let takes: (_ new: Upstream.Output, _ best: Upstream.Output) -> Bool
        public init(upstream: Upstream, areInIncreasingOrder f: @escaping (Upstream.Output, Upstream.Output) -> Bool) { (self.upstream, areInIncreasingOrder, takes) = (upstream, f, { !f($0, $1) }) }
        init(upstream: Upstream, least f: @escaping (Upstream.Output, Upstream.Output) -> Bool) { (self.upstream, areInIncreasingOrder, takes) = (upstream, { f($1, $0) }, f) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var best: Output?; upstream.whole(s, "Comparison", { [takes] v in if best.map({ takes(v, $0) }) != false { best = v }; return true }, { best }) }
    }
    public struct TryComparison<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = any Error
        public let upstream: Upstream, areInIncreasingOrder: (Upstream.Output, Upstream.Output) throws -> Bool
        /// Whether the new one goes in the place of the best until then: for the least only what is less, for the greatest also its like.
        let takes: (_ new: Upstream.Output, _ best: Upstream.Output) throws -> Bool
        public init(upstream: Upstream, areInIncreasingOrder f: @escaping (Upstream.Output, Upstream.Output) throws -> Bool) { (self.upstream, areInIncreasingOrder, takes) = (upstream, f, { try !f($0, $1) }) }
        init(upstream: Upstream, least f: @escaping (Upstream.Output, Upstream.Output) throws -> Bool) { (self.upstream, areInIncreasingOrder, takes) = (upstream, { try f($1, $0) }, f) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var best: Output?; upstream.wholeTry(s, "TryComparison", { [takes] v in if let b = best, try !takes(v, b) { return true }; best = v; return true }, { best }) }
    }
    public struct Contains<Upstream: Publisher>: Publisher where Upstream.Output: Equatable {
        public typealias Output = Bool
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, output: Upstream.Output
        public init(upstream: Upstream, output: Upstream.Output) { (self.upstream, self.output) = (upstream, output) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var found = false; upstream.whole(s, "Contains", { [output] in found = $0 == output; return !found }, { found }) }
    }
    public struct ContainsWhere<Upstream: Publisher>: Publisher {
        public typealias Output = Bool
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, predicate: (Upstream.Output) -> Bool
        public init(upstream: Upstream, predicate: @escaping (Upstream.Output) -> Bool) { (self.upstream, self.predicate) = (upstream, predicate) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var found = false; upstream.whole(s, "ContainsWhere", { [predicate] in found = predicate($0); return !found }, { found }) }
    }
    public struct TryContainsWhere<Upstream: Publisher>: Publisher {
        public typealias Output = Bool
        public typealias Failure = any Error
        public let upstream: Upstream, predicate: (Upstream.Output) throws -> Bool
        public init(upstream: Upstream, predicate: @escaping (Upstream.Output) throws -> Bool) { (self.upstream, self.predicate) = (upstream, predicate) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var found = false; upstream.wholeTry(s, "TryContainsWhere", { [predicate] in found = try predicate($0); return !found }, { found }) }
    }
    public struct AllSatisfy<Upstream: Publisher>: Publisher {
        public typealias Output = Bool
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, predicate: (Upstream.Output) -> Bool
        public init(upstream: Upstream, predicate: @escaping (Upstream.Output) -> Bool) { (self.upstream, self.predicate) = (upstream, predicate) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var all = true; upstream.whole(s, "AllSatisfy", { [predicate] in all = predicate($0); return all }, { all }) }
    }
    public struct TryAllSatisfy<Upstream: Publisher>: Publisher {
        public typealias Output = Bool
        public typealias Failure = any Error
        public let upstream: Upstream, predicate: (Upstream.Output) throws -> Bool
        public init(upstream: Upstream, predicate: @escaping (Upstream.Output) throws -> Bool) { (self.upstream, self.predicate) = (upstream, predicate) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var all = true; upstream.wholeTry(s, "TryAllSatisfy", { [predicate] in all = try predicate($0); return all }, { all }) }
    }
    public struct First<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream
        public init(upstream: Upstream) { self.upstream = upstream }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var one: Output?; upstream.whole(s, "First", { one = $0; return false }, { one }) }
    }
    public struct FirstWhere<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, predicate: (Upstream.Output) -> Bool
        public init(upstream: Upstream, predicate: @escaping (Upstream.Output) -> Bool) { (self.upstream, self.predicate) = (upstream, predicate) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var one: Output?; upstream.whole(s, "TryFirst", { [predicate] in guard predicate($0) else { return true }; one = $0; return false }, { one }) }
    }
    public struct TryFirstWhere<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = any Error
        public let upstream: Upstream, predicate: (Upstream.Output) throws -> Bool
        public init(upstream: Upstream, predicate: @escaping (Upstream.Output) throws -> Bool) { (self.upstream, self.predicate) = (upstream, predicate) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var one: Output?; upstream.wholeTry(s, "TryFirstWhere", { [predicate] in guard try predicate($0) else { return true }; one = $0; return false }, { one }) }
    }
    public struct Last<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream
        public init(upstream: Upstream) { self.upstream = upstream }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var one: Output?; upstream.whole(s, "Last", { one = $0; return true }, { one }) }
    }
    public struct LastWhere<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, predicate: (Upstream.Output) -> Bool
        public init(upstream: Upstream, predicate: @escaping (Upstream.Output) -> Bool) { (self.upstream, self.predicate) = (upstream, predicate) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var one: Output?; upstream.whole(s, "LastWhere", { [predicate] in if predicate($0) { one = $0 }; return true }, { one }) }
    }
    public struct TryLastWhere<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = any Error
        public let upstream: Upstream, predicate: (Upstream.Output) throws -> Bool
        public init(upstream: Upstream, predicate: @escaping (Upstream.Output) throws -> Bool) { (self.upstream, self.predicate) = (upstream, predicate) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { var one: Output?; upstream.wholeTry(s, "TryLastWhere", { [predicate] in if try predicate($0) { one = $0 }; return true }, { one }) }
    }
}

extension Publisher {
    func each<S: Subscriber>(_ s: S, _ name: String, passes: Bool = false, ahead: Int = 0, _ step: @escaping (Output) -> Step<S.Input>) where S.Failure == Failure { subscribe(Steps(s, name, passes: passes, ahead: ahead, goesOn: false, same: { $0 }, wrong: { fatalError("\($0)") }, step)) }
    func eachTry<S: Subscriber>(_ s: S, _ name: String, goesOn: Bool = false, _ step: @escaping (Output) throws -> Step<S.Input>) where S.Failure == any Error { subscribe(Steps(s, name, passes: false, ahead: 0, goesOn: goesOn, same: { $0 }, wrong: { $0 }, step)) }
    func whole<S: Subscriber>(_ s: S, _ name: String, _ step: @escaping (Output) -> Bool, _ total: @escaping () -> S.Input?) where S.Failure == Failure { subscribe(Sums(s, name, same: { $0 }, wrong: { fatalError("\($0)") }, total: total, step)) }
    func wholeTry<S: Subscriber>(_ s: S, _ name: String, _ step: @escaping (Output) throws -> Bool, _ total: @escaping () throws -> S.Input?) where S.Failure == any Error { subscribe(Sums(s, name, same: { $0 }, wrong: { $0 }, total: total, step)) }

    public func map<T>(_ transform: @escaping (Output) -> T) -> Publishers.Map<Self, T> { .init(upstream: self, transform: transform) }
    public func map<T>(_ path: KeyPath<Output, T>) -> Publishers.MapKeyPath<Self, T> { .init(upstream: self, keyPath: path) }
    public func map<A, B>(_ a: KeyPath<Output, A>, _ b: KeyPath<Output, B>) -> Publishers.MapKeyPath2<Self, A, B> { .init(upstream: self, keyPath0: a, keyPath1: b) }
    public func map<A, B, C>(_ a: KeyPath<Output, A>, _ b: KeyPath<Output, B>, _ c: KeyPath<Output, C>) -> Publishers.MapKeyPath3<Self, A, B, C> { .init(upstream: self, keyPath0: a, keyPath1: b, keyPath2: c) }
    public func tryMap<T>(_ f: @escaping (Output) throws -> T) -> Publishers.TryMap<Self, T> { .init(upstream: self, transform: f) }
    public func mapError<E: Error>(_ f: @escaping (Failure) -> E) -> Publishers.MapError<Self, E> { .init(upstream: self, transform: f) }
    public func replaceNil<T>(with v: T) -> Publishers.Map<Self, T> where Output == T? { .init(upstream: self) { $0 ?? v } }
    public func scan<T>(_ first: T, _ f: @escaping (T, Output) -> T) -> Publishers.Scan<Self, T> { .init(upstream: self, initialResult: first, nextPartialResult: f) }
    public func tryScan<T>(_ first: T, _ f: @escaping (T, Output) throws -> T) -> Publishers.TryScan<Self, T> { .init(upstream: self, initialResult: first, nextPartialResult: f) }

    public func filter(_ keep: @escaping (Output) -> Bool) -> Publishers.Filter<Self> { .init(upstream: self, isIncluded: keep) }
    public func tryFilter(_ keep: @escaping (Output) throws -> Bool) -> Publishers.TryFilter<Self> { .init(upstream: self, isIncluded: keep) }
    public func compactMap<T>(_ f: @escaping (Output) -> T?) -> Publishers.CompactMap<Self, T> { .init(upstream: self, transform: f) }
    public func tryCompactMap<T>(_ f: @escaping (Output) throws -> T?) -> Publishers.TryCompactMap<Self, T> { .init(upstream: self, transform: f) }
    public func removeDuplicates(by same: @escaping (Output, Output) -> Bool) -> Publishers.RemoveDuplicates<Self> { .init(upstream: self, predicate: same) }
    public func tryRemoveDuplicates(by same: @escaping (Output, Output) throws -> Bool) -> Publishers.TryRemoveDuplicates<Self> { .init(upstream: self, predicate: same) }
    public func dropFirst(_ n: Int = 1) -> Publishers.Drop<Self> { precondition(n >= 0, "count must not be negative"); return .init(upstream: self, count: n) }
    public func drop(while f: @escaping (Output) -> Bool) -> Publishers.DropWhile<Self> { .init(upstream: self, predicate: f) }
    public func tryDrop(while f: @escaping (Output) throws -> Bool) -> Publishers.TryDropWhile<Self> { .init(upstream: self, predicate: f) }
    public func prefix(while f: @escaping (Output) -> Bool) -> Publishers.PrefixWhile<Self> { .init(upstream: self, predicate: f) }
    public func tryPrefix(while f: @escaping (Output) throws -> Bool) -> Publishers.TryPrefixWhile<Self> { .init(upstream: self, predicate: f) }
    public func prefix(_ n: Int) -> Publishers.Output<Self> { output(in: ..<n) }
    public func output(at i: Int) -> Publishers.Output<Self> { output(in: i...i) }
    public func output<R: RangeExpression>(in r: R) -> Publishers.Output<Self> where R.Bound == Int { .init(upstream: self, range: r.relative(to: 0..<Int.max)) }

    public func collect() -> Publishers.Collect<Self> { .init(upstream: self) }
    public func ignoreOutput() -> Publishers.IgnoreOutput<Self> { .init(upstream: self) }
    public func count() -> Publishers.Count<Self> { .init(upstream: self) }
    public func reduce<T>(_ first: T, _ f: @escaping (T, Output) -> T) -> Publishers.Reduce<Self, T> { .init(upstream: self, initial: first, nextPartialResult: f) }
    public func tryReduce<T>(_ first: T, _ f: @escaping (T, Output) throws -> T) -> Publishers.TryReduce<Self, T> { .init(upstream: self, initial: first, nextPartialResult: f) }
    public func max(by less: @escaping (Output, Output) -> Bool) -> Publishers.Comparison<Self> { .init(upstream: self, areInIncreasingOrder: less) }
    public func min(by less: @escaping (Output, Output) -> Bool) -> Publishers.Comparison<Self> { .init(upstream: self, least: less) }
    public func tryMax(by less: @escaping (Output, Output) throws -> Bool) -> Publishers.TryComparison<Self> { .init(upstream: self, areInIncreasingOrder: less) }
    public func tryMin(by less: @escaping (Output, Output) throws -> Bool) -> Publishers.TryComparison<Self> { .init(upstream: self, least: less) }
    public func contains(where f: @escaping (Output) -> Bool) -> Publishers.ContainsWhere<Self> { .init(upstream: self, predicate: f) }
    public func tryContains(where f: @escaping (Output) throws -> Bool) -> Publishers.TryContainsWhere<Self> { .init(upstream: self, predicate: f) }
    public func allSatisfy(_ f: @escaping (Output) -> Bool) -> Publishers.AllSatisfy<Self> { .init(upstream: self, predicate: f) }
    public func tryAllSatisfy(_ f: @escaping (Output) throws -> Bool) -> Publishers.TryAllSatisfy<Self> { .init(upstream: self, predicate: f) }
    public func first() -> Publishers.First<Self> { .init(upstream: self) }
    public func first(where f: @escaping (Output) -> Bool) -> Publishers.FirstWhere<Self> { .init(upstream: self, predicate: f) }
    public func tryFirst(where f: @escaping (Output) throws -> Bool) -> Publishers.TryFirstWhere<Self> { .init(upstream: self, predicate: f) }
    public func last() -> Publishers.Last<Self> { .init(upstream: self) }
    public func last(where f: @escaping (Output) -> Bool) -> Publishers.LastWhere<Self> { .init(upstream: self, predicate: f) }
    public func tryLast(where f: @escaping (Output) throws -> Bool) -> Publishers.TryLastWhere<Self> { .init(upstream: self, predicate: f) }
}
extension Publisher where Failure == Never {
    public func setFailureType<E: Error>(to: E.Type) -> Publishers.SetFailureType<Self, E> { .init(upstream: self) }
}
extension Publisher where Output: Equatable {
    public func removeDuplicates() -> Publishers.RemoveDuplicates<Self> { removeDuplicates(by: ==) }
    public func contains(_ v: Output) -> Publishers.Contains<Self> { .init(upstream: self, output: v) }
}
extension Publisher where Output: Comparable {
    public func max() -> Publishers.Comparison<Self> { max(by: <) }
    public func min() -> Publishers.Comparison<Self> { min(by: <) }
}
extension Publisher where Output: Encodable {
    public func encode<C: TopLevelEncoder>(encoder: C) -> Publishers.Encode<Self, C> { .init(upstream: self, encoder: encoder) }
}
extension Publisher {
    public func decode<T: Decodable, C: TopLevelDecoder>(type: T.Type, decoder: C) -> Publishers.Decode<Self, T, C> where Output == C.Input { .init(upstream: self, decoder: decoder) }
}
// Two of a kind are one: measured by the types that Apple's give.
extension Publishers.Map {
    public func map<T>(_ f: @escaping (Output) -> T) -> Publishers.Map<Upstream, T> { let own = transform; return .init(upstream: upstream) { f(own($0)) } }
    public func tryMap<T>(_ f: @escaping (Output) throws -> T) -> Publishers.TryMap<Upstream, T> { let own = transform; return .init(upstream: upstream) { try f(own($0)) } }
}
extension Publishers.TryMap {
    public func map<T>(_ f: @escaping (Output) -> T) -> Publishers.TryMap<Upstream, T> { let own = transform; return .init(upstream: upstream) { f(try own($0)) } }
    public func tryMap<T>(_ f: @escaping (Output) throws -> T) -> Publishers.TryMap<Upstream, T> { let own = transform; return .init(upstream: upstream) { try f(own($0)) } }
}
extension Publishers.CompactMap {
    public func compactMap<T>(_ f: @escaping (Output) -> T?) -> Publishers.CompactMap<Upstream, T> { let own = transform; return .init(upstream: upstream) { own($0).flatMap(f) } }
    public func map<T>(_ f: @escaping (Output) -> T) -> Publishers.CompactMap<Upstream, T> { let own = transform; return .init(upstream: upstream) { own($0).map(f) } }
}
extension Publishers.TryCompactMap {
    public func compactMap<T>(_ f: @escaping (Output) throws -> T?) -> Publishers.TryCompactMap<Upstream, T> { let own = transform; return .init(upstream: upstream) { try own($0).flatMap(f) } }
}
extension Publishers.Filter {
    public func filter(_ keep: @escaping (Output) -> Bool) -> Publishers.Filter<Upstream> { let own = isIncluded; return .init(upstream: upstream) { own($0) && keep($0) } }
    public func tryFilter(_ keep: @escaping (Output) throws -> Bool) -> Publishers.TryFilter<Upstream> { let own = isIncluded; return .init(upstream: upstream) { try own($0) && keep($0) } }
}
extension Publishers.TryFilter {
    public func filter(_ keep: @escaping (Output) -> Bool) -> Publishers.TryFilter<Upstream> { let own = isIncluded; return .init(upstream: upstream) { try own($0) && keep($0) } }
    public func tryFilter(_ keep: @escaping (Output) throws -> Bool) -> Publishers.TryFilter<Upstream> { let own = isIncluded; return .init(upstream: upstream) { try own($0) && keep($0) } }
}
extension Publishers.Collect: Equatable where Upstream: Equatable {}
extension Publishers.Count: Equatable where Upstream: Equatable {}
extension Publishers.Drop: Equatable where Upstream: Equatable {}
extension Publishers.First: Equatable where Upstream: Equatable {}
extension Publishers.Last: Equatable where Upstream: Equatable {}
extension Publishers.Contains: Equatable where Upstream: Equatable {}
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
