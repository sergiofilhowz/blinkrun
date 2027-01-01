// Where and when values go on: schedulers, and the operators that wait.

public protocol SchedulerTimeIntervalConvertible {
    static func seconds(_ s: Int) -> Self
    static func seconds(_ s: Double) -> Self
    static func milliseconds(_ ms: Int) -> Self
    static func microseconds(_ us: Int) -> Self
    static func nanoseconds(_ ns: Int) -> Self
}
public protocol Scheduler<SchedulerTimeType> {
    associatedtype SchedulerTimeType: Strideable where SchedulerTimeType.Stride: SchedulerTimeIntervalConvertible
    associatedtype SchedulerOptions
    var now: SchedulerTimeType { get }
    var minimumTolerance: SchedulerTimeType.Stride { get }
    func schedule(options: SchedulerOptions?, _ action: @escaping () -> Void)
    func schedule(after date: SchedulerTimeType, tolerance: SchedulerTimeType.Stride, options: SchedulerOptions?, _ action: @escaping () -> Void)
    func schedule(after date: SchedulerTimeType, interval: SchedulerTimeType.Stride, tolerance: SchedulerTimeType.Stride, options: SchedulerOptions?, _ action: @escaping () -> Void) -> any Cancellable
}
extension Scheduler {
    public func schedule(_ action: @escaping () -> Void) { schedule(options: nil, action) }
    public func schedule(after date: SchedulerTimeType, _ action: @escaping () -> Void) { schedule(after: date, tolerance: minimumTolerance, options: nil, action) }
    public func schedule(after date: SchedulerTimeType, tolerance: SchedulerTimeType.Stride, _ action: @escaping () -> Void) { schedule(after: date, tolerance: tolerance, options: nil, action) }
    public func schedule(after date: SchedulerTimeType, interval: SchedulerTimeType.Stride, _ action: @escaping () -> Void) -> any Cancellable { schedule(after: date, interval: interval, tolerance: minimumTolerance, options: nil, action) }
    public func schedule(after date: SchedulerTimeType, interval: SchedulerTimeType.Stride, tolerance: SchedulerTimeType.Stride, _ action: @escaping () -> Void) -> any Cancellable { schedule(after: date, interval: interval, tolerance: tolerance, options: nil, action) }
}

/// Does everything at once: for what has to be asked for a scheduler and needs none.
public struct ImmediateScheduler: Scheduler {
    public struct SchedulerTimeType: Strideable, Sendable {
        public struct Stride: ExpressibleByFloatLiteral, Comparable, SignedNumeric, Codable, SchedulerTimeIntervalConvertible, Sendable {
            public var magnitude: Int
            public init(_ v: Int) { magnitude = v }
            public init(integerLiteral v: Int) { magnitude = v }
            public init(floatLiteral v: Double) { magnitude = Int(v) }
            public init?<T: BinaryInteger>(exactly v: T) { guard let n = Int(exactly: v) else { return nil }; magnitude = n }
            public static func < (a: Self, b: Self) -> Bool { a.magnitude < b.magnitude }
            public static func + (a: Self, b: Self) -> Self { .init(a.magnitude + b.magnitude) }
            public static func - (a: Self, b: Self) -> Self { .init(a.magnitude - b.magnitude) }
            public static func * (a: Self, b: Self) -> Self { .init(a.magnitude * b.magnitude) }
            public static func += (a: inout Self, b: Self) { a = a + b }
            public static func -= (a: inout Self, b: Self) { a = a - b }
            public static func *= (a: inout Self, b: Self) { a = a * b }
            public static func seconds(_: Int) -> Self { 0 }
            public static func seconds(_: Double) -> Self { 0 }
            public static func milliseconds(_: Int) -> Self { 0 }
            public static func microseconds(_: Int) -> Self { 0 }
            public static func nanoseconds(_: Int) -> Self { 0 }
        }
        public func distance(to other: Self) -> Stride { 0 }
        public func advanced(by n: Stride) -> Self { self }
    }
    public typealias SchedulerOptions = Never
    public static let shared = ImmediateScheduler()
    public var now: SchedulerTimeType { .init() }
    public var minimumTolerance: SchedulerTimeType.Stride { 0 }
    public func schedule(options: Never?, _ action: @escaping () -> Void) { action() }
    public func schedule(after date: SchedulerTimeType, tolerance: SchedulerTimeType.Stride, options: Never?, _ action: @escaping () -> Void) { action() }
    public func schedule(after date: SchedulerTimeType, interval: SchedulerTimeType.Stride, tolerance: SchedulerTimeType.Stride, options: Never?, _ action: @escaping () -> Void) -> any Cancellable { action(); return Subscriptions.empty }
}

/// Hears in order what comes, and says it on a scheduler.
class Waiting<Input, Failure: Error, Down: Subscriber, S: Scheduler>: Between<Input, Failure, Down> {
    final let on: S, options: S.SchedulerOptions?, lock = NSRecursiveLock()
    final var wanted = Subscribers.Demand.none
    init(_ down: Down, _ name: String, _ on: S, _ options: S.SchedulerOptions?) { (self.on, self.options) = (on, options); super.init(down, name) }
    final func locked<T>(_ body: () -> T) -> T { lock.lock(); defer { lock.unlock() }; return body() }
    /// What was asked for and comes now
    final func give(_ v: Down.Input) { guard !ended, wanted > 0 else { return }; wanted -= 1; wanted += down.receive(v) }
    override func request(_ d: Subscribers.Demand) { locked { wanted += d } }
}

extension Publishers {
    public struct ReceiveOn<Upstream: Publisher, Context: Scheduler>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, scheduler: Context, options: Context.SchedulerOptions?
        public init(upstream: Upstream, scheduler: Context, options: Context.SchedulerOptions?) { (self.upstream, self.scheduler, self.options) = (upstream, scheduler, options) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.subscribe(Late(s, "ReceiveOn", scheduler, options, nil)) }
    }
    public struct Delay<Upstream: Publisher, Context: Scheduler>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, interval: Context.SchedulerTimeType.Stride, tolerance: Context.SchedulerTimeType.Stride, scheduler: Context, options: Context.SchedulerOptions?
        public init(upstream: Upstream, interval: Context.SchedulerTimeType.Stride, tolerance: Context.SchedulerTimeType.Stride, scheduler: Context, options: Context.SchedulerOptions? = nil) { (self.upstream, self.interval, self.tolerance, self.scheduler, self.options) = (upstream, interval, tolerance, scheduler, options) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.subscribe(Late(s, "Delay", scheduler, options, (interval, tolerance))) }
    }
    /// The same, elsewhere or later
    final class Late<Down: Subscriber, S: Scheduler>: Waiting<Down.Input, Down.Failure, Down, S> {
        private let by: (S.SchedulerTimeType.Stride, S.SchedulerTimeType.Stride)?
        private var last = false
        init(_ down: Down, _ name: String, _ on: S, _ options: S.SchedulerOptions?, _ by: (S.SchedulerTimeType.Stride, S.SchedulerTimeType.Stride)?) { self.by = by; super.init(down, name, on, options) }
        private func then(_ body: @escaping () -> Void) { if let by { on.schedule(after: on.now.advanced(by: by.0), tolerance: by.1, options: options, body) } else { on.schedule(options: options, body) } }
        override func receive(_ v: Down.Input) -> Subscribers.Demand {
            guard !ended, !last else { return .none }
            then { guard !self.ended else { return }; let more = self.down.receive(v); if more > 0 { self.up?.request(more) } }
            return .none
        }
        override func receive(completion c: Subscribers.Completion<Down.Failure>) { guard !ended, !last else { return }; last = true; then { guard !self.ended else { return }; self.over(); self.down.receive(completion: c) } }
        override func request(_ d: Subscribers.Demand) { up?.request(d) }
    }
    public struct SubscribeOn<Upstream: Publisher, Context: Scheduler>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, scheduler: Context, options: Context.SchedulerOptions?
        public init(upstream: Upstream, scheduler: Context, options: Context.SchedulerOptions?) { (self.upstream, self.scheduler, self.options) = (upstream, scheduler, options) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { let own = There(s, "SubscribeOn", scheduler, options); scheduler.schedule(options: options) { [upstream] in upstream.subscribe(own) } }
    }
    final class There<Down: Subscriber, S: Scheduler>: Waiting<Down.Input, Down.Failure, Down, S> {
        override func receive(_ v: Down.Input) -> Subscribers.Demand { ended ? .none : down.receive(v) }
        override func receive(completion c: Subscribers.Completion<Down.Failure>) { guard !ended else { return }; over(); down.receive(completion: c) }
        override func request(_ d: Subscribers.Demand) { on.schedule(options: options) { self.up?.request(d) } }
        override func cancel() { guard !ended else { return }; let s = up; over(); on.schedule(options: options) { s?.cancel() } }
    }
    public struct Debounce<Upstream: Publisher, Context: Scheduler>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, dueTime: Context.SchedulerTimeType.Stride, scheduler: Context, options: Context.SchedulerOptions?
        public init(upstream: Upstream, dueTime: Context.SchedulerTimeType.Stride, scheduler: Context, options: Context.SchedulerOptions?) { (self.upstream, self.dueTime, self.scheduler, self.options) = (upstream, dueTime, scheduler, options) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.subscribe(Quiet(s, scheduler, options, dueTime)) }
    }
    /// A value goes on when nothing came after it for a while, whether it was asked for or not.
    final class Quiet<Down: Subscriber, S: Scheduler>: Waiting<Down.Input, Down.Failure, Down, S> {
        private let due: S.SchedulerTimeType.Stride
        private var turn = 0, last = false
        init(_ down: Down, _ on: S, _ options: S.SchedulerOptions?, _ due: S.SchedulerTimeType.Stride) { self.due = due; super.init(down, "Debounce", on, options) }
        override func begin() { down.receive(subscription: self); up?.request(.unlimited) }
        override func receive(_ v: Down.Input) -> Subscribers.Demand {
            let mine = locked { turn += 1; return turn }
            on.schedule(after: on.now.advanced(by: due), tolerance: on.minimumTolerance, options: options) { self.locked { if self.turn == mine, !self.last, !self.ended { _ = self.down.receive(v) } } }
            return .none
        }
        override func receive(completion c: Subscribers.Completion<Down.Failure>) { guard !last else { return }; last = true; on.schedule(options: options) { guard !self.ended else { return }; self.over(); self.down.receive(completion: c) } }
    }
    public struct Throttle<Upstream: Publisher, Context: Scheduler>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, interval: Context.SchedulerTimeType.Stride, scheduler: Context, latest: Bool
        public init(upstream: Upstream, interval: Context.SchedulerTimeType.Stride, scheduler: Context, latest: Bool) { (self.upstream, self.interval, self.scheduler, self.latest) = (upstream, interval, scheduler, latest) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.subscribe(Seldom(s, scheduler, interval, latest)) }
    }
    /// One value at most in each stretch of time: the first at once, then the first or the newest of those that came meanwhile.
    final class Seldom<Down: Subscriber, S: Scheduler>: Waiting<Down.Input, Down.Failure, Down, S> {
        private let interval: S.SchedulerTimeType.Stride, latest: Bool
        private var held: Down.Input?, last: S.SchedulerTimeType?, planned = false, end: Subscribers.Completion<Down.Failure>?
        init(_ down: Down, _ on: S, _ interval: S.SchedulerTimeType.Stride, _ latest: Bool) { (self.interval, self.latest) = (interval, latest); super.init(down, "Throttle", on, nil) }
        override func begin() { down.receive(subscription: self); up?.request(.unlimited) }
        override func receive(_ v: Down.Input) -> Subscribers.Demand {
            locked {
                guard !ended, end == nil else { return }
                if latest || held == nil { held = v }
                guard !planned else { return }
                planned = true
                let now = on.now
                if let last, last.distance(to: now) < interval { on.schedule(after: last.advanced(by: interval), tolerance: on.minimumTolerance, options: options) { self.say() } } else { on.schedule(options: options) { self.say() } }
            }
            return .none
        }
        private func say() {
            locked {
                planned = false
                last = on.now
                if let v = held { held = nil; give(v) }
                if let end, !ended { over(); down.receive(completion: end) }
            }
        }
        override func receive(completion c: Subscribers.Completion<Down.Failure>) { locked { guard !ended, end == nil else { return }; end = c; if !planned { on.schedule(options: options) { self.say() } } } }
    }
    public struct Timeout<Upstream: Publisher, Context: Scheduler>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, interval: Context.SchedulerTimeType.Stride, scheduler: Context, options: Context.SchedulerOptions?, customError: (() -> Failure)?
        public init(upstream: Upstream, interval: Context.SchedulerTimeType.Stride, scheduler: Context, options: Context.SchedulerOptions?, customError: (() -> Failure)?) { (self.upstream, self.interval, self.scheduler, self.options, self.customError) = (upstream, interval, scheduler, options, customError) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.subscribe(Patience(s, scheduler, options, interval, customError)) }
    }
    final class Patience<Down: Subscriber, S: Scheduler>: Waiting<Down.Input, Down.Failure, Down, S> {
        private let interval: S.SchedulerTimeType.Stride, wrong: (() -> Down.Failure)?
        private var turn = 0
        init(_ down: Down, _ on: S, _ options: S.SchedulerOptions?, _ interval: S.SchedulerTimeType.Stride, _ wrong: (() -> Down.Failure)?) { (self.interval, self.wrong) = (interval, wrong); super.init(down, "Timeout", on, options) }
        override func begin() { wait(); down.receive(subscription: self) }
        private func wait() {
            let mine = locked { turn += 1; return turn }
            on.schedule(after: on.now.advanced(by: interval), tolerance: on.minimumTolerance, options: options) { self.locked {
                guard self.turn == mine, !self.ended else { return }
                self.up?.cancel()
                self.over()
                self.down.receive(completion: self.wrong.map { .failure($0()) } ?? .finished)
            } }
        }
        override func receive(_ v: Down.Input) -> Subscribers.Demand {
            guard !ended else { return .none }
            wait()
            on.schedule(options: options) { guard !self.ended else { return }; let more = self.down.receive(v); if more > 0 { self.up?.request(more) } }
            return .none
        }
        override func receive(completion c: Subscribers.Completion<Down.Failure>) { locked { turn += 1 }; on.schedule(options: options) { guard !self.ended else { return }; self.over(); self.down.receive(completion: c) } }
        override func request(_ d: Subscribers.Demand) { up?.request(d) }
    }
    public struct MeasureInterval<Upstream: Publisher, Context: Scheduler>: Publisher {
        public typealias Output = Context.SchedulerTimeType.Stride
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, scheduler: Context
        public init(upstream: Upstream, scheduler: Context) { (self.upstream, self.scheduler) = (upstream, scheduler) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure {
            var last = scheduler.now
            upstream.subscribe(Steps(s, "MeasureInterval", same: { $0 }) { [scheduler] _ in let now = scheduler.now; defer { last = now }; return .give(last.distance(to: now)) })
        }
    }
    public enum TimeGroupingStrategy<Context: Scheduler> { case byTime(Context, Context.SchedulerTimeType.Stride), byTimeOrCount(Context, Context.SchedulerTimeType.Stride, Int) }
    public struct CollectByTime<Upstream: Publisher, Context: Scheduler>: Publisher {
        public typealias Output = [Upstream.Output]
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, strategy: TimeGroupingStrategy<Context>, options: Context.SchedulerOptions?
        public init(upstream: Upstream, strategy: TimeGroupingStrategy<Context>, options: Context.SchedulerOptions?) { (self.upstream, self.strategy, self.options) = (upstream, strategy, options) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure {
            switch strategy { case .byTime(let c, let t): upstream.subscribe(Batch(s, c, options, t, nil)); case .byTimeOrCount(let c, let t, let n): upstream.subscribe(Batch(s, c, options, t, n)) }
        }
    }
    final class Batch<Input, Down: Subscriber, S: Scheduler>: Waiting<Input, Down.Failure, Down, S> where Down.Input == [Input] {
        private let every: S.SchedulerTimeType.Stride, most: Int?
        private var all: [Input] = [], clock: (any Cancellable)?
        init(_ down: Down, _ on: S, _ options: S.SchedulerOptions?, _ every: S.SchedulerTimeType.Stride, _ most: Int?) { (self.every, self.most) = (every, most); super.init(down, "CollectByTime", on, options) }
        override func begin() {
            clock = on.schedule(after: on.now.advanced(by: every), interval: every, tolerance: on.minimumTolerance, options: options) { [weak self] in self?.say() }
            down.receive(subscription: self)
            up?.request(.unlimited)
        }
        private func say() { locked { guard !all.isEmpty, wanted > 0 else { return }; let full = all; all = []; give(full) } }
        override func receive(_ v: Input) -> Subscribers.Demand { locked { guard !ended else { return }; all.append(v); if all.count == most { say() } }; return .none }
        override func receive(completion c: Subscribers.Completion<Down.Failure>) { locked { guard !ended else { return }; clock?.cancel(); clock = nil; if case .finished = c { say() }; over(); down.receive(completion: c) } }
        override func cancel() { clock?.cancel(); clock = nil; super.cancel() }
    }
    public enum PrefetchStrategy: Hashable, Sendable { case keepFull, byRequest }
    public enum BufferingStrategy<Failure: Error> { case dropNewest, dropOldest, customError(() -> Failure) }
    public struct Buffer<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let upstream: Upstream, size: Int, prefetch: PrefetchStrategy, whenFull: BufferingStrategy<Failure>
        public init(upstream: Upstream, size: Int, prefetch: PrefetchStrategy, whenFull: BufferingStrategy<Failure>) { (self.upstream, self.size, self.prefetch, self.whenFull) = (upstream, size, prefetch, whenFull) }
        public func receive<S: Subscriber>(subscriber s: S) where S.Input == Output, S.Failure == Failure { upstream.subscribe(Stock(s, size, prefetch, whenFull)) }
    }
    final class Stock<Down: Subscriber>: Between<Down.Input, Down.Failure, Down> {
        private let size: Int, prefetch: PrefetchStrategy, full: BufferingStrategy<Down.Failure>, lock = NSRecursiveLock()
        private var all: [Down.Input] = [], wanted = Subscribers.Demand.none, end: Subscribers.Completion<Down.Failure>?, busy = false
        init(_ down: Down, _ n: Int, _ p: PrefetchStrategy, _ f: BufferingStrategy<Down.Failure>) { (size, prefetch, full) = (n, p, f); super.init(down, "Buffer") }
        override func begin() { up?.request(prefetch == .keepFull ? .max(size) : .unlimited); down.receive(subscription: self) }
        override func receive(_ v: Down.Input) -> Subscribers.Demand {
            lock.lock()
            defer { lock.unlock() }
            guard !ended, end == nil else { return .none }
            if all.count >= size {
                switch full {
                case .dropNewest: return .none
                case .dropOldest: all.removeFirst()
                case .customError(let e):
                    // What is there already is still given.
                    end = .failure(e())
                    lets()
                    return drain()
                }
            }
            all.append(v)
            return drain()
        }
        /// Gives what is wanted, and says how much room that made.
        private func drain() -> Subscribers.Demand {
            guard !busy else { return .none }
            busy = true
            defer { busy = false }
            var n = 0
            while !ended, wanted > 0, !all.isEmpty { wanted -= 1; wanted += down.receive(all.removeFirst()); n += 1 }
            // A failure comes behind what was asked for, whatever else there is.
            var fails = false
            if n > 0, case .failure? = end { fails = true }
            if !ended, all.isEmpty || fails, let end { all = []; over(); down.receive(completion: end) }
            return prefetch == .keepFull ? .max(n) : .none
        }
        override func receive(completion c: Subscribers.Completion<Down.Failure>) { lock.lock(); defer { lock.unlock() }; guard !ended, end == nil else { return }; end = c; _ = drain() }
        override func request(_ d: Subscribers.Demand) { lock.lock(); defer { lock.unlock() }; wanted += d; let more = drain(); if more > 0 { up?.request(more) } }
        override func cancel() { all = []; super.cancel() }
    }
}
extension Publisher {
    public func receive<S: Scheduler>(on s: S, options: S.SchedulerOptions? = nil) -> Publishers.ReceiveOn<Self, S> { .init(upstream: self, scheduler: s, options: options) }
    public func subscribe<S: Scheduler>(on s: S, options: S.SchedulerOptions? = nil) -> Publishers.SubscribeOn<Self, S> { .init(upstream: self, scheduler: s, options: options) }
    public func delay<S: Scheduler>(for interval: S.SchedulerTimeType.Stride, tolerance: S.SchedulerTimeType.Stride? = nil, scheduler: S, options: S.SchedulerOptions? = nil) -> Publishers.Delay<Self, S> { .init(upstream: self, interval: interval, tolerance: tolerance ?? scheduler.minimumTolerance, scheduler: scheduler, options: options) }
    public func debounce<S: Scheduler>(for due: S.SchedulerTimeType.Stride, scheduler: S, options: S.SchedulerOptions? = nil) -> Publishers.Debounce<Self, S> { .init(upstream: self, dueTime: due, scheduler: scheduler, options: options) }
    public func throttle<S: Scheduler>(for interval: S.SchedulerTimeType.Stride, scheduler: S, latest: Bool) -> Publishers.Throttle<Self, S> { .init(upstream: self, interval: interval, scheduler: scheduler, latest: latest) }
    public func timeout<S: Scheduler>(_ interval: S.SchedulerTimeType.Stride, scheduler: S, options: S.SchedulerOptions? = nil, customError: (() -> Failure)? = nil) -> Publishers.Timeout<Self, S> { .init(upstream: self, interval: interval, scheduler: scheduler, options: options, customError: customError) }
    public func measureInterval<S: Scheduler>(using s: S, options: S.SchedulerOptions? = nil) -> Publishers.MeasureInterval<Self, S> { .init(upstream: self, scheduler: s) }
    public func collect<S: Scheduler>(_ strategy: Publishers.TimeGroupingStrategy<S>, options: S.SchedulerOptions? = nil) -> Publishers.CollectByTime<Self, S> { .init(upstream: self, strategy: strategy, options: options) }
    public func buffer(size: Int, prefetch: Publishers.PrefetchStrategy, whenFull: Publishers.BufferingStrategy<Failure>) -> Publishers.Buffer<Self> { .init(upstream: self, size: size, prefetch: prefetch, whenFull: whenFull) }
}

// ---- queues and loops ----

extension DispatchQueue: Scheduler {
    public struct SchedulerTimeType: Strideable, Codable, Hashable, Sendable {
        public var dispatchTime: DispatchTime
        public init(_ t: DispatchTime) { dispatchTime = t }
        public init(from d: any Decoder) throws { dispatchTime = DispatchTime(uptimeNanoseconds: try d.singleValueContainer().decode(UInt64.self)) }
        public func encode(to e: any Encoder) throws { var c = e.singleValueContainer(); try c.encode(dispatchTime.uptimeNanoseconds) }
        public func distance(to o: Self) -> Stride { Stride(.nanoseconds(Int(Int64(bitPattern: o.dispatchTime.uptimeNanoseconds &- dispatchTime.uptimeNanoseconds)))) }
        public func advanced(by n: Stride) -> Self { .init(dispatchTime + n.timeInterval) }
        public func hash(into h: inout Hasher) { h.combine(dispatchTime.rawValue) }
        public struct Stride: SchedulerTimeIntervalConvertible, Comparable, SignedNumeric, ExpressibleByFloatLiteral, Hashable, Codable, Sendable {
            private var _nanoseconds: Int
            public var magnitude: Int { get { _nanoseconds } set { _nanoseconds = newValue } }
            public var timeInterval: DispatchTimeInterval { .nanoseconds(magnitude) }
            init(ns: Int) { _nanoseconds = ns }
            public init(_ t: DispatchTimeInterval) {
                switch t { case .seconds(let n): _nanoseconds = n * 1_000_000_000; case .milliseconds(let n): _nanoseconds = n * 1_000_000; case .microseconds(let n): _nanoseconds = n * 1000; case .nanoseconds(let n): _nanoseconds = n; default: _nanoseconds = .max }
            }
            public init(floatLiteral v: Double) { self = .seconds(v) }
            public init(integerLiteral v: Int) { self = .seconds(v) }
            public init?<T: BinaryInteger>(exactly v: T) { guard let n = Int(exactly: v) else { return nil }; self = .seconds(n) }
            public static func < (a: Self, b: Self) -> Bool { a.magnitude < b.magnitude }
            public static func + (a: Self, b: Self) -> Self { .init(ns: a.magnitude + b.magnitude) }
            public static func - (a: Self, b: Self) -> Self { .init(ns: a.magnitude - b.magnitude) }
            public static func * (a: Self, b: Self) -> Self { .init(ns: a.magnitude * b.magnitude) }
            public static func += (a: inout Self, b: Self) { a = a + b }
            public static func -= (a: inout Self, b: Self) { a = a - b }
            public static func *= (a: inout Self, b: Self) { a = a * b }
            public static func seconds(_ s: Double) -> Self { .init(ns: Int(s * 1e9)) }
            public static func seconds(_ s: Int) -> Self { .init(ns: s * 1_000_000_000) }
            public static func milliseconds(_ n: Int) -> Self { .init(ns: n * 1_000_000) }
            public static func microseconds(_ n: Int) -> Self { .init(ns: n * 1000) }
            public static func nanoseconds(_ n: Int) -> Self { .init(ns: n) }
        }
    }
    public struct SchedulerOptions {
        public var qos: DispatchQoS, flags: DispatchWorkItemFlags, group: DispatchGroup?
        public init(qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], group: DispatchGroup? = nil) { (self.qos, self.flags, self.group) = (qos, flags, group) }
    }
    public var now: SchedulerTimeType { .init(.now()) }
    public var minimumTolerance: SchedulerTimeType.Stride { .init(ns: 0) }
    public func schedule(options: SchedulerOptions?, _ action: @escaping () -> Void) { nonisolated(unsafe) let action = action; async(group: options?.group, qos: options?.qos ?? .unspecified, flags: options?.flags ?? []) { action() } }
    public func schedule(after date: SchedulerTimeType, tolerance: SchedulerTimeType.Stride, options: SchedulerOptions?, _ action: @escaping () -> Void) { nonisolated(unsafe) let action = action; asyncAfter(deadline: date.dispatchTime, qos: options?.qos ?? .unspecified, flags: options?.flags ?? []) { action() } }
    public func schedule(after date: SchedulerTimeType, interval: SchedulerTimeType.Stride, tolerance: SchedulerTimeType.Stride, options: SchedulerOptions?, _ action: @escaping () -> Void) -> any Cancellable {
        nonisolated(unsafe) let action = action
        let clock = DispatchSource.makeTimerSource(queue: self)
        clock.schedule(deadline: date.dispatchTime, repeating: interval.timeInterval, leeway: tolerance.timeInterval)
        clock.setEventHandler { action() }
        clock.resume()
        return AnyCancellable { clock.cancel() }
    }
}
/// A moment by the clock on the wall, for loops and for queues of operations
public struct _DateTime: Strideable, Codable, Hashable, Sendable {
    public var date: Date
    public init(_ d: Date) { date = d }
    public func distance(to o: Self) -> Stride { .init(floatLiteral: o.date.timeIntervalSince(date)) }
    public func advanced(by n: Stride) -> Self { .init(date + n.timeInterval) }
    public struct Stride: SchedulerTimeIntervalConvertible, Comparable, SignedNumeric, ExpressibleByFloatLiteral, Codable, Sendable {
        public var magnitude: TimeInterval
        public var timeInterval: TimeInterval { magnitude }
        public init(_ t: TimeInterval) { magnitude = t }
        public init(floatLiteral v: TimeInterval) { magnitude = v }
        public init(integerLiteral v: TimeInterval) { magnitude = v }
        public init?<T: BinaryInteger>(exactly v: T) { guard let n = Double(exactly: v) else { return nil }; magnitude = n }
        public static func < (a: Self, b: Self) -> Bool { a.magnitude < b.magnitude }
        public static func + (a: Self, b: Self) -> Self { .init(a.magnitude + b.magnitude) }
        public static func - (a: Self, b: Self) -> Self { .init(a.magnitude - b.magnitude) }
        public static func * (a: Self, b: Self) -> Self { .init(a.magnitude * b.magnitude) }
        public static func += (a: inout Self, b: Self) { a = a + b }
        public static func -= (a: inout Self, b: Self) { a = a - b }
        public static func *= (a: inout Self, b: Self) { a = a * b }
        public static func seconds(_ s: Int) -> Self { .init(Double(s)) }
        public static func seconds(_ s: Double) -> Self { .init(s) }
        public static func milliseconds(_ n: Int) -> Self { .init(Double(n) / 1e3) }
        public static func microseconds(_ n: Int) -> Self { .init(Double(n) / 1e6) }
        public static func nanoseconds(_ n: Int) -> Self { .init(Double(n) / 1e9) }
    }
}
extension RunLoop: Scheduler {
    public typealias SchedulerTimeType = _DateTime
    public struct SchedulerOptions {}
    public var now: SchedulerTimeType { .init(Date()) }
    public var minimumTolerance: SchedulerTimeType.Stride { 0 }
    public func schedule(options: SchedulerOptions?, _ action: @escaping () -> Void) { nonisolated(unsafe) let action = action; perform { action() } }
    public func schedule(after date: SchedulerTimeType, tolerance: SchedulerTimeType.Stride, options: SchedulerOptions?, _ action: @escaping () -> Void) { _ = clock(date, 0, tolerance, action) }
    public func schedule(after date: SchedulerTimeType, interval: SchedulerTimeType.Stride, tolerance: SchedulerTimeType.Stride, options: SchedulerOptions?, _ action: @escaping () -> Void) -> any Cancellable { let t = clock(date, interval.magnitude, tolerance, action); return AnyCancellable { t.invalidate() } }
    private func clock(_ date: SchedulerTimeType, _ every: TimeInterval, _ tolerance: SchedulerTimeType.Stride, _ action: @escaping () -> Void) -> Timer {
        nonisolated(unsafe) let action = action
        let t = Timer(fire: date.date, interval: every, repeats: every > 0) { _ in action() }
        t.tolerance = tolerance.magnitude
        add(t, forMode: .default)
        return t
    }
}
extension OperationQueue: Scheduler {
    public typealias SchedulerTimeType = _DateTime
    public struct SchedulerOptions {}
    public var now: SchedulerTimeType { .init(Date()) }
    public var minimumTolerance: SchedulerTimeType.Stride { 0 }
    public func schedule(options: SchedulerOptions?, _ action: @escaping () -> Void) { nonisolated(unsafe) let action = action; addOperation { action() } }
    public func schedule(after date: SchedulerTimeType, tolerance: SchedulerTimeType.Stride, options: SchedulerOptions?, _ action: @escaping () -> Void) { nonisolated(unsafe) let action = action; DispatchQueue.global().schedule(after: .init(.now() + date.date.timeIntervalSinceNow)) { self.addOperation { action() } } }
    public func schedule(after date: SchedulerTimeType, interval: SchedulerTimeType.Stride, tolerance: SchedulerTimeType.Stride, options: SchedulerOptions?, _ action: @escaping () -> Void) -> any Cancellable {
        nonisolated(unsafe) let action = action
        return DispatchQueue.global().schedule(after: .init(.now() + date.date.timeIntervalSinceNow), interval: .seconds(interval.magnitude)) { self.addOperation { action() } }
    }
}
