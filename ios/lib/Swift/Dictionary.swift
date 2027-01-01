// One table for dictionaries and sets: open addressing with linear probing, each place found again by its hash.
// What an object has after its fields: a hash of 32 bits for each place (0 = no one there), the keys, the values.

final class _Table<Key: Hashable, Value> {
    var count: Int
    var room: Int
    var keys: Int
    var values: Int
    init() { count = 0; room = 0; keys = 0; values = 0 }
    deinit {
        if count == 0 { return }
        if _isPlain(Key.self) && _isPlain(Value.self) { return }
        var i = 0
        while i < room {
            if _hash(i) != 0 {
                _destroy(_key(i), Key.self)
                _destroy(_value(i), Value.self)
            }
            i = i + 1
        }
    }
    @inline(__always) func _hash(_ i: Int) -> UInt32 { return _load(_tail(self) + i * 4) }
    @inline(__always) func _setHash(_ i: Int, _ hash: UInt32) { _store(_tail(self) + i * 4, hash) }
    @inline(__always) func _key(_ i: Int) -> Int { return _tail(self) + keys + i * _stride(Key.self) }
    @inline(__always) func _value(_ i: Int) -> Int { return _tail(self) + values + i * _stride(Value.self) }
    static func make(_ room: Int) -> _Table<Key, Value> {
        let keys = (room * 4 + 15) & ~15
        let values = (keys + room * _stride(Key.self) + 15) & ~15
        let made = _object(_Table<Key, Value>.self, values + room * _stride(Value.self))
        _store(_address(&made.count), 0)
        _store(_address(&made.room), room)
        _store(_address(&made.keys), keys)
        _store(_address(&made.values), values)
        _fillBytes(_tail(made), 0, room * 4)
        return made
    }
    // For at most three quarters of the places to be taken
    static func _roomFor(_ n: Int) -> Int {
        var room = 4
        while room * 3 < n * 4 { room = room * 2 }
        return room
    }
    @inline(__always) static func _hashOf(_ key: Key) -> UInt32 {
        let hash = UInt32(truncatingIfNeeded: key._rawHashValue(seed: 0))
        return hash == 0 ? 1 : hash
    }
    // Where the key is, or -1
    func find(_ key: Key, _ hash: UInt32) -> Int {
        if count == 0 { return -1 }
        let mask = room - 1
        var i = Int(hash) & mask
        while true {
            let there = _hash(i)
            if there == 0 { return -1 }
            if there == hash {
                let one: Key = _load(_key(i))
                if one == key { return i }
            }
            i = (i + 1) & mask
        }
    }
    // The first free place for a hash
    func free(_ hash: UInt32) -> Int {
        let mask = room - 1
        var i = Int(hash) & mask
        while _hash(i) != 0 { i = (i + 1) & mask }
        return i
    }
    func copy(_ newRoom: Int) -> _Table<Key, Value> {
        let made = _Table<Key, Value>.make(newRoom)
        let same = newRoom == room
        var i = 0
        while i < room {
            let hash = _hash(i)
            if hash != 0 {
                let to = same ? i : made.free(hash)
                made._setHash(to, hash)
                _store(made._key(to), _load(_key(i)) as Key)
                _store(made._value(to), _load(_value(i)) as Value)
            }
            i = i + 1
        }
        made.count = count
        return made
    }
    // The same in more room, with nothing left here
    func grow(_ newRoom: Int) -> _Table<Key, Value> {
        let made = _Table<Key, Value>.make(newRoom)
        var i = 0
        while i < room {
            let hash = _hash(i)
            if hash != 0 {
                let to = made.free(hash)
                made._setHash(to, hash)
                _copyBytes(made._key(to), _key(i), _stride(Key.self))
                _copyBytes(made._value(to), _value(i), _stride(Value.self))
            }
            i = i + 1
        }
        made.count = count
        count = 0
        return made
    }
    func put(_ key: Key, _ value: Value, _ hash: UInt32) -> Int {
        let i = free(hash)
        _setHash(i, hash)
        _store(_key(i), key)
        _store(_value(i), value)
        count = count + 1
        return i
    }
    // Closes the place of what has already been taken out: those after it that would no longer be found move back.
    func close(_ place: Int) {
        let mask = room - 1
        var hole = place
        var i = (hole + 1) & mask
        while true {
            let hash = _hash(i)
            if hash == 0 { break }
            let home = Int(hash) & mask
            if ((i - home) & mask) >= ((i - hole) & mask) {
                _setHash(hole, hash)
                _copyBytes(_key(hole), _key(i), _stride(Key.self))
                _copyBytes(_value(hole), _value(i), _stride(Value.self))
                hole = i
            }
            i = (i + 1) & mask
        }
        _setHash(hole, 0)
        count = count - 1
    }
    @inline(__always) func next(_ from: Int) -> Int {
        var i = from
        while i < room && _hash(i) == 0 { i = i + 1 }
        return i
    }
}

@frozen struct Dictionary<Key: Hashable, Value>: ExpressibleByDictionaryLiteral, Collection {
    typealias Element = (key: Key, value: Value)
    typealias SubSequence = Slice<[Key: Value]>
    typealias Indices = DefaultIndices<[Key: Value]>
    var _table: _Table<Key, Value>
    struct Index: Hashable, Comparable {
        let _at: Int
        static func < (a: Index, b: Index) -> Bool { return a._at < b._at }
    }
    struct Iterator: IteratorProtocol {
        typealias Element = (key: Key, value: Value)
        let _table: _Table<Key, Value>
        var _at: Int
        mutating func next() -> (key: Key, value: Value)? {
            let i = _table.next(_at)
            if i >= _table.room { return nil }
            _at = i + 1
            return (key: _load(_table._key(i)), value: _load(_table._value(i)))
        }
    }

    init() { _table = _emptyObject(_Table<Key, Value>.self) }
    init(_table: _Table<Key, Value>) { self._table = _table }
    init(minimumCapacity: Int) {
        self.init()
        reserveCapacity(minimumCapacity)
    }
    init(dictionaryLiteral elements: (Key, Value)...) {
        self.init(minimumCapacity: elements.count)
        for (key, value) in elements {
            let hash = _Table<Key, Value>._hashOf(key)
            if _table.find(key, hash) >= 0 { fatalError("Dictionary literal contains duplicate keys") }
            _ = _table.put(key, value, hash)
        }
    }
    init<S: Sequence>(uniqueKeysWithValues keysAndValues: S) where S.Element == (Key, Value) {
        self.init(minimumCapacity: keysAndValues.underestimatedCount)
        for (key, value) in keysAndValues {
            if updateValue(value, forKey: key) != nil { fatalError("Duplicate values for key: '\(key)'") }
        }
    }
    init<S: Sequence>(_ keysAndValues: S, uniquingKeysWith combine: (Value, Value) throws -> Value) rethrows where S.Element == (Key, Value) {
        self.init()
        for (key, value) in keysAndValues {
            if let old = self[key] { self[key] = try combine(old, value) } else { self[key] = value }
        }
    }
    init<S: Sequence>(grouping values: S, by keyForValue: (S.Element) throws -> Key) rethrows where Value == [S.Element] {
        self.init()
        for one in values { self[try keyForValue(one), default: []].append(one) }
    }

    @inline(__always) var count: Int { return _table.count }
    @inline(__always) var isEmpty: Bool { return _table.count == 0 }
    var capacity: Int { return _table.room * 3 / 4 }
    var startIndex: Index { return Index(_at: _table.next(0)) }
    var endIndex: Index { return Index(_at: _table.room) }
    func index(after i: Index) -> Index { return Index(_at: _table.next(i._at + 1)) }
    func makeIterator() -> Iterator { return Iterator(_table: _table, _at: 0) }
    subscript(position: Index) -> (key: Key, value: Value) {
        precondition(position._at < _table.room && _table._hash(position._at) != 0, "Attempting to access Dictionary elements using an invalid index")
        return (key: _load(_table._key(position._at)), value: _load(_table._value(position._at)))
    }
    func index(forKey key: Key) -> Index? {
        let i = _table.find(key, _Table<Key, Value>._hashOf(key))
        return i < 0 ? nil : Index(_at: i)
    }

    // Alone with its table, which has room for `n`
    mutating func _own(_ n: Int) {
        if _isUnique(&_table) {
            if n * 4 <= _table.room * 3 { return }
            _table = _table.grow(_Table<Key, Value>._roomFor(n))
        } else {
            _table = _table.copy(Swift.max(_table.room, _Table<Key, Value>._roomFor(n)))
        }
    }
    mutating func reserveCapacity(_ n: Int) {
        if n > 0 { _own(Swift.max(n, _table.count)) }
    }
    // What was there comes out, for it to be changed with no other copy of it; `_putBack` puts it there again.
    mutating func _takeOut(_ key: Key, _ hash: UInt32, _ place: inout Int) -> Value? {
        let i = _table.find(key, hash)
        place = i
        if i < 0 { return nil }
        if !_isUnique(&_table) { _own(_table.count) }
        return _take(_table._value(i)) as Value
    }
    mutating func _putBack(_ key: Key, _ hash: UInt32, _ place: Int, _ value: Value?) {
        switch value {
        case .some(let new):
            if place >= 0 { _store(_table._value(place), new) } else {
                _own(_table.count + 1)
                _ = _table.put(key, new, hash)
            }
        case .none:
            if place >= 0 {
                _destroy(_table._key(place), Key.self)
                _table.close(place)
            }
        }
    }
    subscript(key: Key) -> Value? {
        get {
            let i = _table.find(key, _Table<Key, Value>._hashOf(key))
            if i < 0 { return nil }
            return _load(_table._value(i)) as Value
        }
        set {
            if let value = newValue { _ = updateValue(value, forKey: key) } else { _ = removeValue(forKey: key) }
        }
        _modify {
            let hash = _Table<Key, Value>._hashOf(key)
            var place = -1
            var value = _takeOut(key, hash, &place)
            defer { _putBack(key, hash, place, value) }
            yield &value
        }
    }
    subscript(key: Key, default defaultValue: @autoclosure () -> Value) -> Value {
        get { return self[key] ?? defaultValue() }
        unsafeMutableAddress {
            let hash = _Table<Key, Value>._hashOf(key)
            var i = _table.find(key, hash)
            if i < 0 {
                let new = defaultValue()
                _own(_table.count + 1)
                i = _table.put(key, new, hash)
            } else if !_isUnique(&_table) {
                _own(_table.count)
                i = _table.find(key, hash)
            }
            return UnsafeMutablePointer(_address: _table._value(i))
        }
    }
    @discardableResult mutating func updateValue(_ value: Value, forKey key: Key) -> Value? {
        let hash = _Table<Key, Value>._hashOf(key)
        let i = _table.find(key, hash)
        if i < 0 {
            _own(_table.count + 1)
            _ = _table.put(key, value, hash)
            return nil
        }
        if !_isUnique(&_table) { _table = _table.copy(_table.room) }
        let old: Value = _take(_table._value(i))
        _store(_table._value(i), value)
        return old
    }
    @discardableResult mutating func removeValue(forKey key: Key) -> Value? {
        let i = _table.find(key, _Table<Key, Value>._hashOf(key))
        if i < 0 { return nil }
        return remove(at: Index(_at: i)).value
    }
    @discardableResult mutating func remove(at index: Index) -> (key: Key, value: Value) {
        if !_isUnique(&_table) { _table = _table.copy(_table.room) }
        let key: Key = _take(_table._key(index._at))
        let value: Value = _take(_table._value(index._at))
        _table.close(index._at)
        return (key: key, value: value)
    }
    mutating func removeAll(keepingCapacity keepCapacity: Bool = false) { self = [:] }
    mutating func popFirst() -> (key: Key, value: Value)? {
        if isEmpty { return nil }
        return remove(at: startIndex)
    }
    var keys: Keys { return Keys(_table: _table) }
    var values: Values {
        get { return Values(_table: _table) }
        set { _table = newValue._table }
    }
    struct Keys: Collection, Equatable {
        typealias Element = Key
        typealias Index = Dictionary<Key, Value>.Index
        typealias SubSequence = Slice<Dictionary<Key, Value>.Keys>
        typealias Indices = DefaultIndices<Dictionary<Key, Value>.Keys>
        let _table: _Table<Key, Value>
        struct Iterator: IteratorProtocol {
            typealias Element = Key
            let _table: _Table<Key, Value>
            var _at: Int
            mutating func next() -> Key? {
                let i = _table.next(_at)
                if i >= _table.room { return nil }
                _at = i + 1
                return _load(_table._key(i)) as Key
            }
        }
        func makeIterator() -> Iterator { return Iterator(_table: _table, _at: 0) }
        var count: Int { return _table.count }
        var isEmpty: Bool { return _table.count == 0 }
        var startIndex: Index { return Index(_at: _table.next(0)) }
        var endIndex: Index { return Index(_at: _table.room) }
        func index(after i: Index) -> Index { return Index(_at: _table.next(i._at + 1)) }
        subscript(position: Index) -> Key { return _load(_table._key(position._at)) }
        func _customContainsEquatableElement(_ element: Key) -> Bool? { return _table.find(element, _Table<Key, Value>._hashOf(element)) >= 0 }
        static func == (a: Keys, b: Keys) -> Bool {
            if a.count != b.count { return false }
            for one in a where !b.contains(one) { return false }
            return true
        }
    }
    struct Values: MutableCollection {
        typealias Element = Value
        typealias Index = Dictionary<Key, Value>.Index
        typealias SubSequence = Slice<Dictionary<Key, Value>.Values>
        typealias Indices = DefaultIndices<Dictionary<Key, Value>.Values>
        var _table: _Table<Key, Value>
        struct Iterator: IteratorProtocol {
            typealias Element = Value
            let _table: _Table<Key, Value>
            var _at: Int
            mutating func next() -> Value? {
                let i = _table.next(_at)
                if i >= _table.room { return nil }
                _at = i + 1
                return _load(_table._value(i)) as Value
            }
        }
        func makeIterator() -> Iterator { return Iterator(_table: _table, _at: 0) }
        var count: Int { return _table.count }
        var isEmpty: Bool { return _table.count == 0 }
        var startIndex: Index { return Index(_at: _table.next(0)) }
        var endIndex: Index { return Index(_at: _table.room) }
        func index(after i: Index) -> Index { return Index(_at: _table.next(i._at + 1)) }
        subscript(position: Index) -> Value {
            get { return _load(_table._value(position._at)) }
            set {
                if !_isUnique(&_table) { _table = _table.copy(_table.room) }
                _assign(_table._value(position._at), newValue)
            }
        }
    }

    func mapValues<T>(_ transform: (Value) throws -> T) rethrows -> [Key: T] {
        var out = [Key: T](minimumCapacity: count)
        for (key, value) in self { _ = out._table.put(key, try transform(value), _Table<Key, T>._hashOf(key)) }
        return out
    }
    func compactMapValues<T>(_ transform: (Value) throws -> T?) rethrows -> [Key: T] {
        var out = [Key: T]()
        for (key, value) in self {
            if let made = try transform(value) { out[key] = made }
        }
        return out
    }
    func filter(_ isIncluded: ((key: Key, value: Value)) throws -> Bool) rethrows -> [Key: Value] {
        var out = [Key: Value]()
        for one in self where try isIncluded(one) { out[one.key] = one.value }
        return out
    }
    mutating func merge<S: Sequence>(_ other: S, uniquingKeysWith combine: (Value, Value) throws -> Value) rethrows where S.Element == (Key, Value) {
        for (key, value) in other {
            if let old = self[key] { self[key] = try combine(old, value) } else { self[key] = value }
        }
    }
    mutating func merge(_ other: [Key: Value], uniquingKeysWith combine: (Value, Value) throws -> Value) rethrows {
        for (key, value) in other {
            if let old = self[key] { self[key] = try combine(old, value) } else { self[key] = value }
        }
    }
    func merging<S: Sequence>(_ other: S, uniquingKeysWith combine: (Value, Value) throws -> Value) rethrows -> [Key: Value] where S.Element == (Key, Value) {
        var out = self
        try out.merge(other, uniquingKeysWith: combine)
        return out
    }
    func merging(_ other: [Key: Value], uniquingKeysWith combine: (Value, Value) throws -> Value) rethrows -> [Key: Value] {
        var out = self
        try out.merge(other, uniquingKeysWith: combine)
        return out
    }
}
typealias DictionaryLiteral<Key, Value> = KeyValuePairs<Key, Value>
// What these were called before they were of the type itself
typealias DictionaryIndex<Key: Hashable, Value> = Dictionary<Key, Value>.Index
typealias DictionaryIterator<Key: Hashable, Value> = Dictionary<Key, Value>.Iterator
typealias SetIndex<Element: Hashable> = Set<Element>.Index
typealias SetIterator<Element: Hashable> = Set<Element>.Iterator

// The name from before a generic type could hold another; packages still say it.
typealias DictionaryIndex<Key: Hashable, Value> = Dictionary<Key, Value>.Index
extension Dictionary: Equatable where Value: Equatable {
    static func == (a: [Key: Value], b: [Key: Value]) -> Bool {
        if a.count != b.count { return false }
        if a._table === b._table { return true }
        for (key, value) in a {
            guard let other = b[key] else { return false }
            if !(value == other) { return false }
        }
        return true
    }
}
extension Dictionary: Hashable where Value: Hashable {
    func hash(into hasher: inout Hasher) {
        var all = 0
        for (key, value) in self {
            var one = Hasher()
            one.combine(key)
            one.combine(value)
            all = all ^ one.finalize()
        }
        hasher.combine(all)
    }
}
func _textOfPairs<S: Sequence, Key, Value>(_ all: S) -> String where S.Element == (key: Key, value: Value) {
    var out = "["
    var begun = false
    for (key, value) in all {
        if begun { out.append(", ") }
        begun = true
        _debugPrintAny(key, &out)
        out.append(": ")
        _debugPrintAny(value, &out)
    }
    out.append(begun ? "]" : ":]")
    return out
}
extension Dictionary: CustomStringConvertible, CustomDebugStringConvertible {
    var description: String { return _textOfPairs(self) }
    var debugDescription: String { return description }
}
extension KeyValuePairs: CustomStringConvertible, CustomDebugStringConvertible {
    var description: String { return _textOfPairs(self) }
    var debugDescription: String { return description }
}
extension Dictionary.Keys: Hashable, CustomStringConvertible, CustomDebugStringConvertible {
    func hash(into hasher: inout Hasher) { Set(self).hash(into: &hasher) }
    var description: String { return Array(self).description }
    var debugDescription: String { return "Dictionary.Keys(" + description + ")" }
}
extension Dictionary.Values: CustomStringConvertible, CustomDebugStringConvertible {
    var description: String { return Array(self).description }
    var debugDescription: String { return "Dictionary.Values(" + description + ")" }
}
struct _DictionaryCodingKey: CodingKey {
    let stringValue: String
    let intValue: Int?
    init(stringValue: String) { self.stringValue = stringValue; intValue = Int(stringValue) }
    init(intValue: Int) { stringValue = "\(intValue)"; self.intValue = intValue }
}
protocol CodingKeyRepresentable {
    var codingKey: any CodingKey { get }
    init?<T: CodingKey>(codingKey: T)
}
extension String: CodingKeyRepresentable {
    var codingKey: any CodingKey { return _DictionaryCodingKey(stringValue: self) }
    init?<T: CodingKey>(codingKey: T) { self = codingKey.stringValue }
}
extension Int: CodingKeyRepresentable {
    var codingKey: any CodingKey { return _DictionaryCodingKey(intValue: self) }
    init?<T: CodingKey>(codingKey: T) {
        guard let number = codingKey.intValue else { return nil }
        self = number
    }
}
extension RawRepresentable where Self: CodingKeyRepresentable, RawValue: CodingKeyRepresentable {
    var codingKey: any CodingKey { return rawValue.codingKey }
    init?<T: CodingKey>(codingKey: T) {
        guard let raw = RawValue(codingKey: codingKey) else { return nil }
        self.init(rawValue: raw)
    }
}
extension Dictionary: Encodable where Key: Encodable, Value: Encodable {
    func encode(to encoder: any Encoder) throws {
        if Key.self == String.self {
            var c = encoder.container(keyedBy: _DictionaryCodingKey.self)
            for (key, value) in self { try c.encode(value, forKey: _DictionaryCodingKey(stringValue: key as! String)) }
        } else if Key.self == Int.self {
            var c = encoder.container(keyedBy: _DictionaryCodingKey.self)
            for (key, value) in self { try c.encode(value, forKey: _DictionaryCodingKey(intValue: key as! Int)) }
        } else if Key.self is any CodingKeyRepresentable.Type {
            var c = encoder.container(keyedBy: _DictionaryCodingKey.self)
            for (key, value) in self { try c.encode(value, forKey: _DictionaryCodingKey(stringValue: (key as! any CodingKeyRepresentable).codingKey.stringValue)) }
        } else {
            var c = encoder.unkeyedContainer()
            for (key, value) in self {
                try c.encode(key)
                try c.encode(value)
            }
        }
    }
}
extension Dictionary: Decodable where Key: Decodable, Value: Decodable {
    init(from decoder: any Decoder) throws {
        self.init()
        if Key.self == String.self {
            let c = try decoder.container(keyedBy: _DictionaryCodingKey.self)
            for key in c.allKeys { self[key.stringValue as! Key] = try c.decode(Value.self, forKey: key) }
        } else if Key.self == Int.self {
            let c = try decoder.container(keyedBy: _DictionaryCodingKey.self)
            for key in c.allKeys {
                guard let number = key.intValue else {
                    throw DecodingError.typeMismatch(Int.self, DecodingError.Context(codingPath: decoder.codingPath + [key], debugDescription: "Expected Int key but found String key instead."))
                }
                self[number as! Key] = try c.decode(Value.self, forKey: key)
            }
        } else if let type = Key.self as? any CodingKeyRepresentable.Type {
            let c = try decoder.container(keyedBy: _DictionaryCodingKey.self)
            for key in c.allKeys {
                guard let made = type.init(codingKey: key) else {
                    throw DecodingError.dataCorruptedError(forKey: key, in: c, debugDescription: "Could not convert key to type \(Key.self)")
                }
                self[made as! Key] = try c.decode(Value.self, forKey: key)
            }
        } else {
            var c = try decoder.unkeyedContainer()
            while !c.isAtEnd {
                let key = try c.decode(Key.self)
                if c.isAtEnd {
                    throw DecodingError.dataCorrupted(DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Unkeyed container reached end before value in key-value pair."))
                }
                self[key] = try c.decode(Value.self)
            }
        }
    }
}

struct KeyValuePairs<Key, Value>: ExpressibleByDictionaryLiteral, RandomAccessCollection {
    typealias Element = (key: Key, value: Value)
    typealias Index = Int
    typealias Indices = Range<Int>
    let _elements: [(Key, Value)]
    init(dictionaryLiteral elements: (Key, Value)...) { _elements = elements }
    var startIndex: Int { return 0 }
    var endIndex: Int { return _elements.count }
    subscript(position: Int) -> (key: Key, value: Value) { return (key: _elements[position].0, value: _elements[position].1) }
}

// ---- sets ----

protocol SetAlgebra<Element>: Equatable, ExpressibleByArrayLiteral {
    associatedtype Element
    init()
    func contains(_ member: Element) -> Bool
    func union(_ other: Self) -> Self
    func intersection(_ other: Self) -> Self
    func symmetricDifference(_ other: Self) -> Self
    @discardableResult mutating func insert(_ newMember: Element) -> (inserted: Bool, memberAfterInsert: Element)
    @discardableResult mutating func remove(_ member: Element) -> Element?
    @discardableResult mutating func update(with newMember: Element) -> Element?
    mutating func formUnion(_ other: Self)
    mutating func formIntersection(_ other: Self)
    mutating func formSymmetricDifference(_ other: Self)
    func subtracting(_ other: Self) -> Self
    mutating func subtract(_ other: Self)
    func isSubset(of other: Self) -> Bool
    func isDisjoint(with other: Self) -> Bool
    func isSuperset(of other: Self) -> Bool
    var isEmpty: Bool { get }
}
extension SetAlgebra {
    init<S: Sequence>(_ sequence: S) where S.Element == Element {
        self.init()
        for one in sequence { insert(one) }
    }
    mutating func subtract(_ other: Self) { formIntersection(symmetricDifference(other)) }
    func subtracting(_ other: Self) -> Self { return intersection(symmetricDifference(other)) }
    func isSubset(of other: Self) -> Bool { return intersection(other) == self }
    func isSuperset(of other: Self) -> Bool { return other.isSubset(of: self) }
    func isDisjoint(with other: Self) -> Bool { return intersection(other).isEmpty }
    func isStrictSubset(of other: Self) -> Bool { return isSubset(of: other) && self != other }
    func isStrictSuperset(of other: Self) -> Bool { return isSuperset(of: other) && self != other }
    var isEmpty: Bool { return self == Self() }
}
extension SetAlgebra where ArrayLiteralElement == Element {
    init(arrayLiteral elements: Element...) {
        self.init()
        for one in elements { insert(one) }
    }
}

protocol OptionSet: SetAlgebra, RawRepresentable {
    associatedtype Element = Self
    init(rawValue: RawValue)
}
extension OptionSet {
    func union(_ other: Self) -> Self { var out = self; out.formUnion(other); return out }
    func intersection(_ other: Self) -> Self { var out = self; out.formIntersection(other); return out }
    func symmetricDifference(_ other: Self) -> Self { var out = self; out.formSymmetricDifference(other); return out }
}
extension OptionSet where Element == Self {
    func contains(_ member: Self) -> Bool { return isSuperset(of: member) }
    @discardableResult mutating func insert(_ newMember: Self) -> (inserted: Bool, memberAfterInsert: Self) {
        let old = intersection(newMember)
        if old == newMember { return (inserted: false, memberAfterInsert: old) }
        formUnion(newMember)
        return (inserted: true, memberAfterInsert: newMember)
    }
    @discardableResult mutating func remove(_ member: Self) -> Self? {
        let there = intersection(member)
        if there.isEmpty { return nil }
        formSymmetricDifference(there)
        return there
    }
    @discardableResult mutating func update(with newMember: Self) -> Self? {
        let there = intersection(newMember)
        formUnion(newMember)
        return there.isEmpty ? nil : there
    }
}
extension OptionSet where RawValue: FixedWidthInteger {
    init() { self.init(rawValue: 0) }
    mutating func formUnion(_ other: Self) { self = Self(rawValue: rawValue | other.rawValue) }
    mutating func formIntersection(_ other: Self) { self = Self(rawValue: rawValue & other.rawValue) }
    mutating func formSymmetricDifference(_ other: Self) { self = Self(rawValue: rawValue ^ other.rawValue) }
}

@frozen struct Set<Element: Hashable>: Collection, SetAlgebra {
    typealias ArrayLiteralElement = Element
    typealias SubSequence = Slice<Set<Element>>
    typealias Indices = DefaultIndices<Set<Element>>
    var _table: _Table<Element, Void>
    struct Index: Hashable, Comparable {
        let _at: Int
        static func < (a: Index, b: Index) -> Bool { return a._at < b._at }
    }
    struct Iterator: IteratorProtocol {
        let _table: _Table<Element, Void>
        var _at: Int
        mutating func next() -> Element? {
            let i = _table.next(_at)
            if i >= _table.room { return nil }
            _at = i + 1
            return _load(_table._key(i)) as Element
        }
    }
    init() { _table = _emptyObject(_Table<Element, Void>.self) }
    init(minimumCapacity: Int) {
        self.init()
        reserveCapacity(minimumCapacity)
    }
    init(arrayLiteral elements: Element...) {
        self.init(minimumCapacity: elements.count)
        for one in elements { insert(one) }
    }
    init<S: Sequence>(_ sequence: S) where S.Element == Element {
        if let same = sequence as? Set<Element> { self = same; return }
        self.init(minimumCapacity: sequence.underestimatedCount)
        for one in sequence { insert(one) }
    }
    @inline(__always) var count: Int { return _table.count }
    @inline(__always) var isEmpty: Bool { return _table.count == 0 }
    var capacity: Int { return _table.room * 3 / 4 }
    var startIndex: Index { return Index(_at: _table.next(0)) }
    var endIndex: Index { return Index(_at: _table.room) }
    func index(after i: Index) -> Index { return Index(_at: _table.next(i._at + 1)) }
    func makeIterator() -> Iterator { return Iterator(_table: _table, _at: 0) }
    subscript(position: Index) -> Element { return _load(_table._key(position._at)) }
    mutating func _own(_ n: Int) {
        if _isUnique(&_table) {
            if n * 4 <= _table.room * 3 { return }
            _table = _table.grow(_Table<Element, Void>._roomFor(n))
        } else {
            _table = _table.copy(Swift.max(_table.room, _Table<Element, Void>._roomFor(n)))
        }
    }
    mutating func reserveCapacity(_ n: Int) {
        if n > 0 { _own(Swift.max(n, _table.count)) }
    }
    func contains(_ member: Element) -> Bool { return _table.find(member, _Table<Element, Void>._hashOf(member)) >= 0 }
    func _customContainsEquatableElement(_ element: Element) -> Bool? { return contains(element) }
    func firstIndex(of member: Element) -> Index? {
        let i = _table.find(member, _Table<Element, Void>._hashOf(member))
        return i < 0 ? nil : Index(_at: i)
    }
    @discardableResult mutating func insert(_ newMember: Element) -> (inserted: Bool, memberAfterInsert: Element) {
        let hash = _Table<Element, Void>._hashOf(newMember)
        let i = _table.find(newMember, hash)
        if i >= 0 { return (inserted: false, memberAfterInsert: _load(_table._key(i))) }
        _own(_table.count + 1)
        _ = _table.put(newMember, (), hash)
        return (inserted: true, memberAfterInsert: newMember)
    }
    @discardableResult mutating func update(with newMember: Element) -> Element? {
        let old = remove(newMember)
        insert(newMember)
        return old
    }
    @discardableResult mutating func remove(_ member: Element) -> Element? {
        let i = _table.find(member, _Table<Element, Void>._hashOf(member))
        if i < 0 { return nil }
        return remove(at: Index(_at: i))
    }
    @discardableResult mutating func remove(at position: Index) -> Element {
        if !_isUnique(&_table) { _table = _table.copy(_table.room) }
        let one: Element = _take(_table._key(position._at))
        _table.close(position._at)
        return one
    }
    @discardableResult mutating func removeFirst() -> Element {
        precondition(!isEmpty, "Can't removeFirst from an empty Set")
        return remove(at: startIndex)
    }
    mutating func popFirst() -> Element? {
        if isEmpty { return nil }
        return remove(at: startIndex)
    }
    mutating func removeAll(keepingCapacity keepCapacity: Bool = false) { self = [] }
    func union<S: Sequence>(_ other: S) -> Set<Element> where S.Element == Element {
        var out = self
        out.formUnion(other)
        return out
    }
    mutating func formUnion<S: Sequence>(_ other: S) where S.Element == Element {
        for one in other { insert(one) }
    }
    func subtracting<S: Sequence>(_ other: S) -> Set<Element> where S.Element == Element {
        var out = self
        out.subtract(other)
        return out
    }
    mutating func subtract<S: Sequence>(_ other: S) where S.Element == Element {
        if isEmpty { return }
        for one in other { remove(one) }
    }
    func intersection<S: Sequence>(_ other: S) -> Set<Element> where S.Element == Element {
        var out = Set<Element>()
        for one in other where contains(one) { out.insert(one) }
        return out
    }
    mutating func formIntersection<S: Sequence>(_ other: S) where S.Element == Element { self = intersection(other) }
    func symmetricDifference<S: Sequence>(_ other: S) -> Set<Element> where S.Element == Element {
        var out = self
        out.formSymmetricDifference(other)
        return out
    }
    mutating func formSymmetricDifference<S: Sequence>(_ other: S) where S.Element == Element {
        for one in Set(other) {
            if contains(one) { remove(one) } else { insert(one) }
        }
    }
    func isSubset(of other: Set<Element>) -> Bool {
        if count > other.count { return false }
        for one in self where !other.contains(one) { return false }
        return true
    }
    func isSubset<S: Sequence>(of other: S) -> Bool where S.Element == Element { return isSubset(of: Set(other)) }
    func isSuperset<S: Sequence>(of other: S) -> Bool where S.Element == Element {
        for one in other where !contains(one) { return false }
        return true
    }
    func isStrictSubset<S: Sequence>(of other: S) -> Bool where S.Element == Element {
        let all = Set(other)
        return all.count > count && isSubset(of: all)
    }
    func isStrictSuperset<S: Sequence>(of other: S) -> Bool where S.Element == Element { return Set(other).isStrictSubset(of: self) }
    func isDisjoint<S: Sequence>(with other: S) -> Bool where S.Element == Element {
        for one in other where contains(one) { return false }
        return true
    }
    func filter(_ isIncluded: (Element) throws -> Bool) rethrows -> Set<Element> {
        var out = Set<Element>()
        for one in self where try isIncluded(one) { out.insert(one) }
        return out
    }
}
extension Set: Equatable {
    static func == (a: Set<Element>, b: Set<Element>) -> Bool { return a.count == b.count && a.isSubset(of: b) }
}
extension Set: Hashable {
    func hash(into hasher: inout Hasher) {
        var all = 0
        for one in self { all = all ^ one._rawHashValue(seed: 0) }
        hasher.combine(all)
    }
}
extension Set: CustomStringConvertible, CustomDebugStringConvertible {
    var description: String { return Array(self).description }
    var debugDescription: String { return "Set(" + description + ")" }
}
extension Set: Encodable where Element: Encodable {
    func encode(to encoder: any Encoder) throws {
        var c = encoder.unkeyedContainer()
        for one in self { try c.encode(one) }
    }
}
extension Set: Decodable where Element: Decodable {
    init(from decoder: any Decoder) throws {
        self.init()
        var c = try decoder.unkeyedContainer()
        while !c.isAtEnd { insert(try c.decode(Element.self)) }
    }
}
