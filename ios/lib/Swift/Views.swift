// Written by views.py

extension String {
    @frozen struct UTF8View: BidirectionalCollection, CustomStringConvertible {
        typealias Element = UInt8
        typealias Index = String.Index
        typealias SubSequence = Substring.UTF8View
        typealias Indices = DefaultIndices<String.UTF8View>
        let _base: String
        let _from: Int
        let _to: Int
        struct Iterator: IteratorProtocol {
            typealias Element = UInt8
            let _base: String
            var _at: Int
            let _to: Int
            @inline(__always) mutating func next() -> UInt8? {
                if _at >= _to { return nil }
                let one = _base._byte(_at)
                _at = _at + 1
                return one
            }
        }
        @inline(__always) func makeIterator() -> Iterator { return Iterator(_base: _base, _at: _from, _to: _to) }
        var _whole: String { return _strSlice(_base, _from, _to) }
        var startIndex: String.Index { return String.Index(_scalar: _from) }
        var endIndex: String.Index { return String.Index(_scalar: _to) }
        @inline(__always) var count: Int { return _to - _from }
        @inline(__always) var isEmpty: Bool { return _to == _from }
        @inline(__always) func index(after i: String.Index) -> String.Index { return String.Index(_at: i._at + 1) }
        @inline(__always) func index(before i: String.Index) -> String.Index { return String.Index(_at: i._at - 1) }
        @inline(__always) func index(_ i: String.Index, offsetBy n: Int) -> String.Index { return String.Index(_at: i._at + n) }
        func index(_ i: String.Index, offsetBy n: Int, limitedBy limit: String.Index) -> String.Index? {
            let left = limit._at - i._at
            if n > 0 ? left >= 0 && left < n : left <= 0 && n < left { return nil }
            return String.Index(_at: i._at + n)
        }
        @inline(__always) func distance(from a: String.Index, to b: String.Index) -> Int { return b._at - a._at }
        func _index(roundingDown i: String.Index) -> String.Index { return String.Index(_at: i._at) }
        func _index(roundingUp i: String.Index) -> String.Index { return String.Index(_at: i._at + (i._raw & 3 != 0 ? 1 : 0)) }
        @inline(__always) subscript(i: String.Index) -> UInt8 {
            precondition(i._at >= _from && i._at < _to, "String index is out of bounds")
            return _base._byte(i._at)
        }
        subscript(bounds: Range<String.Index>) -> Substring.UTF8View { return Substring.UTF8View(_base: _base, _from: bounds.lowerBound._at, _to: bounds.upperBound._at) }
        var description: String { return _whole }
        func _withBytes<R>(_ body: (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R {
            let n = count, place = _strPlace(_base)
            if place != 0 {
                defer { _keep(_base) }
                return try body(UnsafeBufferPointer(start: UnsafePointer(_address: place + _from), count: n))
            }
            let at = _alloc(n + 1)
            defer { _free(at) }
            _strCopy(_base, _from, _to, at)
            return try body(UnsafeBufferPointer(start: UnsafePointer(_address: at), count: n))
        }
        func withContiguousStorageIfAvailable<R>(_ body: (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R? { return try _withBytes(body) }
    }
    @frozen struct UTF16View: BidirectionalCollection, CustomStringConvertible {
        typealias Element = UInt16
        typealias Index = String.Index
        typealias SubSequence = Substring.UTF16View
        typealias Indices = DefaultIndices<String.UTF16View>
        let _base: String
        // Four to a byte, as an index has it: either may be between the halves of a pair.
        let _low: Int
        let _high: Int
        init(_base: String, _low: Int, _high: Int) { self._base = _base; self._low = _low; self._high = _high }
        init(_base: String, _from: Int, _to: Int) { self.init(_base: _base, _low: _from &<< 2, _high: _to &<< 2) }
        var _from: Int { return _low &>> 2 }
        var _to: Int { return _high &>> 2 }
        struct Iterator: IteratorProtocol {
            typealias Element = UInt16
            let _base: String
            var _at: Int
            let _high: Int
            var _second: UInt16
            mutating func next() -> UInt16? {
                if _second != 0 {
                    let one = _second
                    _second = 0
                    return one
                }
                if _at &<< 2 >= _high { return nil }
                let byte = _base._byte(_at)
                if byte < 0x80 { _at = _at + 1; return UInt16(byte) }
                let scalar = _scalarAt(_base, _at)
                let half = _at &<< 2 | 1
                _at = _at + _bytesOf(scalar)
                if scalar < 0x10000 { return UInt16(truncatingIfNeeded: scalar) }
                if half < _high { _second = _half(scalar, 1) }
                return _half(scalar, 0)
            }
        }
        func makeIterator() -> Iterator {
            if _low & 3 == 0 || _low >= _high { return Iterator(_base: _base, _at: _from, _high: _high, _second: 0) }
            let scalar = _scalarAt(_base, _from)
            return Iterator(_base: _base, _at: _from + 4, _high: _high, _second: _half(scalar, 1))
        }
        var _whole: String { return _strSlice(_base, _from, _to) }
        var startIndex: String.Index { return String.Index(_raw: _low, _scalar: _low & 3 == 0) }
        var endIndex: String.Index { return String.Index(_raw: _high, _scalar: _high & 3 == 0) }
        var count: Int { return distance(from: startIndex, to: endIndex) }
        var isEmpty: Bool { return _low == _high }
        func index(after i: String.Index) -> String.Index { return String.Index(_raw: _strUTF16At(_base, i._raw, 1)) }
        func index(before i: String.Index) -> String.Index { return String.Index(_raw: _strUTF16At(_base, i._raw, -1)) }
        func index(_ i: String.Index, offsetBy n: Int) -> String.Index { return String.Index(_raw: _strUTF16At(_base, i._raw, n)) }
        func index(_ i: String.Index, offsetBy n: Int, limitedBy limit: String.Index) -> String.Index? {
            let left = distance(from: i, to: limit)
            if n > 0 ? left >= 0 && left < n : left <= 0 && n < left { return nil }
            return index(i, offsetBy: n)
        }
        func distance(from a: String.Index, to b: String.Index) -> Int {
            let between = a._at <= b._at ? _strUTF16Count(_base, a._at, b._at) : 0 - _strUTF16Count(_base, b._at, a._at)
            return between + (b._raw & 3 != 0 ? 1 : 0) - (a._raw & 3 != 0 ? 1 : 0)
        }
        func _index(roundingDown i: String.Index) -> String.Index { return i._raw & 3 != 0 ? i : _scalarBefore(_base, i, _from, _to) }
        func _index(roundingUp i: String.Index) -> String.Index { return i._raw & 3 != 0 ? i : _scalarAfter(_base, i, _from, _to) }
        subscript(i: String.Index) -> UInt16 {
            precondition(i._raw >= _low && i._raw < _high, "String index is out of bounds")
            let scalar = _scalarAt(_base, i._at)
            return scalar < 0x10000 ? UInt16(truncatingIfNeeded: scalar) : _half(scalar, i._raw & 3)
        }
        subscript(bounds: Range<String.Index>) -> Substring.UTF16View { return Substring.UTF16View(_base: _base, _low: bounds.lowerBound._raw, _high: bounds.upperBound._raw) }
        var description: String { return _whole }
    }
    @frozen struct UnicodeScalarView: BidirectionalCollection, RangeReplaceableCollection, CustomStringConvertible {
        typealias Element = Unicode.Scalar
        typealias Index = String.Index
        typealias SubSequence = Substring.UnicodeScalarView
        typealias Indices = DefaultIndices<String.UnicodeScalarView>
        var _base: String
        let _from: Int
        var _to: Int
        init(_base: String, _from: Int, _to: Int) { self._base = _base; self._from = _from; self._to = _to }
        init() { self.init(_base: "", _from: 0, _to: 0) }
        struct Iterator: IteratorProtocol {
            typealias Element = Unicode.Scalar
            let _base: String
            var _at: Int
            let _to: Int
            mutating func next() -> Unicode.Scalar? {
                if _at >= _to { return nil }
                let scalar = _scalarAt(_base, _at)
                _at = _at + _bytesOf(scalar)
                return Unicode.Scalar(_value: scalar)
            }
        }
        func makeIterator() -> Iterator { return Iterator(_base: _base, _at: _from, _to: _to) }
        var _whole: String { return _strSlice(_base, _from, _to) }
        var startIndex: String.Index { return String.Index(_scalar: _from) }
        var endIndex: String.Index { return String.Index(_scalar: _to) }
        var isEmpty: Bool { return _to == _from }
        var count: Int { return _strScalarCount(_base, _from, _to) }
        func distance(from a: String.Index, to b: String.Index) -> Int { return a <= b ? _strScalarCount(_base, a._at, b._at) : 0 - _strScalarCount(_base, b._at, a._at) }
        func index(after i: String.Index) -> String.Index { return String.Index(_scalar: i._at + _bytesOf(_scalarAt(_base, i._at))) }
        func index(before i: String.Index) -> String.Index {
            var at = i._at - 1
            while at > _from && _base._byte(at) & 0xC0 == 0x80 { at -= 1 }
            return String.Index(_scalar: at)
        }
        func _index(roundingDown i: String.Index) -> String.Index { return _scalarBefore(_base, i, _from, _to) }
        func _index(roundingUp i: String.Index) -> String.Index { return _scalarAfter(_base, i, _from, _to) }
        subscript(i: String.Index) -> Unicode.Scalar {
            precondition(i._at >= _from && i._at < _to, "String index is out of bounds")
            return Unicode.Scalar(_value: _scalarAt(_base, i._at))
        }
        subscript(bounds: Range<String.Index>) -> Substring.UnicodeScalarView { return Substring.UnicodeScalarView(_base: _base, _from: bounds.lowerBound._at, _to: bounds.upperBound._at) }
        mutating func append(_ one: Unicode.Scalar) {
            if _from != 0 || _to != _base._count { self = String.UnicodeScalarView(_base: _whole, _from: 0, _to: _to - _from) }
            _strAppendScalar(&_base, one.value)
            _to = _base._count
        }
        mutating func replaceSubrange<C: Collection>(_ subrange: Range<String.Index>, with newElements: C) where C.Element == Unicode.Scalar {
            var out = _strSlice(_base, _from, subrange.lowerBound._at)
            for one in newElements { _strAppendScalar(&out, one.value) }
            _strAppend(&out, _base, subrange.upperBound._at, _to)
            self = String.UnicodeScalarView(_base: out, _from: 0, _to: out._count)
        }
        var description: String { return _whole }
    }
}
extension Substring {
    @frozen struct UTF8View: BidirectionalCollection, CustomStringConvertible {
        typealias Element = UInt8
        typealias Index = String.Index
        typealias SubSequence = Substring.UTF8View
        typealias Indices = DefaultIndices<Substring.UTF8View>
        let _base: String
        let _from: Int
        let _to: Int
        struct Iterator: IteratorProtocol {
            typealias Element = UInt8
            let _base: String
            var _at: Int
            let _to: Int
            @inline(__always) mutating func next() -> UInt8? {
                if _at >= _to { return nil }
                let one = _base._byte(_at)
                _at = _at + 1
                return one
            }
        }
        @inline(__always) func makeIterator() -> Iterator { return Iterator(_base: _base, _at: _from, _to: _to) }
        var _whole: String { return _strSlice(_base, _from, _to) }
        var startIndex: String.Index { return String.Index(_scalar: _from) }
        var endIndex: String.Index { return String.Index(_scalar: _to) }
        @inline(__always) var count: Int { return _to - _from }
        @inline(__always) var isEmpty: Bool { return _to == _from }
        @inline(__always) func index(after i: String.Index) -> String.Index { return String.Index(_at: i._at + 1) }
        @inline(__always) func index(before i: String.Index) -> String.Index { return String.Index(_at: i._at - 1) }
        @inline(__always) func index(_ i: String.Index, offsetBy n: Int) -> String.Index { return String.Index(_at: i._at + n) }
        func index(_ i: String.Index, offsetBy n: Int, limitedBy limit: String.Index) -> String.Index? {
            let left = limit._at - i._at
            if n > 0 ? left >= 0 && left < n : left <= 0 && n < left { return nil }
            return String.Index(_at: i._at + n)
        }
        @inline(__always) func distance(from a: String.Index, to b: String.Index) -> Int { return b._at - a._at }
        func _index(roundingDown i: String.Index) -> String.Index { return String.Index(_at: i._at) }
        func _index(roundingUp i: String.Index) -> String.Index { return String.Index(_at: i._at + (i._raw & 3 != 0 ? 1 : 0)) }
        @inline(__always) subscript(i: String.Index) -> UInt8 {
            precondition(i._at >= _from && i._at < _to, "String index is out of bounds")
            return _base._byte(i._at)
        }
        subscript(bounds: Range<String.Index>) -> Substring.UTF8View { return Substring.UTF8View(_base: _base, _from: bounds.lowerBound._at, _to: bounds.upperBound._at) }
        var description: String { return _whole }
        func _withBytes<R>(_ body: (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R {
            let n = count, place = _strPlace(_base)
            if place != 0 {
                defer { _keep(_base) }
                return try body(UnsafeBufferPointer(start: UnsafePointer(_address: place + _from), count: n))
            }
            let at = _alloc(n + 1)
            defer { _free(at) }
            _strCopy(_base, _from, _to, at)
            return try body(UnsafeBufferPointer(start: UnsafePointer(_address: at), count: n))
        }
        func withContiguousStorageIfAvailable<R>(_ body: (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R? { return try _withBytes(body) }
    }
    @frozen struct UTF16View: BidirectionalCollection, CustomStringConvertible {
        typealias Element = UInt16
        typealias Index = String.Index
        typealias SubSequence = Substring.UTF16View
        typealias Indices = DefaultIndices<Substring.UTF16View>
        let _base: String
        // Four to a byte, as an index has it: either may be between the halves of a pair.
        let _low: Int
        let _high: Int
        init(_base: String, _low: Int, _high: Int) { self._base = _base; self._low = _low; self._high = _high }
        init(_base: String, _from: Int, _to: Int) { self.init(_base: _base, _low: _from &<< 2, _high: _to &<< 2) }
        var _from: Int { return _low &>> 2 }
        var _to: Int { return _high &>> 2 }
        struct Iterator: IteratorProtocol {
            typealias Element = UInt16
            let _base: String
            var _at: Int
            let _high: Int
            var _second: UInt16
            mutating func next() -> UInt16? {
                if _second != 0 {
                    let one = _second
                    _second = 0
                    return one
                }
                if _at &<< 2 >= _high { return nil }
                let byte = _base._byte(_at)
                if byte < 0x80 { _at = _at + 1; return UInt16(byte) }
                let scalar = _scalarAt(_base, _at)
                let half = _at &<< 2 | 1
                _at = _at + _bytesOf(scalar)
                if scalar < 0x10000 { return UInt16(truncatingIfNeeded: scalar) }
                if half < _high { _second = _half(scalar, 1) }
                return _half(scalar, 0)
            }
        }
        func makeIterator() -> Iterator {
            if _low & 3 == 0 || _low >= _high { return Iterator(_base: _base, _at: _from, _high: _high, _second: 0) }
            let scalar = _scalarAt(_base, _from)
            return Iterator(_base: _base, _at: _from + 4, _high: _high, _second: _half(scalar, 1))
        }
        var _whole: String { return _strSlice(_base, _from, _to) }
        var startIndex: String.Index { return String.Index(_raw: _low, _scalar: _low & 3 == 0) }
        var endIndex: String.Index { return String.Index(_raw: _high, _scalar: _high & 3 == 0) }
        var count: Int { return distance(from: startIndex, to: endIndex) }
        var isEmpty: Bool { return _low == _high }
        func index(after i: String.Index) -> String.Index { return String.Index(_raw: _strUTF16At(_base, i._raw, 1)) }
        func index(before i: String.Index) -> String.Index { return String.Index(_raw: _strUTF16At(_base, i._raw, -1)) }
        func index(_ i: String.Index, offsetBy n: Int) -> String.Index { return String.Index(_raw: _strUTF16At(_base, i._raw, n)) }
        func index(_ i: String.Index, offsetBy n: Int, limitedBy limit: String.Index) -> String.Index? {
            let left = distance(from: i, to: limit)
            if n > 0 ? left >= 0 && left < n : left <= 0 && n < left { return nil }
            return index(i, offsetBy: n)
        }
        func distance(from a: String.Index, to b: String.Index) -> Int {
            let between = a._at <= b._at ? _strUTF16Count(_base, a._at, b._at) : 0 - _strUTF16Count(_base, b._at, a._at)
            return between + (b._raw & 3 != 0 ? 1 : 0) - (a._raw & 3 != 0 ? 1 : 0)
        }
        func _index(roundingDown i: String.Index) -> String.Index { return i._raw & 3 != 0 ? i : _scalarBefore(_base, i, _from, _to) }
        func _index(roundingUp i: String.Index) -> String.Index { return i._raw & 3 != 0 ? i : _scalarAfter(_base, i, _from, _to) }
        subscript(i: String.Index) -> UInt16 {
            precondition(i._raw >= _low && i._raw < _high, "String index is out of bounds")
            let scalar = _scalarAt(_base, i._at)
            return scalar < 0x10000 ? UInt16(truncatingIfNeeded: scalar) : _half(scalar, i._raw & 3)
        }
        subscript(bounds: Range<String.Index>) -> Substring.UTF16View { return Substring.UTF16View(_base: _base, _low: bounds.lowerBound._raw, _high: bounds.upperBound._raw) }
        var description: String { return _whole }
    }
    @frozen struct UnicodeScalarView: BidirectionalCollection, RangeReplaceableCollection, CustomStringConvertible {
        typealias Element = Unicode.Scalar
        typealias Index = String.Index
        typealias SubSequence = Substring.UnicodeScalarView
        typealias Indices = DefaultIndices<Substring.UnicodeScalarView>
        var _base: String
        let _from: Int
        var _to: Int
        init(_base: String, _from: Int, _to: Int) { self._base = _base; self._from = _from; self._to = _to }
        init() { self.init(_base: "", _from: 0, _to: 0) }
        struct Iterator: IteratorProtocol {
            typealias Element = Unicode.Scalar
            let _base: String
            var _at: Int
            let _to: Int
            mutating func next() -> Unicode.Scalar? {
                if _at >= _to { return nil }
                let scalar = _scalarAt(_base, _at)
                _at = _at + _bytesOf(scalar)
                return Unicode.Scalar(_value: scalar)
            }
        }
        func makeIterator() -> Iterator { return Iterator(_base: _base, _at: _from, _to: _to) }
        var _whole: String { return _strSlice(_base, _from, _to) }
        var startIndex: String.Index { return String.Index(_scalar: _from) }
        var endIndex: String.Index { return String.Index(_scalar: _to) }
        var isEmpty: Bool { return _to == _from }
        var count: Int { return _strScalarCount(_base, _from, _to) }
        func distance(from a: String.Index, to b: String.Index) -> Int { return a <= b ? _strScalarCount(_base, a._at, b._at) : 0 - _strScalarCount(_base, b._at, a._at) }
        func index(after i: String.Index) -> String.Index { return String.Index(_scalar: i._at + _bytesOf(_scalarAt(_base, i._at))) }
        func index(before i: String.Index) -> String.Index {
            var at = i._at - 1
            while at > _from && _base._byte(at) & 0xC0 == 0x80 { at -= 1 }
            return String.Index(_scalar: at)
        }
        func _index(roundingDown i: String.Index) -> String.Index { return _scalarBefore(_base, i, _from, _to) }
        func _index(roundingUp i: String.Index) -> String.Index { return _scalarAfter(_base, i, _from, _to) }
        subscript(i: String.Index) -> Unicode.Scalar {
            precondition(i._at >= _from && i._at < _to, "String index is out of bounds")
            return Unicode.Scalar(_value: _scalarAt(_base, i._at))
        }
        subscript(bounds: Range<String.Index>) -> Substring.UnicodeScalarView { return Substring.UnicodeScalarView(_base: _base, _from: bounds.lowerBound._at, _to: bounds.upperBound._at) }
        mutating func append(_ one: Unicode.Scalar) {
            if _from != 0 || _to != _base._count { self = Substring.UnicodeScalarView(_base: _whole, _from: 0, _to: _to - _from) }
            _strAppendScalar(&_base, one.value)
            _to = _base._count
        }
        mutating func replaceSubrange<C: Collection>(_ subrange: Range<String.Index>, with newElements: C) where C.Element == Unicode.Scalar {
            var out = _strSlice(_base, _from, subrange.lowerBound._at)
            for one in newElements { _strAppendScalar(&out, one.value) }
            _strAppend(&out, _base, subrange.upperBound._at, _to)
            self = Substring.UnicodeScalarView(_base: out, _from: 0, _to: out._count)
        }
        var description: String { return _whole }
    }
}
