// C's threads: each is a stack of its own, as Foundation's are, and only waits let others go on.

import Native

public typealias pthread_t = OpaquePointer
private final class Running {
    static var all: [Int: Running] = [:]
    var name = "", over = false, result: UnsafeMutableRawPointer?
    let line = _Line()
}
private func me() -> Int { return _onMain() ? 1 : _stackSerial() }
public func pthread_self() -> pthread_t { return OpaquePointer(bitPattern: me())! }
public func pthread_equal(_ a: pthread_t!, _ b: pthread_t!) -> Int32 { return a == b ? 1 : 0 }
public func pthread_main_np() -> Int32 { return _onMain() ? 1 : 0 }
public func pthread_mach_thread_np(_ thread: pthread_t!) -> mach_port_t { return mach_port_t(UInt(bitPattern: thread)) }
/// The main one has 1 MB on an iPhone, and the others half of one.
public func pthread_get_stacksize_np(_ thread: pthread_t!) -> Int { return _stackRoom(Int(bitPattern: thread)) }
public func pthread_threadid_np(_ thread: pthread_t?, _ out: UnsafeMutablePointer<UInt64>!) -> Int32 { out.pointee = UInt64(thread.map { Int(bitPattern: $0) } ?? me()); return 0 }
public func pthread_create(_ out: UnsafeMutablePointer<pthread_t?>!, _ how: UnsafePointer<pthread_attr_t>!, _ body: @convention(c) (UnsafeMutableRawPointer) -> UnsafeMutableRawPointer?, _ given: UnsafeMutableRawPointer!) -> Int32 {
    let one = Running(), given = given ?? UnsafeMutableRawPointer(bitPattern: 8)!
    var serial = 0
    _ = _spawn({
        serial = _stackSerial()
        Running.all[serial] = one
        one.result = body(given)
        finish(one, _stackSerial())
    }, room: how?.pointee._size ?? 0)
    // Its number is known once it is there.
    while serial == 0 { _yieldStack() }
    out.pointee = OpaquePointer(bitPattern: serial)
    return 0
}
private func finish(_ one: Running, _ serial: Int) {
    for (key, value) in kept.removeValue(forKey: serial) ?? [:] { if let end = keys[key] ?? nil { end(value) } }
    one.over = true
    one.line.callAll()
}
public func pthread_exit(_ result: UnsafeMutableRawPointer?) -> Never {
    let serial = _stackSerial()
    if let one = Running.all[serial] { one.result = result; finish(one, serial) }
    while true { _park() }
}
@discardableResult public func pthread_join(_ thread: pthread_t, _ out: UnsafeMutablePointer<UnsafeMutableRawPointer?>!) -> Int32 {
    guard let one = Running.all[Int(bitPattern: thread)] else { return ESRCH }
    while !one.over { one.line.wait() }
    if let out { out.pointee = one.result }
    Running.all[Int(bitPattern: thread)] = nil
    return 0
}
@discardableResult public func pthread_detach(_ thread: pthread_t) -> Int32 { return 0 }
@discardableResult public func pthread_setname_np(_ name: UnsafePointer<CChar>) -> Int32 { Running.all[_stackSerial()]?.name = String(cString: name); return 0 }
public func pthread_getname_np(_ thread: pthread_t!, _ out: UnsafeMutablePointer<CChar>!, _ room: Int) -> Int32 { strlcpy(out, Running.all[Int(bitPattern: thread)]?.name ?? "", room); return 0 }
public func pthread_yield_np() { _yieldStack() }

public struct pthread_attr_t: Sendable { public var _size = 512 << 10; public init() {} }
@discardableResult public func pthread_attr_init(_ a: UnsafeMutablePointer<pthread_attr_t>!) -> Int32 { a.initialize(to: pthread_attr_t()); return 0 }
@discardableResult public func pthread_attr_destroy(_ a: UnsafeMutablePointer<pthread_attr_t>!) -> Int32 { return 0 }
@discardableResult public func pthread_attr_setstacksize(_ a: UnsafeMutablePointer<pthread_attr_t>!, _ size: Int) -> Int32 { a.pointee._size = size; return 0 }
@discardableResult public func pthread_attr_getstacksize(_ a: UnsafePointer<pthread_attr_t>!, _ out: UnsafeMutablePointer<Int>!) -> Int32 { out.pointee = a.pointee._size; return 0 }
@discardableResult public func pthread_attr_setdetachstate(_ a: UnsafeMutablePointer<pthread_attr_t>!, _ state: Int32) -> Int32 { return 0 }
public let PTHREAD_CREATE_JOINABLE: Int32 = 1, PTHREAD_CREATE_DETACHED: Int32 = 2
public struct qos_class_t: RawRepresentable, Hashable, Sendable { public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public init(_ rawValue: UInt32) { self.rawValue = rawValue } }
public let QOS_CLASS_USER_INTERACTIVE = qos_class_t(0x21), QOS_CLASS_USER_INITIATED = qos_class_t(0x19), QOS_CLASS_DEFAULT = qos_class_t(0x15), QOS_CLASS_UTILITY = qos_class_t(0x11), QOS_CLASS_BACKGROUND = qos_class_t(9), QOS_CLASS_UNSPECIFIED = qos_class_t(0)
@discardableResult public func pthread_attr_set_qos_class_np(_ a: UnsafeMutablePointer<pthread_attr_t>, _ c: qos_class_t, _ less: Int32) -> Int32 { return 0 }
@discardableResult public func pthread_set_qos_class_self_np(_ c: qos_class_t, _ less: Int32) -> Int32 { return 0 }
public func qos_class_main() -> qos_class_t { return QOS_CLASS_USER_INTERACTIVE }
public func qos_class_self() -> qos_class_t { return _onMain() ? QOS_CLASS_USER_INTERACTIVE : QOS_CLASS_DEFAULT }

// MARK: What each thread keeps

public typealias pthread_key_t = UInt
private var keys: [pthread_key_t: (@convention(c) (UnsafeMutableRawPointer) -> Void)?] = [:]
private var kept: [Int: [pthread_key_t: UnsafeMutableRawPointer]] = [:]
private var lastKey: pthread_key_t = 256
@discardableResult public func pthread_key_create(_ out: UnsafeMutablePointer<pthread_key_t>!, _ end: (@convention(c) (UnsafeMutableRawPointer) -> Void)?) -> Int32 { lastKey += 1; keys[lastKey] = .some(end); out.pointee = lastKey; return 0 }
@discardableResult public func pthread_key_delete(_ key: pthread_key_t) -> Int32 { keys[key] = nil; for one in kept.keys { kept[one]![key] = nil }; return 0 }
public func pthread_getspecific(_ key: pthread_key_t) -> UnsafeMutableRawPointer? { return kept[me()]?[key] }
@discardableResult public func pthread_setspecific(_ key: pthread_key_t, _ value: UnsafeRawPointer?) -> Int32 { kept[me(), default: [:]][key] = value.map { UnsafeMutableRawPointer(mutating: $0) }; return 0 }
public struct pthread_once_t: Sendable { public var _done = false; public init() {} }
@discardableResult public func pthread_once(_ once: UnsafeMutablePointer<pthread_once_t>!, _ body: @convention(c) () -> Void) -> Int32 { if !once.pointee._done { once.pointee._done = true; body() }; return 0 }

// MARK: Locks

public let PTHREAD_MUTEX_NORMAL: Int32 = 0, PTHREAD_MUTEX_ERRORCHECK: Int32 = 1, PTHREAD_MUTEX_RECURSIVE: Int32 = 2, PTHREAD_MUTEX_DEFAULT: Int32 = 0
public struct pthread_mutexattr_t: Sendable { public var _kind: Int32 = 0; public init() {} }
@discardableResult public func pthread_mutexattr_init(_ a: UnsafeMutablePointer<pthread_mutexattr_t>!) -> Int32 { a.initialize(to: pthread_mutexattr_t()); return 0 }
@discardableResult public func pthread_mutexattr_settype(_ a: UnsafeMutablePointer<pthread_mutexattr_t>!, _ kind: Int32) -> Int32 { a.pointee._kind = kind; return 0 }
@discardableResult public func pthread_mutexattr_destroy(_ a: UnsafeMutablePointer<pthread_mutexattr_t>!) -> Int32 { return 0 }

/// Who has it, how often, and who waits: nothing but zeros while nobody does.
public struct pthread_mutex_t: @unchecked Sendable { var owner = 0, count: Int32 = 0, kind: Int32 = 0, line: _Line?; public init() {} }
@discardableResult public func pthread_mutex_init(_ m: UnsafeMutablePointer<pthread_mutex_t>!, _ how: UnsafePointer<pthread_mutexattr_t>?) -> Int32 { m.initialize(to: pthread_mutex_t()); m.pointee.kind = how?.pointee._kind ?? 0; return 0 }
@discardableResult public func pthread_mutex_destroy(_ m: UnsafeMutablePointer<pthread_mutex_t>!) -> Int32 { m.pointee.line = nil; return 0 }
@discardableResult public func pthread_mutex_trylock(_ m: UnsafeMutablePointer<pthread_mutex_t>!) -> Int32 {
    let me = _stackSerial()
    if m.pointee.owner == me && m.pointee.kind == PTHREAD_MUTEX_RECURSIVE { m.pointee.count += 1; return 0 }
    if m.pointee.owner != 0 { return EBUSY }
    m.pointee.owner = me
    return 0
}
@discardableResult public func pthread_mutex_lock(_ m: UnsafeMutablePointer<pthread_mutex_t>!) -> Int32 {
    if m.pointee.kind == PTHREAD_MUTEX_ERRORCHECK && m.pointee.owner == _stackSerial() { return EDEADLK }
    while pthread_mutex_trylock(m) != 0 {
        if m.pointee.line == nil { m.pointee.line = _Line() }
        m.pointee.line!.wait()
    }
    return 0
}
@discardableResult public func pthread_mutex_unlock(_ m: UnsafeMutablePointer<pthread_mutex_t>!) -> Int32 {
    if m.pointee.count > 0 { m.pointee.count -= 1; return 0 }
    m.pointee.owner = 0
    m.pointee.line?.callOne()
    return 0
}

public struct pthread_condattr_t: Sendable { public init() {} }
public struct pthread_cond_t: @unchecked Sendable { var line: _Line?; public init() {} }
@discardableResult public func pthread_cond_init(_ c: UnsafeMutablePointer<pthread_cond_t>!, _ how: UnsafePointer<pthread_condattr_t>?) -> Int32 { c.initialize(to: pthread_cond_t()); return 0 }
@discardableResult public func pthread_cond_destroy(_ c: UnsafeMutablePointer<pthread_cond_t>!) -> Int32 { c.pointee.line = nil; return 0 }
@discardableResult public func pthread_cond_signal(_ c: UnsafeMutablePointer<pthread_cond_t>!) -> Int32 { c.pointee.line?.callOne(); return 0 }
@discardableResult public func pthread_cond_broadcast(_ c: UnsafeMutablePointer<pthread_cond_t>!) -> Int32 { c.pointee.line?.callAll(); return 0 }
private func wait(_ c: UnsafeMutablePointer<pthread_cond_t>, _ m: UnsafeMutablePointer<pthread_mutex_t>, _ until: UInt64) -> Int32 {
    if c.pointee.line == nil { c.pointee.line = _Line() }
    let line = c.pointee.line!
    pthread_mutex_unlock(m)
    let called = line.wait(until: until)
    pthread_mutex_lock(m)
    return called ? 0 : ETIMEDOUT
}
@discardableResult public func pthread_cond_wait(_ c: UnsafeMutablePointer<pthread_cond_t>!, _ m: UnsafeMutablePointer<pthread_mutex_t>!) -> Int32 { return wait(c, m, .max) }
@discardableResult public func pthread_cond_timedwait(_ c: UnsafeMutablePointer<pthread_cond_t>!, _ m: UnsafeMutablePointer<pthread_mutex_t>!, _ limit: UnsafePointer<timespec>!) -> Int32 {
    let left = limit.pointee.tv_sec * 1_000_000_000 + limit.pointee.tv_nsec - _native_now()
    return wait(c, m, _now(0) + UInt64(max(0, left)))
}
@discardableResult public func pthread_cond_timedwait_relative_np(_ c: UnsafeMutablePointer<pthread_cond_t>!, _ m: UnsafeMutablePointer<pthread_mutex_t>!, _ limit: UnsafePointer<timespec>!) -> Int32 {
    return wait(c, m, _now(0) + UInt64(max(0, limit.pointee.tv_sec * 1_000_000_000 + limit.pointee.tv_nsec)))
}

/// Many who read, or one who writes
public struct pthread_rwlockattr_t: Sendable { public init() {} }
public struct pthread_rwlock_t: @unchecked Sendable { var readers = 0, writer = false, line: _Line?; public init() {} }
@discardableResult public func pthread_rwlock_init(_ l: UnsafeMutablePointer<pthread_rwlock_t>!, _ how: UnsafePointer<pthread_rwlockattr_t>?) -> Int32 { l.initialize(to: pthread_rwlock_t()); return 0 }
@discardableResult public func pthread_rwlock_destroy(_ l: UnsafeMutablePointer<pthread_rwlock_t>!) -> Int32 { l.pointee.line = nil; return 0 }
private func rest(_ l: UnsafeMutablePointer<pthread_rwlock_t>) { if l.pointee.line == nil { l.pointee.line = _Line() }; l.pointee.line!.wait() }
@discardableResult public func pthread_rwlock_rdlock(_ l: UnsafeMutablePointer<pthread_rwlock_t>!) -> Int32 { while l.pointee.writer { rest(l) }; l.pointee.readers += 1; return 0 }
@discardableResult public func pthread_rwlock_wrlock(_ l: UnsafeMutablePointer<pthread_rwlock_t>!) -> Int32 { while l.pointee.writer || l.pointee.readers > 0 { rest(l) }; l.pointee.writer = true; return 0 }
@discardableResult public func pthread_rwlock_unlock(_ l: UnsafeMutablePointer<pthread_rwlock_t>!) -> Int32 {
    if l.pointee.writer { l.pointee.writer = false } else { l.pointee.readers -= 1 }
    if l.pointee.readers == 0 { l.pointee.line?.callAll() }
    return 0
}

/// Who has it, and nothing else: there is no more room in it, so who waits is kept beside, by where the lock is.
public struct os_unfair_lock: Sendable {
    public var _os_unfair_lock_opaque: UInt32
    public init() { _os_unfair_lock_opaque = 0 }
    public init(_os_unfair_lock_opaque: UInt32) { self._os_unfair_lock_opaque = _os_unfair_lock_opaque }
}
public typealias os_unfair_lock_s = os_unfair_lock
public typealias os_unfair_lock_t = UnsafeMutablePointer<os_unfair_lock>
private var waiting: [os_unfair_lock_t: _Line] = [:]
private func short() -> UInt32 { return UInt32(truncatingIfNeeded: _stackSerial()) }
public func os_unfair_lock_lock(_ l: os_unfair_lock_t) {
    precondition(l.pointee._os_unfair_lock_opaque != short(), "BUG IN CLIENT OF LIBPLATFORM: Trying to recursively lock an os_unfair_lock")
    while !os_unfair_lock_trylock(l) {
        let line = waiting[l] ?? _Line()
        waiting[l] = line
        line.wait()
    }
}
public func os_unfair_lock_trylock(_ l: os_unfair_lock_t) -> Bool {
    if l.pointee._os_unfair_lock_opaque != 0 { return false }
    l.pointee._os_unfair_lock_opaque = short()
    return true
}
public func os_unfair_lock_unlock(_ l: os_unfair_lock_t) {
    l.pointee._os_unfair_lock_opaque = 0
    guard !waiting.isEmpty, let line = waiting[l] else { return }
    line.callOne()
    if line.isEmpty { waiting[l] = nil }
}
public func os_unfair_lock_assert_owner(_ l: UnsafePointer<os_unfair_lock>) { precondition(l.pointee._os_unfair_lock_opaque == short()) }
public func os_unfair_lock_assert_not_owner(_ l: UnsafePointer<os_unfair_lock>) { precondition(l.pointee._os_unfair_lock_opaque != short()) }
