// Texts with attributes, of both kinds, and markdown.
let bold = NSAttributedString.Key("bold"), color = NSAttributedString.Key("color")
func runs(_ s: NSAttributedString) -> [String] {
    var out: [String] = []
    s.enumerateAttributes(in: NSRange(location: 0, length: s.length)) { a, r, _ in out.append("\((s.string as NSString).substring(with: r))\(r)" + a.keys.map { $0.rawValue }.sorted().map { " \($0)=\(a[NSAttributedString.Key($0)]!)" }.joined()) }
    return out
}
topic = "ns "
do {
    let s = NSMutableAttributedString(string: "Hello 👍 world", attributes: [color: "red"])
    say("one", runs(s)); s.addAttribute(bold, value: 1, range: NSRange(location: 6, length: 2)); say("two", runs(s))
    s.addAttributes([bold: 1, color: "blue"], range: NSRange(location: 8, length: 3)); say("three", runs(s)); s.removeAttribute(color, range: NSRange(location: 0, length: 3)); say("less", runs(s))
    s.setAttributes([bold: 2], range: NSRange(location: 2, length: 9)); say("set", runs(s)); s.setAttributes(nil, range: NSRange(location: 4, length: 2)); say("bare", runs(s))
    s.replaceCharacters(in: NSRange(location: 0, length: 5), with: "Bye"); say("replaced", runs(s)); s.replaceCharacters(in: NSRange(location: 3, length: 0), with: "++"); say("put", runs(s)); s.replaceCharacters(in: NSRange(location: 0, length: 0), with: ">"); say("at the start", runs(s))
    s.insert(NSAttributedString(string: "IN", attributes: [color: "c"]), at: 2); say("inserted", runs(s)); s.append(NSAttributedString(string: "end")); say("appended", runs(s)); s.deleteCharacters(in: NSRange(location: 1, length: 6)); say("deleted", runs(s))
    s.mutableString.append("??"); say("through its text", runs(s)); s.mutableString.replaceOccurrences(of: "o", with: "0", options: [], range: NSRange(location: 0, length: s.length)); say("replaced in its text", runs(s))
    say("sub", runs(s.attributedSubstring(from: NSRange(location: 2, length: 6)))); say("text", [s.string, "\(s.length)"])
    var r = NSRange(); let a = s.attributes(at: 3, effectiveRange: &r); say("at", ["\(a.count)", "\(r)"]); _ = s.attribute(bold, at: 3, longestEffectiveRange: &r, in: NSRange(location: 0, length: s.length)); say("longest", "\(r)")
    say("equal", [s.isEqual(to: NSAttributedString(attributedString: s)), s == NSAttributedString(string: s.string), NSAttributedString(string: "a") == NSAttributedString(string: "a"), NSAttributedString(string: "a", attributes: [bold: 1]) == NSAttributedString(string: "a", attributes: [bold: 1]), NSAttributedString(string: "a", attributes: [bold: 1]).isEqual(NSAttributedString(string: "a", attributes: [bold: 2]))])
}
do {
    let s = NSMutableAttributedString(string: "aabbcc"); s.addAttribute(bold, value: 1, range: NSRange(location: 0, length: 2)); s.addAttribute(color, value: "x", range: NSRange(location: 1, length: 3)); s.addAttribute(bold, value: 2, range: NSRange(location: 2, length: 1))
    var seen: [String] = []; s.enumerateAttribute(bold, in: NSRange(location: 0, length: 6)) { v, r, _ in seen.append("\(v ?? "nil") \(r)") }; say("enumerated", seen)
    seen = []; s.enumerateAttribute(bold, in: NSRange(location: 1, length: 4), options: .longestEffectiveRangeNotRequired) { v, r, _ in seen.append("\(v ?? "nil") \(r)") }; say("enumerated short", seen)
    seen = []; s.enumerateAttribute(color, in: NSRange(location: 0, length: 6), options: .reverse) { v, r, stop in seen.append("\(v ?? "nil") \(r)"); if seen.count == 2 { stop.pointee = true } }; say("enumerated back", seen)
    seen = []; s.enumerateAttributes(in: NSRange(location: 0, length: 6), options: .reverse) { a, r, _ in seen.append("\(a.count) \(r)") }; say("all back", seen)
    s.enumerateAttribute(bold, in: NSRange(location: 0, length: 6)) { v, r, _ in if v != nil { s.addAttribute(color, value: "changed", range: r) } }; say("changed inside", runs(s))
    s.setAttributedString(NSAttributedString(string: "zz", attributes: [color: 1])); say("whole", runs(s)); s.replaceCharacters(in: NSRange(location: 0, length: 2), with: ""); say("empty", [s.length, runs(s).count]); s.append(NSAttributedString(string: "q")); say("after empty", runs(s))
    say("described", [NSAttributedString(string: "ab").description, NSAttributedString(string: "ab", attributes: [bold: 1]).description, s.description])
}
topic = "swift "
func looks(_ s: AttributedString) -> [String] { s.runs.map { r in
    var o = String(s[r.range].characters)
    if let l = r.link { o += " link=\(l)" }; if let l = r.languageIdentifier { o += " lang=\(l)" }; if let a = r.alternateDescription { o += " alt=\(a)" }
#if !JUDGE
    if let i = r.inlinePresentationIntent { o += " inline=\(i.rawValue)" }; if let p = r.presentationIntent { o += " block=\(p.components.map { "\($0.kind.debugDescription.prefix(20)) \($0.identity)" })" }; if let u = r.imageURL { o += " image=\(u)" }; if let d = r.listItemDelimiter { o += " delim=\(d)" }
#endif
    return o
} }
do {
    var s = AttributedString("Hello 👍 world"); say("plain", looks(s)); s.languageIdentifier = "en"; say("all", looks(s))
    let r = s.range(of: "world")!; s[r].link = URL(string: "http://a"); say("part", looks(s)); s[r].languageIdentifier = nil; say("less", looks(s)); say("read", ["\(s.languageIdentifier ?? "nil")", "\(s[r].link?.absoluteString ?? "nil")", "\(s[r].languageIdentifier ?? "nil")"])
    s.append(AttributedString("!")); say("appended", looks(s)); s += AttributedString(" more", attributes: AttributeContainer().languageIdentifier("fr")); say("plus", looks(s))
    var c = AttributeContainer(); c.languageIdentifier = "pt"; s[s.startIndex..<s.index(s.startIndex, offsetByCharacters: 5)].setAttributes(c); say("set", looks(s)); s.mergeAttributes(AttributeContainer().alternateDescription("d")); say("merged", looks(s)); s.mergeAttributes(AttributeContainer().languageIdentifier("xx"), mergePolicy: .keepCurrent); say("merged but kept", looks(s))
    s.replaceAttributes(AttributeContainer().languageIdentifier("pt"), with: AttributeContainer().languageIdentifier("es")); say("replaced looks", looks(s))
    s.characters.append("X"); say("characters", looks(s)); s.replaceSubrange(s.range(of: "Hello")!, with: AttributedString("Bye")); say("replaced", looks(s)); s.removeSubrange(s.range(of: "👍 ")!); say("removed", looks(s)); s.insert(AttributedString("<"), at: s.startIndex); say("inserted", looks(s))
    say("counts", [s.characters.count, s.unicodeScalars.count, s.utf8.count, s.utf16.count, s.runs.count]); say("text", String(s.characters)); say("sub", looks(AttributedString(s[s.range(of: "ye")!]))); say("none", s.range(of: "zzz") == nil)
    say("by link", s.runs[\.link].map { "\($0.0?.absoluteString ?? "nil") \(String(s[$0.1].characters))" }); say("by language", s.runs[\.languageIdentifier].map { "\($0.0 ?? "nil") \(String(s[$0.1].characters))" })
    say("equal", [AttributedString("a") == AttributedString("a"), AttributedString("a", attributes: c) == AttributedString("a"), s == s, s.characters.first == "<", AttributedString("a") + AttributedString("b") == AttributedString("ab"), AttributedString().characters.isEmpty])
#if !JUDGE
    let n = NSAttributedString(s); say("to ns", [n.string, "\(n.length)", "\(n.attribute(NSAttributedString.Key("NSLink"), at: 6, effectiveRange: nil) ?? "nil")"]); 
    let back = AttributedString(NSAttributedString(string: "abc", attributes: [NSAttributedString.Key("NSLink"): URL(string: "http://z")!])); say("from ns", looks(back)); say("from ns text", looks(AttributedString(NSAttributedString(string: "abc", attributes: [NSAttributedString.Key("NSLink"): "http://z"]))))
#endif
    s = AttributedString("one two one"); say("find", ["\(s.range(of: "one", options: .backwards).map { s.characters.distance(from: s.startIndex, to: $0.lowerBound) } ?? -1)", "\(s.range(of: "ONE", options: .caseInsensitive).map { s.characters.distance(from: s.startIndex, to: $0.lowerBound) } ?? -1)"])
    for i in s.characters.indices where s.characters[i] == "o" { s[i..<s.index(afterCharacter: i)].languageIdentifier = "o" }; say("each", looks(s));
#if !JUDGE
    s = s.transformingAttributes(\.languageIdentifier) { $0.value = $0.value.map { $0 + "!" } }; say("transformed", looks(s)); s = s.settingAttributes(AttributeContainer()); say("settled", looks(s))
    say("places", ["\(s.index(s.startIndex, offsetByCharacters: 3) == s.range(of: " two")!.lowerBound)", "\(s.index(s.endIndex, offsetByCharacters: -3) == s.range(of: "one", options: .backwards)!.lowerBound)", "\(NSRange(s.range(of: "two")!, in: s))", "\(Range(NSRange(location: 4, length: 3), in: s).map { String(s[$0].characters) } ?? "nil")"])
    say("described", "\(AttributedString("ab", attributes: AttributeContainer().languageIdentifier("en")) + AttributedString("c"))")
    let coded = try! JSONEncoder().encode(AttributedString("ab", attributes: c) + AttributedString("c")); say("coded", String(decoding: coded, as: UTF8.self)); say("coded back", looks(try! JSONDecoder().decode(AttributedString.self, from: coded))); say("coded plain", String(decoding: try! JSONEncoder().encode([AttributedString("ab")]), as: UTF8.self))
#endif
}
#if !JUDGE
topic = "markdown "
let texts = ["plain", "**bold**", "*it*", "_it_", "__b__", "***both***", "`code`", "a `co de` b", "~~gone~~", "~one~", "[link](http://a/b)", "[l **b** x](http://a \"title\")", "[ref][x]", "<http://auto.x>", "http://bare.x", "www.a.com", "a\\*b\\*", "a * b * c", "2*3*4", "snake_case_name", "a**b**c", "** no **", "**a", "a**", "*a **b* c**", "line\nbreak", "line  \nbreak", "line\\\nbreak", "one\n\ntwo", "# Title", "Title\n===", "## Two ##", "- a\n- b", "* a\n  * b\n  * c", "1. a\n2. b", "3) x\n4) y", "> quote", "> a\n> b\n\nc", "```\ncode\n```", "```swift\nlet a = 1\n\nb\n```", "    indented", "---", "a\n---", "| a | b |\n|---|:-:|\n| 1 | 2 |", "![alt](http://img.x/a.png)", "&amp; &lt; &copy; &#65; &nope;", "<b>html</b>", "<br>", "a<br/>b", "", " ", "\n", "  lead", "trail  ", "a  b", "é **ü** 👍", "[a](b)", "[a]()", "[a](<b c>)", "[]()", "[x]", "- [ ] todo\n- [x] done", "`` a`b ``", "`a", "a\tb", "**a\nb**", "[a\nb](http://c)", "* * *", "1. a\n\n   b\n2. c", "- a\n\n- b", "> - a\n>   b", "a\\", "\\\\", "\\n", "\"quotes\" -- ... 'x'", "a@b.com", "**[l](http://a)**", "~~**x**~~", "**`c`**", "text^[note](inflect: true)", "#nospace", "####### seven", "a\r\nb", "- a\nb", "1986\\. x", "***a** b*", "*(a)*", "**\"a\"**b", "a_b_", "_a_b", "_(a)_b"]
let more = ["<br>\n\na", "- <br>\n- x", "<div>\na\n**b**\n</div>\n\nz", "<div>a</div>", "<!-- c -->\nx", "<!-- c\n\nd --> e\nf", "<b>x", "a\n<br>\nb", "a\n<div>\nb", "<script>\n\nx\n</script>\ny", "</div>", "<x y=\"1\" z>\nq", "<x y=1> q", "<?php a ?>", "<!DOCTYPE html>", "<![CDATA[x]]>", "> <br>", "- a\n  > b\n  - c\n\n  d", "1. - x", "```\n```", "```\n\n```", "[a\n**b** `c`](x)", "![a **b**](x \"t\")", "[![i](p)](l)", "[a <b> c](x)", "[](x)", "![](x)", "**[a *b*](x)**", "[a](x '')", "a\n\n\n\nb", "- a\n  b\n\n  c\n- d", "* a\n- b\n+ c", "1. a\n1) b", "0. z", "123456789. n", "1234567890. n", "-", "- ", "-\n  a", "- \n\n  a", "    a\n\n    b\n  c", "\ta", "a\n    b", "# a\nb\n# c", "#", "# #", "### a #b# ##", "a|b\n-|-\n1|2\n3", "|a|\n|-|\n|b|\nx", "|a|b|\n|-|-|\n|1|\n|1|2|3|", "| a\\|b | `c|d` |\n|--|--|", "a | b\n--- | ---\n**x** | [l](u)\n\nafter", "| a | b |\n| - |\n| c |", "*a\n\nb*", "a  \n  b", "a\\\n  b", "&#0; &#x41; &#xD800; &notit; &AMP; &frac12;", "a^b", "^[x]", "^[x](a)", "^[x **y** z](inflect: true) w", "(http://a.b/c)", "http://a.b/c?x=1&y=2.", "http://a.b/(x))", "x.http://a.b", "xhttp://a.b", "https://a", "ftp://a.b", "a.b@c.d.", "mailto:a@b.c", "a@b", "a_b@c-d.e_", "<a@b.c>", "<x:y>", "<http://a b>", "[a]: http://z \"T\"\n\n[a] [b][a] [a][]", "[A b]: <u v>\n\n[a  B]", "[x]: \n", "[x]: y z\n\n[x]", "a[1]: b", "***a***b", "**a*b*c**", "*a**b*", "*a**b**c*", "****a****", "**a**b**", "__a__b", "_a__b__c_", "*a*b*", "* a*", "a*\"b\"*", "**a **b**", "~~a~b~~", "~~~a~~~", "a~b~c", "a ~ b ~", "*a~~b*c~~", "`a``b`", "``a`", "` `", "`  a  `", "` a`", "\\`a`", "`\\``", "[a`](b)`", "[a](b(c)d)", "[a](b(c)", "[a](<b)c>", "[a](b \"c\\\"d\")", "[a]( b )", "[a] (b)", "[a](b\nc)", "[a](b\n\"c\")", "[a][", "![a", "!a", "\\!\\[\\]\\<\\>\\@\\/\\:", "—**a**—", "«**a**»", "a**é**", "中**文**字", "**a**。", "$**a**", "= a =", "\u{a0}a\u{a0}", "a\u{2028}b", "\u{0}a", "a\rb", "* a\n\n\n* b", "- a\n\n      code", "-     code", "1. a\n   - b\n     1. c", "> a\nb", "> a\n\n> b", ">a\n>\n>b", "> # h\n> ```\n> c\n> ```\n> d", "> ```\nc", "```a b\nc", "~~~\na\n```\n~~~", "````\n```\n````", "  ```\n  a\n    b\n  ```", "```a`b\nc\n```", "a\n```\nb\n```\nc", "a\n# b", "a\n> b", "a\n- b", "a\n2. b", "a\n1. b", "a\n***", "a\n===b", "===", "a\n=", "a\nb\n--", "- - a", "- # h", "- ```\n  c\n  ```", "***\n___\n- - -", "+ a\n + b\n  + c\n   + d\n    + e", "Setext *b*\n---\n\n    x"]
for t in texts + more {
    let n = t.replacingOccurrences(of: "\n", with: "_").replacingOccurrences(of: "\r", with: "^")
    for (k, o) in [("full", AttributedString.MarkdownParsingOptions()), ("inline", .init(interpretedSyntax: .inlineOnly)), ("kept", .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))] {
        do { say("\(k) '\(n)'", looks(try AttributedString(markdown: t, options: o))) } catch { say("\(k) '\(n)'", "threw \((error as NSError).code)") }
    }
}
say("base", looks(try! AttributedString(markdown: "[a](b/c)", baseURL: URL(string: "http://x/y/"))))
say("language", looks(try! AttributedString(markdown: "**a** b", options: .init(languageCode: "pt"))))
say("ns", runs(try! NSAttributedString(markdown: "**a** b", options: .init(interpretedSyntax: .inlineOnly))))
say("data", looks(try! AttributedString(markdown: Data("*a*".utf8))))
#endif
