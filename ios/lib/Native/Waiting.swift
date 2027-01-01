// How stacks wait for each other, for a time and for files. There is one thread: what is between two of these calls happens at once,
// and so nothing here is guarded.

@_native("rt.co_serial") public func _stackSerial() -> Int
@_native("rt.co_watch") func _watch(_ file: Int, _ events: Int)
@_native("rt.co_watched") func _watched() -> Int

/// Who waits for something, in the order they came.
public final class _Line {
    private final class Place {
        let stack: Int
        var called = false
        init(_ stack: Int) { self.stack = stack }
    }
    private var places: [Place] = []
    public init() {}
    public var isEmpty: Bool { return places.isEmpty }
    /// Waits to be called. False: the time came first, by the clock of `_now(0)`.
    @discardableResult public func wait(until: UInt64 = .max) -> Bool {
        let me = Place(_currentStack())
        places.append(me)
        // Who only looks, maybe again and again, lets others do what it looks for.
        if until != .max && _now(0) >= until { _yieldStack() }
        while !me.called {
            if until != .max {
                if _now(0) >= until {
                    places.removeAll { $0 === me }
                    _wakeAt(me.stack, 0)
                    return false
                }
                _wakeAt(me.stack, until)
            }
            _park()
        }
        if until != .max { _wakeAt(me.stack, 0) }
        return true
    }
    /// The one that has waited longest goes on. False: nobody waits.
    @discardableResult public func callOne() -> Bool {
        if places.isEmpty { return false }
        let one = places.removeFirst()
        one.called = true
        _wake(one.stack)
        return true
    }
    public func callAll() {
        let all = places
        places = []
        for one in all {
            one.called = true
            _wake(one.stack)
        }
    }
}

/// Leaves this stack until then, by the clock of `_now(0)`.
public func _rest(until: UInt64) {
    let me = _currentStack()
    while _now(0) < until {
        _wakeAt(me, until)
        _park()
    }
    _wakeAt(me, 0)
}

/// Waits for events of files, as `poll` has them. What came to each, or nothing if the time came first.
public func _waitFiles(_ files: [(file: Int32, events: UInt16)], until: UInt64 = .max) -> [UInt16] {
    let me = _currentStack()
    for one in files { _watch(Int(one.file), Int(one.events)) }
    if until != .max { _wakeAt(me, until) }
    _park()
    if until != .max { _wakeAt(me, 0) }
    let came = UInt(bitPattern: _watched())
    return files.indices.map { $0 < 4 ? UInt16(truncatingIfNeeded: came >> UInt($0 * 16)) : 0 }
}
public func _waitFile(_ file: Int32, _ events: UInt16, until: UInt64 = .max) -> UInt16 {
    while true {
        let came = _waitFiles([(file, events)], until: until)[0]
        if came != 0 || (until != .max && _now(0) >= until) { return came }
    }
}

/// Something to be done at a time.
public final class _Due {
    fileprivate let at: UInt64
    fileprivate var body: (() -> Void)?
    fileprivate init(_ at: UInt64, _ body: @escaping () -> Void) { (self.at, self.body) = (at, body) }
    public func cancel() { body = nil }
}
/// All there is to be done at a time, by one stack that waits for the next of them.
public enum _Clock {
    /// The next one is the last.
    private static var all: [_Due] = []
    private static var stack = 0
    @discardableResult public static func at(_ time: UInt64, _ body: @escaping () -> Void) -> _Due {
        let one = _Due(time, body)
        var low = 0, high = all.count
        while low < high {
            let middle = (low + high) / 2
            if all[middle].at > time { low = middle + 1 } else { high = middle }
        }
        all.insert(one, at: low)
        if stack == 0 { stack = _spawn { turn() } } else if low == all.count - 1 { _wake(stack) }
        return one
    }
    private static func turn() {
        while true {
            while let one = all.last, one.at <= _now(0) || one.body == nil {
                all.removeLast()
                let body = one.body
                one.body = nil
                body?()
            }
            _wakeAt(stack, all.last?.at ?? 0)
            _park()
        }
    }
}
