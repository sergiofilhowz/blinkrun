import Synchronization
struct Big: AtomicRepresentable {
    typealias AtomicRepresentation = WordPair.AtomicRepresentation
    var a: UInt, b: UInt
    static func encodeAtomicRepresentation(_ value: consuming Big) -> AtomicRepresentation { WordPair.encodeAtomicRepresentation(WordPair(first: value.a, second: value.b)) }
    static func decodeAtomicRepresentation(_ storage: consuming AtomicRepresentation) -> Big { let p = WordPair.decodeAtomicRepresentation(storage); return Big(a: p.first, b: p.second) }
}
func swap<T: AtomicRepresentable>(_ a: borrowing Atomic<T>, _ v: T) -> T where T.AtomicRepresentation == UInt64.AtomicRepresentation { a.exchange(v, ordering: .relaxed) }
let b = Atomic(Big(a: 1, b: 2)), d = Atomic(2.5)
print(b.exchange(Big(a: 3, b: 4), ordering: .relaxed), b.load(ordering: .relaxed).b, swap(d, 1.5), swap(d, 3))
struct Node: AtomicOptionalRepresentable {
    var at: UnsafeMutablePointer<Int>
    static func encodeAtomicRepresentation(_ v: consuming Node) -> UnsafeMutablePointer<Int>.AtomicRepresentation { UnsafeMutablePointer<Int>.encodeAtomicRepresentation(v.at) }
    static func decodeAtomicRepresentation(_ s: consuming UnsafeMutablePointer<Int>.AtomicRepresentation) -> Node { Node(at: UnsafeMutablePointer<Int>.decodeAtomicRepresentation(s)) }
    static func encodeAtomicOptionalRepresentation(_ v: consuming Node?) -> UnsafeMutablePointer<Int>.AtomicOptionalRepresentation { UnsafeMutablePointer<Int>.encodeAtomicOptionalRepresentation(v?.at) }
    static func decodeAtomicOptionalRepresentation(_ s: consuming UnsafeMutablePointer<Int>.AtomicOptionalRepresentation) -> Node? { UnsafeMutablePointer<Int>.decodeAtomicOptionalRepresentation(s).map { Node(at: $0) } }
}
let p = UnsafeMutablePointer<Int>.allocate(capacity: 1); p.pointee = 9
let head = Atomic<Node?>(nil)
print(head.load(ordering: .relaxed) == nil, head.compareExchange(expected: nil, desired: Node(at: p), ordering: .acquiringAndReleasing).exchanged, head.load(ordering: .acquiring)!.at.pointee)
