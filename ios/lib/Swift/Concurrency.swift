// One thread, and many stacks. An `async` function is a function like any other, on a stack that can be left and come
// back to: `_park` leaves it, `_wake` puts it in the queue to go on. So nothing here has to be told apart by the compiler.

// Another stack, which is to have so many bytes or what threads have
@_native("rt.co_spawn") func _spawnStack(_ body: @escaping () -> Void, _ room: Int) -> Int
func _spawn(_ body: @escaping () -> Void, room: Int = 0) -> Int { return _spawnStack(body, room) }
// How much the stack with a serial number is said to have, or 0
@_native("rt.co_room") public func _stackRoom(_ serial: Int) -> Int
/// By 1 before, and by -1 after what sets something that others read as "the one now" and that isn't for another stack to see:
/// no other has its turn meanwhile, unless this one waits.
@_native("rt.uncut") public func _uncut(_ by: Int)
@_native("rt.co_current") func _currentStack() -> Int
// No other stack has or gets this number, unlike its address.
@_native("rt.co_serial") func _serial() -> Int
@_native("rt.co_park") func _park()
@_native("rt.co_wake") func _wake(_ stack: Int)
@_native("rt.co_wake_at") func _wakeAt(_ stack: Int, _ nanoseconds: UInt64)
@_native("rt.co_yield") func _yieldStack()
// The job that a stack is of
@_native("rt.co_job") func _currentJob() -> _Job?
@_native("rt.co_set_job") func _setJob(_ job: _Job?)
@_native("rt.now") func _now(_ clock: Int) -> UInt64

// ---- the main thread ----

// Which stack has the main thread: the first one, or a task's that it is lent to. What is for the main actor runs there, and
// whatever isn't is off it: the compiler has an `async` function go to where it belongs when it begins and after all that it awaits.
@_native("rt.main_at") func _mainAt() -> Int
@_native("rt.set_main_at") func _setMainAt(_ stack: Int)
// Whether a function is for the main actor
@_native("rt.is_main") func _isMain<T>(_ f: T) -> Bool
func _onMain() -> Bool { return _mainAt() == _currentStack() }

// What the main thread is asked to do, by its queue and by tasks: one after the other, when its loop turns.
enum _Main {
    static var entries: [(() -> Void)?] = []
    static var first = 0
    static var serving = false
    // The stack that waits for something to do, or 0
    static var rests = 0
    // Who has lent the thread to the one after it
    static var lenders: [Int] = []
    // Who had the thread, and waits for something else
    static var gone: Set<Int> = []
    // Those of them that go on, and since when. On a phone another thread puts them in the line, which takes it a moment: what the main thread
    // asks for at once comes before them, and what it asks for after some work doesn't.
    static var called: [(stack: Int, at: UInt64)] = []
    // Whether that is one of those: it goes on
    static func calls(_ stack: Int) -> Bool {
        if gone.isEmpty || gone.remove(stack) == nil { return false }
        called.append((stack, _now(0)))
        if rests != 0 { _wake(rests) }
        return true
    }
    static func lineUp(until: UInt64) {
        var n = 0
        while n < called.count, called[n].at <= until { let stack = called[n].stack; entries.append { lend(stack, parked: true) }; n += 1 }
        if n > 0 { called.removeFirst(n) }
    }
    static var hasWork: Bool { return (first < entries.count || !called.isEmpty) && !serving }
    static var hasHook: Bool { return _Hook.isThere && _Hook.isMain }
    // Whether the one that has the thread does the pool's work there
    static var pooled = false
    static func add(_ entry: @escaping () -> Void) {
        if !called.isEmpty { lineUp(until: _now(0) &- 10_000) }
        entries.append(entry)
        if rests != 0 { _wake(rests) }
    }
    // Does what there is now, and not what that brings. Nothing of it does this again meanwhile.
    static func serve() -> Bool {
        if !hasWork { return false }
        if !called.isEmpty { lineUp(until: .max) }
        serving = true
        for _ in first ..< entries.count {
            let one = entries[first]!
            entries[first] = nil
            first += 1
            if first == entries.count { entries.removeAll(keepingCapacity: true); first = 0 } else if first > 64 && first * 2 > entries.count { entries.removeFirst(first); first = 0 }
            one()
        }
        serving = false
        return true
    }
    static func rest() {
        if hasWork { return }
        rests = _currentStack()
        _park()
        rests = 0
    }
    // Until that stack gives it back
    static func lend(_ stack: Int, parked: Bool) {
        let me = _currentStack(), was = pooled
        lenders.append(me)
        pooled = false
        _setMainAt(stack)
        if parked { _wake(stack) }
        while _mainAt() != me { _park() }
        pooled = was
    }
}
// Where a program may put a function that is given the pool's work instead of the pool: `swift_task_enqueueGlobal_hook`
@_native("rt.pool_hook") public func _poolHook() -> Int
enum _Hook {
    typealias Given = @convention(thin) (UnownedJob, @convention(thin) (UnownedJob) -> Void) -> Void
    static let place = UnsafePointer<Int>(bitPattern: _poolHook())!
    static var known = 0, asks = false
    // Whether all that it does is to have the main thread do it. It is found out with a job that is nothing.
    static var isMain = false
    static var isThere: Bool {
        let now = place.pointee
        if now == 0 { return false }
        if now != known {
            (known, isMain, asks) = (now, false, true)
            give(UnownedJob(_run: {}))
            asks = false
            if !isMain { _Tasks.chosen = true }
        }
        return true
    }
    static var pool: _Pool? { return isThere && !isMain ? _Pool.shared : nil }
    static func give(_ job: UnownedJob) { unsafeBitCast(place.pointee, to: Given.self)(job, { job in _ = _spawn { job._run() } }) }
}
// The pool, for what is put in its place
final class _Pool: TaskExecutor {
    static let shared = _Pool()
    func enqueue(_ job: UnownedJob) { if _Hook.isThere { _Hook.give(job) } else { _ = _spawn { job._run() } } }
}
func _enterMain() {
    if _onMain() {
        if !_Main.pooled { return }
        _giveMain()
        if _onMain() { _Main.pooled = false; return }
    }
    _giveActor()
    if _Tasks.chosen { _Tasks.leave(toComeBack: false); _ = _Tasks.away.removeValue(forKey: _currentStack()) }
    _lineUp()
}
func _lineUp() {
    let me = _currentStack()
    _Main.add { _Main.lend(me, parked: true) }
    while _mainAt() != me { _park() }
}
// What isn't for the main actor begins, or goes on.
func _leaveMain() {
    if let pool = _Hook.pool, _currentJob()?.executor == nil {
        // Who isn't where only some may be goes on there.
        let host = _Actors.hosts[_serial()]
        if host?.isOfTask ?? !_onMain() { return _giveActor() }
        _giveMain()
        return _Tasks.go(pool)
    }
    _giveActor()
    if _Tasks.chosen, let to = _currentJob()?.executor {
        if _Actors.hosts[_serial()]?.executor === to { return }
        _giveMain()
        return _Tasks.go(to)
    }
    if _Main.hasHook && _onMain() && _Main.pooled { return }
    _giveMain()
    if _Main.hasHook && !_onMain() { _lineUp(); _Main.pooled = true }
}
// What has waited goes on: where the pool's work is done by the main thread, at the end of its line.
func _goOn() {
    if _Tasks.chosen { _Tasks.comeBack() }
    if _Main.hasHook { _leaveMain() }
}
// Waits until it is woken, and maybe no longer. Who does so on the main thread is in its line again once that is there: see `called`.
func _waits() {
    if !_onMain() || _Main.lenders.isEmpty || _Main.hasHook || _Tasks.chosen {
        _giveMain()
        _park()
        return _goOn()
    }
    let me = _currentStack()
    _Main.gone.insert(me)
    _giveMain()
    _park()
    // A time that came is nobody's call.
    if _Main.gone.remove(me) != nil { return }
    while _mainAt() != me { _park() }
}
// Others may have the main thread, or the actor, while this one waits.
func _giveMain() {
    _giveActor()
    if _Tasks.chosen { _Tasks.leave(toComeBack: true) }
    if !_onMain() || _Main.lenders.isEmpty { return }
    let to = _Main.lenders.removeLast()
    _setMainAt(to)
    _wake(to)
}
/// Runs something of the main thread's that may be left half way, by `_leaveBody`: what was being done then never goes on, nor
/// does it let anything go. Values that were given to the task around it are seen in there.
public func _runBody(_ body: @escaping () -> Void) {
    let was = (_Bodies.now, _Main.serving), job = _currentJob()
    _Bodies.now = _spawn({ if let job { _setJob(job) }; body(); _giveMain() }, room: 8 << 20)
    _Main.lend(_Bodies.now, parked: false)
    (_Bodies.now, _Main.serving) = was
}
/// Leaves the body that this is called in, whatever calls it; comes back when it is called from anywhere else.
public func _leaveBody() {
    if _Bodies.now != _currentStack() { return }
    _giveMain()
    while true { _park() }
}
/// What is done here goes on no longer, for good; whoever had the thread goes on.
public func _leaveTask() -> Never {
    _giveMain()
    while true { _park() }
}
enum _Bodies { static var now = 0 }

// ---- the other actors ----

// The address of the actor that this stack is in, or 0. It is kept for as long.
@_native("rt.actor") func _actorHere() -> Int
@_native("rt.set_actor") func _setActorHere(_ actor: Int)
enum _Actors {
    // Which stack is in which, and which ones wait for it
    static var holders: [Int: Int] = [:]
    static var waiting: [Int: [Int]] = [:]
    // Of each type of actor whether it says itself who runs what it does, which may be another actor
    static var hasOwn: [ObjectIdentifier: Bool] = [:]
    // By the serial number of a stack that is in such an actor, the one that its executor gave it
    static var hosts: [Int: _Host] = [:]
    static func executor(_ actor: AnyObject) -> (any SerialExecutor)? {
        let type = ObjectIdentifier(Swift.type(of: actor)), has = hasOwn[type]
        if has == false { return nil }
        let one = (actor as? any Actor)?.unownedExecutor._executor
        if has == nil { hasOwn[type] = one != nil && one !== actor }
        return one as? any SerialExecutor
    }
    // The actor in whose place this one is, if not its own
    static func host(_ actor: AnyObject) -> AnyObject? {
        if hasOwn[ObjectIdentifier(Swift.type(of: actor))] == false { return nil }
        let one = (actor as? any Actor)?.unownedExecutor._executor
        return one === actor || one is any SerialExecutor || !(one is any Actor) ? nil : one
    }
}
// A stack of an executor's, in whose place another one is: it waits until that leaves. What its queue is, is that one's too.
final class _Host {
    let executor: any Executor, stack = _currentStack(), serial = _serial(), isMain = _onMain()
    // Whether a task asked for it, and no actor
    let isOfTask: Bool
    var ended = false
    init(_ executor: any Executor, isOfTask: Bool = false) { (self.executor, self.isOfTask) = (executor, isOfTask) }
    func hold(_ other: Int, isNew: Bool = false) {
        if other == stack { return }
        if isMain { _Main.lend(other, parked: !isNew) } else if !isNew { _wake(other) }
        while !ended { _park() }
    }
    func end() {
        ended = true
        if stack == _currentStack() { return }
        if isMain && _onMain() { _setMainAt(_Main.lenders.removeLast()) }
        _wake(stack)
    }
}
// What a task is told to run on, where no actor has an executor of its own
enum _Tasks {
    // Whether there is any such task
    static var chosen = false
    // By its stack, who has left its executor to wait, or until somebody asks that it goes on
    static var away: [Int: (any TaskExecutor, serial: Int, job: _Job?)] = [:]
    static func leave(toComeBack: Bool) {
        let serial = _serial()
        guard let host = _Actors.hosts[serial], host.isOfTask else { return }
        _Actors.hosts[serial] = nil
        if toComeBack, let executor = host.executor as? any TaskExecutor { away[_currentStack()] = (executor, serial, _currentJob()) }
        host.end()
    }
    // Asks the executor for a turn of the stack
    static func ask(_ executor: any TaskExecutor, _ serial: Int, _ stack: Int, _ job: _Job?) {
        executor.enqueue(ExecutorJob(UnownedJob(of: job, _run: {
            let host = _Host(executor, isOfTask: true)
            _Actors.hosts[serial] = host
            host.hold(stack)
        })))
    }
    static func go(_ executor: any TaskExecutor) {
        let serial = _serial()
        if let here = _Actors.hosts[serial], here.executor === executor { return }
        leave(toComeBack: false)
        ask(executor, serial, _currentStack(), _currentJob())
        while _Actors.hosts[serial] == nil { _park() }
    }
    // Goes to the end of the executor's line, if it is on one. `yield` does so twice: as it begins, with a job that isn't the task's, and as it comes back.
    static func takeTurns(_ job: _Job?) -> Bool {
        let serial = _serial()
        guard let host = _Actors.hosts[serial], let executor = host.executor as? any TaskExecutor, host.isOfTask else { return false }
        _giveActor()
        _Actors.hosts[serial] = nil
        ask(executor, serial, _currentStack(), job)
        host.end()
        while _Actors.hosts[serial] == nil { _park() }
        return true
    }
    static func comeBack() { if let one = away.removeValue(forKey: _currentStack()) { go(one.0) } }
    static func begin(_ executor: any TaskExecutor, _ job: _Job, _ body: @escaping () -> Void) {
        chosen = true
        executor.enqueue(ExecutorJob(UnownedJob(of: job, _run: {
            let host = _Host(executor, isOfTask: true)
            host.hold(_spawn { _Actors.hosts[_serial()] = host; body() }, isNew: true)
        })))
    }
}
// Lets one go on that waits
func _rouse(_ stack: Int) {
    if _Main.calls(stack) { return }
    if _Tasks.chosen, let one = _Tasks.away.removeValue(forKey: stack) { return _Tasks.ask(one.0, one.serial, stack, one.job) }
    _wake(stack)
}

// The stack that says which queue this one is on
public func _hostSerial() -> Int { let me = _serial(); return _Actors.hosts.isEmpty ? me : _Actors.hosts[me]?.serial ?? me }
// To an actor whose executor is given what is to be done
func _goTo(_ executor: any SerialExecutor, _ actor: AnyObject) {
    let serial = _serial()
    if let here = _Actors.hosts[serial], here.executor === executor {
        // From one actor to another that has the same executor nobody has to wait.
        if let was = UnsafeRawPointer(bitPattern: _actorHere()) { Unmanaged<AnyObject>.fromOpaque(was).release() }
    } else {
        _giveMain()
        if _Tasks.chosen { _ = _Tasks.away.removeValue(forKey: _currentStack()) }
        let me = _currentStack()
        var host: _Host?
        executor.enqueue(ExecutorJob(UnownedJob(of: _currentJob(), _run: { let h = _Host(executor); host = h; h.hold(me) })))
        while host == nil { _park() }
        _Actors.hosts[serial] = host
    }
    _ = Unmanaged.passRetained(actor)
    _setActorHere(unsafeBitCast(actor, to: Int.self))
}
func _enterActor(_ actor: AnyObject) {
    let it = unsafeBitCast(actor, to: Int.self)
    if _actorHere() == it { return }
    if actor is MainActor { return _enterMain() }
    if let executor = _Actors.executor(actor) { return _goTo(executor, actor) }
    if let host = _Actors.host(actor) { return _enterActor(host) }
    // Who is in the pool's place goes on there, if nobody is in the actor.
    let stays = _Actors.holders[it] == nil && (_onMain() ? _Main.pooled : _Tasks.chosen && _Actors.hosts[_serial()]?.isOfTask == true)
    if stays { _giveActor() } else { _giveMain() }
    let me = _currentStack()
    if _Actors.holders[it] == nil { _Actors.holders[it] = me } else {
        _Actors.waiting[it, default: []].append(me)
        while _Actors.holders[it] != me { _park() }
    }
    _ = Unmanaged.passRetained(actor)
    _setActorHere(it)
    if _Tasks.chosen { _Tasks.comeBack() }
    if _Main.hasHook && !stays { _lineUp(); _Main.pooled = true }
}
func _giveActor() {
    let it = _actorHere()
    if it == 0 { return }
    _setActorHere(0)
    if !_Actors.hosts.isEmpty, let host = _Actors.hosts[_serial()], !host.isOfTask {
        _Actors.hosts[_serial()] = nil
        host.end()
    } else if var line = _Actors.waiting[it] {
        let next = line.removeFirst()
        _Actors.waiting[it] = line.isEmpty ? nil : line
        _Actors.holders[it] = next
        _wake(next)
    } else { _Actors.holders[it] = nil }
    Unmanaged<AnyObject>.fromOpaque(UnsafeRawPointer(bitPattern: it)!).release()
}
// To the actor, or to none, that a function was called from
func _backTo(_ actor: Int) {
    if actor == 0 { _giveActor() } else { _enterActor(unsafeBitCast(actor, to: AnyObject.self)) }
}

@_native("rt.placed") func _placed(_ code: Int) -> Int
// A function that knows which actor it belongs to, `@isolated(any)`: its code, and what it holds
struct _Placed {
    let code: Int, held: Int
    var isolation: (any Actor)? {
        let place = _placed(code)
        if place == 1 { return MainActor.shared }
        if place == 0 || (place & 3 == 3 && held == 0) { return nil }
        let at = place & 3 == 3 ? held + place >> 2 : place >> 2
        let actor = UnsafePointer<AnyObject?>(bitPattern: at)!.pointee
        return actor.map { $0 as! any Actor }
    }
}

// ---- what is set when it is first asked for ----

// A variable that isn't in a body has a word before it: 0, 1 once it is set, and meanwhile twice the stack that sets it, and 1
// more if another waits for that.
enum _Once { static var waiting: [Int: [Int]] = [:] }
func _onceBegin(_ at: Int) -> Bool {
    let state = UnsafeMutablePointer<Int>(bitPattern: at)!, me = _currentStack()
    if state.pointee == 0 { state.pointee = me << 1; return true }
    if state.pointee >> 1 == me { fatalError("a variable's first value asks for the variable itself") }
    while state.pointee != 1 {
        state.pointee |= 1
        _Once.waiting[at, default: []].append(me)
        _park()
    }
    return false
}
func _onceEnd(_ at: Int) {
    let state = UnsafeMutablePointer<Int>(bitPattern: at)!, waited = state.pointee & 1 != 0
    state.pointee = 1
    if waited, let all = _Once.waiting.removeValue(forKey: at) { for one in all { _wake(one) } }
}

// A main file that waits is a task, and the main thread goes on beside it. Foundation has a loop for that.
func _serveMain(_ body: @escaping () async throws -> Void) {
    _startMain(body)
    while true { if !_Main.serve() { _Main.rest() } }
}
func _startMain(_ body: @escaping () async throws -> Void) {
    let job = _Job()
    _Main.lend(_spawn {
        _setJob(job)
        do { try _now { try await body() } } catch { fatalError("Error raised at top level: \(String(reflecting: error))") }
        _end(0)
    }, parked: false)
}
@_native("rt.exit") func _end(_ code: Int)

// ---- tasks ----

class _Job {
    var cancelled = false
    var done = false
    var waiting: [Int] = []
    // Who hears that it is cancelled, each with a number that says when it came; those of a group have the group's.
    var handlers: [Int: () -> Void] = [:]
    var children: [(at: Int, job: _Job)] = []
    var heard = 0
    var locals: [ObjectIdentifier: Any] = [:]
    var priority = TaskPriority.medium
    var sleeping = 0
    var executor: (any TaskExecutor)?
    let work = UnownedJob.Work()
    // What is to be done when it has ended
    var ends: [() -> Void] = []
    // The stack that tells those who hear that it is cancelled, while it does, and who waits for its end
    var teller = 0
    var untold: [Int] = []
    init() {}
    func cancel() {
        if cancelled { return }
        cancelled = true
        teller = _currentStack()
        let all = handlers, jobs = children
        handlers = [:]
        // The last one first, and those of a group as they came
        for at in Set(all.keys).union(jobs.map { $0.at }).sorted(by: >) {
            all[at]?()
            for one in jobs where one.at == at { one.job.cancel() }
        }
        teller = 0
        let more = untold
        untold = []
        for one in more { _wake(one) }
        if sleeping != 0 { _rouse(sleeping) }
    }
    // One who hears of it uses what stands in the scope it was given to, so that doesn't end while they are told. As Apple's
    // lock on a task's records: the thread is kept meanwhile.
    func drop(_ id: Int) {
        handlers[id] = nil
        if teller == 0 || teller == _currentStack() { return }
        untold.append(_currentStack())
        while teller != 0 { _park() }
    }
    func number() -> Int { heard += 1; return heard }
    func finish() {
        done = true
        let all = waiting
        waiting = []
        for one in all.reversed() { _rouse(one) }
        let more = ends
        ends = []
        for one in more { one() }
    }
    func wait() {
        if done { return }
        waiting.append(_currentStack())
        while !done { _waits() }
    }
}
final class _Work<Success>: _Job {
    var result: Result<Success, any Error>?
    static func start(_ priority: TaskPriority?, _ inherits: Bool, now: Bool = false, on executor: (any TaskExecutor)? = nil, _ operation: @escaping () async throws -> Success) -> _Work<Success> {
        let work = _Work<Success>()
        work.executor = executor
        if let parent = _currentJob() {
            work.priority = parent.priority
            if inherits { work.locals = parent.locals }
        }
        if let one = priority { work.priority = one }
        // Who is for the main actor has a place in its line from now on, and a stack when its turn comes.
        if !_isMain(operation) {
            if let executor = executor ?? _Hook.pool { _Tasks.begin(executor, work) { work.run(operation) } } else if _Main.hasHook { _Main.add { _Main.lend(_spawn { _Main.pooled = true; work.run(operation) }, parked: false) } } else { _ = _spawn { work.run(operation) } }
        } else if now && _onMain() { _Main.lend(_spawn { work.run(operation) }, parked: false) } else {
            _Main.add { _Main.lend(_spawn { work.run(operation) }, parked: false) }
        }
        return work
    }
    func run(_ operation: @escaping () async throws -> Success) {
        _setJob(self)
        do { result = .success(try _now { try await operation() }) } catch { result = .failure(error) }
        _setJob(nil)
        finish()
        _giveMain()
        if _Tasks.chosen { _ = _Tasks.away.removeValue(forKey: _currentStack()) }
    }
}
// Calls what is `async` from where nothing is: it is the same call.
@_native("rt.call_now") func _now<T>(_ body: nonisolated(nonsending) () async throws -> T) throws -> T

struct TaskPriority: RawRepresentable, Hashable, Comparable, Codable, Sendable {
    let rawValue: UInt8
    init(rawValue: UInt8) { self.rawValue = rawValue }
    static let high = TaskPriority(rawValue: 0x19)
    static let userInitiated = TaskPriority(rawValue: 0x19)
    static let medium = TaskPriority(rawValue: 0x15)
    static let low = TaskPriority(rawValue: 0x11)
    static let utility = TaskPriority(rawValue: 0x11)
    static let background = TaskPriority(rawValue: 0x09)
    static func < (a: TaskPriority, b: TaskPriority) -> Bool { return a.rawValue < b.rawValue }
}
struct CancellationError: Error { init() {} }

@frozen struct Task<Success: Sendable, Failure: Error>: Sendable, Hashable {
    let _work: _Work<Success>
    static func == (a: Task<Success, Failure>, b: Task<Success, Failure>) -> Bool { return a._work === b._work }
    func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(_work)) }
    func cancel() { _work.cancel() }
    var isCancelled: Bool { return _work.cancelled }
    var result: Result<Success, Failure> {
        get async {
            _work.wait()
            switch _work.result! {
            case .success(let value): return .success(value)
            case .failure(let error): return .failure(error as! Failure)
            }
        }
    }
}
extension Task {
    nonisolated(nonsending) var value: Success {
        get async throws(Failure) {
            _work.wait()
            do { return try _work.result!.get() } catch { throw error as! Failure }
        }
    }
}
extension Task where Failure == Never {
    @discardableResult init(name: String? = nil, executorPreference: (any TaskExecutor)?, priority: TaskPriority? = nil, operation: sending @escaping () async -> Success) {
        _work = _Work.start(priority, true, on: executorPreference, operation)
    }
    @discardableResult static func detached(name: String? = nil, executorPreference: (any TaskExecutor)?, priority: TaskPriority? = nil, operation: sending @escaping () async -> Success) -> Task<Success, Never> {
        return Task(_work: _Work.start(priority, false, on: executorPreference, operation))
    }
    @discardableResult init(name: String? = nil, priority: TaskPriority? = nil, @_inheritActorContext @_implicitSelfCapture operation: sending @escaping @isolated(any) () async -> Success) {
        _work = _Work.start(priority, true, operation)
    }
    @discardableResult static func detached(name: String? = nil, priority: TaskPriority? = nil, operation: sending @escaping @isolated(any) () async -> Success) -> Task<Success, Never> {
        return Task(_work: _Work.start(priority, false, operation))
    }
    @discardableResult static func immediate(name: String? = nil, priority: TaskPriority? = nil, @_inheritActorContext @_implicitSelfCapture operation: sending @escaping @isolated(any) () async -> Success) -> Task<Success, Never> {
        return Task(_work: _Work.start(priority, true, now: true, operation))
    }
}
extension Task where Failure == any Error {
    @discardableResult init(name: String? = nil, executorPreference: (any TaskExecutor)?, priority: TaskPriority? = nil, operation: sending @escaping () async throws -> Success) {
        _work = _Work.start(priority, true, on: executorPreference, operation)
    }
    @discardableResult static func detached(name: String? = nil, executorPreference: (any TaskExecutor)?, priority: TaskPriority? = nil, operation: sending @escaping () async throws -> Success) -> Task<Success, any Error> {
        return Task(_work: _Work.start(priority, false, on: executorPreference, operation))
    }
    @discardableResult init(name: String? = nil, priority: TaskPriority? = nil, @_inheritActorContext @_implicitSelfCapture operation: sending @escaping @isolated(any) () async throws -> Success) {
        _work = _Work.start(priority, true, operation)
    }
    @discardableResult static func detached(name: String? = nil, priority: TaskPriority? = nil, operation: sending @escaping @isolated(any) () async throws -> Success) -> Task<Success, any Error> {
        return Task(_work: _Work.start(priority, false, operation))
    }
    @discardableResult static func immediate(name: String? = nil, priority: TaskPriority? = nil, @_inheritActorContext @_implicitSelfCapture operation: sending @escaping @isolated(any) () async throws -> Success) -> Task<Success, any Error> {
        return Task(_work: _Work.start(priority, true, now: true, operation))
    }
}
extension Task where Success == Never, Failure == Never {
    static var isCancelled: Bool { return _currentJob()?.cancelled ?? false }
    static var currentPriority: TaskPriority { return _currentJob()?.priority ?? .userInitiated }
    static var basePriority: TaskPriority? { return _currentJob()?.priority }
    static func checkCancellation() throws { if _currentJob()?.cancelled ?? false { throw CancellationError() } }
    static func yield() async { if _Tasks.chosen && _Tasks.takeTurns(nil) { _ = _Tasks.takeTurns(_currentJob()); return }; _giveMain(); _yieldStack(); _goOn() }
    static func sleep(nanoseconds duration: UInt64) async throws { try _sleep(_now(0) + duration) }
    static func sleep(_ duration: UInt64) async { try? _sleep(_now(0) + duration) }
    static func sleep<C: Clock>(until deadline: C.Instant, tolerance: C.Instant.Duration? = nil, clock: C = ContinuousClock()) async throws { try await clock.sleep(until: deadline, tolerance: tolerance) }
    static func sleep<C: Clock>(for duration: C.Instant.Duration, tolerance: C.Instant.Duration? = nil, clock: C = ContinuousClock()) async throws {
        try await clock.sleep(until: clock.now.advanced(by: duration), tolerance: tolerance)
    }
}
func _sleep(_ until: UInt64) throws {
    let me = _currentStack()
    let job = _currentJob()
    while _now(0) < until {
        if job?.cancelled ?? false { throw CancellationError() }
        job?.sleeping = me
        _wakeAt(me, until)
        _waits()
        job?.sleeping = 0
    }
    if job?.cancelled ?? false { throw CancellationError() }
}

struct UnsafeCurrentTask { 
    let _job: _Job
    var isCancelled: Bool { return _job.cancelled }
    var priority: TaskPriority { return _job.priority }
    func cancel() { _job.cancel() }
    var unownedTaskExecutor: UnownedTaskExecutor? { return _job.executor.map { UnownedTaskExecutor($0) } }
}
// What is done here, and by the tasks of a group or `async let` that it begins, is done where that executor says.
func withTaskExecutorPreference<T, Failure: Error>(_ taskExecutor: (any TaskExecutor)?, isolation: isolated (any Actor)? = #isolation, operation: () async throws(Failure) -> T) async throws(Failure) -> T {
    guard let taskExecutor, let job = _currentJob() else { return try await operation() }
    let was = job.executor
    job.executor = taskExecutor
    _Tasks.chosen = true
    defer { job.executor = was }
    return try await operation()
}
func withUnsafeCurrentTask<T>(body: (UnsafeCurrentTask?) throws -> T) rethrows -> T { return try body(_currentJob().map { UnsafeCurrentTask(_job: $0) }) }

func withTaskCancellationHandler<T>(operation: () async throws -> T, onCancel handler: @Sendable () -> Void, isolation: isolated (any Actor)? = #isolation) async rethrows -> T {
    guard let job = _currentJob() else { return try await operation() }
    if job.cancelled {
        handler()
        return try await operation()
    }
    let id = job.number()
    job.handlers[id] = withoutActuallyEscaping(handler) { $0 }
    defer { job.drop(id) }
    return try await operation()
}

// ---- async let ----

// What `async let` makes: it starts at once, and is waited for where it is used and at the end of its scope.
final class _AsyncLet<T> {
    let work: _Work<T>
    init(_ body: @escaping () async throws -> T) {
        work = _Work.start(nil, true, on: _currentJob()?.executor, body)
        if let job = _currentJob() { job.children.append((job.number(), work)) }
    }
    nonisolated(nonsending) func value() async throws -> T {
        work.wait()
        return try work.result!.get()
    }
    nonisolated(nonsending) func end() async {
        if !work.done { work.cancel(); work.wait() }
        if let job = _currentJob() { job.children.removeAll(where: { $0.job === work }) }
    }
}

// ---- groups ----

final class _Group<Child> {
    var running: [_Job] = []
    var finished: [Result<Child, any Error>] = []
    var waiter = 0
    var cancelled = false
    var discards = false
    var failure: (any Error)?
    let parent = _currentJob(), number = _currentJob()?.number() ?? 0
    func add(_ priority: TaskPriority?, on executor: (any TaskExecutor)? = nil, _ operation: @escaping () async throws -> Child) {
        let work = _Work<Child>.start(priority, true, on: executor ?? parent?.executor, operation)
        if cancelled || (parent?.cancelled ?? false) { work.cancel() }
        running.append(work)
        parent?.children.append((number, work))
        let me = self
        work.ends.append {
            me.running.removeAll(where: { $0 === work })
            me.parent?.children.removeAll(where: { $0.job === work })
            if me.discards {
                if case .failure(let error) = work.result!, me.failure == nil { me.failure = error; me.cancel() }
            } else {
                me.finished.append(work.result!)
            }
            if me.waiter != 0 {
                let one = me.waiter
                me.waiter = 0
                _rouse(one)
            }
        }
    }
    func next() -> Result<Child, any Error>? {
        while finished.isEmpty {
            if running.isEmpty { return nil }
            waiter = _currentStack()
            _waits()
        }
        return finished.removeFirst()
    }
    func cancel() {
        cancelled = true
        for one in running { one.cancel() }
    }
    func drain() async {
        while !running.isEmpty {
            waiter = _currentStack()
            _waits()
        }
        finished = []
    }
}
struct TaskGroup<ChildTaskResult: Sendable>: AsyncSequence {
    typealias Element = ChildTaskResult
    typealias Failure = Never
    let _group: _Group<ChildTaskResult>
    mutating func addTask(name: String? = nil, priority: TaskPriority? = nil, operation: sending @escaping @isolated(any) () async -> ChildTaskResult) { _group.add(priority, operation) }
    mutating func addTask(name: String? = nil, executorPreference: (any TaskExecutor)?, priority: TaskPriority? = nil, operation: sending @escaping () async -> ChildTaskResult) { _group.add(priority, on: executorPreference, operation) }
    mutating func addTaskUnlessCancelled(name: String? = nil, executorPreference: (any TaskExecutor)?, priority: TaskPriority? = nil, operation: sending @escaping () async -> ChildTaskResult) -> Bool {
        if isCancelled { return false }
        _group.add(priority, on: executorPreference, operation)
        return true
    }
    mutating func addTaskUnlessCancelled(name: String? = nil, priority: TaskPriority? = nil, operation: sending @escaping @isolated(any) () async -> ChildTaskResult) -> Bool {
        if isCancelled { return false }
        _group.add(priority, operation)
        return true
    }
    mutating func next(isolation: isolated (any Actor)? = #isolation) async -> ChildTaskResult? {
        guard let one = _group.next() else { return nil }
        return try! one.get()
    }
    mutating func waitForAll(isolation: isolated (any Actor)? = #isolation) async { await _group.drain() }
    var isEmpty: Bool { return _group.running.isEmpty && _group.finished.isEmpty }
    func cancelAll() { _group.cancel() }
    var isCancelled: Bool { return _group.cancelled || (_group.parent?.cancelled ?? false) }
    struct AsyncIterator: AsyncIteratorProtocol {
        typealias Element = ChildTaskResult
        let _group: _Group<ChildTaskResult>
        mutating func next() async -> ChildTaskResult? {
            guard let one = _group.next() else { return nil }
            return try! one.get()
        }
    }
    func makeAsyncIterator() -> AsyncIterator { return AsyncIterator(_group: _group) }
}
struct ThrowingTaskGroup<ChildTaskResult: Sendable, Failure: Error>: AsyncSequence {
    typealias Element = ChildTaskResult
    let _group: _Group<ChildTaskResult>
    mutating func addTask(name: String? = nil, priority: TaskPriority? = nil, operation: sending @escaping @isolated(any) () async throws -> ChildTaskResult) { _group.add(priority, operation) }
    mutating func addTask(name: String? = nil, executorPreference: (any TaskExecutor)?, priority: TaskPriority? = nil, operation: sending @escaping () async throws -> ChildTaskResult) { _group.add(priority, on: executorPreference, operation) }
    mutating func addTaskUnlessCancelled(name: String? = nil, executorPreference: (any TaskExecutor)?, priority: TaskPriority? = nil, operation: sending @escaping () async throws -> ChildTaskResult) -> Bool {
        if isCancelled { return false }
        _group.add(priority, on: executorPreference, operation)
        return true
    }
    mutating func addTaskUnlessCancelled(name: String? = nil, priority: TaskPriority? = nil, operation: sending @escaping @isolated(any) () async throws -> ChildTaskResult) -> Bool {
        if isCancelled { return false }
        _group.add(priority, operation)
        return true
    }
    mutating func next(isolation: isolated (any Actor)? = #isolation) async throws -> ChildTaskResult? {
        guard let one = _group.next() else { return nil }
        return try one.get()
    }
    mutating func nextResult(isolation: isolated (any Actor)? = #isolation) async -> Result<ChildTaskResult, Failure>? {
        guard let one = _group.next() else { return nil }
        return one.mapError { $0 as! Failure }
    }
    mutating func waitForAll(isolation: isolated (any Actor)? = #isolation) async throws {
        while let one = _group.next() { _ = try one.get() }
    }
    var isEmpty: Bool { return _group.running.isEmpty && _group.finished.isEmpty }
    func cancelAll() { _group.cancel() }
    var isCancelled: Bool { return _group.cancelled || (_group.parent?.cancelled ?? false) }
    struct AsyncIterator: AsyncIteratorProtocol {
        typealias Element = ChildTaskResult
        let _group: _Group<ChildTaskResult>
        mutating func next() async throws(Failure) -> ChildTaskResult? {
            guard let one = _group.next() else { return nil }
            switch one {
            case .success(let value): return value
            case .failure(let error): throw error as! Failure
            }
        }
    }
    func makeAsyncIterator() -> AsyncIterator { return AsyncIterator(_group: _group) }
}
struct DiscardingTaskGroup {
    let _group: _Group<Void>
    mutating func addTask(name: String? = nil, priority: TaskPriority? = nil, operation: sending @escaping @isolated(any) () async -> Void) { _group.add(priority, operation) }
    mutating func addTask(name: String? = nil, executorPreference: (any TaskExecutor)?, priority: TaskPriority? = nil, operation: sending @escaping () async -> Void) { _group.add(priority, on: executorPreference, operation) }
    var isEmpty: Bool { return _group.running.isEmpty }
    func cancelAll() { _group.cancel() }
    var isCancelled: Bool { return _group.cancelled || (_group.parent?.cancelled ?? false) }
}
struct ThrowingDiscardingTaskGroup<Failure: Error> {
    let _group: _Group<Void>
    mutating func addTask(name: String? = nil, priority: TaskPriority? = nil, operation: sending @escaping @isolated(any) () async throws -> Void) { _group.add(priority, operation) }
    mutating func addTask(name: String? = nil, executorPreference: (any TaskExecutor)?, priority: TaskPriority? = nil, operation: sending @escaping () async throws -> Void) { _group.add(priority, on: executorPreference, operation) }
    var isEmpty: Bool { return _group.running.isEmpty }
    func cancelAll() { _group.cancel() }
    var isCancelled: Bool { return _group.cancelled || (_group.parent?.cancelled ?? false) }
}
func withTaskGroup<ChildTaskResult, GroupResult>(of childTaskResultType: ChildTaskResult.Type = ChildTaskResult.self, returning returnType: GroupResult.Type = GroupResult.self, isolation: isolated (any Actor)? = #isolation, body: (inout TaskGroup<ChildTaskResult>) async -> GroupResult) async -> GroupResult {
    var group = TaskGroup<ChildTaskResult>(_group: _Group())
    let out = await body(&group)
    await group._group.drain()
    return out
}
func withThrowingTaskGroup<ChildTaskResult, GroupResult>(of childTaskResultType: ChildTaskResult.Type = ChildTaskResult.self, returning returnType: GroupResult.Type = GroupResult.self, isolation: isolated (any Actor)? = #isolation, body: (inout ThrowingTaskGroup<ChildTaskResult, any Error>) async throws -> GroupResult) async rethrows -> GroupResult {
    var group = ThrowingTaskGroup<ChildTaskResult, any Error>(_group: _Group())
    do {
        let out = try await body(&group)
        await group._group.drain()
        return out
    } catch {
        group._group.cancel()
        await group._group.drain()
        throw error
    }
}
func withDiscardingTaskGroup<GroupResult>(returning returnType: GroupResult.Type = GroupResult.self, isolation: isolated (any Actor)? = #isolation, body: (inout DiscardingTaskGroup) async -> GroupResult) async -> GroupResult {
    var group = DiscardingTaskGroup(_group: _Group())
    group._group.discards = true
    let out = await body(&group)
    await group._group.drain()
    return out
}
func withThrowingDiscardingTaskGroup<GroupResult>(returning returnType: GroupResult.Type = GroupResult.self, isolation: isolated (any Actor)? = #isolation, body: (inout ThrowingDiscardingTaskGroup<any Error>) async throws -> GroupResult) async throws -> GroupResult {
    var group = ThrowingDiscardingTaskGroup<any Error>(_group: _Group())
    group._group.discards = true
    do {
        let out = try await body(&group)
        await group._group.drain()
        if let error = group._group.failure { throw error }
        return out
    } catch {
        group._group.cancel()
        await group._group.drain()
        throw error
    }
}

// ---- continuations ----

final class _Resumer<T> {
    var result: Result<T, any Error>?
    var stack = 0
    var used = false
    init() {}
    func resume(_ value: Result<T, any Error>) {
        if used { fatalError("SWIFT TASK CONTINUATION MISUSE: tried to resume its continuation more than once") }
        used = true
        result = value
        if stack != 0 { _rouse(stack) }
    }
    func wait() -> Result<T, any Error> {
        if result == nil {
            stack = _currentStack()
            while result == nil { _waits() }
        }
        return result!
    }
}
struct CheckedContinuation<T, E: Error>: Sendable {
    let _resumer: _Resumer<T>
    func resume(returning value: sending T) { _resumer.resume(.success(value)) }
    func resume(throwing error: E) { _resumer.resume(.failure(error)) }
    func resume(with result: sending Result<T, E>) {
        switch result {
        case .success(let value): _resumer.resume(.success(value))
        case .failure(let error): _resumer.resume(.failure(error))
        }
    }
}
extension CheckedContinuation where E == any Error {
    func resume<Er: Error>(with result: sending Result<T, Er>) { _resumer.resume(result.mapError { $0 }) }
}
extension CheckedContinuation where T == Void {
    func resume() { _resumer.resume(.success(())) }
}
typealias UnsafeContinuation<T, E: Error> = CheckedContinuation<T, E>
func withCheckedContinuation<T>(isolation: isolated (any Actor)? = #isolation, function: String = #function, _ body: (CheckedContinuation<T, Never>) -> Void) async -> T {
    let one = _Resumer<T>()
    body(CheckedContinuation(_resumer: one))
    return try! one.wait().get()
}
func withCheckedThrowingContinuation<T>(isolation: isolated (any Actor)? = #isolation, function: String = #function, _ body: (CheckedContinuation<T, any Error>) -> Void) async throws -> T {
    let one = _Resumer<T>()
    body(CheckedContinuation(_resumer: one))
    return try one.wait().get()
}
func withUnsafeContinuation<T>(isolation: isolated (any Actor)? = #isolation, _ body: (UnsafeContinuation<T, Never>) -> Void) async -> T {
    let one = _Resumer<T>()
    body(UnsafeContinuation(_resumer: one))
    return try! one.wait().get()
}
func withUnsafeThrowingContinuation<T>(isolation: isolated (any Actor)? = #isolation, _ body: (UnsafeContinuation<T, any Error>) -> Void) async throws -> T {
    let one = _Resumer<T>()
    body(UnsafeContinuation(_resumer: one))
    return try one.wait().get()
}

// ---- actors ----

// A piece of work that whoever it is given to runs.
struct JobPriority: RawRepresentable, Sendable, Equatable, Hashable, Comparable {
    var rawValue: UInt8
    init(rawValue: UInt8) { self.rawValue = rawValue }
    static func < (a: JobPriority, b: JobPriority) -> Bool { return a.rawValue < b.rawValue }
}
struct UnownedJob: @unchecked Sendable, CustomStringConvertible {
    final class Work { var turns: [() -> Void] = [] }
    // Nobody but who runs it lets it go: a program may keep it as a pointer. All turns of a task are the same one.
    let _work: Unmanaged<Work>
    init(of job: _Job? = nil, _run: @escaping () -> Void) {
        let work = job?.work ?? Work()
        work.turns.append(_run)
        _work = .passRetained(work)
    }
    init(_ job: consuming ExecutorJob) { _work = job._job._work }
    func _run() { let turn = _work.takeRetainedValue().turns.removeFirst(); turn() }
    var priority: JobPriority { return JobPriority(rawValue: 25) }
    var description: String { return "UnownedJob" }
    func runSynchronously(on executor: UnownedSerialExecutor) { _run() }
    func runSynchronously(on executor: UnownedTaskExecutor) { _run() }
    func runSynchronously(isolatedTo serialExecutor: UnownedSerialExecutor, taskExecutor: UnownedTaskExecutor) { _run() }
    func _runSynchronously(on executor: UnownedSerialExecutor) { _run() }
}
struct ExecutorJob: Sendable, ~Copyable {
    let _job: UnownedJob
    init(_ job: UnownedJob) { _job = job }
    var priority: JobPriority { return JobPriority(rawValue: 25) }
    var description: String { return "ExecutorJob" }
    consuming func runSynchronously(on executor: UnownedSerialExecutor) { _job._run() }
    consuming func runSynchronously(on executor: UnownedTaskExecutor) { _job._run() }
    consuming func runSynchronously(isolatedTo serialExecutor: UnownedSerialExecutor, taskExecutor: UnownedTaskExecutor) { _job._run() }
}
@_silgen_name("swift_job_run") func _runJob(_ job: UnownedJob, _ executor: UnownedSerialExecutor) { job._run() }
typealias Job = ExecutorJob

protocol Executor: AnyObject, Sendable {
    func enqueue(_ job: UnownedJob)
    func enqueue(_ job: consuming ExecutorJob)
}
extension Executor {
    func enqueue(_ job: UnownedJob) { enqueue(ExecutorJob(job)) }
    func enqueue(_ job: consuming ExecutorJob) { enqueue(UnownedJob(job)) }
}
protocol SerialExecutor: Executor {
    func asUnownedSerialExecutor() -> UnownedSerialExecutor
    func isSameExclusiveExecutionContext(other: Self) -> Bool
    func isIsolatingCurrentContext() -> Bool?
    func checkIsolated()
}
extension SerialExecutor {
    func asUnownedSerialExecutor() -> UnownedSerialExecutor { return UnownedSerialExecutor(ordinary: self) }
    func isSameExclusiveExecutionContext(other: Self) -> Bool { return self === other }
    func isIsolatingCurrentContext() -> Bool? { return nil }
    func checkIsolated() { fatalError("Unexpected isolation context, expected to be executing on \(Self.self)") }
    func assertIsolated(_ message: @autoclosure () -> String = String(), file: StaticString = #fileID, line: UInt = #line) { preconditionIsolated() }
    func preconditionIsolated(_ message: @autoclosure () -> String = String(), file: StaticString = #fileID, line: UInt = #line) {
        if _Actors.hosts[_serial()]?.executor !== self, isIsolatingCurrentContext() != true { checkIsolated() }
    }
}
protocol TaskExecutor: Executor {
    func asUnownedTaskExecutor() -> UnownedTaskExecutor
}
extension TaskExecutor {
    func asUnownedTaskExecutor() -> UnownedTaskExecutor { return UnownedTaskExecutor(ordinary: self) }
}
struct UnownedSerialExecutor: Sendable {
    unowned(unsafe) let _executor: AnyObject?
    init() { _executor = nil }
    init(_of actor: AnyObject) { _executor = actor }
    init<E: SerialExecutor>(ordinary executor: E) { _executor = executor }
    init<E: SerialExecutor>(complexEquality executor: E) { _executor = executor }
}
struct UnownedTaskExecutor: Sendable {
    unowned(unsafe) let _executor: AnyObject?
    init<E: TaskExecutor>(ordinary executor: E) { _executor = executor }
    init<E: TaskExecutor>(_ executor: E) { _executor = executor }
}
protocol Actor: AnyObject, Sendable { nonisolated var unownedExecutor: UnownedSerialExecutor { get } }
extension Actor {
    nonisolated var unownedExecutor: UnownedSerialExecutor { return UnownedSerialExecutor(_of: self) }
    nonisolated func assumeIsolated<T>(_ operation: (isolated Self) throws -> T, file: StaticString = #fileID, line: UInt = #line) rethrows -> T {
        // Who asks knows that it is there; the type of what it gives doesn't.
        _isHere()
        return try withoutActuallyEscaping(operation) { try unsafeBitCast($0, to: ((Self) throws -> T).self)(self) }
    }
    nonisolated func assertIsolated(_ message: @autoclosure () -> String = String(), file: StaticString = #fileID, line: UInt = #line) { _isHere() }
    nonisolated func preconditionIsolated(_ message: @autoclosure () -> String = String(), file: StaticString = #fileID, line: UInt = #line) { _isHere() }
    // An executor of its own says it: that of a queue knows who is on the queue without having come to the actor.
    nonisolated func _isHere() {
        if _actorHere() == unsafeBitCast(self, to: Int.self) || self is MainActor && _onMain() { return }
        if let host = _Actors.host(self) as? any Actor { return host._isHere() }
        guard let e = _Actors.executor(self) else { fatalError("Incorrect actor executor assumption; Expected same executor as \(self).") }
        if _Actors.hosts[_serial()]?.executor !== e, e.isIsolatingCurrentContext() != true { e.checkIsolated() }
    }
}
typealias AnyActor = Actor
protocol GlobalActor {
    associatedtype ActorType: Actor
    static var shared: ActorType { get }
}
extension GlobalActor {
    nonisolated static func assertIsolated(_ message: @autoclosure () -> String = String(), file: StaticString = #fileID, line: UInt = #line) { shared.assertIsolated(message(), file: file, line: line) }
    nonisolated static func preconditionIsolated(_ message: @autoclosure () -> String = String(), file: StaticString = #fileID, line: UInt = #line) { shared.preconditionIsolated(message(), file: file, line: line) }
}
@globalActor final actor MainActor: GlobalActor {
    static let shared = MainActor()
    init() {}
    nonisolated func enqueue(_ job: UnownedJob) {
        if _Hook.asks { _Hook.isMain = true; return }
        Task { @MainActor in job._run() }
    }
    nonisolated static func run<T: Sendable>(resultType: T.Type = T.self, body: @MainActor @Sendable () throws -> T) async rethrows -> T { _giveMain(); return try await body() }
    nonisolated static func assumeIsolated<T: Sendable>(_ operation: @MainActor () throws -> T, file: StaticString = #fileID, line: UInt = #line) rethrows -> T {
        if !_onMain() { fatalError("Incorrect actor executor assumption; expected 'MainActor' executor.", file: file, line: line) }
        return try withoutActuallyEscaping(operation) { try unsafeBitCast($0, to: (() throws -> T).self)() }
    }
    nonisolated static func assertIsolated(_ message: @autoclosure () -> String = String(), file: StaticString = #fileID, line: UInt = #line) { preconditionIsolated(message(), file: file, line: line) }
    nonisolated static func preconditionIsolated(_ message: @autoclosure () -> String = String(), file: StaticString = #fileID, line: UInt = #line) {
        if !_onMain() { fatalError("Incorrect actor executor assumption; Expected 'MainActor' executor. \(message())", file: file, line: line) }
    }
}

@propertyWrapper final class TaskLocal<Value: Sendable>: Sendable, CustomStringConvertible {
    let _default: Value
    init(wrappedValue: Value) { _default = wrappedValue }
    var wrappedValue: Value {
        if let kept = _currentJob()?.locals[ObjectIdentifier(self)] { return kept as! Value }
        return _default
    }
    var projectedValue: TaskLocal<Value> { return self }
    func get() -> Value { return wrappedValue }
    @discardableResult func withValue<R>(_ value: Value, operation: () async throws -> R, isolation: isolated (any Actor)? = #isolation, file: String = #fileID, line: UInt = #line) async rethrows -> R {
        let job = _currentJob() ?? _Job()
        let mine = _currentJob() == nil
        if mine { _setJob(job) }
        let key = ObjectIdentifier(self)
        let old = job.locals[key]
        job.locals[key] = value
        defer { job.locals[key] = old; if mine { _setJob(nil) } }
        return try await operation()
    }
    @discardableResult func withValue<R>(_ value: Value, operation: () throws -> R, file: String = #fileID, line: UInt = #line) rethrows -> R {
        let job = _currentJob() ?? _Job()
        let mine = _currentJob() == nil
        if mine { _setJob(job) }
        let key = ObjectIdentifier(self)
        let old = job.locals[key]
        job.locals[key] = value
        defer { job.locals[key] = old; if mine { _setJob(nil) } }
        return try operation()
    }
    var description: String { return "\(Self.self)(defaultValue: \(_default))" }
}

// ---- sequences over time ----

protocol AsyncIteratorProtocol<Element, Failure> {
    associatedtype Element
    associatedtype Failure: Error = any Error
    mutating func next() async throws -> Element?
    mutating func next(isolation actor: isolated (any Actor)?) async throws(Failure) -> Element?
}
extension AsyncIteratorProtocol {
    // Of the two, a type has one of its own.
    mutating func next() async throws -> Element? { return try await next(isolation: nil) }
    mutating func next(isolation actor: isolated (any Actor)?) async throws(Failure) -> Element? {
        do { return try await next() } catch { throw error as! Failure }
    }
}
protocol AsyncSequence<Element, Failure> {
    associatedtype AsyncIterator: AsyncIteratorProtocol where AsyncIterator.Element == Element
    associatedtype Element
    associatedtype Failure: Error = AsyncIterator.Failure where AsyncIterator.Failure == Failure
    func makeAsyncIterator() -> AsyncIterator
}
extension AsyncSequence {
    func map<T>(_ transform: @escaping (Element) async -> T) -> AsyncMapSequence<Self, T> { return AsyncMapSequence(_base: self, _transform: transform) }
    func map<T>(_ transform: @escaping (Element) async throws -> T) -> AsyncThrowingMapSequence<Self, T> { return AsyncThrowingMapSequence(_base: self, _transform: transform) }
    func filter(_ isIncluded: @escaping (Element) async -> Bool) -> AsyncFilterSequence<Self> { return AsyncFilterSequence(_base: self, _isIncluded: isIncluded) }
    func compactMap<T>(_ transform: @escaping (Element) async -> T?) -> AsyncCompactMapSequence<Self, T> { return AsyncCompactMapSequence(_base: self, _transform: transform) }
    func prefix(_ count: Int) -> AsyncPrefixSequence<Self> { return AsyncPrefixSequence(_base: self, _count: count) }
    func dropFirst(_ count: Int = 1) -> AsyncDropFirstSequence<Self> { return AsyncDropFirstSequence(_base: self, _count: count) }
    func reduce<R>(_ initialResult: R, _ nextPartialResult: (R, Element) async throws -> R) async rethrows -> R {
        var out = initialResult
        var it = makeAsyncIterator()
        while let one = try await it.next() { out = try await nextPartialResult(out, one) }
        return out
    }
    func reduce<R>(into initialResult: R, _ update: (inout R, Element) async throws -> Void) async rethrows -> R {
        var out = initialResult
        var it = makeAsyncIterator()
        while let one = try await it.next() { try await update(&out, one) }
        return out
    }
    func contains(where predicate: (Element) async throws -> Bool) async rethrows -> Bool {
        var it = makeAsyncIterator()
        while let one = try await it.next() { if try await predicate(one) { return true } }
        return false
    }
    func allSatisfy(_ predicate: (Element) async throws -> Bool) async rethrows -> Bool {
        var it = makeAsyncIterator()
        while let one = try await it.next() { if try await !predicate(one) { return false } }
        return true
    }
    func first(where predicate: (Element) async throws -> Bool) async rethrows -> Element? {
        var it = makeAsyncIterator()
        while let one = try await it.next() { if try await predicate(one) { return one } }
        return nil
    }
}
extension AsyncSequence {
    func filter(_ isIncluded: @escaping (Element) async throws -> Bool) -> AsyncThrowingFilterSequence<Self> { return AsyncThrowingFilterSequence(_base: self, _isIncluded: isIncluded) }
    func compactMap<T>(_ transform: @escaping (Element) async throws -> T?) -> AsyncThrowingCompactMapSequence<Self, T> { return AsyncThrowingCompactMapSequence(_base: self, _transform: transform) }
    func prefix(while predicate: @escaping (Element) async -> Bool) -> AsyncPrefixWhileSequence<Self> { return AsyncPrefixWhileSequence(_base: self, _predicate: predicate) }
    func prefix(while predicate: @escaping (Element) async throws -> Bool) -> AsyncThrowingPrefixWhileSequence<Self> { return AsyncThrowingPrefixWhileSequence(_base: self, _predicate: predicate) }
    func drop(while predicate: @escaping (Element) async -> Bool) -> AsyncDropWhileSequence<Self> { return AsyncDropWhileSequence(_base: self, _predicate: predicate) }
    func drop(while predicate: @escaping (Element) async throws -> Bool) -> AsyncThrowingDropWhileSequence<Self> { return AsyncThrowingDropWhileSequence(_base: self, _predicate: predicate) }
    // What the two fail with together has to be said by one of them.
    func flatMap<S: AsyncSequence>(_ transform: @escaping (Element) async -> S) -> AsyncFlatMapSequence<Self, S> where S.Failure == Failure { return AsyncFlatMapSequence(_base: self, _transform: transform) }
    func flatMap<S: AsyncSequence>(_ transform: @escaping (Element) async -> S) -> AsyncFlatMapSequence<Self, S> where S.Failure == Never { return AsyncFlatMapSequence(_base: self, _transform: transform) }
    func flatMap<S: AsyncSequence>(_ transform: @escaping (Element) async -> S) -> AsyncFlatMapSequence<Self, S> where S.Failure == Never, Failure == Never { return AsyncFlatMapSequence(_base: self, _transform: transform) }
    func flatMap<S: AsyncSequence>(_ transform: @escaping (Element) async throws -> S) -> AsyncThrowingFlatMapSequence<Self, S> { return AsyncThrowingFlatMapSequence(_base: self, _transform: transform) }
    func min(by areInIncreasingOrder: (Element, Element) async throws -> Bool) async rethrows -> Element? {
        var it = makeAsyncIterator()
        guard var out = try await it.next() else { return nil }
        while let one = try await it.next() { if try await areInIncreasingOrder(one, out) { out = one } }
        return out
    }
    func max(by areInIncreasingOrder: (Element, Element) async throws -> Bool) async rethrows -> Element? {
        var it = makeAsyncIterator()
        guard var out = try await it.next() else { return nil }
        while let one = try await it.next() { if try await areInIncreasingOrder(out, one) { out = one } }
        return out
    }
}
extension AsyncSequence where Element: Equatable {
    func contains(_ search: Element) async rethrows -> Bool {
        var it = makeAsyncIterator()
        while let one = try await it.next() { if one == search { return true } }
        return false
    }
}
extension AsyncSequence where Element: Comparable {
    func min() async rethrows -> Element? { return try await min(by: <) }
    func max() async rethrows -> Element? { return try await max(by: <) }
}
struct AsyncMapSequence<Base: AsyncSequence, Transformed>: AsyncSequence {
    typealias Element = Transformed
    typealias Failure = Base.Failure
    let _base: Base
    let _transform: (Base.Element) async -> Transformed
    struct Iterator: AsyncIteratorProtocol {
        typealias Element = Transformed
        typealias Failure = Base.Failure
        var _base: Base.AsyncIterator
        let _transform: (Base.Element) async -> Transformed
        mutating func next() async throws(Base.Failure) -> Transformed? {
            guard let one = try await _base.next(isolation: nil) else { return nil }
            return await _transform(one)
        }
    }
    typealias AsyncIterator = Iterator
    func makeAsyncIterator() -> Iterator { return Iterator(_base: _base.makeAsyncIterator(), _transform: _transform) }
}
struct AsyncThrowingMapSequence<Base: AsyncSequence, Transformed>: AsyncSequence {
    typealias Element = Transformed
    typealias Failure = any Error
    let _base: Base
    let _transform: (Base.Element) async throws -> Transformed
    struct Iterator: AsyncIteratorProtocol {
        typealias Element = Transformed
        typealias Failure = any Error
        var _base: Base.AsyncIterator
        let _transform: (Base.Element) async throws -> Transformed
        var _finished = false
        mutating func next() async throws -> Transformed? {
            guard !_finished, let one = try await _base.next(isolation: nil) else { return nil }
            do { return try await _transform(one) } catch { _finished = true; throw error }
        }
    }
    typealias AsyncIterator = Iterator
    func makeAsyncIterator() -> Iterator { return Iterator(_base: _base.makeAsyncIterator(), _transform: _transform) }
}
struct AsyncFilterSequence<Base: AsyncSequence>: AsyncSequence {
    typealias Element = Base.Element
    typealias Failure = Base.Failure
    let _base: Base
    let _isIncluded: (Base.Element) async -> Bool
    struct Iterator: AsyncIteratorProtocol {
        typealias Element = Base.Element
        typealias Failure = Base.Failure
        var _base: Base.AsyncIterator
        let _isIncluded: (Base.Element) async -> Bool
        mutating func next() async throws(Base.Failure) -> Base.Element? {
            while let one = try await _base.next(isolation: nil) { if await _isIncluded(one) { return one } }
            return nil
        }
    }
    typealias AsyncIterator = Iterator
    func makeAsyncIterator() -> Iterator { return Iterator(_base: _base.makeAsyncIterator(), _isIncluded: _isIncluded) }
}
struct AsyncCompactMapSequence<Base: AsyncSequence, Transformed>: AsyncSequence {
    typealias Element = Transformed
    typealias Failure = Base.Failure
    let _base: Base
    let _transform: (Base.Element) async -> Transformed?
    struct Iterator: AsyncIteratorProtocol {
        typealias Element = Transformed
        typealias Failure = Base.Failure
        var _base: Base.AsyncIterator
        let _transform: (Base.Element) async -> Transformed?
        mutating func next() async throws(Base.Failure) -> Transformed? {
            while let one = try await _base.next(isolation: nil) { if let made = await _transform(one) { return made } }
            return nil
        }
    }
    typealias AsyncIterator = Iterator
    func makeAsyncIterator() -> Iterator { return Iterator(_base: _base.makeAsyncIterator(), _transform: _transform) }
}
struct AsyncPrefixSequence<Base: AsyncSequence>: AsyncSequence {
    typealias Element = Base.Element
    typealias Failure = Base.Failure
    let _base: Base
    let _count: Int
    struct Iterator: AsyncIteratorProtocol {
        typealias Element = Base.Element
        typealias Failure = Base.Failure
        var _base: Base.AsyncIterator
        var _left: Int
        mutating func next() async throws(Base.Failure) -> Base.Element? {
            if _left <= 0 { return nil }
            _left -= 1
            return try await _base.next(isolation: nil)
        }
    }
    typealias AsyncIterator = Iterator
    func makeAsyncIterator() -> Iterator { return Iterator(_base: _base.makeAsyncIterator(), _left: _count) }
}
struct AsyncDropFirstSequence<Base: AsyncSequence>: AsyncSequence {
    typealias Element = Base.Element
    typealias Failure = Base.Failure
    let _base: Base
    let _count: Int
    struct Iterator: AsyncIteratorProtocol {
        typealias Element = Base.Element
        typealias Failure = Base.Failure
        var _base: Base.AsyncIterator
        var _left: Int
        mutating func next() async throws(Base.Failure) -> Base.Element? {
            while _left > 0 {
                _left -= 1
                if try await _base.next(isolation: nil) == nil { return nil }
            }
            return try await _base.next(isolation: nil)
        }
    }
    typealias AsyncIterator = Iterator
    func makeAsyncIterator() -> Iterator { return Iterator(_base: _base.makeAsyncIterator(), _left: _count) }
}
struct AsyncThrowingFilterSequence<Base: AsyncSequence>: AsyncSequence {
    typealias Element = Base.Element
    typealias Failure = any Error
    let _base: Base
    let _isIncluded: (Base.Element) async throws -> Bool
    struct Iterator: AsyncIteratorProtocol {
        typealias Element = Base.Element
        typealias Failure = any Error
        var _base: Base.AsyncIterator
        let _isIncluded: (Base.Element) async throws -> Bool
        var _finished = false
        mutating func next() async throws -> Base.Element? {
            while !_finished, let one = try await _base.next(isolation: nil) {
                do { if try await _isIncluded(one) { return one } } catch { _finished = true; throw error }
            }
            return nil
        }
    }
    typealias AsyncIterator = Iterator
    func makeAsyncIterator() -> Iterator { return Iterator(_base: _base.makeAsyncIterator(), _isIncluded: _isIncluded) }
}
struct AsyncThrowingCompactMapSequence<Base: AsyncSequence, Transformed>: AsyncSequence {
    typealias Element = Transformed
    typealias Failure = any Error
    let _base: Base
    let _transform: (Base.Element) async throws -> Transformed?
    struct Iterator: AsyncIteratorProtocol {
        typealias Element = Transformed
        typealias Failure = any Error
        var _base: Base.AsyncIterator
        let _transform: (Base.Element) async throws -> Transformed?
        var _finished = false
        mutating func next() async throws -> Transformed? {
            while !_finished, let one = try await _base.next(isolation: nil) {
                do { if let made = try await _transform(one) { return made } } catch { _finished = true; throw error }
            }
            return nil
        }
    }
    typealias AsyncIterator = Iterator
    func makeAsyncIterator() -> Iterator { return Iterator(_base: _base.makeAsyncIterator(), _transform: _transform) }
}
struct AsyncPrefixWhileSequence<Base: AsyncSequence>: AsyncSequence {
    typealias Element = Base.Element
    typealias Failure = Base.Failure
    let _base: Base
    let _predicate: (Base.Element) async -> Bool
    struct Iterator: AsyncIteratorProtocol {
        typealias Element = Base.Element
        typealias Failure = Base.Failure
        var _base: Base.AsyncIterator
        let _predicate: (Base.Element) async -> Bool
        var _finished = false
        mutating func next() async throws(Base.Failure) -> Base.Element? {
            if !_finished, let one = try await _base.next(isolation: nil) {
                if await _predicate(one) { return one }
                _finished = true
            }
            return nil
        }
    }
    typealias AsyncIterator = Iterator
    func makeAsyncIterator() -> Iterator { return Iterator(_base: _base.makeAsyncIterator(), _predicate: _predicate) }
}
struct AsyncDropWhileSequence<Base: AsyncSequence>: AsyncSequence {
    typealias Element = Base.Element
    typealias Failure = Base.Failure
    let _base: Base
    let _predicate: (Base.Element) async -> Bool
    struct Iterator: AsyncIteratorProtocol {
        typealias Element = Base.Element
        typealias Failure = Base.Failure
        var _base: Base.AsyncIterator
        var _predicate: ((Base.Element) async -> Bool)?
        mutating func next() async throws(Base.Failure) -> Base.Element? {
            while let predicate = _predicate {
                guard let one = try await _base.next(isolation: nil) else { return nil }
                if await !predicate(one) { _predicate = nil; return one }
            }
            return try await _base.next(isolation: nil)
        }
    }
    typealias AsyncIterator = Iterator
    func makeAsyncIterator() -> Iterator { return Iterator(_base: _base.makeAsyncIterator(), _predicate: _predicate) }
}
struct AsyncFlatMapSequence<Base: AsyncSequence, Segment: AsyncSequence>: AsyncSequence {
    typealias Element = Segment.Element
    typealias Failure = Base.Failure
    let _base: Base
    let _transform: (Base.Element) async -> Segment
    struct Iterator: AsyncIteratorProtocol {
        typealias Element = Segment.Element
        typealias Failure = Base.Failure
        var _base: Base.AsyncIterator
        let _transform: (Base.Element) async -> Segment
        var _now: Segment.AsyncIterator?
        var _finished = false
        mutating func next() async throws(Base.Failure) -> Segment.Element? {
            while !_finished {
                if _now != nil {
                    do { if let inner = try await _now!.next(isolation: nil) { return inner } } catch { _finished = true; throw error as! Base.Failure }
                    _now = nil
                }
                guard let one = try await _base.next(isolation: nil) else { _finished = true; return nil }
                _now = await _transform(one).makeAsyncIterator()
            }
            return nil
        }
    }
    typealias AsyncIterator = Iterator
    func makeAsyncIterator() -> Iterator { return Iterator(_base: _base.makeAsyncIterator(), _transform: _transform) }
}
struct AsyncThrowingPrefixWhileSequence<Base: AsyncSequence>: AsyncSequence {
    typealias Element = Base.Element
    typealias Failure = any Error
    let _base: Base
    let _predicate: (Base.Element) async throws -> Bool
    struct Iterator: AsyncIteratorProtocol {
        typealias Element = Base.Element
        typealias Failure = any Error
        var _base: Base.AsyncIterator
        let _predicate: (Base.Element) async throws -> Bool
        var _finished = false
        mutating func next() async throws -> Base.Element? {
            if !_finished, let one = try await _base.next(isolation: nil) {
                do { if try await _predicate(one) { return one } } catch { _finished = true; throw error }
                _finished = true
            }
            return nil
        }
    }
    typealias AsyncIterator = Iterator
    func makeAsyncIterator() -> Iterator { return Iterator(_base: _base.makeAsyncIterator(), _predicate: _predicate) }
}
struct AsyncThrowingDropWhileSequence<Base: AsyncSequence>: AsyncSequence {
    typealias Element = Base.Element
    typealias Failure = any Error
    let _base: Base
    let _predicate: (Base.Element) async throws -> Bool
    struct Iterator: AsyncIteratorProtocol {
        typealias Element = Base.Element
        typealias Failure = any Error
        var _base: Base.AsyncIterator
        var _predicate: ((Base.Element) async throws -> Bool)?
        var _finished = false
        mutating func next() async throws -> Base.Element? {
            while !_finished, let predicate = _predicate {
                guard let one = try await _base.next(isolation: nil) else { return nil }
                do { if try await !predicate(one) { _predicate = nil; return one } } catch { _finished = true; throw error }
            }
            if _finished { return nil }
            return try await _base.next(isolation: nil)
        }
    }
    typealias AsyncIterator = Iterator
    func makeAsyncIterator() -> Iterator { return Iterator(_base: _base.makeAsyncIterator(), _predicate: _predicate) }
}
struct AsyncThrowingFlatMapSequence<Base: AsyncSequence, Segment: AsyncSequence>: AsyncSequence {
    typealias Element = Segment.Element
    typealias Failure = any Error
    let _base: Base
    let _transform: (Base.Element) async throws -> Segment
    struct Iterator: AsyncIteratorProtocol {
        typealias Element = Segment.Element
        typealias Failure = any Error
        var _base: Base.AsyncIterator
        let _transform: (Base.Element) async throws -> Segment
        var _now: Segment.AsyncIterator?
        var _finished = false
        mutating func next() async throws -> Segment.Element? {
            while !_finished {
                if _now != nil {
                    do { if let inner = try await _now!.next(isolation: nil) { return inner } } catch { _finished = true; throw error }
                    _now = nil
                }
                guard let one = try await _base.next(isolation: nil) else { _finished = true; return nil }
                do { _now = try await _transform(one).makeAsyncIterator() } catch { _finished = true; throw error }
            }
            return nil
        }
    }
    typealias AsyncIterator = Iterator
    func makeAsyncIterator() -> Iterator { return Iterator(_base: _base.makeAsyncIterator(), _transform: _transform) }
}

final class _Stream<Element> {
    var items: [Element] = []
    var ended = false
    var failure: (any Error)?
    var waiters: [Int] = []
    var most = Int.max
    var newest = false
    var onEnd: ((Bool) -> Void)?
    // What it was given to call, as it was given
    var onTermination: Any?
    // Where nothing is put into it: what makes the next one when that is asked for, until there is none or who asks is cancelled
    var produce: (() async throws -> Element?)?
    let unfolds: Bool
    init() { unfolds = false }
    // Nobody hears that such a one is let go of.
    init(unfolding make: @escaping () async throws -> Element?, _ cancelled: (() -> Void)?) { (unfolds, ended, produce, onEnd) = (true, true, make, { _ in cancelled?() }) }
    func produced() async throws -> Element? {
        return try await withTaskCancellationHandler {
            if let make = produce, let one = try await make() { return one }
            produce = nil
            return nil
        } onCancel: {
            produce = nil
            onEnd?(true)
        }
    }
    deinit { if !ended { onEnd?(true) } }
    // 0 kept, 1 dropped, 2 ended
    func put(_ one: Element) -> (Int, Element?, Int) {
        if ended { return (2, nil, 0) }
        if items.count >= most {
            if !newest || most == 0 { wake(); return (1, one, 0) }
            let old = items.removeFirst()
            items.append(one)
            wake()
            return (1, old, 0)
        }
        items.append(one)
        wake()
        return (0, nil, most - items.count)
    }
    func end(_ error: (any Error)?, _ cancelled: Bool) {
        if ended { return }
        ended = true
        failure = error
        let call = onEnd
        onEnd = nil
        call?(cancelled)
        let all = waiters
        waiters = []
        for one in all where !_Main.calls(one) { _wake(one) }
    }
    func wake() {
        if !waiters.isEmpty { let one = waiters.removeFirst(); if !_Main.calls(one) { _wake(one) } }
    }
    func next() throws -> Element? {
        let me = _currentStack()
        let job = _currentJob()
        while items.isEmpty {
            if ended {
                if let error = failure { failure = nil; throw error }
                return nil
            }
            if job?.cancelled ?? false { end(nil, true); return nil }
            waiters.append(me)
            job?.sleeping = me
            _waits()
            job?.sleeping = 0
            waiters.removeAll(where: { $0 == me })
        }
        return items.removeFirst()
    }
}
struct AsyncStream<Element>: AsyncSequence {
    typealias Failure = Never
    let _stream: _Stream<Element>
    struct Continuation: Sendable, Hashable {
        enum Termination: Sendable, Hashable { case finished, cancelled }
        enum YieldResult { case enqueued(remaining: Int), dropped(Element), terminated }
        enum BufferingPolicy: Sendable { case unbounded, bufferingOldest(Int), bufferingNewest(Int) }
        let _stream: _Held<Element>
        @discardableResult func yield(_ value: sending Element) -> YieldResult {
            guard let one = _stream.stream else { return .terminated }
            let (how, dropped, left) = one.put(value)
            return how == 0 ? .enqueued(remaining: left) : (how == 1 ? .dropped(dropped!) : .terminated)
        }
        @discardableResult func yield(with result: sending Result<Element, Never>) -> YieldResult { return yield(result.get()) }
        @discardableResult func yield() -> YieldResult where Element == () { return yield(()) }
        func finish() { _stream.stream?.end(nil, false) }
        var onTermination: (@Sendable (Termination) -> Void)? {
            get { return _stream.stream?.onTermination as? @Sendable (Termination) -> Void }
            nonmutating set {
                _stream.stream?.onTermination = newValue
                guard let call = newValue else { _stream.stream?.onEnd = nil; return }
                _stream.stream?.onEnd = { call($0 ? .cancelled : .finished) }
            }
        }
        static func == (a: Continuation, b: Continuation) -> Bool { return a._stream === b._stream }
        func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(_stream)) }
    }
    init(_ elementType: Element.Type = Element.self, bufferingPolicy limit: Continuation.BufferingPolicy = .unbounded, _ build: (Continuation) -> Void) {
        _stream = _Stream()
        switch limit {
        case .unbounded: break
        case .bufferingOldest(let n): _stream.most = n
        case .bufferingNewest(let n): _stream.most = n; _stream.newest = true
        }
        build(Continuation(_stream: _Held(_stream)))
    }
    init(unfolding produce: @escaping () async -> Element?, onCancel: (@Sendable () -> Void)? = nil) {
        _stream = _Stream(unfolding: produce, onCancel)
    }
    static func makeStream(of elementType: Element.Type = Element.self, bufferingPolicy limit: Continuation.BufferingPolicy = .unbounded) -> (stream: AsyncStream<Element>, continuation: Continuation) {
        var kept: Continuation?
        let made = AsyncStream(elementType, bufferingPolicy: limit) { kept = $0 }
        return (stream: made, continuation: kept!)
    }
    struct Iterator: AsyncIteratorProtocol {
        typealias Failure = Never
        let _stream: _Stream<Element>
        mutating func next() async -> Element? {
            if _stream.unfolds { return try! await _stream.produced() }
            return try! _stream.next()
        }
        mutating func next(isolation actor: isolated (any Actor)?) async -> Element? { return await next() }
    }
    typealias AsyncIterator = Iterator
    func makeAsyncIterator() -> Iterator { return Iterator(_stream: _stream) }
}
// A continuation doesn't keep the one who waits: a stream that nobody has any more has ended.
final class _Held<Element> {
    weak var stream: _Stream<Element>?
    init(_ stream: _Stream<Element>) { self.stream = stream }
}
struct AsyncThrowingStream<Element, Failure: Error>: AsyncSequence {
    let _stream: _Stream<Element>
    struct Continuation: Sendable, Hashable {
        enum Termination: Sendable { case finished(Failure?), cancelled }
        enum YieldResult { case enqueued(remaining: Int), dropped(Element), terminated }
        enum BufferingPolicy: Sendable { case unbounded, bufferingOldest(Int), bufferingNewest(Int) }
        let _stream: _Held<Element>
        @discardableResult func yield(_ value: sending Element) -> YieldResult {
            guard let one = _stream.stream else { return .terminated }
            let (how, dropped, left) = one.put(value)
            return how == 0 ? .enqueued(remaining: left) : (how == 1 ? .dropped(dropped!) : .terminated)
        }
        @discardableResult func yield(with result: sending Result<Element, Failure>) -> YieldResult {
            switch result {
            case .success(let value): return yield(value)
            case .failure(let error): finish(throwing: error); return .terminated
            }
        }
        @discardableResult func yield() -> YieldResult where Element == () { return yield(()) }
        func finish(throwing error: Failure? = nil) { _stream.stream?.end(error, false) }
        var onTermination: (@Sendable (Termination) -> Void)? {
            get { return _stream.stream?.onTermination as? @Sendable (Termination) -> Void }
            nonmutating set {
                _stream.stream?.onTermination = newValue
                guard let call = newValue else { _stream.stream?.onEnd = nil; return }
                let held = _stream
                _stream.stream?.onEnd = { call($0 ? .cancelled : .finished(held.stream?.failure as? Failure)) }
            }
        }
        static func == (a: Continuation, b: Continuation) -> Bool { return a._stream === b._stream }
        func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(_stream)) }
    }
    struct Iterator: AsyncIteratorProtocol {
        let _stream: _Stream<Element>
        mutating func next() async throws -> Element? {
            if _stream.unfolds { return try await _stream.produced() }
            return try _stream.next()
        }
        mutating func next(isolation actor: isolated (any Actor)?) async throws(Failure) -> Element? {
            do { return try await next() } catch { throw error as! Failure }
        }
    }
    typealias AsyncIterator = Iterator
    func makeAsyncIterator() -> Iterator { return Iterator(_stream: _stream) }
}
extension AsyncThrowingStream where Failure == any Error {
    init(_ elementType: Element.Type = Element.self, bufferingPolicy limit: Continuation.BufferingPolicy = .unbounded, _ build: (Continuation) -> Void) {
        _stream = _Stream()
        switch limit {
        case .unbounded: break
        case .bufferingOldest(let n): _stream.most = n
        case .bufferingNewest(let n): _stream.most = n; _stream.newest = true
        }
        build(Continuation(_stream: _Held(_stream)))
    }
    init(unfolding produce: @escaping () async throws -> Element?) where Failure == any Error {
        _stream = _Stream(unfolding: produce, nil)
    }
    static func makeStream(of elementType: Element.Type = Element.self, throwing failureType: Failure.Type = Failure.self, bufferingPolicy limit: Continuation.BufferingPolicy = .unbounded) -> (stream: AsyncThrowingStream<Element, any Error>, continuation: Continuation) {
        var kept: Continuation?
        let made = AsyncThrowingStream(elementType, bufferingPolicy: limit) { kept = $0 }
        return (stream: made, continuation: kept!)
    }
}

// ---- time ----

protocol DurationProtocol: AdditiveArithmetic, Comparable, Sendable {
    static func / (lhs: Self, rhs: Int) -> Self
    static func * (lhs: Self, rhs: Int) -> Self
    static func / (lhs: Self, rhs: Self) -> Double
}
@frozen struct Duration: DurationProtocol, Hashable, Codable, CustomStringConvertible {
    // In units of 10⁻¹⁸ seconds
    let attoseconds: Int128
    init(attoseconds: Int128) { self.attoseconds = attoseconds }
    init(secondsComponent: Int64, attosecondsComponent: Int64) {
        attoseconds = Int128(secondsComponent) * 1_000_000_000_000_000_000 + Int128(attosecondsComponent)
    }
    init(_nanoseconds n: Int64) { attoseconds = Int128(n) * 1_000_000_000 }
    // Whole numbers of a unit stay what they are.
    init(_ x: Double, _unit: Int64) {
        let whole = x.rounded(.towardZero)
        let rest = ((x - whole) * Double(_unit)).rounded(.toNearestOrAwayFromZero)
        attoseconds = Int128(whole) * Int128(_unit) + Int128(rest)
    }
    init<T: BinaryInteger>(_ n: T, _unit: Int64) { attoseconds = Int128(n) * Int128(_unit) }
    var components: (seconds: Int64, attoseconds: Int64) {
        let (seconds, left) = attoseconds.quotientAndRemainder(dividingBy: 1_000_000_000_000_000_000)
        return (seconds: Int64(seconds), attoseconds: Int64(left))
    }
    var _nanoseconds: Int64 { return Int64(clamping: attoseconds / 1_000_000_000) }
    static var zero: Duration { return Duration(attoseconds: 0) }
    static func seconds<T: BinaryInteger>(_ seconds: T) -> Duration { return Duration(seconds, _unit: 1_000_000_000_000_000_000) }
    static func seconds(_ seconds: Double) -> Duration { return Duration(seconds, _unit: 1_000_000_000_000_000_000) }
    static func milliseconds<T: BinaryInteger>(_ n: T) -> Duration { return Duration(n, _unit: 1_000_000_000_000_000) }
    static func milliseconds(_ n: Double) -> Duration { return Duration(n, _unit: 1_000_000_000_000_000) }
    static func microseconds<T: BinaryInteger>(_ n: T) -> Duration { return Duration(n, _unit: 1_000_000_000_000) }
    static func microseconds(_ n: Double) -> Duration { return Duration(n, _unit: 1_000_000_000_000) }
    static func nanoseconds<T: BinaryInteger>(_ n: T) -> Duration { return Duration(n, _unit: 1_000_000_000) }
    static func nanoseconds(_ n: Double) -> Duration { return Duration(n, _unit: 1_000_000_000) }
    static func + (a: Duration, b: Duration) -> Duration { return Duration(attoseconds: a.attoseconds + b.attoseconds) }
    static func - (a: Duration, b: Duration) -> Duration { return Duration(attoseconds: a.attoseconds - b.attoseconds) }
    static func += (a: inout Duration, b: Duration) { a = a + b }
    static func -= (a: inout Duration, b: Duration) { a = a - b }
    static func * (a: Duration, n: Int) -> Duration { return Duration(attoseconds: a.attoseconds * Int128(n)) }
    static func * (a: Duration, x: Double) -> Duration { return Duration(attoseconds: Int128(Double(a.attoseconds) * x)) }
    static func * <T: BinaryInteger>(a: Duration, n: T) -> Duration { return Duration(attoseconds: a.attoseconds * Int128(n)) }
    static func / (a: Duration, n: Int) -> Duration { return Duration(attoseconds: a.attoseconds / Int128(n)) }
    static func / (a: Duration, x: Double) -> Duration { return Duration(attoseconds: Int128(Double(a.attoseconds) / x)) }
    static func / <T: BinaryInteger>(a: Duration, n: T) -> Duration { return Duration(attoseconds: a.attoseconds / Int128(n)) }
    static func / (a: Duration, b: Duration) -> Double { return Double(a.attoseconds) / Double(b.attoseconds) }
    static func *= (a: inout Duration, n: Int) { a = a * n }
    static func *= (a: inout Duration, x: Double) { a = a * x }
    static func /= (a: inout Duration, n: Int) { a = a / n }
    static func /= (a: inout Duration, x: Double) { a = a / x }
    static func == (a: Duration, b: Duration) -> Bool { return a.attoseconds == b.attoseconds }
    static func < (a: Duration, b: Duration) -> Bool { return a.attoseconds < b.attoseconds }
    func hash(into hasher: inout Hasher) { hasher.combine(attoseconds) }
    init(from decoder: any Decoder) throws {
        var c = try decoder.unkeyedContainer()
        let high = try c.decode(Int64.self), low = try c.decode(UInt64.self)
        attoseconds = Int128(high) << 64 | Int128(low)
    }
    func encode(to encoder: any Encoder) throws {
        var c = encoder.unkeyedContainer()
        try c.encode(Int64(truncatingIfNeeded: attoseconds >> 64))
        try c.encode(UInt64(truncatingIfNeeded: attoseconds))
    }
    var description: String { return "\(Double(attoseconds) / 1e18) seconds" }
}
protocol InstantProtocol<Duration>: Comparable, Hashable, Sendable {
    associatedtype Duration: DurationProtocol
    func advanced(by duration: Duration) -> Self
    func duration(to other: Self) -> Duration
}
extension InstantProtocol {
    static func + (a: Self, d: Duration) -> Self { return a.advanced(by: d) }
    static func += (a: inout Self, d: Duration) { a = a.advanced(by: d) }
    static func - (a: Self, d: Duration) -> Self { return a.advanced(by: Duration.zero - d) }
    static func -= (a: inout Self, d: Duration) { a = a - d }
    static func - (a: Self, b: Self) -> Duration { return b.duration(to: a) }
}
protocol Clock<Duration>: Sendable {
    associatedtype Duration
    associatedtype Instant: InstantProtocol where Instant.Duration == Duration
    var now: Instant { get }
    var minimumResolution: Instant.Duration { get }
    func sleep(until deadline: Instant, tolerance: Instant.Duration?) async throws
}
extension Clock {
    func measure(_ work: () throws -> Void) rethrows -> Instant.Duration {
        let start = now
        try work()
        return start.duration(to: now)
    }
    func measure(isolation: isolated (any Actor)? = #isolation, _ work: () async throws -> Void) async rethrows -> Instant.Duration {
        let start = now
        try await work()
        return start.duration(to: now)
    }
    func sleep(for duration: Instant.Duration, tolerance: Instant.Duration? = nil) async throws { try await sleep(until: now.advanced(by: duration), tolerance: tolerance) }
}
struct ContinuousClock: Clock {
    typealias Duration = Swift.Duration
    struct Instant: InstantProtocol, Codable {
        typealias Duration = Swift.Duration
        let _at: Swift.Duration
        static var now: Instant { return ContinuousClock().now }
        func advanced(by duration: Swift.Duration) -> Instant { return Instant(_at: _at + duration) }
        func duration(to other: Instant) -> Swift.Duration { return other._at - _at }
        static func < (a: Instant, b: Instant) -> Bool { return a._at < b._at }
    }
    init() {}
    static var now: Instant { return ContinuousClock().now }
    var now: Instant { return Instant(_at: Swift.Duration(_nanoseconds: Int64(_now(0)))) }
    var minimumResolution: Swift.Duration { return .nanoseconds(1) }
    func sleep(until deadline: Instant, tolerance: Swift.Duration? = nil) async throws { try _sleep(UInt64(clamping: deadline._at._nanoseconds)) }
}
struct SuspendingClock: Clock {
    typealias Duration = Swift.Duration
    struct Instant: InstantProtocol, Codable {
        typealias Duration = Swift.Duration
        let _at: Swift.Duration
        static var now: Instant { return SuspendingClock().now }
        func advanced(by duration: Swift.Duration) -> Instant { return Instant(_at: _at + duration) }
        func duration(to other: Instant) -> Swift.Duration { return other._at - _at }
        static func < (a: Instant, b: Instant) -> Bool { return a._at < b._at }
    }
    init() {}
    static var now: Instant { return SuspendingClock().now }
    var now: Instant { return Instant(_at: Swift.Duration(_nanoseconds: Int64(_now(0)))) }
    var minimumResolution: Swift.Duration { return .nanoseconds(1) }
    func sleep(until deadline: Instant, tolerance: Swift.Duration? = nil) async throws { try _sleep(UInt64(clamping: deadline._at._nanoseconds)) }
}
extension Clock where Self == ContinuousClock {
    static var continuous: ContinuousClock { return ContinuousClock() }
}
extension Clock where Self == SuspendingClock {
    static var suspending: SuspendingClock { return SuspendingClock() }
}
