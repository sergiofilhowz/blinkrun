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
    private var loops: [(RunLoop, RunLoop.Mode)] = [], telling = false, due: Event = [], ended = false, watcher = 0
    /// That there are bytes, or room for some, is said once, and again when somebody has read or written.
    private var said = false
    /// One of two ends within this program. They tell each other whatever they do, and what nobody hears then isn't told later.
    fileprivate var isBound: Bool { false }
    /// Who hears on a queue doesn't on a run loop.
    var queue: DispatchQueue? { didSet { if queue != nil, state != .notOpen, !isBound { tell([]) } } }
    fileprivate var isHeard: Bool { queue != nil || !loops.isEmpty }
    open weak var delegate: (any StreamDelegate)?
    /// What hears of it in the place of a delegate where a function of C's does (CFStreams.swift)
    var client: AnyObject?
    public override init() {}
    deinit { shut() }
    /// A socket that was there before, which both of a pair stand on. It is closed only if somebody says so, when both are.
    final class Socket { let file: Int32; var closes = false, users = 0; init(_ f: Int32) { file = f }; func leave() { users -= 1; if users == 0, closes { leaveFile(file) } } }
    fileprivate var socket: Socket?
    private func shut() { if file >= 0 { if let socket { socket.leave() } else { leaveFile(file) }; file = -1 } }
    final class func pair(ofSocket f: Int32) -> (InputStream, OutputStream) { let s = Socket(f); return (InputStream(s), OutputStream(s)) }

    open var streamStatus: Status { state }
    open var streamError: (any Error)? { wrong }
    open func open() { guard state == .notOpen else { return }; state = .open; begin(); if state != .opening { tell(state == .error ? .errorOccurred : .openCompleted) } }
    /// What they both wait for came, or won't come.
    func connected() { if state == .opening { state = .open; tell(.openCompleted) } }
    func broke(_ e: NSError) { if state != .notOpen, state != .closed, state != .error { (state, wrong) = (.error, e); tell(.errorOccurred) } }
    open func close() {
        (loops, queue) = ([], nil)
        if watcher != 0 { _wake(watcher) }
        shut()
        if state != .error { state = .closed }
    }
    fileprivate func begin() {}
    fileprivate func fail(_ code: Int) { state = .error; wrong = NSError(domain: NSPOSIXErrorDomain, code: code); tell(.errorOccurred) }
    open func property(forKey k: PropertyKey) -> Any? {
        if let socket {
            let peer = _peerAddress(socket.file)
            switch k.rawValue {
            case "kCFStreamPropertySocketNativeHandle": var f = socket.file; return Data(bytes: &f, count: 4)
            case "kCFStreamPropertySocketRemoteHostName": return peer.flatMap { $0.family == 2 || $0.isV6 ? $0.text as NSString : nil }
            case "kCFStreamPropertySocketRemotePortNumber": return peer.flatMap { $0.family == 2 || $0.isV6 ? NSNumber(value: Int($0.port)) : nil }
            default: return nil
            }
        }
        return k == .fileCurrentOffsetKey && file >= 0 && !waits ? NSNumber(value: _native_seek(file, 0, 1)) : nil
    }
    open func setProperty(_ v: Any?, forKey k: PropertyKey) -> Bool {
        if let socket {
            if k.rawValue == "kCFStreamPropertyShouldCloseNativeSocket" { socket.closes = (v as? NSNumber)?.boolValue ?? false; return true }
            if k == .socketSecurityLevelKey || k.rawValue == "kCFStreamPropertySSLSettings" { unready("\(k.rawValue) of a stream on a socket of one's own") }
            return false
        }
        guard k == .fileCurrentOffsetKey, file >= 0, !waits, let n = v as? Int else { return false }
        return _native_seek(file, n, 0) >= 0
    }

    // MARK: Told by a run loop

    open func schedule(in loop: RunLoop, forMode mode: RunLoop.Mode) { loops.append((loop, mode)); if state != .notOpen, !isBound { tell([]) } }
    open func remove(from loop: RunLoop, forMode mode: RunLoop.Mode) { loops.removeAll { $0.0 === loop && $0.1 == mode } }
    /// What there is to do for who holds the stream, now; nil while it would have to wait.
    fileprivate var next: Event? { nil }
    func tell(_ new: Event) {
        // That it is open, or that it couldn't be, is news only for who hears it then.
        if !isHeard { return }
        due.formUnion(new)
        guard !telling else { return }
        telling = true
        let hear = { @Sendable [weak self] in
            guard let self else { return }
            telling = false
            guard isHeard else { return }
            // One after the other, in the order of their numbers
            let first = Event(rawValue: due.rawValue & (0 &- due.rawValue)), rest = due.subtracting(first)
            due = []
            if first != [] { delegate?.stream(self, handle: first) }
            if rest != [] { return tell(rest) }
            guard first == [] || first == .openCompleted, state == .open || state == .atEnd, !ended else { return }
            if first != [] { return look() }
            guard let now = next, !said || now == .endEncountered else { return look() }
            if now == .endEncountered { ended = true; if !isBound { state = .atEnd } } else { said = true }
            delegate?.stream(self, handle: now)
            look()
        }
        if let queue { queue.async(execute: hear) } else { loops[0].0.perform(inModes: [loops[0].1], block: hear) }
    }
    /// Somebody has read, or written.
    fileprivate func acted() { if said || isBound && self is OutputStream { said = false; tell([]) } }
    /// The other end did something.
    fileprivate func stirred() { if isBound { said = false }; tell([]) }
    /// The other end was closed: who hears of it is at the end, after what there was still to say.
    fileprivate func left() { if state == .open, isHeard { if telling, !said, next != nil { due.formUnion(next!) }; state = .atEnd; tell(.endEncountered) } }
    /// Looks again when there may be something: at once, or when a file has more. The other end of a pair tells of itself what it did.
    private func look() {
        guard state == .open || state == .atEnd, !ended, isHeard else { return }
        if let next, !said || next == .endEncountered { return tell([]) }
        guard waits, !said, watcher == 0 else { return }
        let events: UInt16 = self is InputStream ? 1 : 4, file = file
        watcher = _spawn { [weak self] in
            while let s = self, s.state == .open, s.isHeard, _look([(file, events)])[0] == 0 { if _waitFiles([(file, events)])[0] & 32 != 0 { s.watcher = 0; return } }
            self?.watcher = 0
            self?.tell([])
        }
    }

    open class func getBoundStreams(withBufferSize size: Int, inputStream i: UnsafeMutablePointer<InputStream?>?, outputStream o: UnsafeMutablePointer<OutputStream?>?) {
        let pipe = Pair(size)
        i?.pointee = InputStream(pipe)
        o?.pointee = OutputStream(pipe)
    }
    open class func getStreamsToHost(withName host: String, port: Int, inputStream i: UnsafeMutablePointer<InputStream?>?, outputStream o: UnsafeMutablePointer<OutputStream?>?) {
        let (a, b) = pair(Wire(host, port))
        i?.pointee = a
        o?.pointee = b
    }
    final class func pair(_ come: Pair, _ go: Pair) -> (InputStream, OutputStream) { (InputStream(come), OutputStream(go)) }
    final class func pair(_ w: Wire) -> (InputStream, OutputStream) { (InputStream(w.come, w), OutputStream(w.go, w)) }
}
public protocol StreamDelegate: NSObjectProtocol { func stream(_ s: Stream, handle e: Stream.Event) }
extension StreamDelegate { public func stream(_ s: Stream, handle e: Stream.Event) {} }

/// What lies between two ends that know each other.
final class Pair {
    let room: Int
    var held: [UInt8] = [], over = false
    /// Whether the end is said at once, without bytes that turn out to be none
    var endsAtOnce = false
    let reads = _Line(), writes = _Line()
    weak var input: InputStream?, output: OutputStream?
    /// Where one of the ends is another computer: what there is to do once something was taken out or put in
    var taken: (() -> Void)?, given: (() -> Void)?
    init(_ n: Int) { room = n }
}

open class InputStream: Stream, @unchecked Sendable {
    private var bytes: [UInt8] = [], at = 0, path: String?, pair: Pair?, wire: Wire?, hasEnded = false, emptied = false
    fileprivate override var isBound: Bool { pair != nil && wire == nil }
    public init(data: Data) { bytes = data.array; super.init() }
    public init?(fileAtPath p: String) { path = p; super.init() }
    public init?(url: URL) { guard url.isFileURL else { return nil }; path = url.path; super.init() }
    fileprivate init(_ p: Pair, _ w: Wire? = nil) { (pair, wire) = (p, w); super.init(); p.input = self }
    fileprivate init(_ s: Socket) { super.init(); socket = s }
    fileprivate override func begin() {
        if let wire { state = .opening; return wire.open(self) }
        if let socket { socket.users += 1; (file, waits) = (socket.file, true); return }
        guard let path else { return }
        file = _native_open(path, 0o2000000, 0)
        if file < 0 { fail(Int(-file)); return }
        let s = _native_stat(file)
        if !s.isEmpty, Files.type(s) != Files.fileBit { waits = true }
    }
    open func read(_ to: UnsafeMutablePointer<UInt8>, maxLength n: Int) -> Int {
        while state == .opening { wire!.opened.wait() }
        guard state == .open || state == .atEnd else { return -1 }
        if state == .atEnd { return 0 }
        defer { acted() }
        var got = 0
        if let pair {
            while pair.held.isEmpty, !pair.over { pair.reads.wait(); if state != .open { return -1 } }
            got = min(n, pair.held.count)
            pair.held.withUnsafeBytes { if got > 0 { UnsafeMutableRawPointer(to).copyMemory(from: $0.baseAddress!, byteCount: got) } }
            pair.held.removeFirst(got)
            emptied = pair.held.isEmpty
            pair.writes.callAll()
            pair.output?.stirred()
            pair.taken?()
        } else if path != nil || socket != nil {
            if waits { _ = _waitFile(file, 1) }
            got = _native_read(file, to, n)
            if got < 0 { fail(-got); return -1 }
        } else {
            got = min(n, bytes.count - at)
            bytes.withUnsafeBytes { if got > 0 { UnsafeMutableRawPointer(to).copyMemory(from: $0.baseAddress! + at, byteCount: got) } }
            at += got
            if at == bytes.count { state = .atEnd }
        }
        // (Of two ends in one program the one that has read all stays open, if somebody hears of it.)
        if got == 0, n > 0 { if isBound, isHeard { hasEnded = true; tell(.endEncountered) } else { state = .atEnd } }
        return got
    }
    /// Where the next bytes stand, if they stand in memory (which stays as it is as long as the stream does), and how many
    func _shows(_ most: Int) -> (UnsafePointer<UInt8>?, Int) {
        guard [.open, .reading].contains(streamStatus) else { return (nil, streamStatus == .atEnd ? 0 : -1) }
        if pair != nil || path != nil || socket != nil || wire != nil { return (nil, 0) }
        let got = min(max(0, most), bytes.count - at), p = bytes.withUnsafeBufferPointer { $0.baseAddress! + at }
        at += got
        if at == bytes.count { state = .atEnd }
        return (p, got)
    }
    open func getBuffer(_ b: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>, length: UnsafeMutablePointer<Int>) -> Bool { false }
    open var hasBytesAvailable: Bool {
        guard state == .open else { return false }
        if let pair { return !pair.held.isEmpty || pair.over && (isBound || !emptied) }
        return path != nil || socket != nil ? !waits || _look([(file, 1)])[0] != 0 : at < bytes.count
    }
    fileprivate override var next: Event? {
        // That the other end has ended is read, as all else: nothing comes, and that is the end.
        if let pair { return !pair.held.isEmpty || pair.over && state == .open && !hasEnded && !pair.endsAtOnce ? .hasBytesAvailable : pair.over ? .endEncountered : nil }
        return hasBytesAvailable ? .hasBytesAvailable : waits ? nil : .endEncountered
    }
    open override func close() {
        super.close()
        pair?.reads.callAll()
        pair?.over = true
        // Who writes to it is at the end too, and no error.
        if isBound { pair!.output?.left() }
        pair?.writes.callAll()
        wire?.close(self)
    }
    open override func property(forKey k: PropertyKey) -> Any? { wire?.property(k) ?? super.property(forKey: k) }
    open override func setProperty(_ v: Any?, forKey k: PropertyKey) -> Bool { wire?.set(v, k) ?? super.setProperty(v, forKey: k) }
}

open class OutputStream: Stream, @unchecked Sendable {
    private enum Goal { case memory, buffer(UnsafeMutablePointer<UInt8>, Int), path(String, Bool), pair(Pair), socket }
    private var goal: Goal, held: [UInt8] = [], count = 0
    private let wire: Wire?
    fileprivate override var isBound: Bool { if case .pair = goal { wire == nil } else { false } }
    public init(toMemory: ()) { (goal, wire) = (.memory, nil); super.init() }
    public init(toBuffer b: UnsafeMutablePointer<UInt8>, capacity: Int) { (goal, wire) = (.buffer(b, capacity), nil); super.init() }
    public init?(toFileAtPath p: String, append: Bool) { (goal, wire) = (.path(p, append), nil); super.init() }
    public init?(url: URL, append: Bool) { guard url.isFileURL else { return nil }; (goal, wire) = (.path(url.path, append), nil); super.init() }
    fileprivate init(_ p: Pair, _ w: Wire? = nil) { (goal, wire) = (.pair(p), w); super.init(); p.output = self }
    fileprivate init(_ s: Socket) { (goal, wire) = (.socket, nil); super.init(); socket = s }
    open class func toMemory() -> Self { self.init(toMemory: ()) }
    open override func setProperty(_ v: Any?, forKey k: PropertyKey) -> Bool {
        guard k.rawValue == "kCFStreamPropertyAppendToFile", case .path(let p, _) = goal, state == .notOpen else { return wire?.set(v, k) ?? super.setProperty(v, forKey: k) }
        goal = .path(p, (v as? NSNumber)?.boolValue ?? false)
        return true
    }
    fileprivate override func begin() {
        if let wire { state = .opening; return wire.open(self) }
        if let socket { socket.users += 1; (file, waits) = (socket.file, true); return }
        guard case let .path(p, append) = goal else { return }
        file = _native_open(p, 0o2000101 | (append ? 0o2000 : 0o1000), 0o666)
        if file < 0 { fail(Int(-file)) }
    }
    open func write(_ from: UnsafePointer<UInt8>, maxLength n: Int) -> Int {
        while state == .opening { wire!.opened.wait() }
        guard state == .open else { return -1 }
        defer { acted() }
        switch goal {
        case .memory: held.append(contentsOf: UnsafeBufferPointer(start: from, count: n)); return n
        case .buffer(let to, let room):
            guard count + n <= room else { fail(12); return -1 }
            UnsafeMutableRawPointer(to + count).copyMemory(from: from, byteCount: n)
            count += n
            return n
        case .socket:
            while true {
                let r = _send(file, from, n)
                if r == -35 { _ = _waitFile(file, 4); continue }
                if r < 0 { fail(-r); return -1 }
                return r
            }
        case .path:
            let r = _native_write(file, from, n)
            if r < 0 { fail(-r); return -1 }
            return r
        case .pair(let pair):
            while pair.held.count >= pair.room || wire?.isReady == false, !pair.over, state == .open { pair.writes.wait() }
            if state != .open { return -1 }
            if let wire, wire.isLost || wire.isCut { wire.broke(); return -1 }
            if pair.over { if !isBound { fail(32) }; return -1 }
            let now = min(n, pair.room - pair.held.count)
            pair.held.append(contentsOf: UnsafeBufferPointer(start: from, count: now))
            pair.reads.callAll()
            pair.input?.stirred()
            pair.given?()
            return now
        }
    }
    open var hasSpaceAvailable: Bool {
        guard state == .open else { return false }
        switch goal {
        case .buffer(_, let room): return count < room
        case .socket: return _look([(file, 4)])[0] != 0
        case .pair(let p): return p.held.count < p.room && (isBound || !p.over && wire!.isReady)
        default: return true
        }
    }
    open override func property(forKey k: PropertyKey) -> Any? {
        if case .memory = goal, k == .dataWrittenToMemoryStreamKey { return Data(held) }
        return wire?.property(k) ?? super.property(forKey: k)
    }
    fileprivate override var next: Event? { hasSpaceAvailable ? .hasSpaceAvailable : nil }
    open override func close() {
        super.close()
        if case .pair(let p) = goal { p.over = true; p.reads.callAll(); p.writes.callAll(); p.input?.stirred() }
        wire?.close(self)
    }
}
