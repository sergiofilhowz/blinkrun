import Native

/// What Unicode says of its characters that the program doesn't need at every letter: each property with the stretches of characters that have a value, read when it is asked for.
public final class UnicodeKinds: @unchecked Sendable {
    public static let all = UnicodeKinds()

    /// The names of each property; the next to last part has those that are yes or no.
    private let names: [String: Int], count: Int
    private var read: [Int: [String: [UInt32]]] = [:]

    private init() {
        var n: [String: Int] = [:], k = 0
        for l in _nativePart(0, 0).split(separator: "\n") { k += 1; for w in l.split(separator: " ") { n[String(w)] = k } }
        (names, count) = (n, k)
    }
    private func part(_ k: Int) -> [String: [UInt32]] {
        if let had = read[k] { return had }
        var out: [String: [UInt32]] = [:]
        for l in _nativePart(0, k).utf8.split(separator: 10) {
            let tab = l.firstIndex(of: 9)!
            var at: UInt32 = 0, gap: UInt32 = 0, runs: [UInt32] = []
            for c in l[l.index(after: tab)...] { if c == 32 { at += gap; runs.append(at); gap = 0 } else { gap = gap * 36 + UInt32(c < 58 ? c - 48 : c - 87) } }
            runs.append(at + gap)
            for w in l[..<tab].split(separator: 32) { out[String(Substring(w))] = runs }
        }
        read[k] = out
        return out
    }
    /// The characters whose property `name` is `value`, as where a stretch starts and where it is over; the names in small letters without `_`. nil when there is no such thing.
    public func find(_ name: String, _ value: String) -> [UInt32]? {
        guard let k = names[name] else { return nil }
        let all = part(k)
        // An age is all that there was by then.
        if name == "age" {
            func version(_ s: String) -> Int? { let w = s.split(separator: ".").map { Int($0) }; return w.isEmpty || w.contains(nil) ? nil : w[0]! * 100 + (w.count > 1 ? w[1]! : 0) }
            guard let v = version(value) else { return nil }
            return RegexSet.joined(all.reduce(into: []) { a, l in if let w = version(l.key), w <= v { for i in stride(from: 0, to: l.value.count, by: 2) { a += [l.value[i], l.value[i + 1] - 1] } } })
        }
        if let r = all[value] { return r }
        // A number may be written in more ways than one.
        if name == "nv" || name == "numericvalue", let x = Double(value) { return all.first { $0.key == value || Double($0.key) == x }?.value }
        if name == "ccc" || name == "canonicalcombiningclass", Int(value).map({ $0 >= 0 && $0 < 256 }) == true { return [] }
        return nil
    }
    /// The characters that have a property of yes or no
    public func find(_ name: String) -> [UInt32]? { part(count + 1)[name] }

    /// The number of each script, by where its stretches start: all characters have one. 0 is what is common to all and 1 what goes with the letter before.
    private lazy var scripts: (starts: [UInt32], which: [UInt16], names: [String], codes: [String], numbers: [String: UInt16]) = {
        var all: [(UInt32, UInt16)] = [], names = ["Common", "Inherited"], codes = ["zyyy", "zinh"], numbers: [String: UInt16] = ["common": 0, "zyyy": 0, "inherited": 1, "zinh": 1, "qaai": 1]
        for (k, l) in _nativePart(0, number(of: "sc")).split(separator: "\n").enumerated() {
            let w = l.prefix { $0 != "\t" }.split(separator: " ").map(String.init)
            if numbers[w[0]] == nil { for x in w { numbers[x] = UInt16(names.count) }; names.append(w.count > 1 ? w[1] : w[0]); codes.append(w[0]) }
            let r = part(number(of: "sc"))[w[0]]!
            for i in stride(from: 0, to: r.count, by: 2) { all.append((r[i], numbers[w[0]]!)) }
        }
        all.sort { $0.0 < $1.0 }
        return (all.map { $0.0 }, all.map { $0.1 }, names, codes, numbers)
    }()
    private func number(of n: String) -> Int { names[n]! }
    public func script(of c: UInt32) -> Int {
        let at = scripts.starts
        var low = 0, high = at.count
        while low < high { let m = (low + high) / 2; if at[m] <= c { low = m + 1 } else { high = m } }
        return Int(scripts.which[low - 1])
    }
    public func script(named n: String) -> Int? { scripts.numbers[String(n.lowercased().filter { $0 != "_" && $0 != " " && $0 != "-" })].map(Int.init) }
    public func name(ofScript k: Int) -> String { scripts.names[k] }
    /// Its four letters, small
    public func code(ofScript k: Int) -> String { scripts.codes[k] }
}
