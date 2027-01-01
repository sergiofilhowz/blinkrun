// UTF-8 that is somebody else's, and where the characters in it end.

extension Unicode {
    // Where characters end, for who gets their scalars one by one
    struct _CharacterRecognizer: Equatable, Sendable {
        // So much of the character that the last of them is in
        var _whole = "", _last: Unicode.Scalar = "\0"
        init() {}
        init(first: Unicode.Scalar) { _ = hasBreak(before: first) }
        mutating func hasBreak(before next: Unicode.Scalar) -> Bool {
            defer { _last = next }
            if _last.value < 0x80 && next.value < 0x80 {
                if _last == "\r" && next == "\n" { _whole = "\r\n"; return false }
                _whole = String(next)
                return true
            }
            let longer = _whole + String(next)
            if !_whole.isEmpty && longer.count == 1 { _whole = longer; return false }
            _whole = String(next)
            return true
        }
        // What is known of two without those before them
        static func quickBreak(between leading: Unicode.Scalar, and trailing: Unicode.Scalar) -> Bool? {
            return leading.value < 0x80 && trailing.value < 0x80 ? !(leading == "\r" && trailing == "\n") : nil
        }
        mutating func _firstBreak(inUncheckedUnsafeUTF8Buffer buffer: UnsafeBufferPointer<UInt8>, startingAt start: Int = 0) -> Range<Int>? {
            var i = start
            while i < buffer.count {
                let (next, n) = _scalar(buffer._from + i)
                if hasBreak(before: next) { return i..<(i + n) }
                i += n
            }
            return nil
        }
    }
}

// The scalar that begins at an address, in what is known to be right, and how many bytes it takes
func _scalar(_ at: Int) -> (Unicode.Scalar, Int) {
    func byte(_ k: Int) -> UInt32 { return UInt32(_load(at + k) as UInt8) }
    let first = byte(0)
    if first < 0x80 { return (Unicode.Scalar(_value: first), 1) }
    if first < 0xE0 { return (Unicode.Scalar(_value: (first & 0x1F) << 6 | byte(1) & 0x3F), 2) }
    if first < 0xF0 { return (Unicode.Scalar(_value: (first & 0xF) << 12 | (byte(1) & 0x3F) << 6 | byte(2) & 0x3F), 3) }
    return (Unicode.Scalar(_value: (first & 7) << 18 | (byte(1) & 0x3F) << 12 | (byte(2) & 0x3F) << 6 | byte(3) & 0x3F), 4)
}

extension Unicode.UTF8 {
    @frozen struct ValidationError: Error, Sendable, Hashable, CustomStringConvertible {
        struct Kind: Error, Sendable, Hashable, RawRepresentable, CustomStringConvertible {
            var rawValue: UInt8
            init?(rawValue: UInt8) {
                guard rawValue < 5 else { return nil }
                self.rawValue = rawValue
            }
            static var unexpectedContinuationByte: Kind { return Kind(rawValue: 0)! }
            static var surrogateCodePointByte: Kind { return Kind(rawValue: 1)! }
            static var invalidNonSurrogateCodePointByte: Kind { return Kind(rawValue: 2)! }
            static var overlongEncodingByte: Kind { return Kind(rawValue: 3)! }
            static var truncatedScalar: Kind { return Kind(rawValue: 4)! }
            var description: String {
                return "." + ["unexpectedContinuationByte", "surrogateCodePointByte", "invalidNonSurrogateCodePointByte", "overlongEncodingByte", "truncatedScalar"][Int(rawValue)]
            }
        }
        var kind: Kind
        var byteOffsets: Range<Int>
        init(_ kind: Kind, _ byteOffsets: Range<Int>) {
            precondition(kind == .truncatedScalar ? !byteOffsets.isEmpty && byteOffsets.count < 4 : byteOffsets.count == 1, "Wrong number of bytes")
            self.kind = kind
            self.byteOffsets = byteOffsets
        }
        init(_ kind: Kind, at byteOffset: Int) { self.init(kind, byteOffset..<(byteOffset + 1)) }
        var description: String { return "UTF8.ValidationError(\(kind), \(byteOffsets))" }
    }
    // The first thing that is wrong, in what something is known to be wrong in
    static func _whatIsWrong(_ all: Span<UInt8>) -> ValidationError {
        var i = 0
        while i < all.count {
            let first = all[i]
            if first < 0x80 { i += 1; continue }
            let wants: Int
            switch first {
            case ..<0xC0: return ValidationError(.unexpectedContinuationByte, at: i)
            case 0xC0, 0xC1: return ValidationError(.overlongEncodingByte, at: i)
            case 0xC2...0xDF: wants = 1
            case 0xE0...0xEF: wants = 2
            case 0xF0...0xF4: wants = 3
            default: return ValidationError(.invalidNonSurrogateCodePointByte, at: i)
            }
            var n = 0
            while n < wants && i + 1 + n < all.count && all[i + 1 + n] & 0xC0 == 0x80 {
                if n == 0 {
                    let second = all[i + 1]
                    if first == 0xE0 && second < 0xA0 || first == 0xF0 && second < 0x90 { return ValidationError(.overlongEncodingByte, at: i) }
                    if first == 0xED && second > 0x9F { return ValidationError(.surrogateCodePointByte, at: i) }
                    if first == 0xF4 && second > 0x8F { return ValidationError(.invalidNonSurrogateCodePointByte, at: i) }
                }
                n += 1
            }
            if n < wants { return ValidationError(.truncatedScalar, i..<(i + 1 + n)) }
            i += 1 + n
        }
        fatalError("nothing is wrong")
    }
}

@frozen struct UTF8Span: @unchecked Sendable {
    let span: Span<UInt8>
    var isKnownASCII: Bool
    init(_ span: Span<UInt8>, _ isKnownASCII: Bool) { self.span = span; self.isKnownASCII = isKnownASCII }
    init(unchecked codeUnits: Span<UInt8>, isKnownASCII: Bool = false) { self.init(codeUnits, isKnownASCII) }
    init(validating codeUnits: Span<UInt8>) throws(UTF8.ValidationError) {
        guard _strValid(codeUnits._from, codeUnits.count) else { throw UTF8._whatIsWrong(codeUnits) }
        self.init(codeUnits, false)
        _ = checkForASCII()
    }
    var count: Int { return span.count }
    var isEmpty: Bool { return span.isEmpty }
    var _from: Int { return span._from }
    mutating func checkForASCII() -> Bool {
        if isKnownASCII { return true }
        var i = 0
        while i < count {
            if (_load(_from + i) as UInt8) >= 0x80 { return false }
            i += 1
        }
        isKnownASCII = true
        return true
    }
    func _part(_ from: Int, _ to: Int) -> UTF8Span { return UTF8Span(span.extracting(unchecked: from..<to), isKnownASCII) }
    func bytesEqual(to other: some Sequence<UInt8>) -> Bool { return UnsafeBufferPointer(start: UnsafePointer<UInt8>(_address: _from), count: count).elementsEqual(other) }
    func unicodeScalarsEqual(to other: some Sequence<Unicode.Scalar>) -> Bool { return String(copying: self).unicodeScalars.elementsEqual(other) }
    func charactersEqual(to other: some Sequence<Character>) -> Bool { return String(copying: self).elementsEqual(other) }
    func isCanonicallyEquivalent(to other: UTF8Span) -> Bool { return String(copying: self) == String(copying: other) }
    func canonicallyPrecedes(_ other: UTF8Span) -> Bool { return String(copying: self) < String(copying: other) }
    func makeUnicodeScalarIterator() -> UnicodeScalarIterator { return UnicodeScalarIterator(self) }
    func makeCharacterIterator() -> CharacterIterator { return CharacterIterator(self) }

    @frozen struct UnicodeScalarIterator: @unchecked Sendable {
        let codeUnits: UTF8Span
        private(set) var currentCodeUnitOffset = 0
        init(_ codeUnits: UTF8Span) { self.codeUnits = codeUnits }
        mutating func next() -> Unicode.Scalar? {
            guard currentCodeUnitOffset < codeUnits.count else { return nil }
            let (one, n) = _scalar(codeUnits._from + currentCodeUnitOffset)
            currentCodeUnitOffset += n
            return one
        }
        mutating func previous() -> Unicode.Scalar? { return skipBack() ? _scalar(codeUnits._from + currentCodeUnitOffset).0 : nil }
        mutating func skipForward() -> Bool { return next() != nil }
        mutating func skipForward(by n: Int) -> Int {
            var done = 0
            while done < n && skipForward() { done += 1 }
            return done
        }
        mutating func skipBack() -> Bool {
            guard currentCodeUnitOffset > 0 else { return false }
            reset(roundingBackwardsFrom: currentCodeUnitOffset - 1)
            return true
        }
        mutating func skipBack(by n: Int) -> Int {
            var done = 0
            while done < n && skipBack() { done += 1 }
            return done
        }
        func _isBetween(_ i: Int) -> Bool { return i == codeUnits.count || codeUnits.span[i] & 0xC0 != 0x80 }
        mutating func reset(roundingBackwardsFrom i: Int) {
            currentCodeUnitOffset = i
            while !_isBetween(currentCodeUnitOffset) { currentCodeUnitOffset -= 1 }
        }
        mutating func reset(roundingForwardsFrom i: Int) {
            currentCodeUnitOffset = i
            while !_isBetween(currentCodeUnitOffset) { currentCodeUnitOffset += 1 }
        }
        mutating func reset(toUnchecked i: Int) { currentCodeUnitOffset = i }
        func prefix() -> UTF8Span { return codeUnits._part(0, currentCodeUnitOffset) }
        func suffix() -> UTF8Span { return codeUnits._part(currentCodeUnitOffset, codeUnits.count) }
    }

    @frozen struct CharacterIterator: @unchecked Sendable {
        let codeUnits: UTF8Span
        private(set) var currentCodeUnitOffset = 0
        let _text: String
        init(_ codeUnits: UTF8Span) { self.codeUnits = codeUnits; _text = String(copying: codeUnits) }
        mutating func next() -> Character? {
            let from = currentCodeUnitOffset
            return skipForward() ? Character(_text: _strSlice(_text, from, currentCodeUnitOffset)) : nil
        }
        mutating func previous() -> Character? {
            let to = currentCodeUnitOffset
            return skipBack() ? Character(_text: _strSlice(_text, currentCodeUnitOffset, to)) : nil
        }
        mutating func skipForward() -> Bool {
            guard currentCodeUnitOffset < codeUnits.count else { return false }
            currentCodeUnitOffset = _strNext(_text, currentCodeUnitOffset, codeUnits.count)
            return true
        }
        mutating func skipForward(by n: Int) -> Int {
            var done = 0
            while done < n && skipForward() { done += 1 }
            return done
        }
        mutating func skipBack() -> Bool {
            guard currentCodeUnitOffset > 0 else { return false }
            // From within a scalar too, which is then the last that is looked at
            var to = currentCodeUnitOffset
            while to < codeUnits.count && codeUnits.span[to] & 0xC0 == 0x80 { to += 1 }
            currentCodeUnitOffset = _strPrevious(_text, to, 0)
            return true
        }
        mutating func skipBack(by n: Int) -> Int {
            var done = 0
            while done < n && skipBack() { done += 1 }
            return done
        }
        // Between scalars, as Apple's: that may be within a character.
        func _isBetween(_ i: Int) -> Bool { return i == codeUnits.count || codeUnits.span[i] & 0xC0 != 0x80 }
        mutating func reset(roundingBackwardsFrom i: Int) {
            precondition(i >= 0 && i <= codeUnits.count, "Index out of bounds")
            currentCodeUnitOffset = i
            while !_isBetween(currentCodeUnitOffset) { currentCodeUnitOffset -= 1 }
        }
        mutating func reset(roundingForwardsFrom i: Int) {
            precondition(i >= 0 && i <= codeUnits.count, "Index out of bounds")
            currentCodeUnitOffset = i
            while !_isBetween(currentCodeUnitOffset) { currentCodeUnitOffset += 1 }
        }
        mutating func reset(toUnchecked i: Int) { currentCodeUnitOffset = i }
        func prefix() -> UTF8Span { return codeUnits._part(0, currentCodeUnitOffset) }
        func suffix() -> UTF8Span { return codeUnits._part(currentCodeUnitOffset, codeUnits.count) }
    }
}

// A text of up to 15 bytes is in no place of its own. Each that is asked for one gets one that stays.
var _placesOfSmall: [String: Int] = [:]
func _placeToStay(_ text: String) -> Int {
    let place = _strPlace(text)
    if place != 0 { return place }
    if let known = _placesOfSmall[text] { return known }
    let made = _alloc(16)
    _strCopy(text, 0, text._count, made)
    _placesOfSmall[text] = made
    return made
}
extension String {
    var utf8Span: UTF8Span { return UTF8Span(utf8.span, _isASCII) }
    init(copying codeUnits: UTF8Span) { self = _strMake(codeUnits._from, codeUnits.count) }
    func _withNFCCodeUnits(_ body: (UInt8) throws -> Void) rethrows { for one in _strNormal(self, 0, _count, 0).utf8 { try body(one) } }
}
extension Substring {
    var utf8Span: UTF8Span { return UTF8Span(utf8.span, _base._isASCII) }
    mutating func makeContiguousUTF8() {}
    var isContiguousUTF8: Bool { return true }
}
extension Character { var utf8Span: UTF8Span { return _text.utf8Span } }
extension String.UTF8View {
    var span: Span<UInt8> { return Span(_unchecked: UnsafeRawPointer(_address: _placeToStay(_base) + _from), count: count) }
}
extension Substring.UTF8View {
    var span: Span<UInt8> { return Span(_unchecked: UnsafeRawPointer(_address: _placeToStay(_base) + _from), count: count) }
}

// ---- the nearest place that is between two ----

func _scalarBefore(_ s: String, _ i: String.Index, _ from: Int, _ to: Int) -> String.Index {
    var at = i._at
    while at > from && at < to && s._byte(at) & 0xC0 == 0x80 { at -= 1 }
    return String.Index(_scalar: at)
}
func _scalarAfter(_ s: String, _ i: String.Index, _ from: Int, _ to: Int) -> String.Index {
    var at = i._at + (i._raw & 3 != 0 ? 1 : 0)
    while at > from && at < to && s._byte(at) & 0xC0 == 0x80 { at += 1 }
    return String.Index(_scalar: at)
}
extension StringProtocol {
    func _index(roundingDown i: String.Index) -> String.Index {
        var at = i._at
        while !_strIsBetween(_base, _from, _to, String.Index(_at: at)) { at -= 1 }
        return String.Index(_scalar: at)
    }
    func _index(roundingUp i: String.Index) -> String.Index {
        var at = i._at + (i._raw & 3 != 0 ? 1 : 0)
        while !_strIsBetween(_base, _from, _to, String.Index(_at: at)) { at += 1 }
        return String.Index(_scalar: at)
    }
}

// ---- a scalar's units ----

extension Unicode.Scalar {
    @frozen struct UTF8View: RandomAccessCollection, Sendable {
        let _value: Unicode.Scalar
        var startIndex: Int { return 0 }
        var endIndex: Int { return _bytesOf(_value.value) }
        subscript(position: Int) -> UInt8 { return Array(String(_value).utf8)[position] }
    }
    @frozen struct UTF16View: RandomAccessCollection, Sendable {
        let _value: Unicode.Scalar
        var startIndex: Int { return 0 }
        var endIndex: Int { return _value.value < 0x10000 ? 1 : 2 }
        subscript(position: Int) -> UInt16 {
            precondition(position >= 0 && position < endIndex, "Index out of bounds")
            return endIndex == 1 ? UInt16(_value.value) : position == 0 ? UTF16.leadSurrogate(_value) : UTF16.trailSurrogate(_value)
        }
    }
    var utf8: UTF8View { return UTF8View(_value: self) }
    var utf16: UTF16View { return UTF16View(_value: self) }
}
