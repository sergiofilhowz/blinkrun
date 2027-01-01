// Two words. Up to 15 bytes of UTF-8 are in the value itself, and the top byte of the second word is 0x80 | how many;
// more are in a counted buffer whose address is the second word, and the first is how many | flags.
// What goes byte by byte is in the runtime; what a program sees is here.

@_native("rt.str_make") func _strMake(_ at: Int, _ count: Int) -> String
@_native("rt.str_repair") func _strRepair(_ at: Int, _ count: Int) -> String
// Puts a text of these bytes there if they are UTF-8.
@_native("rt.str_check") func _strCheck(_ out: inout String, _ at: Int, _ count: Int) -> Bool
@_native("rt.str_valid") func _strValid(_ at: Int, _ count: Int) -> Bool
@_native("rt.str_append") func _strAppend(_ to: inout String, _ from: String, _ low: Int, _ high: Int)
@_native("rt.str_append_scalar") func _strAppendScalar(_ to: inout String, _ scalar: UInt32)
@_native("rt.str_reserve") func _strReserve(_ to: inout String, _ count: Int)
@_native("rt.str_slice") func _strSlice(_ s: String, _ low: Int, _ high: Int) -> String
@_native("rt.str_equal") func _strEqual(_ a: String, _ alow: Int, _ ahigh: Int, _ b: String, _ blow: Int, _ bhigh: Int) -> Bool
@_native("rt.str_less") func _strLess(_ a: String, _ alow: Int, _ ahigh: Int, _ b: String, _ blow: Int, _ bhigh: Int) -> Bool
@_native("rt.str_hash") func _strHash(_ s: String, _ low: Int, _ high: Int) -> UInt64
@_native("rt.str_find") func _strFind(_ s: String, _ low: Int, _ high: Int, _ what: String) -> Int
// The end of the character that begins at `at`, and the start of the one that ends there
@_native("rt.str_next") func _strNext(_ s: String, _ at: Int, _ high: Int) -> Int
@_native("rt.str_previous") func _strPrevious(_ s: String, _ at: Int, _ low: Int) -> Int
@_native("rt.str_forward") func _strForward(_ s: String, _ at: Int, _ high: Int, _ n: Int) -> Int
@_native("rt.str_place") func _strPlace(_ s: String) -> Int
@_native("rt.str_scalar_count") func _strScalarCount(_ s: String, _ low: Int, _ high: Int) -> Int
@_native("rt.mem_find") func _memFind(_ at: Int, _ count: Int, _ what: Int, _ n: Int, _ how: Int) -> Int
@_native("str_of_byte") func _strOfByte(_ byte: UInt8) -> String
@_native("str_same") func _strSame(_ a: String, _ b: String) -> Int
@_native("rt.str_count") func _strCount(_ s: String, _ low: Int, _ high: Int) -> Int
func _strIsBetween(_ s: String, _ low: Int, _ high: Int, _ i: String.Index) -> Bool {
    let at = i._at
    if i._raw & 3 != 0 || at < low || at > high { return false }
    if at == low || at == high { return true }
    if s._byte(at) & 0xC0 == 0x80 { return false }
    var end = at + 1
    while end < high && s._byte(end) & 0xC0 == 0x80 { end += 1 }
    return _strPrevious(s, end, low) == at
}
@_native("rt.str_utf16_count") func _strUTF16Count(_ s: String, _ low: Int, _ high: Int) -> Int
// The raw index that is `n` units of UTF-16 after `at`, which is also a raw index
@_native("rt.str_utf16_at") func _strUTF16At(_ s: String, _ at: Int, _ n: Int) -> Int
@_native("rt.str_case") func _strCase(_ s: String, _ low: Int, _ high: Int, _ how: Int) -> String
@_native("rt.str_copy") func _strCopy(_ s: String, _ low: Int, _ high: Int, _ to: Int)
@_native("rt.str_normal") func _strNormal(_ s: String, _ low: Int, _ high: Int, _ form: Int) -> String
@_native("rt.scalar_info") func _scalarInfo(_ scalar: UInt32, _ what: Int) -> Int
@_native("rt.scalar_name") func _scalarName(_ scalar: UInt32) -> String

@frozen @_native("string") struct String {
    @_native("str_count") var _count: Int { get }
    @_native("str_ascii") var _isASCII: Bool { get }
    @_native("str_byte") func _byte(_ i: Int) -> UInt8
    @_native("zero_str") init()
    @_native("same") init(_ same: String)
}

extension String {
    // Four units of it to a byte of UTF-8, so that the second half of a pair of UTF-16 has a place of its own.
    @frozen struct Index: Comparable, Hashable, CustomDebugStringConvertible {
        let _raw: Int
        var debugDescription: String { return String(_at) + (_raw == 0 ? "[any]" : "[utf8]") + (_raw & 3 != 0 ? "+1" : "") }
        @inline(__always) init(_raw: Int) { self._raw = _raw }
        @inline(__always) init(_at: Int) { _raw = _at &<< 2 }
        init(utf16Offset offset: Int, in text: some StringProtocol) { _raw = _strUTF16At(text._base, text._from &<< 2, offset) }
        init(encodedOffset: Int) { _raw = encodedOffset &<< 2 }
        // Between two characters, or it is nil
        init?(_ from: String.Index, within text: String) {
            guard _strIsBetween(text, 0, text._count, from) else { return nil }
            self = from
        }
        init?<S: StringProtocol>(_ from: String.Index, within text: S) {
            guard _strIsBetween(text._base, text._from, text._to, from) else { return nil }
            self = from
        }
        init?(_ from: String.Index, within text: String.UTF16View) { self = from }
        init?(_ from: String.Index, within text: String.UTF8View) { self = from }
        init?(_ from: String.Index, within text: String.UnicodeScalarView) { if from._raw & 3 != 0 { return nil }; self = from }
        @inline(__always) var _at: Int { return _raw &>> 2 }
        @inline(__always) static func == (a: Index, b: Index) -> Bool { return a._raw == b._raw }
        @inline(__always) static func < (a: Index, b: Index) -> Bool { return a._raw < b._raw }
        func utf16Offset(in text: some StringProtocol) -> Int { return _strUTF16Count(text._base, text._from, _at) + (_raw & 3 != 0 ? 1 : 0) }
        func samePosition(in text: String) -> String.Index? { return String.Index(self, within: text) }
        func samePosition(in text: String.UTF16View) -> String.Index? { return self }
        func samePosition(in text: String.UTF8View) -> String.Index? { return self }
        func samePosition(in text: String.UnicodeScalarView) -> String.Index? { return _raw & 3 == 0 ? self : nil }
        var encodedOffset: Int { return _at }
    }
}

// Where a character ends and begins, which is known at once between two bytes of ASCII
@inline(__always) func _after(_ s: String, _ at: Int, _ high: Int) -> Int {
    if at + 1 < high && s._byte(at) < 0x80 {
        let b = s._byte(at + 1)
        if b < 0x80 && b != 10 { return at + 1 }
    }
    return _strNext(s, at, high)
}
@inline(__always) func _before(_ s: String, _ at: Int, _ low: Int) -> Int {
    if at > low + 1 && s._byte(at - 2) < 0x80 {
        let b = s._byte(at - 1)
        if b < 0x80 && b != 10 { return at - 1 }
    }
    return _strPrevious(s, at, low)
}
// `;`, `K` and a grave accent are the same characters as three signs with other bytes: whether a
// text has one of those that stand for something in `what`, which is ASCII
func _hasTwin(_ s: String, _ low: Int, _ high: Int, _ what: String) -> Bool {
    if s._isASCII { return false }
    for i in 0..<what._count {
        let b = what._byte(i)
        if b != 0x3B && b != 0x4B && b != 0x60 { continue }
        if _strFind(s, low, high, b == 0x3B ? "\u{37E}" : b == 0x4B ? "\u{212A}" : "\u{1FEF}") >= 0 { return true }
    }
    return false
}
@inline(__always) func _character(_ s: String, _ from: Int, _ to: Int) -> Character {
    // What is ASCII needs nobody to make it.
    return Character(_text: to - from == 1 ? _strOfByte(s._byte(from)) : _strSlice(s, from, to))
}

// What String and Substring have in common: a string, and a part of it.
protocol StringProtocol: BidirectionalCollection, Comparable, ExpressibleByStringInterpolation, Hashable, LosslessStringConvertible, TextOutputStream, TextOutputStreamable, CustomStringConvertible, CustomDebugStringConvertible where Element == Character, Index == String.Index, StringInterpolation == DefaultStringInterpolation, SubSequence: StringProtocol {
    associatedtype UTF8View: Collection where UTF8View.Element == UInt8, UTF8View.Index == String.Index
    associatedtype UTF16View: BidirectionalCollection where UTF16View.Element == UInt16, UTF16View.Index == String.Index
    associatedtype UnicodeScalarView: BidirectionalCollection where UnicodeScalarView.Element == Unicode.Scalar, UnicodeScalarView.Index == String.Index
    var utf8: UTF8View { get }
    var utf16: UTF16View { get }
    var unicodeScalars: UnicodeScalarView { get }
    var _base: String { get }
    var _from: Int { get }
    var _to: Int { get }
    init(_ part: Substring)
}
struct _CharacterIterator: IteratorProtocol {
    typealias Element = Character
    let _base: String
    var _at: Int
    let _to: Int
    mutating func next() -> Character? {
        if _at >= _to { return nil }
        let from = _at
        _at = _after(_base, from, _to)
        return _character(_base, from, _at)
    }
}
extension StringProtocol {
    typealias Iterator = _CharacterIterator
    func makeIterator() -> _CharacterIterator { return _CharacterIterator(_base: _base, _at: _from, _to: _to) }
    var _whole: String { return _strSlice(_base, _from, _to) }
    var startIndex: String.Index { return String.Index(_at: _from) }
    var endIndex: String.Index { return String.Index(_at: _to) }
    var isEmpty: Bool { return _from == _to }
    var count: Int { return _strCount(_base, _from, _to) }
    func index(after i: String.Index) -> String.Index {
        precondition(i._at < _to, "String index is out of bounds")
        return String.Index(_at: _after(_base, i._at, _to))
    }
    func index(before i: String.Index) -> String.Index {
        precondition(i._at > _from, "String index is out of bounds")
        return String.Index(_at: _before(_base, i._at, _from))
    }
    func index(_ i: String.Index, offsetBy n: Int) -> String.Index {
        if n > 0 {
            let at = _strForward(_base, i._at, _to, n)
            precondition(at >= 0, "String index is out of bounds")
            return String.Index(_at: at)
        }
        var at = i, left = n
        while left < 0 { at = index(before: at); left += 1 }
        return at
    }
    func index(_ i: String.Index, offsetBy n: Int, limitedBy limit: String.Index) -> String.Index? {
        if n > 0 && limit >= i {
            let at = _strForward(_base, i._at, limit._at, n)
            return at < 0 ? nil : String.Index(_at: at)
        }
        if n >= 0 { return index(i, offsetBy: n) }
        var at = i, left = n
        while left < 0 {
            if at == limit { return nil }
            at = index(before: at)
            left += 1
        }
        return at
    }
    func distance(from start: String.Index, to end: String.Index) -> Int {
        return start._at <= end._at ? _strCount(_base, start._at, end._at) : 0 - _strCount(_base, end._at, start._at)
    }
    subscript(i: String.Index) -> Character {
        precondition(i._at >= _from && i._at < _to, "String index is out of bounds")
        return _character(_base, i._at, _after(_base, i._at, _to))
    }
    static func == (a: Self, b: Self) -> Bool { return _strEqual(a._base, a._from, a._to, b._base, b._from, b._to) }
    static func < (a: Self, b: Self) -> Bool { return _strLess(a._base, a._from, a._to, b._base, b._from, b._to) }
    static func == <R: StringProtocol>(a: Self, b: R) -> Bool { return _strEqual(a._base, a._from, a._to, b._base, b._from, b._to) }
    static func != <R: StringProtocol>(a: Self, b: R) -> Bool { return !_strEqual(a._base, a._from, a._to, b._base, b._from, b._to) }
    static func < <R: StringProtocol>(a: Self, b: R) -> Bool { return _strLess(a._base, a._from, a._to, b._base, b._from, b._to) }
    static func > <R: StringProtocol>(a: Self, b: R) -> Bool { return _strLess(b._base, b._from, b._to, a._base, a._from, a._to) }
    static func <= <R: StringProtocol>(a: Self, b: R) -> Bool { return !_strLess(b._base, b._from, b._to, a._base, a._from, a._to) }
    static func >= <R: StringProtocol>(a: Self, b: R) -> Bool { return !_strLess(a._base, a._from, a._to, b._base, b._from, b._to) }
    func hash(into hasher: inout Hasher) { hasher._feed(_strHash(_base, _from, _to)) }
    var description: String { return _whole }
    var debugDescription: String { return _quoted(_whole) }
    func lowercased() -> String { return _strCase(_base, _from, _to, 0) }
    func uppercased() -> String { return _strCase(_base, _from, _to, 1) }
    func hasPrefix(_ prefix: String) -> Bool { return _hasPrefix(prefix, 0, prefix._count) }
    func hasSuffix(_ suffix: String) -> Bool { return _hasSuffix(suffix, 0, suffix._count) }
    func hasPrefix<P: StringProtocol>(_ prefix: P) -> Bool { return _hasPrefix(prefix._base, prefix._from, prefix._to) }
    func hasSuffix<P: StringProtocol>(_ suffix: P) -> Bool { return _hasSuffix(suffix._base, suffix._from, suffix._to) }
    func _hasPrefix(_ s: String, _ low: Int, _ high: Int) -> Bool {
        let n = high - low
        if n == 0 { return true }
        if _base._isASCII && s._isASCII { return n <= _to - _from && _strEqual(_base, _from, _from + n, s, low, high) }
        return self.starts(with: Substring(_base: s, _from: low, _to: high))
    }
    func _hasSuffix(_ s: String, _ low: Int, _ high: Int) -> Bool {
        let n = high - low
        if n == 0 { return true }
        if _base._isASCII && s._isASCII { return n <= _to - _from && _strEqual(_base, _to - n, _to, s, low, high) }
        return self.reversed().starts(with: Substring(_base: s, _from: low, _to: high).reversed())
    }
    // ASCII is found by its bytes, wherever it is whole characters.
    func _customFind<C: Collection>(_ other: C, _ from: Index) -> Range<Index>?? where C.Element == Character {
        let what: String, low = from._at
        if let text = other as? String { what = text } else if let text = other as? Substring { what = text._whole } else { return nil }
        let n = what._count
        if n == 0 || !what._isASCII || from._raw & 3 != 0 { return nil }
        var at = low
        while true {
            let i = _strFind(_base, at, _to, what)
            let found = i < 0 || (_before(_base, i + 1, low) == i && _after(_base, i + n - 1, _to) == i + n)
            if !found { at = i + 1; continue }
            // A twin takes up to three bytes.
            if _hasTwin(_base, low, i < 0 ? _to : Swift.min(_to, i + 3 * n), what) { return nil }
            return .some(i < 0 ? nil : String.Index(_at: i)..<String.Index(_at: i + n))
        }
    }
    func split(separator: Character, maxSplits: Int = Int.max, omittingEmptySubsequences: Bool = true) -> [SubSequence] {
        let place = _strPlace(_base)
        // One byte is looked for among many, and then whether it is a character there.
        if place == 0 || separator._text._count != 1 || _hasTwin(_base, _from, _to, separator._text) { return split(maxSplits: maxSplits, omittingEmptySubsequences: omittingEmptySubsequences, whereSeparator: { $0 == separator }) }
        precondition(maxSplits >= 0, "Must take zero or more splits")
        defer { _keep(_base) }
        var byte = separator._text._byte(0), out: [SubSequence] = [], from = _from, at = _from
        while at < _to && out.count < maxSplits {
            let n = withUnsafePointer(to: &byte) { _memFind(place + at, _to - at, $0._address, 1, 0) }
            if n < 0 { break }
            at += n
            let one = _before(_base, at + 1, _from) == at && _after(_base, at, _to) == at + 1
            if one && (from != at || !omittingEmptySubsequences) { out.append(self[String.Index(_at: from)..<String.Index(_at: at)]) }
            at += 1
            if one { from = at }
        }
        if from != _to || !omittingEmptySubsequences { out.append(self[String.Index(_at: from)..<endIndex]) }
        return out
    }
    func withCString<R>(_ body: (UnsafePointer<Int8>) throws -> R) rethrows -> R {
        let n = _to - _from, place = _strPlace(_base)
        // After the last byte of a whole one is a 0.
        if place != 0 && _to == _base._count {
            defer { _keep(_base) }
            return try body(UnsafePointer(_address: place + _from))
        }
        let at = _alloc(n + 1)
        defer { _free(at) }
        _strCopy(_base, _from, _to, at)
        _store(at + n, 0 as UInt8)
        return try body(UnsafePointer(_address: at))
    }
    func write<T: TextOutputStream>(to target: inout T) { target.write(_whole) }
    var utf8CString: [CChar] { return _cText(_whole) }
}
// A text as C has it, for as long as somebody keeps the list
func _cText(_ s: String) -> [CChar] {
    let n = s._count
    return [CChar](unsafeUninitializedCapacity: n + 1) { all, count in
        _strCopy(s, 0, n, all._from)
        all[n] = 0
        count = n + 1
    }
}

extension String: StringProtocol, RangeReplaceableCollection {
    typealias Element = Character
    typealias SubSequence = Substring
    typealias Indices = DefaultIndices<String>
    typealias UnicodeScalarLiteralType = String
    typealias ExtendedGraphemeClusterLiteralType = String
    typealias StringLiteralType = String
    typealias StringInterpolation = DefaultStringInterpolation
    @inline(__always) var _base: String { return self }
    @inline(__always) var _from: Int { return 0 }
    @inline(__always) var _to: Int { return _count }
    @inline(__always) var isEmpty: Bool { return _count == 0 }
    @_native("same") init(stringLiteral value: String)
    @_native("same") init(unicodeScalarLiteral value: String)
    @_native("same") init(extendedGraphemeClusterLiteral value: String)
    init(stringInterpolation: DefaultStringInterpolation) { self = stringInterpolation._text }
    init(_ part: Substring) { self = part._whole }
    init(_ one: Character) { self = one._text }
    init(_ scalar: Unicode.Scalar) { self.init(); _strAppendScalar(&self, scalar.value) }
    init(_ scalars: UnicodeScalarView) { self = scalars._whole }
    init(_ bytes: UTF8View) { self = bytes._whole }
    init(_ units: UTF16View) { self = units._whole }
    init?(_ bytes: Substring.UTF8View) { self = bytes._whole }
    init?(_ units: Substring.UTF16View) { self = units._whole }
    init<S: Sequence>(_ elements: S) where S.Element == Character {
        self.init()
        for one in elements { append(one) }
    }
    init(repeating repeatedValue: String, count: Int) {
        precondition(count >= 0, "Negative count not allowed")
        self.init()
        if count == 0 || repeatedValue._count == 0 { return }
        // Some are put together first, so that most of it is copied many bytes at a time.
        var part = repeatedValue, n = 1
        while n * 2 <= count && part._count < 4096 { let half = part; part.append(half); n *= 2 }
        append(part)
        _strReserve(&self, repeatedValue._count * count)
        var left = count - n
        while left >= n { append(part); left -= n }
        while left > 0 { append(repeatedValue); left -= 1 }
    }
    init(repeating repeatedValue: Character, count: Int) { self.init(repeating: repeatedValue._text, count: count) }
    init<T: BinaryInteger>(_ value: T, radix: Int = 10, uppercase: Bool = false) {
        if value.bitWidth > 64 { self = _wideText(value, radix, uppercase) }
        else if value < (0 as T) { self = _textOf(0 &- UInt64(truncatingIfNeeded: value), true, radix, uppercase) }
        else { self = _textOf(UInt64(truncatingIfNeeded: value), false, radix, uppercase) }
    }
    init<T: LosslessStringConvertible>(_ value: T) { self = value.description }
    init<T>(describing instance: T) {
        self.init()
        _print(instance, &self)
    }
    init<T>(reflecting subject: T) {
        self.init()
        _debugPrint(subject, &self)
    }
    init(cString: UnsafePointer<CChar>) { self = _strRepair(cString._address, _cLength(cString._address)) }
    init(cString: UnsafePointer<UInt8>) { self = _strRepair(cString._address, _cLength(cString._address)) }
    init(cString: [CChar]) { self = cString.withUnsafeBufferPointer { _strRepair($0._from, _cLength($0._from)) } }
    init?(validatingUTF8 cString: UnsafePointer<CChar>) {
        let n = _cLength(cString._address)
        var made = ""
        if !_strCheck(&made, cString._address, n) { return nil }
        self = made
    }
    init?(validatingCString cString: UnsafePointer<CChar>) { self.init(validatingUTF8: cString) }
    init<C: Collection, E: _UnicodeEncoding>(decoding units: C, as encoding: E.Type) where C.Element == E.CodeUnit { self = E._decode(units) }
    init?<C: Collection, E: _UnicodeEncoding>(validating units: C, as encoding: E.Type) where C.Element == E.CodeUnit {
        guard let made = E._validate(units) else { return nil }
        self = made
    }
    init(unsafeUninitializedCapacity capacity: Int, initializingUTF8With body: (UnsafeMutableBufferPointer<UInt8>) throws -> Int) rethrows {
        let at = _alloc(capacity)
        defer { _free(at) }
        self = _strRepair(at, try body(UnsafeMutableBufferPointer(start: UnsafeMutablePointer(_address: at), count: capacity)))
    }
    mutating func append(_ other: String) { _strAppend(&self, other, 0, other._count) }
    mutating func append(_ one: Character) { _strAppend(&self, one._text, 0, one._text._count) }
    mutating func append(contentsOf other: String) { _strAppend(&self, other, 0, other._count) }
    mutating func append(contentsOf other: Substring) { _strAppend(&self, other._base, other._from, other._to) }
    mutating func append<S: Sequence>(contentsOf elements: S) where S.Element == Character {
        if let text = elements as? String { append(text) }
        else if let part = elements as? Substring { append(contentsOf: part) }
        else { for one in elements { append(one) } }
    }
    mutating func write(_ other: String) { append(other) }
    mutating func reserveCapacity(_ n: Int) { _strReserve(&self, n) }
    static func + (a: String, b: String) -> String {
        var out = a
        out.append(b)
        return out
    }
    static func += (a: inout String, b: String) { a.append(b) }
    static func == (a: String, b: String) -> Bool {
        let known = _strSame(a, b)
        return known == 2 ? _strEqual(a, 0, a._count, b, 0, b._count) : known == 1
    }
    static func < (a: String, b: String) -> Bool { return _strLess(a, 0, a._count, b, 0, b._count) }
    subscript(bounds: Range<String.Index>) -> Substring {
        precondition(bounds.lowerBound._at >= 0 && bounds.upperBound._at <= _count, "String index is out of bounds")
        return Substring(_base: self, _from: bounds.lowerBound._at, _to: bounds.upperBound._at)
    }
    mutating func replaceSubrange<C: Collection>(_ subrange: Range<String.Index>, with newElements: C) where C.Element == Character {
        var out = _strSlice(self, 0, subrange.lowerBound._at)
        out.append(contentsOf: newElements)
        _strAppend(&out, self, subrange.upperBound._at, _count)
        self = out
    }
    mutating func insert(_ newElement: Character, at i: String.Index) { replaceSubrange(i..<i, with: newElement._text) }
    mutating func insert<C: Collection>(contentsOf newElements: C, at i: String.Index) where C.Element == Character { replaceSubrange(i..<i, with: newElements) }
    @discardableResult mutating func remove(at i: String.Index) -> Character {
        let one = self[i]
        replaceSubrange(i..<index(after: i), with: "" as String)
        return one
    }
    mutating func removeSubrange(_ bounds: Range<String.Index>) { replaceSubrange(bounds, with: "" as String) }
    mutating func removeAll(keepingCapacity keepCapacity: Bool = false) { self = "" }
    var utf8: UTF8View {
        get { return UTF8View(_base: self, _from: 0, _to: _count) }
        set { self = newValue._whole }
    }
    var utf16: UTF16View {
        get { return UTF16View(_base: self, _from: 0, _to: _count) }
        set { self = newValue._whole }
    }
    var unicodeScalars: UnicodeScalarView {
        get { return UnicodeScalarView(_base: self, _from: 0, _to: _count) }
        set { self = newValue._whole }
    }
    mutating func withUTF8<R>(_ body: (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R { return try utf8._withBytes(body) }
    mutating func makeContiguousUTF8() {}
    var isContiguousUTF8: Bool { return true }
    static func decodeCString<E: _UnicodeEncoding>(_ cString: UnsafePointer<E.CodeUnit>?, as encoding: E.Type, repairingInvalidCodeUnits: Bool = true) -> (result: String, repairsMade: Bool)? {
        guard let at = cString else { return nil }
        let n = _cLength(at._address)
        return (result: _strRepair(at._address, n), repairsMade: !_strValid(at._address, n))
    }
}
func _cLength(_ at: Int) -> Int {
    var n = 0
    while (_load(at + n) as UInt8) != 0 { n += 1 }
    return n
}
func _quoted(_ text: String) -> String {
    var out = "\""
    var first = true
    for one in text.unicodeScalars {
        // One that would join the quote before it is spelled out.
        out.append(one.escaped(asASCII: first && one.properties.isGraphemeExtend))
        first = false
    }
    out.append("\"")
    return out
}

@frozen struct Substring: StringProtocol, RangeReplaceableCollection {
    typealias Element = Character
    typealias SubSequence = Substring
    typealias Index = String.Index
    typealias Indices = DefaultIndices<Substring>
    typealias UnicodeScalarLiteralType = String
    typealias ExtendedGraphemeClusterLiteralType = String
    typealias StringLiteralType = String
    typealias StringInterpolation = DefaultStringInterpolation
    let _base: String
    let _from: Int
    let _to: Int
    init(_base: String, _from: Int, _to: Int) { self._base = _base; self._from = _from; self._to = _to }
    init() { self.init(_base: "", _from: 0, _to: 0) }
    init(_ text: String) { self.init(_base: text, _from: 0, _to: text._count) }
    init(_ part: Substring) { self = part }
    init(stringLiteral value: String) { self.init(value) }
    init(stringInterpolation: DefaultStringInterpolation) { self.init(stringInterpolation._text) }
    init(_ scalars: Substring.UnicodeScalarView) { self.init(_base: scalars._base, _from: scalars._from, _to: scalars._to) }
    init(_ bytes: Substring.UTF8View) { self.init(_base: bytes._base, _from: bytes._from, _to: bytes._to) }
    init<C: Collection, E: _UnicodeEncoding>(decoding units: C, as encoding: E.Type) where C.Element == E.CodeUnit { self.init(String(decoding: units, as: encoding)) }
    init<S: Sequence>(_ elements: S) where S.Element == Character { self.init(String(elements)) }
    var base: String { return _base }
    subscript(bounds: Range<String.Index>) -> Substring {
        precondition(bounds.lowerBound._at >= _from && bounds.upperBound._at <= _to, "Substring index is out of bounds")
        return Substring(_base: _base, _from: bounds.lowerBound._at, _to: bounds.upperBound._at)
    }
    mutating func replaceSubrange<C: Collection>(_ subrange: Range<String.Index>, with newElements: C) where C.Element == Character {
        var out = _strSlice(_base, _from, subrange.lowerBound._at)
        out.append(contentsOf: newElements)
        _strAppend(&out, _base, subrange.upperBound._at, _to)
        self = Substring(out)
    }
    mutating func append(_ one: Character) { self = Substring(_whole + one._text) }
    mutating func append(contentsOf other: String) { self = Substring(_whole + other) }
    mutating func write(_ other: String) { append(contentsOf: other) }
    var utf8: String.UTF8View {
        get { return String.UTF8View(_base: _base, _from: _from, _to: _to) }
        set { self = Substring(newValue._whole) }
    }
    var utf16: String.UTF16View {
        get { return String.UTF16View(_base: _base, _from: _from, _to: _to) }
        set { self = Substring(newValue._whole) }
    }
    var unicodeScalars: String.UnicodeScalarView {
        get { return String.UnicodeScalarView(_base: _base, _from: _from, _to: _to) }
        set { self = Substring(newValue._whole) }
    }
    typealias UTF8View = String.UTF8View
    typealias UTF16View = String.UTF16View
    typealias UnicodeScalarView = String.UnicodeScalarView
    mutating func withUTF8<R>(_ body: (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R { return try utf8._withBytes(body) }
}

// ---- views ----

extension String {
    @frozen struct UTF8View: BidirectionalCollection, Equatable, CustomStringConvertible {
        typealias Element = UInt8
        typealias Index = String.Index
        typealias SubSequence = String.UTF8View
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
        var startIndex: String.Index { return String.Index(_at: _from) }
        var endIndex: String.Index { return String.Index(_at: _to) }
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
        @inline(__always) subscript(i: String.Index) -> UInt8 {
            precondition(i._at >= _from && i._at < _to, "String index is out of bounds")
            return _base._byte(i._at)
        }
        subscript(bounds: Range<String.Index>) -> String.UTF8View { return String.UTF8View(_base: _base, _from: bounds.lowerBound._at, _to: bounds.upperBound._at) }
        static func == (a: String.UTF8View, b: String.UTF8View) -> Bool { return a.elementsEqual(b) }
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
    @frozen struct UTF16View: BidirectionalCollection, Equatable, CustomStringConvertible {
        typealias Element = UInt16
        typealias Index = String.Index
        typealias SubSequence = String.UTF16View
        typealias Indices = DefaultIndices<String.UTF16View>
        let _base: String
        let _from: Int
        let _to: Int
        struct Iterator: IteratorProtocol {
            typealias Element = UInt16
            let _base: String
            var _at: Int
            let _to: Int
            var _second: UInt16
            mutating func next() -> UInt16? {
                if _second != 0 {
                    let one = _second
                    _second = 0
                    return one
                }
                if _at >= _to { return nil }
                let byte = _base._byte(_at)
                if byte < 0x80 { _at = _at + 1; return UInt16(byte) }
                let scalar = _scalarAt(_base, _at)
                _at = _at + _bytesOf(scalar)
                if scalar < 0x10000 { return UInt16(truncatingIfNeeded: scalar) }
                _second = UInt16(truncatingIfNeeded: 0xDC00 + ((scalar - 0x10000) & 0x3FF))
                return UInt16(truncatingIfNeeded: 0xD800 + ((scalar - 0x10000) >> 10))
            }
        }
        func makeIterator() -> Iterator { return Iterator(_base: _base, _at: _from, _to: _to, _second: 0) }
        var _whole: String { return _strSlice(_base, _from, _to) }
        var startIndex: String.Index { return String.Index(_at: _from) }
        var endIndex: String.Index { return String.Index(_at: _to) }
        var count: Int { return _strUTF16Count(_base, _from, _to) }
        var isEmpty: Bool { return _to == _from }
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
        subscript(i: String.Index) -> UInt16 {
            precondition(i._at >= _from && i._at < _to, "String index is out of bounds")
            let scalar = _scalarAt(_base, i._at)
            if scalar < 0x10000 { return UInt16(truncatingIfNeeded: scalar) }
            if i._raw & 3 != 0 { return UInt16(truncatingIfNeeded: 0xDC00 + ((scalar - 0x10000) & 0x3FF)) }
            return UInt16(truncatingIfNeeded: 0xD800 + ((scalar - 0x10000) >> 10))
        }
        subscript(bounds: Range<String.Index>) -> String.UTF16View { return String.UTF16View(_base: _base, _from: bounds.lowerBound._at, _to: bounds.upperBound._at) }
        static func == (a: String.UTF16View, b: String.UTF16View) -> Bool { return a.elementsEqual(b) }
        var description: String { return _whole }
    }
    @frozen struct UnicodeScalarView: BidirectionalCollection, RangeReplaceableCollection, Equatable, CustomStringConvertible {
        typealias Element = Unicode.Scalar
        typealias Index = String.Index
        typealias SubSequence = String.UnicodeScalarView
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
        var startIndex: String.Index { return String.Index(_at: _from) }
        var endIndex: String.Index { return String.Index(_at: _to) }
        var isEmpty: Bool { return _to == _from }
        var count: Int { return _strScalarCount(_base, _from, _to) }
        func distance(from a: String.Index, to b: String.Index) -> Int { return a <= b ? _strScalarCount(_base, a._at, b._at) : 0 - _strScalarCount(_base, b._at, a._at) }
        func index(after i: String.Index) -> String.Index { return String.Index(_at: i._at + _bytesOf(_scalarAt(_base, i._at))) }
        func index(before i: String.Index) -> String.Index {
            var at = i._at - 1
            while at > _from && _base._byte(at) & 0xC0 == 0x80 { at -= 1 }
            return String.Index(_at: at)
        }
        subscript(i: String.Index) -> Unicode.Scalar {
            precondition(i._at >= _from && i._at < _to, "String index is out of bounds")
            return Unicode.Scalar(_value: _scalarAt(_base, i._at))
        }
        subscript(bounds: Range<String.Index>) -> String.UnicodeScalarView { return String.UnicodeScalarView(_base: _base, _from: bounds.lowerBound._at, _to: bounds.upperBound._at) }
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
        static func == (a: String.UnicodeScalarView, b: String.UnicodeScalarView) -> Bool { return a.elementsEqual(b) }
        var description: String { return _whole }
    }
}
@inline(__always) func _bytesOf(_ scalar: UInt32) -> Int { return scalar < 0x80 ? 1 : (scalar < 0x800 ? 2 : (scalar < 0x10000 ? 3 : 4)) }
func _scalarAt(_ s: String, _ at: Int) -> UInt32 {
    let a = UInt32(s._byte(at))
    if a < 0x80 { return a }
    if a < 0xE0 { return (a & 0x1F) << 6 | UInt32(s._byte(at + 1)) & 0x3F }
    if a < 0xF0 { return (a & 0x0F) << 12 | (UInt32(s._byte(at + 1)) & 0x3F) << 6 | UInt32(s._byte(at + 2)) & 0x3F }
    return (a & 0x07) << 18 | (UInt32(s._byte(at + 1)) & 0x3F) << 12 | (UInt32(s._byte(at + 2)) & 0x3F) << 6 | UInt32(s._byte(at + 3)) & 0x3F
}

// ---- characters ----

@frozen struct Character: Hashable, Comparable, ExpressibleByExtendedGraphemeClusterLiteral, LosslessStringConvertible, CustomDebugStringConvertible, TextOutputStreamable {
    typealias ExtendedGraphemeClusterLiteralType = Character
    typealias UnicodeScalarLiteralType = Character
    let _text: String
    @inline(__always) init(_text: String) { self._text = _text }
    @_native("same") init(extendedGraphemeClusterLiteral value: Character)
    @_native("same") init(unicodeScalarLiteral value: Character)
    init(_ one: Character) { self = one }
    init(_ text: String) {
        precondition(!text.isEmpty, "Can't form a Character from an empty String")
        _text = text
    }
    init(_ scalar: Unicode.Scalar) { _text = String(scalar) }
    static func == (a: Character, b: Character) -> Bool { return a._text == b._text }
    static func < (a: Character, b: Character) -> Bool { return a._text < b._text }
    func hash(into hasher: inout Hasher) { hasher.combine(_text) }
    var description: String { return _text }
    var debugDescription: String { return _quoted(_text) }
    func write<T: TextOutputStream>(to target: inout T) { target.write(_text) }
    var utf8: String.UTF8View { return _text.utf8 }
    var utf16: String.UTF16View { return _text.utf16 }
    var unicodeScalars: String.UnicodeScalarView { return _text.unicodeScalars }
    var _first: Unicode.Scalar { return Unicode.Scalar(_value: _scalarAt(_text, 0)) }
    var _isOne: Bool { return _bytesOf(_scalarAt(_text, 0)) == _text._count }
    var isASCII: Bool { return asciiValue != nil }
    var asciiValue: UInt8? {
        if _text == "\r\n" { return 10 }
        return _isOne && _first.isASCII ? UInt8(truncatingIfNeeded: _first.value) : nil
    }
    var isWhitespace: Bool { return _first.properties.isWhitespace }
    var isNewline: Bool {
        let x = _first.value
        return (x >= 0x0A && x <= 0x0D) || x == 0x85 || x == 0x2028 || x == 0x2029
    }
    var isNumber: Bool { return _first.properties.numericType != nil }
    var isWholeNumber: Bool { return wholeNumberValue != nil }
    var wholeNumberValue: Int? {
        if !_isOne { return nil }
        guard let value = _first.properties.numericValue else { return nil }
        return Int(exactly: value)
    }
    var isHexDigit: Bool { return hexDigitValue != nil }
    var hexDigitValue: Int? {
        if !_isOne { return nil }
        let x = _first.value
        switch x {
        case 0x30...0x39: return Int(x) - 0x30
        case 0x41...0x46: return Int(x) - 0x41 + 10
        case 0x61...0x66: return Int(x) - 0x61 + 10
        case 0xFF10...0xFF19: return Int(x) - 0xFF10
        case 0xFF21...0xFF26: return Int(x) - 0xFF21 + 10
        case 0xFF41...0xFF46: return Int(x) - 0xFF41 + 10
        default: return nil
        }
    }
    var isLetter: Bool { return _first.properties.isAlphabetic }
    func uppercased() -> String { return _text.uppercased() }
    func lowercased() -> String { return _text.lowercased() }
    var isUppercase: Bool { return (_isOne && _first.properties.isUppercase) || (uppercased() == _text && lowercased() != _text) }
    var isLowercase: Bool { return (_isOne && _first.properties.isLowercase) || (lowercased() == _text && uppercased() != _text) }
    var isCased: Bool { return isUppercase || isLowercase }
    var isSymbol: Bool {
        switch _first.properties.generalCategory {
        case .mathSymbol, .currencySymbol, .modifierSymbol, .otherSymbol: return true
        default: return false
        }
    }
    var isMathSymbol: Bool { return _first.properties.generalCategory == .mathSymbol }
    var isCurrencySymbol: Bool { return _first.properties.generalCategory == .currencySymbol }
    var isPunctuation: Bool {
        switch _first.properties.generalCategory {
        case .connectorPunctuation, .dashPunctuation, .openPunctuation, .closePunctuation, .initialPunctuation, .finalPunctuation, .otherPunctuation: return true
        default: return false
        }
    }
}

// ---- Unicode ----

protocol _UnicodeEncoding {
    associatedtype CodeUnit: UnsignedInteger & FixedWidthInteger
    static func _decode<C: Collection>(_ units: C) -> String where C.Element == CodeUnit
    static func _validate<C: Collection>(_ units: C) -> String? where C.Element == CodeUnit
}
enum UnicodeDecodingResult: Equatable, Sendable { case scalarValue(Unicode.Scalar), emptyInput, error }
protocol UnicodeCodec: _UnicodeEncoding {
    init()
    mutating func decode<I: IteratorProtocol>(_ input: inout I) -> UnicodeDecodingResult where I.Element == CodeUnit
    static func encode(_ input: Unicode.Scalar, into processCodeUnit: (CodeUnit) -> Void)
}
@frozen enum Unicode {
    typealias Encoding = _UnicodeEncoding
    struct ASCII: UnicodeCodec, Sendable {
        typealias CodeUnit = UInt8
        init() {}
        mutating func decode<I: IteratorProtocol>(_ input: inout I) -> UnicodeDecodingResult where I.Element == UInt8 {
            guard let x = input.next() else { return .emptyInput }
            return x < 0x80 ? .scalarValue(Unicode.Scalar(x)) : .error
        }
        static func encode(_ input: Unicode.Scalar, into processCodeUnit: (UInt8) -> Void) { processCodeUnit(input.isASCII ? UInt8(input.value) : 0x1A) }
        static func _decode<C: Collection>(_ units: C) -> String where C.Element == UInt8 { return UTF8._decode(units) }
        static func _validate<C: Collection>(_ units: C) -> String? where C.Element == UInt8 { return units.contains(where: { $0 >= 0x80 }) ? nil : UTF8._decode(units) }
    }
    struct UTF8: UnicodeCodec, Sendable {
        typealias CodeUnit = UInt8
        // What was read that belongs to the next one
        var _ahead: UInt8?
        init() {}
        mutating func decode<I: IteratorProtocol>(_ input: inout I) -> UnicodeDecodingResult where I.Element == UInt8 {
            let kept = _ahead
            _ahead = nil
            guard let first = kept ?? input.next() else { return .emptyInput }
            if first < 0x80 { return .scalarValue(Unicode.Scalar(first)) }
            if first < 0xC2 || first > 0xF4 { return .error }
            var more = first < 0xE0 ? 1 : (first < 0xF0 ? 2 : 3)
            var value = UInt32(first) & (first < 0xE0 ? 0x1F : (first < 0xF0 ? 0x0F : 0x07))
            var low: UInt8 = first == 0xE0 ? 0xA0 : (first == 0xF0 ? 0x90 : 0x80)
            var high: UInt8 = first == 0xED ? 0x9F : (first == 0xF4 ? 0x8F : 0xBF)
            while more > 0 {
                guard let next = input.next() else { return .error }
                if next < low || next > high { _ahead = next; return .error }
                value = value << 6 | UInt32(next & 0x3F)
                low = 0x80
                high = 0xBF
                more -= 1
            }
            return .scalarValue(Unicode.Scalar(_value: value))
        }
        static func encode(_ input: Unicode.Scalar, into processCodeUnit: (UInt8) -> Void) { for one in String(input).utf8 { processCodeUnit(one) } }
        static func _decode<C: Collection>(_ units: C) -> String where C.Element == UInt8 {
            if let made = units.withContiguousStorageIfAvailable({ _strRepair($0._from, $0.count) }) { return made }
            return Array(units).withUnsafeBufferPointer { _strRepair($0._from, $0.count) }
        }
        static func _validate<C: Collection>(_ units: C) -> String? where C.Element == UInt8 {
            func check(_ all: UnsafeBufferPointer<UInt8>) -> String? {
                var made = ""
                return _strCheck(&made, all._from, all.count) ? made : nil
            }
            return units.withContiguousStorageIfAvailable(check) ?? Array(units).withUnsafeBufferPointer(check)
        }
        static func width(_ x: Unicode.Scalar) -> Int { return _bytesOf(x.value) }
        static func isASCII(_ x: UInt8) -> Bool { return x < 0x80 }
        static func isContinuation(_ x: UInt8) -> Bool { return x & 0xC0 == 0x80 }
        static func encode(_ x: Unicode.Scalar) -> [UInt8]? { return Array(String(x).utf8) }
    }
    struct UTF16: UnicodeCodec, Sendable {
        typealias CodeUnit = UInt16
        var _ahead: UInt16?
        init() {}
        mutating func decode<I: IteratorProtocol>(_ input: inout I) -> UnicodeDecodingResult where I.Element == UInt16 {
            let kept = _ahead
            _ahead = nil
            guard let first = kept ?? input.next() else { return .emptyInput }
            if !isSurrogate(first) { return .scalarValue(Unicode.Scalar(_value: UInt32(first))) }
            if !isLeadSurrogate(first) { return .error }
            guard let next = input.next() else { return .error }
            if !isTrailSurrogate(next) { _ahead = next; return .error }
            return .scalarValue(Unicode.Scalar(_value: 0x10000 + ((UInt32(first) - 0xD800) << 10) + (UInt32(next) - 0xDC00)))
        }
        private func isSurrogate(_ x: UInt16) -> Bool { return UTF16.isSurrogate(x) }
        private func isLeadSurrogate(_ x: UInt16) -> Bool { return UTF16.isLeadSurrogate(x) }
        private func isTrailSurrogate(_ x: UInt16) -> Bool { return UTF16.isTrailSurrogate(x) }
        static func encode(_ input: Unicode.Scalar, into processCodeUnit: (UInt16) -> Void) {
            if input.value < 0x10000 { processCodeUnit(UInt16(input.value)); return }
            processCodeUnit(leadSurrogate(input))
            processCodeUnit(trailSurrogate(input))
        }
        static func _decode<C: Collection>(_ units: C) -> String where C.Element == UInt16 { return _join(units, true)! }
        static func _validate<C: Collection>(_ units: C) -> String? where C.Element == UInt16 { return _join(units, false) }
        static func _join<C: Collection>(_ units: C, _ repair: Bool) -> String? where C.Element == UInt16 {
            var out = ""
            var high: UInt32 = 0
            for unit in units {
                let x = UInt32(unit)
                if high != 0 {
                    if x >= 0xDC00 && x < 0xE000 {
                        _strAppendScalar(&out, 0x10000 + ((high - 0xD800) << 10) + (x - 0xDC00))
                        high = 0
                        continue
                    }
                    if !repair { return nil }
                    _strAppendScalar(&out, 0xFFFD)
                    high = 0
                }
                if x >= 0xD800 && x < 0xDC00 { high = x } else if x >= 0xDC00 && x < 0xE000 {
                    if !repair { return nil }
                    _strAppendScalar(&out, 0xFFFD)
                } else { _strAppendScalar(&out, x) }
            }
            if high != 0 {
                if !repair { return nil }
                _strAppendScalar(&out, 0xFFFD)
            }
            return out
        }
        static func width(_ x: Unicode.Scalar) -> Int { return x.value < 0x10000 ? 1 : 2 }
        static func isLeadSurrogate(_ x: UInt16) -> Bool { return x & 0xFC00 == 0xD800 }
        static func isTrailSurrogate(_ x: UInt16) -> Bool { return x & 0xFC00 == 0xDC00 }
        static func isSurrogate(_ x: UInt16) -> Bool { return x & 0xF800 == 0xD800 }
        static func leadSurrogate(_ x: Unicode.Scalar) -> UInt16 { return UInt16(truncatingIfNeeded: 0xD800 + ((x.value - 0x10000) >> 10)) }
        static func trailSurrogate(_ x: Unicode.Scalar) -> UInt16 { return UInt16(truncatingIfNeeded: 0xDC00 + ((x.value - 0x10000) & 0x3FF)) }
    }
    struct UTF32: UnicodeCodec, Sendable {
        typealias CodeUnit = UInt32
        init() {}
        mutating func decode<I: IteratorProtocol>(_ input: inout I) -> UnicodeDecodingResult where I.Element == UInt32 {
            guard let x = input.next() else { return .emptyInput }
            guard let one = Unicode.Scalar(x) else { return .error }
            return .scalarValue(one)
        }
        static func encode(_ input: Unicode.Scalar, into processCodeUnit: (UInt32) -> Void) { processCodeUnit(input.value) }
        static func _decode<C: Collection>(_ units: C) -> String where C.Element == UInt32 {
            var out = ""
            for x in units { _strAppendScalar(&out, x) }
            return out
        }
        static func _validate<C: Collection>(_ units: C) -> String? where C.Element == UInt32 { return units.contains(where: { Unicode.Scalar($0) == nil }) ? nil : _decode(units) }
    }
    @frozen struct Scalar: Hashable, Comparable, ExpressibleByUnicodeScalarLiteral, LosslessStringConvertible, CustomDebugStringConvertible, TextOutputStreamable {
        typealias UnicodeScalarLiteralType = Unicode.Scalar
        let value: UInt32
        @inline(__always) init(_value: UInt32) { value = _value }
        @_native("same") init(unicodeScalarLiteral value: Unicode.Scalar)
        init(_ same: Unicode.Scalar) { self = same }
        init(_ v: UInt8) { value = UInt32(v) }
        init?(_ v: UInt32) {
            if v > 0x10FFFF || (v >= 0xD800 && v < 0xE000) { return nil }
            value = v
        }
        init?(_ v: UInt16) { self.init(UInt32(v)) }
        init?(_ v: Int) { if v < 0 || v > 0x10FFFF { return nil }; self.init(UInt32(v)) }
        init?(_ text: String) {
            if text._count == 0 { return nil }
            let first = _scalarAt(text, 0)
            if _bytesOf(first) != text._count { return nil }
            value = first
        }
        static func < (a: Unicode.Scalar, b: Unicode.Scalar) -> Bool { return a.value < b.value }
        var isASCII: Bool { return value < 0x80 }
        var description: String { return String(self) }
        var debugDescription: String { return "\"" + escaped(asASCII: true) + "\"" }
        func write<T: TextOutputStream>(to target: inout T) { target.write(String(self)) }
        func escaped(asASCII forceASCII: Bool) -> String {
            switch value {
            case 0x5C: return "\\\\"
            case 0x27: return "\\\'"
            case 0x22: return "\\\""
            case 0x00: return "\\0"
            case 0x0A: return "\\n"
            case 0x0D: return "\\r"
            case 0x09: return "\\t"
            default:
                if value >= 0x20 && value < 0x7F { return String(self) }
                if value < 0x80 || forceASCII {
                    let digits = String(value, radix: 16, uppercase: true)
                    let wide = value < 0x80 ? 2 : (value < 0x10000 ? 4 : 8)
                    return "\\u{" + String(repeating: "0", count: wide - digits.utf8.count) + digits + "}"
                }
                return String(self)
            }
        }
        var utf8: String.UTF8View { return String(self).utf8 }
        var utf16: String.UTF16View { return String(self).utf16 }
        var properties: Properties { return Properties(_value: value) }
        init(from decoder: any Decoder) throws { value = try decoder.singleValueContainer().decode(UInt32.self) }
        func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(value) }
        struct Properties {
            let _value: UInt32
            var generalCategory: Unicode.GeneralCategory { return Unicode.GeneralCategory(_number: _scalarInfo(_value, 0)) }
            var isWhitespace: Bool { return _scalarInfo(_value, 1) != 0 }
            var isAlphabetic: Bool { return _scalarInfo(_value, 2) != 0 }
            var isUppercase: Bool { return _scalarInfo(_value, 3) != 0 }
            var isLowercase: Bool { return _scalarInfo(_value, 4) != 0 }
            var isEmoji: Bool { return _scalarInfo(_value, 5) != 0 }
            var isEmojiPresentation: Bool { return _scalarInfo(_value, 6) != 0 }
            var isEmojiModifier: Bool { return _value >= 0x1F3FB && _value <= 0x1F3FF }
            var isEmojiModifierBase: Bool { return _scalarInfo(_value, 7) != 0 }
            var isDefaultIgnorableCodePoint: Bool { return _scalarInfo(_value, 8) != 0 }
            var isCased: Bool { return _scalarInfo(_value, 9) != 0 }
            var isIDStart: Bool { return _scalarInfo(_value, 10) != 0 }
            var isIDContinue: Bool { return _scalarInfo(_value, 11) != 0 }
            var isXIDStart: Bool { return isIDStart }
            var isXIDContinue: Bool { return isIDContinue }
            var isIdeographic: Bool { return _scalarInfo(_value, 12) != 0 }
            var isVariationSelector: Bool { return (_value >= 0xFE00 && _value <= 0xFE0F) || (_value >= 0xE0100 && _value <= 0xE01EF) }
            var isGraphemeExtend: Bool {
                switch generalCategory {
                case .nonspacingMark, .enclosingMark: return true
                case .spacingMark: return [0x9BE, 0x9D7, 0xB3E, 0xB57, 0xBBE, 0xBD7, 0xCC2, 0xCD5, 0xCD6, 0xD3E, 0xD57, 0xDCF, 0xDDF, 0x1B35, 0x302E, 0x302F, 0x1133E, 0x11357, 0x114B0, 0x114BD, 0x115AF, 0x11930, 0x1D165, 0x1D16E, 0x1D16F, 0x1D170, 0x1D171, 0x1D172].contains(_value)
                default: return _value == 0x200C || _value == 0xFF9E || _value == 0xFF9F
                }
            }
            var isJoinControl: Bool { return _value == 0x200C || _value == 0x200D }
            var canonicalCombiningClass: Unicode.CanonicalCombiningClass { return Unicode.CanonicalCombiningClass(rawValue: UInt8(_scalarInfo(_value, 13))) }
            var numericType: Unicode.NumericType? {
                switch _scalarInfo(_value, 14) {
                case 1: return .decimal
                case 2: return .digit
                case 3: return .numeric
                default: return nil
                }
            }
            var numericValue: Double? {
                if numericType == nil { return nil }
                return Double(_scalarInfo(_value, 15)) / Double(_scalarInfo(_value, 16))
            }
            var isHexDigit: Bool { return isASCIIHexDigit || (_value >= 0xFF10 && _value <= 0xFF19) || (_value >= 0xFF21 && _value <= 0xFF26) || (_value >= 0xFF41 && _value <= 0xFF46) }
            var isASCIIHexDigit: Bool { return (_value >= 48 && _value <= 57) || (_value >= 65 && _value <= 70) || (_value >= 97 && _value <= 102) }
            var isMath: Bool { return generalCategory == .mathSymbol || _scalarInfo(_value, 17) != 0 }
            // A name that corrects the first one, which had a mistake
            var nameAlias: String? { let text = _scalarName(_value | 1 << 24); return text.isEmpty ? nil : text }
            var name: String? { let text = _scalarName(_value); return text.isEmpty ? nil : text }
            var lowercaseMapping: String { return String(Unicode.Scalar(_value: _value)).lowercased() }
            var uppercaseMapping: String { return String(Unicode.Scalar(_value: _value)).uppercased() }
            var titlecaseMapping: String { return _strCase(String(Unicode.Scalar(_value: _value)), 0, _bytesOf(_value), 2) }
        }
    }
    struct CanonicalCombiningClass: RawRepresentable, Hashable, Comparable {
        let rawValue: UInt8
        init(rawValue: UInt8) { self.rawValue = rawValue }
        static let notReordered = CanonicalCombiningClass(rawValue: 0)
        static func < (a: CanonicalCombiningClass, b: CanonicalCombiningClass) -> Bool { return a.rawValue < b.rawValue }
    }
    enum NumericType { case decimal, digit, numeric }
    enum GeneralCategory {
        case uppercaseLetter, lowercaseLetter, titlecaseLetter, modifierLetter, otherLetter, nonspacingMark, spacingMark, enclosingMark, decimalNumber, letterNumber, otherNumber
        case connectorPunctuation, dashPunctuation, openPunctuation, closePunctuation, initialPunctuation, finalPunctuation, otherPunctuation
        case mathSymbol, currencySymbol, modifierSymbol, otherSymbol, spaceSeparator, lineSeparator, paragraphSeparator, control, format, surrogate, privateUse, unassigned
        init(_number: Int) {
            switch _number {
            case 0: self = .uppercaseLetter
            case 1: self = .lowercaseLetter
            case 2: self = .titlecaseLetter
            case 3: self = .modifierLetter
            case 4: self = .otherLetter
            case 5: self = .nonspacingMark
            case 6: self = .spacingMark
            case 7: self = .enclosingMark
            case 8: self = .decimalNumber
            case 9: self = .letterNumber
            case 10: self = .otherNumber
            case 11: self = .connectorPunctuation
            case 12: self = .dashPunctuation
            case 13: self = .openPunctuation
            case 14: self = .closePunctuation
            case 15: self = .initialPunctuation
            case 16: self = .finalPunctuation
            case 17: self = .otherPunctuation
            case 18: self = .mathSymbol
            case 19: self = .currencySymbol
            case 20: self = .modifierSymbol
            case 21: self = .otherSymbol
            case 22: self = .spaceSeparator
            case 23: self = .lineSeparator
            case 24: self = .paragraphSeparator
            case 25: self = .control
            case 26: self = .format
            case 27: self = .surrogate
            case 28: self = .privateUse
            default: self = .unassigned
            }
        }
    }
}
typealias UnicodeScalar = Unicode.Scalar
typealias UTF8 = Unicode.UTF8
// Whether there was something wrong in it
func transcode<Input: IteratorProtocol, From: UnicodeCodec, To: UnicodeCodec>(_ input: Input, from inputEncoding: From.Type, to outputEncoding: To.Type, stoppingOnError stopOnError: Bool, into processCodeUnit: (To.CodeUnit) -> Void) -> Bool where From.CodeUnit == Input.Element {
    var input = input
    var codec = From()
    var wrong = false
    while true {
        switch codec.decode(&input) {
        case .scalarValue(let one): To.encode(one, into: processCodeUnit)
        case .emptyInput: return wrong
        case .error:
            if stopOnError { return true }
            wrong = true
            To.encode(Unicode.Scalar(_value: 0xFFFD), into: processCodeUnit)
        }
    }
}
typealias UTF16 = Unicode.UTF16
typealias UTF32 = Unicode.UTF32
extension UInt8 {
    init(ascii v: Unicode.Scalar) {
        precondition(v.value < 128, "Code point value does not fit into ASCII")
        self = UInt8(truncatingIfNeeded: v.value)
    }
}
extension UInt32 { init(_ v: Unicode.Scalar) { self = v.value } }
extension Int { init(_ v: Unicode.Scalar) { self = Int(v.value) } }

// ---- text with values in it ----

struct DefaultStringInterpolation: StringInterpolationProtocol, Sendable {
    typealias StringLiteralType = String
    var _text: String
    @inline(__always) init(literalCapacity: Int, interpolationCount: Int) { _text = String() }
    @inline(__always) mutating func appendLiteral(_ literal: String) { _text.append(literal) }
    @inline(__always) mutating func appendInterpolation(_ value: String) { _text.append(value) }
    mutating func appendInterpolation(_ value: Substring) { _text.append(contentsOf: value) }
    mutating func appendInterpolation(_ value: Character) { _text.append(value) }
    mutating func appendInterpolation(_ value: Int) { _text.append(_textOf(Int64(value))) }
    mutating func appendInterpolation<T: TextOutputStreamable & CustomStringConvertible>(_ value: T) { value.write(to: &_text) }
    mutating func appendInterpolation<T: TextOutputStreamable>(_ value: T) { value.write(to: &_text) }
    mutating func appendInterpolation<T: CustomStringConvertible>(_ value: T) { _text.append(value.description) }
    mutating func appendInterpolation<T>(_ value: T) { _print(value, &_text) }
    mutating func appendInterpolation(_ value: Any.Type) { _text.append(_typeName(value, false)) }
    mutating func appendInterpolation<T>(_ value: T?, default text: @autoclosure () -> some StringProtocol) {
        if let one = value { _print(one, &_text) } else { _text.append(text()._whole) }
    }
}

@frozen struct StaticString: ExpressibleByStringLiteral, CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    typealias StringLiteralType = StaticString
    typealias ExtendedGraphemeClusterLiteralType = StaticString
    typealias UnicodeScalarLiteralType = StaticString
    let _text: String
    init(_text: String) { self._text = _text }
    @_native("same") init(stringLiteral value: StaticString)
    init() { _text = "" }
    var description: String { return _text }
    var debugDescription: String { return _quoted(_text) }
    var utf8CodeUnitCount: Int { return _text._count }
    var hasPointerRepresentation: Bool { return true }
    var isASCII: Bool { return _text._isASCII }
    var utf8Start: UnsafePointer<UInt8> { return UnsafePointer(_address: _staticBytes(_text)) }
    func withUTF8Buffer<R>(_ body: (UnsafeBufferPointer<UInt8>) -> R) -> R { return body(UnsafeBufferPointer(start: utf8Start, count: utf8CodeUnitCount)) }
}
// Bytes that stay: a copy made once for each literal
@_native("rt.static_bytes") func _staticBytes(_ text: String) -> Int
