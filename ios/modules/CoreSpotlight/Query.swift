// Looking for things in the index: by what their attributes are, in the language of queries, or by the words that somebody writes.

// MARK: The language: `title == "paris*"cd && InRange(dueDate, $time.today(-10), $time.today)`

indirect enum Query {
    case all([Query]), any([Query]), not(Query), means(String, Sign, Value)
    enum Sign: String { case equal = "==", other = "!=", below = "<", above = ">", most = "<=", least = ">=" }
    /// A text with `*` where anything may be, a number, or a stretch of time
    enum Value { case text(Pattern), number(Double), time(Date, Date) }

    func fits(_ i: CSSearchableItem) -> Bool {
        switch self {
        case .all(let q): q.allSatisfy { $0.fits(i) }
        case .any(let q): q.contains { $0.fits(i) }
        case .not(let q): !q.fits(i)
        case .means(let name, .other, let v): !Query.means(name, .equal, v).fits(i)
        case .means(let name, let sign, let v):
            switch name {
            case "*", "**": i.attributeSet.words.contains { Self.fits($0, sign, v) }
            case "uniqueIdentifier": Self.fits(i.uniqueIdentifier, sign, v)
            case "domainIdentifier": Self.fits(i.domainIdentifier ?? i.attributeSet.all[name], sign, v)
            default: Self.fits(i.attributeSet.all[name], sign, v)
            }
        }
    }
    /// Of several values one is enough.
    private static func fits(_ v: Any?, _ s: Sign, _ w: Value) -> Bool {
        guard let v else { return false }
        if case .text(let p) = w, p.isAnything { return true }
        switch v {
        case let d as Date:
            switch w {
            case .time(let a, let b): return holds(s, d < a ? -1 : d >= b && b > a || d > b ? 1 : 0)
            case .number(let n): return holds(s, sign(d.timeIntervalSinceReferenceDate - n))
            case .text(let p): return Double(p.plain).map { holds(s, sign(d.timeIntervalSinceReferenceDate - $0)) } ?? false
            }
        case let n as NSNumber:
            switch w {
            case .number(let m): return holds(s, sign(n.doubleValue - m))
            case .text(let p): return Double(p.plain).map { holds(s, sign(n.doubleValue - $0)) } ?? false
            case .time: return false
            }
        case let all as [Any]: return all.contains { fits($0, s, w) }
        default:
            let p: Pattern = switch w { case .text(let p): p; case .number(let n): Pattern("\(NSNumber(value: n))", ""); case .time: Pattern("", "") }
            return s == .equal && CSSearchableItemAttributeSet.texts(v).contains { p.fits($0) }
        }
    }
    private static func sign(_ d: Double) -> Int { d < 0 ? -1 : d > 0 ? 1 : 0 }
    private static func holds(_ s: Sign, _ o: Int) -> Bool { switch s { case .equal: o == 0; case .other: o != 0; case .below: o < 0; case .above: o > 0; case .most: o <= 0; case .least: o >= 0 } }
}
struct Pattern {
    /// Nil stands for anything.
    private let parts: [Character?], folds: String.CompareOptions, byWord: Bool
    let plain: String
    init(_ s: String, _ modifiers: String) {
        var all: [Character?] = [], text = "", quoted = false
        for c in s { if quoted { all.append(c); text.append(c); quoted = false } else if c == "\\" { quoted = true } else if c == "*" { if all.last != .some(nil) { all.append(nil) } } else { all.append(c); text.append(c) } }
        folds = [modifiers.contains("c") ? .caseInsensitive : [], modifiers.contains("d") ? .diacriticInsensitive : []]
        let f = folds
        (byWord, plain) = (modifiers.contains("w") || modifiers.contains("t"), text)
        parts = f.isEmpty ? all : all.map { $0.flatMap { Pattern.folded($0, f) } }
    }
    private static func folded(_ c: Character, _ f: String.CompareOptions) -> Character { let s = String(c).folding(options: f, locale: nil); return s.count == 1 ? s.first! : c }
    var isAnything: Bool { parts.count == 1 && parts[0] == nil }
    func fits(_ text: String) -> Bool {
        if !byWord, parts.count > 2, parts.first! == nil, parts.last! == nil, !parts.dropFirst().dropLast().contains(nil) { return text.range(of: plain, options: folds) != nil }
        let raw = Array(text), s = folds.isEmpty ? raw : raw.map { Self.folded($0, folds) }
        guard byWord else { return goes(0, s, 0) { $0 == s.count } }
        /// A word also begins where a capital follows a small letter.
        func edge(_ i: Int) -> Bool { i == 0 || i == raw.count || !isWord(raw[i - 1]) || !isWord(raw[i]) || raw[i - 1].isLowercase && raw[i].isUppercase }
        return (0...s.count).contains { edge($0) && goes(0, s, $0, edge) }
    }
    private func isWord(_ c: Character) -> Bool { c.isLetter || c.isNumber }
    /// Whether the rest of the pattern can go on from there and end where it may
    private func goes(_ p: Int, _ s: [Character], _ at: Int, _ ends: (Int) -> Bool) -> Bool {
        var p = p, i = at
        while p < parts.count, let c = parts[p] { guard i < s.count, s[i] == c else { return false }; p += 1; i += 1 }
        if p == parts.count { return ends(i) }
        return p == parts.count - 1 || (i...s.count).contains { goes(p + 1, s, $0, ends) }
    }
}
/// Nil is given back for what isn't of the language.
struct QueryReader {
    private let s: [Character], now = Date()
    private var i = 0
    static func read(_ q: String) -> Query? { var r = QueryReader(s: Array(q)); guard let one = r.any() else { return nil }; r.skip(); return r.i == r.s.count ? one : nil }
    private init(s: [Character]) { self.s = s }
    private mutating func skip() { while i < s.count, s[i].isWhitespace { i += 1 } }
    private mutating func takes(_ w: String) -> Bool { skip(); guard i + w.count <= s.count, String(s[i..<i + w.count]) == w else { return false }; i += w.count; return true }
    private mutating func run(_ f: (Character) -> Bool) -> String { let a = i; while i < s.count, f(s[i]) { i += 1 }; return String(s[a..<i]) }
    private mutating func any() -> Query? { guard let a = both() else { return nil }; var q = [a]; while takes("||") { guard let b = both() else { return nil }; q.append(b) }; return q.count == 1 ? a : .any(q) }
    private mutating func both() -> Query? { guard let a = one() else { return nil }; var q = [a]; while takes("&&") { guard let b = one() else { return nil }; q.append(b) }; return q.count == 1 ? a : .all(q) }
    private mutating func one() -> Query? {
        if takes("(") { guard let q = any(), takes(")") else { return nil }; return q }
        if takes("!") { return one().map { .not($0) } }
        skip()
        let name = run { $0.isLetter || $0.isNumber || $0 == "_" || $0 == "." || $0 == ":" || $0 == "*" || $0 == "-" }
        if name.isEmpty { return nil }
        if name == "InRange" {
            guard takes("(") else { return nil }
            skip()
            let n = run { $0 != "," && !$0.isWhitespace }
            guard !n.isEmpty, takes(","), let a = value(), takes(","), let b = value(), takes(")") else { return nil }
            return .all([.means(n, .least, a), .means(n, .most, b)])
        }
        for sign in [Query.Sign.equal, .other, .most, .least, .below, .above] where takes(sign.rawValue) { return value().map { .means(name, sign, $0) } }
        return nil
    }
    private mutating func value() -> Query.Value? {
        skip()
        guard i < s.count else { return nil }
        if s[i] == "\"" || s[i] == "'" {
            let end = s[i]
            var text = ""
            i += 1
            while i < s.count, s[i] != end { if s[i] == "\\", i + 1 < s.count { text.append(s[i]); i += 1 }; text.append(s[i]); i += 1 }
            guard i < s.count else { return nil }
            i += 1
            return .text(Pattern(text, run { "cdwt".contains($0) }))
        }
        if takes("$time.") {
            let name = run { $0.isLetter || $0 == "_" }
            var given: String?
            if takes("(") { given = run { $0 != ")" }.trimmingCharacters(in: CharacterSet(charactersIn: " \"'")); guard takes(")") else { return nil } }
            return time(name, given)
        }
        return Double(run { $0.isNumber || "+-.eE".contains($0) }).map { .number($0) }
    }
    private func time(_ name: String, _ given: String?) -> Query.Value? {
        if name == "iso" { return given.flatMap { g in ISO8601DateFormatter().date(from: g) ?? { let f = ISO8601DateFormatter(); f.formatOptions = [.withFullDate]; return f.date(from: g) }() }.map { .time($0, $0) } }
        guard let n = given == nil ? 0 : Double(given!) else { return nil }
        if name == "now" { let d = now.addingTimeInterval(n); return .time(d, d) }
        let parts: [String: (Calendar.Component, Int)] = ["today": (.day, 0), "yesterday": (.day, -1), "this_week": (.weekOfYear, 0), "last_week": (.weekOfYear, -1), "this_month": (.month, 0), "this_year": (.year, 0)]
        guard let (part, off) = parts[name], let d = Calendar.current.date(byAdding: part, value: off + Int(n), to: now), let all = Calendar.current.dateInterval(of: part, for: d) else { return nil }
        return .time(all.start, all.end)
    }
}

// MARK: Who asks

open class CSSearchQueryContext: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    // `SourceOptions`, which Apple lists for iOS too, is a Mac's alone: its compiler says so.
    public override init() { super.init() }
    open var fetchAttributes: [String] = [], filterQueries: [String] = [], keyboardLanguage: String?
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(fetchAttributes as NSArray, forKey: "fetchAttributes"); c.encode(filterQueries as NSArray, forKey: "filterQueries"); c.encode(keyboardLanguage, forKey: "keyboardLanguage") }
    public required init?(coder c: NSCoder) {
        super.init()
        (fetchAttributes, filterQueries) = (c.decodeObject(of: [NSArray.self, NSString.self], forKey: "fetchAttributes") as? [String] ?? [], c.decodeObject(of: [NSArray.self, NSString.self], forKey: "filterQueries") as? [String] ?? [])
        keyboardLanguage = c.decodeObject(of: NSString.self, forKey: "keyboardLanguage") as String?
    }
    open func copy(with: NSZone? = nil) -> Any { let c = CSSearchQueryContext(); c.takes(self); return c }
    func takes(_ o: CSSearchQueryContext) { (fetchAttributes, filterQueries, keyboardLanguage) = (o.fetchAttributes, o.filterQueries, o.keyboardLanguage) }
}
open class CSSearchQuery: NSObject, @unchecked Sendable {
    let text: String, context: CSSearchQueryContext?
    public init(queryString q: String, queryContext c: CSSearchQueryContext?) { (text, context) = (q, c?.copy() as? CSSearchQueryContext) }
    public convenience init(queryString q: String, attributes: [String]?) { let c = CSSearchQueryContext(); c.fetchAttributes = attributes ?? []; self.init(queryString: q, queryContext: c) }
    open var foundItemsHandler: (([CSSearchableItem]) -> Void)?, completionHandler: (((any Error)?) -> Void)?, protectionClasses: [FileProtectionType] = []
    open private(set) var isCancelled = false, foundItemCount = 0
    /// Who asks for no attribute gets the names of the things alone.
    func found(_ fits: (CSSearchableItem) -> Bool) throws -> [CSSearchableItem] {
        var filters: [Query] = []
        for f in context?.filterQueries ?? [] { guard let q = QueryReader.read(f) else { throw CSSearchQueryError(.invalidQuery) }; filters.append(q) }
        return CSSearchableIndex.all(protectionClasses).filter { i in fits(i) && filters.allSatisfy { $0.fits(i) } }
    }
    func given(_ i: CSSearchableItem) -> CSSearchableItem { i.copied(i.attributeSet.only(context?.fetchAttributes ?? [])) }
    func hits() throws -> [CSSearchableItem] {
        guard let q = QueryReader.read(text) else { throw CSSearchQueryError(.invalidQuery) }
        return try found(q.fits).sorted { $0.uniqueIdentifier < $1.uniqueIdentifier }.map(given)
    }
    func begins() throws { let h = try hits(); foundItemCount = h.count; if !h.isEmpty { foundItemsHandler?(h) } }
    open func start() {
        DispatchQueue.global().async {
            do { if self.isCancelled { throw CSSearchQueryError(.cancelled) }; try self.begins(); self.completionHandler?(nil) } catch { self.completionHandler?(error) }
        }
    }
    open func cancel() { isCancelled = true }
    public struct Results: AsyncSequence, @unchecked Sendable {
        public struct Item: _Found, @unchecked Sendable { public var item: CSSearchableItem }
        public typealias Element = Item
        let own: CSSearchQuery
        public struct Iterator: AsyncIteratorProtocol { let own: CSSearchQuery; var left: [CSSearchableItem]?; public mutating func next() async throws -> Item? { if own.isCancelled { throw CSSearchQueryError(.cancelled) }; if left == nil { left = try own.hits().reversed() }; return left!.popLast().map { Item(item: $0) } } }
        public func makeAsyncIterator() -> Iterator { Iterator(own: own) }
    }
    public var results: Results { Results(own: self) }
}

/// What a query gives: the same by its name, and before another by its rank
public protocol _Found: Identifiable, Comparable, Hashable { var item: CSSearchableItem { get } }
extension _Found {
    public var id: String { item.uniqueIdentifier }
    public static func == (a: Self, b: Self) -> Bool { a.id == b.id }
    public static func < (a: Self, b: Self) -> Bool { a.item.compare(byRank: b.item) == .orderedAscending }
    public func hash(into h: inout Hasher) { h.combine(id) }
}

// MARK: What somebody writes into a field

extension NSAttributedString.Key { public static let suggestionHighlight = Self("CSSuggestionHighlightAttribute") }
open class CSSuggestion: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    @_foreign("CSSuggestionKind") public enum SuggestionKind: Int, Sendable { case none, custom, `default` }
    let whole: String, mark: NSRange
    public let suggestionKind: SuggestionKind
    init(_ w: String, _ m: NSRange) { (whole, mark, suggestionKind) = (w, m, .default) }
    /// What was written is marked in it.
    open var localizedAttributedSuggestion: AttributedString { let a = NSMutableAttributedString(string: whole); a.addAttribute(.suggestionHighlight, value: 1, range: mark); return AttributedString(a) }
    open func compare(_ o: CSSuggestion) -> ComparisonResult { whole.localizedStandardCompare(o.whole) }
    /// The shorter way to a word is the likelier one.
    open func compare(byRank o: CSSuggestion) -> ComparisonResult { whole.count == o.whole.count ? compare(o) : whole.count < o.whole.count ? .orderedAscending : .orderedDescending }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(whole, forKey: "suggestion"); c.encode(mark.location, forKey: "location"); c.encode(mark.length, forKey: "length"); c.encode(suggestionKind.rawValue, forKey: "kind") }
    public required init?(coder c: NSCoder) { guard let w = c.decodeObject(of: NSString.self, forKey: "suggestion") as String? else { return nil }; (whole, mark, suggestionKind) = (w, NSRange(location: c.decodeInteger(forKey: "location"), length: c.decodeInteger(forKey: "length")), SuggestionKind(rawValue: c.decodeInteger(forKey: "kind")) ?? .default) }
    public func copy(with: NSZone? = nil) -> Any { self }
}
open class CSUserQueryContext: CSSearchQueryContext, @unchecked Sendable {
    private var chosen: CSSuggestion?
    public override init() { super.init() }
    public init(currentSuggestion s: CSSuggestion?) { chosen = s; super.init() }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open var enableRankedResults = true, disableSemanticSearch = false, maxResultCount = 0, maxSuggestionCount = 0, maxRankedResultCount = 0
    open override func copy(with: NSZone? = nil) -> Any { let c = CSUserQueryContext(currentSuggestion: chosen); c.takes(self); (c.enableRankedResults, c.disableSemanticSearch, c.maxResultCount, c.maxSuggestionCount, c.maxRankedResultCount) = (enableRankedResults, disableSemanticSearch, maxResultCount, maxSuggestionCount, maxRankedResultCount); return c }
}
open class CSUserQuery: CSSearchQuery, @unchecked Sendable {
    @_foreign("CSUserInteraction") public enum UserInteractionKind: Int, Sendable { case select, focus; public static var `default`: Self { .select } }
    private var own: CSUserQueryContext { context as? CSUserQueryContext ?? CSUserQueryContext() }
    public init(userQueryString q: String?, userQueryContext c: CSUserQueryContext?) { super.init(queryString: q ?? "", queryContext: c) }
    open class func prepare() {}
    open class func prepareProtectionClasses(_ c: [FileProtectionType]) {}
    open var foundSuggestionsHandler: (([CSSuggestion]) -> Void)?
    open private(set) var foundSuggestionCount = 0
    private static func plain(_ s: String) -> String { s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil) }
    private static func split(_ s: String) -> [Substring] { s.split { !$0.isLetter && !$0.isNumber } }
    private static func only(_ n: Int, _ a: [CSSearchableItem]) -> [CSSearchableItem] { n > 0 ? Array(a.prefix(n)) : a }
    /// Each word that is written begins one of the thing's. What a name begins with counts most, and then how long ago it was made matters.
    override func hits() throws -> [CSSearchableItem] {
        if !own.disableSemanticSearch { _noted("Spotlight looks for words here, not for what they mean") }
        let asked = Self.split(Self.plain(text)).map(String.init)
        if asked.isEmpty { return [] }
        var ranks: [String: Double] = [:]
        var all = try found { i in
            var sum = 0.0, left = asked
            for (n, w) in i.attributeSet.words.enumerated() {
                let words = Self.split(Self.plain(w))
                left.removeAll { a in guard let k = words.firstIndex(where: { $0.hasPrefix(a) }) else { return false }; sum += (words[k].count == a.count ? 2 : 1) / Double(1 + n) / Double(1 + min(k, 4)); return true }
                if left.isEmpty { break }
            }
            ranks[i.uniqueIdentifier] = sum + (i.attributeSet.rankingHint?.doubleValue ?? 0) / 100
            return left.isEmpty
        }.map(\.self)
        all.sort { let a = ranks[$0.uniqueIdentifier]!, b = ranks[$1.uniqueIdentifier]!; return own.enableRankedResults && a != b ? a > b : $0.uniqueIdentifier < $1.uniqueIdentifier }
        all = Self.only(own.maxResultCount, own.enableRankedResults ? Self.only(own.maxRankedResultCount, all) : all)
        return all.map { let i = given($0); i.rank = ranks[i.uniqueIdentifier]!; return i }
    }
    /// How the last word may go on, by the words that are in the index
    func ways() throws -> [CSSuggestion] {
        guard let last = Self.split(text).last, text.last?.isWhitespace == false else { return [] }
        let begun = Self.plain(String(last)), before = String(text[..<last.startIndex])
        var seen: [String: String] = [:]
        for i in try found({ _ in true }) { for w in i.attributeSet.words { for one in Self.split(w) where one.count > begun.count && Self.plain(String(one)).hasPrefix(begun) { seen[Self.plain(String(one))] = one.lowercased() } } }
        let all = seen.values.map { CSSuggestion(before + $0, NSRange(location: 0, length: (text as NSString).length)) }.sorted { $0.compare(byRank: $1) == .orderedAscending }
        return own.maxSuggestionCount > 0 ? Array(all.prefix(own.maxSuggestionCount)) : all
    }
    override func begins() throws { let w = try ways(); foundSuggestionCount = w.count; if !w.isEmpty { foundSuggestionsHandler?(w) }; try super.begins() }
    open func userEngaged(_ i: Item, visibleItems: [Item], interaction: UserInteractionKind) {}
    open func userEngaged(_ s: Suggestion, visibleSuggestions: [Suggestion], interaction: UserInteractionKind) {}
    public struct Item: _Found, @unchecked Sendable { public var item: CSSearchableItem }
    public struct Suggestion: Identifiable, Comparable, Hashable, @unchecked Sendable {
        public var suggestion: CSSuggestion
        public var id: String { suggestion.whole }
        public static func == (a: Self, b: Self) -> Bool { a.id == b.id }
        public static func < (a: Self, b: Self) -> Bool { a.suggestion.compare(byRank: b.suggestion) == .orderedAscending }
        public func hash(into h: inout Hasher) { h.combine(id) }
    }
    public struct Suggestions: AsyncSequence, @unchecked Sendable {
        public typealias Element = Suggestion
        let own: CSUserQuery
        public struct Iterator: AsyncIteratorProtocol { let own: CSUserQuery; var left: [CSSuggestion]?; public mutating func next() async throws -> Suggestion? { if own.isCancelled { throw CSSearchQueryError(.cancelled) }; if left == nil { left = try own.ways().reversed() }; return left!.popLast().map { Suggestion(suggestion: $0) } } }
        public func makeAsyncIterator() -> Iterator { Iterator(own: own) }
    }
    public struct Responses: AsyncSequence, @unchecked Sendable {
        public enum Response: Identifiable, Hashable, @unchecked Sendable { case item(Item), suggestion(Suggestion); public var id: String { switch self { case .item(let i): i.id; case .suggestion(let s): s.id } } }
        public typealias Element = Response
        let own: CSUserQuery
        public struct Iterator: AsyncIteratorProtocol { let own: CSUserQuery; var left: [Response]?; public mutating func next() async throws -> Response? { if own.isCancelled { throw CSSearchQueryError(.cancelled) }; if left == nil { left = (try own.ways().map { .suggestion(Suggestion(suggestion: $0)) } + own.hits().map { .item(Item(item: $0)) }).reversed() }; return left!.popLast() } }
        public func makeAsyncIterator() -> Iterator { Iterator(own: own) }
    }
    public var suggestions: Suggestions { Suggestions(own: self) }
    public var responses: Responses { Responses(own: self) }
}
