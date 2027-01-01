// What a collection made of another one has: types inside it that ask for its `Element`, and cases that hold what never comes.
struct Inc<Base: Sequence> {
    let base: Base
    let transform: (Base.Element, Base.Element) -> Base.Element
}
extension Inc: Sequence {
    struct Iterator: IteratorProtocol {
        var it: Base.Iterator
        mutating func next() -> Base.Element? { it.next() }
    }
    func makeIterator() -> Iterator { Iterator(it: base.makeIterator()) }
}
extension Inc: Collection where Base: Collection {
    struct Index: Comparable {
        let base: Base.Index
        let result: Element?
        init(base: Base.Index, result: Element?) { self.base = base; self.result = result }
        static func < (a: Self, b: Self) -> Bool { a.base < b.base }
        static func == (a: Self, b: Self) -> Bool { a.base == b.base }
    }
    var startIndex: Index { Index(base: base.startIndex, result: base.first) }
    var endIndex: Index { Index(base: base.endIndex, result: nil) }
    func index(after i: Index) -> Index { let n = base.index(after: i.base); return Index(base: n, result: n == base.endIndex ? nil : transform(i.result!, base[n])) }
    subscript(i: Index) -> Base.Element { i.result! }
}
let s = Inc(base: [1, 2, 3], transform: +)
print(s.startIndex.result ?? -1)
print(s[s.index(after: s.startIndex)], s.map { $0 }, s.count)

struct Exc<Base: Sequence, Result> { let base: Base; let initial: Result; let transform: (inout Result, Base.Element) -> Void }
extension Exc: Sequence {
    struct Iterator: IteratorProtocol {
        var it: Base.Iterator
        var current: Result?
        let transform: (inout Result, Base.Element) -> Void
        mutating func next() -> Result? {
            guard let result = current else { return nil }
            current = it.next().map { element in
                var result = result
                transform(&result, element)
                return result
            }
            return result
        }
    }
    func makeIterator() -> Iterator { Iterator(it: base.makeIterator(), current: initial, transform: transform) }
}
extension Exc: Collection where Base: Collection {
    struct Index: Comparable {
        enum Representation { case base(Base.Index, Result), end }
        let representation: Representation
        static func == (a: Self, b: Self) -> Bool {
            switch (a.representation, b.representation) {
            case (.base(let a, _), .base(let b, _)): return a == b
            case (.end, .end): return true
            case (.base, .end), (.end, .base): return false
            }
        }
        static func < (a: Self, b: Self) -> Bool {
            switch (a.representation, b.representation) {
            case (.end, _): return false
            case (_, .end): return true
            case (.base(let a, _), .base(let b, _)): return a < b
            }
        }
    }
    var startIndex: Index { Index(representation: .base(base.startIndex, initial)) }
    var endIndex: Index { Index(representation: .end) }
    subscript(i: Index) -> Result { switch i.representation { case .base(_, let r): return r; case .end: fatalError() } }
    func index(after i: Index) -> Index {
        switch i.representation {
        case .base(base.endIndex, _): return Index(representation: .end)
        case .base(let i, var result):
            transform(&result, base[i])
            return Index(representation: .base(base.index(after: i), result))
        case .end: fatalError()
        }
    }
}
print(Array(Exc(base: [1, 2, 3], initial: 0, transform: +=)))
let e = Exc(base: EmptyCollection<Int>(), initial: 0, transform: +=)
print(e.count, e.startIndex == e.endIndex, e[e.startIndex])
let f = Exc(base: [1, 2, 3], initial: "", transform: { $0 += "\($1)" })
print(f.count, f[f.index(f.startIndex, offsetBy: 2)])

struct No { func next(_ i: Int) -> Int { fatalError("no") } }
enum Rep { case base(Int, Int), end }
func go(_ n: Int) -> Rep { if n == 0 { return .end }; return .base(No().next(n), 2) }
print(go(0))

// A `[]` of which nothing is said
struct Bad: Error {}
extension Sequence {
    func fold(_ f: (Element, Element) throws -> Element) rethrows -> [Element] { [] }
    func fold<R>(_ r: R, _ f: (R, Element) throws -> R) rethrows -> [R] { var r = r; var out = [r]; for x in self { r = try f(r, x); out.append(r) }; return out }
}
func quiet<T>(_ f: @autoclosure () throws -> T) { do { print(try f()) } catch { print("threw", error) } }
quiet(try [].fold(0) { _, _ in throw Bad() })
quiet(try [1].fold(0) { _, _ in throw Bad() })
quiet(try [].fold { _, _ in throw Bad() })
print([].isEmpty, [].count, [:].isEmpty)
var left = IteratorSequence([1, 2, 3].makeIterator())
print(left.next()!, Array(left))
extension LazySequenceProtocol where Self: Collection, Elements: Collection, Element: Equatable {
    func split(separator: Element, maxSplits: Int = .max, omittingEmptySubsequences: Bool = true) -> String { "lazily" }
}
print("a.b".lazy.split(separator: "."), "a.b".split(separator: "."))

struct Sep<Base: Sequence> { let base: Base; let separator: Base.Element }
extension Sep: Sequence {
    struct Iterator: IteratorProtocol {
        var it: Base.Iterator
        mutating func next() -> Base.Element? { it.next() }
    }
    func makeIterator() -> Sep<Base>.Iterator { Iterator(it: base.makeIterator()) }
}
extension Sep: Collection where Base: Collection {
    struct Index: Comparable {
        let at: Base.Index
        static func < (a: Index, b: Index) -> Bool { a.at < b.at }
    }
    var startIndex: Index { Index(at: base.startIndex) }
    var endIndex: Index { Index(at: base.endIndex) }
    func index(after i: Index) -> Index { Index(at: base.index(after: i.at)) }
    subscript(position: Index) -> Element { base[position.at] }
}
extension Collection { func lastOne() -> Element { var i = startIndex; var o = i; while i != endIndex { o = i; i = index(after: i) }; return self[o] } }
print(Sep(base: [1, 2], separator: 3).lastOne())
print(Sep(base: ["a", "b"].lazy.map { $0 + "!" }, separator: "").lastOne())
