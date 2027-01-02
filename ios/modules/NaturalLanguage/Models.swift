import CoreML
// Words with labels that an app gives, tables of how near words are to each other, and models that were trained elsewhere.

/// A model of Core ML begins with the number of its form; all else is no model at all.
private func refused(_ d: Data, _ what: String) -> NSError {
    if d.first == 8 { unready(what) }
    return NSError(domain: "NLNaturalLanguageErrorDomain", code: 7, userInfo: [NSLocalizedDescriptionKey: "Unsupported model"])
}
/// Terms and what they are. An app's own, which a tagger asks before all else.
open class NLGazetteer: NSObject, @unchecked Sendable {
    private struct Held: Codable { var language: String?, terms: [String: [String]] }
    private let labels: [String: String]
    public let data: Data, language: NLLanguage?
    /// How many words its longest term has
    let longest: Int
    private init(held h: Held) throws {
        var all: [String: String] = [:]
        for (label, terms) in h.terms.sorted(by: { $0.key < $1.key }) { for t in terms { all[Self.plain(t)] = label } }
        (labels, language, data) = (all, h.language.map { NLLanguage($0) }, try JSONEncoder().encode(h))
        longest = all.keys.map { NLTokenizer.cut($0, .word).count }.max() ?? 0
        super.init()
    }
    private static func plain(_ s: String) -> String { s.lowercased() }
    public convenience init(dictionary d: [String: [String]], language l: NLLanguage?) throws { try self.init(held: Held(language: l?.rawValue, terms: d)) }
    /// One that was written here; Create ML has a form of its own.
    public convenience init(data d: Data) throws {
        guard let h = try? JSONDecoder().decode(Held.self, from: d) else { throw refused(d, "a table of terms that Create ML made") }
        try self.init(held: h)
    }
    public convenience init(contentsOf u: URL) throws { try self.init(data: try Data(contentsOf: u)) }
    open class func write(_ d: [String: [String]], language l: NLLanguage?, to u: URL) throws { try NLGazetteer(dictionary: d, language: l).data.write(to: u) }
    open func label(for s: String) -> String? { labels[Self.plain(s)] }
}

@_foreign public enum NLDistanceType: Int, Sendable { case cosine }
public typealias NLDistance = Double
/// How near words are to each other. An app can bring a table of its own; those of Apple's, which know whole languages, aren't here.
open class NLEmbedding: NSObject, @unchecked Sendable {
    private struct Held: Codable { var language: String?, revision: Int, words: [String: [Double]] }
    private let held: Held
    private init(held h: Held) { held = h; super.init() }
    /// The languages that Apple has tables for
    private static let known: Set<NLLanguage> = [.english, .spanish, .french, .italian, .german, .portuguese, .simplifiedChinese]
    private static func apples(_ what: String, _ l: NLLanguage) -> NLEmbedding? { known.contains(l) ? unready("how near \(what) are to each other: NLEmbedding") : nil }
    open class func wordEmbedding(for l: NLLanguage) -> NLEmbedding? { apples("words", l) }
    open class func wordEmbedding(for l: NLLanguage, revision: Int) -> NLEmbedding? { apples("words", l) }
    open class func sentenceEmbedding(for l: NLLanguage) -> NLEmbedding? { apples("sentences", l) }
    open class func sentenceEmbedding(for l: NLLanguage, revision: Int) -> NLEmbedding? { apples("sentences", l) }
    open class func supportedRevisions(for l: NLLanguage) -> IndexSet { known.contains(l) ? [1] : [] }
    open class func currentRevision(for l: NLLanguage) -> Int { known.contains(l) ? 1 : 0 }
    open class func supportedSentenceEmbeddingRevisions(for l: NLLanguage) -> IndexSet { known.contains(l) ? [1] : [] }
    open class func currentSentenceEmbeddingRevision(for l: NLLanguage) -> Int { known.contains(l) ? 1 : 0 }
    /// One that was written here; Create ML has a form of its own.
    public convenience init(contentsOf u: URL) throws {
        let d = try Data(contentsOf: u)
        guard let h = try? JSONDecoder().decode(Held.self, from: d) else { throw refused(d, "a table of how near words are to each other, made by Create ML") }
        self.init(held: h)
    }
    open class func write(_ d: [String: [Double]], language l: NLLanguage?, revision: Int, to u: URL) throws {
        let n = d.values.first?.count ?? 0
        guard n > 0, d.values.allSatisfy({ $0.count == n }) else { throw NSError(domain: "NLNaturalLanguageErrorDomain", code: 7, userInfo: [NSLocalizedDescriptionKey: "The vectors of a word embedding must all be of one length"]) }
        try JSONEncoder().encode(Held(language: l?.rawValue, revision: revision, words: d)).write(to: u)
    }
    open var dimension: Int { held.words.first?.value.count ?? 0 }
    open var vocabularySize: Int { held.words.count }
    open var language: NLLanguage? { held.language.map { NLLanguage($0) } }
    open var revision: Int { held.revision }
    open func contains(_ s: String) -> Bool { held.words[s] != nil }
    open func vector(for s: String) -> [Double]? { held.words[s] }
    /// How far apart two ways are: the square root of twice what their cosine lacks to one. 0 is the same way, 2 the opposite one.
    private static func apart(_ a: [Double], _ b: [Double]) -> Double {
        var (ab, aa, bb) = (0.0, 0.0, 0.0)
        for (x, y) in zip(a, b) { ab += x * y; aa += x * x; bb += y * y }
        return aa > 0 && bb > 0 ? max(0, 2 - 2 * ab / (aa * bb).squareRoot()).squareRoot() : 2
    }
    /// As far as can be if it doesn't know one of them.
    open func distance(between a: String, and b: String, distanceType: NLDistanceType = .cosine) -> NLDistance {
        guard let a = vector(for: a), let b = vector(for: b) else { return 2 }
        return Self.apart(a, b)
    }
    open func neighbors(for v: [Double], maximumCount n: Int, distanceType: NLDistanceType = .cosine) -> [(String, NLDistance)] { near(v, n, but: nil) }
    open func neighbors(for s: String, maximumCount n: Int, distanceType: NLDistanceType = .cosine) -> [(String, NLDistance)] { vector(for: s).map { near($0, n, but: s) } ?? [] }
    private func near(_ v: [Double], _ n: Int, but own: String?) -> [(String, NLDistance)] {
        guard v.count == dimension else { return [] }
        return Array(held.words.filter { $0.key != own }.map { ($0.key, Self.apart(v, $0.value)) }.sorted { ($0.1, $0.0) < ($1.1, $1.0) }.prefix(n))
    }
    open func enumerateNeighbors(for s: String, maximumCount n: Int, distanceType: NLDistanceType = .cosine, using f: (String, NLDistance) -> Bool) { for (w, d) in neighbors(for: s, maximumCount: n) { if !f(w, d) { return } } }
    open func enumerateNeighbors(for v: [Double], maximumCount n: Int, distanceType: NLDistanceType = .cosine, using f: (String, NLDistance) -> Bool) { for (w, d) in neighbors(for: v, maximumCount: n) { if !f(w, d) { return } } }
}

@_foreign public struct NLScript: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(_ s: String) { rawValue = s }
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let undetermined = Self("Zyyy"), arabic = Self("Arab"), armenian = Self("Armn"), bengali = Self("Beng"), canadianAboriginalSyllabics = Self("Cans"), cherokee = Self("Cher"), cyrillic = Self("Cyrl"), devanagari = Self("Deva")
    public static let ethiopic = Self("Ethi"), georgian = Self("Geor"), greek = Self("Grek"), gujarati = Self("Gujr"), gurmukhi = Self("Guru"), hebrew = Self("Hebr"), japanese = Self("Jpan"), kannada = Self("Knda"), khmer = Self("Khmr"), korean = Self("Kore")
    public static let lao = Self("Laoo"), latin = Self("Latn"), malayalam = Self("Mlym"), mongolian = Self("Mong"), myanmar = Self("Mymr"), oriya = Self("Orya"), simplifiedChinese = Self("Hans"), sinhala = Self("Sinh"), tamil = Self("Taml"), telugu = Self("Telu")
    public static let thai = Self("Thai"), tibetan = Self("Tibt"), traditionalChinese = Self("Hant")
}
@_foreign public struct NLContextualEmbeddingKey: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(_ s: String) { rawValue = s }
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let languages = Self("languages"), scripts = Self("scripts"), revision = Self("revision")
}
/// What each word of a sentence means there, as numbers. A phone gets what it needs for that from Apple; one that can't says that it isn't there, and so
/// it is here.
open class NLContextualEmbedding: NSObject, @unchecked Sendable {
    @_foreign("NLContextualEmbeddingAssetsResult") public enum AssetsResult: Int, Sendable { case available, notAvailable, error }
    private static let latin: [NLLanguage] = [.croatian, .czech, .danish, .dutch, .english, .finnish, .french, .german, .hungarian, .indonesian, .italian, .norwegian, .polish, .portuguese, .romanian, .slovak, .swedish, .spanish, .turkish, .vietnamese]
    private static let all: [(script: NLScript, languages: [NLLanguage])] = [(.latin, latin), (.cyrillic, [.bulgarian, .kazakh, .russian, .ukrainian]), (.simplifiedChinese, [.simplifiedChinese, .traditionalChinese, .japanese, .korean]), (.arabic, [.arabic]), (.thai, [.thai]), (.devanagari, [.hindi, .marathi])]
    public let languages: [NLLanguage], scripts: [NLScript], modelIdentifier: String
    private init(_ one: (script: NLScript, languages: [NLLanguage])) { (languages, scripts, modelIdentifier) = (one.languages, [one.script], "nl.contextual.\(one.script.rawValue)"); super.init() }
    public convenience init?(language l: NLLanguage) { guard let one = Self.all.first(where: { $0.languages.contains(l) }) else { return nil }; self.init(one) }
    public convenience init?(script s: NLScript) { guard let one = Self.all.first(where: { $0.script == s }) else { return nil }; self.init(one) }
    public convenience init?(modelIdentifier m: String) { guard let one = Self.all.first(where: { "nl.contextual.\($0.script.rawValue)" == m }) else { return nil }; self.init(one) }
    open class func contextualEmbeddings(forValues d: [NLContextualEmbeddingKey: Any]) -> [NLContextualEmbedding] {
        all.filter { one in
            (d[.languages] as? [NLLanguage] ?? []).allSatisfy { one.languages.contains($0) } && (d[.scripts] as? [NLScript] ?? []).allSatisfy { $0 == one.script } && (d[.revision] as? Int ?? 1) == 1
        }.map { NLContextualEmbedding($0) }
    }
    open var dimension: Int { 512 }
    open var maximumSequenceLength: Int { 256 }
    open var revision: Int { 1 }
    open var hasAvailableAssets: Bool { false }
    open func requestAssets(completionHandler f: @escaping @Sendable (AssetsResult, (any Error)?) -> Void) { DispatchQueue.global().async { f(.notAvailable, nil) } }
    open func requestAssets() async throws -> AssetsResult { .notAvailable }
    private static let lacks = NSError(domain: "NLNaturalLanguageErrorDomain", code: 7, userInfo: [NSLocalizedDescriptionKey: "Failed to load embedding model"])
    open func load() throws { throw Self.lacks }
    open func unload() {}
    open func embeddingResult(for s: String, language: NLLanguage?) throws -> NLContextualEmbeddingResult { throw Self.lacks }
}
/// Nobody has one without what it is made with.
open class NLContextualEmbeddingResult: NSObject, @unchecked Sendable {
    public let string: String, language: NLLanguage, sequenceLength: Int
    private let words: [(range: Range<String.Index>, vector: [Double])]
    init(_ s: String, _ l: NLLanguage, _ all: [(range: Range<String.Index>, vector: [Double])]) { (string, language, sequenceLength, words) = (s, l, all.count, all); super.init() }
    open func enumerateTokenVectors(in r: Range<String.Index>, using f: ([Double], Range<String.Index>) -> Bool) { for one in words where one.range.overlaps(r) { if !f(one.vector, one.range) { return } } }
    open func tokenVector(at i: String.Index) -> ([Double], Range<String.Index>)? { words.first { $0.range.contains(i) }.map { ($0.vector, $0.range) } }
}

// MARK: Models that an app brings

open class NLModelConfiguration: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let type: NLModel.ModelType, language: NLLanguage?, revision: Int
    init(_ t: NLModel.ModelType, _ l: NLLanguage?, _ r: Int) { (type, language, revision) = (t, l, r); super.init() }
    open class func supportedRevisions(for type: NLModel.ModelType) -> IndexSet { [1] }
    open class func currentRevision(for type: NLModel.ModelType) -> Int { 1 }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) {
        guard let t = NLModel.ModelType(rawValue: c.decodeInteger(forKey: "type")) else { return nil }
        (type, language, revision) = (t, (c.decodeObject(of: [NSString.self], forKey: "language") as? String).map { NLLanguage($0) }, c.decodeInteger(forKey: "revision"))
        super.init()
    }
    open func encode(with c: NSCoder) { c.encode(type.rawValue, forKey: "type"); c.encode(language.map { $0.rawValue as NSString }, forKey: "language"); c.encode(revision, forKey: "revision") }
    open func copy(with zone: NSZone? = nil) -> Any { self }
}
/// One that was trained to give a label to a text or to each of its words. What Create ML writes for that is in a form that only Apple knows, so none
/// can be read here.
open class NLModel: NSObject, @unchecked Sendable {
    @_foreign("NLModelType") public enum ModelType: Int, Sendable { case classifier, sequence }
    public init(mlModel: MLModel) throws { unready("a model of Create ML's that gives labels to texts or words (NLModel)") }
    public convenience init(contentsOf u: URL) throws { try self.init(mlModel: try MLModel(contentsOf: u)) }
    public let configuration: NLModelConfiguration
    open func predictedLabel(for s: String) -> String? { predictedLabelHypotheses(for: s, maximumCount: 1).first?.key }
    open func predictedLabels(forTokens t: [String]) -> [String] { predictedLabelHypotheses(forTokens: t, maximumCount: 1).map { $0.first?.key ?? "" } }
    open func predictedLabelHypotheses(for s: String, maximumCount: Int) -> [String: Double] { [:] }
    open func predictedLabelHypotheses(forTokens t: [String], maximumCount: Int) -> [[String: Double]] { t.map { _ in [:] } }
}
