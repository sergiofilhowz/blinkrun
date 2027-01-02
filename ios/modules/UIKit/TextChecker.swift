import Foundation
import Native

/// The words that there are, one in a line and sorted by their bytes: `packages/text/tools/words.py` writes them.
private struct Words {
    static let all = Words()
    private let text = _wordsBytes()
    /// Where the first line begins that isn't before `w`.
    private func place(of w: [UInt8]) -> Int {
        var low = 0, high = text.count
        while low < high {
            var from = (low + high) / 2
            while from > low, text[from - 1] != 10 { from -= 1 }
            var end = from
            while end < high, text[end] != 10 { end += 1 }
            if before(from, end, w) { low = end + 1 } else { high = from }
        }
        return low
    }
    private func before(_ from: Int, _ end: Int, _ w: [UInt8]) -> Bool {
        var i = 0
        while from + i < end, text[from + i] != 33, i < w.count {
            if text[from + i] != w[i] { return text[from + i] < w[i] }
            i += 1
        }
        return i < w.count
    }
    func has(_ word: String) -> Bool {
        let w = Array(word.utf8), at = place(of: w)
        guard at + w.count < text.count else { return false }
        for i in 0..<w.count where text[at + i] != w[i] { return false }
        return text[at + w.count] == 10 || text[at + w.count] == 33
    }
    func beginning(with word: String) -> [String] {
        let w = Array(word.utf8)
        var at = place(of: w), out: [String] = []
        while at + w.count < text.count, text[at..<at + w.count].elementsEqual(w) {
            var end = at
            while text[end] != 10 { end += 1 }
            if text[end - 1] != 33 { out.append(String(decoding: text[at..<end], as: UTF8.self)) }
            at = end + 1
        }
        return out
    }
    /// Those that one or two slips of a finger make of `word`, the nearest first: a letter too few or too many, another one, or two the wrong way round.
    func near(_ word: String) -> [String] {
        let w = Array(word.lowercased().utf8), n = w.count, most = n < 4 ? 1 : 2
        // Who writes a small letter seldom means a name.
        let named = word.first?.isUppercase == true
        var found: [(cost: Int, from: Int, end: Int)] = [], at = 0
        var old = [Int](repeating: 0, count: n + 1), last = old, now = old
        while at < text.count {
            var end = at
            while text[end] != 10 { end += 1 }
            let m = end - at, from = at
            at = end + 1
            if abs(m - n) > most || text[end - 1] == 33 { continue }
            for i in 0...n { last[i] = i }
            var fits = true
            for j in 1...m {
                let c = small(text[from + j - 1])
                now[0] = j
                var least = j
                for i in stride(from: 1, through: n, by: 1) {
                    var v = min(last[i] + 1, now[i - 1] + 1, last[i - 1] + (w[i - 1] == c ? 0 : 1))
                    if i > 1, j > 1, w[i - 2] == c, w[i - 1] == small(text[from + j - 2]) { v = min(v, old[i - 2] + 1) }
                    now[i] = v
                    least = min(least, v)
                }
                if least > most { fits = false; break }
                (old, last, now) = (last, now, old)
            }
            if fits, last[n] <= most { found.append((last[n] * 4 + (n > 0 && small(text[from]) == w[0] ? 0 : 2) + (m == n ? 0 : 1) + (!named && text[from] != small(text[from]) ? 3 : 0), from, end)) }
        }
        return found.sorted { ($0.cost, $0.from) < ($1.cost, $1.from) }.map { String(decoding: text[$0.from..<$0.end], as: UTF8.self) }
    }
    private func small(_ c: UInt8) -> UInt8 { c >= 65 && c <= 90 ? c + 32 : c }
}

/// Whether words are written as they should be. Ours knows those of SCOWL's list of English, and with what stands beside it they are right and wrong as Apple's (measured with 64); what Apple's offers in place of a wrong one, and in which
/// order, comes of lists that nobody else has.
@MainActor open class UITextChecker: NSObject {
    private static let languages = ["en", "en_US"]
    private static let store = UserDefaults(suiteName: "blinkrun.words")
    private static var learned: [String] { get { store?.stringArray(forKey: "learned") ?? [] } set { store?.set(newValue, forKey: "learned") } }
    private var ignored: [String] = []
    public override init() { super.init() }

    open class var availableLanguages: [String] { languages }
    open class func learnWord(_ word: String) { if !learned.contains(word) { learned.append(word) } }
    open class func hasLearnedWord(_ word: String) -> Bool { learned.contains(word) }
    open class func unlearnWord(_ word: String) { learned.removeAll { $0 == word } }
    open func ignoreWord(_ wordToIgnore: String) { if !ignored.contains(wordToIgnore) { ignored.append(wordToIgnore) } }
    open var ignoredWords: [String]? { get { ignored } set { ignored = newValue ?? [] } }
    /// Nothing here knows a language's grammar.
    open func requestGrammarChecking(of string: String, range: NSRange, waitForAllResults: Bool, completionHandler: (([NSTextCheckingResult]) -> Void)? = nil) { unready("the grammar of a sentence (UITextChecker.requestGrammarChecking)") }
    open func ignoreGrammarRange(_ range: NSRange, inSentence: String) { unready("the grammar of a sentence (UITextChecker.ignoreGrammarRange)") }

    private func knows(_ language: String) -> Bool {
        let plain = language.replacingOccurrences(of: "-", with: "_")
        if Self.languages.contains(plain) { return true }
        if plain.hasPrefix("en_") || ["ar", "bg", "cs", "da", "de", "el", "es", "fi", "fr", "he", "hi", "hr", "hu", "it", "ko", "nb", "nl", "pl", "pt", "ro", "ru", "sk", "sv", "tr", "uk", "vi"].contains(String(plain.prefix(2))) { unready("the words of \(language)") }
        return false
    }
    /// Those of everyday that are right at Apple's (measured) and that the list hasn't
    private static let besides: Set<String> = ["ok", "tv", "lol", "wifi", "zzz", "theatre", "theatres", "café", "cafés", "naïve"]
    private func isRight(_ word: String) -> Bool {
        if ignored.contains(word) || Self.learned.contains(word) { return true }
        let plain = word.replacingOccurrences(of: "\u{2019}", with: "'"), all = Words.all
        if plain != "qi" && all.has(plain) || plain.count == 1 { return true }
        let low = plain.lowercased()
        // `Word`, `WORD` and `wORD` are `word`, and `PARIS` is `Paris`; `paris` is nothing.
        if Self.besides.contains(low) || low != "qi" && all.has(low) { return true }
        if plain == plain.uppercased(), all.has(low.prefix(1).uppercased() + low.dropFirst()) { return true }
        if plain.hasSuffix("'s") || plain.hasSuffix("s'") { return isRight(String(plain.dropLast(plain.hasSuffix("'s") ? 2 : 1))) }
        return false
    }
    /// Where the words are in a part of a text: letters, and an apostrophe between two of them. What has a digit in it isn't one.
    private func words(of text: NSString, in range: NSRange) -> [NSRange] {
        var out: [NSRange] = [], from = -1, number = false
        let end = min(NSMaxRange(range), text.length)
        func letter(_ i: Int) -> Bool { i < end && (Unicode.Scalar(text.character(at: i)).map { $0.properties.isAlphabetic || $0.properties.generalCategory == .nonspacingMark } ?? false) }
        func digit(_ i: Int) -> Bool { i < end && (48...57).contains(text.character(at: i)) }
        for i in max(range.location, 0)...max(end, 0) {
            let joins = i < end && from >= 0 && (text.character(at: i) == 39 || text.character(at: i) == 0x2019) && letter(i + 1)
            if letter(i) || digit(i) || joins {
                if from < 0 { from = i }
                if digit(i) { number = true }
            } else if from >= 0 {
                if !number { out.append(NSRange(location: from, length: i - from)) }
                (from, number) = (-1, false)
            }
        }
        return out
    }

    open func rangeOfMisspelledWord(in stringToCheck: String, range: NSRange, startingAt startingOffset: Int, wrap wrapFlag: Bool, language: String) -> NSRange {
        let none = NSRange(location: NSNotFound, length: 0)
        guard knows(language) else { return none }
        let text = stringToCheck as NSString, wrong = words(of: text, in: range).lazy.filter { !self.isRight(text.substring(with: $0)) }
        guard var one = wrong.first(where: { $0.location >= startingOffset }) ?? (wrapFlag ? wrong.first : nil) else { return none }
        // What hyphens hold together is wrong as one: `wel-known`.
        func letter(_ i: Int) -> Bool { i >= range.location && i < min(NSMaxRange(range), text.length) && Unicode.Scalar(text.character(at: i)).map { $0.properties.isAlphabetic } ?? false }
        while letter(one.location - 2), text.character(at: one.location - 1) == 45 { one.length += 1; one.location -= 1; while letter(one.location - 1) { one.length += 1; one.location -= 1 } }
        while letter(NSMaxRange(one) + 1), text.character(at: NSMaxRange(one)) == 45 { one.length += 1; while letter(NSMaxRange(one)) { one.length += 1 } }
        return one
    }
    open func guesses(forWordRange range: NSRange, in string: String, language: String) -> [String]? {
        guard knows(language) else { return nil }
        let word = (string as NSString).substring(with: range)
        var out: [String] = []
        for one in Words.all.near(word.replacingOccurrences(of: "\u{2019}", with: "'")) {
            let shown = word.first?.isUppercase == true ? one.prefix(1).uppercased() + one.dropFirst() : one
            if shown != word, !out.contains(shown) { out.append(shown) }
            if out.count == 20 { break }
        }
        return out
    }
    open func completions(forPartialWordRange range: NSRange, in string: String, language: String) -> [String]? {
        guard knows(language) else { return nil }
        let word = (string as NSString).substring(with: range), low = word.lowercased()
        var all = Words.all.beginning(with: word)
        if low != word { all += Words.all.beginning(with: low).map { word + $0.dropFirst(word.count) } }
        // The shorter a word is, the sooner it is meant.
        return all.filter { $0 != word && !$0.hasSuffix("'s") }.sorted { ($0.count, $0) < ($1.count, $1) }.prefix(20).map { $0 }
    }
}
