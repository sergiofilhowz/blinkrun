// Connections to servers: made when one is needed, kept for a while when its work is done, and given to who comes next.

/// One connection, plain or secured, and what has come over it that nobody took yet.
final class Link {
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
    init(_ k: String, _ f: Int32) { (key, file) = (k, f); (own, peer) = (_ownAddress(f), _peerAddress(f)) }
    deinit { close() }
    func close() { if file >= 0 { secure?.close(); _ = _native_close(file); file = -1 }; secure = nil; room?.deallocate(); room = nil; (from, to) = (0, 0) }
    /// Nobody waits for it: it needs no memory.
    func rest() { room?.deallocate(); room = nil; (from, to) = (0, 0); idle = _now(0) }
    /// Whether the other end is still there and has said nothing that wasn't asked for. A secured one may have: what its next time is to be like.
    var isQuiet: Bool { file >= 0 && from == to && (_look([(file, 1)])[0] == 0 || secure != nil && fill() == -35) }
    /// Whether some of what it was given is still to go
    var owes: Bool { secure?.owes ?? false }
    var count: Int { to - from }
    var bytes: UnsafeRawBufferPointer { UnsafeRawBufferPointer(start: room.map { UnsafeRawPointer($0) + from }, count: to - from) }
    func drop(_ n: Int) { from += n; if from == to { (from, to) = (0, 0) } }
    /// Takes what has come, after what there is: how much, 0 at the end, -35 when nothing has.
    func fill() -> Int {
        if room == nil { room = .allocate(byteCount: Link.size, alignment: 16) }
        if from > 0 { room!.copyMemory(from: room! + from, byteCount: to - from); (from, to) = (0, to - from) }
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
    /// A connection that is there, or nil with the right to make one; waits while there are as many as may be.
    func take(_ key: String, _ most: Int, _ priority: Float, _ wait: () throws -> Void) throws -> Link? {
        if let l = quiet(key) { busy[key, default: 0] += 1; return l }
        if busy[key, default: 0] >= max(1, most) {
            let me = Waiting(_currentStack(), priority)
            lines[key, default: []].append(me)
            do { while !me.called { try wait() } } catch {
                lines[key]?.removeAll { $0 === me }
                if me.called { next(key) }
                throw error
            }
            return quiet(key)
        }
        busy[key, default: 0] += 1
        return nil
    }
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
            if let first = idle.first { watch(first.idle + Pool.rest) }
        }
    }
    func closeIdle() { for l in idle { l.close() }; idle = []; due?.cancel(); due = nil }
    func close() { closed = true; closeIdle() }
    deinit { due?.cancel(); for l in idle { l.close() } }
}
