@_spi(Modules) import Foundation
@_spi(Modules) import CoreGraphics

/// What a symbol is called, by who reads the screen. The parts of a name say what most look like: `lock.circle.fill` is a padlock in a filled
/// circle. What a button with one usually does, and what can't be put together like that, is in packages/ios/symbols/words.txt.
@_spi(Modules) public nonisolated enum SymbolWords {
    /// SwiftUI has all words with capitals,
    public static func of(_ n: String) -> String { said(n, \.0) }
    /// and UIKit has only a sentence's first, and none where it says what it does.
    public static func low(_ n: String) -> String { said(n, \.1) }
    /// A button of the system's in a bar is called as what it does, which a few languages write another way than SwiftUI.
    public static func button(_ n: String) -> String { let high = Symbol.isKnown(n) ? sentence(n[...]).capitalized(with: Locale(identifier: "en")) : n, w = String(system: high); return w == high ? of(n) : w }

    private typealias Words = [Substring: Substring]
    /// What they do, what they look like, and the parts of others. They are unpacked when somebody asks for the first time.
    private static let (does, looks, parts): (Words, Words, Words) = {
        var all: [Substring: Words] = [:], at: Substring = ""
        for l in String(decoding: Painter.symbol(2, ""), as: UTF8.self).split(separator: "\n") {
            if let bar = l.firstIndex(of: "|") { all[at, default: [:]][l[..<bar]] = l[l.index(after: bar)...] } else { at = l }
        }
        return (all["does"] ?? [:], (all["looks"] ?? [:]).merging(all["alone"] ?? [:]) { $1 }, all["parts"] ?? [:])
    }()
    private static let lock = NSLock()
    nonisolated(unsafe) private static var known: [String: (String, String)] = [:]
    private static func said(_ n: String, _ which: KeyPath<(String, String), String>) -> String {
        // An app's own is called what it is in the catalogue, and what isn't there what was asked for.
        if n.hasPrefix("/") { return Symbol(n).title }
        guard Symbol.isKnown(n) else { return n }
        if let w = lock.withLock({ known[n] }) { return w[keyPath: which] }
        let low = sentence(n[...]), high = low.capitalized(with: Locale(identifier: "en")), own = String(system: high, as: "image"), view = String(system: high, as: "view"), its = String(system: low)
        // Most are known in another language as they are in a bar, a few as what a button does.
        let w = own != high ? (view == String(system: high) ? own : view, its == low ? own : its) : its != low ? (its.capitalized(with: Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en")), its) : (high, low)
        lock.withLock { known[n] = w }
        return w[keyPath: which]
    }
    /// What something can be in, and what it can lie on.
    private static let frames: [Substring: String] = ["circle": "circle", "square": "square", "rectangle": "rectangle", "diamond": "diamond", "shield": "shield", "bubble": "speech bubble", "triangle": "triangle", "hexagon": "hexagon", "seal": "seal", "rectangle.portrait": "portrait rectangle"]
    private static let frameOf: [Substring: String] = ["octagon": "an octagon", "square.dashed": "a dashed square", "circle.dashed": "a dashed circle", "circle.dotted": "a dotted circle", "viewfinder": "a viewfinder frame"]
    private static let under: [Substring: String] = ["icloud": "a cloud", "document": "a document", "app": "an app rectangle", "folder": "a folder", "camera": "a camera", "heart": "a heart", "house": "a house", "tv": "a TV", "clipboard": "a clipboard", "message": "a message bubble", "iphone": "an iPhone"]
    private static let halves: [Substring: String] = ["lefthalf": "left", "righthalf": "right", "tophalf": "top", "bottomhalf": "bottom", "leadinghalf": "leading", "trailinghalf": "trailing"]

    private static let corners: [Substring: String] = ["topleft": "top-left", "topright": "top-right", "bottomleft": "bottom-left", "bottomright": "bottom-right"]
    private static let middles: [Substring: String] = ["topmiddle": "top-middle", "middleleft": "middle-left", "middle": "center", "middleright": "middle-right", "bottommiddle": "bottom-middle"]

    private static func sentence(_ n: Substring) -> String {
        if let w = does[n] ?? looks[n] { return String(w) }
        let fill = n.hasSuffix(".fill"), c = fill ? n.dropLast(5) : n
        if fill, let w = does[c] { return String(w) }
        if let dot = c.lastIndex(of: "."), c[dot...] == ".circle" || c[dot...] == ".square", looks[c] == nil, let w = does[c[..<dot]] { return String(w) }
        let w = picture(c, fill)
        return w.dropFirst().first?.isUppercase == true ? w : w.prefix(1).uppercased() + w.dropFirst()
    }
    private static func a(_ w: String) -> String {
        let first = w.prefix { $0 != " " && $0 != "-" }, spelled = first == "X" || first == "L" || first == "R" || first.count == 2 && first.last!.isNumber && "LR".contains(first.first!)
        return ("aeio".contains(w.first ?? "x") || spelled ? "an " : "a ") + w
    }
    /// What is known of it as it stands, as a part of a sentence. A name that is written with a capital keeps it.
    private static func part(_ c: Substring) -> String? {
        if let w = parts[c] { return String(w) }
        guard let w = looks[c] else { return nil }
        let second = w.dropFirst().first, isName = second?.isUppercase == true || second == " " || ["Apple", "Mac", "MacBook", "HomePod", "AirPods", "AirPlay", "Siri"].contains(w.prefix { $0 != " " })
        return isName ? String(w) : w.prefix(1).lowercased() + w.dropFirst()
    }
    /// What it looks like, as a part of a sentence
    private static func picture(_ c: Substring, _ fill: Bool = false) -> String {
        let end = fill ? ", filled" : "", full = fill ? "filled " : ""
        if let w = part(c) { return w + end }
        if let b = c.range(of: ".badge.", options: .backwards) {
            let mark = c[b.upperBound...], front = c[..<b.lowerBound]
            var w = picture(front)
            if front.hasSuffix(".fill") { let bare = picture(front.dropLast(5)); w = bare.contains(" in a ") ? picture(front.dropLast(5), true) : "filled " + bare }
            return w + " with " + a(["plus", "minus", "play"].contains(mark) ? String(mark) : picture(mark)) + " badge" + end
        }
        if c.hasSuffix(".trianglebadge.exclamationmark") { return picture(c.dropLast(30)) + " with an exclamation mark triangle badge" + end }
        if c.hasSuffix(".slash") { return picture(c.dropLast(6)) + " with a diagonal slash" + end }
        let words = c.split(separator: ".")
        if words.count > 2, words.last == "filled", let side = halves[words[words.count - 2]] { return picture(words.dropLast(2).joined(separator: ".")[...]) + " with the \(side) half filled" + end }
        if c.hasSuffix(".dashed") { return picture(c.dropLast(7)) + " with a dashed outline" + end }
        if words.count > 3, words[0] == "inset", words[1] == "filled" {
            let name = words[3...].joined(separator: ".")[...], room = a(part(name) ?? frames[name] ?? name.replacingOccurrences(of: ".", with: " "))
            if let size = ["half", "third"].first(where: words[2].hasSuffix) { return "filled inset in the \(words[2].dropLast(size.count)) \(size) of " + room + end }
            if let corner = corners[words[2]] { return "filled inset at the \(corner) of " + room + end }
        }
        if words.count == 5, c.hasPrefix("square.grid.3x3."), words[4] == "filled", let one = middles[words[3]] { return "three-by-three grid with the \(one) square filled" + end }
        if words.count > 2, let i = words.indices.dropFirst().dropLast().first(where: { corners[words[$0]] != nil }) {
            return words[..<i].joined(separator: " ") + " at the \(corners[words[i]]!) corner of " + picture(words[(i + 1)...].joined(separator: ".")[...]) + end
        }
        for k in [2, 1] where words.count > k {
            let what = words.suffix(k).joined(separator: ".")[...], front = c.dropLast(what.count + 1)
            if [".crop", ".on", ".and", ".in"].contains(where: front.hasSuffix) { continue }
            if let w = frames[what] { return picture(front) + " in " + a(full + w) }
            if let w = frameOf[what] { return picture(front) + " in " + w }
            if let w = under[what] { return picture(front) + " on " + w + end }
        }
        if c.count == 1, c.first!.isLetter { return "letter " + c.uppercased() + end }
        if let k = Int(c), k < 60 { return "number " + number(k) + end }
        if words.count > 2, words[1] == "arrow", words[0] == "plus" || words[0] == "minus" || Int(words[0]) != nil { return picture(words[0]) + " with " + a(picture(c.dropFirst(words[0].count + 1))) + end }
        for (sign, between) in [(".on.", " on "), (".and.", " with ")] {
            guard let r = c.range(of: sign) else { continue }
            let x = c[..<r.lowerBound], y = c[r.upperBound...]
            return picture(x) + (x == y && sign == ".on." ? " on another " + picture(y) : between + a(picture(y))) + end
        }
        return c.replacingOccurrences(of: ".", with: " ") + end
    }
    private static func number(_ k: Int) -> String {
        let small = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
        return k < 20 ? small[k] : ["twenty", "thirty", "forty", "fifty"][k / 10 - 2] + (k % 10 == 0 ? "" : "-" + small[k % 10])
    }
}
