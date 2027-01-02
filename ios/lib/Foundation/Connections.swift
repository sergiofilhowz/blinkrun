// Connections to servers: made when one is needed, kept for a while when its work is done, and given to who comes next.

/// One connection, plain or secured, and what has come over it that nobody took yet.
class Link {
    let key: String
    private(set) var file: Int32
    var secure: _Secure?
    private var room: UnsafeMutableRawPointer?, from = 0, to = 0
    private static let size = 128 << 10
    /// How many requests it has served, and since when nobody uses it
    var served = 0, idle: UInt64 = 0
    /// Not all of a request went: nobody can ask anything more over it.
    var cut = false
    var own: _Address?, peer: _Address?
    /// What is small goes at once: it isn't kept until the other end has said that it has what went before.
    init(_ k: String, _ f: Int32) { (key, file) = (k, f); if f >= 0 { (own, peer) = (_ownAddress(f), _peerAddress(f)); _ = _setOption(f, 6, 1, 1) } }
    deinit { close() }
    func close() { if file >= 0 { secure?.close(); secure?.leave(); _ = _native_close(file); file = -1 }; secure = nil; room?.deallocate(); room = nil; (from, to, mark) = (0, 0, nil) }
    /// Nobody waits for it: it needs no memory.
    func rest() { room?.deallocate(); room = nil; (from, to, mark) = (0, 0, nil); idle = _now(0) }
    /// Whether the other end is still there and has said nothing that wasn't asked for. A secured one may have: what its next time is to be like.
    var isQuiet: Bool { file >= 0 && from == to && (_look([(file, 1)])[0] == 0 || secure != nil && fill() == -35) }
    /// The part of it that is one request's, where many share it; and the connection itself
    var lane: Lane? { nil }
    var carrier: Link { self }
    /// Whether it is known that nothing more comes
    var isEnded: Bool { false }
    /// Whether some of what it was given is still to go
    var owes: Bool { secure?.owes ?? false }
    var count: Int { to - from }
    var bytes: UnsafeRawBufferPointer { UnsafeRawBufferPointer(start: room.map { UnsafeRawPointer($0) + from }, count: to - from) }
    func drop(_ n: Int) { from += n; if from == to, mark == nil { (from, to) = (0, 0) } }
    /// From where on what was taken is still here, as who asked may want it as it came
    private var mark: Int?
    func hold() { mark = from }
    func release() { mark = nil; drop(0) }
    /// As if nothing had been taken since; false if that was too much to hold.
    func back() -> Bool { guard let m = mark else { return false }; from = m; release(); return true }
    /// So much of what has come
    func piece(_ n: Int) -> [UInt8] { let p = Array(bytes[..<n]); drop(n); return p }
    /// Takes what has come, after what there is: how much, 0 at the end, -35 when nothing has.
    func fill() -> Int {
        if room == nil { room = .allocate(byteCount: Link.size, alignment: 16) }
        if mark == 0, to == Link.size { mark = nil }
        let start = mark ?? from
        if start > 0 { room!.copyMemory(from: room! + start, byteCount: to - start); (from, to, mark) = (from - start, to - start, mark.map { _ in 0 }) }
        guard to < Link.size else { return -40 }
        let n = take(room! + to, Link.size - to)
        if n > 0 { to += n }
        return n
    }
    func take(_ at: UnsafeMutableRawPointer, _ n: Int) -> Int { secure != nil ? secure!.read(at, n) : _receive(file, at, n) }
    func give(_ at: UnsafeRawPointer, _ n: Int) -> Int { secure != nil ? secure!.write(at, n) : _send(file, at, n) }
}

/// The connections of a session.
final class Pool {
    private var idle: [Link] = [], busy: [String: Int] = [:], lines: [String: [Waiting]] = [:], due: _Due?, closed = false
    private final class Waiting { let stack: Int, priority: Float; var called = false; init(_ s: Int, _ p: Float) { (stack, priority) = (s, p) } }
    /// For how long one is kept that nobody uses
    private static let rest: UInt64 = 30_000_000_000
    private func quiet(_ key: String) -> Link? {
        while let i = idle.lastIndex(where: { $0.key == key }) { let l = idle.remove(at: i); if l.isQuiet { return l }; l.close() }
        return nil
    }
    /// A connection that is there, or nil with the right to make one; waits while there are as many as may be. One that is there then is
    /// for who has waited, who was called and takes it as soon as its stack goes on.
    func take(_ key: String, _ most: Int, _ priority: Float, _ wait: () throws -> Void) throws -> Link? {
        if busy[key, default: 0] >= max(1, most) {
            let me = Waiting(_currentStack(), priority)
            lines[key, default: []].append(me)
            do { while !me.called { try wait() } } catch {
                lines[key]?.removeAll { $0 === me }
                if me.called { next(key) }
                throw error
            }
        } else { busy[key, default: 0] += 1 }
        return quiet(key)
    }

    /// Those that many requests share; who makes the first to a server, whom the others wait for, as it may be all that they need; and
    /// the servers that are known to have none, and those that want none
    private var shared: [String: Shared] = [:], making: [String: [Waiting]] = [:], olds: Set<String> = []
    private(set) var refusing: Set<String> = []
    /// A lane of one that is there; or nil, and then whether it is for the caller to say what the server speaks.
    func lane(_ key: String, _ priority: Float, _ wait: () throws -> Void) throws -> (Lane?, makes: Bool) {
        while true {
            if let s = shared[key] {
                if let l = try s.open(priority, wait) { return (l, false) }
                if shared[key] === s { shared[key] = nil }
                continue
            }
            if olds.contains(key) { return (nil, false) }
            if making[key] == nil { making[key] = []; return (nil, true) }
            let me = Waiting(_currentStack(), priority)
            making[key]!.append(me)
            do { while !me.called { try wait() } } catch { making[key]?.removeAll { $0 === me }; throw error }
            // The first got nowhere: each tries for himself.
            if shared[key] == nil, !olds.contains(key) { return (nil, false) }
        }
    }
    /// What the server speaks: who waited goes on. `isOld` is nil when nobody knows.
    func made(_ key: String, _ s: Shared?, isOld: Bool? = nil) {
        if let s {
            if closed || shared[key].map({ !$0.isLeaving }) ?? false { s.leave() } else { shared[key] = s; s.rested = { [weak self] s in if let self { if closed { s.close() } else if due == nil { watch(s.idle + Pool.rest) } } } }
        } else if isOld ?? false { olds.insert(key) }
        for one in making.removeValue(forKey: key) ?? [] { one.called = true; _wake(one.stack) }
    }
    /// The server wants to be asked in the old way.
    func refuse(_ key: String) { refusing.insert(key); olds.insert(key); shared.removeValue(forKey: key)?.leave() }

    /// It may serve another, or it is over.
    func give(_ key: String, _ l: Link?) {
        if let l {
            if closed { l.close() } else {
                l.rest()
                idle.append(l)
                if due == nil { watch(l.idle + Pool.rest) }
            }
        }
        next(key)
    }
    /// Who waits most urgently, and longest, has the place of who ended.
    private func next(_ key: String) {
        if let line = lines[key], !line.isEmpty {
            var best = 0
            for i in line.indices where line[i].priority > line[best].priority { best = i }
            let one = lines[key]!.remove(at: best)
            one.called = true
            return _wake(one.stack)
        }
        lines[key] = nil
        busy[key] = busy[key].flatMap { $0 > 1 ? $0 - 1 : nil }
    }
    private func watch(_ at: UInt64) {
        due = _Clock.at(at) { [weak self] in
            guard let self else { return }
            due = nil
            let now = _now(0)
            for l in idle where l.idle + Pool.rest <= now { l.close() }
            idle.removeAll { $0.file < 0 }
            for (k, s) in shared where s.isOver || s.isIdle && s.idle + Pool.rest <= now { shared[k] = nil; s.close() }
            if let next = (idle.map { $0.idle } + shared.values.filter { $0.isIdle }.map { $0.idle }).min() { watch(next + Pool.rest) }
        }
    }
    func closeIdle() { for l in idle { l.close() }; idle = [] }
    /// Who comes next has a new one; who has one keeps it until his work is done.
    func leave() { closeIdle(); for s in shared.values { s.leave() }; shared = [:]; due?.cancel(); due = nil }
    func close() { closed = true; leave() }
    deinit { due?.cancel(); for l in idle { l.close() }; for s in shared.values { s.leave() } }
}
