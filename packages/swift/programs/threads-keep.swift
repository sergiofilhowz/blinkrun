// Threads that keep objects and let them go through C. What counts them is the library's, though the program says by itself
// what it is like: it isn't cut in two by another thread's turn, as the program's own C may be.
import Dispatch
import Keep
import Synchronization

final class One { deinit { ended += 1 } }
nonisolated(unsafe) var ended = 0

// Each thread says so many times that it keeps the object. All of that is taken back at once: who made it has it still.
let one = One(), at = Unmanaged.passUnretained(one).toOpaque()
let threads = 4, each = 10_000_000
DispatchQueue.concurrentPerform(iterations: threads) { _ in for _ in 0..<each { keep_n(at, 1) } }
drop_n(at, UInt32(threads * each))
print(ended == 0 ? "the one who made it has it still" : "it has ended, and is still kept")

// Threads that swap strong references without a lock: whoever reads one says so in the word beside it before it
// keeps the object, and whoever takes one out keeps it for all who are reading.

let alive = Atomic<Int>(0)
var wrong = 0

final class Spot<Value: AnyObject>: @unchecked Sendable {
    private let word: Atomic<WordPair>
    private let window = 20
    init(_ v: Value?) { word = Atomic(WordPair(first: v.map { UInt(bitPattern: Unmanaged.passRetained($0).toOpaque()) } ?? 0, second: 0)) }
    deinit { one(word.load(ordering: .relaxed).first)?.release() }
    private func one(_ at: UInt) -> Unmanaged<Value>? { UnsafeRawPointer(bitPattern: at).map { Unmanaged.fromOpaque($0) } }
    private func readers(_ w: WordPair) -> Int { Int(w.second & 0xFFFF) }
    private func version(_ w: WordPair) -> UInt { w.second >> 16 }

    private func begin(_ hint: WordPair? = nil) -> WordPair {
        var old = hint ?? word.load(ordering: .relaxed)
        if old.first == 0 { return old }
        while true {
            let new = WordPair(first: old.first, second: old.second + 1)
            let (done, was) = word.weakCompareExchange(expected: old, desired: new, ordering: .acquiring)
            if done { return new }
            old = was
            if old.first == 0 { return old }
        }
    }
    private func finish(_ value: WordPair) -> Value? {
        if value.first == 0 { return nil }
        let result = one(value.first)!.takeUnretainedValue()
        var current = value
        var done = false
        repeat {
            (done, current) = word.weakCompareExchange(expected: current, desired: WordPair(first: current.first, second: current.second - 1), ordering: .acquiringAndReleasing)
        } while !done && current.first == value.first && version(current) == version(value)
        if !done { one(value.first)!.release() }
        return result
    }
    func load() -> Value? { finish(begin()) }

    private func attempt(_ old: inout WordPair, _ new: Unmanaged<Value>?) -> (Bool, Value?) {
        let next = WordPair(first: new.map { UInt(bitPattern: $0.toOpaque()) } ?? 0, second: (version(old) + 1) << 16)
        guard let ref = one(old.first) else {
            let (done, current) = word.compareExchange(expected: old, desired: next, ordering: .acquiringAndReleasing)
            if done { return (true, nil) }
            old = begin(current)
            return (false, nil)
        }
        var held = readers(old) + window
        keep_n(ref.toOpaque(), UInt32(held))
        while true {
            let (done, current) = word.compareExchange(expected: old, desired: next, ordering: .acquiringAndReleasing)
            if done {
                drop_n(ref.toOpaque(), UInt32(held - readers(current) + 1))
                return (true, ref.takeRetainedValue())
            }
            if version(current) != version(old) {
                drop_n(ref.toOpaque(), UInt32(held + 1))
                old = begin(current)
                return (false, nil)
            }
            if readers(current) > held {
                let more = readers(current) + window
                keep_n(ref.toOpaque(), UInt32(more - held))
                held = more
            }
            old = current
        }
    }
    @discardableResult func exchange(_ desired: __owned Value?) -> Value? {
        let new = desired.map { Unmanaged.passRetained($0) }
        var old = begin()
        while true {
            let (done, was) = attempt(&old, new)
            if done { return was }
        }
    }
    func compareExchange(expected: Value?, desired: __owned Value?) -> (Bool, Value?) {
        let at = expected.map { UInt(bitPattern: Unmanaged.passUnretained($0).toOpaque()) } ?? 0
        let new = desired.map { Unmanaged.passRetained($0) }
        var old = begin()
        while old.first == at {
            let (done, was) = attempt(&old, new)
            if done { return (true, was) }
        }
        new?.release()
        return (false, finish(old))
    }
}

final class Node: @unchecked Sendable {
    private let _next: Spot<Node>, _value = Atomic<Int>(-1)
    init(_ v: Int, _ n: Node? = nil) {
        _next = Spot(n)
        _value.store(v, ordering: .relaxed)
        alive.wrappingAdd(1, ordering: .relaxed)
    }
    deinit {
        var node = _next.exchange(nil)
        while node != nil && isKnownUniquelyReferenced(&node) {
            let next = node!._next.exchange(nil)
            withExtendedLifetime(node) {}
            node = next
        }
        alive.wrappingSubtract(1, ordering: .relaxed)
    }
    var value: Int { _value.load(ordering: .relaxed) }
    func clear() -> Int { _value.exchange(-1, ordering: .relaxed) }
    var next: Node? { _next.load() }
    func changeNext(_ expected: Node?, _ desired: Node?) -> (Bool, Node?) { _next.compareExchange(expected: expected, desired: desired) }
    func clearNext() -> Node? { _next.exchange(nil) }
}

final class Line: @unchecked Sendable {
    let head: Node
    init(_ n: Int) {
        var all: Node?
        for v in (0..<n).reversed() { all = Node(v, all) }
        head = Node(-1, all)
    }
    deinit {
        var node = head.clearNext()
        while let n = node { node = n.clearNext() }
    }
    /// Takes the value out of its place, and puts it at the end.
    func sink(_ value: Int) {
        var current = head
        var next = head.next
        var anchor = current
        var anchorNext = next
        var found = false
        var new: Node?
        while true {
            if let n = next {
                var v = n.value
                if !found, v == value {
                    found = true
                    new = Node(n.clear())
                    v = -1
                }
                current = n
                next = n.next
                if v != -1 {
                    if current !== anchor { _ = anchor.changeNext(anchorNext, n) }
                    anchor = current
                    anchorNext = next
                }
            } else {
                if !found { print("lost \(value) in \(read())"); wrong += 1; return }
                let (done, was) = current.changeNext(nil, new)
                if done {
                    if current !== anchor { _ = anchor.changeNext(anchorNext, new) }
                    return
                }
                next = was
            }
        }
    }
    func read() -> [Int] {
        var all: [Int] = [], node = head
        while let n = node.next {
            if n.value != -1 { all.append(n.value) }
            node = n
        }
        return all
    }
}

func shuffle(_ threads: Int, _ times: Int) {
    let line = Line(threads)
    DispatchQueue.concurrentPerform(iterations: threads) { me in
        for _ in 0..<times { line.sink(me) }
    }
    let all = line.read()
    if all.sorted() != Array(0..<threads) { print("read", all); wrong += 1 }
}
for n in [2, 3, 4, 8] {
    shuffle(n, 10_000)
    let left = alive.load(ordering: .relaxed)
    if left != 0 { print("with \(n): \(left) are left"); wrong += 1; break }
}
print(wrong == 0 ? "all are there, and none is left" : "wrong: \(wrong)")
