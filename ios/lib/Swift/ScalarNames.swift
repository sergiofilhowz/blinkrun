@_native("rt.scalar_names") func _scalarNamesText(_ to: Int, _ room: Int) -> Int

/// What Unicode calls each character. The lines are those of `packages/text/data/names.bin`, whose maker `tools/names_table.py` says what each is; they are
/// unpacked when the first name is asked for.
final class _ScalarNames {
    static let all = _ScalarNames()
    private let text: [UInt8]
    /// Every 64th line that says which character is next or is a name, and the character that it is about.
    private var marks: [(scalar: UInt32, at: Int)] = []

    private init() {
        let count = _scalarNamesText(0, 0)
        text = count == 0 ? [] : [UInt8](unsafeUninitializedCapacity: count) { b, n in n = _scalarNamesText(Int(bitPattern: b.baseAddress!), count) }
        var lines = 0
        walk(0, 0) { c, _, line in
            if lines & 63 == 0 { marks.append((c, line.lowerBound)) }
            lines += 1
            return true
        }
    }
    private static func number(_ b: UnsafeBufferPointer<UInt8>, _ r: Range<Int>) -> UInt32 {
        var v: UInt32 = 0
        for i in r { v = v << 4 | UInt32(b[i] > 57 ? b[i] - 55 : b[i] - 48) }
        return v
    }
    /// Goes through the lines from one on, whose character is known: to `f` go the first character of a line, how many have its name, 1 or as many as there are in
    /// a row, and where its name is, until it says no.
    private func walk(_ from: Int, _ first: UInt32, _ f: (UInt32, UInt32, Range<Int>) -> Bool) {
        text.withUnsafeBufferPointer { b in
            var i = from, c = first
            while i < b.count {
                var end = i
                while b[end] != 10 { end += 1 }
                if b[i] == 64 { c = _ScalarNames.number(b, i + 1..<end) } else if b[i] == 42 {
                    var gap = i
                    while b[gap] != 32 { gap += 1 }
                    let n = _ScalarNames.number(b, i + 1..<gap)
                    if !f(c, n, i..<end) { return }
                    c += n
                } else {
                    if !f(c, 1, i..<end) { return }
                    c += 1
                }
                i = end + 1
            }
        }
    }
    /// The name in a line, without what says that it is of many.
    private func said(_ line: Range<Int>) -> String {
        var from = line.lowerBound
        if text[from] == 42 { while text[from] != 32 { from += 1 }; from += 1 }
        return String(decoding: text[from..<line.upperBound], as: UTF8.self)
    }

    func name(_ scalar: UInt32) -> String? {
        if scalar >= 0xAC00, scalar < 0xAC00 + 11172 { return _ScalarNames.hangul(scalar - 0xAC00) }
        var low = 0, high = marks.count
        while low < high { let m = (low + high) / 2; if marks[m].scalar <= scalar { low = m + 1 } else { high = m } }
        guard low > 0 else { return nil }
        var out: String?
        walk(marks[low - 1].at, marks[low - 1].scalar) { c, n, line in
            if c > scalar { return false }
            if scalar - c >= n { return true }
            out = text[line.lowerBound] == 42 ? said(line) + _ScalarNames.hex(scalar) : said(line)
            return false
        }
        return out
    }
    /// The character that is called so, in capital letters.
    func scalar(_ name: String) -> UInt32? {
        let want = Array(name.utf8)
        if name.hasPrefix("HANGUL SYLLABLE "), let i = (0..<11172 as Range<UInt32>).first(where: { _ScalarNames.hangul($0) == name }) { return 0xAC00 + i }
        var out: UInt32?
        text.withUnsafeBufferPointer { b in
            walk(0, 0) { c, n, line in
                if c >= 1 << 24 { return false }
                if b[line.lowerBound] != 42 {
                    guard line.count == want.count, b[line.lowerBound] == want[0], !zip(line, want).contains(where: { b[$0] != $1 }) else { return true }
                    out = c
                    return false
                }
                let begins = said(line)
                guard name.hasPrefix(begins), let v = UInt32(name.dropFirst(begins.count), radix: 16), v >= c, v - c < n, _ScalarNames.hex(v) == String(name.dropFirst(begins.count)) else { return true }
                out = v
                return false
            }
        }
        return out
    }
    private static func hex(_ v: UInt32) -> String { let s = String(v, radix: 16, uppercase: true); return s.count < 4 ? String(repeating: "0", count: 4 - s.count) + s : s }
    /// A syllable of Hangul is called by the letters in it.
    private static func hangul(_ i: UInt32) -> String {
        let first = ["G", "GG", "N", "D", "DD", "R", "M", "B", "BB", "S", "SS", "", "J", "JJ", "C", "K", "T", "P", "H"]
        let middle = ["A", "AE", "YA", "YAE", "EO", "E", "YEO", "YE", "O", "WA", "WAE", "OE", "YO", "U", "WEO", "WE", "WI", "YU", "EU", "YI", "I"]
        let last = ["", "G", "GG", "GS", "N", "NJ", "NH", "D", "L", "LG", "LM", "LB", "LS", "LT", "LP", "LH", "M", "B", "BS", "S", "SS", "NG", "J", "C", "K", "T", "P", "H"]
        return "HANGUL SYLLABLE " + first[Int(i) / 588] + middle[Int(i) % 588 / 28] + last[Int(i) % 28]
    }
}
/// The character that Unicode calls so, for `\N{…}` in a pattern and its like
public func _scalarNamed(_ name: String) -> Unicode.Scalar? { _ScalarNames.all.scalar(name).flatMap { Unicode.Scalar($0) } }

/// In which Unicode each character came, as the part `age` of packages/text's `kinds.bin` says it
@_native("rt.packed_part") func _packedText(_ which: Int, _ part: Int, _ to: Int, _ room: Int) -> Int
final class _ScalarAges {
    static let all = _ScalarAges()
    private var stretches: [(from: UInt32, to: UInt32, age: Unicode.Version)] = []

    private init() {
        let count = _packedText(0, 4, 0, 0)
        let text = [UInt8](unsafeUninitializedCapacity: count) { b, n in n = _packedText(0, 4, Int(bitPattern: b.baseAddress!), count) }
        for line in text.split(separator: 10) {
            // `11.0 v110`, and the numbers from one end to the next
            var version = (major: 0, minor: 0), i = line.startIndex
            while i < line.endIndex, line[i] >= 48, line[i] <= 57 { version.major = version.major * 10 + Int(line[i] - 48); i += 1 }
            if i == line.startIndex { continue }
            i += 1
            while line[i] >= 48, line[i] <= 57 { version.minor = version.minor * 10 + Int(line[i] - 48); i += 1 }
            while line[i] != 9 { i += 1 }
            var at: UInt32 = 0, gap: UInt32 = 0, from: UInt32?
            for c in line[(i + 1)...] + [32] {
                if c != 32 { gap = gap * 36 + UInt32(c < 58 ? c - 48 : c - 87); continue }
                at += gap; gap = 0
                if let first = from { stretches.append((first, at, version)); from = nil } else { from = at }
            }
        }
        stretches.sort { $0.from < $1.from }
    }
    func age(_ c: UInt32) -> Unicode.Version? {
        var low = 0, high = stretches.count
        while low < high { let m = (low + high) / 2; if stretches[m].to <= c { low = m + 1 } else { high = m } }
        return low < stretches.count && stretches[low].from <= c ? stretches[low].age : nil
    }
}
extension Unicode { public typealias Version = (major: Int, minor: Int) }
