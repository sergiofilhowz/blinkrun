/// Numbers out of words. English is read by its rules; of another language what is written for a number up to ten thousand is known again.
enum NumbersRead {
    private static let small = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
    private static let tens = ["twenty": 20, "thirty": 30, "forty": 40, "fifty": 50, "sixty": 60, "seventy": 70, "eighty": 80, "ninety": 90]
    private static let large: [(String, Double)] = [("quadrillion", 1e15), ("trillion", 1e12), ("billion", 1e9), ("million", 1e6), ("thousand", 1e3)]
    private static let inRow = ["first": 1, "second": 2, "third": 3, "fifth": 5, "eighth": 8, "ninth": 9, "twelfth": 12]

    static func out(of s: String, _ l: LocaleData) -> Double? {
        guard l.language ?? "en" == "en" else {
            if let n = (0...9_999).first(where: { l.inWords($0) == s }) { return Double(n) }
            // Where a long word may be broken is a letter of it here, and who leaves that out isn't understood.
            if (0...9_999).contains(where: { l.inWords($0).filter { $0 != "\u{ad}" } == s }) { return nil }
            unready("reading the number \(s) out of words in \(l.language ?? "")")
        }
        var words = s.split(separator: " ").map(String.init)
        guard let first = words.first else { return nil }
        if first == "minus" { words.removeFirst(); return read(words).map { -$0 } }
        return read(words)
    }
    private static func read(_ w: [String]) -> Double? {
        if let p = w.firstIndex(of: "point") {
            // Each figure after it is a word.
            let after = w[(p + 1)...].map { small.prefix(10).firstIndex(of: $0) }
            guard !after.isEmpty, !after.contains(nil), let n = whole(w[..<p]), let all = Double("0." + after.map { String($0!) }.joined()) else { return nil }
            return n + all
        }
        return whole(w[...])
    }
    private static func whole(_ w: ArraySlice<String>) -> Double? {
        for (name, size) in large {
            guard let k = w.firstIndex(of: name) else { continue }
            guard let n = whole(w[..<k]), n > 0, n < 1000 || name == "quadrillion" else { return nil }
            let left = rest(w[(k + 1)...])
            if left.isEmpty { return n * size }
            return whole(left).flatMap { $0 < size && $0 > 0 ? n * size + $0 : nil }
        }
        if let k = w.firstIndex(of: "hundred") {
            guard k == w.startIndex + 1, let n = pair(w[w.startIndex]), n > 0 else { return nil }
            let left = rest(w[(k + 1)...])
            if left.isEmpty { return n * 100 }
            return left.count == 1 ? pair(left.first!).flatMap { $0 > 0 ? n * 100 + $0 : nil } : nil
        }
        if w.count == 1 { return pair(w.first!) }
        // Two that stand apart are hundreds and ones, as in years.
        guard w.count == 2, let a = pair(w.first!), let b = pair(w.last!), a > 0, b > 0 else { return nil }
        return a * 100 + b
    }
    private static func rest(_ w: ArraySlice<String>) -> ArraySlice<String> { w.count > 1 && w.first == "and" ? w.dropFirst() : w }
    /// Up to ninety-nine, also in a row
    private static func pair(_ w: String) -> Double? {
        if let n = small.firstIndex(of: w) ?? tens[w] ?? inRow[w] { return Double(n) }
        if let t = tens.first(where: { w.hasPrefix($0.key + "-") }) {
            let one = String(w.dropFirst(t.key.count + 1))
            return pair(one).flatMap { $0 > 0 && $0 < 10 ? Double(t.value) + $0 : nil }
        }
        if w.hasSuffix("ieth") { return tens[w.dropLast(4) + "y"].map(Double.init) }
        return w.hasSuffix("th") ? small.firstIndex(of: String(w.dropLast(2))).flatMap { $0 > 3 ? Double($0) : nil } : nil
    }
}
