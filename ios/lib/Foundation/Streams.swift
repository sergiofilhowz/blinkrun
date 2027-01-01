// Streams of bytes: from data, files and pairs of ends, read and written by hand or as a run loop tells.

open class Stream: NSObject, @unchecked Sendable {
    @_foreign("NSStreamStatus") public enum Status: UInt, Sendable { case notOpen, opening, open, reading, writing, atEnd, closed, error }
    @_foreign("NSStreamEvent") public struct Event: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let openCompleted = Self(rawValue: 1), hasBytesAvailable = Self(rawValue: 2), hasSpaceAvailable = Self(rawValue: 4), errorOccurred = Self(rawValue: 8), endEncountered = Self(rawValue: 16)
    }
    @_foreign("NSStreamPropertyKey") public struct PropertyKey: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(_ s: String) { rawValue = s }
        public init(rawValue s: String) { rawValue = s }
        public static let fileCurrentOffsetKey = Self("kCFStreamPropertyFileCurrentOffset"), dataWrittenToMemoryStreamKey = Self("kCFStreamPropertyDataWritten"), socketSecurityLevelKey = Self("kCFStreamPropertySocketSecurityLevel"), socksProxyConfigurationKey = Self("kCFStreamPropertySOCKSProxy"), networkServiceType = Self("kCFStreamNetworkServiceType")
    }
    fileprivate var state = Status.notOpen, wrong: (any Error)?, file: Int32 = -1, waits = false
    private var loops: [(RunLoop, RunLoop.Mode)] = [], telling = false, ended = false, watcher = 0
    open weak var delegate: (any StreamDelegate)?
    public override init() {}
    deinit { if file >= 0 { _ = _native_close(file) } }

    open var streamStatus: Status { state }
    open var streamError: (any Error)? { wrong }
    open func open() { guard state == .notOpen else { return }; state = .open; begin(); tell(state == .error ? .errorOccurred : .openCompleted) }
    open func close() {
        loops = []
        if watcher != 0 { _wake(watcher) }
        if file >= 0 { _ = _native_close(file); file = -1 }
        if state != .error { state = .closed }
    }
    fileprivate func begin() {}
    fileprivate func fail(_ code: Int) { state = .error; wrong = NSError(domain: NSPOSIXErrorDomain, code: code) }
    open func property(forKey k: PropertyKey) -> Any? { k == .fileCurrentOffsetKey && file >= 0 && !waits ? NSNumber(value: _native_seek(file, 0, 1)) : nil }
    open func setProperty(_ v: Any?, forKey k: PropertyKey) -> Bool {
        guard k == .fileCurrentOffsetKey, file >= 0, !waits, let n = v as? Int else { return false }
        return _native_seek(file, n, 0) >= 0
    }

    // MARK: Told by a run loop

    open func schedule(in loop: RunLoop, forMode mode: RunLoop.Mode) { loops.append((loop, mode)); if state != .notOpen { tell([]) } }
    open func remove(from loop: RunLoop, forMode mode: RunLoop.Mode) { loops.removeAll { $0.0 === loop && $0.1 == mode } }
    /// What there is to do for who holds the stream, now; nil while it would have to wait.
    fileprivate var next: Event? { nil }
    fileprivate func tell(_ first: Event) {
        guard let (loop, mode) = loops.first, !telling else { return }
        telling = true
        loop.perform(inModes: [mode]) { [weak self] in
            guard let self else { return }
            telling = false
            guard !loops.isEmpty else { return }
            if first != [] { delegate?.stream(self, handle: first) }
            if state == .error && first != .errorOccurred { delegate?.stream(self, handle: .errorOccurred); return }
            guard first == [] || first == .openCompleted, state == .open || state == .atEnd && !ended else { return }
            if first != [] { return look() }
            guard let now = next else { return look() }
            if now == .endEncountered { (state, ended) = (.atEnd, true) }
            delegate?.stream(self, handle: now)
            look()
        }
    }
    /// Looks again when there may be something: at once, or when the other end has done its part.
    private func look() {
        guard state == .open || state == .atEnd && !ended, !loops.isEmpty else { return }
        if next != nil || !waits { return tell([]) }
        guard watcher == 0 else { return }
        let events: UInt16 = self is InputStream ? 1 : 4, file = file
        watcher = _spawn { [weak self] in
            while let s = self, s.state == .open, !s.loops.isEmpty, _look([(file, events)])[0] == 0 { _ = _waitFiles([(file, events)]) }
            self?.watcher = 0
            self?.tell([])
        }
    }

    open class func getBoundStreams(withBufferSize size: Int, inputStream i: UnsafeMutablePointer<InputStream?>?, outputStream o: UnsafeMutablePointer<OutputStream?>?) {
        let pipe = Pair(size)
        i?.pointee = InputStream(pipe)
        o?.pointee = OutputStream(pipe)
    }
    open class func getStreamsToHost(withName host: String, port: Int, inputStream i: UnsafeMutablePointer<InputStream?>?, outputStream o: UnsafeMutablePointer<OutputStream?>?) { unready("Stream.getStreamsToHost") }
}
public protocol StreamDelegate: NSObjectProtocol { func stream(_ s: Stream, handle e: Stream.Event) }
extension StreamDelegate { public func stream(_ s: Stream, handle e: Stream.Event) {} }

/// What lies between two ends that know each other.
private final class Pair {
    let room: Int
    var held: [UInt8] = [], over = false
    let reads = _Line(), writes = _Line()
    weak var input: InputStream?, output: OutputStream?
    init(_ n: Int) { room = n }
}

open class InputStream: Stream, @unchecked Sendable {
    private var bytes: [UInt8] = [], at = 0, path: String?, pair: Pair?
    public init(data: Data) { bytes = data.array; super.init() }
    public init?(fileAtPath p: String) { path = p; super.init() }
    public init?(url: URL) { guard url.isFileURL else { return nil }; path = url.path; super.init() }
    fileprivate init(_ p: Pair) { pair = p; super.init(); p.input = self }
    fileprivate override func begin() {
        guard let path else { return }
        file = _native_open(path, 0o2000000, 0)
        if file < 0 { fail(Int(-file)); return }
        let s = _native_stat(file)
        if !s.isEmpty, Files.type(s) != Files.fileBit { waits = true }
    }
    open func read(_ to: UnsafeMutablePointer<UInt8>, maxLength n: Int) -> Int {
        guard state == .open || state == .atEnd else { return -1 }
        if state == .atEnd { return 0 }
        var got = 0
        if let pair {
            while pair.held.isEmpty, !pair.over { pair.reads.wait(); if state != .open { return -1 } }
            got = min(n, pair.held.count)
            pair.held.withUnsafeBytes { if got > 0 { UnsafeMutableRawPointer(to).copyMemory(from: $0.baseAddress!, byteCount: got) } }
            pair.held.removeFirst(got)
            pair.writes.callAll()
            pair.output?.tell([])
        } else if path != nil {
            if waits { _ = _waitFile(file, 1) }
            got = _native_read(file, to, n)
            if got < 0 { fail(-got); return -1 }
        } else {
            got = min(n, bytes.count - at)
            bytes.withUnsafeBytes { if got > 0 { UnsafeMutableRawPointer(to).copyMemory(from: $0.baseAddress! + at, byteCount: got) } }
            at += got
            if at == bytes.count { state = .atEnd }
        }
        if got == 0, n > 0 { state = .atEnd }
        return got
    }
    open func getBuffer(_ b: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>, length: UnsafeMutablePointer<Int>) -> Bool { false }
    open var hasBytesAvailable: Bool {
        guard state == .open else { return false }
        if let pair { return !pair.held.isEmpty }
        return path != nil ? !waits || _look([(file, 1)])[0] != 0 : at < bytes.count
    }
    fileprivate override var next: Event? {
        if let pair { return !pair.held.isEmpty ? .hasBytesAvailable : pair.over ? .endEncountered : nil }
        return hasBytesAvailable ? .hasBytesAvailable : waits ? nil : .endEncountered
    }
    open override func close() { super.close(); pair?.reads.callAll(); pair?.over = true; pair?.writes.callAll() }
}

open class OutputStream: Stream, @unchecked Sendable {
    private enum Goal { case memory, buffer(UnsafeMutablePointer<UInt8>, Int), path(String, Bool), pair(Pair) }
    private let goal: Goal
    private var held: [UInt8] = [], count = 0
    public init(toMemory: ()) { goal = .memory; super.init() }
    public init(toBuffer b: UnsafeMutablePointer<UInt8>, capacity: Int) { goal = .buffer(b, capacity); super.init() }
    public init?(toFileAtPath p: String, append: Bool) { goal = .path(p, append); super.init() }
    public init?(url: URL, append: Bool) { guard url.isFileURL else { return nil }; goal = .path(url.path, append); super.init() }
    fileprivate init(_ p: Pair) { goal = .pair(p); super.init(); p.output = self }
    open class func toMemory() -> Self { self.init(toMemory: ()) }
    fileprivate override func begin() {
        guard case let .path(p, append) = goal else { return }
        file = _native_open(p, 0o2000101 | (append ? 0o2000 : 0o1000), 0o666)
        if file < 0 { fail(Int(-file)) }
    }
    open func write(_ from: UnsafePointer<UInt8>, maxLength n: Int) -> Int {
        guard state == .open else { return -1 }
        switch goal {
        case .memory: held.append(contentsOf: UnsafeBufferPointer(start: from, count: n)); return n
        case .buffer(let to, let room):
            guard count + n <= room else { fail(12); return -1 }
            UnsafeMutableRawPointer(to + count).copyMemory(from: from, byteCount: n)
            count += n
            return n
        case .path:
            let r = _native_write(file, from, n)
            if r < 0 { fail(-r); return -1 }
            return r
        case .pair(let pair):
            while pair.held.count >= pair.room, !pair.over { pair.writes.wait() }
            if state != .open { return -1 }
            if pair.over { fail(32); return -1 }
            let now = min(n, pair.room - pair.held.count)
            pair.held.append(contentsOf: UnsafeBufferPointer(start: from, count: now))
            pair.reads.callAll()
            pair.input?.tell([])
            return now
        }
    }
    open var hasSpaceAvailable: Bool {
        guard state == .open else { return false }
        switch goal {
        case .buffer(_, let room): return count < room
        case .pair(let p): return p.held.count < p.room && !p.over
        default: return true
        }
    }
    open override func property(forKey k: PropertyKey) -> Any? {
        if case .memory = goal, k == .dataWrittenToMemoryStreamKey { return Data(held) }
        return super.property(forKey: k)
    }
    fileprivate override var next: Event? { hasSpaceAvailable ? .hasSpaceAvailable : nil }
    open override func close() {
        super.close()
        if case .pair(let p) = goal { p.over = true; p.reads.callAll(); p.writes.callAll(); p.input?.tell([]) }
    }
}
