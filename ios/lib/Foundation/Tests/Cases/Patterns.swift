// NSRegularExpression and what String does with one.
func shown(_ s: String, _ r: NSRange) -> String { r.location == NSNotFound ? "none" : "\(r.location)+\(r.length)" }
func all(_ p: String, _ s: String, _ o: NSRegularExpression.Options = [], _ m: NSRegularExpression.MatchingOptions = [], _ r: NSRange? = nil) -> String {
    do {
        let e = try NSRegularExpression(pattern: p, options: o)
        let found = e.matches(in: s, options: m, range: r ?? NSRange(s.startIndex..., in: s))
        return "\(e.numberOfCaptureGroups): " + found.map { f in (0..<f.numberOfRanges).map { shown(s, f.range(at: $0)) }.joined(separator: ",") }.joined(separator: " | ")
    } catch { return "bad \((error as NSError).domain) \((error as NSError).code)" }
}
let words = "The quick brown fox, 42 jumps over 3.14 lazy dogs. foo_bar café naïve — Ünïcödé 日本語 👨‍👩‍👧 x=1; a.b@c.com http://e.f/g?h=i&j \t end\nsecond line\r\nthird LINE\n\n"
topic = "one "
let one = ["a", "The", "[aeiou]", "[^a-z ]+", "\\d+", "\\D+", "\\w+", "\\W+", "\\s+", "\\S+", "\\b\\w", "\\B\\w\\B", "^", "$", "^\\w+", "\\w+$", "\\A\\w+", "\\w+\\s*\\z", "\\w+\\s*\\Z", ".", ".*", ".+", ".+?", "o{2}", "o{1,}", "o{0,1}", "[a-z]{3,5}", "[a-z]{3,5}?", "[a-z]{3,5}+", "(\\w)(\\w)", "(\\w+) (\\w+)", "(?:\\w+) (\\w+)", "(?<first>\\w)\\w*", "(a|e|i)", "cat|dog|fox", "|a", "a|", "(o)?x", "((a)|(b))", "(\\w)\\1", "\\b(\\w+)\\b.*\\b\\1\\b", "(?=o)", "o(?=v)", "o(?!v)", "(?<=o)v", "(?<!o)v", "(?<=qu|br)\\w", "(?i)the", "(?i:l)ine", "t(?i)HE", "(?s).+", "(?m)^\\w+", "(?m)\\w+$", "(?x) \\w + # words\n", "\\p{L}+", "\\p{Lu}", "\\p{Ll}{4,}", "\\P{L}+", "\\p{N}", "\\p{IsAlphabetic}+", "\\p{Han}+", "\\p{Script=Han}", "\\p{Emoji}", "[\\p{L}&&[^a-z]]", "[[:alpha:]]+", "[[:digit:][:space:]]", "[a-c[x-z]]", "[a-z&&[^aeiou]]+", "[a-z--[aeiou]]+", "[\\w.]+@[\\w.]+", "https?://[^\\s]+", "\\u0063af", "\\x{63}af", "\\x63af", "\\x{1F468}", "\\N{LATIN SMALL LETTER A}", "\\t", "\\n", "\\r\\n", "\\R", "\\h", "\\H+", "\\v", "\\X", "\\0101", "\\Qa.b\\E", "[.]", "[\\]]", "[]a]", "[a\\-z]", "[-a]", "[^]]", "\\.", "\\/", "\\-", "é", "e\u{301}", "ï", "(?>\\w+)k", "\\w++k", "x*", "(a*)*", "(a*)+", "(?:)", "()", "(?#note)a", "\\G\\w", "[[a-z]--[b]]", "(\\d+)(?:\\.(\\d+))?", "(?<a>\\d)(?<b>\\d)\\k<a>?", "[\\d\\s]", "[^\\d\\s]+", "\\bfoo", "👨", "[👨a]", "日本.", "(?-i)the", "(?i-s)THE.", "(?w)\\b\\w+\\b", "\\cI", "\\e", "\\a", "\\f", "a{,2}", "x{2", "\\w{2}\\b", "(?=(\\w+))\\w", "(\\w+)\\s\\1", "^$"]
for p in one { say(p, all(p, words)) }
topic = "bad "
for p in ["(", ")", "[", "]", "a)", "(a", "*", "+a", "a**", "a{2,1}", "a{99999999999}", "\\", "[a", "[z-a]", "(?<n>a)(?<n>b)", "\\k<x>", "\\1", "(?<1>a)", "(?P<n>a)", "(?z)", "\\p{Nope}", "\\p", "\\u12", "\\x{110000}", "\\xZ", "{", "}", "a{", "a{1", "a{a}", "(?<=a*)b", "(?<=a{1,3})b", "(?<=a+)b", "\\N{NOPE}", "[[:nope:]]", "(?", "(?<", "a|*", "(?i", "\\q", "\\y", "\\E", "\\i", "\\j", "[a-\\d]", "[]", "[^]", "[\\", "\\c", "(?:", "(?!)", "x{0}", "\\8", "\\K", "\\g1", "(?&a)", "(?1)", "(?|a)", "\\C"] { say(p, all(p, "aab{1} x")) }
topic = "options "
let more = "One two\nONE Two\r\none\u{2028}two \u{85}ONE.TWO a.b"
for (n, o) in [("none", NSRegularExpression.Options()), ("case", .caseInsensitive), ("comments", .allowCommentsAndWhitespace), ("literal", .ignoreMetacharacters), ("dot", .dotMatchesLineSeparators), ("lines", .anchorsMatchLines), ("unix", .useUnixLineSeparators), ("unicode words", .useUnicodeWordBoundaries), ("case lines", [.caseInsensitive, .anchorsMatchLines]), ("unix lines", [.useUnixLineSeparators, .anchorsMatchLines])] {
    for p in ["one", "^one", "one$", "o.*", "a.b", "o n e", "\\bone\\b", "^.*$", "t.o", "(?m)^\\w+$"] { say("\(n) \(p)", all(p, more, o)) }
}
for (n, m) in [("none", NSRegularExpression.MatchingOptions()), ("anchored", .anchored), ("transparent", .withTransparentBounds), ("no anchoring", .withoutAnchoringBounds), ("both", [.withTransparentBounds, .withoutAnchoringBounds])] {
    for (k, r) in [NSRange(location: 0, length: 7), NSRange(location: 4, length: 3), NSRange(location: 5, length: 8), NSRange(location: 1, length: 0)].enumerated() { for p in ["^\\w+", "\\w+$", "\\bw", "(?<=t)w", "w(?=o)", "\\w+", "$", "o\\b"] { say("bounds \(n) \(k) \(p)", all(p, "one two three", [], m, r)) } }
}
topic = "replaced "
func swapped(_ p: String, _ s: String, _ t: String, _ o: NSRegularExpression.Options = []) -> String { (try? NSRegularExpression(pattern: p, options: o))?.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: t) ?? "bad" }
for (p, s, t) in [("a", "banana", "o"), ("(a)(n)", "banana", "$2$1"), ("a", "banana", "$0$0"), ("a", "banana", "\\$0"), ("a", "banana", "$1"), ("(a)", "banana", "$12"), ("(a)", "banana", "$1x$"), ("a", "banana", "\\n\\t"), ("a", "banana", "\\\\"), ("", "abc", "-"), ("x*", "abc", "-"), ("$", "abc", "!"), ("^", "abc", "!"), ("(?<n>a)", "banana", "${n}"), ("(b)?a", "banana", "[$1]"), ("\\s+", " a  b ", ""), ("(.)", "a👍b", "$1$1"), ("é", "é e\u{301}", "_"), ("(a)(b)(c)(d)(e)(f)(g)(h)(i)(j)", "abcdefghij", "$10$1$11"), ("a", "banana", ""), ("[aeiou]", "Education", "<$0>")] { say("\(p) \(t)", swapped(p, s, t)) }
do {
    let e = try! NSRegularExpression(pattern: "(\\w)(\\d)?"), s = "a1 b c3", whole = NSRange(s.startIndex..., in: s)
    say("counts", [e.numberOfMatches(in: s, range: whole), e.rangeOfFirstMatch(in: s, range: whole).length, e.rangeOfFirstMatch(in: "-", range: NSRange(location: 0, length: 1)).location == NSNotFound ? -1 : 0])
    var n = 0; e.enumerateMatches(in: s, range: whole) { m, f, stop in n += 1; if n == 2 { stop.pointee = true } }; say("stopped", n)
    let m = e.firstMatch(in: s, range: whole)!; say("match", ["\(m.range)", "\(m.numberOfRanges)", "\(m.range(at: 2))", "\(m.resultType == .regularExpression)", "\(m.regularExpression == e)"])
    say("mutable", { let t = NSMutableString(string: s); let c = e.replaceMatches(in: t, range: whole, withTemplate: "<$1>"); return "\(c) \(t)" }())
    say("template", e.replacementString(for: m, in: s, offset: 0, template: "$1-$2-$0"))
    say("escaped", [NSRegularExpression.escapedPattern(for: "a.b*c[d]e(f)g+h?i^j$k{l}m|n\\o/p-q r#s&t"), NSRegularExpression.escapedTemplate(for: "a$1\\b")])
    let named = try! NSRegularExpression(pattern: "(?<year>\\d{4})-(?<month>\\d\\d)"), d = "on 2024-07-01", nm = named.firstMatch(in: d, range: NSRange(d.startIndex..., in: d))!
    say("named", ["\(nm.range(withName: "year"))", "\(nm.range(withName: "month"))", String(d[Range(nm.range(withName: "year"), in: d)!])])
    say("equal", [e == (try! NSRegularExpression(pattern: "(\\w)(\\d)?")), e.pattern == "(\\w)(\\d)?", e.options == []])
    say("error", { do { _ = try NSRegularExpression(pattern: "("); return "none" } catch { return "\((error as NSError).domain) \((error as NSError).code) \(error.localizedDescription)" } }())
}
topic = "many "
var r = Seeded(s: 11)
let atoms = ["a", "b", "c", ".", "[ab]", "[^a]", "\\w", "\\b", "(a)", "(b|c)", "(?:ab)", "(a|ab)", "(?=b)", "(?!a)", "^", "$", "\\1", "x", "(b+)", "(?<=a)"], places = ["\\b", "(?=b)", "(?!a)", "(?<=a)", "^", "$"], counts = ["", "", "", "*", "+", "?", "{2}", "{1,2}", "*?", "+?", "??", "*+", "{0,3}?"]
for i in 0..<900 {
    let p = "(" + (0..<Int.random(in: 1...5, using: &r)).map { _ in let a = atoms.randomElement(using: &r)!, c = counts.randomElement(using: &r)!; return places.contains(a) ? a : a + c }.joined() + (i % 3 == 0 ? "|" + atoms.randomElement(using: &r)! : "") + ")"
    let s = (0..<Int.random(in: 0...12, using: &r)).map { _ in ["a", "b", "c", "x", "a", "b", " "].randomElement(using: &r)! }.joined()
    say("\(p) on '\(s)'", all(p, s))
}
topic = "more "
for p in ["^*", "\\b+", "$?", "(?=a)*", "(?=a)+", "a{2}{3}", "a*{2}", "a?*", "(?<a_b>a)", "(?<ab1>a)", "(?<é>a)", "[\\q]", "[\\a-z]", "\\cA", "[a-\\n]", "(?<=(a)\\1)b", "(?<=\\X)b", "(?<=a|ab)b", "(?<=a{0,3}b?)x", "\\0", "\\08", "\\400", "\\u{61}", "[a&&b", "[a&b]", "[a--b]", "[a-]", "[-]", "[a-b-c]", "[a[b]c]", "[\\w-z]", "[z-\\w]", "x{,3}", "x{1,", "(?i)(?-i)", "(?is-m:a)", "(?-)", "(?i", "\\U0001F468", "\\U00110000", "[\\]", "a|b|", "(|a)+", "(a?)*?b", "\\Qab", "[\\Qa]\\E]", "\\p{L", "\\pL", "\\PL", "\\p{^L}", "[:alpha:]", "[^[:^alpha:]]", "\\A\\z", "(?<n>a)\\k<n>", "\\k<n>(?<n>a)", "\\2(a)", "(a)\\2", "(a)\\10", "[a-a]", "\\x{}", "\\x{61", "\\xg", "(?<n>a)(?<N>b)", "(?#", "(?#a)", "(?:a", "a{0}", "a{0,0}", "[]", "[^", "[[a]", "[a]]", "\\N{DIGIT ONE}", "\\N", "(?x)a#b\nb", "(?x)[a b]", "(?x)a {2}"] { say(p, all(p, "aab{1} x\u{1F468}ab1")) }
