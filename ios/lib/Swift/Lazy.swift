// What is worked out when it is asked for: `lazy` and what it gives.

protocol LazySequenceProtocol: Sequence {
    associatedtype Elements: Sequence = Self where Elements.Element == Element
    var elements: Elements { get }
}
extension LazySequenceProtocol where Elements == Self {
    var elements: Self { return self }
}
extension LazySequenceProtocol where Elements: LazySequenceProtocol {
    var lazy: Elements { return elements }
}
extension LazySequenceProtocol {
    var lazy: LazySequence<Elements> { return LazySequence(_base: elements) }
    func map<U>(_ transform: @escaping (Element) -> U) -> LazyMapSequence<Elements, U> { return LazyMapSequence(_base: elements, _transform: transform) }
    func filter(_ isIncluded: @escaping (Element) -> Bool) -> LazyFilterSequence<Elements> { return LazyFilterSequence(_base: elements, _predicate: isIncluded) }
    func compactMap<U>(_ transform: @escaping (Elements.Element) -> U?) -> LazyMapSequence<LazyFilterSequence<LazyMapSequence<Elements, U?>>, U> {
        return LazyMapSequence(_base: LazyFilterSequence(_base: LazyMapSequence(_base: elements, _transform: transform), _predicate: { $0 != nil }), _transform: { $0! })
    }
    func flatMap<S: Sequence>(_ transform: @escaping (Elements.Element) -> S) -> LazySequence<FlattenSequence<LazyMapSequence<Elements, S>>> {
        return LazySequence(_base: FlattenSequence(_base: LazyMapSequence(_base: elements, _transform: transform)))
    }
    func prefix(while predicate: @escaping (Elements.Element) -> Bool) -> LazyPrefixWhileSequence<Elements> { return LazyPrefixWhileSequence(_base: elements, _predicate: predicate) }
    func drop(while predicate: @escaping (Elements.Element) -> Bool) -> LazyDropWhileSequence<Elements> { return LazyDropWhileSequence(_base: elements, _predicate: predicate) }
}
extension LazySequenceProtocol where Element: Sequence {
    func joined() -> LazySequence<FlattenSequence<Elements>> { return LazySequence(_base: FlattenSequence(_base: elements)) }
}

protocol LazyCollectionProtocol: Collection, LazySequenceProtocol where Elements: Collection {}
extension LazyCollectionProtocol where Elements: LazyCollectionProtocol {
    var lazy: Elements { return elements }
}
extension LazyCollectionProtocol {
    var lazy: LazyCollection<Elements> { return LazySequence(_base: elements) }
    func map<U>(_ transform: @escaping (Element) -> U) -> LazyMapCollection<Elements, U> { return LazyMapSequence(_base: elements, _transform: transform) }
    func filter(_ isIncluded: @escaping (Element) -> Bool) -> LazyFilterCollection<Elements> { return LazyFilterSequence(_base: elements, _predicate: isIncluded) }
    func compactMap<U>(_ transform: @escaping (Elements.Element) -> U?) -> LazyMapCollection<LazyFilterCollection<LazyMapCollection<Elements, U?>>, U> {
        return LazyMapSequence(_base: LazyFilterSequence(_base: LazyMapSequence(_base: elements, _transform: transform), _predicate: { $0 != nil }), _transform: { $0! })
    }
    func flatMap<S: Sequence>(_ transform: @escaping (Elements.Element) -> S) -> LazyCollection<FlattenCollection<LazyMapCollection<Elements, S>>> {
        return LazySequence(_base: FlattenSequence(_base: LazyMapSequence(_base: elements, _transform: transform)))
    }
    func prefix(while predicate: @escaping (Element) -> Bool) -> LazyPrefixWhileCollection<Elements> { return LazyPrefixWhileSequence(_base: elements, _predicate: predicate) }
    func drop(while predicate: @escaping (Element) -> Bool) -> LazyDropWhileCollection<Elements> { return LazyDropWhileSequence(_base: elements, _predicate: predicate) }
}
extension LazyCollectionProtocol where Element: Collection {
    func joined() -> LazyCollection<FlattenCollection<Elements>> { return LazySequence(_base: FlattenSequence(_base: elements)) }
}
extension LazyCollectionProtocol where Self: BidirectionalCollection, Elements: BidirectionalCollection {
    func reversed() -> LazyCollection<ReversedCollection<Elements>> { return LazySequence(_base: ReversedCollection(_base: elements)) }
}
extension Slice: LazySequenceProtocol where Base: LazySequenceProtocol {}
extension Slice: LazyCollectionProtocol where Base: LazyCollectionProtocol {}
extension ReversedCollection: LazySequenceProtocol where Base: LazySequenceProtocol {}
extension ReversedCollection: LazyCollectionProtocol where Base: LazyCollectionProtocol {}

// ---- what anything is that is lazy ----

struct LazySequence<Base: Sequence>: LazySequenceProtocol {
    typealias Element = Base.Element
    typealias Elements = Base
    typealias Iterator = Base.Iterator
    let _base: Base
    var elements: Base { return _base }
    func makeIterator() -> Base.Iterator { return _base.makeIterator() }
    var underestimatedCount: Int { return _base.underestimatedCount }
    func _customContainsEquatableElement(_ element: Base.Element) -> Bool? { return _base._customContainsEquatableElement(element) }
}
typealias LazyCollection<T: Collection> = LazySequence<T>
extension LazySequence: Collection where Base: Collection {
    typealias Index = Base.Index
    typealias Indices = Base.Indices
    var startIndex: Base.Index { return _base.startIndex }
    var endIndex: Base.Index { return _base.endIndex }
    var indices: Base.Indices { return _base.indices }
    var isEmpty: Bool { return _base.isEmpty }
    var count: Int { return _base.count }
    func index(after i: Base.Index) -> Base.Index { return _base.index(after: i) }
    func index(_ i: Base.Index, offsetBy n: Int) -> Base.Index { return _base.index(i, offsetBy: n) }
    func index(_ i: Base.Index, offsetBy n: Int, limitedBy limit: Base.Index) -> Base.Index? { return _base.index(i, offsetBy: n, limitedBy: limit) }
    func distance(from a: Base.Index, to b: Base.Index) -> Int { return _base.distance(from: a, to: b) }
    subscript(position: Base.Index) -> Base.Element { return _base[position] }
    func _customIndexOfEquatableElement(_ element: Base.Element) -> Base.Index?? { return _base._customIndexOfEquatableElement(element) }
    func _customLastIndexOfEquatableElement(_ element: Base.Element) -> Base.Index?? { return _base._customLastIndexOfEquatableElement(element) }
}
extension LazySequence: LazyCollectionProtocol where Base: Collection {}
extension LazySequence: BidirectionalCollection where Base: BidirectionalCollection {
    func index(before i: Base.Index) -> Base.Index { return _base.index(before: i) }
}
extension LazySequence: RandomAccessCollection where Base: RandomAccessCollection {}

// ---- map ----

struct LazyMapSequence<Base: Sequence, Element>: LazySequenceProtocol {
    typealias Elements = LazyMapSequence
    let _base: Base
    let _transform: (Base.Element) -> Element
    struct Iterator: IteratorProtocol {
        var _base: Base.Iterator
        let _transform: (Base.Element) -> Element
        mutating func next() -> Element? {
            guard let one = _base.next() else { return nil }
            return _transform(one)
        }
    }
    func makeIterator() -> Iterator { return Iterator(_base: _base.makeIterator(), _transform: _transform) }
    var underestimatedCount: Int { return _base.underestimatedCount }
}
typealias LazyMapCollection<T: Collection, U> = LazyMapSequence<T, U>
extension LazyMapSequence: Collection where Base: Collection {
    typealias Index = Base.Index
    typealias Indices = Base.Indices
    typealias SubSequence = LazyMapSequence<Base.SubSequence, Element>
    var startIndex: Base.Index { return _base.startIndex }
    var endIndex: Base.Index { return _base.endIndex }
    var indices: Base.Indices { return _base.indices }
    var isEmpty: Bool { return _base.isEmpty }
    var count: Int { return _base.count }
    func index(after i: Base.Index) -> Base.Index { return _base.index(after: i) }
    func index(_ i: Base.Index, offsetBy n: Int) -> Base.Index { return _base.index(i, offsetBy: n) }
    func index(_ i: Base.Index, offsetBy n: Int, limitedBy limit: Base.Index) -> Base.Index? { return _base.index(i, offsetBy: n, limitedBy: limit) }
    func distance(from a: Base.Index, to b: Base.Index) -> Int { return _base.distance(from: a, to: b) }
    subscript(position: Base.Index) -> Element { return _transform(_base[position]) }
    subscript(bounds: Range<Base.Index>) -> LazyMapSequence<Base.SubSequence, Element> { return LazyMapSequence<Base.SubSequence, Element>(_base: _base[bounds], _transform: _transform) }
}
extension LazyMapSequence: LazyCollectionProtocol where Base: Collection {}
extension LazyMapSequence: BidirectionalCollection where Base: BidirectionalCollection {
    func index(before i: Base.Index) -> Base.Index { return _base.index(before: i) }
}
extension LazyMapSequence: RandomAccessCollection where Base: RandomAccessCollection {}
extension LazyMapSequence {
    func map<U>(_ transform: @escaping (Element) -> U) -> LazyMapSequence<Base, U> {
        let first = _transform
        return LazyMapSequence<Base, U>(_base: _base, _transform: { transform(first($0)) })
    }
}

// ---- filter ----

struct LazyFilterSequence<Base: Sequence>: LazySequenceProtocol {
    typealias Element = Base.Element
    let _base: Base
    let _predicate: (Base.Element) -> Bool
    struct Iterator: IteratorProtocol {
        typealias Element = Base.Element
        var _base: Base.Iterator
        let _predicate: (Base.Element) -> Bool
        mutating func next() -> Base.Element? {
            while let one = _base.next() {
                if _predicate(one) { return one }
            }
            return nil
        }
    }
    func makeIterator() -> Iterator { return Iterator(_base: _base.makeIterator(), _predicate: _predicate) }
    func _customContainsEquatableElement(_ element: Base.Element) -> Bool? {
        // What it leaves out isn't there
        return _predicate(element) ? _base._customContainsEquatableElement(element) : false
    }
}
typealias LazyFilterCollection<T: Collection> = LazyFilterSequence<T>
extension LazyFilterSequence: Collection where Base: Collection {
    typealias Index = Base.Index
    typealias SubSequence = LazyFilterSequence<Base.SubSequence>
    var underestimatedCount: Int { return 0 }
    var startIndex: Base.Index {
        var at = _base.startIndex
        while at != _base.endIndex && !_predicate(_base[at]) { _base.formIndex(after: &at) }
        return at
    }
    var endIndex: Base.Index { return _base.endIndex }
    func index(after i: Base.Index) -> Base.Index {
        precondition(i != _base.endIndex, "Can't advance past endIndex")
        var at = _base.index(after: i)
        while at != _base.endIndex && !_predicate(_base[at]) { _base.formIndex(after: &at) }
        return at
    }
    subscript(position: Base.Index) -> Base.Element { return _base[position] }
    subscript(bounds: Range<Base.Index>) -> LazyFilterSequence<Base.SubSequence> { return LazyFilterSequence<Base.SubSequence>(_base: _base[bounds], _predicate: _predicate) }
}
extension LazyFilterSequence: LazyCollectionProtocol where Base: Collection {}
extension LazyFilterSequence: BidirectionalCollection where Base: BidirectionalCollection {
    func index(before i: Base.Index) -> Base.Index {
        var at = i
        repeat {
            precondition(at != _base.startIndex, "Can't retreat before startIndex")
            _base.formIndex(before: &at)
        } while !_predicate(_base[at])
        return at
    }
}
extension LazyFilterSequence {
    func filter(_ isIncluded: @escaping (Base.Element) -> Bool) -> LazyFilterSequence<Base> {
        let first = _predicate
        return LazyFilterSequence(_base: _base, _predicate: { first($0) && isIncluded($0) })
    }
}

// ---- prefix(while:) and drop(while:) ----

struct LazyPrefixWhileSequence<Base: Sequence>: LazySequenceProtocol {
    typealias Element = Base.Element
    let _base: Base
    let _predicate: (Base.Element) -> Bool
    struct Iterator: IteratorProtocol {
        typealias Element = Base.Element
        var _base: Base.Iterator
        let _predicate: (Base.Element) -> Bool
        var _done: Bool
        mutating func next() -> Base.Element? {
            if _done { return nil }
            if let one = _base.next(), _predicate(one) { return one }
            _done = true
            return nil
        }
    }
    func makeIterator() -> Iterator { return Iterator(_base: _base.makeIterator(), _predicate: _predicate, _done: false) }
}
typealias LazyPrefixWhileCollection<T: Collection> = LazyPrefixWhileSequence<T>
extension LazyPrefixWhileSequence: Collection where Base: Collection {
    typealias SubSequence = Slice<LazyPrefixWhileSequence<Base>>
    struct Index: Comparable {
        // Nothing for the end, which can only be known by looking
        let _at: Base.Index?
        static func == (a: Index, b: Index) -> Bool { return a._at == b._at }
        static func < (a: Index, b: Index) -> Bool {
            guard let x = a._at else { return false }
            guard let y = b._at else { return true }
            return x < y
        }
    }
    func _settle(_ at: Base.Index) -> Index { return Index(_at: at != _base.endIndex && _predicate(_base[at]) ? at : nil) }
    var startIndex: Index { return _settle(_base.startIndex) }
    var endIndex: Index { return Index(_at: nil) }
    func index(after i: Index) -> Index {
        guard let at = i._at else { fatalError("Can't advance past endIndex") }
        return _settle(_base.index(after: at))
    }
    subscript(position: Index) -> Base.Element {
        guard let at = position._at else { fatalError("Can't get element at endIndex") }
        return _base[at]
    }
}
extension LazyPrefixWhileSequence.Index: Hashable where Base.Index: Hashable {
    func hash(into hasher: inout Hasher) { hasher.combine(_at) }
}
extension LazyPrefixWhileSequence: LazyCollectionProtocol where Base: Collection {}
extension LazyPrefixWhileSequence: BidirectionalCollection where Base: BidirectionalCollection {
    func index(before i: Index) -> Index {
        if let at = i._at {
            precondition(at != _base.startIndex, "Can't move before startIndex")
            return Index(_at: _base.index(before: at))
        }
        var last: Base.Index? = nil
        var at = _base.startIndex
        while at != _base.endIndex && _predicate(_base[at]) {
            last = at
            _base.formIndex(after: &at)
        }
        precondition(last != nil, "Can't move before startIndex")
        return Index(_at: last)
    }
}

struct LazyDropWhileSequence<Base: Sequence>: LazySequenceProtocol {
    typealias Element = Base.Element
    let _base: Base
    let _predicate: (Base.Element) -> Bool
    struct Iterator: IteratorProtocol {
        typealias Element = Base.Element
        var _base: Base.Iterator
        let _predicate: (Base.Element) -> Bool
        var _begun: Bool
        mutating func next() -> Base.Element? {
            if _begun { return _base.next() }
            while let one = _base.next() {
                if !_predicate(one) {
                    _begun = true
                    return one
                }
            }
            return nil
        }
    }
    func makeIterator() -> Iterator { return Iterator(_base: _base.makeIterator(), _predicate: _predicate, _begun: false) }
}
typealias LazyDropWhileCollection<T: Collection> = LazyDropWhileSequence<T>
extension LazyDropWhileSequence: Collection where Base: Collection {
    typealias SubSequence = Slice<LazyDropWhileSequence<Base>>
    typealias Index = Base.Index
    var startIndex: Base.Index {
        var at = _base.startIndex
        while at != _base.endIndex && _predicate(_base[at]) { _base.formIndex(after: &at) }
        return at
    }
    var endIndex: Base.Index { return _base.endIndex }
    func index(after i: Base.Index) -> Base.Index {
        precondition(i < _base.endIndex, "Can't advance past endIndex")
        return _base.index(after: i)
    }
    subscript(position: Base.Index) -> Base.Element { return _base[position] }
}
extension LazyDropWhileSequence: LazyCollectionProtocol where Base: Collection {}
extension LazyDropWhileSequence: BidirectionalCollection where Base: BidirectionalCollection {
    func index(before i: Base.Index) -> Base.Index {
        precondition(i > startIndex, "Can't move before startIndex")
        return _base.index(before: i)
    }
}
