import Darwin
import Synchronization

setvbuf(stdout, nil, _IOLBF, 0)

// One word that several change at once
final class Counters: Sendable {
    let hits = Atomic(0), small = Atomic<UInt8>(250), on = Atomic(false), ratio = Atomic(0.5)
}
let all = Counters()
print(all.hits.load(ordering: .relaxed), all.hits.wrappingAdd(5, ordering: .relaxed), all.hits.add(2, ordering: .sequentiallyConsistent))
print(all.hits.subtract(3, ordering: .acquiring), all.hits.wrappingSubtract(10, ordering: .releasing), all.hits.load(ordering: .acquiring))
print(all.small.wrappingAdd(10, ordering: .acquiringAndReleasing), all.small.wrappingSubtract(5, ordering: .relaxed), all.small.load(ordering: .sequentiallyConsistent))
print(all.hits.exchange(12, ordering: .relaxed), all.hits.compareExchange(expected: 12, desired: 13, ordering: .relaxed), all.hits.compareExchange(expected: 12, desired: 14, successOrdering: .acquiringAndReleasing, failureOrdering: .acquiring))
print(all.hits.min(4, ordering: .relaxed), all.hits.max(9, ordering: .relaxed), all.hits.load(ordering: .relaxed))
print(all.hits.bitwiseAnd(8, ordering: .relaxed), all.hits.bitwiseOr(3, ordering: .relaxed), all.hits.bitwiseXor(1, ordering: .relaxed), all.hits.load(ordering: .relaxed))
all.hits.store(-1, ordering: .releasing)
print(all.hits.load(ordering: .relaxed), all.hits.min(3, ordering: .relaxed), all.hits.max(3, ordering: .relaxed))
print(all.on.logicalOr(true, ordering: .relaxed), all.on.logicalAnd(true, ordering: .relaxed), all.on.logicalXor(true, ordering: .relaxed), all.on.exchange(true, ordering: .relaxed), all.on.load(ordering: .relaxed))
print(all.ratio.exchange(1.5, ordering: .relaxed), all.ratio.compareExchange(expected: 1.5, desired: -0.0, ordering: .relaxed), all.ratio.compareExchange(expected: 0.0, desired: 3, ordering: .relaxed), all.ratio.load(ordering: .relaxed))
var tries = 0
while true {
    let (done, _) = all.hits.weakCompareExchange(expected: 3, desired: 4, ordering: .relaxed)
    tries += 1
    if done || tries > 1000 { break }
}
print(tries <= 1000, all.hits.load(ordering: .relaxed), all.hits.weakCompareExchange(expected: 9, desired: 1, successOrdering: .relaxed, failureOrdering: .relaxed))

// Types of the program's own
enum Phase: UInt8, AtomicRepresentable { case idle, running, done }
let phase = Atomic(Phase.idle)
print(phase.compareExchange(expected: .idle, desired: .running, ordering: .acquiringAndReleasing), phase.exchange(.done, ordering: .relaxed), phase.load(ordering: .relaxed))
struct Handle: RawRepresentable, AtomicRepresentable { var rawValue: Int }
let handle = Atomic(Handle(rawValue: 7))
print(handle.exchange(Handle(rawValue: 8), ordering: .relaxed).rawValue, handle.load(ordering: .relaxed))
struct Pair: AtomicRepresentable {
    var a: UInt32, b: UInt32
    static func encodeAtomicRepresentation(_ value: consuming Pair) -> UInt64.AtomicRepresentation { UInt64.encodeAtomicRepresentation(UInt64(value.a) << 32 | UInt64(value.b)) }
    static func decodeAtomicRepresentation(_ representation: consuming UInt64.AtomicRepresentation) -> Pair {
        let bits = UInt64.decodeAtomicRepresentation(representation)
        return Pair(a: UInt32(bits >> 32), b: UInt32(truncatingIfNeeded: bits))
    }
}
let pair = Atomic(Pair(a: 1, b: 2))
print(pair.exchange(Pair(a: 3, b: 4), ordering: .relaxed), pair.load(ordering: .relaxed))

// Pointers and optionals
let room = UnsafeMutablePointer<Int>.allocate(capacity: 2)
room.initialize(repeating: 5, count: 2)
let place = Atomic<UnsafeMutablePointer<Int>?>(nil)
print(place.load(ordering: .relaxed) as Any, place.compareExchange(expected: nil, desired: room, ordering: .relaxed).exchanged, place.load(ordering: .relaxed)!.pointee, place.exchange(room + 1, ordering: .relaxed) == room)
place.store(nil, ordering: .relaxed)
print(place.load(ordering: .relaxed) == nil)
let raw = Atomic(UnsafeRawPointer(room))
print(raw.load(ordering: .relaxed) == UnsafeRawPointer(room))
let words = Atomic(WordPair(first: 1, second: 2))
print(words.exchange(WordPair(first: 3, second: 4), ordering: .relaxed), words.load(ordering: .relaxed).second, words.compareExchange(expected: WordPair(first: 3, second: 4), desired: WordPair(first: 5, second: 6), ordering: .relaxed).exchanged)
let nap = Atomic(Duration.seconds(2))
print(nap.exchange(.milliseconds(5), ordering: .relaxed), nap.load(ordering: .relaxed))
final class Node: Sendable { let name: String; init(_ n: String) { name = n }; deinit { print("gone", name) } }
let lazily = AtomicLazyReference<Node>()
print(lazily.load() == nil, lazily.storeIfNil(Node("one")).name, lazily.storeIfNil(Node("two")).name, lazily.load()!.name)
let owned = Atomic<Unmanaged<Node>?>(nil)
owned.store(.passRetained(Node("kept")), ordering: .releasing)
if let was = owned.exchange(nil, ordering: .acquiring) { print(was.takeRetainedValue().name) }

// The orders
print(AtomicLoadOrdering.relaxed, AtomicStoreOrdering.releasing, AtomicUpdateOrdering.acquiringAndReleasing, AtomicUpdateOrdering.sequentiallyConsistent, AtomicLoadOrdering.acquiring == .acquiring)
atomicMemoryFence(ordering: .sequentiallyConsistent)

// Many at once
let sum = Atomic(0)
await withTaskGroup(of: Void.self) { group in
    for i in 1...50 {
        group.addTask {
            for _ in 0..<1000 { sum.wrappingAdd(i, ordering: .relaxed) }
            await Task.yield()
            var seen = sum.load(ordering: .relaxed)
            while true {
                let (ok, now) = sum.weakCompareExchange(expected: seen, desired: seen + 1, ordering: .relaxed)
                if ok { break }
                seen = now
            }
        }
    }
}
print(sum.load(ordering: .relaxed))
