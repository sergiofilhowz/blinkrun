@_exported import Foundation
@_spi(Modules) import Foundation
@_foreign public struct NLLanguage: Hashable, Sendable, RawRepresentable {
    public let rawValue: String
    public init(_ s: String) { rawValue = s }
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let undetermined = Self("und"), amharic = Self("am"), arabic = Self("ar"), armenian = Self("hy"), bengali = Self("bn"), bulgarian = Self("bg"), burmese = Self("my"), catalan = Self("ca"), cherokee = Self("chr"), croatian = Self("hr"), czech = Self("cs"), danish = Self("da"), dutch = Self("nl"), english = Self("en"), finnish = Self("fi"), french = Self("fr"), georgian = Self("ka"), german = Self("de"), greek = Self("el"), gujarati = Self("gu"), hebrew = Self("he"), hindi = Self("hi"), hungarian = Self("hu"), icelandic = Self("is"), indonesian = Self("id"), italian = Self("it"), japanese = Self("ja"), kannada = Self("kn"), kazakh = Self("kk"), khmer = Self("km"), korean = Self("ko"), lao = Self("lo"), malay = Self("ms"), malayalam = Self("ml"), marathi = Self("mr"), mongolian = Self("mn"), norwegian = Self("nb"), oriya = Self("or"), persian = Self("fa"), polish = Self("pl"), portuguese = Self("pt"), punjabi = Self("pa"), romanian = Self("ro"), russian = Self("ru"), simplifiedChinese = Self("zh-Hans"), sinhalese = Self("si"), slovak = Self("sk"), spanish = Self("es"), swedish = Self("sv"), tamil = Self("ta"), telugu = Self("te"), thai = Self("th"), tibetan = Self("bo"), traditionalChinese = Self("zh-Hant"), turkish = Self("tr"), ukrainian = Self("uk"), urdu = Self("ur"), vietnamese = Self("vi")
}
/// Which language a text is in, by its letters and then by the small words that each language can't do without. Good for a
/// sentence; of a word or two it isn't sure, and says so.
public final class NLLanguageRecognizer: NSObject {
    private var text = ""
    public var languageHints: [NLLanguage: Double] = [:], languageConstraints: [NLLanguage] = []
    public override init() { super.init() }
    public func processString(_ s: String) { text += s }
    public func reset() { text = "" }
    public var dominantLanguage: NLLanguage? { languageHypotheses(withMaximum: 1).first?.key }
    public func languageHypotheses(withMaximum n: Int) -> [NLLanguage: Double] {
        var all = Dictionary(uniqueKeysWithValues: _languages(of: text).map { (NLLanguage($0.key), $0.value) })
        if !languageConstraints.isEmpty { all = all.filter { languageConstraints.contains($0.key) } }
        for (l, p) in languageHints { if let own = all[l] { all[l] = own * p } }
        let sum = all.values.reduce(0, +)
        guard sum > 0 else { return [:] }
        return Dictionary(uniqueKeysWithValues: all.map { ($0.key, $0.value / sum) }.sorted { $0.1 > $1.1 }.prefix(n))
    }
    public class func dominantLanguage(for s: String) -> NLLanguage? { let r = NLLanguageRecognizer(); r.processString(s); return r.dominantLanguage }
}

/// How near words are to each other, out of Apple's table of them, which isn't here
@_foreign public enum NLDistanceType: Int, Sendable { case cosine }
public typealias NLDistance = Double
open class NLEmbedding: NSObject, @unchecked Sendable {
    open class func wordEmbedding(for l: NLLanguage) -> NLEmbedding? { unready("how near words are to each other: NLEmbedding") }
    open class func wordEmbedding(for l: NLLanguage, revision: Int) -> NLEmbedding? { unready("how near words are to each other: NLEmbedding") }
    open class func sentenceEmbedding(for l: NLLanguage) -> NLEmbedding? { unready("how near sentences are to each other: NLEmbedding") }
    public init(contentsOf u: URL) throws { unready("a table of how near words are to each other") }
    open var dimension: Int { 0 }
    open var vocabularySize: Int { 0 }
    open var language: NLLanguage? { nil }
    open func contains(_ s: String) -> Bool { false }
    open func vector(for s: String) -> [Double]? { nil }
    open func distance(between a: String, and b: String, distanceType: NLDistanceType = .cosine) -> NLDistance { 2 }
    open func neighbors(for s: String, maximumCount: Int, distanceType: NLDistanceType = .cosine) -> [(String, NLDistance)] { [] }
    open func enumerateNeighbors(for s: String, maximumCount: Int, distanceType: NLDistanceType = .cosine, using f: (String, NLDistance) -> Bool) {}
}
