// What the time is: clocks go by themselves, a timebase goes by a clock or by another timebase, as fast as it is told to.

func failure(_ c: OSStatus) -> NSError { NSError(domain: NSOSStatusErrorDomain, code: Int(c)) }
func done(_ c: OSStatus) throws { if c != 0 { throw failure(c) } }

public typealias CMClockOrTimebase = CFTypeRef
public protocol CMSyncProtocol: Sendable { var time: CMTime { get } }
public struct CMSync {
    public enum Error {
        public static let missingRequiredParameter = failure(-12752), invalidParameter = failure(-12753), allocationFailed = failure(-12754), rateMustBeNonZero = failure(-12755)
    }
}
extension CMSyncProtocol {
    /// What it goes by in the end, how fast it goes by that, and what it shows when that shows nothing
    fileprivate var root: (clock: CMClock, rate: Double) {
        guard let b = self as? CMTimebase else { return (self as! CMClock, 1) }
        let r = b.source.root
        return (r.clock, r.rate * b.rate)
    }
    /// Against one that stands nothing has a rate.
    public func rate<T: CMSyncProtocol>(relativeTo o: T) -> Double { let (a, b) = (root.rate, o.root.rate); return b == 0 ? .nan : a / b }
    public func rateAndAnchorTime<T: CMSyncProtocol>(relativeTo o: T) throws -> (rate: Double, anchorTime: CMTime, referenceTime: CMTime) {
        let now = CMClock.hostTimeClock.time
        return (rate(relativeTo: o), at(now), o.at(now))
    }
    public func convertTime<T: CMSyncProtocol>(_ t: CMTime, to o: T) -> CMTime {
        guard t.isNumeric, root.rate != 0 else { return .invalid }
        return o.fromHost(toHost(t))
    }
    /// There is one clock here, so nothing drifts.
    public func mightDrift<T: CMSyncProtocol>(relativeTo o: T) -> Bool { false }
    /// What it shows when the phone's own clock shows that
    fileprivate func at(_ host: CMTime) -> CMTime { fromHost(host) }
    fileprivate func fromHost(_ t: CMTime) -> CMTime { (self as? CMTimebase).map { $0.shown(at: $0.source.fromHost(t)) } ?? t }
    fileprivate func toHost(_ t: CMTime) -> CMTime { (self as? CMTimebase).map { $0.source.toHost($0.sources(at: t)) } ?? t }
}

public final class CMClock: NSObject, CMSyncProtocol, _CFKind, @unchecked Sendable {
    public enum Error {
        public static let missingRequiredParameter = failure(-12745), invalidParameter = failure(-12746), allocationFailed = failure(-12747), unsupportedOperation = failure(-12756), preferredStartTimeNotAvailable = failure(-12758)
    }
    public static let hostTimeClock = CMClock()
    public static var typeID: CFTypeID { CMClockGetTypeID() }
    public var _cfType: CFTypeID { CMClockGetTypeID() }
    fileprivate var gone = false
    public var time: CMTime { gone ? .invalid : Self.convertSystemUnitsToHostTime(mach_absolute_time()) }
    /// The phone's own clock goes on whatever is asked of it.
    public func invalidate() { if self !== Self.hostTimeClock { gone = true } }
    public func anchorTime() throws -> (anchorTime: CMTime, referenceTime: CMTime) { if gone { throw failure(-12746) }; let now = Self.hostTimeClock.time; return (now, now) }
    private static let unit: (n: Int64, of: Int64) = { var i = mach_timebase_info(); mach_timebase_info(&i); return (Int64(i.numer), Int64(i.denom)) }()
    public static func convertHostTimeToSystemUnits(_ t: CMTime) -> UInt64 { let n = t.convertScale(1_000_000_000, method: .default).value; return UInt64(clamping: n.multipliedReportingOverflow(by: unit.of).partialValue / unit.n) }
    public static func convertSystemUnitsToHostTime(_ u: UInt64) -> CMTime { CMTime(value: Int64(clamping: u).multipliedReportingOverflow(by: unit.n).partialValue / unit.of, timescale: 1_000_000_000) }
}
public func CMClockGetTypeID() -> CFTypeID { 281 }
public func CMClockGetHostTimeClock() -> CMClock { .hostTimeClock }
public func CMClockGetTime(_ c: CMClock) -> CMTime { c.time }
public func CMClockInvalidate(_ c: CMClock) { c.invalidate() }
public func CMClockGetAnchorTime(_ c: CMClock, clockTimeOut a: UnsafeMutablePointer<CMTime>, referenceClockTimeOut b: UnsafeMutablePointer<CMTime>) -> OSStatus {
    guard let t = try? c.anchorTime() else { return -12746 }
    (a.pointee, b.pointee) = t
    return 0
}
public func CMClockConvertHostTimeToSystemUnits(_ t: CMTime) -> UInt64 { CMClock.convertHostTimeToSystemUnits(t) }
public func CMClockMakeHostTimeFromSystemUnits(_ u: UInt64) -> CMTime { CMClock.convertSystemUnitsToHostTime(u) }
public func CMClockMightDrift(_ a: CMClock, otherClock b: CMClock) -> Bool { a.mightDrift(relativeTo: b) }
/// The clock of whatever plays sound: nothing does here, so it goes with the phone's own.
public func CMAudioClockCreate(allocator: CFAllocator?, clockOut: UnsafeMutablePointer<CMClock?>) -> OSStatus { clockOut.pointee = CMClock(); return 0 }

private func sync(_ c: CMClockOrTimebase) -> any CMSyncProtocol { c as! any CMSyncProtocol }
public func CMSyncGetTime(_ c: CMClockOrTimebase) -> CMTime { sync(c).time }
public func CMSyncGetRelativeRate(_ a: CMClockOrTimebase, relativeTo b: CMClockOrTimebase) -> Float64 { func go<A: CMSyncProtocol, B: CMSyncProtocol>(_ a: A, _ b: B) -> Double { a.rate(relativeTo: b) }; return go(sync(a), sync(b)) }
public func CMSyncGetRelativeRateAndAnchorTime(_ a: CMClockOrTimebase, relativeTo b: CMClockOrTimebase, relativeRateOut r: UnsafeMutablePointer<Float64>?, anchorTimeOut at: UnsafeMutablePointer<CMTime>?, relativeToAnchorTimeOut of: UnsafeMutablePointer<CMTime>?) -> OSStatus {
    func go<A: CMSyncProtocol, B: CMSyncProtocol>(_ a: A, _ b: B) -> (rate: Double, anchorTime: CMTime, referenceTime: CMTime)? { try? a.rateAndAnchorTime(relativeTo: b) }
    guard let all = go(sync(a), sync(b)) else { return -12753 }
    r?.pointee = all.rate; at?.pointee = all.anchorTime; of?.pointee = all.referenceTime
    return 0
}
public func CMSyncConvertTime(_ t: CMTime, from a: CMClockOrTimebase, to b: CMClockOrTimebase) -> CMTime { func go<A: CMSyncProtocol, B: CMSyncProtocol>(_ a: A, _ b: B) -> CMTime { a.convertTime(t, to: b) }; return go(sync(a), sync(b)) }
public func CMSyncMightDrift(_ a: CMClockOrTimebase, _ b: CMClockOrTimebase) -> Bool { false }

public final class CMTimebase: NSObject, CMSyncProtocol, _CFKind, @unchecked Sendable {
    public typealias T = CMTimebase
    public enum Error {
        public static let missingRequiredParameter = failure(-12748), invalidParameter = failure(-12749), allocationFailed = failure(-12750), timerIntervalTooShort = failure(-12751), readOnly = failure(-12757)
    }
    public struct NotificationKey: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue }; public static let eventTime = Self(rawValue: kCMTimebaseNotificationKey_EventTime) }
    public static let effectiveRateChanged = NSNotification.Name(kCMTimebaseNotification_EffectiveRateChanged as String), timeJumped = NSNotification.Name(kCMTimebaseNotification_TimeJumped as String)
    public static let farFuture: CFAbsoluteTime = kCMTimebaseFarFutureCFAbsoluteTime, veryLongTimeInterval: CFTimeInterval = kCMTimebaseVeryLongCFTimeInterval
    public static var typeID: CFTypeID { CMTimebaseGetTypeID() }
    public var _cfType: CFTypeID { CMTimebaseGetTypeID() }

    private let lock = NSRecursiveLock()
    public private(set) var source: any CMSyncProtocol
    public private(set) var rate = 0.0
    /// What it showed when its source showed something
    private var own = CMTime.zero, then: CMTime
    private struct Alarm { let timer: AnyObject, set: (Double?) -> Void; var at = CMTime.invalid }
    private struct Weak { weak var it: CMTimebase? }
    private var alarms: [Alarm] = [], children: [Weak] = []

    public init(sourceClock c: CMClock) throws { (source, then) = (c, c.time); super.init() }
    public init(sourceTimebase b: CMTimebase) throws { (source, then) = (b, b.time); super.init(); b.adopt(self) }
    public init(referencing o: CMTimebase) { (source, rate, own, then) = (o.source, o.rate, o.own, o.then); super.init(); (source as? CMTimebase)?.adopt(self) }
    private func adopt(_ b: CMTimebase) { lock.lock(); defer { lock.unlock() }; children.removeAll { $0.it == nil || $0.it === b }; children.append(Weak(it: b)) }

    fileprivate func shown(at s: CMTime) -> CMTime { lock.lock(); defer { lock.unlock() }; return rate == 0 ? own : rate == 1 ? own + (s - then) : own + CMTimeMultiplyByFloat64(s - then, multiplier: rate) }
    fileprivate func sources(at t: CMTime) -> CMTime { lock.lock(); defer { lock.unlock() }; return rate == 1 ? then + (t - own) : then + CMTimeMultiplyByFloat64(t - own, multiplier: 1 / rate) }
    public var time: CMTime { shown(at: source.time) }
    public func time(withTimescale s: CMTimeScale, rounding: CMTimeRoundingMethod = .default) -> CMTime { time.convertScale(s, method: rounding) }
    public var effectiveRate: Double { rate * ((source as? CMTimebase)?.effectiveRate ?? 1) }
    public var timeAndRate: (time: CMTime, rate: Double) { lock.lock(); defer { lock.unlock() }; return (time, rate) }
    public var sourceClock: CMClock? { source as? CMClock }
    public var sourceTimebase: CMTimebase? { source as? CMTimebase }
    public var ultimateSourceClock: CMClock { sourceClock ?? sourceTimebase!.ultimateSourceClock }

    fileprivate func set(rate r: Double? = nil, own t: CMTime? = nil, at s: CMTime? = nil, source o: (any CMSyncProtocol)? = nil) -> OSStatus {
        guard t?.isNumeric ?? true, s?.isNumeric ?? true, r?.isFinite ?? true else { return -12749 }
        lock.lock()
        let was = (time, effectiveRate)
        if let o {
            if let b = o as? CMTimebase { var up: CMTimebase? = b; while let u = up { if u === self { lock.unlock(); return -12749 }; up = u.sourceTimebase } }
            (own, then) = (time, o.time)
            sourceTimebase?.forget(self)
            source = o
            (o as? CMTimebase)?.adopt(self)
        } else if t == nil { (own, then) = (time, source.time) }
        if let r { rate = r }
        if let t { (own, then) = (t, s ?? source.time) }
        let now = time
        lock.unlock()
        // As if it had been so all along: then nothing jumped.
        changed(rate: was.1 != effectiveRate, jumped: (t != nil || o != nil) && abs((now - was.0).seconds) > 0.001, at: now)
        return 0
    }
    private func forget(_ b: CMTimebase) { lock.lock(); defer { lock.unlock() }; children.removeAll { $0.it == nil || $0.it === b } }
    private func changed(rate r: Bool, jumped: Bool, at now: CMTime) {
        lock.lock()
        let (waiting, under) = (alarms, children.compactMap(\.it))
        lock.unlock()
        for a in waiting { aim(a) }
        func tell(_ n: NSNotification.Name) { NotificationCenter.default.post(name: n, object: self, userInfo: [kCMTimebaseNotificationKey_EventTime as String: CMTimeCopyAsDictionary(now, allocator: nil)!]) }
        if r { tell(Self.effectiveRateChanged) }
        if jumped { tell(Self.timeJumped) }
        for b in under { b.changed(rate: r, jumped: jumped, at: b.time) }
    }
    public func setTime(_ t: CMTime) throws { try done(set(own: t)) }
    public func setRate(_ r: Double) throws { try done(set(rate: r)) }
    public func setAnchorTime(_ t: CMTime, referenceTime s: CMTime) throws { try done(set(own: t, at: s)) }
    public func setRateAndAnchorTime(rate r: Double, anchorTime t: CMTime, referenceTime s: CMTime) throws { try done(set(rate: r, own: t, at: s)) }
    /// Who waits for what it tells is told at once here.
    public func notificationBarrier() throws {}

    // MARK: Timers

    /// How long until it shows that, in the time that timers go by
    private func aim(_ a: Alarm) {
        let r = effectiveRate
        a.set(a.at.isNumeric && r != 0 ? max(0, (a.at - time).seconds / r) : nil)
    }
    fileprivate func add(_ timer: AnyObject, _ set: @escaping (Double?) -> Void) -> OSStatus {
        lock.lock()
        alarms.append(Alarm(timer: timer, set: set))
        lock.unlock()
        set(nil)
        return 0
    }
    fileprivate func remove(_ timer: AnyObject) -> OSStatus { lock.lock(); defer { lock.unlock() }; let n = alarms.count; alarms.removeAll { $0.timer === timer }; return n == alarms.count ? -12749 : 0 }
    fileprivate func aim(_ timer: AnyObject, _ t: CMTime?) -> OSStatus {
        lock.lock()
        guard let i = alarms.firstIndex(where: { $0.timer === timer }) else { lock.unlock(); return -12749 }
        alarms[i].at = t ?? .invalid
        let a = alarms[i]
        lock.unlock()
        if t == nil { a.set(0) } else { aim(a) }
        return 0
    }
    fileprivate func add(_ t: Timer) -> OSStatus { t.timeInterval < 1e7 ? -12751 : add(t) { [unowned t] s in t.fireDate = s.map { Date(timeIntervalSinceNow: $0) } ?? Date(timeIntervalSinceReferenceDate: Self.farFuture) } }
    fileprivate func add(source t: any DispatchSourceTimer) -> OSStatus { add(t as AnyObject) { [unowned o = t as AnyObject] s in (o as! any DispatchSourceTimer).schedule(deadline: s.map { .now() + $0 } ?? .distantFuture) } }
    public func addTimer(_ t: Timer, on r: RunLoop) throws { try done(add(t)) }
    public func addTimer<T: DispatchSourceTimer>(_ t: T) throws { try done(add(source: t)) }
    public func removeTimer(_ t: Timer) throws { try done(remove(t)) }
    public func removeTimer<T: DispatchSourceTimer>(_ t: T) throws { try done(remove(t as AnyObject)) }
    public func setTimerNextFireTime(_ t: Timer, fireTime: CMTime) throws { try done(aim(t, fireTime)) }
    public func setTimerNextFireTime<T: DispatchSourceTimer>(_ t: T, fireTime: CMTime) throws { try done(aim(t as AnyObject, fireTime)) }
    public func setTimerToFireImmediately(_ t: Timer) throws { try done(aim(t, nil)) }
    public func setTimerToFireImmediately<T: DispatchSourceTimer>(_ t: T) throws { try done(aim(t as AnyObject, nil)) }
}
public func CMTimebaseGetTypeID() -> CFTypeID { 282 }
public func CMTimebaseCreateWithSourceClock(allocator: CFAllocator?, sourceClock c: CMClock, timebaseOut out: UnsafeMutablePointer<CMTimebase?>) -> OSStatus { out.pointee = try? CMTimebase(sourceClock: c); return 0 }
public func CMTimebaseCreateWithSourceTimebase(allocator: CFAllocator?, sourceTimebase b: CMTimebase, timebaseOut out: UnsafeMutablePointer<CMTimebase?>) -> OSStatus { out.pointee = try? CMTimebase(sourceTimebase: b); return 0 }
public func CMTimebaseCopySource(_ b: CMTimebase) -> CMClockOrTimebase { b.source as AnyObject }
public func CMTimebaseCopySourceClock(_ b: CMTimebase) -> CMClock? { b.sourceClock }
public func CMTimebaseCopySourceTimebase(_ b: CMTimebase) -> CMTimebase? { b.sourceTimebase }
public func CMTimebaseCopyUltimateSourceClock(_ b: CMTimebase) -> CMClock { b.ultimateSourceClock }
public func CMTimebaseGetTime(_ b: CMTimebase) -> CMTime { b.time }
public func CMTimebaseGetTimeWithTimeScale(_ b: CMTimebase, timescale: CMTimeScale, method: CMTimeRoundingMethod) -> CMTime { b.time(withTimescale: timescale, rounding: method) }
public func CMTimebaseGetTimeAndRate(_ b: CMTimebase, timeOut: UnsafeMutablePointer<CMTime>?, rateOut: UnsafeMutablePointer<Float64>?) -> OSStatus { let t = b.timeAndRate; timeOut?.pointee = t.time; rateOut?.pointee = t.rate; return 0 }
public func CMTimebaseSetTime(_ b: CMTimebase, time: CMTime) -> OSStatus { b.set(own: time) }
public func CMTimebaseSetSourceClock(_ b: CMTimebase, _ c: CMClock) -> OSStatus { b.set(source: c) }
public func CMTimebaseSetSourceTimebase(_ b: CMTimebase, _ o: CMTimebase) -> OSStatus { b.set(source: o) }
public func CMTimebaseSetAnchorTime(_ b: CMTimebase, timebaseTime: CMTime, immediateSourceTime: CMTime) -> OSStatus { b.set(own: timebaseTime, at: immediateSourceTime) }
public func CMTimebaseGetRate(_ b: CMTimebase) -> Float64 { b.rate }
public func CMTimebaseGetEffectiveRate(_ b: CMTimebase) -> Float64 { b.effectiveRate }
public func CMTimebaseSetRate(_ b: CMTimebase, rate: Float64) -> OSStatus { b.set(rate: rate) }
public func CMTimebaseSetRateAndAnchorTime(_ b: CMTimebase, rate: Float64, anchorTime: CMTime, immediateSourceTime: CMTime) -> OSStatus { b.set(rate: rate, own: anchorTime, at: immediateSourceTime) }
public func CMTimebaseAddTimer(_ b: CMTimebase, timer: CFRunLoopTimer, runloop: CFRunLoop) -> OSStatus { b.add(timer) }
public func CMTimebaseRemoveTimer(_ b: CMTimebase, timer: CFRunLoopTimer) -> OSStatus { b.remove(timer) }
public func CMTimebaseSetTimerNextFireTime(_ b: CMTimebase, timer: CFRunLoopTimer, fireTime: CMTime, flags: UInt32) -> OSStatus { b.aim(timer, fireTime) }
public func CMTimebaseSetTimerToFireImmediately(_ b: CMTimebase, timer: CFRunLoopTimer) -> OSStatus { b.aim(timer, nil) }
public func CMTimebaseAddTimerDispatchSource(_ b: CMTimebase, timerSource: dispatch_source_t) -> OSStatus { (timerSource as? any DispatchSourceTimer).map { b.add(source: $0) } ?? -12749 }
public func CMTimebaseRemoveTimerDispatchSource(_ b: CMTimebase, timerSource: dispatch_source_t) -> OSStatus { b.remove(timerSource as AnyObject) }
public func CMTimebaseSetTimerDispatchSourceNextFireTime(_ b: CMTimebase, timerSource: dispatch_source_t, fireTime: CMTime, flags: UInt32) -> OSStatus { b.aim(timerSource as AnyObject, fireTime) }
public func CMTimebaseSetTimerDispatchSourceToFireImmediately(_ b: CMTimebase, timerSource: dispatch_source_t) -> OSStatus { b.aim(timerSource as AnyObject, nil) }
public func CMTimebaseNotificationBarrier(_ b: CMTimebase) -> OSStatus { 0 }
public var CMTIMEBASE_USE_SOURCE_TERMINOLOGY: Int32 { 1 }
public var COREMEDIA_SUPPORTS_GENLOCK_CLOCK: Int32 { 0 }

// What they were called before
@available(*, deprecated) extension CMTimebase {
    public var master: any CMSyncProtocol { source }
    public var masterClock: CMClock? { sourceClock }
    public var masterTimebase: CMTimebase? { sourceTimebase }
    public var ultimateMasterClock: CMClock { ultimateSourceClock }
    public convenience init(masterClock c: CMClock) throws { try self.init(sourceClock: c) }
    public convenience init(masterTimebase b: CMTimebase) throws { try self.init(sourceTimebase: b) }
}
public func CMTimebaseCreateWithMasterClock(allocator: CFAllocator?, masterClock c: CMClock, timebaseOut out: UnsafeMutablePointer<CMTimebase?>) -> OSStatus { CMTimebaseCreateWithSourceClock(allocator: nil, sourceClock: c, timebaseOut: out) }
public func CMTimebaseCreateWithMasterTimebase(allocator: CFAllocator?, masterTimebase b: CMTimebase, timebaseOut out: UnsafeMutablePointer<CMTimebase?>) -> OSStatus { CMTimebaseCreateWithSourceTimebase(allocator: nil, sourceTimebase: b, timebaseOut: out) }
public func CMTimebaseCopyMaster(_ b: CMTimebase) -> CMClockOrTimebase { CMTimebaseCopySource(b) }
public func CMTimebaseCopyMasterClock(_ b: CMTimebase) -> CMClock? { b.sourceClock }
public func CMTimebaseCopyMasterTimebase(_ b: CMTimebase) -> CMTimebase? { b.sourceTimebase }
public func CMTimebaseCopyUltimateMasterClock(_ b: CMTimebase) -> CMClock { b.ultimateSourceClock }
public func CMTimebaseGetMaster(_ b: CMTimebase) -> CMClockOrTimebase? { CMTimebaseCopySource(b) }
public func CMTimebaseGetMasterClock(_ b: CMTimebase) -> CMClock? { b.sourceClock }
public func CMTimebaseGetMasterTimebase(_ b: CMTimebase) -> CMTimebase? { b.sourceTimebase }
public func CMTimebaseGetUltimateMasterClock(_ b: CMTimebase) -> CMClock? { b.ultimateSourceClock }
public func CMTimebaseSetMasterClock(_ b: CMTimebase, _ c: CMClock) -> OSStatus { b.set(source: c) }
public func CMTimebaseSetMasterTimebase(_ b: CMTimebase, _ o: CMTimebase) -> OSStatus { b.set(source: o) }
@discardableResult public func CMTimebaseSetAnchorTime(_ b: CMTimebase, timebaseTime: CMTime, immediateMasterTime: CMTime) -> OSStatus { b.set(own: timebaseTime, at: immediateMasterTime) }
@discardableResult public func CMTimebaseSetRateAndAnchorTime(_ b: CMTimebase, rate: Float64, anchorTime: CMTime, immediateMasterTime: CMTime) -> OSStatus { b.set(rate: rate, own: anchorTime, at: immediateMasterTime) }
