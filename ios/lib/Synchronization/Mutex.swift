// A value that one stack at a time has. There is one thread, so that who finds the lock free has it; who doesn't waits in line, and
// the line is made when there is somebody to stand in it.

import Native

/// It is an object for the compiler, which has no structure that stays where it is.
private final class Held<Value: ~Copyable> {
    var value: Value, owner = 0, line: _Line?
    init(_ value: consuming Value) { self.value = value }
    func lock() {
        let me = _stackSerial()
        if owner == 0 { owner = me; return }
        precondition(owner != me, "BUG IN CLIENT OF LIBPLATFORM: Trying to recursively lock an os_unfair_lock")
        let line = self.line ?? _Line()
        self.line = line
        while owner != 0 { line.wait() }
        owner = me
    }
    func unlock() {
        owner = 0
        line?.callOne()
    }
}

@frozen public struct Mutex<Value: ~Copyable>: ~Copyable, @unchecked Sendable {
    private let held: Held<Value>
    public init(_ initialValue: consuming sending Value) { held = Held(initialValue) }

    public borrowing func withLock<Result: ~Copyable, E: Error>(_ body: (inout sending Value) throws(E) -> sending Result) throws(E) -> sending Result {
        held.lock()
        defer { held.unlock() }
        return try body(&held.value)
    }
    /// Nil while somebody has it, who asks included.
    public borrowing func withLockIfAvailable<Result: ~Copyable, E: Error>(_ body: (inout sending Value) throws(E) -> sending Result) throws(E) -> sending Result? {
        if held.owner != 0 { return nil }
        held.lock()
        defer { held.unlock() }
        return try body(&held.value)
    }
}
