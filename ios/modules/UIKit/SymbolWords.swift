import Foundation
@_spi(Modules) import CoreGraphics

/// What a symbol is called, by who reads the screen. The parts of a name say what most look like: `lock.circle.fill` is a padlock in a filled
/// circle. What a button with one usually does, and what can't be put together like that, is in packages/ios/symbols/words.txt.
@_spi(Modules) public nonisolated enum SymbolWords {
    /// SwiftUI has all words with capitals,
    public static func of(_ n: String) -> String { said(n, \.0) }
    /// and UIKit has only a sentence's first, and none where it says what it does.
    public static func low(_ n: String) -> String { said(n, \.1) }

    private typealias Words = [Substring: Substring]
    /// What they do, what they look like, and the parts of others. They are unpacked when somebody asks for the first time.
    private static let (does, looks, parts): (Words, Words, Words) = {
        var all: [Words] = [[:], [:], [:]], i = 0
        for l in String(decoding: Painter.symbol(2, ""), as: UTF8.self).split(separator: "\n", omittingEmptySubsequences: false) {
            guard let bar = l.firstIndex(of: "|") else { i = min(2, i + 1); continue }
            all[i][l[..<bar]] = l[l.index(after: bar)...]
        }
        return (all[0], all[1], all[2])
    }()
    private static let lock = NSLock()
    nonisolated(unsafe) private static var known: [String: (String, String)] = [:]
    private static func said(_ n: String, _ which: KeyPath<(String, String), String>) -> String {
        // An app's own is called what it is in the catalogue, and what isn't there what was asked for.
        if n.hasPrefix("/") { return Symbol(n).title }
        guard Symbol.isKnown(n) else { return n }
        if let w = lock.withLock({ known[n] }) { return w[keyPath: which] }
        let low = sentence(n[...]), w = (low.capitalized.replacingOccurrences(of: "2X2", with: "2x2"), low)
        lock.withLock { known[n] = w }
        return w[keyPath: which]
    }
    private static let shapes: Set<Substring> = ["circle", "square", "rectangle"]
    private static func sentence(_ n: Substring) -> String {
        if let w = does[n] ?? looks[n] { return String(w) }
        let fill = n.hasSuffix(".fill"), c = fill ? n.dropLast(5) : n
        if fill, let w = does[c] { return String(w) }
        guard let dot = c.lastIndex(of: ".") else {
            return parts[c] != nil || looks[c] != nil || c.count == 1 || Int(c) != nil ? high(picture(c, fill)) : String(c)
        }
        if c[dot...] != ".rectangle", shapes.contains(c[dot...].dropFirst()), let w = does[c[..<dot]] { return String(w) }
        return high(picture(c, fill))
    }
    private static func high(_ w: String) -> String { w.prefix(1).uppercased() + w.dropFirst() }
    private static func a(_ w: String) -> String { ("aeio".contains(w.first ?? "x") || w.hasPrefix("X") ? "an " : "a ") + w }
    /// What it looks like, as a part of a sentence
    private static func picture(_ c: Substring, _ fill: Bool = false) -> String {
        let end = fill ? ", filled" : ""
        if let w = parts[c] { return w + end }
        // A name that is written with a capital keeps it.
        if let w = looks[c] { let second = w.dropFirst().first; return (second?.isUppercase == true || second == " " ? String(w) : w.prefix(1).lowercased() + w.dropFirst()) + end }
        if let b = c.range(of: ".badge.", options: .backwards) { let mark = c[b.upperBound...]; return picture(c[..<b.lowerBound]) + " with " + a(mark == "plus" || mark == "minus" ? String(mark) : picture(mark)) + " badge" + end }
        if c.hasSuffix(".slash") { return picture(c.dropLast(6)) + " with a diagonal slash" + end }
        if let dot = c.lastIndex(of: "."), shapes.contains(c[dot...].dropFirst()), !c[..<dot].hasSuffix("crop") { return picture(c[..<dot]) + " in " + a((fill ? "filled " : "") + c[dot...].dropFirst()) }
        if c.count == 1, c.first!.isLetter { return "letter " + c.uppercased() + end }
        if let k = Int(c), k < 60 { return "number " + number(k) + end }
        for (sign, words) in [(".on.", " on "), (".and.", " with ")] {
            guard let r = c.range(of: sign) else { continue }
            let x = c[..<r.lowerBound], y = c[r.upperBound...]
            return picture(x) + (x == y && sign == ".on." ? " on another " + picture(y) : words + a(picture(y))) + end
        }
        return c.replacingOccurrences(of: ".", with: " ") + end
    }
    private static func number(_ k: Int) -> String {
        let small = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
        return k < 20 ? small[k] : ["twenty", "thirty", "forty", "fifty"][k / 10 - 2] + (k % 10 == 0 ? "" : "-" + small[k % 10])
    }
}
