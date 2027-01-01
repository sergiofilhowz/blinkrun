// Clocks, and waiting for them.

import Native

public typealias time_t = Int
public typealias suseconds_t = Int32
public typealias useconds_t = UInt32
public typealias clock_t = UInt
public struct timespec: Sendable {
    public var tv_sec: Int, tv_nsec: Int
    public init() { (tv_sec, tv_nsec) = (0, 0) }
    public init(tv_sec: Int, tv_nsec: Int) { (self.tv_sec, self.tv_nsec) = (tv_sec, tv_nsec) }
}
public struct timeval: Sendable {
    public var tv_sec: Int, tv_usec: suseconds_t
    /// C's structure ends where the next one would begin.
    private var pad: Int32 = 0
    public init() { (tv_sec, tv_usec) = (0, 0) }
    public init(tv_sec: Int, tv_usec: suseconds_t) { (self.tv_sec, self.tv_usec) = (tv_sec, tv_usec) }
}
public struct clockid_t: RawRepresentable, Hashable, Sendable {
    public var rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public let CLOCK_REALTIME = clockid_t(0), CLOCK_MONOTONIC = clockid_t(6), CLOCK_MONOTONIC_RAW = clockid_t(4), CLOCK_MONOTONIC_RAW_APPROX = clockid_t(5), CLOCK_UPTIME_RAW = clockid_t(8), CLOCK_UPTIME_RAW_APPROX = clockid_t(9), CLOCK_PROCESS_CPUTIME_ID = clockid_t(12), CLOCK_THREAD_CPUTIME_ID = clockid_t(16)
@discardableResult public func clock_gettime(_ clock: clockid_t, _ out: UnsafeMutablePointer<timespec>!) -> Int32 {
    let own: Int
    switch clock {
    case CLOCK_REALTIME: own = 0
    case CLOCK_PROCESS_CPUTIME_ID: own = 2
    case CLOCK_THREAD_CPUTIME_ID: own = 3
    case CLOCK_UPTIME_RAW, CLOCK_UPTIME_RAW_APPROX: own = 1
    // These go on while the machine sleeps.
    case CLOCK_MONOTONIC, CLOCK_MONOTONIC_RAW, CLOCK_MONOTONIC_RAW_APPROX: own = 7
    default: return done(-EINVAL)
    }
    return Int32(done(_native_call(228, own, Int(bitPattern: out))))
}
public func time(_ out: UnsafeMutablePointer<time_t>!) -> time_t { let now = _native_now() / 1_000_000_000; if let out { out.pointee = now }; return now }
@discardableResult public func gettimeofday(_ out: UnsafeMutablePointer<timeval>!, _ zone: UnsafeMutableRawPointer!) -> Int32 {
    let now = _native_now()
    out.pointee = timeval(tv_sec: now / 1_000_000_000, tv_usec: Int32(now % 1_000_000_000 / 1000))
    return 0
}
/// Only the stack that sleeps does: the others go on.
@discardableResult public func sleep(_ seconds: UInt32) -> UInt32 { _rest(until: _now(0) + UInt64(seconds) * 1_000_000_000); return 0 }
@discardableResult public func usleep(_ micros: useconds_t) -> Int32 { _rest(until: _now(0) + UInt64(micros) * 1000); return 0 }
@discardableResult public func nanosleep(_ time: UnsafePointer<timespec>!, _ left: UnsafeMutablePointer<timespec>!) -> Int32 {
    guard time.pointee.tv_sec >= 0, time.pointee.tv_nsec >= 0, time.pointee.tv_nsec < 1_000_000_000 else { return done(-EINVAL) }
    _rest(until: _now(0) + UInt64(time.pointee.tv_sec) * 1_000_000_000 + UInt64(time.pointee.tv_nsec))
    return 0
}
@discardableResult public func sched_yield() -> Int32 { _yieldStack(); return 0 }
