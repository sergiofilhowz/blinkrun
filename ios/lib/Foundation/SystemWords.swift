/// What the system itself says in an app, its buttons, its empty places and what a voice reads of its controls, in the language that the app speaks. Our libraries
/// ask by the English words, which are what they get in English, without reading anything, and in a language that the system doesn't have.
/// `packages/text/tools/system_words.txt` has them all.
struct SystemWords {
    /// What each is in the language of the app; none in English
    static let here: SystemWords? = Bundle.main.preferredLocalizations.first.flatMap { SystemWords($0) }

    private var words: [String: String] = [:], rules: PluralRules
    init?(_ language: String) {
        let l = LocaleData.of(language)
        guard let own = l.language, own != "en" else { return nil }
        let lists = l.places.compactMap { LocaleText.of(String($0.prefix { $0 != "_" }), .system).line("w", $0) }
        guard !lists.isEmpty, let english = LocaleText.of("en", .system).line("w", "en") else { return nil }
        for (i, word) in english.enumerated() { words[word] = lists.lazy.map { $0[i] }.first { !$0.isEmpty } }
        rules = l.counts
    }
    func said(_ english: String) -> String { words[english] ?? english }
    func said(_ english: String, as use: String) -> String { words["\(english), \(use)"] ?? said(english) }
    /// Some have their forms for how many there are, `one:{0} page;other:{0} pages`.
    func said(_ english: String, for n: Int) -> String {
        guard let all = words[english]?.split(separator: ";").map({ $0.split(separator: ":", maxSplits: 1).map(String.init) }) else { return english }
        let form = rules.of(Double(n))
        return (all.first { $0[0] == form } ?? all.last!)[1]
    }
}
extension String {
    /// `Cancel`, `Cancelar`, `إلغاء`
    @_spi(Modules) public init(system english: String) { self = SystemWords.here?.said(english) ?? english }
    /// What says one thing on a button and another as the name of a tab, `Rechercher` and `Recherche`
    @_spi(Modules) public init(system english: String, as use: String) { self = SystemWords.here?.said(english, as: use) ?? english }
    /// `page {0} of {1}`, with what stands there
    @_spi(Modules) public init(system english: String, _ values: String...) { self.init(SystemWords.here?.said(english) ?? english, values) }
    @_spi(Modules) public init(system english: String, _ values: Int...) { self.init(SystemWords.here?.said(english) ?? english, values.map { SystemWords.here == nil ? "\($0)" : $0.formatted() }) }
    /// `{0} pages`, and in English `{0} page` for one; `written` is the number where it isn't written as ever, `00 minutes`.
    @_spi(Modules) public init(system english: String, one: String, _ n: Int, written: String? = nil) {
        if let here = SystemWords.here { self.init(here.said(english, for: n), [written ?? n.formatted()]) } else { self.init(n == 1 ? one : english, [written ?? "\(n)"]) }
    }
    /// `25%`, as a voice says where something stands; the bare one has nothing around what the language writes.
    @_spi(Modules) public init(systemPercent n: Int, bare: Bool = false) {
        guard let here = SystemWords.here else { self = "\(n)%"; return }
        let s = n.formatted(.percent), p = bare ? "{0}%" : here.said("{0}%")
        if p == "{0}%" { self = s } else { self.init(p, [s]) }
    }
    /// A number that is said, in the digits of the language
    @_spi(Modules) public init<V>(systemNumber v: V) {
        switch v {
        case let n as any BinaryInteger where SystemWords.here != nil: self = Int(n).formatted()
        case let n as any BinaryFloatingPoint where SystemWords.here != nil: self = Double(n).formatted()
        default: self = "\(v)"
        }
    }
    private init(_ pattern: String, _ values: [String]) {
        var out = ""
        for (i, part) in pattern.split(separator: "{", omittingEmptySubsequences: false).enumerated() {
            if i > 0, let n = part.first?.wholeNumberValue, n < values.count { out += values[n] + part.dropFirst(2) } else { out += (i > 0 ? "{" : "") + part }
        }
        self = out
    }
}
