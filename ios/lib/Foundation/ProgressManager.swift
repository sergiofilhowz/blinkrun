// How far something has come, as iOS 27 has it: managers that give parts of their work to others, and properties of an app's own that are summed up over all of them.

/// What managers know of each other: what is done of a whole, and which parts others do. One lock is for all of them, as a change goes up to who has given the part.
private final class Work: @unchecked Sendable {
    static let lock = NSRecursiveLock()
    /// A part of it that is somebody else's: a manager's or a `Progress`'s
    struct Part { let count: Int, work: Work?, old: Progress? }
    var total: Int?, done = 0, parts: [Part] = [], own: [ObjectIdentifier: any Sendable] = [:]
    /// What is left of managers that are gone
    var left: [ObjectIdentifier: any Sendable] = [:]
    /// Of each that it is a part of
    var above: [Above] = []
    struct Above { weak var work: Work? }
    let heard = ObservationRegistrar()
    /// A `Progress` that it is a part of
    var told: [(Double, Bool) -> Void] = []
    var gone = false
    init(_ total: Int?) { self.total = total }

    var fraction: Double {
        if gone { return 1 }
        guard let total, total > 0 else { return 0 }
        return parts.reduce(Double(done)) { $0 + Double($1.count) * ($1.work?.fraction ?? $1.old?.fractionCompleted ?? 0) } / Double(total)
    }
    var isFinished: Bool { gone || total.map { $0 > 0 && done >= $0 } ?? false }
    /// Who reads anything of it hears of the next change to it or to what is below it.
    func read<T>(_ f: () -> T) -> T { heard._observed(0); return Work.lock.withLock(f) }
    private var all: [Work] { [self] + above.compactMap(\.work).flatMap(\.all) }
    func change(_ f: () -> Void) {
        for w in all { w.heard._changing(0) }
        Work.lock.withLock { f(); settle() }
    }
    /// A part that is done counts as done in the whole.
    func settle() {
        for p in parts where p.work?.isFinished ?? p.old?.isFinished ?? false { done += p.count }
        parts.removeAll { $0.work?.isFinished ?? $0.old?.isFinished ?? false }
        for f in told { f(fraction, isFinished) }
        for w in above { w.work?.settle() }
    }
    /// Whether it is that work, or a part of it is
    func has(_ w: Work) -> Bool { self === w || parts.contains { $0.work?.has(w) ?? false } }
    func give(_ n: Int, _ w: Work) { change { parts.append(Part(count: n, work: w, old: nil)); w.above.append(Above(work: self)); summed.append(w) } }
    /// Whose properties are summed up with its own, also when they are done
    var summed: [Work] = []
    func sum<P: ProgressManager.Property>(_ p: P.Type) -> P.Summary {
        var out = P.defaultSummary
        if let v = own[ObjectIdentifier(p)] as? P.Value { P.reduce(into: &out, value: v) }
        if let v = left[ObjectIdentifier(p)] as? P.Summary { out = P.merge(out, v) }
        return summed.reduce(out) { P.merge($0, $1.sum(p)) }
    }
    /// Its manager is gone: what it was to do counts as done, and each property says what stays of it.
    func end() {
        guard !gone else { return }
        change {
            gone = true
            for a in above {
                guard let w = a.work else { continue }
                for u in used { u(w, self) }
                w.summed.removeAll { $0 === self }
                w.used += used
            }
        }
    }
    /// What keeps a property's sum in the one above, for each that was set here or below
    var used: [(Work, Work) -> Void] = []
    func use<P: ProgressManager.Property>(_ p: P.Type) {
        if own[ObjectIdentifier(p)] == nil { used.append { up, me in up.left[ObjectIdentifier(p)] = P.finalSummary(up.left[ObjectIdentifier(p)] as? P.Summary ?? P.defaultSummary, me.sum(p)) } }
    }
}

@dynamicMemberLookup public final class ProgressManager: Observable, Hashable, Sendable, CustomStringConvertible, CustomDebugStringConvertible {
    /// A thing that is said of work besides how much of it is done, and how what several say of it goes together
    public protocol Property: SendableMetatype {
        associatedtype Value: Sendable, Equatable
        associatedtype Summary: Sendable, Equatable
        static var key: String { get }
        static var defaultValue: Value { get }
        static var defaultSummary: Summary { get }
        static func reduce(into summary: inout Summary, value: Value)
        static func merge(_ a: Summary, _ b: Summary) -> Summary
        static func finalSummary(_ parent: Summary, _ own: Summary) -> Summary
    }
    /// Counts add up; of the time that is left the longest tells; how fast each goes is listed.
    public enum Properties: Sendable {
        @frozen public enum TotalFileCount: Property { public static var key: String { "Foundation.ProgressManager.Properties.TotalFileCount" } }
        @frozen public enum CompletedFileCount: Property { public static var key: String { "Foundation.ProgressManager.Properties.CompletedFileCount" } }
        @frozen public enum TotalByteCount: Property { public static var key: String { "Foundation.ProgressManager.Properties.TotalByteCount" } }
        @frozen public enum CompletedByteCount: Property { public static var key: String { "Foundation.ProgressManager.Properties.CompletedByteCount" } }
        @frozen public enum Throughput: Property {
            public static var key: String { "Foundation.ProgressManager.Properties.Throughput" }
            public static var defaultValue: UInt64 { 0 }
            public static var defaultSummary: [UInt64] { [] }
            public static func reduce(into s: inout [UInt64], value: UInt64) { s.append(value) }
            public static func merge(_ a: [UInt64], _ b: [UInt64]) -> [UInt64] { a + b }
            public static func finalSummary(_ parent: [UInt64], _ own: [UInt64]) -> [UInt64] { parent + own }
        }
        @frozen public enum EstimatedTimeRemaining: Property {
            public static var key: String { "Foundation.ProgressManager.Properties.EstimatedTimeRemaining" }
            public static var defaultValue: Duration { .zero }
            public static var defaultSummary: Duration { .zero }
            public static func reduce(into s: inout Duration, value: Duration) { s = max(s, value) }
            public static func merge(_ a: Duration, _ b: Duration) -> Duration { max(a, b) }
            public static func finalSummary(_ parent: Duration, _ own: Duration) -> Duration { parent }
        }
        public var totalFileCount: TotalFileCount.Type { TotalFileCount.self }
        public var completedFileCount: CompletedFileCount.Type { CompletedFileCount.self }
        public var totalByteCount: TotalByteCount.Type { TotalByteCount.self }
        public var completedByteCount: CompletedByteCount.Type { CompletedByteCount.self }
        public var throughput: Throughput.Type { Throughput.self }
        public var estimatedTimeRemaining: EstimatedTimeRemaining.Type { EstimatedTimeRemaining.self }
    }

    fileprivate let work: Work
    public convenience init(totalCount n: Int?) { self.init(Work(n)) }
    fileprivate init(_ w: Work) { work = w }
    deinit { work.end() }

    public var totalCount: Int? { work.read { work.total } }
    public var completedCount: Int { work.read { work.done } }
    public var fractionCompleted: Double { work.read { work.fraction } }
    public var isIndeterminate: Bool { work.read { work.total == nil } }
    public var isFinished: Bool { work.read { work.isFinished } }
    public var reporter: ProgressReporter { ProgressReporter(self) }

    public func complete(count n: Int) { work.change { work.done += n } }
    public func setCounts(_ f: (inout Int, inout Int?) -> Void) { work.change { f(&work.done, &work.total) } }
    public func subprogress(assigningCount n: Int) -> Subprogress { Subprogress(Ticket(work, n)) }
    public func assign(count n: Int, to r: ProgressReporter) {
        precondition(!Work.lock.withLock { r.manager.work.has(work) }, "Cannot assign ProgressReporter to ProgressManager because of cyclic reference.")
        work.give(n, r.manager.work)
    }
    public func assign(count n: Int, to p: Progress) {
        work.change { work.parts.append(Work.Part(count: n, work: nil, old: p)) }
        let before = p.whenChanged
        p.whenChanged = { [weak work] p in before?(p); work?.change {} }
    }

    public subscript<P: Property>(dynamicMember k: KeyPath<Properties, P.Type>) -> P.Value {
        get { work.read { work.own[ObjectIdentifier(P.self)] as? P.Value ?? P.defaultValue } }
        set { work.change { work.use(P.self); work.own[ObjectIdentifier(P.self)] = newValue } }
    }
    /// What it and all that do a part of it say together
    public func summary<P: Property>(of k: KeyPath<Properties, P.Type>) -> P.Summary { work.read { work.sum(P.self) } }

    public static func == (a: ProgressManager, b: ProgressManager) -> Bool { a === b }
    public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
    public var description: String { "Class Name: ProgressManager\nObject Identifier: \(ObjectIdentifier(self))\ntotalCount: \(totalCount.map(String.init) ?? "nil")\ncompletedCount: \(completedCount)\nfractionCompleted: \(fractionCompleted)\nisIndeterminate: \(isIndeterminate)\nisFinished: \(isFinished)" }
    public var debugDescription: String { description }
}
extension ProgressManager.Property where Value == Int, Summary == Int {
    public static var defaultValue: Int { 0 }
    public static var defaultSummary: Int { 0 }
    public static func reduce(into s: inout Int, value: Int) { s += value }
    public static func merge(_ a: Int, _ b: Int) -> Int { a + b }
    public static func finalSummary(_ parent: Int, _ own: Int) -> Int { parent + own }
}
extension ProgressManager.Property where Value == UInt64, Summary == UInt64 {
    public static var defaultValue: UInt64 { 0 }
    public static var defaultSummary: UInt64 { 0 }
    public static func reduce(into s: inout UInt64, value: UInt64) { s += value }
    public static func merge(_ a: UInt64, _ b: UInt64) -> UInt64 { a + b }
    public static func finalSummary(_ parent: UInt64, _ own: UInt64) -> UInt64 { parent + own }
}

/// A part of some work, for who does it: what nobody starts counts as done when it is dropped.
private final class Ticket: @unchecked Sendable {
    let of: Work, count: Int
    var used = false
    init(_ w: Work, _ n: Int) { (of, count) = (w, n) }
    deinit { if !used { of.change { of.done += count } } }
}
public struct Subprogress: ~Copyable, Sendable {
    private let ticket: Ticket
    fileprivate init(_ t: Ticket) { ticket = t }
    public consuming func start(totalCount n: Int?) -> ProgressManager {
        let m = ProgressManager(totalCount: n)
        ticket.used = true
        ticket.of.give(ticket.count, m.work)
        return m
    }
}

/// What a manager says, for who may only read it
@dynamicMemberLookup public final class ProgressReporter: Observable, Hashable, Sendable, CustomStringConvertible, CustomDebugStringConvertible {
    fileprivate let manager: ProgressManager
    fileprivate init(_ m: ProgressManager) { manager = m }
    public var totalCount: Int? { manager.totalCount }
    public var completedCount: Int { manager.completedCount }
    public var fractionCompleted: Double { manager.fractionCompleted }
    public var isIndeterminate: Bool { manager.isIndeterminate }
    public var isFinished: Bool { manager.isFinished }
    public subscript<P: ProgressManager.Property>(dynamicMember k: KeyPath<ProgressManager.Properties, P.Type>) -> P.Value { manager[dynamicMember: k] }
    public func summary<P: ProgressManager.Property>(of k: KeyPath<ProgressManager.Properties, P.Type>) -> P.Summary { manager.summary(of: k) }
    public static func == (a: ProgressReporter, b: ProgressReporter) -> Bool { a.manager === b.manager }
    public func hash(into h: inout Hasher) { h.combine(manager) }
    public var description: String { manager.description }
    public var debugDescription: String { description }
}

extension Progress {
    /// A part of it that a manager does
    public func subprogress(assigningCount n: Int) -> Subprogress {
        let p = Progress(parent: nil), w = Work(1)
        p.totalUnitCount = 1_000_000
        addChild(p, withPendingUnitCount: Int64(n))
        p.whenChanged = { _ in withExtendedLifetime(w) {} }
        w.told.append { [weak p] f, done in guard let p else { return }; let n = done ? 1_000_000 : min(999_999, Int64(f * 1_000_000)); if p.completedUnitCount != n { p.completedUnitCount = n } }
        return Subprogress(Ticket(w, 1))
    }
}
