// C's threads: each is a stack of its own, as Foundation's are, and only waits let others go on. What a lock holds is laid out
// as in `C/src/thread.c`, so that Swift and C may use the same one.

import Native

// MARK: Waiting

/// Who waits for something, beginning with who has waited longest; each of them is on the stack that waits. The first knows the
/// `last`, but for where `of` says which of many things it waits for, as what it is has no room for a line of its own.
private struct Waiting { var next: UnsafeMutablePointer<Waiting>?, stack: Int, told: Int, last: UnsafeMutablePointer<Waiting>?, of = 0 }
private typealias Queue = UnsafeMutablePointer<UnsafeMutablePointer<Waiting>?>

/// Waits to be told, or until a time by the clock of `_now(0)`. Who is told to look does what `begin` says first.
private func wait(in line: Queue, of: Int = 0, until: UInt64 = .max, begin: () -> Void = {}) -> Bool {
    var me = Waiting(next: nil, stack: _currentStack(), told: 0, last: nil, of: of)
    return withUnsafeMutablePointer(to: &me) { me in
        if let first = line.pointee {
            var at = first.pointee.last ?? first
            while let one = at.pointee.next { at = one }
            at.pointee.next = me
            if first.pointee.last != nil { first.pointee.last = me }
        } else {
            line.pointee = me
            if of == 0 { me.pointee.last = me }
        }
        begin()
        if until != .max { _wakeAt(me.pointee.stack, until) }
        while me.pointee.told == 0 {
            _park()
            if until != .max && me.pointee.told == 0 && _now(0) >= until { break }
        }
        if until != .max { _wakeAt(me.pointee.stack, 0) }
        if me.pointee.told != 0 { return true }
        if line.pointee == me { leave(line); return false }
        let first = line.pointee!
        var at = first
        while let one = at.pointee.next, one != me { at = one }
        at.pointee.next = me.pointee.next
        if first.pointee.last == me { first.pointee.last = at }
        return false
    }
}
/// The first of a line goes, or the one in the middle of a line that is for many things.
@discardableResult private func leave(_ line: Queue) -> UnsafeMutablePointer<Waiting> {
    let one = line.pointee!
    line.pointee = one.pointee.next
    if let next = one.pointee.next, one.pointee.last != nil { next.pointee.last = one.pointee.last }
    return one
}
private func next(_ one: UnsafeMutablePointer<Waiting>) -> Queue { return UnsafeMutableRawPointer(one).assumingMemoryBound(to: UnsafeMutablePointer<Waiting>?.self) }
/// Tells the first that waits, or all.
private func tell(_ line: Queue, all: Bool = false) {
    repeat {
        if line.pointee == nil { return }
        let one = leave(line)
        one.pointee.told = 1
        _wake(one.pointee.stack)
    } while all
}
/// Where the queue of a lock is in it
private func queue<T>(_ of: UnsafeMutablePointer<T>, _ at: Int) -> Queue { return (UnsafeMutableRawPointer(of) + at).assumingMemoryBound(to: UnsafeMutablePointer<Waiting>?.self) }

// MARK: Threads

private typealias Kilobyte = (_Text256, _Text256, _Text256, _Text256)
/// Nothing is at where one points: it stands for a number.
@_foreign public struct _opaque_pthread_t {
    public var __sig: Int, __cleanup_stack: UnsafeMutableRawPointer?
    private var room: (Kilobyte, Kilobyte, Kilobyte, Kilobyte, Kilobyte, Kilobyte, Kilobyte, _Text256, _Text256, _Text256)
    private var rest: (Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int)
}
public typealias pthread_t = UnsafeMutablePointer<_opaque_pthread_t>
private final class Running {
    static var all: [Int: Running] = [:]
    /// What the main thread, and those of Foundation, are called
    static var names: [Int: String] = [:]
    static var qos: [Int: (UInt32, Int32)] = [:]
    var name = "", over = false, qos: UInt32 = 0, less: Int32 = 0, detached = false, result: UnsafeMutableRawPointer?
    let line = _Line()
}
private func me() -> Int { return _onMain() ? 1 : _stackSerial() }
private func number(_ thread: pthread_t!) -> Int { return Int(bitPattern: thread) }
public func pthread_self() -> pthread_t { return pthread_t(bitPattern: me())! }
public func pthread_equal(_ a: pthread_t!, _ b: pthread_t!) -> Int32 { return a == b ? 1 : 0 }
public func pthread_main_np() -> Int32 { return _onMain() ? 1 : 0 }
public func pthread_is_threaded_np() -> Int32 { return Running.all.isEmpty ? 0 : 1 }
public func pthread_mach_thread_np(_ thread: pthread_t!) -> mach_port_t { return mach_port_t(number(thread)) }
/// The main one has 1 MB on an iPhone, and the others half of one.
public func pthread_get_stacksize_np(_ thread: pthread_t!) -> Int { return _stackRoom(number(thread)) }
@discardableResult public func pthread_threadid_np(_ thread: pthread_t?, _ out: UnsafeMutablePointer<UInt64>!) -> Int32 { out.pointee = UInt64(thread.map { number($0) } ?? me()); return 0 }
@discardableResult public func pthread_create(_ out: UnsafeMutablePointer<pthread_t?>!, _ how: UnsafePointer<pthread_attr_t>!, _ body: @convention(c) (UnsafeMutableRawPointer) -> UnsafeMutableRawPointer?, _ given: UnsafeMutableRawPointer!) -> Int32 {
    if let how, how.pointee.__sig != attrSig { return EINVAL }
    let one = Running(), given = given ?? UnsafeMutableRawPointer(bitPattern: 8)!
    one.detached = how?.pointee.detached == PTHREAD_CREATE_DETACHED
    if let how { (one.qos, one.less) = (how.pointee.qos, how.pointee.less) }
    var serial = 0
    _ = _spawn({
        serial = _stackSerial()
        Running.all[serial] = one
        one.result = body(given)
        finish(one, _stackSerial())
    }, room: how?.pointee.stack ?? 0)
    // Its number is known once it is there.
    while serial == 0 { _yieldStack() }
    out.pointee = pthread_t(bitPattern: serial)
    return 0
}
private func finish(_ one: Running, _ serial: Int) {
    var turn = 0
    while turn < 4, let had = kept.removeValue(forKey: serial) {
        for (key, value) in had { if let end = keys[key] ?? nil { end(value) } }
        turn += 1
    }
    one.over = true
    if one.detached { Running.all[serial] = nil } else { one.line.callAll() }
}
public func pthread_exit(_ result: UnsafeMutableRawPointer?) -> Never {
    let serial = _stackSerial()
    if let one = Running.all[serial] { one.result = result; finish(one, serial) }
    while true { _park() }
}
@discardableResult public func pthread_join(_ thread: pthread_t, _ out: UnsafeMutablePointer<UnsafeMutableRawPointer?>?) -> Int32 {
    if number(thread) == me() { return EDEADLK }
    guard let one = Running.all[number(thread)] else { return ESRCH }
    if one.detached { return EINVAL }
    while !one.over { one.line.wait() }
    if let out { out.pointee = one.result }
    Running.all[number(thread)] = nil
    return 0
}
@discardableResult public func pthread_detach(_ thread: pthread_t) -> Int32 {
    guard let one = Running.all[number(thread)] else { return ESRCH }
    if one.detached { return EINVAL }
    one.detached = true
    if one.over { Running.all[number(thread)] = nil }
    return 0
}
@available(*, noasync, message: "Thread lifecycle is owned by Swift Concurrency runtime") @discardableResult public func pthread_setname_np(_ name: UnsafePointer<CChar>) -> Int32 {
    let text = String(cString: name)
    if text.utf8.count > 63 { errno = ENAMETOOLONG; return -1 }
    if let one = Running.all[_stackSerial()] { one.name = text } else { Running.names[me()] = text }
    return 0
}
@discardableResult public func pthread_getname_np(_ thread: pthread_t!, _ out: UnsafeMutablePointer<CChar>!, _ room: Int) -> Int32 {
    strlcpy(out, Running.all[number(thread)]?.name ?? Running.names[number(thread)] ?? "", room)
    return 0
}
public func pthread_yield_np() { _yieldStack() }
private var cancels: Set<Int> = []
/// Nobody is told to end, as there is no `pthread_cancel`: this only keeps what it was told.
@discardableResult public func pthread_setcancelstate(_ state: Int32, _ old: UnsafeMutablePointer<Int32>?) -> Int32 {
    if state != PTHREAD_CANCEL_ENABLE && state != PTHREAD_CANCEL_DISABLE { return EINVAL }
    let had = state == PTHREAD_CANCEL_ENABLE ? cancels.remove(me()) == nil : cancels.insert(me()).inserted
    old?.pointee = had ? PTHREAD_CANCEL_ENABLE : PTHREAD_CANCEL_DISABLE
    return 0
}
public func pthread_testcancel() {}
private var concurrency: Int32 = 0
public func pthread_getconcurrency() -> Int32 { return concurrency }
@discardableResult public func pthread_setconcurrency(_ n: Int32) -> Int32 { if n < 0 { return EINVAL }; concurrency = n; return 0 }

public let SCHED_OTHER: Int32 = 1, SCHED_RR: Int32 = 2, SCHED_FIFO: Int32 = 4
@_foreign public struct sched_param: Sendable {
    public var sched_priority: Int32, __opaque: (CChar, CChar, CChar, CChar)
    public init() { (sched_priority, __opaque) = (0, (0, 0, 0, 0)) }
    public init(sched_priority: Int32, __opaque: (CChar, CChar, CChar, CChar)) { (self.sched_priority, self.__opaque) = (sched_priority, __opaque) }
}
public func sched_get_priority_min(_ policy: Int32) -> Int32 { return 15 }
public func sched_get_priority_max(_ policy: Int32) -> Int32 { return 47 }
@discardableResult public func pthread_getschedparam(_ thread: pthread_t, _ policy: UnsafeMutablePointer<Int32>?, _ out: UnsafeMutablePointer<sched_param>?) -> Int32 {
    policy?.pointee = SCHED_OTHER
    out?.pointee.sched_priority = 31
    return 0
}

// MARK: How a thread is to be

public let PTHREAD_CREATE_JOINABLE: Int32 = 1, PTHREAD_CREATE_DETACHED: Int32 = 2, PTHREAD_INHERIT_SCHED: Int32 = 1, PTHREAD_EXPLICIT_SCHED: Int32 = 2
public let PTHREAD_CANCEL_ENABLE: Int32 = 1, PTHREAD_CANCEL_DISABLE: Int32 = 0, PTHREAD_CANCEL_DEFERRED: Int32 = 2, PTHREAD_CANCEL_ASYNCHRONOUS: Int32 = 0
public let PTHREAD_SCOPE_SYSTEM: Int32 = 1, PTHREAD_SCOPE_PROCESS: Int32 = 2, PTHREAD_PROCESS_SHARED: Int32 = 1, PTHREAD_PROCESS_PRIVATE: Int32 = 2
public let PTHREAD_PRIO_NONE: Int32 = 0, PTHREAD_PRIO_INHERIT: Int32 = 1, PTHREAD_PRIO_PROTECT: Int32 = 2
public var _PTHREAD_ONCE_SIG_init: Int32 { return 0x30B1BCBA }

private let attrSig = 0x54484441
@_foreign public struct _opaque_pthread_attr_t: Sendable {
    public var __sig = 0
    var stack = 0, guardSize = 0, detached: Int32 = 0, inherit: Int32 = 0, policy: Int32 = 0, priority: Int32 = 0
    var qos: UInt32 = 0, less: Int32 = 0
    private var rest: (Int, Int) = (0, 0)
    public init() {}
}
public typealias pthread_attr_t = _opaque_pthread_attr_t
@discardableResult public func pthread_attr_init(_ a: UnsafeMutablePointer<pthread_attr_t>!) -> Int32 {
    var one = pthread_attr_t()
    (one.__sig, one.stack, one.guardSize) = (attrSig, 512 << 10, 16384)
    (one.detached, one.inherit, one.policy, one.priority) = (PTHREAD_CREATE_JOINABLE, PTHREAD_INHERIT_SCHED, SCHED_OTHER, 31)
    a.pointee = one
    return 0
}
/// 22 for one that nobody has made, and what `x` says for the others
private func with(_ a: UnsafePointer<pthread_attr_t>, _ x: () -> Int32) -> Int32 { return a.pointee.__sig == attrSig ? x() : EINVAL }
@discardableResult public func pthread_attr_destroy(_ a: UnsafeMutablePointer<pthread_attr_t>!) -> Int32 { return with(a) { a.pointee.__sig = 0; return 0 } }
@discardableResult public func pthread_attr_setstacksize(_ a: UnsafeMutablePointer<pthread_attr_t>!, _ size: Int) -> Int32 { return with(a) { if size < 16384 || size % 16384 != 0 { return EINVAL }; a.pointee.stack = size; return 0 } }
@discardableResult public func pthread_attr_getstacksize(_ a: UnsafePointer<pthread_attr_t>!, _ out: UnsafeMutablePointer<Int>!) -> Int32 { return with(a) { out.pointee = a.pointee.stack; return 0 } }
@discardableResult public func pthread_attr_setguardsize(_ a: UnsafeMutablePointer<pthread_attr_t>!, _ size: Int) -> Int32 { return with(a) { if size % 16384 != 0 { return EINVAL }; a.pointee.guardSize = size; return 0 } }
@discardableResult public func pthread_attr_getguardsize(_ a: UnsafePointer<pthread_attr_t>!, _ out: UnsafeMutablePointer<Int>!) -> Int32 { return with(a) { out.pointee = a.pointee.guardSize; return 0 } }
@discardableResult public func pthread_attr_setdetachstate(_ a: UnsafeMutablePointer<pthread_attr_t>!, _ state: Int32) -> Int32 { return with(a) { if state != 1 && state != 2 { return EINVAL }; a.pointee.detached = state; return 0 } }
@discardableResult public func pthread_attr_getdetachstate(_ a: UnsafePointer<pthread_attr_t>!, _ out: UnsafeMutablePointer<Int32>!) -> Int32 { return with(a) { out.pointee = a.pointee.detached; return 0 } }
@discardableResult public func pthread_attr_setinheritsched(_ a: UnsafeMutablePointer<pthread_attr_t>!, _ x: Int32) -> Int32 { return with(a) { if x != 1 && x != 2 { return EINVAL }; a.pointee.inherit = x; return 0 } }
@discardableResult public func pthread_attr_getinheritsched(_ a: UnsafePointer<pthread_attr_t>!, _ out: UnsafeMutablePointer<Int32>!) -> Int32 { return with(a) { out.pointee = a.pointee.inherit; return 0 } }
@discardableResult public func pthread_attr_setschedpolicy(_ a: UnsafeMutablePointer<pthread_attr_t>!, _ x: Int32) -> Int32 { return with(a) { if x != SCHED_OTHER && x != SCHED_RR && x != SCHED_FIFO { return EINVAL }; a.pointee.policy = x; return 0 } }
@discardableResult public func pthread_attr_getschedpolicy(_ a: UnsafePointer<pthread_attr_t>!, _ out: UnsafeMutablePointer<Int32>!) -> Int32 { return with(a) { out.pointee = a.pointee.policy; return 0 } }
@discardableResult public func pthread_attr_setschedparam(_ a: UnsafeMutablePointer<pthread_attr_t>!, _ x: UnsafePointer<sched_param>!) -> Int32 { return with(a) { a.pointee.priority = x.pointee.sched_priority; return 0 } }
@discardableResult public func pthread_attr_getschedparam(_ a: UnsafePointer<pthread_attr_t>!, _ out: UnsafeMutablePointer<sched_param>!) -> Int32 { return with(a) { out.pointee.sched_priority = a.pointee.priority; return 0 } }
@discardableResult public func pthread_attr_setscope(_ a: UnsafeMutablePointer<pthread_attr_t>!, _ x: Int32) -> Int32 { return with(a) { x == PTHREAD_SCOPE_SYSTEM ? 0 : x == PTHREAD_SCOPE_PROCESS ? ENOTSUP : EINVAL } }
@discardableResult public func pthread_attr_getscope(_ a: UnsafePointer<pthread_attr_t>!, _ out: UnsafeMutablePointer<Int32>!) -> Int32 { return with(a) { out.pointee = PTHREAD_SCOPE_SYSTEM; return 0 } }
@_foreign public struct qos_class_t: RawRepresentable, Hashable, Sendable { public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public init(_ rawValue: UInt32) { self.rawValue = rawValue } }
public let QOS_CLASS_USER_INTERACTIVE = qos_class_t(0x21), QOS_CLASS_USER_INITIATED = qos_class_t(0x19), QOS_CLASS_DEFAULT = qos_class_t(0x15), QOS_CLASS_UTILITY = qos_class_t(0x11), QOS_CLASS_BACKGROUND = qos_class_t(9), QOS_CLASS_UNSPECIFIED = qos_class_t(0)
public var QOS_MIN_RELATIVE_PRIORITY: Int32 { return -15 }
private func isQos(_ c: qos_class_t, _ less: Int32) -> Bool { return [0, 9, 0x11, 0x15, 0x19, 0x21].contains(c.rawValue) && less <= 0 && less >= QOS_MIN_RELATIVE_PRIORITY }
/// What isn't one counts as if nothing had been said.
@discardableResult public func pthread_attr_set_qos_class_np(_ a: UnsafeMutablePointer<pthread_attr_t>, _ c: qos_class_t, _ less: Int32) -> Int32 { return with(a) { (a.pointee.qos, a.pointee.less) = isQos(c, less) ? (c.rawValue, less) : (0, 0); return 0 } }
@discardableResult public func pthread_attr_get_qos_class_np(_ a: UnsafeMutablePointer<pthread_attr_t>, _ c: UnsafeMutablePointer<qos_class_t>?, _ less: UnsafeMutablePointer<Int32>?) -> Int32 { return with(a) { c?.pointee = qos_class_t(a.pointee.qos); less?.pointee = a.pointee.less; return 0 } }
@discardableResult public func pthread_set_qos_class_self_np(_ c: qos_class_t, _ less: Int32) -> Int32 {
    if !isQos(c, less) { return EINVAL }
    if let one = Running.all[me()] { (one.qos, one.less) = (c.rawValue, less) } else { Running.qos[me()] = (c.rawValue, less) }
    return 0
}
@discardableResult public func pthread_get_qos_class_np(_ thread: pthread_t, _ c: UnsafeMutablePointer<qos_class_t>?, _ less: UnsafeMutablePointer<Int32>?) -> Int32 {
    let at = number(thread), one = Running.all[at], said = one.map { ($0.qos, $0.less) } ?? Running.qos[at] ?? (0, 0)
    c?.pointee = said.0 != 0 ? qos_class_t(said.0) : at == 1 ? QOS_CLASS_USER_INTERACTIVE : QOS_CLASS_DEFAULT
    less?.pointee = said.1
    return 0
}
public func qos_class_main() -> qos_class_t { return QOS_CLASS_USER_INTERACTIVE }
public func qos_class_self() -> qos_class_t { var c = QOS_CLASS_DEFAULT; pthread_get_qos_class_np(pthread_self(), &c, nil); return c }

// MARK: What each thread keeps

public typealias pthread_key_t = UInt
private var keys: [pthread_key_t: (@convention(c) (UnsafeMutableRawPointer) -> Void)?] = [:]
private var kept: [Int: [pthread_key_t: UnsafeMutableRawPointer]] = [:]
private var lastKey: pthread_key_t = 256
@discardableResult public func pthread_key_create(_ out: UnsafeMutablePointer<pthread_key_t>!, _ end: (@convention(c) (UnsafeMutableRawPointer) -> Void)?) -> Int32 { lastKey += 1; keys[lastKey] = .some(end); out.pointee = lastKey; return 0 }
@discardableResult public func pthread_key_delete(_ key: pthread_key_t) -> Int32 {
    if keys.removeValue(forKey: key) == nil { return EINVAL }
    for one in Array(kept.keys) { kept[one]![key] = nil }
    return 0
}
@available(*, noasync, message: "Use Task Local Values instead") public func pthread_getspecific(_ key: pthread_key_t) -> UnsafeMutableRawPointer? { return kept[me()]?[key] }
@available(*, noasync, message: "Use Task Local Values instead") @discardableResult public func pthread_setspecific(_ key: pthread_key_t, _ value: UnsafeRawPointer?) -> Int32 {
    if keys[key] == nil { return EINVAL }
    kept[me(), default: [:]][key] = value.map { UnsafeMutableRawPointer(mutating: $0) }
    return 0
}
@_foreign public struct _opaque_pthread_once_t: Sendable {
    public var __sig: Int, __opaque: (CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar)
    public init() { (__sig, __opaque) = (0, (0, 0, 0, 0, 0, 0, 0, 0)) }
    public init(__sig: Int, __opaque: (CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar)) { (self.__sig, self.__opaque) = (__sig, __opaque) }
}
public typealias pthread_once_t = _opaque_pthread_once_t
@available(*, unavailable, message: "Use lazily initialized globals instead")
public func pthread_once(_ once: UnsafeMutablePointer<pthread_once_t>!, _ body: @convention(c) () -> Void) -> Int32 { return EINVAL }

// MARK: Locks

public let PTHREAD_MUTEX_NORMAL: Int32 = 0, PTHREAD_MUTEX_ERRORCHECK: Int32 = 1, PTHREAD_MUTEX_RECURSIVE: Int32 = 2, PTHREAD_MUTEX_DEFAULT: Int32 = 0
private let lockAttrSig = 0x4D545841, mutexSig = 0x32AAABA7, conditionSig = 0x3CB0B1BB, bothSig = 0x2DA8B3B4

@_foreign public struct _opaque_pthread_mutexattr_t: Sendable { public var __sig = 0; var kind: Int32 = 0; private var rest: Int32 = 0; public init() {} }
public typealias pthread_mutexattr_t = _opaque_pthread_mutexattr_t
private func with(_ a: UnsafePointer<pthread_mutexattr_t>, _ x: () -> Int32) -> Int32 { return a.pointee.__sig == lockAttrSig ? x() : EINVAL }
@discardableResult public func pthread_mutexattr_init(_ a: UnsafeMutablePointer<pthread_mutexattr_t>!) -> Int32 { a.pointee = pthread_mutexattr_t(); a.pointee.__sig = lockAttrSig; return 0 }
@discardableResult public func pthread_mutexattr_destroy(_ a: UnsafeMutablePointer<pthread_mutexattr_t>!) -> Int32 { return with(a) { a.pointee.__sig = 0; return 0 } }
public let PTHREAD_MUTEX_POLICY_FAIRSHARE_NP: Int32 = 1, PTHREAD_MUTEX_POLICY_FIRSTFIT_NP: Int32 = 3
/// Who gets a lock that several wait for is the first of them, whatever is said here.
@discardableResult public func pthread_mutexattr_setpolicy_np(_ a: UnsafeMutablePointer<pthread_mutexattr_t>!, _ policy: Int32) -> Int32 { return with(a) { policy == 1 || policy == 3 ? 0 : EINVAL } }
@discardableResult public func pthread_mutexattr_settype(_ a: UnsafeMutablePointer<pthread_mutexattr_t>!, _ kind: Int32) -> Int32 { return with(a) { if kind < 0 || kind > 2 { return EINVAL }; a.pointee.kind = kind; return 0 } }
@discardableResult public func pthread_mutexattr_gettype(_ a: UnsafePointer<pthread_mutexattr_t>!, _ out: UnsafeMutablePointer<Int32>!) -> Int32 { return with(a) { out.pointee = a.pointee.kind; return 0 } }

/// How often who has it has taken it, and who waits. One that nobody has made has no `__sig`.
@_foreign public struct _opaque_pthread_mutex_t: @unchecked Sendable {
    public var __sig = 0
    var held: Int32 = 0, kind: Int32 = 0, owner = 0, line = 0
    private var rest: (Int, Int, Int, Int) = (0, 0, 0, 0)
    public init() {}
}
public typealias pthread_mutex_t = _opaque_pthread_mutex_t
@discardableResult public func pthread_mutex_init(_ m: UnsafeMutablePointer<pthread_mutex_t>!, _ how: UnsafePointer<pthread_mutexattr_t>?) -> Int32 {
    if let how, how.pointee.__sig != lockAttrSig { return EINVAL }
    m.pointee = pthread_mutex_t()
    m.pointee.__sig = mutexSig
    m.pointee.kind = how?.pointee.kind ?? 0
    return 0
}
@discardableResult public func pthread_mutex_destroy(_ m: UnsafeMutablePointer<pthread_mutex_t>!) -> Int32 {
    if m.pointee.__sig != mutexSig { return EINVAL }
    if m.pointee.held != 0 { return EBUSY }
    m.pointee.__sig = 0
    return 0
}
private func take(_ m: UnsafeMutablePointer<pthread_mutex_t>, wait waits: Bool) -> Int32 {
    if m.pointee.__sig != mutexSig { return made(m) ? take(m, wait: waits) : EINVAL }
    let me = _stackSerial()
    if m.pointee.held != 0 {
        let mine = m.pointee.owner == me
        if mine && m.pointee.kind == PTHREAD_MUTEX_RECURSIVE { m.pointee.held += 1; return 0 }
        if !waits { return EBUSY }
        if mine && m.pointee.kind == PTHREAD_MUTEX_ERRORCHECK { return EDEADLK }
        while m.pointee.held != 0 { _ = wait(in: queue(m, 24)) }
    }
    m.pointee.held = 1
    m.pointee.owner = me
    return 0
}
/// C makes those of another kind without a call: they begin with a word of their own.
private func made(_ m: UnsafeMutablePointer<pthread_mutex_t>) -> Bool {
    switch m.pointee.__sig {
    case 0x32AAABA1: m.pointee.kind = PTHREAD_MUTEX_ERRORCHECK
    case 0x32AAABA2: m.pointee.kind = PTHREAD_MUTEX_RECURSIVE
    default: return false
    }
    m.pointee.__sig = mutexSig
    return true
}
@available(*, noasync, message: "Use OSAllocatedUnfairLock's withLockIfAvailable or NSLock for async-safe scoped locking") @discardableResult public func pthread_mutex_trylock(_ m: UnsafeMutablePointer<pthread_mutex_t>!) -> Int32 { return take(m, wait: false) }
@available(*, noasync, message: "Use OSAllocatedUnfairLock's withLock or NSLock for async-safe scoped locking") @discardableResult public func pthread_mutex_lock(_ m: UnsafeMutablePointer<pthread_mutex_t>!) -> Int32 { return take(m, wait: true) }
@available(*, noasync, message: "Use OSAllocatedUnfairLock's withLock or NSLock for async-safe scoped locking") @discardableResult public func pthread_mutex_unlock(_ m: UnsafeMutablePointer<pthread_mutex_t>!) -> Int32 {
    if m.pointee.__sig != mutexSig && !made(m) { return EINVAL }
    // Anybody may give back one of the first kind.
    if m.pointee.kind != 0 && (m.pointee.held == 0 || m.pointee.owner != _stackSerial()) { return EPERM }
    if m.pointee.held == 0 { return 0 }
    m.pointee.held -= 1
    if m.pointee.held == 0 { tell(queue(m, 24)) }
    return 0
}

@_foreign public struct _opaque_pthread_condattr_t: Sendable { public var __sig = 0; private var rest = 0; public init() {} }
public typealias pthread_condattr_t = _opaque_pthread_condattr_t
@discardableResult public func pthread_condattr_init(_ a: UnsafeMutablePointer<pthread_condattr_t>!) -> Int32 { a.pointee.__sig = lockAttrSig; return 0 }
@discardableResult public func pthread_condattr_destroy(_ a: UnsafeMutablePointer<pthread_condattr_t>!) -> Int32 { if a.pointee.__sig != lockAttrSig { return EINVAL }; a.pointee.__sig = 0; return 0 }
@_foreign public struct _opaque_pthread_cond_t: @unchecked Sendable {
    public var __sig = 0
    var line = 0
    private var rest: (Int, Int, Int, Int) = (0, 0, 0, 0)
    public init() {}
}
public typealias pthread_cond_t = _opaque_pthread_cond_t
@discardableResult public func pthread_cond_init(_ c: UnsafeMutablePointer<pthread_cond_t>!, _ how: UnsafePointer<pthread_condattr_t>?) -> Int32 { c.pointee = pthread_cond_t(); c.pointee.__sig = conditionSig; return 0 }
@discardableResult public func pthread_cond_destroy(_ c: UnsafeMutablePointer<pthread_cond_t>!) -> Int32 {
    if c.pointee.__sig != conditionSig { return EINVAL }
    if c.pointee.line != 0 { return EBUSY }
    c.pointee.__sig = 0
    return 0
}
@discardableResult public func pthread_cond_signal(_ c: UnsafeMutablePointer<pthread_cond_t>!) -> Int32 { if c.pointee.__sig != conditionSig { return EINVAL }; tell(queue(c, 8)); return 0 }
@discardableResult public func pthread_cond_broadcast(_ c: UnsafeMutablePointer<pthread_cond_t>!) -> Int32 { if c.pointee.__sig != conditionSig { return EINVAL }; tell(queue(c, 8), all: true); return 0 }
private func wait(_ c: UnsafeMutablePointer<pthread_cond_t>, _ m: UnsafeMutablePointer<pthread_mutex_t>, _ until: UInt64) -> Int32 {
    if c.pointee.__sig != conditionSig || (m.pointee.__sig != mutexSig && !made(m)) { return EINVAL }
    let held = m.pointee.held
    let told = wait(in: queue(c, 8), until: until) {
        m.pointee.held = 0
        tell(queue(m, 24))
    }
    _ = take(m, wait: true)
    m.pointee.held = held
    return told ? 0 : ETIMEDOUT
}
@available(*, noasync, message: "Use an asynchronous wait instead of a synchronous wait") @discardableResult public func pthread_cond_wait(_ c: UnsafeMutablePointer<pthread_cond_t>!, _ m: UnsafeMutablePointer<pthread_mutex_t>!) -> Int32 { return wait(c, m, .max) }
@discardableResult public func pthread_cond_timedwait(_ c: UnsafeMutablePointer<pthread_cond_t>!, _ m: UnsafeMutablePointer<pthread_mutex_t>!, _ limit: UnsafePointer<timespec>!) -> Int32 {
    if limit.pointee.tv_nsec < 0 || limit.pointee.tv_nsec >= 1_000_000_000 { return EINVAL }
    let left = limit.pointee.tv_sec * 1_000_000_000 + limit.pointee.tv_nsec - _native_now()
    return wait(c, m, _now(0) + UInt64(max(0, left)))
}
@discardableResult public func pthread_cond_timedwait_relative_np(_ c: UnsafeMutablePointer<pthread_cond_t>!, _ m: UnsafeMutablePointer<pthread_mutex_t>!, _ limit: UnsafePointer<timespec>!) -> Int32 {
    return wait(c, m, _now(0) + UInt64(max(0, limit.pointee.tv_sec * 1_000_000_000 + limit.pointee.tv_nsec)))
}

/// Many who read, or one who writes
@_foreign public struct _opaque_pthread_rwlockattr_t: Sendable { public var __sig = 0; private var rest: (Int, Int) = (0, 0); public init() {} }
public typealias pthread_rwlockattr_t = _opaque_pthread_rwlockattr_t
@discardableResult public func pthread_rwlockattr_init(_ a: UnsafeMutablePointer<pthread_rwlockattr_t>!) -> Int32 { a.pointee.__sig = lockAttrSig; return 0 }
@discardableResult public func pthread_rwlockattr_destroy(_ a: UnsafeMutablePointer<pthread_rwlockattr_t>!) -> Int32 { if a.pointee.__sig != lockAttrSig { return EINVAL }; a.pointee.__sig = 0; return 0 }
@_foreign public struct _opaque_pthread_rwlock_t: @unchecked Sendable {
    public var __sig = 0
    var readers: Int32 = 0, writes: Int32 = 0, writer = 0, line = 0
    private var rest: (Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    public init() {}
}
public typealias pthread_rwlock_t = _opaque_pthread_rwlock_t
@discardableResult public func pthread_rwlock_init(_ l: UnsafeMutablePointer<pthread_rwlock_t>!, _ how: UnsafePointer<pthread_rwlockattr_t>?) -> Int32 { l.pointee = pthread_rwlock_t(); l.pointee.__sig = bothSig; return 0 }
@discardableResult public func pthread_rwlock_destroy(_ l: UnsafeMutablePointer<pthread_rwlock_t>!) -> Int32 {
    if l.pointee.__sig != bothSig { return EINVAL }
    if l.pointee.readers != 0 || l.pointee.writes != 0 { return EBUSY }
    l.pointee.__sig = 0
    return 0
}
@discardableResult public func pthread_rwlock_tryrdlock(_ l: UnsafeMutablePointer<pthread_rwlock_t>!) -> Int32 {
    if l.pointee.__sig != bothSig { return EINVAL }
    if l.pointee.writes != 0 { return l.pointee.writer == _stackSerial() ? EDEADLK : EBUSY }
    l.pointee.readers += 1
    return 0
}
@discardableResult public func pthread_rwlock_trywrlock(_ l: UnsafeMutablePointer<pthread_rwlock_t>!) -> Int32 {
    if l.pointee.__sig != bothSig { return EINVAL }
    if l.pointee.writes != 0 { return l.pointee.writer == _stackSerial() ? EDEADLK : EBUSY }
    if l.pointee.readers != 0 { return EBUSY }
    l.pointee.writes = 1
    l.pointee.writer = _stackSerial()
    return 0
}
private func rest(_ l: UnsafeMutablePointer<pthread_rwlock_t>, _ take: (UnsafeMutablePointer<pthread_rwlock_t>) -> Int32) -> Int32 {
    while true {
        let why = take(l)
        if why != EBUSY { return why }
        _ = wait(in: queue(l, 24))
    }
}
@available(*, noasync, message: "Use async-safe scoped locking instead") @discardableResult public func pthread_rwlock_rdlock(_ l: UnsafeMutablePointer<pthread_rwlock_t>!) -> Int32 { return rest(l) { pthread_rwlock_tryrdlock($0) } }
@available(*, noasync, message: "Use async-safe scoped locking instead") @discardableResult public func pthread_rwlock_wrlock(_ l: UnsafeMutablePointer<pthread_rwlock_t>!) -> Int32 { return rest(l) { pthread_rwlock_trywrlock($0) } }
@available(*, noasync, message: "Use async-safe scoped locking instead") @discardableResult public func pthread_rwlock_unlock(_ l: UnsafeMutablePointer<pthread_rwlock_t>!) -> Int32 {
    if l.pointee.__sig != bothSig { return EINVAL }
    if l.pointee.writes != 0 { l.pointee.writes = 0 } else if l.pointee.readers != 0 { l.pointee.readers -= 1 }
    if l.pointee.readers == 0 { tell(queue(l, 24), all: true) }
    return 0
}

/// Who has it, and nothing else: there is no more room in it, so all who wait for one are in a line that C has as well (`C/src/apple.c`).
@_foreign public struct os_unfair_lock_s: Sendable {
    public var _os_unfair_lock_opaque: UInt32
    public init() { _os_unfair_lock_opaque = 0 }
    public init(_os_unfair_lock_opaque: UInt32) { self._os_unfair_lock_opaque = _os_unfair_lock_opaque }
}
public typealias os_unfair_lock = os_unfair_lock_s
public typealias os_unfair_lock_t = UnsafeMutablePointer<os_unfair_lock>
private var atLocks: Queue { return (UnsafeMutableRawPointer(__error()!) + 8).assumingMemoryBound(to: UnsafeMutablePointer<Waiting>?.self) }
private func short() -> UInt32 { return UInt32(truncatingIfNeeded: _stackSerial()) }
@available(*, noasync, message: "Use OSAllocatedUnfairLock.performWhileLocked() for async-safe scoped locking") public func os_unfair_lock_lock(_ l: os_unfair_lock_t) {
    precondition(l.pointee._os_unfair_lock_opaque != short(), "BUG IN CLIENT OF LIBPLATFORM: Trying to recursively lock an os_unfair_lock")
    while !os_unfair_lock_trylock(l) { _ = wait(in: atLocks, of: Int(bitPattern: l)) }
}
@available(*, noasync, message: "Use OSAllocatedUnfairLock.tryPerformWhileLocked() for async-safe scoped locking") public func os_unfair_lock_trylock(_ l: os_unfair_lock_t) -> Bool {
    if l.pointee._os_unfair_lock_opaque != 0 { return false }
    l.pointee._os_unfair_lock_opaque = short()
    return true
}
@available(*, noasync, message: "Use OSAllocatedUnfairLock.performWhileLocked() for async-safe scoped locking") public func os_unfair_lock_unlock(_ l: os_unfair_lock_t) {
    precondition(l.pointee._os_unfair_lock_opaque == short(), "BUG IN CLIENT OF LIBPLATFORM: Unlock of an os_unfair_lock not owned by current thread")
    l.pointee._os_unfair_lock_opaque = 0
    var at = atLocks
    while let one = at.pointee {
        if one.pointee.of == Int(bitPattern: l) { return tell(at) }
        at = next(one)
    }
}
public func os_unfair_lock_assert_owner(_ l: UnsafePointer<os_unfair_lock>) { precondition(l.pointee._os_unfair_lock_opaque == short()) }
public func os_unfair_lock_assert_not_owner(_ l: UnsafePointer<os_unfair_lock>) { precondition(l.pointee._os_unfair_lock_opaque != short()) }
