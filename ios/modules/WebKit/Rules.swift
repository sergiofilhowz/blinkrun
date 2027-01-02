import Foundation

// Lists of rules that say what pages may load: the app's JSON is read here, its patterns become steps of a machine that the pages' side only has to walk
// (`rules.kova` there).

/// One that is read, as the pages get it
final class RuleSet {
    let number = MainActor.assumeIsolated { Pages.number() }, bytes: [UInt8]
    var isTold = false
    init(_ json: String) throws {
        struct Bad: Error { let why: String }
        do {
            guard let all = try? JSONSerialization.jsonObject(with: Data(json.utf8), options: .fragmentsAllowed) else { throw Bad(why: "Failed to parse the JSON String.") }
            guard let all = all as? [Any] else { throw Bad(why: "Invalid input, the top level structure is not an array.") }
            guard !all.isEmpty else { throw Bad(why: "Empty extension.") }
            guard all.count <= 150_000 else { throw Bad(why: "Too many rules in JSON array.") }
            var out = Note()
            out.word(UInt32(all.count))
            for one in all {
                guard let one = one as? [String: Any] else { throw Bad(why: "Invalid object in the top level array.") }
                guard let trigger = one["trigger"] as? [String: Any] else { throw Bad(why: "Invalid trigger object.") }
                try Self.reads(trigger, &out) { Bad(why: $0) }
                guard let action = one["action"] as? [String: Any] else { throw Bad(why: "Invalid action object.") }
                guard let type = action["type"] as? String, let n = ["block", "block-cookies", "css-display-none", "ignore-previous-rules", "make-https"].firstIndex(of: type) else { throw Bad(why: "Invalid action type.") }
                let selector = action["selector"] as? String
                if n == 2, selector == nil { throw Bad(why: "Invalid css-display-none action type. Requires a selector.") }
                out.byte(UInt8(n))
                out.text(n == 2 ? selector! : "")
            }
            bytes = out.bytes
        } catch let e as Bad { throw WKError(.contentRuleListStoreCompileFailed, userInfo: [NSHelpAnchorErrorKey: "Rule list compilation failed: " + e.why]) }
    }

    private static let kinds: [String: UInt32] = ["document": 3, "top-document": 1, "child-document": 2, "image": 4, "style-sheet": 8, "script": 16, "font": 32, "fetch": 64, "websocket": 128, "other": 256, "raw": 64 | 128 | 256, "svg-document": 512, "media": 1024, "popup": 2048, "ping": 4096]
    private static func reads(_ t: [String: Any], _ out: inout Note, _ bad: (String) -> any Error) throws {
        guard let filter = t["url-filter"] as? String, !filter.isEmpty else { throw bad("Invalid url-filter object.") }
        func pattern(_ s: String, _ exact: Bool) throws { guard let p = Steps(s, exact) else { throw bad("Invalid or unsupported regular expression.") }; p.writes(&out) }
        func marks(_ name: String, _ all: [String: UInt32]) throws -> UInt32 {
            guard let given = t[name] else { return 0 }
            guard let list = given as? [Any] else { throw bad("Invalid trigger flags array.") }
            return try list.reduce(0) { guard let s = $1 as? String, let n = all[s] else { throw bad("Invalid string in the trigger flags array.") }; return $0 | n }
        }
        try pattern(filter, t["url-filter-is-case-sensitive"] as? Bool ?? false)
        let of = try marks("resource-type", kinds)
        if of & 2048 != 0 { unready("rules for the windows that pages open (`popup`)") as Void }
        out.word(of)
        out.byte(UInt8(try marks("load-type", ["first-party": 1, "third-party": 2])))
        out.byte(UInt8(try marks("load-context", ["top-frame": 1, "child-frame": 2])))
        out.text((t["request-method"] as? String ?? "").uppercased())
        let ways = ["if-domain", "unless-domain", "if-top-url", "unless-top-url", "if-frame-url", "unless-frame-url"], given = ways.indices.filter { t[ways[$0]] != nil }
        guard given.count <= 1 else { throw bad("A trigger cannot have more than one condition (if-domain, unless-domain, if-top-url, or unless-top-url)") }
        guard let way = given.first else { return out.byte(0) }
        guard let list = t[ways[way]] as? [Any], !list.isEmpty, let all = list as? [String] else { throw bad("Invalid list of if-domain, unless-domain, if-top-url, or unless-top-url conditions") }
        out.byte(UInt8(way + 1))
        out.word(UInt32(all.count))
        for s in all {
            if way < 2 {
                guard s.allSatisfy({ $0.isASCII && !$0.isUppercase }) else { throw bad("Domains must be lower case ASCII. Use punycode to encode non-ASCII characters.") }
                // `*` before it: what is below it too.
                let below = s.hasPrefix("*"), name = (below ? String(s.dropFirst()) : s).replacingOccurrences(of: ".", with: "\\.")
                try pattern("^[^:]+:(//)?" + (below ? "([^/]*\\.)?" : "") + name + "[:/]", true)
            } else { try pattern(s, t["top-url-filter-is-case-sensitive"] as? Bool ?? false) }
        }
    }
}

/// What a pattern asks of an address, as steps for a machine that is at many of them at once: 0 a letter of these, 1 that one letter, 2 two ways on,
/// 3 on elsewhere, 4 the end of the address, 5 found. Ways are counted from the first step.
private struct Steps {
    private var bytes: [UInt8] = [], isFirst = false, longest: [UInt8] = []
    private let isExact: Bool
    private var s: [UInt8], at = 0
    /// A run of letters that are there one after the other in all that this finds: looked for first, as that is fast
    private var run: [UInt8] = []
    private mutating func ends() { if run.count > longest.count { longest = run }; run = [] }

    /// Nil for what WebKit's has no machine for: `|`, `{2}`, `\d`, `\b`, `\1`, and what isn't of ASCII
    init?(_ text: String, _ exact: Bool) {
        (s, isExact) = (Array(text.utf8), exact)
        guard s.allSatisfy({ $0 < 128 && $0 > 0 }) else { return nil }
        if s.first == UInt8(ascii: "^") { isFirst = true; at = 1 }
        guard sequence(0), at == s.count else { return nil }
        ends()
        bytes.append(5)
        guard bytes.count < 65536 else { return nil }
    }
    func writes(_ n: inout Note) { n.flag(isFirst); n.flag(isExact); n.data(longest); n.data(bytes) }

    private mutating func sequence(_ depth: Int) -> Bool {
        while at < s.count {
            let c = s[at]
            if c == UInt8(ascii: ")") { return depth > 0 }
            at += 1
            let from = bytes.count
            switch c {
            case UInt8(ascii: "$"):
                // Only at the very end
                guard at == s.count, depth == 0 else { return false }
                ends(); bytes.append(4); continue
            case UInt8(ascii: "("):
                ends()
                let before = longest
                if s[at...].starts(with: Array("?:".utf8)) { at += 2 }
                guard sequence(depth + 1), at < s.count else { return false }
                at += 1
                ends()
                if !atLeastOnce() { longest = before }
            case UInt8(ascii: "["): guard let set = letters() else { return false }; ends(); one(of: set)
            case UInt8(ascii: "."): ends(); one(of: Array(repeating: true, count: 128))
            case UInt8(ascii: "\\"):
                guard at < s.count, let l = escaped() else { return false }
                letter(l)
            case UInt8(ascii: "|"), UInt8(ascii: "{"), UInt8(ascii: "}"), UInt8(ascii: "^"), UInt8(ascii: "*"), UInt8(ascii: "+"), UInt8(ascii: "?"), UInt8(ascii: "]"): return false
            default: letter(c)
            }
            repeats(from)
        }
        return depth == 0
    }
    private func atLeastOnce() -> Bool { at >= s.count || s[at] != UInt8(ascii: "*") && s[at] != UInt8(ascii: "?") }
    private mutating func letter(_ c: UInt8) {
        let l = isExact ? c : Self.low(c)
        if atLeastOnce() { run.append(l) } else { ends() }
        bytes += [1, l]
        if at < s.count, s[at] == UInt8(ascii: "+") { ends() }
    }
    private static func low(_ c: UInt8) -> UInt8 { c >= 65 && c <= 90 ? c + 32 : c }
    private mutating func one(of set: [Bool]) {
        bytes.append(0)
        for i in 0 ..< 16 { bytes.append((0 ..< 8).reduce(0) { $0 | (set[i * 8 + $1] ? 1 << UInt8($1) : 0) }) }
    }
    private mutating func escaped() -> UInt8? {
        let c = s[at]
        at += 1
        switch c {
        case UInt8(ascii: "t"): return 9
        case UInt8(ascii: "n"): return 10
        case UInt8(ascii: "r"): return 13
        case UInt8(ascii: "f"): return 12
        case UInt8(ascii: "v"): return 11
        case 48 ... 57, 65 ... 90, 97 ... 122: return nil
        default: return c
        }
    }
    /// `[a-z0-9]`, `[^/]`
    private mutating func letters() -> [Bool]? {
        var set = [Bool](repeating: false, count: 128), not = false, before: UInt8?
        if at < s.count, s[at] == UInt8(ascii: "^") { not = true; at += 1 }
        func adds(_ a: UInt8, _ b: UInt8) { for c in a ... b { set[Int(c)] = true; if !isExact { if c >= 65 && c <= 90 { set[Int(c) + 32] = true }; if c >= 97 && c <= 122 { set[Int(c) - 32] = true } } } }
        while at < s.count, s[at] != UInt8(ascii: "]") {
            var c = s[at]
            at += 1
            if c == UInt8(ascii: "\\") { guard at < s.count, let e = escaped() else { return nil }; c = e } else if c == UInt8(ascii: "-"), let a = before, at < s.count, s[at] != UInt8(ascii: "]") {
                var b = s[at]
                at += 1
                if b == UInt8(ascii: "\\") { guard at < s.count, let e = escaped() else { return nil }; b = e }
                guard a <= b else { return nil }
                adds(a, b); before = nil; continue
            }
            adds(c, c); before = c
        }
        guard at < s.count else { return nil }
        at += 1
        return not ? set.map { !$0 } : set
    }
    private mutating func repeats(_ from: Int) {
        guard at < s.count else { return }
        func way(_ to: Int) -> [UInt8] { [UInt8(to & 255), UInt8(to >> 8 & 255)] }
        // What is moved up by a step before it goes on further up too.
        func moved(by n: Int) -> [UInt8] {
            var all = Array(bytes[from...]), i = 0
            while i < all.count {
                func moves(_ k: Int) { let to = Int(all[k]) + Int(all[k + 1]) << 8 + n; (all[k], all[k + 1]) = (UInt8(to & 255), UInt8(to >> 8 & 255)) }
                switch all[i] {
                case 0: i += 17
                case 1: i += 2
                case 2: moves(i + 1); moves(i + 3); i += 5
                case 3: moves(i + 1); i += 3
                default: i += 1
                }
            }
            return all
        }
        switch s[at] {
        case UInt8(ascii: "+"): bytes += [2] + way(from) + way(bytes.count + 5)
        case UInt8(ascii: "?"): let all = moved(by: 5); bytes.replaceSubrange(from..., with: [2] + way(from + 5) + way(from + 5 + all.count) + all)
        case UInt8(ascii: "*"): let all = moved(by: 5); bytes.replaceSubrange(from..., with: [2] + way(from + 5) + way(from + 8 + all.count) + all + [3] + way(from))
        default: return
        }
        at += 1
        // `.*?` finds the same.
        if at < s.count, s[at] == UInt8(ascii: "?") { at += 1 }
    }
}

@MainActor @preconcurrency public final class WKContentRuleList: NSObject {
    public let identifier: String
    let set: RuleSet
    init(_ i: String, _ s: RuleSet) { (identifier, set) = (i, s) }
    /// Its number, once the pages have it
    func told() -> UInt32 {
        if !set.isTold { set.isTold = true; var n = Note(.rules, 0); n.word(set.number); n.data(set.bytes); Pages.tell(n) }
        return set.number
    }
}

extension WKContentRuleList {
    /// A page alone, without its pictures, styles, scripts and frames (`loadsSubresources`)
    static let others = WKContentRuleList("", try! RuleSet("""
        [{"trigger": {"url-filter": ".*", "resource-type": ["image", "style-sheet", "script", "font", "raw", "svg-document", "media", "ping", "fetch", "websocket", "other"]}, "action": {"type": "block"}},
         {"trigger": {"url-filter": ".*", "resource-type": ["document"], "load-context": ["child-frame"]}, "action": {"type": "block"}}]
        """))
}

/// Lists stay until they are removed, also for the next time that the app runs.
@MainActor @preconcurrency public final class WKContentRuleListStore: NSObject {
    private static let one = WKContentRuleListStore(url: URL.libraryDirectory.appending(path: "WebKit/ContentRuleLists"))
    public class func `default`() -> WKContentRuleListStore! { one }
    private let folder: URL
    public init!(url: URL!) { folder = url }
    private static let mark = "ContentRuleList-"
    private func file(_ i: String) -> URL { folder.appending(path: Self.mark + (i.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? i)) }
    private func finds(_ i: String) -> WKContentRuleList? { (try? String(contentsOf: file(i), encoding: .utf8)).flatMap { try? RuleSet($0) }.map { WKContentRuleList(i, $0) } }
    private func says<T>(_ x: T, _ h: (@MainActor (T) -> Void)?) { DispatchQueue.main.async { MainActor.assumeIsolated { h?(x) } } }

    public func compileContentRuleList(forIdentifier i: String!, encodedContentRuleList s: String!) async throws -> WKContentRuleList? {
        let made = WKContentRuleList(i, try RuleSet(s))
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? Data(s.utf8).write(to: file(i), options: .atomic)
        return made
    }
    public func compileContentRuleList(forIdentifier i: String!, encodedContentRuleList s: String!, completionHandler h: (@MainActor (WKContentRuleList?, (any Error)?) -> Void)!) { Task { do { let l = try await compileContentRuleList(forIdentifier: i, encodedContentRuleList: s); h?(l, nil) } catch { h?(nil, error) } } }
    public func contentRuleList(forIdentifier i: String!) async throws -> WKContentRuleList? {
        guard let l = finds(i) else { throw WKError(.contentRuleListStoreLookUpFailed, userInfo: [NSHelpAnchorErrorKey: "Rule list lookup failed: Unspecified error during lookup."]) }
        return l
    }
    public func lookUpContentRuleList(forIdentifier i: String!, completionHandler h: (@MainActor (WKContentRuleList?, (any Error)?) -> Void)!) { Task { do { let l = try await contentRuleList(forIdentifier: i); h?(l, nil) } catch { h?(nil, error) } } }
    public func removeContentRuleList(forIdentifier i: String!) async throws {
        do { try FileManager.default.removeItem(at: file(i)) } catch { throw WKError(.contentRuleListStoreRemoveFailed, userInfo: [NSHelpAnchorErrorKey: "Rule list removal failed: Unspecified error during remove."]) }
    }
    public func removeContentRuleList(forIdentifier i: String!, completionHandler h: (@MainActor ((any Error)?) -> Void)!) { Task { do { try await removeContentRuleList(forIdentifier: i); h?(nil) } catch { h?(error) } } }
    public func availableIdentifiers() async -> [String]? { ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).filter { $0.hasPrefix(Self.mark) }.sorted().compactMap { String($0.dropFirst(Self.mark.count)).removingPercentEncoding } }
    public func getAvailableContentRuleListIdentifiers(_ h: (@MainActor ([String]?) -> Void)!) { Task { h?(await availableIdentifiers()) } }
}
