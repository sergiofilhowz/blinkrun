// Things that wait in a row, and who is told when there are many or few of them.

public typealias CMBufferQueueTriggerToken = OpaquePointer
public typealias CMBufferQueueTriggerCondition = Int32
public typealias CMBufferQueueTriggerCallback = (UnsafeMutableRawPointer?, CMBufferQueueTriggerToken) -> Void
public typealias CMBufferQueueTriggerHandler = (CMBufferQueueTriggerToken) -> Void
public typealias CMBufferGetTimeCallback = (CMBuffer, UnsafeMutableRawPointer?) -> CMTime
public typealias CMBufferGetBooleanCallback = (CMBuffer, UnsafeMutableRawPointer?) -> DarwinBoolean
public typealias CMBufferGetSizeCallback = (CMBuffer, UnsafeMutableRawPointer?) -> Int
public typealias CMBufferCompareCallback = (CMBuffer, CMBuffer, UnsafeMutableRawPointer?) -> CFComparisonResult
public typealias CMBufferGetTimeHandler = (CMBuffer) -> CMTime
public typealias CMBufferGetBooleanHandler = (CMBuffer) -> Bool
public typealias CMBufferGetSizeHandler = (CMBuffer) -> Int
public typealias CMBufferCompareHandler = (CMBuffer, CMBuffer) -> CFComparisonResult
public typealias CMBufferValidationHandler = (CMBufferQueue, CMBuffer) -> OSStatus
public typealias CMBufferValidationCallback = (CMBufferQueue, CMBuffer, UnsafeMutableRawPointer?) -> OSStatus
public var kCMBufferQueueTrigger_WhenDurationBecomesLessThan: CMBufferQueueTriggerCondition { 1 }
public var kCMBufferQueueTrigger_WhenDurationBecomesLessThanOrEqualTo: CMBufferQueueTriggerCondition { 2 }
public var kCMBufferQueueTrigger_WhenDurationBecomesGreaterThan: CMBufferQueueTriggerCondition { 3 }
public var kCMBufferQueueTrigger_WhenDurationBecomesGreaterThanOrEqualTo: CMBufferQueueTriggerCondition { 4 }
public var kCMBufferQueueTrigger_WhenMinPresentationTimeStampChanges: CMBufferQueueTriggerCondition { 5 }
public var kCMBufferQueueTrigger_WhenMaxPresentationTimeStampChanges: CMBufferQueueTriggerCondition { 6 }
public var kCMBufferQueueTrigger_WhenDataBecomesReady: CMBufferQueueTriggerCondition { 7 }
public var kCMBufferQueueTrigger_WhenEndOfDataReached: CMBufferQueueTriggerCondition { 8 }
public var kCMBufferQueueTrigger_WhenReset: CMBufferQueueTriggerCondition { 9 }
public var kCMBufferQueueTrigger_WhenBufferCountBecomesLessThan: CMBufferQueueTriggerCondition { 10 }
public var kCMBufferQueueTrigger_WhenBufferCountBecomesGreaterThan: CMBufferQueueTriggerCondition { 11 }
public var kCMBufferQueueTrigger_WhenDurationBecomesGreaterThanOrEqualToAndBufferCountBecomesGreaterThan: CMBufferQueueTriggerCondition { 12 }

@_foreign public struct CMBufferCallbacks {
    public var version: UInt32, refcon: UnsafeMutableRawPointer?, getDecodeTimeStamp: CMBufferGetTimeCallback?, getPresentationTimeStamp: CMBufferGetTimeCallback?, getDuration: CMBufferGetTimeCallback
    public var isDataReady: CMBufferGetBooleanCallback?, compare: CMBufferCompareCallback?, dataBecameReadyNotification: Unmanaged<CFString>?, getSize: CMBufferGetSizeCallback?
    public init(version: UInt32, refcon: UnsafeMutableRawPointer?, getDecodeTimeStamp: CMBufferGetTimeCallback?, getPresentationTimeStamp: CMBufferGetTimeCallback?, getDuration: @escaping CMBufferGetTimeCallback, isDataReady: CMBufferGetBooleanCallback?, compare: CMBufferCompareCallback?, dataBecameReadyNotification: Unmanaged<CFString>?, getSize: CMBufferGetSizeCallback?) {
        (self.version, self.refcon, self.getDecodeTimeStamp, self.getPresentationTimeStamp, self.getDuration) = (version, refcon, getDecodeTimeStamp, getPresentationTimeStamp, getDuration)
        (self.isDataReady, self.compare, self.dataBecameReadyNotification, self.getSize) = (isDataReady, compare, dataBecameReadyNotification, getSize)
    }
}

public final class CMBufferQueue: NSObject, _CFKind, @unchecked Sendable {
    public typealias T = CMBufferQueue
    public typealias TriggerToken = CMBufferQueueTriggerToken
    public enum Error {
        public static let allocationFailed = failure(-12760), requiredParameterMissing = failure(-12761), invalidCMBufferCallbacksStruct = failure(-12762), enqueueAfterEndOfData = failure(-12763), queueIsFull = failure(-12764)
        public static let badTriggerDuration = failure(-12765), cannotModifyQueueFromTriggerCallback = failure(-12766), invalidTriggerCondition = failure(-12767), invalidTriggerToken = failure(-12768), invalidBuffer = failure(-12769)
    }
    public enum TriggerCondition {
        case whenDurationBecomesLessThan(CMTime), whenDurationBecomesLessThanOrEqualTo(CMTime), whenDurationBecomesGreaterThan(CMTime), whenDurationBecomesGreaterThanOrEqualTo(CMTime)
        case whenMinPresentationTimeStampChanges, whenMaxPresentationTimeStampChanges, whenDataBecomesReady, whenEndOfDataReached, whenReset
        case whenBufferCountBecomesLessThan(CMItemCount), whenBufferCountBecomesGreaterThan(CMItemCount)
    }
    /// How the queue finds out about what is in it
    public struct Handlers {
        public struct Builder {
            fileprivate var all: Handlers
            public var dataBecameReadyNotification: String? { get { all.dataBecameReadyNotification } set { all.dataBecameReadyNotification = newValue } }
            public mutating func getDecodeTimeStamp(_ f: @escaping CMBufferGetTimeHandler) { all.getDecodeTimeStamp = f }
            public mutating func getPresentationTimeStamp(_ f: @escaping CMBufferGetTimeHandler) { all.getPresentationTimeStamp = f }
            public mutating func getDuration(_ f: @escaping CMBufferGetTimeHandler) { all.getDuration = f }
            public mutating func isDataReady(_ f: @escaping CMBufferGetBooleanHandler) { all.isDataReady = f }
            public mutating func compare(_ f: @escaping CMBufferCompareHandler) { all.compare = f }
            public mutating func getSize(_ f: @escaping CMBufferGetSizeHandler) { all.getSize = f }
        }
        public fileprivate(set) var getDecodeTimeStamp: CMBufferGetTimeHandler?, getPresentationTimeStamp: CMBufferGetTimeHandler?, getDuration: CMBufferGetTimeHandler = { _ in .invalid }
        public fileprivate(set) var isDataReady: CMBufferGetBooleanHandler?, compare: CMBufferCompareHandler?, dataBecameReadyNotification: String?, getSize: CMBufferGetSizeHandler?
        fileprivate init() {}
        public init(withHandlers f: (inout Builder) -> Void) { self = Self().withHandlers(f) }
        public func withHandlers(_ f: (inout Builder) -> Void) -> Handlers { var b = Builder(all: self); f(&b); return b.all }
        public static let unsortedSampleBuffers = Self { b in
            b.getDecodeTimeStamp { ($0 as! CMSampleBuffer).decodeTimeStamp }
            b.getPresentationTimeStamp { ($0 as! CMSampleBuffer).presentationTimeStamp }
            b.getDuration { ($0 as! CMSampleBuffer).duration }
            b.isDataReady { CMSampleBufferDataIsReady($0 as! CMSampleBuffer) }
            b.getSize { ($0 as! CMSampleBuffer).totalSampleSize }
            b.dataBecameReadyNotification = CMSampleBuffer.dataBecameReady.rawValue
        }
        public static let outputPTSSortedSampleBuffers = unsortedSampleBuffers.withHandlers { b in
            b.getDecodeTimeStamp { ($0 as! CMSampleBuffer).outputDecodeTimeStamp }
            b.getPresentationTimeStamp { ($0 as! CMSampleBuffer).outputPresentationTimeStamp }
            b.getDuration { ($0 as! CMSampleBuffer).outputDuration }
            b.compare { CFComparisonResult(rawValue: CFIndex(CMTimeCompare(($0 as! CMSampleBuffer).outputPresentationTimeStamp, ($1 as! CMSampleBuffer).outputPresentationTimeStamp)))! }
        }
        fileprivate init(_ c: CMBufferCallbacks) {
            let r = c.refcon
            if let f = c.getDecodeTimeStamp { getDecodeTimeStamp = { f($0, r) } }
            if let f = c.getPresentationTimeStamp { getPresentationTimeStamp = { f($0, r) } }
            if let f = c.isDataReady { isDataReady = { f($0, r).boolValue } }
            if let f = c.compare { compare = { f($0, $1, r) } }
            if let f = c.getSize { getSize = { f($0, r) } }
            getDuration = { c.getDuration($0, r) }
            dataBecameReadyNotification = c.dataBecameReadyNotification?.takeUnretainedValue() as String?
        }
        /// The same for C, which has one pointer for what goes along: these need none.
        fileprivate var inC: CMBufferCallbacks {
            CMBufferCallbacks(version: 1, refcon: nil, getDecodeTimeStamp: getDecodeTimeStamp.map { f in { b, _ in f(b) } }, getPresentationTimeStamp: getPresentationTimeStamp.map { f in { b, _ in f(b) } }, getDuration: { b, _ in self.getDuration(b) },
                              isDataReady: isDataReady.map { f in { b, _ in DarwinBoolean(f(b)) } }, compare: compare.map { f in { a, b, _ in f(a, b) } }, dataBecameReadyNotification: dataBecameReadyNotification.map { .passRetained($0 as CFString) }, getSize: getSize.map { f in { b, _ in f(b) } })
        }
        private static func lasting(_ h: Handlers) -> UnsafePointer<CMBufferCallbacks> { let p = UnsafeMutablePointer<CMBufferCallbacks>.allocate(capacity: 1); p.initialize(to: h.inC); return UnsafePointer(p) }
        nonisolated(unsafe) fileprivate static let unsortedInC = lasting(unsortedSampleBuffers), sortedInC = lasting(outputPTSSortedSampleBuffers)
    }
    private struct Trigger { let token: TriggerToken, when: CMBufferQueueTriggerCondition, time: CMTime, count: Int, tell: (TriggerToken) -> Void; var was = false }

    private let lock = NSRecursiveLock(), most: Int, h: Handlers
    private var all: [CMBuffer] = [], ended = false, triggers: [Trigger] = [], next = 1, telling = false, watch: (any NSObjectProtocol)?
    fileprivate var check: CMBufferValidationHandler?
    public init(capacity: CMItemCount, handlers: Handlers) throws {
        if capacity < 0 { throw Error.requiredParameterMissing }
        (most, h) = (capacity, handlers)
        super.init()
        if let n = h.dataBecameReadyNotification { watch = NotificationCenter.default.addObserver(forName: NSNotification.Name(n), object: nil, queue: nil) { [weak self] n in if let self, self.holds(n.object as AnyObject?) { self.changed() } } }
    }
    public init(referencing o: CMBufferQueue) { (most, h, all, ended, check) = (o.most, o.h, o.all, o.ended, o.check) }
    deinit { if let watch { NotificationCenter.default.removeObserver(watch) } }
    public class var typeID: CFTypeID { CMBufferQueueGetTypeID() }
    public var _cfType: CFTypeID { CMBufferQueueGetTypeID() }
    private func holds(_ o: AnyObject?) -> Bool { with { all.contains { $0 === o } } }
    private func with<R>(_ body: () throws -> R) rethrows -> R { lock.lock(); defer { lock.unlock() }; return try body() }

    public func enqueue(_ b: CMBuffer) throws {
        try with {
            if telling { throw Error.cannotModifyQueueFromTriggerCallback }
            if ended { throw Error.enqueueAfterEndOfData }
            if most > 0, all.count >= most { throw Error.queueIsFull }
            if let check { try done(check(self, b)) }
            // Behind those that are its equals
            let at = h.compare.flatMap { f in all.lastIndex { f($0, b) != .compareGreaterThan }.map { $0 + 1 } ?? 0 } ?? all.count
            let was = ends
            all.insert(b, at: at)
            changed(was)
        }
    }
    public func dequeue() -> CMBuffer? { with { if all.isEmpty || telling { return nil }; let was = ends, b = all.removeFirst(); changed(was); return b } }
    public func dequeueIfDataReady() -> CMBuffer? { with { firstIsReady ? dequeue() : nil } }
    private var firstIsReady: Bool { all.first.map { h.isDataReady?($0) ?? true } ?? false }
    public func markEndOfData() throws { with { ended = true; changed() } }
    public func reset() throws { try reset { _ in } }
    public func reset(_ body: (CMBuffer) throws -> ()) throws {
        try with {
            let (gone, was) = (all, ends)
            (all, ended) = ([], false)
            try gone.forEach(body)
            changed(was, reset: true)
        }
    }

    // MARK: What there is

    public var head: CMBuffer? { with { all.first } }
    public var isEmpty: Bool { with { all.isEmpty } }
    public var bufferCount: CMItemCount { with { all.count } }
    public var containsEndOfData: Bool { with { ended } }
    public var isAtEndOfData: Bool { with { ended && all.isEmpty } }
    public var totalSize: Int { with { h.getSize.map { f in all.reduce(0) { $0 + f($1) } } ?? 0 } }
    public var duration: CMTime { with { all.reduce(CMTime.zero) { $0 + h.getDuration($1) } } }
    private func times(_ f: CMBufferGetTimeHandler?) -> [CMTime] { with { f.map { all.map($0) } ?? [] } }
    public var firstDecodeTimeStamp: CMTime { times(h.getDecodeTimeStamp).first ?? .invalid }
    public var firstPresentationTimeStamp: CMTime { times(h.getPresentationTimeStamp).first ?? .invalid }
    public var minDecodeTimeStamp: CMTime { times(h.getDecodeTimeStamp).min() ?? .invalid }
    public var minPresentationTimeStamp: CMTime { times(h.getPresentationTimeStamp).min() ?? .invalid }
    public var maxPresentationTimeStamp: CMTime { times(h.getPresentationTimeStamp).max() ?? .invalid }
    public var endPresentationTimeStamp: CMTime { times { self.h.getPresentationTimeStamp!($0) + self.h.getDuration($0) }.max() ?? .invalid }
    public struct Buffers: Sequence {
        fileprivate let all: [CMBuffer]
        public func makeIterator() -> IndexingIterator<[CMBuffer]> { all.makeIterator() }
    }
    public var buffers: Buffers { with { Buffers(all: all) } }
    public func setValidationHandler(_ f: @escaping (CMBufferQueue, CMBuffer) throws -> Void) { check = { q, b in do { try f(q, b); return 0 } catch { return OSStatus((error as NSError).code) } } }

    // MARK: Triggers

    /// The earliest and the latest there is, of which a trigger is told when it is another
    private var ends: (CMTime, CMTime) { triggers.contains { $0.when == 5 || $0.when == 6 } ? (minPresentationTimeStamp, maxPresentationTimeStamp) : (.invalid, .invalid) }
    private func holds(_ t: Trigger) -> Bool {
        switch t.when {
        case 1: duration < t.time
        case 2: duration <= t.time
        case 3: duration > t.time
        case 4: duration >= t.time
        case 7: firstIsReady
        case 8: isAtEndOfData
        case 10: all.count < t.count
        case 11: all.count > t.count
        case 12: duration >= t.time && all.count > t.count
        default: false
        }
    }
    private func changed(_ was: (CMTime, CMTime)? = nil, reset: Bool = false) {
        if triggers.isEmpty { return }
        let now = ends
        telling = true
        defer { telling = false }
        for i in triggers.indices {
            let holds = holds(triggers[i]), moved = was.map { triggers[i].when == 5 && $0.0 != now.0 || triggers[i].when == 6 && $0.1 != now.1 } ?? false
            let tells = holds && !triggers[i].was || moved || reset && triggers[i].when == 9
            triggers[i].was = holds
            if tells { triggers[i].tell(triggers[i].token) }
        }
    }
    fileprivate func install(_ c: CMBufferQueueTriggerCondition, _ time: CMTime, _ n: Int, _ tell: CMBufferQueueTriggerHandler?, _ out: UnsafeMutablePointer<TriggerToken?>? = nil) throws -> TriggerToken {
        guard 1...12 ~= c else { throw Error.invalidTriggerCondition }
        if 1...4 ~= c, !time.isNumeric { throw Error.badTriggerDuration }
        return with {
            let token = TriggerToken(bitPattern: next * 16)!
            next += 1
            var t = Trigger(token: token, when: c, time: time, count: n, tell: tell ?? { _ in })
            t.was = holds(t)
            triggers.append(t)
            out?.pointee = token
            if t.was { t.tell(token) }
            return token
        }
    }
    public func installTrigger(condition c: TriggerCondition, _ body: CMBufferQueueTriggerHandler? = nil) throws -> TriggerToken {
        switch c {
        case .whenDurationBecomesLessThan(let t): try install(1, t, 0, body)
        case .whenDurationBecomesLessThanOrEqualTo(let t): try install(2, t, 0, body)
        case .whenDurationBecomesGreaterThan(let t): try install(3, t, 0, body)
        case .whenDurationBecomesGreaterThanOrEqualTo(let t): try install(4, t, 0, body)
        case .whenMinPresentationTimeStampChanges: try install(5, .invalid, 0, body)
        case .whenMaxPresentationTimeStampChanges: try install(6, .invalid, 0, body)
        case .whenDataBecomesReady: try install(7, .invalid, 0, body)
        case .whenEndOfDataReached: try install(8, .invalid, 0, body)
        case .whenReset: try install(9, .invalid, 0, body)
        case .whenBufferCountBecomesLessThan(let n): try install(10, .invalid, n, body)
        case .whenBufferCountBecomesGreaterThan(let n): try install(11, .invalid, n, body)
        }
    }
    public func removeTrigger(_ t: TriggerToken) throws { try with { let n = triggers.count; triggers.removeAll { $0.token == t }; if n == triggers.count { throw Error.invalidTriggerToken } } }
    public func testTrigger(_ t: TriggerToken) -> Bool { with { triggers.first { $0.token == t }.map { holds($0) } ?? false } }
}
private func status(_ body: () throws -> Void) -> OSStatus { do { try body(); return 0 } catch { return OSStatus((error as NSError).code) } }
public func CMBufferQueueGetTypeID() -> CFTypeID { 285 }
public func CMBufferQueueCreate(allocator: CFAllocator?, capacity: CMItemCount, callbacks: UnsafePointer<CMBufferCallbacks>, queueOut: UnsafeMutablePointer<CMBufferQueue?>) -> OSStatus { callbacks.pointee.version > 1 ? -12762 : status { queueOut.pointee = try CMBufferQueue(capacity: capacity, handlers: .init(callbacks.pointee)) } }
/// The handlers are a structure of blocks that Swift can't make.
public func CMBufferQueueCreateWithHandlers(_ allocator: CFAllocator?, _ capacity: CMItemCount, _ handlers: OpaquePointer, _ queueOut: UnsafeMutablePointer<CMBufferQueue?>) -> OSStatus { unready("a buffer queue by a pointer to handlers") }
public func CMBufferQueueGetCallbacksForUnsortedSampleBuffers() -> UnsafePointer<CMBufferCallbacks> { CMBufferQueue.Handlers.unsortedInC }
public func CMBufferQueueGetCallbacksForSampleBuffersSortedByOutputPTS() -> UnsafePointer<CMBufferCallbacks> { CMBufferQueue.Handlers.sortedInC }
public func CMBufferQueueEnqueue(_ q: CMBufferQueue, buffer b: CMBuffer) -> OSStatus { status { try q.enqueue(b) } }
public func CMBufferQueueDequeue(_ q: CMBufferQueue) -> CMBuffer? { q.dequeue() }
public func CMBufferQueueDequeueIfDataReady(_ q: CMBufferQueue) -> CMBuffer? { q.dequeueIfDataReady() }
public func CMBufferQueueGetHead(_ q: CMBufferQueue) -> CMBuffer? { q.head }
public func CMBufferQueueCopyHead(_ q: CMBufferQueue) -> CMBuffer? { q.head }
public func CMBufferQueueIsEmpty(_ q: CMBufferQueue) -> Bool { q.isEmpty }
public func CMBufferQueueMarkEndOfData(_ q: CMBufferQueue) -> OSStatus { status { try q.markEndOfData() } }
public func CMBufferQueueContainsEndOfData(_ q: CMBufferQueue) -> Bool { q.containsEndOfData }
public func CMBufferQueueIsAtEndOfData(_ q: CMBufferQueue) -> Bool { q.isAtEndOfData }
public func CMBufferQueueReset(_ q: CMBufferQueue) -> OSStatus { status { try q.reset() } }
public func CMBufferQueueResetWithCallback(_ q: CMBufferQueue, callback f: (CMBuffer, UnsafeMutableRawPointer?) -> Void, refcon: UnsafeMutableRawPointer?) -> OSStatus { status { try q.reset { f($0, refcon) } } }
public func CMBufferQueueGetBufferCount(_ q: CMBufferQueue) -> CMItemCount { q.bufferCount }
public func CMBufferQueueGetTotalSize(_ q: CMBufferQueue) -> Int { q.totalSize }
public func CMBufferQueueGetDuration(_ q: CMBufferQueue) -> CMTime { q.duration }
public func CMBufferQueueGetMinDecodeTimeStamp(_ q: CMBufferQueue) -> CMTime { q.minDecodeTimeStamp }
public func CMBufferQueueGetFirstDecodeTimeStamp(_ q: CMBufferQueue) -> CMTime { q.firstDecodeTimeStamp }
public func CMBufferQueueGetMinPresentationTimeStamp(_ q: CMBufferQueue) -> CMTime { q.minPresentationTimeStamp }
public func CMBufferQueueGetFirstPresentationTimeStamp(_ q: CMBufferQueue) -> CMTime { q.firstPresentationTimeStamp }
public func CMBufferQueueGetMaxPresentationTimeStamp(_ q: CMBufferQueue) -> CMTime { q.maxPresentationTimeStamp }
public func CMBufferQueueGetEndPresentationTimeStamp(_ q: CMBufferQueue) -> CMTime { q.endPresentationTimeStamp }
public func CMBufferQueueInstallTriggerHandler(_ q: CMBufferQueue, _ c: CMBufferQueueTriggerCondition, _ t: CMTime, _ out: UnsafeMutablePointer<CMBufferQueueTriggerToken?>?, _ f: CMBufferQueueTriggerHandler?) -> OSStatus { out == nil && f == nil ? -12761 : status { _ = try q.install(c, t, 0, f, out) } }
public func CMBufferQueueInstallTriggerHandlerWithIntegerThreshold(_ q: CMBufferQueue, _ c: CMBufferQueueTriggerCondition, _ n: CMItemCount, _ out: UnsafeMutablePointer<CMBufferQueueTriggerToken?>?, _ f: CMBufferQueueTriggerHandler?) -> OSStatus { out == nil && f == nil ? -12761 : c == 10 || c == 11 ? status { _ = try q.install(c, .invalid, n, f, out) } : -12767 }
public func CMBufferQueueInstallTriggerHandlerWithDurationAndIntegerThresholds(_ q: CMBufferQueue, _ c: CMBufferQueueTriggerCondition, _ t: CMTime, _ n: CMItemCount, _ out: UnsafeMutablePointer<CMBufferQueueTriggerToken?>?, _ f: CMBufferQueueTriggerHandler?) -> OSStatus { out == nil && f == nil ? -12761 : c == 12 ? status { _ = try q.install(c, t, n, f, out) } : -12767 }
public func CMBufferQueueInstallTrigger(_ q: CMBufferQueue, callback f: CMBufferQueueTriggerCallback?, refcon: UnsafeMutableRawPointer?, condition: CMBufferQueueTriggerCondition, time: CMTime, triggerTokenOut: UnsafeMutablePointer<CMBufferQueueTriggerToken?>?) -> OSStatus { CMBufferQueueInstallTriggerHandler(q, condition, time, triggerTokenOut, f.map { f in { f(refcon, $0) } }) }
public func CMBufferQueueInstallTriggerWithIntegerThreshold(_ q: CMBufferQueue, callback f: CMBufferQueueTriggerCallback?, refcon: UnsafeMutableRawPointer?, condition: CMBufferQueueTriggerCondition, threshold: CMItemCount, triggerTokenOut: UnsafeMutablePointer<CMBufferQueueTriggerToken?>?) -> OSStatus { CMBufferQueueInstallTriggerHandlerWithIntegerThreshold(q, condition, threshold, triggerTokenOut, f.map { f in { f(refcon, $0) } }) }
public func CMBufferQueueRemoveTrigger(_ q: CMBufferQueue, triggerToken t: CMBufferQueueTriggerToken) -> OSStatus { status { try q.removeTrigger(t) } }
public func CMBufferQueueTestTrigger(_ q: CMBufferQueue, triggerToken t: CMBufferQueueTriggerToken) -> Bool { q.testTrigger(t) }
public func CMBufferQueueCallForEachBuffer(_ q: CMBufferQueue, callback f: (CMBuffer, UnsafeMutableRawPointer?) -> OSStatus, refcon: UnsafeMutableRawPointer?) -> OSStatus { status { for b in q.buffers { try done(f(b, refcon)) } } }
public func CMBufferQueueSetValidationHandler(_ q: CMBufferQueue, _ f: @escaping CMBufferValidationHandler) -> OSStatus { q.check = f; return 0 }
public func CMBufferQueueSetValidationCallback(_ q: CMBufferQueue, callback f: @escaping CMBufferValidationCallback, refcon: UnsafeMutableRawPointer?) -> OSStatus { q.check = { f($0, $1, refcon) }; return 0 }

// MARK: A simple one

/// Pointers in a row: whose they are is their owner's business.
public final class CMSimpleQueue: NSObject, _CFKind, @unchecked Sendable {
    public typealias T = CMSimpleQueue
    public enum Error { public static let allocationFailed = failure(-12770), requiredParameterMissing = failure(-12771), parameterOutOfRange = failure(-12772), queueIsFull = failure(-12773) }
    private let lock = NSLock()
    private var all: [UnsafeRawPointer] = []
    public let capacity: Int
    public init(capacity: Int) throws { if capacity <= 0 { throw Error.parameterOutOfRange }; self.capacity = capacity }
    public init(referencing o: CMSimpleQueue) { (capacity, all) = (o.capacity, o.all) }
    public static var typeID: CFTypeID { CMSimpleQueueGetTypeID() }
    public var _cfType: CFTypeID { CMSimpleQueueGetTypeID() }
    public func enqueue(_ p: UnsafeRawPointer) throws { try lock.withLock { if all.count >= capacity { throw Error.queueIsFull }; all.append(p) } }
    public func dequeue() -> UnsafeRawPointer? { lock.withLock { all.isEmpty ? nil : all.removeFirst() } }
    public func reset() throws { lock.withLock { all = [] } }
    public var head: UnsafeRawPointer? { lock.withLock { all.first } }
    public var count: Int { lock.withLock { all.count } }
    public var fullness: Float { Float(count) / Float(capacity) }
}
public func CMSimpleQueueGetTypeID() -> CFTypeID { 286 }
public func CMSimpleQueueCreate(allocator: CFAllocator?, capacity: Int32, queueOut: UnsafeMutablePointer<CMSimpleQueue?>) -> OSStatus { status { queueOut.pointee = try CMSimpleQueue(capacity: Int(capacity)) } }
public func CMSimpleQueueEnqueue(_ q: CMSimpleQueue, element p: UnsafeRawPointer) -> OSStatus { status { try q.enqueue(p) } }
public func CMSimpleQueueDequeue(_ q: CMSimpleQueue) -> UnsafeRawPointer? { q.dequeue() }
public func CMSimpleQueueReset(_ q: CMSimpleQueue) -> OSStatus { status { try q.reset() } }
public func CMSimpleQueueGetHead(_ q: CMSimpleQueue) -> UnsafeRawPointer? { q.head }
public func CMSimpleQueueGetCapacity(_ q: CMSimpleQueue) -> Int32 { Int32(q.capacity) }
public func CMSimpleQueueGetCount(_ q: CMSimpleQueue) -> Int32 { Int32(q.count) }
public func CMSimpleQueueGetFullness(_ q: CMSimpleQueue) -> Float32 { q.fullness }

// MARK: Memory that is used again

/// Large blocks for blocks' buffers. Ours come from the system each time, which keeps them for the next by itself.
public final class CMMemoryPool: NSObject, _CFKind, @unchecked Sendable { fileprivate let own = CFAllocator(); public static var typeID: CFTypeID { CMMemoryPoolGetTypeID() }; public var _cfType: CFTypeID { CMMemoryPoolGetTypeID() } }
public func CMMemoryPoolGetTypeID() -> CFTypeID { 287 }
public func CMMemoryPoolCreate(options: CFDictionary?) -> CMMemoryPool { CMMemoryPool() }
public func CMMemoryPoolGetAllocator(_ p: CMMemoryPool) -> CFAllocator { p.own }
public func CMMemoryPoolFlush(_ p: CMMemoryPool) {}
public func CMMemoryPoolInvalidate(_ p: CMMemoryPool) {}
