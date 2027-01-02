// Run loops and timers. A loop belongs to a thread, and turns when that thread asks for it: it does what is asked of it, rings the timers
// whose time has come and, on the main thread, runs what the main queue has; then it waits for more.

open class RunLoop: NSObject, @unchecked Sendable {
    @_foreign("NSRunLoopMode") public struct Mode: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(_ s: String) { rawValue = s }
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let `default` = Mode("kCFRunLoopDefaultMode"), common = Mode("kCFRunLoopCommonModes"), tracking = Mode("UITrackingRunLoopMode")
    }
    private static let one = RunLoop(isMain: true)
    private static var others: [(thread: Thread, loop: RunLoop)] = []
    open class var main: RunLoop { one }
    @available(*, noasync, message: "currentRunLoop cannot be used from async contexts.") open class var current: RunLoop {
        Thread.isMainThread ? one : of(Thread.current)
    }
    static func of(_ t: Thread) -> RunLoop {
        if t.isMainThread { return one }
        if let there = others.first(where: { $0.thread === t }) { return there.loop }
        let made = RunLoop(isMain: false)
        others.append((t, made))
        return made
    }
    static func forget(_ t: Thread) { others.removeAll { $0.thread === t } }

    private let isMain: Bool
    /// The stack that waits for something to do here, or 0
    private var rests = 0
    private var timers: [(timer: Timer, modes: Set<Mode>)] = []
    private var blocks: [(modes: Set<Mode>, body: () -> Void)] = []
    private var ports: [(port: Port, modes: Set<Mode>)] = []
    var observers: [CFRunLoopObserver] = []
    fileprivate var sources: [(source: CFRunLoopSource, modes: Set<Mode>)] = []
    private var common: Set<Mode> = [.default, .tracking]
    private var stopped = false, justServed = false
    public private(set) var currentMode: Mode?
    /// How many times it turns inside itself
    public private(set) var _depth = 0
    private init(isMain: Bool) { self.isMain = isMain }

    private func covers(_ modes: Set<Mode>, _ mode: Mode) -> Bool { modes.contains(mode) || modes.contains(.common) && common.contains(mode) }
    func wake() { if rests != 0 { _wake(rests) } }
    /// Who turned it was left half way, for good: it is as it was before.
    public func _leave(to mode: Mode?) { currentMode = mode }

    // MARK: What it does

    open func add(_ timer: Timer, forMode mode: Mode) {
        guard timer.isValid else { return }
        if let i = timers.firstIndex(where: { $0.timer === timer }) { timers[i].modes.insert(mode) } else { timers.append((timer, [mode])); timer.loops.append(Weak(self)) }
        wake()
    }
    func remove(_ timer: Timer) { timers.removeAll { $0.timer === timer } }
    func remove(_ timer: Timer, _ mode: Mode) { if let i = timers.firstIndex(where: { $0.timer === timer }) { timers[i].modes.remove(mode); if timers[i].modes.isEmpty { timers.remove(at: i) } } }
    var isResting: Bool { rests != 0 }
    var allModes: [Mode] { timers.reduce(common) { $0.union($1.modes) }.union(sources.flatMap(\.modes)).union(observers.flatMap(\.modes)).subtracting([.common]).sorted { $0.rawValue < $1.rawValue } }
    func nextDate(_ mode: Mode) -> Date? { nextTime(mode).map { Date(timeIntervalSinceNow: (Double($0) - Double(_now(0))) / 1e9) } }
    func has(_ timer: Timer, _ mode: Mode) -> Bool { timers.contains { $0.timer === timer && $0.modes.contains(mode) } }
    open func add(_ port: Port, forMode mode: Mode) { ports.append((port, [mode])); wake() }
    open func remove(_ port: Port, forMode mode: Mode) { ports.removeAll { $0.port === port && $0.modes.contains(mode) } }
    public func perform(_ block: @escaping @Sendable () -> Void) { perform(inModes: [.default], block: block) }
    public func perform(inModes modes: [Mode], block: @escaping @Sendable () -> Void) { blocks.append((Set(modes), block)); wake() }
    func ask(_ modes: Set<Mode>, _ body: @escaping () -> Void) { blocks.append((modes, body)) }
    func addCommon(_ mode: Mode) { common.insert(mode) }

    // MARK: Turning

    @available(*, noasync, message: "run cannot be used from async contexts.") public func run() { while run(mode: .default, before: .distantFuture) {} }
    @available(*, noasync, message: "run(until:) cannot be used from async contexts.") public func run(until limit: Date) { repeat { guard run(mode: .default, before: limit) else { if isMain { continue }; return } } while limit.timeIntervalSinceNow > 0 }
    @available(*, noasync, message: "run(_:before:) cannot be used from async contexts.") @discardableResult open func run(mode: Mode, before limit: Date) -> Bool {
        if hasNothing(mode) { return false }
        _ = turn(mode, _uptime(after: limit.timeIntervalSinceNow), oneSource: true)
        return true
    }
    @available(*, noasync, message: "acceptInput(for:before:) cannot be used from async contexts.") open func acceptInput(forMode mode: Mode, before limit: Date) { run(mode: mode, before: limit) }
    open func limitDate(forMode mode: Mode) -> Date? {
        ring(mode)
        if let next = nextTime(mode) { return Date(timeIntervalSinceNow: next == .max ? 1e9 : (Double(next) - Double(_now(0))) / 1e9) }
        return hasNothing(mode) ? nil : .distantFuture
    }
    /// The main queue is served in the common modes alone: an app's main loop has nothing to do in a mode of somebody's own either.
    private func servesMain(_ mode: Mode) -> Bool { isMain && (common.contains(mode) || mode == .common) }
    private func hasNothing(_ mode: Mode) -> Bool { !servesMain(mode) && !timers.contains { covers($0.modes, mode) } && !blocks.contains { covers($0.modes, mode) } && !ports.contains { covers($0.modes, mode) } && !sources.contains { covers($0.modes, mode) } }

    enum End { case finished, stopped, timedOut, handled }
    /// As Apple's loop: observers, blocks, the main queue, timers, and a rest when there was nothing.
    @_mayTurn func turn(_ mode: Mode, _ until: UInt64, oneSource: Bool) -> End {
        if hasNothing(mode) { return .finished }
        let before = currentMode, main = servesMain(mode)
        currentMode = mode
        _depth += 1
        defer { currentMode = before; _depth -= 1 }
        tell(.entry, mode)
        defer { tell(.exit, mode) }
        justServed = false
        let lent = _Lent.count
        while true {
            _Lent.keepFirst(lent)
            tell(.beforeTimers, mode)
            tell(.beforeSources, mode)
            var served = false
            doBlocks(mode)
            if serveSources(mode) { served = true; doBlocks(mode) }
            let late = _now(0) >= until
            if main, !justServed, _Main.serve() { served = true } else {
                // Each other stack that can go on does so before this one is said to have nothing to do.
                if late || served { _yieldStack() } else {
                    tell(.beforeWaiting, mode)
                    rest(mode, until)
                    tell(.afterWaiting, mode)
                }
                if !ring(mode), main, _Main.serve() { served = true }
            }
            justServed = served
            doBlocks(mode)
            if served && oneSource { return .handled }
            if stopped { stopped = false; return .stopped }
            if _now(0) >= until { return .timedOut }
            if hasNothing(mode) { return .finished }
        }
    }
    private func rest(_ mode: Mode, _ until: UInt64) {
        while true {
            if stopped || (servesMain(mode) && _Main.hasWork) || sources.contains(where: { $0.source.isSignaled && covers($0.modes, mode) }) || blocks.contains(where: { covers($0.modes, mode) }) { return }
            let time = min(until, nextTime(mode) ?? .max)
            if _now(0) >= time { return }
            let me = _currentStack(), lent = rests
            rests = me
            if isMain { _Main.rests = me }
            _wakeAt(me, time == .max ? 0 : time)
            _park()
            rests = lent
            if isMain { _Main.rests = 0 }
            _wakeAt(me, 0)
        }
    }
    /// For a stack that waits by itself, in the default mode: who gives this loop something to do wakes that stack, which serves it then.
    func lend(to stack: Int) { (rests, currentMode) = (stack, .default) }
    /// Does what there is to do. When there may be more, if that is known
    func serve() -> (did: Bool, next: UInt64?) {
        let had = blocks.contains { covers($0.modes, .default) }
        doBlocks(.default)
        let served = serveSources(.default), rang = ring(.default)
        return (had || served || rang, nextTime(.default))
    }
    private func doBlocks(_ mode: Mode) {
        if blocks.isEmpty { return }
        let now = blocks.filter { covers($0.modes, mode) }
        blocks.removeAll { covers($0.modes, mode) }
        for one in now { one.body() }
    }
    /// What has been signaled, in its order
    private func serveSources(_ mode: Mode) -> Bool {
        let now = sources.filter { $0.source.isSignaled && covers($0.modes, mode) }.map(\.source).sorted { $0.order < $1.order }
        for one in now where one.isSignaled && one.isValid { one.isSignaled = false; one.context.perform?(one.context.info) }
        return !now.isEmpty
    }
    fileprivate func add(_ source: CFRunLoopSource, _ mode: Mode) {
        if let i = sources.firstIndex(where: { $0.source === source }) { if !sources[i].modes.insert(mode).inserted { return } } else { sources.append((source, [mode])) }
        source.context.schedule?(source.context.info, core, CFRunLoopMode(mode.rawValue as CFString))
    }
    fileprivate func remove(_ source: CFRunLoopSource, _ mode: Mode?) {
        guard let i = sources.firstIndex(where: { $0.source === source }) else { return }
        let gone = mode.map { sources[i].modes.contains($0) ? [$0] : [] } ?? sources[i].modes
        sources[i].modes.subtract(gone)
        if sources[i].modes.isEmpty { sources.remove(at: i) }
        for one in gone { source.context.cancel?(source.context.info, core, CFRunLoopMode(one.rawValue as CFString)) }
    }
    private func nextTime(_ mode: Mode) -> UInt64? { timers.lazy.filter { self.covers($0.modes, mode) }.map(\.timer.due).min() }
    @discardableResult private func ring(_ mode: Mode) -> Bool {
        let now = _now(0)
        let due = timers.filter { covers($0.modes, mode) && $0.timer.due <= now }.map(\.timer).sorted { ($0.due, $0.given?.order ?? 0) < ($1.due, $1.given?.order ?? 0) }
        for t in due where t.isValid && t.due <= now { t.ring() }
        return !due.isEmpty
    }
    private func tell(_ what: CFRunLoopActivity, _ mode: Mode) {
        if observers.isEmpty { return }
        for o in observers.sorted(by: { $0.order < $1.order }) where o.isValid && !o.activities.isDisjoint(with: what) && covers(o.modes, mode) {
            if !o.repeats { o.isValid = false; observers.removeAll { $0 === o } }
            o.told(o, what)
        }
    }
    func stop() { stopped = true; wake() }
    open func getCFRunLoop() -> CFRunLoop { CFRunLoop.of(self) }
    fileprivate lazy var core = CFRunLoop(self)
}
struct Weak<T: AnyObject> { weak var object: T?; init(_ o: T) { object = o } }

open class Timer: NSObject, @unchecked Sendable {
    private var told: ((Timer) -> Void)?
    /// By the runtime's clock
    fileprivate var due: UInt64
    /// The time that it was given, also one that is past, until it rings
    private var set: Date?
    fileprivate var loops: [Weak<RunLoop>] = []
    public private(set) var timeInterval: TimeInterval
    fileprivate let repeats: Bool
    /// Of one that comes back, half of its interval at most
    open var tolerance: TimeInterval { get { slack } set { slack = repeats ? min(newValue, timeInterval / 2) : newValue } }
    private var slack: TimeInterval = 0
    /// Of one that Core Foundation's function made
    var given: _CFGiven?
    open private(set) var userInfo: Any?
    open var isValid: Bool { told != nil }
    open var fireDate: Date {
        get { set ?? Date(timeIntervalSinceNow: (Double(due) - Double(_now(0))) / 1e9) }
        set { due = _uptime(after: newValue.timeIntervalSinceNow); set = newValue; for one in loops { one.object?.wake() } }
    }
    init(_ date: Date, _ interval: TimeInterval, _ repeats: Bool, _ userInfo: Any?, _ told: @escaping (Timer) -> Void) {
        (due, set) = (_uptime(after: date.timeIntervalSinceNow), date)
        (timeInterval, self.repeats, self.userInfo, self.told) = (repeats ? max(interval, 0.0001) : 0, repeats, userInfo, told)
    }
    /// One that is over before it began, which a property has until its real one is there.
    public override convenience init() { self.init(Date(), 0, false, nil) { _ in }; told = nil }
    public convenience init(fire date: Date, interval: TimeInterval, repeats: Bool, block: @escaping @Sendable (Timer) -> Void) { self.init(date, interval, repeats, nil, block) }
    public convenience init(timeInterval interval: TimeInterval, repeats: Bool, block: @escaping @Sendable (Timer) -> Void) { self.init(Date(timeIntervalSinceNow: interval), interval, repeats, nil, block) }
    @discardableResult open class func scheduledTimer(withTimeInterval interval: TimeInterval, repeats: Bool, block: @escaping @Sendable (Timer) -> Void) -> Timer {
        let t = Timer(timeInterval: interval, repeats: repeats, block: block)
        RunLoop.current.add(t, forMode: .default)
        return t
    }
    /// Its time has come: the next one is a whole number of times later, however late this one is.
    fileprivate func ring() {
        set = nil
        if repeats {
            let every = UInt64(timeInterval * 1e9), now = _now(0)
            due += every
            if due <= now { due += ((now - due) / every + 1) * every }
        } else { due = .max }
        fire()
    }
    open func fire() {
        guard let told else { return }
        told(self)
        if !repeats { invalidate() }
    }
    open func invalidate() {
        told = nil
        userInfo = nil
        let all = loops
        loops = []
        for one in all { one.object?.remove(self) }
    }
}

// MARK: The same by its other names

public struct CFRunLoopMode: RawRepresentable, Hashable, @unchecked Sendable {
    public var rawValue: CFString
    public init(_ rawValue: CFString) { self.rawValue = rawValue }
    public init(rawValue: CFString) { self.rawValue = rawValue }
    public static let defaultMode: CFRunLoopMode! = CFRunLoopMode("kCFRunLoopDefaultMode" as CFString), commonModes: CFRunLoopMode! = CFRunLoopMode("kCFRunLoopCommonModes" as CFString)
    fileprivate var own: RunLoop.Mode { RunLoop.Mode(rawValue as String) }
}
public struct CFRunLoopActivity: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let entry = Self(rawValue: 1), beforeTimers = Self(rawValue: 2), beforeSources = Self(rawValue: 4), beforeWaiting = Self(rawValue: 32)
    public static let afterWaiting = Self(rawValue: 64), exit = Self(rawValue: 128), allActivities = Self(rawValue: 0x0FFF_FFFF)
}
public final class CFRunLoop: @unchecked Sendable {
    let own: RunLoop
    fileprivate init(_ own: RunLoop) { self.own = own }
    static func of(_ l: RunLoop) -> CFRunLoop { l.core }
}
public final class CFRunLoopObserver: @unchecked Sendable {
    let activities: CFRunLoopActivity, repeats: Bool, order: Int, told: (CFRunLoopObserver?, CFRunLoopActivity) -> Void
    var modes: Set<RunLoop.Mode> = []
    var isValid = true
    var given: _CFGiven?
    init(_ activities: CFRunLoopActivity, _ repeats: Bool, _ order: Int, _ told: @escaping (CFRunLoopObserver?, CFRunLoopActivity) -> Void) { (self.activities, self.repeats, self.order, self.told) = (activities, repeats, order, told) }
}
/// What a source of a run loop is made with. Of a port (version 1) there is none here.
public struct CFRunLoopSourceContext {
    public var version: CFIndex = 0, info: UnsafeMutableRawPointer!
    public var retain: (@convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?)!, release: (@convention(c) (UnsafeRawPointer?) -> Void)!
    public var copyDescription: (@convention(c) (UnsafeRawPointer?) -> Unmanaged<CFString>?)!
    public var equal: (@convention(c) (UnsafeRawPointer?, UnsafeRawPointer?) -> DarwinBoolean)!, hash: (@convention(c) (UnsafeRawPointer?) -> CFHashCode)!
    public var schedule: (@convention(c) (UnsafeMutableRawPointer?, CFRunLoop?, CFRunLoopMode?) -> Void)!, cancel: (@convention(c) (UnsafeMutableRawPointer?, CFRunLoop?, CFRunLoopMode?) -> Void)!
    public var perform: (@convention(c) (UnsafeMutableRawPointer?) -> Void)!
    public init() {}
    public init(version: CFIndex, info: UnsafeMutableRawPointer!, retain: (@convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?)!, release: (@convention(c) (UnsafeRawPointer?) -> Void)!, copyDescription: (@convention(c) (UnsafeRawPointer?) -> Unmanaged<CFString>?)!, equal: (@convention(c) (UnsafeRawPointer?, UnsafeRawPointer?) -> DarwinBoolean)!, hash: (@convention(c) (UnsafeRawPointer?) -> CFHashCode)!, schedule: (@convention(c) (UnsafeMutableRawPointer?, CFRunLoop?, CFRunLoopMode?) -> Void)!, cancel: (@convention(c) (UnsafeMutableRawPointer?, CFRunLoop?, CFRunLoopMode?) -> Void)!, perform: (@convention(c) (UnsafeMutableRawPointer?) -> Void)!) {
        (self.version, self.info, self.retain, self.release, self.copyDescription) = (version, info, retain, release, copyDescription)
        (self.equal, self.hash, self.schedule, self.cancel, self.perform) = (equal, hash, schedule, cancel, perform)
    }
}
public final class CFRunLoopSource: @unchecked Sendable {
    fileprivate var context: CFRunLoopSourceContext
    fileprivate let order: Int
    fileprivate var isSignaled = false, isValid = true
    fileprivate var loops: [Weak<RunLoop>] = []
    fileprivate init(_ order: Int, _ context: CFRunLoopSourceContext) {
        (self.order, self.context) = (order, context)
        if let keep = context.retain, let info = context.info { self.context.info = UnsafeMutableRawPointer(mutating: keep(info)) }
    }
    deinit { if let info = context.info { context.release?(info) } }
    /// Something is there to be told of: the loops needn't wait for it.
    func fire() { if isValid { isSignaled = true; for l in loops { l.object?.wake() } } }
}
public func CFRunLoopSourceCreate(_ allocator: CFAllocator!, _ order: CFIndex, _ context: UnsafeMutablePointer<CFRunLoopSourceContext>!) -> CFRunLoopSource! {
    if context.pointee.version != 0 { unready("CFRunLoopSourceCreate of a port") }
    return CFRunLoopSource(order, context.pointee)
}
public func CFRunLoopAddSource(_ loop: CFRunLoop!, _ source: CFRunLoopSource!, _ mode: CFRunLoopMode!) {
    guard source.isValid else { return }
    source.loops.append(Weak(loop.own))
    loop.own.add(source, mode.own)
}
public func CFRunLoopRemoveSource(_ loop: CFRunLoop!, _ source: CFRunLoopSource!, _ mode: CFRunLoopMode!) { loop.own.remove(source, mode.own) }
public func CFRunLoopContainsSource(_ loop: CFRunLoop!, _ source: CFRunLoopSource!, _ mode: CFRunLoopMode!) -> Bool { loop.own.sources.contains { $0.source === source && $0.modes.contains(mode.own) } }
public func CFRunLoopSourceSignal(_ source: CFRunLoopSource!) { if source.isValid { source.isSignaled = true } }
public func CFRunLoopSourceIsValid(_ source: CFRunLoopSource!) -> Bool { source.isValid }
public func CFRunLoopSourceGetOrder(_ source: CFRunLoopSource!) -> CFIndex { source.order }
public func CFRunLoopSourceGetContext(_ source: CFRunLoopSource!, _ context: UnsafeMutablePointer<CFRunLoopSourceContext>!) { context.pointee = source.context }
public func CFRunLoopSourceInvalidate(_ source: CFRunLoopSource!) {
    guard source.isValid else { return }
    source.isValid = false
    for l in source.loops { l.object?.remove(source, nil) }
}
@_foreign public enum CFRunLoopRunResult: Int32, Sendable { case finished = 1, stopped = 2, timedOut = 3, handledSource = 4 }
public func CFRunLoopGetMain() -> CFRunLoop! { .of(.main) }
@available(*, noasync, message: "CFRunLoopGetCurrent cannot be used from async contexts.") public func CFRunLoopGetCurrent() -> CFRunLoop! { .of(.current) }
public func CFRunLoopObserverCreateWithHandler(_ allocator: CFAllocator?, _ activities: CFOptionFlags, _ repeats: Bool, _ order: CFIndex, _ told: ((CFRunLoopObserver?, CFRunLoopActivity) -> Void)!) -> CFRunLoopObserver! {
    CFRunLoopObserver(CFRunLoopActivity(rawValue: activities), repeats, order, told)
}
public func CFRunLoopAddObserver(_ loop: CFRunLoop!, _ o: CFRunLoopObserver!, _ mode: CFRunLoopMode!) {
    if !loop.own.observers.contains(where: { $0 === o }) { loop.own.observers.append(o) }
    o.modes.insert(mode.own)
}
public func CFRunLoopRemoveObserver(_ loop: CFRunLoop!, _ o: CFRunLoopObserver!, _ mode: CFRunLoopMode!) {
    if mode.own == .common { o.modes = [] } else { o.modes.remove(mode.own) }
    if o.modes.isEmpty { loop.own.observers.removeAll { $0 === o } }
}
public func CFRunLoopObserverInvalidate(_ o: CFRunLoopObserver!) { o.isValid = false; o.given?.leave() }
public func CFRunLoopContainsObserver(_ loop: CFRunLoop!, _ o: CFRunLoopObserver!, _ mode: CFRunLoopMode!) -> Bool { loop.own.observers.contains { $0 === o && $0.modes.contains(mode.own) } }
public func CFRunLoopWakeUp(_ loop: CFRunLoop!) { loop.own.wake() }
public func CFRunLoopStop(_ loop: CFRunLoop!) { loop.own.stop() }
/// A main file that waits goes on beside the loop.
func _serveMain(_ body: @escaping () async throws -> Void) {
    _startMain(body)
    while true { CFRunLoopRun() }
}
@available(*, noasync, message: "CFRunLoopRun cannot be used from async contexts.") public func CFRunLoopRun() { _ = RunLoop.current.turn(.default, .max, oneSource: false) }
@available(*, noasync, message: "CFRunLoopRunInMode cannot be used from async contexts.") public func CFRunLoopRunInMode(_ mode: CFRunLoopMode!, _ seconds: CFTimeInterval, _ oneSource: Bool) -> CFRunLoopRunResult {
    switch RunLoop.current.turn(mode.own, _uptime(after: seconds), oneSource: oneSource) {
    case .finished: .finished
    case .stopped: .stopped
    case .timedOut: .timedOut
    case .handled: .handledSource
    }
}
public func CFRunLoopPerformBlock(_ loop: CFRunLoop!, _ mode: CFTypeRef!, _ block: (() -> Void)!) { loop.own.ask([RunLoop.Mode("\(mode!)")], block) }
public func CFRunLoopCopyCurrentMode(_ loop: CFRunLoop!) -> CFRunLoopMode? { loop.own.currentMode.map { CFRunLoopMode($0.rawValue as CFString) } }
/// A timer of Core Foundation's is Foundation's: each can be given where the other is asked for.
public typealias CFRunLoopTimer = Timer
public func CFRunLoopTimerCreateWithHandler(_ allocator: CFAllocator!, _ fireDate: CFAbsoluteTime, _ interval: CFTimeInterval, _ flags: CFOptionFlags, _ order: CFIndex, _ block: ((CFRunLoopTimer?) -> Void)!) -> CFRunLoopTimer! {
    let t = Timer(Date(timeIntervalSinceReferenceDate: fireDate), interval, interval > 0, nil) { block($0) }
    t.given = _CFGiven(nil, order)
    return t
}
public func CFRunLoopAddTimer(_ loop: CFRunLoop!, _ timer: CFRunLoopTimer!, _ mode: CFRunLoopMode!) { loop.own.add(timer, forMode: mode.own) }
public func CFRunLoopRemoveTimer(_ loop: CFRunLoop!, _ timer: CFRunLoopTimer!, _ mode: CFRunLoopMode!) { loop.own.remove(timer, mode.own) }
public func CFRunLoopContainsTimer(_ loop: CFRunLoop!, _ timer: CFRunLoopTimer!, _ mode: CFRunLoopMode!) -> Bool { loop.own.has(timer, mode.own) }
public func CFRunLoopTimerGetNextFireDate(_ timer: CFRunLoopTimer!) -> CFAbsoluteTime { timer.isValid ? timer.fireDate.timeIntervalSinceReferenceDate : 0 }
public func CFRunLoopTimerSetNextFireDate(_ timer: CFRunLoopTimer!, _ date: CFAbsoluteTime) { timer.fireDate = Date(timeIntervalSinceReferenceDate: date) }
public func CFRunLoopTimerGetInterval(_ timer: CFRunLoopTimer!) -> CFTimeInterval { timer.timeInterval }
public func CFRunLoopTimerDoesRepeat(_ timer: CFRunLoopTimer!) -> Bool { timer.repeats }
public func CFRunLoopTimerInvalidate(_ timer: CFRunLoopTimer!) { timer.invalidate() }
public func CFRunLoopTimerIsValid(_ timer: CFRunLoopTimer!) -> Bool { timer.isValid }
public func CFRunLoopTimerGetTolerance(_ timer: CFRunLoopTimer!) -> CFTimeInterval { timer.tolerance }
public func CFRunLoopTimerSetTolerance(_ timer: CFRunLoopTimer!, _ tolerance: CFTimeInterval) { timer.tolerance = tolerance }
