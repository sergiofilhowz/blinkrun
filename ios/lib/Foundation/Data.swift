import Darwin

/// Bytes. A slice shares those of what it was cut from and keeps their numbers, so its first isn't 0.
public struct Data: RandomAccessCollection, MutableDataProtocol, ContiguousBytes, Hashable, Codable, CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    public typealias Element = UInt8
    public typealias Index = Int
    public typealias Indices = Range<Int>
    public typealias SubSequence = Data
    public typealias Regions = CollectionOfOne<Data>
    public typealias ReferenceType = NSData

    var held: [UInt8]
    public private(set) var startIndex: Int, endIndex: Int
    /// The number of `held`'s first byte.
    var base: Int
    /// Somebody else's bytes, which stand where they were; `held` is empty then.
    private var outside: Outside?

    private final class Outside {
        let at: UnsafeMutableRawPointer, count: Int, done: Deallocator
        init(_ at: UnsafeMutableRawPointer, _ count: Int, _ done: Deallocator) { (self.at, self.count, self.done) = (at, count, done) }
        deinit {
            switch done {
            case .free: at.deallocate()
            case .unmap, .virtualMemory: munmap(at, count)
            case .none: break
            case .custom(let done): done(at, count)
            }
        }
    }

    init(whole bytes: [UInt8]) { (held, startIndex, endIndex, base) = (bytes, 0, bytes.count, 0) }
    public init() { self.init(whole: []) }
    public init(_ data: Data) { self.init(whole: data.array) }
    public init(_ bytes: [UInt8]) { self.init(whole: bytes) }
    public init<S: Sequence>(_ bytes: S) where S.Element == UInt8 { self.init(whole: (bytes as? Data)?.array ?? Array(bytes)) }
    public init(bytes: [UInt8]) { self.init(whole: bytes) }
    public init<S: Sequence>(bytes: S) where S.Element == UInt8 { self.init(bytes) }
    public init(bytes: UnsafeRawPointer, count: Int) { self.init(whole: Array(UnsafeRawBufferPointer(start: bytes, count: count))) }
    /// They stay where they are, and go back to who gave them when nobody has them any more.
    public init(bytesNoCopy bytes: UnsafeMutableRawPointer, count: Int, deallocator: Deallocator) {
        self.init(whole: [])
        let all = Outside(bytes, count, deallocator)
        if count > 0 { outside = all; endIndex = count }
    }
    public init<T>(buffer: UnsafeBufferPointer<T>) { self.init(whole: Array(UnsafeRawBufferPointer(buffer))) }
    public init<T>(buffer: UnsafeMutableBufferPointer<T>) { self.init(whole: Array(UnsafeRawBufferPointer(buffer))) }
    public init(repeating byte: UInt8, count: Int) { self.init(whole: [UInt8](repeating: byte, count: count)) }
    public init(count: Int) { self.init(repeating: 0, count: count) }
    public init(capacity: Int) { self.init(); held.reserveCapacity(capacity) }
    public init(referencing data: NSData) { self = data.held }

    public enum Deallocator { case free, unmap, virtualMemory, none, custom((UnsafeMutableRawPointer, Int) -> Void) }

    /// Its bytes and none besides.
    var array: [UInt8] { if let outside { return Array(there(outside)) }; return isWhole ? held : Array(held[startIndex - base..<endIndex - base]) }
    private var isWhole: Bool { startIndex == base && endIndex - base == held.count }
    private mutating func own() { if outside != nil || !isWhole { move() } }
    private mutating func move() { held = array; base = startIndex; outside = nil }
    private func there(_ o: Outside) -> UnsafeMutableRawBufferPointer { UnsafeMutableRawBufferPointer(start: o.at + (startIndex - base), count: count) }
    /// Somebody else's bytes may be changed where they are as long as no other Data has them.
    private mutating func mine() -> UnsafeMutableRawBufferPointer? { outside != nil && isKnownUniquelyReferenced(&outside) ? there(outside!) : nil }

    // MARK: As a collection

    public var count: Int {
        get { endIndex - startIndex }
        set { if newValue < count { removeSubrange(startIndex + newValue..<endIndex) } else { append(contentsOf: repeatElement(0, count: newValue - count)) } }
    }
    public var isEmpty: Bool { startIndex == endIndex }
    public var indices: Range<Int> { startIndex..<endIndex }
    public var span: Span<UInt8> { if let outside { return Span(_unsafeElements: there(outside).assumingMemoryBound(to: UInt8.self)) }; return held.span.extracting(startIndex - base..<endIndex - base) }
    public var bytes: RawSpan { span.bytes }
    public var mutableSpan: MutableSpan<UInt8> { mutating get { own(); return held.mutableSpan } }
    public var mutableBytes: MutableRawSpan { mutating get { own(); var all = held.mutableSpan; return all.mutableBytes } }
    public func index(after i: Int) -> Int { i + 1 }
    public func index(before i: Int) -> Int { i - 1 }
    public func index(_ i: Int, offsetBy n: Int) -> Int { i + n }
    public func distance(from a: Int, to b: Int) -> Int { b - a }

    public subscript(i: Int) -> UInt8 {
        get { precondition(i >= startIndex && i < endIndex, "Index out of range"); let k = i - base; return k < held.count ? held[k] : outside!.at.load(fromByteOffset: k, as: UInt8.self) }
        set { precondition(i >= startIndex && i < endIndex, "Index out of range"); if let all = mine() { all[i - startIndex] = newValue; return }; own(); held[i - base] = newValue }
    }
    public subscript(r: Range<Int>) -> Data {
        get {
            precondition(r.lowerBound >= startIndex && r.upperBound <= endIndex, "Range out of bounds")
            var part = self
            (part.startIndex, part.endIndex) = (r.lowerBound, r.upperBound)
            return part
        }
        set { replaceSubrange(r, with: newValue) }
    }
    public subscript<R: RangeExpression>(r: R) -> Data where R.Bound: FixedWidthInteger {
        get { self[place(r)] }
        set { replaceSubrange(place(r), with: newValue) }
    }
    private func place<R: RangeExpression>(_ r: R) -> Range<Int> where R.Bound: FixedWidthInteger {
        let r = r.relative(to: R.Bound(startIndex)..<R.Bound(endIndex))
        return Int(r.lowerBound)..<Int(r.upperBound)
    }

    public struct Iterator: IteratorProtocol, Sendable {
        let held: [UInt8]
        var at: Int
        let end: Int
        public mutating func next() -> UInt8? {
            guard at < end else { return nil }
            defer { at += 1 }
            return held[at]
        }
    }
    public func makeIterator() -> Iterator { outside == nil ? Iterator(held: held, at: startIndex - base, end: endIndex - base) : Iterator(held: array, at: 0, end: count) }

    // MARK: Changing it

    public mutating func reserveCapacity(_ n: Int) { own(); held.reserveCapacity(n) }
    /// What was cut away in front stays there while it is the smaller part, so that a buffer that is read and filled doesn't move at each turn.
    private mutating func open() {
        if outside != nil || endIndex - base != held.count || startIndex - base > held.count / 2 { move() }
    }
    public mutating func append(_ byte: UInt8) { open(); held.append(byte); endIndex += 1 }
    public mutating func append(_ other: Data) {
        open()
        if other.isWhole { held += other.held } else if other.outside != nil { held += other.array } else { held += other.held[other.startIndex - other.base..<other.endIndex - other.base] }
        endIndex = base + held.count
    }
    public mutating func append(_ bytes: UnsafePointer<UInt8>, count: Int) { append(UnsafeBufferPointer(start: bytes, count: count)) }
    public mutating func append<T>(_ buffer: UnsafeBufferPointer<T>) { open(); held.append(contentsOf: UnsafeRawBufferPointer(buffer)); endIndex = base + held.count }
    public mutating func append(contentsOf bytes: [UInt8]) { open(); held += bytes; endIndex = base + held.count }
    public mutating func append<S: Sequence>(contentsOf bytes: S) where S.Element == UInt8 {
        if let data = bytes as? Data { return append(data) }
        open()
        held.append(contentsOf: bytes)
        endIndex = base + held.count
    }
    public mutating func insert(_ byte: UInt8, at i: Int) { replaceSubrange(i..<i, with: CollectionOfOne(byte)) }
    @discardableResult public mutating func remove(at i: Int) -> UInt8 { let byte = self[i]; removeSubrange(i..<i + 1); return byte }
    public mutating func removeSubrange(_ r: Range<Int>) {
        precondition(r.lowerBound >= startIndex && r.upperBound <= endIndex, "Range out of bounds")
        if r.upperBound == endIndex { endIndex = r.lowerBound; return }
        own()
        held.removeSubrange(r.lowerBound - base..<r.upperBound - base)
        endIndex -= r.count
    }
    public mutating func removeAll(keepingCapacity keep: Bool = false) { held.removeAll(keepingCapacity: keep); outside = nil; (startIndex, endIndex, base) = (0, 0, 0) }
    public mutating func replaceSubrange<C: Collection>(_ r: Range<Int>, with bytes: C) where C.Element == UInt8 {
        precondition(r.lowerBound >= startIndex && r.upperBound <= endIndex, "Range out of bounds")
        own()
        held.replaceSubrange(r.lowerBound - base..<r.upperBound - base, with: bytes)
        endIndex = base + held.count
    }
    public mutating func replaceSubrange<T>(_ r: Range<Int>, with buffer: UnsafeBufferPointer<T>) { replaceSubrange(r, with: Array(UnsafeRawBufferPointer(buffer))) }
    public mutating func replaceSubrange(_ r: Range<Int>, with bytes: UnsafeRawPointer, count: Int) { replaceSubrange(r, with: UnsafeRawBufferPointer(start: bytes, count: count)) }
    public mutating func resetBytes(in r: Range<Int>) {
        if r.upperBound > endIndex { count = r.upperBound - startIndex }
        if let all = mine() { for i in r { all[i - startIndex] = 0 }; return }
        own()
        for i in r { held[i - base] = 0 }
    }
    public func subdata(in r: Range<Int>) -> Data { Data(whole: self[r].array) }
    public func advanced(by n: Int) -> Data { precondition(n >= 0 && n <= count, "Range out of bounds"); return Data(whole: self[startIndex + n..<endIndex].array) }

    // MARK: The bytes as memory

    public func withUnsafeBytes<R>(_ f: (UnsafeRawBufferPointer) throws -> R) rethrows -> R {
        if let outside { return try f(UnsafeRawBufferPointer(there(outside))) }
        return try held.withUnsafeBytes { try f(UnsafeRawBufferPointer(rebasing: $0[startIndex - base..<endIndex - base])) }
    }
    public mutating func withUnsafeMutableBytes<R>(_ f: (UnsafeMutableRawBufferPointer) throws -> R) rethrows -> R {
        if let all = mine() { return try f(all) }
        own()
        return try held.withUnsafeMutableBytes(f)
    }
    public func withContiguousStorageIfAvailable<R>(_ f: (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R? { try withUnsafeBytes { try f($0.assumingMemoryBound(to: UInt8.self)) } }
    public func enumerateBytes(_ f: (UnsafeBufferPointer<UInt8>, Int, inout Bool) -> Void) {
        var stop = false
        withUnsafeBytes { f($0.assumingMemoryBound(to: UInt8.self), startIndex, &stop) }
    }
    public func copyBytes(to: UnsafeMutablePointer<UInt8>, count n: Int) { copyBytes(to: to, from: startIndex..<startIndex + Swift.min(n, count)) }
    public func copyBytes(to: UnsafeMutablePointer<UInt8>, from r: Range<Int>) {
        self[r].withUnsafeBytes { if !$0.isEmpty { UnsafeMutableRawPointer(to).copyMemory(from: $0.baseAddress!, byteCount: $0.count) } }
    }
    @discardableResult public func copyBytes<T>(to buffer: UnsafeMutableBufferPointer<T>, from r: Range<Int>? = nil) -> Int {
        let raw = UnsafeMutableRawBufferPointer(buffer), r = r ?? startIndex..<endIndex, n = Swift.min(raw.count, r.count)
        guard n > 0 else { return 0 }
        self[r.lowerBound..<r.lowerBound + n].withUnsafeBytes { raw.copyMemory(from: $0) }
        return n
    }
    public var regions: CollectionOfOne<Data> { CollectionOfOne(self) }

    public static func == (a: Data, b: Data) -> Bool {
        let n = a.count
        return n == b.count && (n == 0 || a.withUnsafeBytes { x in b.withUnsafeBytes { y in sameBytes(x.baseAddress!, y.baseAddress!, n) } })
    }
    /// The first 80 are enough to tell most apart.
    public func hash(into h: inout Hasher) {
        h.combine(count)
        withUnsafeBytes { h.combine(bytes: UnsafeRawBufferPointer(rebasing: $0.prefix(80))) }
    }
    public var description: String { "\(count) bytes" }
    public var debugDescription: String { description }

    public init(from decoder: any Decoder) throws {
        var all = try decoder.unkeyedContainer(), bytes: [UInt8] = []
        if let n = all.count { bytes.reserveCapacity(n) }
        while !all.isAtEnd { bytes.append(try all.decode(UInt8.self)) }
        self.init(whole: bytes)
    }
    public func encode(to encoder: any Encoder) throws { var all = encoder.unkeyedContainer(); try all.encode(contentsOf: array) }

    // MARK: Looking for bytes in it

    public struct SearchOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let backwards = Self(rawValue: 1), anchored = Self(rawValue: 2)
    }
    public func range(of other: Data, options: SearchOptions = [], in r: Range<Int>? = nil) -> Range<Int>? {
        let r = r ?? startIndex..<endIndex, n = other.count
        guard n > 0, r.count >= n else { return nil }
        let at = self[r].withUnsafeBytes { x in
            other.withUnsafeBytes { y in
                let a = x.baseAddress!, b = y.baseAddress!, last = options.contains(.backwards)
                if options.contains(.anchored) { let i = last ? r.count - n : 0; return sameBytes(a + i, b, n) ? i : -1 }
                return _native_find(a, r.count, b, n, last ? 1 : 0)
            }
        }
        return at < 0 ? nil : r.lowerBound + at..<r.lowerBound + at + n
    }
    public func firstIndex(of byte: UInt8) -> Int? { index(of: byte, 0) }
    public func lastIndex(of byte: UInt8) -> Int? { index(of: byte, 1) }
    public func contains(_ byte: UInt8) -> Bool { index(of: byte, 0) != nil }
    private func index(of byte: UInt8, _ how: Int) -> Int? {
        let at = withUnsafeBytes { x in x.isEmpty ? -1 : withUnsafeBytes(of: byte) { _native_find(x.baseAddress!, x.count, $0.baseAddress!, 1, how) } }
        return at < 0 ? nil : startIndex + at
    }
}

func sameBytes(_ a: UnsafeRawPointer, _ b: UnsafeRawPointer, _ n: Int) -> Bool {
    if a == b { return true }
    var i = 0
    while i + 8 <= n { if a.loadUnaligned(fromByteOffset: i, as: UInt64.self) != b.loadUnaligned(fromByteOffset: i, as: UInt64.self) { return false }; i += 8 }
    while i < n { if a.load(fromByteOffset: i, as: UInt8.self) != b.load(fromByteOffset: i, as: UInt8.self) { return false }; i += 1 }
    return true
}

// MARK: Base64

extension Data {
    public struct Base64EncodingOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let lineLength64Characters = Self(rawValue: 1), lineLength76Characters = Self(rawValue: 2), endLineWithCarriageReturn = Self(rawValue: 16), endLineWithLineFeed = Self(rawValue: 32)
        public static let base64URLAlphabet = Self(rawValue: 1 << 6), omitPaddingCharacter = Self(rawValue: 1 << 7)
    }
    public struct Base64DecodingOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let ignoreUnknownCharacters = Self(rawValue: 1)
    }

    private static func digits(_ options: Base64EncodingOptions) -> [UInt8] {
        Array((options.contains(.base64URLAlphabet) ? "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_" : "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/").utf8)
    }
    private func base64Size(_ options: Base64EncodingOptions) -> (all: Int, line: Int, end: [UInt8]) {
        let n = options.contains(.omitPaddingCharacter) ? (count * 4 + 2) / 3 : (count + 2) / 3 * 4
        let line = options.contains(.lineLength64Characters) ? 64 : options.contains(.lineLength76Characters) ? 76 : 0
        guard line > 0, n > 0 else { return (n, 0, []) }
        let end: [UInt8] = options.contains(.endLineWithCarriageReturn) ? options.contains(.endLineWithLineFeed) ? [13, 10] : [13] : options.contains(.endLineWithLineFeed) ? [10] : [13, 10]
        return (n + (n - 1) / line * end.count, line, end)
    }
    @_mayTurn private func base64(_ options: Base64EncodingOptions, _ size: (all: Int, line: Int, end: [UInt8]), into out: UnsafeMutableBufferPointer<UInt8>) {
        let pads = !options.contains(.omitPaddingCharacter)
        Self.digits(options).withUnsafeBufferPointer { digits in
            withUnsafeBytes { x in
                var i = 0, o = 0, left = size.line
                let n = x.count
                if size.line == 0 {
                    // Whole groups in one go: most of any text is this.
                    let to = UnsafeMutableRawPointer(out.baseAddress!), digits = digits.baseAddress!
                    while i + 8 <= n {
                        let v = UInt64(bigEndian: x.loadUnaligned(fromByteOffset: i, as: UInt64.self))
                        var t: UInt64 = 0
                        t = UInt64(digits[Int(v &>> 58)]) | UInt64(digits[Int(v &>> 52 & 63)]) &<< 8 | UInt64(digits[Int(v &>> 46 & 63)]) &<< 16 | UInt64(digits[Int(v &>> 40 & 63)]) &<< 24
                        t |= UInt64(digits[Int(v &>> 34 & 63)]) &<< 32 | UInt64(digits[Int(v &>> 28 & 63)]) &<< 40 | UInt64(digits[Int(v &>> 22 & 63)]) &<< 48 | UInt64(digits[Int(v &>> 16 & 63)]) &<< 56
                        to.storeBytes(of: t, toByteOffset: o, as: UInt64.self)
                        i += 6; o += 8
                    }
                }
                while i < n {
                    if size.line > 0 { if left == 0 { for c in size.end { out[o] = c; o += 1 }; left = size.line }; left -= 4 }
                    let a = Int(x[i]), b = i + 1 < n ? Int(x[i + 1]) : 0, c = i + 2 < n ? Int(x[i + 2]) : 0
                    out[o] = digits[a >> 2]
                    out[o + 1] = digits[(a & 3) << 4 | b >> 4]
                    if i + 2 < n {
                        out[o + 2] = digits[(b & 15) << 2 | c >> 6]
                        out[o + 3] = digits[c & 63]
                    } else {
                        if i + 1 < n { out[o + 2] = digits[(b & 15) << 2] } else if pads { out[o + 2] = 61 }
                        if pads { out[o + 3] = 61 }
                    }
                    i += 3; o += 4
                }
            }
        }
    }
    public func base64EncodedString(options: Base64EncodingOptions = []) -> String {
        let size = base64Size(options)
        return String(unsafeUninitializedCapacity: size.all) { base64(options, size, into: $0); return size.all }
    }
    public func base64EncodedData(options: Base64EncodingOptions = []) -> Data {
        let size = base64Size(options)
        return Data(whole: [UInt8](unsafeUninitializedCapacity: size.all) { base64(options, size, into: $0); $1 = size.all })
    }

    public init?(base64Encoded text: String, options: Base64DecodingOptions = []) {
        var text = text
        guard let bytes = text.withUTF8({ Self.fromBase64($0, options.contains(.ignoreUnknownCharacters)) }) else { return nil }
        self.init(whole: bytes)
    }
    public init?(base64Encoded data: Data, options: Base64DecodingOptions = []) {
        guard let bytes = data.withUnsafeBytes({ Self.fromBase64($0.assumingMemoryBound(to: UInt8.self), options.contains(.ignoreUnknownCharacters)) }) else { return nil }
        self.init(whole: bytes)
    }
    /// What each character stands for: 64 for `=`, 255 for one that isn't of the alphabet.
    private static let values: [UInt8] = {
        var all = [UInt8](repeating: 255, count: 256)
        for (i, c) in digits([]).enumerated() { all[Int(c)] = UInt8(i) }
        all[61] = 64
        return all
    }()
    @_mayTurn private static func fromBase64(_ x: UnsafeBufferPointer<UInt8>, _ lenient: Bool) -> [UInt8]? {
        let n = x.count
        if n > 0, n < 4 { return nil }
        var fine = true
        let out = [UInt8](unsafeUninitializedCapacity: n / 4 * 3 + 3) { out, made in
            values.withUnsafeBufferPointer { values in
                var i = 0, o = 0, bits = 0, have = 0, pads = 0
                // Four at a time while all are of the alphabet.
                if n >= 4 {
                    let from = x.baseAddress!, to = out.baseAddress!, of = values.baseAddress!
                    while i + 4 <= n {
                        let a = of[Int(from[i])], b = of[Int(from[i + 1])], c = of[Int(from[i + 2])], d = of[Int(from[i + 3])]
                        if (a | b | c | d) & 0xC0 != 0 { break }
                        to[o] = a &<< 2 | b &>> 4; to[o + 1] = b &<< 4 | c &>> 2; to[o + 2] = c &<< 6 | d
                        i += 4; o += 3
                    }
                }
                while i < n {
                    let v = values[Int(x[i])]
                    i += 1
                    if v == 255 { if lenient { continue }; fine = false; break }
                    if v == 64 {
                        // After whole groups there may be any number of them; else only where three or four would have been.
                        if have == 0, o > 0 { pads = 4; break }
                        if have + pads < 2 { fine = false; break }
                        pads += 1
                        if have + pads == 4 {
                            if have == 3 { out[o] = UInt8(truncatingIfNeeded: bits >> 10); out[o + 1] = UInt8(truncatingIfNeeded: bits >> 2); o += 2 } else { out[o] = UInt8(truncatingIfNeeded: bits >> 4); o += 1 }
                            (bits, have) = (0, 0)
                            break
                        }
                        continue
                    }
                    if pads > 0 { fine = false; break }
                    bits = bits << 6 | Int(v)
                    have += 1
                    if have == 4 {
                        out[o] = UInt8(truncatingIfNeeded: bits >> 16); out[o + 1] = UInt8(truncatingIfNeeded: bits >> 8); out[o + 2] = UInt8(truncatingIfNeeded: bits)
                        o += 3
                        (bits, have) = (0, 0)
                    }
                }
                // What comes after a group that ended isn't looked at when strangers are let in; else there may only be more of the same.
                while fine, i < n, !lenient || pads == 4 { let v = values[Int(x[i])]; if v != 64, !(lenient && v == 255) { fine = false }; i += 1 }
                if have != 0 { fine = false }
                made = o
            }
        }
        return fine ? out : nil
    }
}

// MARK: What bytes have in common

public protocol ContiguousBytes {
    func withUnsafeBytes<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R
}
extension ContiguousBytes { public func withBytes<R, E: Error>(_ body: (RawSpan) throws(E) -> R) throws(E) -> R { do { return try withUnsafeBytes { try body(RawSpan(_unsafeBytes: $0)) } } catch let e as E { throw e } catch { fatalError() } } }
extension Array: ContiguousBytes where Element == UInt8 {}
extension ArraySlice: ContiguousBytes where Element == UInt8 {}
extension ContiguousArray: ContiguousBytes where Element == UInt8 {}
extension UnsafeRawBufferPointer: ContiguousBytes { public func withUnsafeBytes<R>(_ f: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { try f(self) } }
extension UnsafeMutableRawBufferPointer: ContiguousBytes { public func withUnsafeBytes<R>(_ f: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { try f(UnsafeRawBufferPointer(self)) } }
extension UnsafeBufferPointer: ContiguousBytes where Element == UInt8 { public func withUnsafeBytes<R>(_ f: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { try f(UnsafeRawBufferPointer(self)) } }
extension UnsafeMutableBufferPointer: ContiguousBytes where Element == UInt8 { public func withUnsafeBytes<R>(_ f: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { try f(UnsafeRawBufferPointer(self)) } }
extension CollectionOfOne: ContiguousBytes where Element == UInt8 { public func withUnsafeBytes<R>(_ f: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { try Swift.withUnsafeBytes(of: self[0], f) } }
extension EmptyCollection: ContiguousBytes where Element == UInt8 { public func withUnsafeBytes<R>(_ f: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { try f(UnsafeRawBufferPointer(start: nil, count: 0)) } }
extension Slice: ContiguousBytes where Base: ContiguousBytes {
    public func withUnsafeBytes<R>(_ f: (UnsafeRawBufferPointer) throws -> R) rethrows -> R {
        let from = base.distance(from: base.startIndex, to: startIndex), n = count
        return try base.withUnsafeBytes { try f(UnsafeRawBufferPointer(rebasing: $0[from..<from + n])) }
    }
}

public protocol DataProtocol: RandomAccessCollection where Element == UInt8, SubSequence: DataProtocol {
    associatedtype Regions: BidirectionalCollection where Regions.Element: DataProtocol, Regions.Element: ContiguousBytes, Regions.Element.SubSequence: ContiguousBytes
    var regions: Regions { get }
    func firstRange<D: DataProtocol, R: RangeExpression>(of data: D, in range: R) -> Range<Index>? where R.Bound == Index
    func lastRange<D: DataProtocol, R: RangeExpression>(of data: D, in range: R) -> Range<Index>? where R.Bound == Index
    @discardableResult func copyBytes(to: UnsafeMutableRawBufferPointer, count: Int) -> Int
    @discardableResult func copyBytes<T>(to: UnsafeMutableBufferPointer<T>, count: Int) -> Int
    @discardableResult func copyBytes<R: RangeExpression>(to: UnsafeMutableRawBufferPointer, from: R) -> Int where R.Bound == Index
    @discardableResult func copyBytes<T, R: RangeExpression>(to: UnsafeMutableBufferPointer<T>, from: R) -> Int where R.Bound == Index
}
public protocol MutableDataProtocol: DataProtocol, MutableCollection, RangeReplaceableCollection {
    mutating func resetBytes<R: RangeExpression>(in range: R) where R.Bound == Index
}
extension MutableDataProtocol {
    public mutating func resetBytes<R: RangeExpression>(in range: R) where R.Bound == Index {
        let r = range.relative(to: self)
        replaceSubrange(r, with: repeatElement(0, count: distance(from: r.lowerBound, to: r.upperBound)))
    }
}
extension DataProtocol {
    public func firstRange<D: DataProtocol>(of data: D) -> Range<Index>? { firstRange(of: data, in: startIndex..<endIndex) }
    public func lastRange<D: DataProtocol>(of data: D) -> Range<Index>? { lastRange(of: data, in: startIndex..<endIndex) }
    public func firstRange<D: DataProtocol, R: RangeExpression>(of data: D, in range: R) -> Range<Index>? where R.Bound == Index { find(data, range.relative(to: self), []) }
    public func lastRange<D: DataProtocol, R: RangeExpression>(of data: D, in range: R) -> Range<Index>? where R.Bound == Index { find(data, range.relative(to: self), .backwards) }
    private func find<D: DataProtocol>(_ data: D, _ r: Range<Index>, _ options: Data.SearchOptions) -> Range<Index>? {
        let here = Data(whole: Array(self[r]))
        guard let at = here.range(of: Data(data), options: options) else { return nil }
        return index(r.lowerBound, offsetBy: at.lowerBound)..<index(r.lowerBound, offsetBy: at.upperBound)
    }
    @discardableResult public func copyBytes(to: UnsafeMutableRawBufferPointer) -> Int { copyBytes(to: to, from: startIndex..<endIndex) }
    @discardableResult public func copyBytes<T>(to: UnsafeMutableBufferPointer<T>) -> Int { copyBytes(to: to, from: startIndex..<endIndex) }
    @discardableResult public func copyBytes(to: UnsafeMutableRawBufferPointer, count n: Int) -> Int { copyBytes(to: to, from: startIndex..<(index(startIndex, offsetBy: n, limitedBy: endIndex) ?? endIndex)) }
    @discardableResult public func copyBytes<T>(to: UnsafeMutableBufferPointer<T>, count n: Int) -> Int { copyBytes(to: UnsafeMutableRawBufferPointer(to), count: n) }
    @discardableResult public func copyBytes<R: RangeExpression>(to: UnsafeMutableRawBufferPointer, from: R) -> Int where R.Bound == Index {
        var done = 0
        for region in self[from.relative(to: self)].regions {
            guard done < to.count else { break }
            region.withUnsafeBytes {
                let n = Swift.min($0.count, to.count - done)
                guard n > 0 else { return }
                (to.baseAddress! + done).copyMemory(from: $0.baseAddress!, byteCount: n)
                done += n
            }
        }
        return done
    }
    @discardableResult public func copyBytes<T, R: RangeExpression>(to: UnsafeMutableBufferPointer<T>, from: R) -> Int where R.Bound == Index { copyBytes(to: UnsafeMutableRawBufferPointer(to), from: from) }
}
extension Array: DataProtocol where Element == UInt8 { public var regions: CollectionOfOne<[UInt8]> { CollectionOfOne(self) } }
extension ArraySlice: DataProtocol where Element == UInt8 { public var regions: CollectionOfOne<ArraySlice<UInt8>> { CollectionOfOne(self) } }
extension ContiguousArray: DataProtocol where Element == UInt8 { public var regions: CollectionOfOne<ContiguousArray<UInt8>> { CollectionOfOne(self) } }
extension CollectionOfOne: DataProtocol where Element == UInt8 { public var regions: CollectionOfOne<CollectionOfOne<UInt8>> { CollectionOfOne<CollectionOfOne<UInt8>>(self) } }
extension EmptyCollection: DataProtocol where Element == UInt8 { public var regions: EmptyCollection<EmptyCollection<UInt8>> { EmptyCollection<EmptyCollection<UInt8>>() } }
extension Slice: DataProtocol where Base: DataProtocol {
    public var regions: [Base.Regions.Element.SubSequence] {
        var left = base.distance(from: base.startIndex, to: startIndex), n = count, out: [Base.Regions.Element.SubSequence] = []
        for region in base.regions where n > 0 {
            let here = region.count
            if left >= here { left -= here; continue }
            let take = Swift.min(n, here - left), from = region.index(region.startIndex, offsetBy: left)
            out.append(region[from..<region.index(from, offsetBy: take)])
            (left, n) = (0, n - take)
        }
        return out
    }
}
extension UnsafeRawBufferPointer: DataProtocol { public var regions: CollectionOfOne<UnsafeRawBufferPointer> { CollectionOfOne(self) } }
extension UnsafeBufferPointer: DataProtocol where Element == UInt8 { public var regions: CollectionOfOne<UnsafeBufferPointer<UInt8>> { CollectionOfOne(self) } }
extension Array: MutableDataProtocol where Element == UInt8 {}
extension ArraySlice: MutableDataProtocol where Element == UInt8 {}
extension ContiguousArray: MutableDataProtocol where Element == UInt8 {}

// MARK: Bytes in an object

/// An object's bytes are gone through as those of a Data.
extension NSData: DataProtocol {
    public typealias Index = Int
    public typealias Element = UInt8
    public var startIndex: Int { 0 }
    public var endIndex: Int { length }
    public subscript(i: Int) -> UInt8 { held[held.startIndex + i] }
    public var regions: CollectionOfOne<Data> { CollectionOfOne(held) }
}
open class NSData: NSObject, NSCopying, NSMutableCopying, NSSecureCoding, @unchecked Sendable {
    public typealias ReadingOptions = Data.ReadingOptions
    public typealias WritingOptions = Data.WritingOptions
    public typealias SearchOptions = Data.SearchOptions
    public typealias Base64EncodingOptions = Data.Base64EncodingOptions
    public typealias Base64DecodingOptions = Data.Base64DecodingOptions
    var held: Data

    public override init() { held = Data() }
    public init(data: Data) { held = data }
    public init(bytes: UnsafeRawPointer?, length: Int) { held = bytes.map { Data(bytes: $0, count: length) } ?? Data() }
    public init(bytesNoCopy bytes: UnsafeMutableRawPointer, length: Int, freeWhenDone: Bool = true) { held = Data(bytesNoCopy: bytes, count: length, deallocator: freeWhenDone ? .free : .none) }
    public init(bytesNoCopy bytes: UnsafeMutableRawPointer, length: Int, deallocator: ((UnsafeMutableRawPointer, Int) -> Void)?) { held = Data(bytesNoCopy: bytes, count: length, deallocator: deallocator.map { .custom($0) } ?? .none) }
    public init?(contentsOfFile path: String) { guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)) else { return nil }; held = data }
    public init(contentsOfFile path: String, options: ReadingOptions = []) throws { held = try Data(contentsOf: URL(fileURLWithPath: path), options: options) }
    public init?(contentsOf url: URL) { guard let data = try? Data(contentsOf: url) else { return nil }; held = data }
    public init(contentsOf url: URL, options: ReadingOptions = []) throws { held = try Data(contentsOf: url, options: options) }
    public init?(base64Encoded text: String, options: Base64DecodingOptions = []) { guard let data = Data(base64Encoded: text, options: options) else { return nil }; held = data }
    public init?(base64Encoded bytes: Data, options: Base64DecodingOptions = []) { guard let data = Data(base64Encoded: bytes, options: options) else { return nil }; held = data }
    public required init?(coder: NSCoder) { guard let data = coder.decodeBytes("NS.data") ?? coder.decodeBytes("NS.bytes") else { return nil }; held = data }
    public func encode(with coder: NSCoder) { coder.encodeBytes(held, "NS.data") }
    public static var supportsSecureCoding: Bool { true }

    open var length: Int { get { held.count } set { unready("the length of an NSData that doesn't change") } }
    /// Good for as long as the object is there and doesn't change.
    open var bytes: UnsafeRawPointer { held.withUnsafeBytes { $0.baseAddress } ?? UnsafeRawPointer(bitPattern: 1)! }
    public func copy(with zone: NSZone? = nil) -> Any { type(of: self) == NSData.self ? self : NSData(data: held) }
    public func mutableCopy(with zone: NSZone? = nil) -> Any { NSMutableData(data: held) }
    open func subdata(with r: NSRange) -> Data { held.subdata(in: held.startIndex + r.location..<held.startIndex + r.upperBound) }
    open func getBytes(_ to: UnsafeMutableRawPointer, length: Int) { held.copyBytes(to: UnsafeMutableRawBufferPointer(start: to, count: length), count: length) }
    open func getBytes(_ to: UnsafeMutableRawPointer, range r: NSRange) { held[held.startIndex + r.location..<held.startIndex + r.upperBound].copyBytes(to: UnsafeMutableRawBufferPointer(start: to, count: r.length), count: r.length) }
    open func isEqual(to other: Data) -> Bool { held == other }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSData)?.held == held || o as? Data == held }
    open override var hash: Int { held.hashValue }
    open override var description: String {
        let n = held.count
        if n > 24 { return "{length = \(n), bytes = 0x\(Self.fours(Self.hex(held.prefix(16)))) ... \(Self.fours(Self.hex(held.suffix(8)))) }" }
        return "{length = \(n), bytes = 0x\(Self.hex(held))}"
    }
    open override var debugDescription: String { "<\(Self.fours(Self.hex(held)))>" }
    private static func hex(_ part: Data) -> String { let digits = Array("0123456789abcdef".utf8); return String(decoding: part.flatMap { [digits[Int($0 >> 4)], digits[Int($0 & 15)]] }, as: UTF8.self) }
    private static func fours(_ s: String) -> String { var out = "", n = 0; for c in s { if n == 8 { out += " "; n = 0 }; out.append(c); n += 1 }; return out }
    open func range(of other: Data, options: SearchOptions = [], in r: NSRange) -> NSRange {
        held.range(of: other, options: options, in: held.startIndex + r.location..<held.startIndex + r.upperBound).map { NSRange(location: $0.lowerBound - held.startIndex, length: $0.count) } ?? NSRange(location: NSNotFound, length: 0)
    }
    open func base64EncodedString(options: Base64EncodingOptions = []) -> String { held.base64EncodedString(options: options) }
    open func base64EncodedData(options: Base64EncodingOptions = []) -> Data { held.base64EncodedData(options: options) }
    @discardableResult open func write(toFile path: String, atomically: Bool) -> Bool { (try? held.write(to: URL(fileURLWithPath: path), options: atomically ? .atomic : [])) != nil }
    @discardableResult open func write(to url: URL, atomically: Bool) -> Bool { (try? held.write(to: url, options: atomically ? .atomic : [])) != nil }
    open func write(toFile path: String, options: WritingOptions = []) throws { try held.write(to: URL(fileURLWithPath: path), options: options) }
    open func write(to url: URL, options: WritingOptions = []) throws { try held.write(to: url, options: options) }
}

open class NSMutableData: NSData, @unchecked Sendable {
    public override init() { super.init() }
    public override init(data: Data) { super.init(data: data) }
    public override init(bytes: UnsafeRawPointer?, length: Int) { super.init(bytes: bytes, length: length) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public init?(capacity: Int) { super.init(data: Data(capacity: capacity)) }
    public init?(length: Int) { super.init(data: Data(count: length)) }
    public convenience override init?(contentsOfFile path: String) { guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)) else { return nil }; self.init(data: data) }
    public convenience override init?(contentsOf url: URL) { guard let data = try? Data(contentsOf: url) else { return nil }; self.init(data: data) }

    open override var length: Int { get { held.count } set { held.count = newValue } }
    open var mutableBytes: UnsafeMutableRawPointer { held.withUnsafeMutableBytes { $0.baseAddress } ?? UnsafeMutableRawPointer(bitPattern: 1)! }
    open override func copy(with zone: NSZone? = nil) -> Any { NSData(data: held) }
    open func append(_ data: Data) { held.append(data) }
    open func append(_ bytes: UnsafeRawPointer, length: Int) { held.append(contentsOf: UnsafeRawBufferPointer(start: bytes, count: length)) }
    open func increaseLength(by n: Int) { held.count += n }
    open func setData(_ data: Data) { held = data }
    private func place(_ r: NSRange) -> Range<Int> { held.startIndex + r.location..<held.startIndex + r.upperBound }
    open func resetBytes(in r: NSRange) { held.resetBytes(in: place(r)) }
    open func replaceBytes(in r: NSRange, withBytes bytes: UnsafeRawPointer) { replaceBytes(in: r, withBytes: bytes, length: r.length) }
    open func replaceBytes(in r: NSRange, withBytes bytes: UnsafeRawPointer?, length: Int) {
        if r.upperBound > held.count { held.count = r.upperBound }
        held.replaceSubrange(place(r), with: UnsafeRawBufferPointer(start: bytes, count: length))
    }
}
/// Bytes that may go once nobody uses them: whoever made them does, until they say that they have ended.
open class NSPurgeableData: NSMutableData, NSDiscardableContent, @unchecked Sendable {
    private var uses = 1, gone = false
    open func beginContentAccess() -> Bool { if gone { return false }; uses += 1; return true }
    open func endContentAccess() { precondition(uses > 0, "-[NSPurgeableData endContentAccess] more often than -beginContentAccess"); uses -= 1 }
    open func discardContentIfPossible() { if uses == 0 { gone = true; held = Data() } }
    /// Nobody looks into it who didn't say so.
    private func look(_ what: String) { if uses == 0 { _raise(.genericException, "*** -[NSPurgeableData \(what)]: <NSPurgeableData: \(ObjectBox.at(self))> accessed outside successful -beginContentAccess and -endContentAccess calls.") } }
    open override var length: Int { get { look("length"); return super.length } set { look("length"); super.length = newValue } }
    open override var bytes: UnsafeRawPointer { look("bytes"); return super.bytes }
    open override var mutableBytes: UnsafeMutableRawPointer { look("mutableBytes"); return super.mutableBytes }
    open override func copy(with zone: NSZone? = nil) -> Any { look("bytes"); return super.copy(with: zone) }
    open override func isEqual(_ o: Any?) -> Bool { look("length"); return super.isEqual(o) }
    open override func append(_ data: Data) { look("length"); super.append(data) }
    open override func append(_ bytes: UnsafeRawPointer, length: Int) { look("length"); super.append(bytes, length: length) }
    open func isContentDiscarded() -> Bool { gone }
}
