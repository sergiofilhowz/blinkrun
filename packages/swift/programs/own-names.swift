// Names that stand for a parameter of the same name, types named without what they are made for from
// inside, what a protocol says that leads back to where it began.
struct Ring<Element> {
    typealias Element = Element
    var items: [Element]
    struct Store { var all: [Element] }
}
extension Ring: Sequence {
    struct Iterator: IteratorProtocol {
        var left: ArraySlice<Element>
        mutating func next() -> Element? { left.popFirst() }
    }
    func makeIterator() -> Iterator { Iterator(left: items[...]) }
    struct Handle { var at: Int; func look(_ r: Ring) -> Element { r.items[at] } }
}
extension Ring.Store {
    typealias Handle = Ring.Handle
    typealias Whole = Ring
    func handle(_ at: Int) -> Handle { Handle(at: at) }
    var whole: Whole { Ring(items: all) }
}
extension Ring where Element == Int { var sum: Int { var s = 0; for x in self { s += x }; return s } }
let ring = Ring(items: ["a", "b", "c"])
let store = Ring.Store(all: [3, 4])
print(store.handle(1).look(Ring(items: [5, 6])), store.whole.sum, ring.map { $0 + "!" })
print(Ring<String>.Element.self, Ring<Int>.Store.Handle.self)

protocol Stored {
    associatedtype Value
    init(_ value: Value)
    var value: Value { get }
}
protocol Keepable {
    associatedtype Kept: Stored where Kept.Value == Self
}
struct IntBox: Stored { let value: Int; init(_ value: Int) { self.value = value } }
struct MaybeBox: Stored { let value: Int?; init(_ value: Int?) { self.value = value } }
protocol OptionalKeepable: Keepable {
    associatedtype KeptOptional: Stored where KeptOptional.Value == Self?
}
extension Int: OptionalKeepable { typealias Kept = IntBox; typealias KeptOptional = MaybeBox }
struct RawBox<W: RawRepresentable>: Stored where W.RawValue: OptionalKeepable {
    let box: W.RawValue.KeptOptional
    init(_ value: W?) { box = W.RawValue.KeptOptional(value?.rawValue) }
    var value: W? { box.value.flatMap(W.init(rawValue:)) }
    func plain(_ x: W) -> W.RawValue { W.RawValue.Kept(x.rawValue).value }
}
enum Level: Int { case low = 1, high }
print(RawBox<Level>(.high).value as Any, RawBox<Level>(nil).value as Any, RawBox<Level>(.low).plain(.high))
let bits = 3
let mask: UInt = (1 &<< bits) - 1
print(mask, UInt8(200) &<< bits, -16 &>> bits, Int8(4) &<< UInt(2))
