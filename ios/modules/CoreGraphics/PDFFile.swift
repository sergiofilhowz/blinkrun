import Foundation
import Native

// A file of PDF: the things in it, each read when somebody asks for it. What draws one is in PDFDrawing.swift, what an app asks in C in PDFKeys.swift.

/// What a thing in a file is. Dictionaries, lists and streams are shared, as somebody may change them (PDFKit does).
@_spi(Modules) public indirect enum PDFThing {
    case null, yes(Bool), whole(Int), real(CGFloat), name(String), text([UInt8]), list(PDFList), dict(PDFDict), stream(PDFStream), ref(Int, Int)
}
@_spi(Modules) public final class PDFList { public var items: [PDFThing]; public init(_ i: [PDFThing] = []) { items = i } }
@_spi(Modules) public final class PDFDict {
    public var all: [String: PDFThing], file: PDFFile?
    public init(_ a: [String: PDFThing] = [:], _ f: PDFFile? = nil) { (all, file) = (a, f) }
    /// What a key stands for, wherever in the file that is.
    public subscript(_ k: String) -> PDFThing? { get { all[k].flatMap { file?.real($0) ?? PDFFile.bare($0) } } set { all[k] = newValue } }
    public func number(_ k: String) -> CGFloat? { self[k]?.number }
    public func whole(_ k: String) -> Int? { self[k]?.whole }
    public func name(_ k: String) -> String? { self[k]?.name }
    public func bool(_ k: String) -> Bool? { if case .yes(let y)? = self[k] { y } else { nil } }
    /// A dictionary, or that of a stream.
    public func dict(_ k: String) -> PDFDict? { self[k]?.dict }
    public func stream(_ k: String) -> PDFStream? { if case .stream(let s)? = self[k] { s } else { nil } }
    public func list(_ k: String) -> [PDFThing]? { if case .list(let l)? = self[k] { l.items.map { file?.real($0) ?? PDFFile.bare($0) ?? .null } } else { nil } }
    public func numbers(_ k: String) -> [CGFloat]? { list(k)?.compactMap(\.number) }
    public func wholes(_ k: String) -> [Int]? { list(k)?.compactMap(\.whole) }
    public func text(_ k: String) -> String? { if case .text(let b)? = self[k] { PDFFile.words(b) } else { nil } }
    /// Four numbers as a room, whichever corners they are.
    public func box(_ k: String) -> CGRect? { numbers(k).flatMap { $0.count == 4 ? CGRect(x: min($0[0], $0[2]), y: min($0[1], $0[3]), width: abs($0[2] - $0[0]), height: abs($0[3] - $0[1])) : nil } }
    public func matrix(_ k: String) -> CGAffineTransform? { numbers(k).flatMap { $0.count == 6 ? CGAffineTransform(a: $0[0], b: $0[1], c: $0[2], d: $0[3], tx: $0[4], ty: $0[5]) : nil } }
}
@_spi(Modules) public final class PDFStream {
    public let dict: PDFDict
    /// Where its bytes lie in the file, or the bytes themselves of one that was made here.
    let place: Range<Int>?, own: [UInt8]?, lock: (Int, Int)?
    init(_ d: PDFDict, _ p: Range<Int>, lock: (Int, Int)?) { (dict, place, own, self.lock) = (d, p, nil, lock) }
    public init(_ d: PDFDict, bytes: [UInt8]) { (dict, place, own, lock) = (d, nil, bytes, nil) }
    /// As they lie there, without the lock of the file.
    public var packed: [UInt8] {
        if let own { return own }
        guard let f = dict.file, let place else { return [] }
        let b = Array(UnsafeBufferPointer(start: f.bytes.at + place.lowerBound, count: place.count))
        return lock.flatMap { f.key?.open(b, $0.0, $0.1, words: false) } ?? b
    }
    private var kept: (bytes: [UInt8], kind: CGPDFDataFormat)??
    /// What it says once every filter is undone, but for those that make a picture: the kind then says which.
    public var content: (bytes: [UInt8], kind: CGPDFDataFormat)? {
        if let kept { return kept }
        let c = PDFFilters.undo(packed, dict)
        if let c, c.bytes.count < 1 << 20 { kept = .some(c) }
        return c
    }
    public var bytes: [UInt8]? { content.flatMap { $0.kind == .raw ? $0.bytes : nil } }
}
extension PDFThing {
    public var number: CGFloat? { switch self { case .whole(let n): CGFloat(n); case .real(let n): n; default: nil } }
    public var whole: Int? { switch self { case .whole(let n): n; case .real(let n): n.isFinite && abs(n) < 1e15 ? Int(n) : nil; default: nil } }
    public var name: String? { if case .name(let n) = self { n } else { nil } }
    public var dict: PDFDict? { switch self { case .dict(let d): d; case .stream(let s): s.dict; default: nil } }
    public var list: PDFList? { if case .list(let l) = self { l } else { nil } }
    /// The number of what it refers to.
    public var id: Int? { if case .ref(let n, _) = self { n } else { nil } }
    public static func numbers(_ n: [CGFloat]) -> PDFThing { .list(PDFList(n.map { .real($0) })) }
    public static func box(_ r: CGRect) -> PDFThing { .numbers([r.minX, r.minY, r.maxX, r.maxY]) }
    public static func words(_ s: String) -> PDFThing { .text(s.utf8.allSatisfy { $0 < 128 } ? Array(s.utf8) : [0xFE, 0xFF] + s.utf16.flatMap { [UInt8($0 >> 8), UInt8($0 & 255)] }) }
}

/// Bytes that somebody keeps, at one place as long as this is there.
final class PDFBytes: @unchecked Sendable {
    let at: UnsafePointer<UInt8>, count: Int
    private let data: NSData
    init(_ d: Data) { data = d as NSData; count = data.length; at = count == 0 ? UnsafePointer(UnsafeMutablePointer<UInt8>.allocate(capacity: 1)) : data.bytes.assumingMemoryBound(to: UInt8.self) }
}

/// Reads things one after the other, out of a file or of what a stream says.
struct PDFReader {
    let bytes: PDFBytes, end: Int
    var at: Int
    unowned(unsafe) let file: PDFFile?
    /// The thing that is read, by which the words in it are locked.
    var owner: (Int, Int)?
    init(_ b: PDFBytes, at: Int = 0, file: PDFFile?) { (bytes, self.at, end, self.file) = (b, at, b.count, file) }

    @inline(__always) private func b(_ i: Int) -> UInt8 { bytes.at[i] }
    /// 1 what stands between words, 2 what ends one, 3 a digit.
    private static let kinds: [UInt8] = { var k = [UInt8](repeating: 0, count: 256); for c in [0, 9, 10, 12, 13, 32] { k[c] = 1 }; for c in "()<>[]{}/%".utf8 { k[Int(c)] = 2 }; for c in 48...57 { k[c] = 3 }; return k }()
    mutating func space() {
        while at < end {
            let c = b(at)
            if c == 37 { while at < end, b(at) != 10, b(at) != 13 { at += 1 } } else if Self.kinds[Int(c)] == 1 { at += 1 } else { return }
        }
    }
    /// A word that is no thing, as `obj` and the operators of a page.
    enum Said { case thing(PDFThing), word(String), end }
    mutating func next(deep: Int = 0) -> Said {
        space()
        guard at < end else { return .end }
        let c = b(at)
        switch c {
        case 47: return .thing(.name(name()))
        case 40: return .thing(.text(opened(words())))
        case 91:
            at += 1
            var all: [PDFThing] = []
            while deep < 200 {
                space()
                guard at < end else { break }
                if b(at) == 93 { at += 1; break }
                switch next(deep: deep + 1) { case .thing(let t): all.append(t); case .word(let w): if w == "endobj" || w == "endstream" { return .thing(.list(PDFList(all))) }; case .end: return .thing(.list(PDFList(all))) }
            }
            return .thing(.list(PDFList(all)))
        case 60 where at + 1 < end && b(at + 1) == 60:
            at += 2
            let d = PDFDict([:], file)
            while deep < 200 {
                space()
                guard at < end else { break }
                if b(at) == 62 { at += at + 1 < end && b(at + 1) == 62 ? 2 : 1; break }
                guard b(at) == 47 else { if case .word(let w) = next(deep: deep + 1), w == "endobj" || w == "stream" { at -= w.utf8.count; break }; if at >= end { break }; continue }
                let k = name()
                space()
                if at < end, b(at) == 62 { continue }
                if case .thing(let v) = next(deep: deep + 1) { if case .null = v { continue }; d.all[k] = v }
            }
            return .thing(.dict(d))
        case 60:
            at += 1
            var out: [UInt8] = [], half: UInt8?
            while at < end, b(at) != 62 { if let v = Self.hex(b(at)) { if let h = half { out.append(h << 4 | v); half = nil } else { half = v } }; at += 1 }
            at += 1
            if let half { out.append(half << 4) }
            return .thing(.text(opened(out)))
        case 41, 62, 93, 123, 125: at += 1; return .word(String(UnicodeScalar(c)))
        default: break
        }
        if Self.kinds[Int(c)] == 3 || c == 43 || c == 45 || c == 46, let n = number() {
            // `3 0 R` is another thing of the file.
            guard file != nil, case .whole(let id) = n, id >= 0 else { return .thing(n) }
            let was = at
            space()
            if at < end, Self.kinds[Int(b(at))] == 3, case .whole(let g)? = number() { space(); if at < end, b(at) == 82, at + 1 >= end || Self.kinds[Int(b(at + 1))] == 1 || Self.kinds[Int(b(at + 1))] == 2 { at += 1; return .thing(.ref(id, g)) } }
            at = was
            return .thing(n)
        }
        let from = at
        while at < end, Self.kinds[Int(b(at))] != 1, Self.kinds[Int(b(at))] != 2 { at += 1 }
        let w = String(decoding: UnsafeBufferPointer(start: bytes.at + from, count: at - from), as: UTF8.self)
        switch w { case "true": return .thing(.yes(true)); case "false": return .thing(.yes(false)); case "null": return .thing(.null); default: return .word(w) }
    }
    mutating func thing() -> PDFThing? { if case .thing(let t) = next() { t } else { nil } }
    static func hex(_ c: UInt8) -> UInt8? { switch c { case 48...57: c - 48; case 65...70: c - 55; case 97...102: c - 87; default: nil } }
    private func opened(_ s: [UInt8]) -> [UInt8] { if let owner, let k = file?.key { k.open(s, owner.0, owner.1, words: true) ?? s } else { s } }
    private mutating func name() -> String {
        at += 1
        let from = at
        var plain = true
        while at < end, Self.kinds[Int(b(at))] != 1, Self.kinds[Int(b(at))] != 2 { if b(at) == 35 { plain = false }; at += 1 }
        let all = UnsafeBufferPointer(start: bytes.at + from, count: at - from)
        if plain { return String(decoding: all, as: UTF8.self) }
        var out: [UInt8] = [], i = 0
        while i < all.count { if all[i] == 35, i + 2 < all.count, let h = Self.hex(all[i + 1]), let l = Self.hex(all[i + 2]) { out.append(h << 4 | l); i += 3 } else { out.append(all[i]); i += 1 } }
        return String(decoding: out, as: UTF8.self)
    }
    private mutating func words() -> [UInt8] {
        at += 1
        var depth = 1, s: [UInt8] = []
        while at < end {
            var c = b(at)
            at += 1
            if c == 40 { depth += 1 } else if c == 41 { depth -= 1; if depth == 0 { break } }
            else if c == 13 { if at < end, b(at) == 10 { at += 1 }; c = 10 }
            else if c == 92, at < end {
                c = b(at)
                at += 1
                switch c {
                case 110: c = 10
                case 114: c = 13
                case 116: c = 9
                case 98: c = 8
                case 102: c = 12
                case 13: if at < end, b(at) == 10 { at += 1 }; continue
                case 10: continue
                case 48...55: var v = Int(c) - 48, n = 1; while n < 3, at < end, b(at) >= 48, b(at) <= 55 { v = v * 8 + Int(b(at)) - 48; at += 1; n += 1 }; c = UInt8(truncatingIfNeeded: v)
                default: break
                }
            }
            s.append(c)
        }
        return s
    }
    /// A number; nil, with nothing read, when it isn't one.
    private mutating func number() -> PDFThing? {
        let from = at
        var n = 0, digits = 0, minus = false, scale = 0, lost = 0
        if b(at) == 43 || b(at) == 45 { minus = b(at) == 45; at += 1; while at < end, b(at) == 45 { at += 1 } }
        while at < end, Self.kinds[Int(b(at))] == 3 { if digits < 17 { n = n * 10 + Int(b(at)) - 48 } else { lost += 1 }; digits += 1; at += 1 }
        var real = false
        if at < end, b(at) == 46 {
            real = true
            at += 1
            while at < end, Self.kinds[Int(b(at))] == 3 || b(at) == 45 { if b(at) == 45 { break }; if digits < 17 { n = n * 10 + Int(b(at)) - 48; scale += 1 }; digits += 1; at += 1 }
        }
        guard digits > 0 || real, at >= end || Self.kinds[Int(b(at))] != 0 || b(at) == 45 else { at = from; return nil }
        if !real, lost == 0 { return .whole(minus ? -n : n) }
        var v = Double(n)
        for _ in 0..<lost { v *= 10 }
        v /= Self.tens[scale]
        return .real(CGFloat(minus ? -v : v))
    }
    private static let tens: [Double] = (0..<19).map { var x = 1.0; for _ in 0..<$0 { x *= 10 }; return x }
    /// The next place of a word, or nil.
    func find(_ w: StaticString, from: Int, to: Int? = nil) -> Int? {
        let n = w.utf8CodeUnitCount, p = w.utf8Start, last = min(end, to ?? end) - n
        var i = from
        while i <= last { if b(i) == p[0], memcmp(bytes.at + i, p, n) == 0 { return i }; i += 1 }
        return nil
    }
}

@_spi(Modules) public final class PDFFile: @unchecked Sendable {
    let bytes: PDFBytes
    private enum Place { case at(Int), within(Int, Int) }
    private var places: [Int: Place] = [:], known: [Int: PDFThing] = [:], busy: Set<Int> = [], packs: [Int: (PDFReader, [Int: Int])] = [:]
    public private(set) var trailer = PDFDict(), version = (1, 4)
    /// What opens a file that is locked, and whether it has been opened.
    var key: PDFKey?
    public private(set) var isLocked = false
    private let lock = NSRecursiveLock()
    private var mended = false

    public init?(_ d: Data) {
        bytes = PDFBytes(d)
        let r = PDFReader(bytes, file: nil)
        guard let head = r.find("%PDF-", from: 0, to: 1024) else { return nil }
        var n = PDFReader(bytes, at: head + 5, file: nil)
        if let v = n.thing()?.number { version = (Int(v), Int((v * 10).rounded()) % 10) }
        // The last place where a table is said to be; a file without a good one is read through.
        var last: Int?, from = max(0, bytes.count - 2048)
        while let p = r.find("startxref", from: from) { last = p; from = p + 9 }
        if let last { var n = PDFReader(bytes, at: last + 9, file: nil); if let at = n.thing()?.whole { table(at + head) ; if places.isEmpty, head > 0 { table(at) } } }
        if root == nil { mend() }
        guard let root else { return nil }
        if let v = root.name("Version").flatMap(Double.init) { version = (Int(v), Int((v * 10).rounded()) % 10) }
        if let e = trailer.dict("Encrypt") { key = PDFKey(e, trailer); known = [:]; packs = [:]; isLocked = key?.unlock([]) != true }
    }
    public var isEncrypted: Bool { trailer.all["Encrypt"] != nil }
    public func unlock(_ word: String) -> Bool {
        guard isLocked else { return true }
        guard key?.unlock(Array(word.utf8)) == true else { return false }
        (isLocked, known, packs) = (false, [:], [:])
        return true
    }
    public var permissions: Int? { trailer.dict("Encrypt")?.whole("P") }
    public var isOwner: Bool { key?.isOwner ?? true }
    public var root: PDFDict? { trailer.dict("Root").flatMap { $0.all["Pages"] == nil ? nil : $0 } }

    // MARK: Where things are

    private func table(_ first: Int) {
        var at = first, seen: Set<Int> = [], newest: PDFDict?
        while at >= 0, at < bytes.count, seen.insert(at).inserted {
            var r = PDFReader(bytes, at: at, file: self)
            r.space()
            let here = r.at
            var d: PDFDict?
            if here + 4 <= bytes.count, r.find("xref", from: here, to: here + 4) != nil {
                r.at = here + 4
                while true {
                    guard case .thing(let a) = r.next(), let from = a.whole, let count = r.thing()?.whole else { break }
                    for id in from..<(from + max(0, min(count, bytes.count / 18))) {
                        guard let p = r.thing()?.whole, r.thing() != nil, case .word(let w) = r.next() else { break }
                        if w == "n", p > 0, places[id] == nil { places[id] = .at(p) }
                    }
                }
                d = r.thing()?.dict
                if let d, let more = d.all["XRefStm"]?.whole, let s = section(more) { d.all["Prev"] = d.all["Prev"] ?? s.all["Prev"] }
            } else { d = section(here) }
            guard let d else { break }
            if newest == nil { newest = d }
            at = d.all["Prev"]?.whole ?? -1
        }
        if let newest { trailer = newest }
    }
    /// A table that is a stream: kinds and places as numbers of fixed widths.
    private func section(_ at: Int) -> PDFDict? {
        guard let (_, t) = read(at, locked: false), case .stream(let s) = t, s.dict.name("Type") == "XRef", let b = s.bytes, let w = s.dict.wholes("W"), w.count >= 3, w.allSatisfy({ $0 >= 0 && $0 < 9 }) else { return nil }
        let size = s.dict.whole("Size") ?? 0, index = s.dict.wholes("Index") ?? [0, size], row = w.reduce(0, +)
        var i = 0
        func field(_ n: Int, _ usual: Int) -> Int { if n == 0 { return usual }; var v = 0; for _ in 0..<n { v = v << 8 | Int(b[i]); i += 1 }; return v }
        for k in stride(from: 0, to: index.count - 1, by: 2) {
            for id in index[k]..<(index[k] + max(0, index[k + 1])) {
                guard i + row <= b.count else { return s.dict }
                let kind = field(w[0], 1), x = field(w[1], 0), y = field(w[2], 0)
                if places[id] == nil { if kind == 1 { places[id] = .at(x) } else if kind == 2 { places[id] = .within(x, y) } }
            }
        }
        return s.dict
    }
    /// Reads the file through for what its tables don't say, or say wrong.
    private func mend() {
        guard !mended else { return }
        mended = true
        (places, known, packs) = ([:], [:], [:])
        let r = PDFReader(bytes, file: nil)
        func digit(_ i: Int) -> Bool { i >= 0 && bytes.at[i] >= 48 && bytes.at[i] <= 57 }
        func blank(_ i: Int) -> Bool { i >= 0 && [32, 10, 13, 9, 0].contains(bytes.at[i]) }
        var from = 0, inside: [Int] = [], root: PDFThing?
        while let p = r.find("obj", from: from) {
            from = p + 3
            var k = p - 1
            while blank(k) { k -= 1 }
            guard digit(k) else { continue }
            while digit(k) { k -= 1 }
            guard blank(k) else { continue }
            while blank(k) { k -= 1 }
            guard digit(k) else { continue }
            while digit(k) { k -= 1 }
            var n = PDFReader(bytes, at: k + 1, file: nil)
            guard let id = n.thing()?.whole else { continue }
            places[id] = .at(k + 1)
            inside.append(id)
        }
        from = 0
        var d = PDFDict([:], self)
        while let p = r.find("trailer", from: from) { from = p + 7; var n = PDFReader(bytes, at: from, file: self); if let t = n.thing()?.dict { for (k, v) in t.all { d.all[k] = v } } }
        for id in Set(inside) {
            guard case .at(let at)? = places[id], let (_, t) = read(at, locked: false), let one = t.dict else { continue }
            switch one.all["Type"]?.name {
            case "Catalog"?: if one.all["Pages"] != nil { root = .ref(id, 0) }
            case "XRef"?: if d.all["Root"] == nil { d = PDFDict(one.all, self) }
            case "ObjStm"?: if case .stream(let s) = t, let (_, all) = pack(s) { for (k, i) in all where places[i] == nil { places[i] = .within(id, k) } }
            default: break
            }
        }
        if let root, d.dict("Root")?.all["Pages"] == nil { d.all["Root"] = root }
        trailer = d
        if self.root == nil { for id in places.keys.sorted() { if case .dict(let c)? = real(.ref(id, 0)), c.all["Type"]?.name == "Catalog", c.all["Pages"] != nil { d.all["Root"] = .ref(id, 0) } } }
    }
    /// The thing that begins at a place, with its number.
    private func read(_ at: Int, locked: Bool = true) -> ((Int, Int), PDFThing)? {
        guard at >= 0, at < bytes.count else { return nil }
        var r = PDFReader(bytes, at: at, file: nil)
        guard case .thing(let a) = r.next(), let id = a.whole, let g = r.thing()?.whole, case .word(let w) = r.next(), w.hasPrefix("obj") else { return nil }
        if w.utf8.count > 3 { r.at -= w.utf8.count - 3 }
        var n = PDFReader(bytes, at: r.at, file: self)
        if locked, key != nil { n.owner = (id, g) }
        guard let t = n.thing() else { return ((id, g), .null) }
        guard case .dict(let d) = t else { return ((id, g), t) }
        n.space()
        guard n.at + 6 <= bytes.count, n.find("stream", from: n.at, to: n.at + 6) != nil else { return ((id, g), t) }
        n.at += 6
        if n.at < bytes.count, bytes.at[n.at] == 13 { n.at += 1 }
        if n.at < bytes.count, bytes.at[n.at] == 10 { n.at += 1 }
        let from = n.at
        var to = from + max(0, d.whole("Length") ?? 0), ends = PDFReader(bytes, at: min(to, bytes.count), file: nil)
        // A length that isn't true: it goes to where it says that it ends.
        ends.space()
        if d.whole("Length") == nil || to > bytes.count || ends.find("endstream", from: ends.at, to: ends.at + 9) == nil {
            to = n.find("endstream", from: from) ?? n.find("endobj", from: from) ?? bytes.count
            if to > from, bytes.at[to - 1] == 10 { to -= 1 }
            if to > from, bytes.at[to - 1] == 13 { to -= 1 }
        }
        let open = d.all["Type"]?.name == "XRef" || key?.leavesAlone(d) == true
        return ((id, g), .stream(PDFStream(d, from..<to, lock: locked && key != nil && !open ? (id, g) : nil)))
    }
    private func pack(_ s: PDFStream) -> (PDFReader, [Int: Int])? {
        guard let b = s.bytes, let n = s.dict.whole("N"), let first = s.dict.whole("First") else { return nil }
        let all = PDFBytes(Data(b))
        var heads = PDFReader(all, file: nil), ids: [Int: Int] = [:]
        offsets[ObjectIdentifier(all)] = (0..<max(0, min(n, b.count))).map { k in let id = heads.thing()?.whole ?? -1, at = heads.thing()?.whole ?? 0; ids[k] = id; return first + at }
        return (PDFReader(all, file: self), ids)
    }
    private var offsets: [ObjectIdentifier: [Int]] = [:]
    public static func bare(_ t: PDFThing) -> PDFThing? { if case .ref = t { nil } else { t } }
    /// What a reference stands for; anything else is itself.
    public func real(_ t: PDFThing?) -> PDFThing? {
        guard case .ref(let id, _)? = t else { return t }
        return lock.withLock {
            if let k = known[id] { return k }
            guard let p = places[id], busy.insert(id).inserted else { return nil }
            defer { busy.remove(id) }
            var v: PDFThing?
            switch p {
            case .at(let at):
                let r = read(at)
                if r == nil || r!.0.0 != id { if !mended, key == nil { mend(); busy.remove(id); return real(t) }; return nil }
                v = r!.1
            case .within(let s, let k):
                if packs[s] == nil, case .stream(let one)? = real(.ref(s, 0)) { packs[s] = pack(one) }
                guard var (r, _) = packs[s], let at = offsets[ObjectIdentifier(r.bytes)], k < at.count else { return nil }
                r.at = at[k]
                v = r.thing()
            }
            if case .ref? = v { v = real(v) }
            known[id] = v
            return v
        }
    }
    /// The number of everything that the file has, for who writes it again.
    public var ids: [Int] { places.keys.sorted() }

    // MARK: Pages

    public var pages: [PDFDict] { leaves.map(\.0) }
    /// Each with its number in the file. What a page inherits from those above it is in its own dictionary.
    public private(set) lazy var leaves: [(PDFDict, Int)] = {
        var out: [(PDFDict, Int)] = [], seen: Set<ObjectIdentifier> = []
        func go(_ t: PDFThing?, _ had: [String: PDFThing], _ deep: Int) {
            guard deep < 64, let d = real(t)?.dict, seen.insert(ObjectIdentifier(d)).inserted else { return }
            var has = had
            for k in ["Resources", "MediaBox", "CropBox", "Rotate"] { if let v = d.all[k] { has[k] = v } }
            if let kids = d.list("Kids"), d.all["Kids"] != nil, d.name("Type") != "Page", case .list(let l)? = d["Kids"] { _ = kids; for k in l.items { go(k, has, deep + 1) }; return }
            guard d.name("Type") != "Pages" else { return }
            for (k, v) in has where d.all[k] == nil { d.all[k] = v }
            out.append((d, t?.id ?? 0))
        }
        go(root?.all["Pages"], [:], 0)
        return out
    }()

    // MARK: Words

    /// What a text of a file says to a person: UTF-16 or UTF-8 where it says so, else an alphabet of its own.
    public static func words(_ b: [UInt8]) -> String {
        if b.count >= 2, b[0] == 0xFE, b[1] == 0xFF { return String(decoding: stride(from: 2, to: b.count - 1, by: 2).map { UInt16(b[$0]) << 8 | UInt16(b[$0 + 1]) }, as: UTF16.self) }
        if b.count >= 2, b[0] == 0xFF, b[1] == 0xFE { return String(decoding: stride(from: 2, to: b.count - 1, by: 2).map { UInt16(b[$0 + 1]) << 8 | UInt16(b[$0]) }, as: UTF16.self) }
        if b.starts(with: [0xEF, 0xBB, 0xBF]) { return String(decoding: b.dropFirst(3), as: UTF8.self) }
        var s = ""
        for c in b { s.unicodeScalars.append(UnicodeScalar(c >= 0x80 && c <= 0xA0 ? marks[Int(c) - 0x80] : c >= 0x18 && c < 0x20 ? accents[Int(c) - 0x18] : UInt16(c)) ?? " ") }
        return s
    }
    private static let marks: [UInt16] = [0x2022, 0x2020, 0x2021, 0x2026, 0x2014, 0x2013, 0x0192, 0x2044, 0x2039, 0x203A, 0x2212, 0x2030, 0x201E, 0x201C, 0x201D, 0x2018, 0x2019, 0x201A, 0x2122, 0xFB01, 0xFB02, 0x0141, 0x0152, 0x0160, 0x0178, 0x017D, 0x0131, 0x0142, 0x0153, 0x0161, 0x017E, 0xFFFD, 0x20AC]
    private static let accents: [UInt16] = [0x02D8, 0x02C7, 0x02C6, 0x02D9, 0x02DD, 0x02DB, 0x02DA, 0x02DC]
}

@_foreign public enum CGPDFDataFormat: Int32, Sendable { case raw, jpegEncoded, JPEG2000 }

/// What makes the bytes of a stream fewer, or letters.
enum PDFFilters {
    static func undo(_ b: [UInt8], _ d: PDFDict) -> (bytes: [UInt8], kind: CGPDFDataFormat)? {
        func all(_ a: String, _ short: String) -> [PDFThing] { switch d[a] ?? d[short] { case .list(let l)?: l.items.map { d.file?.real($0) ?? $0 }; case let t?: [t]; default: [] } }
        let names = all("Filter", "F").compactMap(\.name), says = all("DecodeParms", "DP")
        var out = b
        for (i, n) in names.enumerated() {
            let p = i < says.count ? says[i].dict : nil
            switch n {
            case "FlateDecode", "Fl": out = predicted(flate(out), p)
            case "LZWDecode", "LZW": out = predicted(lzw(out, early: p?.whole("EarlyChange") ?? 1), p)
            case "ASCIIHexDecode", "AHx": var half: UInt8?, o: [UInt8] = []; for c in out { if c == 62 { break }; if let v = PDFReader.hex(c) { if let h = half { o.append(h << 4 | v); half = nil } else { half = v } } }; if let half { o.append(half << 4) }; out = o
            case "ASCII85Decode", "A85": out = a85(out)
            case "RunLengthDecode", "RL": out = runs(out)
            case "DCTDecode", "DCT": return (out, .jpegEncoded)
            case "JPXDecode": return (out, .JPEG2000)
            case "CCITTFaxDecode", "CCF": out = fax(out, p, d)
            case "Crypt": break
            default: unready("the filter \(n) of a PDF")
            }
        }
        return (out, .raw)
    }
    static func flate(_ b: [UInt8]) -> [UInt8] {
        // What follows an error is lost, what came before it isn't: it goes in parts.
        func go(_ kind: String, _ from: Int) -> [UInt8] {
            let u = _Unpacker(kind)
            var out: [UInt8] = [], at = from
            while at < b.count, !u.isOver {
                let n = min(65_536, b.count - at)
                guard let o = b.withUnsafeBytes({ u.push(UnsafeRawBufferPointer(rebasing: $0[at..<at + n])) }) else { return out }
                if out.isEmpty { out = o } else { out += o }
                at += n
            }
            return out
        }
        let o = go("deflate", 0)
        return o.isEmpty && b.count > 2 ? go("raw", 2) : o
    }
    private static func a85(_ b: [UInt8]) -> [UInt8] {
        var out: [UInt8] = [], v: UInt32 = 0, n = 0
        func put(_ k: Int) { for i in 0..<k { out.append(UInt8(truncatingIfNeeded: v >> UInt32(24 - 8 * i))) } }
        for c in b {
            if c == 126 { break }
            if c == 122, n == 0 { out += [0, 0, 0, 0]; continue }
            guard c >= 33, c <= 117 else { continue }
            v = v &* 85 &+ UInt32(c - 33)
            n += 1
            if n == 5 { put(4); (v, n) = (0, 0) }
        }
        if n > 1 { for _ in n..<5 { v = v &* 85 &+ 84 }; put(n - 1) }
        return out
    }
    private static func runs(_ b: [UInt8]) -> [UInt8] {
        var out: [UInt8] = [], i = 0
        while i < b.count, b[i] != 128 {
            let n = Int(b[i])
            if n < 128 { out += b[min(b.count, i + 1)..<min(b.count, i + 2 + n)]; i += n + 2 } else { if i + 1 < b.count { out += [UInt8](repeating: b[i + 1], count: 257 - n) }; i += 2 }
        }
        return out
    }
    static func lzw(_ b: [UInt8], early: Int) -> [UInt8] {
        // Each code is one before it and a byte more; what it says is written from its end.
        var before = [Int32](repeating: -1, count: 4097), last = [UInt8](repeating: 0, count: 4097), length = [Int32](repeating: 1, count: 4097)
        for i in 0..<256 { last[i] = UInt8(i) }
        var out: [UInt8] = [], next = 258, width = 9, bits = 0, held = 0, was = -1, i = 0
        func write(_ code: Int) { let n = Int(length[code]), at = out.count; out += [UInt8](repeating: 0, count: n); var c = code, k = at + n - 1; while c >= 0, k >= at { out[k] = last[c]; c = Int(before[c]); k -= 1 } }
        while i < b.count || held >= width {
            while held < width, i < b.count { bits = (bits << 8 | Int(b[i])) & 0xFFFF_FFFF; held += 8; i += 1 }
            guard held >= width else { break }
            let code = bits >> (held - width) & (1 << width - 1)
            held -= width
            if code == 257 { break }
            if code == 256 { (next, width, was) = (258, 9, -1); continue }
            if was < 0 { guard code < 256 else { break }; out.append(UInt8(code)); was = code; continue }
            guard code <= next else { break }
            let from = out.count
            if code < next { write(code) } else { write(was); out.append(out[from]) }
            if next < 4096 { before[next] = Int32(was); last[next] = out[from]; length[next] = length[was] + 1; next += 1 }
            if next + early >= 1 << width, width < 12 { width += 1 }
            was = code
        }
        return out
    }
    private static func fax(_ b: [UInt8], _ p: PDFDict?, _ d: PDFDict) -> [UInt8] {
        var f = Fax(b)
        (f.kind, f.columns, f.rows, f.aligned, f.blackIsOne) = (p?.whole("K") ?? 0, max(1, min(1 << 16, p?.whole("Columns") ?? 1728)), p?.whole("Rows") ?? d.whole("Height") ?? d.whole("H") ?? 0, p?.bool("EncodedByteAlign") ?? false, p?.bool("BlackIs1") ?? false)
        return f.rows()
    }
    /// What was written as the difference from what is beside it and above it.
    private static func predicted(_ d: [UInt8], _ p: PDFDict?) -> [UInt8] {
        guard let p, let kind = p.whole("Predictor"), kind > 1 else { return d }
        let colours = max(1, p.whole("Colors") ?? 1), bits = p.whole("BitsPerComponent") ?? 8, px = max(1, colours * bits / 8), row = (colours * bits * max(1, p.whole("Columns") ?? 1) + 7) / 8
        if kind == 2 {
            guard bits == 8 else { unready("the predictor 2 of a PDF with \(bits) bits") }
            var out = d
            for y in stride(from: 0, to: out.count, by: row) { for x in min(out.count, y + px)..<max(min(out.count, y + px), min(out.count, y + row)) { out[x] = out[x] &+ out[x - px] } }
            return out
        }
        let rows = (d.count + row) / (row + 1)
        var out = [UInt8](repeating: 0, count: rows * row)
        d.withUnsafeBufferPointer { d in
            out.withUnsafeMutableBufferPointer { out in
                for y in 0..<rows {
                    let from = y * (row + 1), o = y * row, way = d[from], n = min(row, d.count - from - 1)
                    for x in 0..<max(0, n) {
                        let v = d[from + 1 + x], a = x >= px ? out[o + x - px] : 0, u = y > 0 ? out[o + x - row] : 0
                        switch way {
                        case 1: out[o + x] = v &+ a
                        case 2: out[o + x] = v &+ u
                        case 3: out[o + x] = v &+ UInt8((Int(a) + Int(u)) / 2)
                        case 4:
                            let c = x >= px && y > 0 ? Int(out[o + x - row - px]) : 0, p = Int(a) + Int(u) - c, q = abs(p - Int(a)), r = abs(p - Int(u)), s = abs(p - c)
                            out[o + x] = v &+ (q <= r && q <= s ? a : r <= s ? u : UInt8(c))
                        default: out[o + x] = v
                        }
                    }
                }
            }
        }
        return out
    }
}
