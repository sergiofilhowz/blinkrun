import Native

// Queues of events of the kernel's, `kqueue`, over Linux's epoll. A queue's number is a file of the kernel's that hears of the files it
// was told of; the program's own events and its timers are kept here. Who waits for one leaves their stack, as for any file.

/// One thing that a queue was told to look for. What is told of it says the flags it was added with.
private struct Wanted {
    var event: kevent, isOn: Bool
    /// Who is told first: the newest, and then who was told longest ago
    var place: Int
    private static var made = 0
    static var next: Int { made += 1; return made }
    init(_ e: kevent) {
        (event, place) = (e, -Wanted.next)
        isOn = Int32(e.flags) & EV_DISABLE == 0
    }
    func has(_ flag: Int32) -> Bool { return Int32(event.flags) & flag != 0 }
}
private struct Watched {
    var read: Wanted?, write: Wanted?, except: Wanted?
    /// What the kernel was told, if it was told of the file
    var heard: UInt32?
    subscript(i: Int) -> Wanted? { return i == 0 ? read : i == 1 ? write : except }
    var isEmpty: Bool { return read == nil && write == nil && except == nil }
}
private struct Timed {
    var wanted: Wanted, due: UInt64, every: UInt64
}
/// Of Linux: something to read, room to write, an error, the end of both sides, the end of the other's, and each only once.
private let canRead: UInt32 = 1, canWrite: UInt32 = 4, hasFailed: UInt32 = 8, hasEnded: UInt32 = 16, saysNoMore: UInt32 = 0x2000, onceEach: UInt32 = 1 << 31

private final class Events {
    let number: Int32
    var files: [Int32: Watched] = [:], timers: [UInt: Timed] = [:], own: [UInt: (wanted: Wanted, isSet: Bool)] = [:]
    /// What is done to files, and what of it wasn't told yet
    var watched: [UInt: (wanted: Wanted, came: UInt32, watch: _Watch?)] = [:]
    /// The program's own events that were set off, in the order they were
    var set: [UInt] = []
    var waiting: [Int] = []
    init(_ number: Int32) { self.number = number }

    /// What went wrong, as errno has it
    func change(_ e: kevent) -> Int32 {
        switch Int32(e.filter) {
        case EVFILT_READ, EVFILT_WRITE, EVFILT_EXCEPT: return changeFile(e)
        case EVFILT_USER: return changeOwn(e)
        case EVFILT_TIMER: return changeTimer(e)
        case EVFILT_VNODE: return changeWatch(e)
        case EVFILT_PROC, EVFILT_SIGNAL, EVFILT_AIO, EVFILT_MACHPORT, EVFILT_FS, EVFILT_VM: unready("kevent: the filter \(e.filter)")
        default: return EINVAL
        }
    }
    /// What a change does to one that is there, or what there is once it was added; nil if it was taken away.
    private func changed(_ old: Wanted?, _ e: kevent) -> (Wanted?, Int32) {
        let flags = Int32(e.flags)
        guard var one = old else { return flags & EV_ADD != 0 && flags & EV_DELETE == 0 ? (Wanted(e), 0) : (nil, ENOENT) }
        if flags & EV_DELETE != 0 { return (nil, 0) }
        one.event.udata = e.udata
        if flags & EV_ADD != 0 { (one.event.fflags, one.event.data) = (e.fflags, e.data) }
        if flags & EV_ENABLE != 0 { one.isOn = true }
        if flags & EV_DISABLE != 0 { one.isOn = false }
        return (one, 0)
    }
    private func changeFile(_ e: kevent) -> Int32 {
        guard let file = Int32(exactly: e.ident), _native_call(72, Int(file), 1) >= 0 else { return EBADF }
        var all = files[file] ?? Watched()
        let old = Int32(e.filter) == EVFILT_READ ? all.read : Int32(e.filter) == EVFILT_WRITE ? all.write : all.except
        let (new, wrong) = changed(old, e)
        if wrong != 0 { return wrong }
        switch Int32(e.filter) {
        case EVFILT_READ: all.read = new
        case EVFILT_WRITE: all.write = new
        default: all.except = new
        }
        let r = tell(file, &all)
        files[file] = all.isEmpty ? nil : all
        return r
    }
    /// Tells the kernel what is to be heard of a file, if that isn't what it knows.
    private func tell(_ file: Int32, _ all: inout Watched) -> Int32 {
        var mask: UInt32 = 0
        // A socket that nobody has called from yet has nothing to say, where Linux says that it has ended.
        if manners[file]?.isIdle != true {
            if let one = all.read, one.isOn { mask |= canRead | saysNoMore | (one.has(EV_CLEAR) ? onceEach : 0) }
            if let one = all.write, one.isOn { mask |= canWrite | (one.has(EV_CLEAR) ? onceEach : 0) }
            if let one = all.except, one.isOn { mask |= saysNoMore | (one.has(EV_CLEAR) ? onceEach : 0) }
        }
        if mask == (all.heard ?? 0) { return 0 }
        // `struct epoll_event` has no gap: what is to be heard, and the word that comes back with it.
        let r = withUnsafeTemporaryAllocation(byteCount: 12, alignment: 4) { b -> Int in
            b.storeBytes(of: mask, as: UInt32.self)
            b.storeBytes(of: file, toByteOffset: 4, as: Int32.self)
            b.storeBytes(of: 0, toByteOffset: 8, as: Int32.self)
            return _native_call(233, Int(number), mask == 0 ? 2 : all.heard == nil ? 1 : 3, Int(file), Int(bitPattern: b.baseAddress!))
        }
        if r == -1 { unready("kevent: a file on a disk") }
        all.heard = mask == 0 ? nil : mask
        return r < 0 ? Int32(-r) : 0
    }
    func again(_ file: Int32) {
        guard var all = files[file] else { return }
        _ = tell(file, &all)
        files[file] = all
        wake()
    }
    func forget(_ file: Int32) {
        watched[UInt(bitPattern: Int(file))] = nil
        guard let all = files.removeValue(forKey: file), all.heard != nil else { return }
        _ = withUnsafeTemporaryAllocation(byteCount: 12, alignment: 4) { _native_call(233, Int(number), 2, Int(file), Int(bitPattern: $0.baseAddress!)) }
    }
    private func changeOwn(_ e: kevent) -> Int32 {
        let old = own[e.ident], (new, wrong) = changed(old?.wanted, e)
        if wrong != 0 { return wrong }
        guard var one = new else {
            own[e.ident] = nil
            set.removeAll { $0 == e.ident }
            return 0
        }
        if let old {
            let mine = old.wanted.event.fflags & UInt32(NOTE_FFLAGSMASK), given = e.fflags & UInt32(NOTE_FFLAGSMASK)
            switch e.fflags & NOTE_FFCTRLMASK {
            case UInt32(NOTE_FFAND): one.event.fflags = mine & given
            case NOTE_FFOR: one.event.fflags = mine | given
            case NOTE_FFCOPY: one.event.fflags = given
            default: one.event.fflags = mine
            }
        } else {
            one.event.fflags &= UInt32(NOTE_FFLAGSMASK)
        }
        let fires = e.fflags & UInt32(NOTE_TRIGGER) != 0
        if fires { one.event.data = e.data }
        if fires, old?.isSet != true { set.append(e.ident) }
        own[e.ident] = (one, fires || old?.isSet == true)
        return 0
    }
    private func changeWatch(_ e: kevent) -> Int32 {
        guard let file = Int32(exactly: e.ident), _native_call(72, Int(file), 1) >= 0 else { return EBADF }
        let old = watched[e.ident], (new, wrong) = changed(old?.wanted, e)
        if wrong != 0 { return wrong }
        guard let one = new else {
            if let w = old?.watch { _Files.stop(w) }
            watched[e.ident] = nil
            return 0
        }
        if old != nil { watched[e.ident]!.wanted = one; return 0 }
        guard let w = _Files.watch(file, { [unowned self] in
            guard let mine = watched[e.ident], $0 & mine.wanted.event.fflags != 0 else { return }
            watched[e.ident]!.came |= $0 & mine.wanted.event.fflags
            if mine.wanted.isOn { wake() }
        }) else { return EINVAL }
        watched[e.ident] = (one, 0, w)
        return 0
    }
    private func changeTimer(_ e: kevent) -> Int32 {
        let old = timers[e.ident], (new, wrong) = changed(old?.wanted, e)
        if wrong != 0 { return wrong }
        guard var one = new else { timers[e.ident] = nil; return 0 }
        guard old == nil || Int32(e.flags) & EV_ADD != 0 else { timers[e.ident]!.wanted = one; return 0 }
        let how = Int32(truncatingIfNeeded: e.fflags), unit = how & NOTE_SECONDS != 0 ? 1_000_000_000 : how & NOTE_USECONDS != 0 ? 1000 : how & (NOTE_NSECONDS | NOTE_MACHTIME) != 0 ? 1 : 1_000_000
        let (time, isLong) = max(0, e.data).multipliedReportingOverflow(by: unit)
        var due = isLong ? UInt64.max : _now(0) + UInt64(time)
        one.event.flags |= UInt16(EV_CLEAR)
        if how & NOTE_ABSOLUTE != 0 {
            one.event.flags |= UInt16(EV_ONESHOT)
            let now = _now(how & NOTE_MACHTIME != 0 ? 0 : 1)
            due = isLong ? .max : _now(0) + (UInt64(time) > now ? UInt64(time) - now : 0)
        }
        timers[e.ident] = Timed(wanted: one, due: due, every: one.has(EV_ONESHOT) || isLong ? 0 : UInt64(max(1, time)))
        return 0
    }

    /// What has happened, as much of it as there is room for
    func take(_ out: UnsafeMutablePointer<kevent>, _ room: Int) -> Int {
        var n = 0
        func put(_ e: kevent) { out[n] = e; n += 1 }
        /// What becomes of one that was told
        func after(_ one: Wanted) -> Wanted? {
            var one = one
            if one.has(EV_ONESHOT) { return nil }
            if one.has(EV_DISPATCH) { one.isOn = false }
            return one
        }
        if !set.isEmpty {
            let all = set
            set = []
            for ident in all {
                guard let one = own[ident], one.isSet else { continue }
                guard one.wanted.isOn, n < room else { set.append(ident); continue }
                var e = one.wanted.event
                e.fflags &= UInt32(NOTE_FFLAGSMASK)
                put(e)
                guard var left = after(one.wanted) else { own[ident] = nil; continue }
                let stays = !left.has(EV_CLEAR)
                if stays { set.append(ident) } else { left.event.data = 0 }
                own[ident] = (left, stays)
            }
        }
        if !timers.isEmpty {
            let now = _now(0)
            for (ident, one) in timers.sorted(by: { $0.value.due < $1.value.due }) where one.due <= now && one.wanted.isOn && n < room {
                var e = one.wanted.event, next = one
                (e.fflags, e.data) = (0, 1)
                if one.every > 0 { let times = (now - one.due) / one.every + 1; e.data = Int(times); next.due += times * one.every } else { next.due = .max }
                put(e)
                if let left = after(one.wanted) { next.wanted = left; timers[ident] = next } else { timers[ident] = nil }
            }
        }
        for (ident, one) in watched where one.came != 0 && one.wanted.isOn && n < room {
            var e = one.wanted.event
            (e.fflags, e.data) = (one.came, 0)
            put(e)
            if let left = after(one.wanted) { watched[ident]!.wanted = left; if left.has(EV_CLEAR) { watched[ident]!.came = 0 } } else { if let w = one.watch { _Files.stop(w) }; watched[ident] = nil }
        }
        // A file tells three things at most.
        let most = min(64, room - n)
        guard !files.isEmpty, most > 0 else { return n }
        withUnsafeTemporaryAllocation(byteCount: most * 12, alignment: 4) { b in
            let came = _native_call(232, Int(number), Int(bitPattern: b.baseAddress!), most, 0)
            for i in 0..<max(0, came) {
                let what = b.load(fromByteOffset: i * 12, as: UInt32.self), file = b.load(fromByteOffset: i * 12 + 4, as: Int32.self)
                guard var all = files[file] else { continue }
                let isOver = what & (hasFailed | hasEnded) != 0, noMore = what & (hasFailed | hasEnded | saysNoMore) != 0
                let isDatagram = manners[file]?.isDatagram == true
                // An error of what has no end, as datagrams, is for who reads or writes next.
                let wrong = isDatagram ? 0 : what & hasFailed != 0 ? UInt32(problem(file)) : manners[file].map { UInt32($0.problem) } ?? 0
                func tell(_ one: Wanted, _ end: Bool, _ data: Int) {
                    var e = one.event
                    (e.fflags, e.data) = (0, data)
                    if end, !isDatagram { e.flags |= UInt16(EV_EOF); e.fflags = wrong }
                    put(e)
                }
                let waits = all.read?.isOn == true || all.except?.isOn == true ? max(0, _native_waiting(file)) : 0
                let isSo = (what & canRead != 0 || noMore, what & canWrite != 0 || isOver, noMore)
                var left = (isSo.0 && all.read?.isOn == true ? 1 : 0) | (isSo.1 && all.write?.isOn == true ? 2 : 0) | (isSo.2 && all.except?.isOn == true ? 4 : 0)
                while left != 0, n < room {
                    var i = -1
                    for k in 0..<3 where left & (1 << k) != 0 && (i < 0 || all[k]!.place < all[i]!.place) { i = k }
                    left &= ~(1 << i)
                    var one = all[i]!
                    tell(one, i == 1 ? isOver : noMore, i == 1 ? space(file) : i == 0 && manners[file]?.isListening == true ? callers(file) : waits)
                    one.place = Wanted.next
                    switch i {
                    case 0: all.read = after(one)
                    case 1: all.write = after(one)
                    default: all.except = after(one)
                    }
                }
                _ = self.tell(file, &all)
                files[file] = all.isEmpty ? nil : all
            }
        }
        return n
    }
    /// When the next timer is due
    var next: UInt64 { return timers.values.reduce(UInt64.max) { $1.wanted.isOn ? min($0, $1.due) : $0 } }
    func wake() { for one in waiting { _wake(one) } }
    func end() {
        for one in watched.values { if let w = one.watch { _Files.stop(w) } }
        watched = [:]
        wake()
    }
}
/// How many wait to be taken in
private func callers(_ s: Int32) -> Int {
    var all = [UInt32](repeating: 0, count: 26), size: UInt32 = 104
    return _option(s, 6, 11, &all, &size) < 0 ? 1 : Int(all[6])
}
/// How much a file takes before it is full
private func space(_ s: Int32) -> Int {
    guard let m = manners[s], m.family != 0 else { return 16383 - max(0, _native_waiting(s)) }
    return max(0, Int(m.said[key(SOL_SOCKET, SO_SNDBUF)] ?? first(s, m, SOL_SOCKET, SO_SNDBUF)) - (m.family == AF_UNIX ? 0 : Int(unsent(s))))
}

private var queues: [Int32: Events] = [:]
/// A socket calls, or is called: whoever waits for it is to hear of it from now on.
func awake(_ s: Int32) {
    guard manners[s]?.isIdle == true else { return }
    manners[s]!.isIdle = false
    for one in queues.values { one.again(s) }
}
/// A file is no more, and with it all that was asked of it.
func forget(_ file: Int32) {
    if queues.isEmpty { return }
    if let one = queues.removeValue(forKey: file) { one.end() }
    for one in queues.values { one.forget(file) }
}

func isQueue(_ file: Int32) -> Bool { return !queues.isEmpty && queues[file] != nil }
public func kqueue() -> Int32 {
    let n = Int32(done(_native_call(291, 0o2000000)))
    if n >= 0 { queues[n] = Events(n) }
    return n
}
@discardableResult public func kevent(_ queue: Int32, _ changes: UnsafePointer<kevent>!, _ count: Int32, _ out: UnsafeMutablePointer<kevent>!, _ room: Int32, _ time: UnsafePointer<timespec>!) -> Int32 {
    guard let all = queues[queue] else { return done(-EBADF) }
    var told: Int32 = 0
    for i in 0..<Int(max(0, count)) {
        var e = changes[i]
        let wrong = all.change(e)
        guard wrong != 0 || Int32(e.flags) & EV_RECEIPT != 0 else { continue }
        guard told < room else { if wrong != 0 { all.wake(); return done(-wrong) }; continue }
        e.flags |= UInt16(EV_ERROR)
        e.data = Int(wrong)
        out[Int(told)] = e
        told += 1
    }
    if count > 0 { all.wake() }
    if room <= told || told > 0 { return told }
    var until = UInt64.max
    if let time { until = _now(0) &+ UInt64(max(0, time.pointee.tv_sec)) &* 1_000_000_000 &+ UInt64(max(0, time.pointee.tv_nsec)) }
    let me = _currentStack()
    var hasYielded = false
    while true {
        let n = all.take(out, Int(room))
        if n > 0 { return Int32(n) }
        if until != .max, _now(0) >= until {
            // Who only ever asks lets others go on all the same.
            if hasYielded { return 0 }
            hasYielded = true
            _yieldStack()
        } else {
            all.waiting.append(me)
            _ = _waitFiles([(queue, 1)], until: min(until, all.next))
            all.waiting.removeAll { $0 == me }
        }
        if queues[queue] !== all { return done(-EBADF) }
    }
}
@_foreign @_layout(32, 4) public struct kevent {
    public var ident: UInt, filter: Int16, flags: UInt16, fflags: UInt32, data: Int, udata: UnsafeMutableRawPointer!
    public init() { (ident, filter, flags, fflags, data, udata) = (0, 0, 0, 0, 0, nil) }
    public init(ident: UInt, filter: Int16, flags: UInt16, fflags: UInt32, data: Int, udata: UnsafeMutableRawPointer!) {
        (self.ident, self.filter, self.flags, self.fflags, self.data, self.udata) = (ident, filter, flags, fflags, data, udata)
    }
}
