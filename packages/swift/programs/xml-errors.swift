// Where `XMLParser` stops at what is wrong, and with what
import Foundation
final class Told: NSObject, XMLParserDelegate {
    var all: [String] = []
    func say(_ s: String, _ p: XMLParser) { all.append("\(s)@\(p.lineNumber):\(p.columnNumber)") }
    func parserDidStartDocument(_ p: XMLParser) { say("doc", p) }
    func parserDidEndDocument(_ p: XMLParser) { say("end", p) }
    func parser(_ p: XMLParser, didStartElement e: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String]) { say("<\(e)", p) }
    func parser(_ p: XMLParser, didEndElement e: String, namespaceURI: String?, qualifiedName: String?) { say("/\(e)", p) }
    func parser(_ p: XMLParser, foundCharacters s: String) { say(s.debugDescription, p) }
    func parser(_ p: XMLParser, foundComment s: String) { say("!\(s)", p) }
    func parser(_ p: XMLParser, parseErrorOccurred e: any Error) { say("error \((e as NSError).code)", p) }
}
func told(_ text: String) {
    let p = XMLParser(data: Data(text.utf8)), d = Told()
    p.delegate = d
    let ok = p.parse(), e = p.parserError as NSError?
    print(text.debugDescription, ok, e?.code ?? 0, e.map { $0.userInfo.keys.sorted() } ?? [], "\(p.lineNumber):\(p.columnNumber)")
    print("   ", d.all.joined(separator: " "))
}
func xmlErrors() {
    for one in [
        "<a>1</b>", "<a>1</b>\n", "<a>1</b>\n<c>", "<a>\n  1\n</b>\n<c>\n</c>", "<a>1</b> x\n y<c/>", "<a>1</b><c/>", "<a>1</b >\n\n\n<c/>", "<a><b>1</a>\n</b>",
        "<a //>", "<a /", "<a", "<a b>", "<a b=1>", "<a b='1>", "<a b='1' b='2'>x</a>", "<a b='1'c='2'/>", "<a b='<'/>", "<a\n  b='1'\n  c>\n</a>",
        "", " ", "a>", "\n\nabc", "<a>", "<a>\n", "<a>\ntext", "<a/>x", "<a/>\n<b/>", "<a/> <!-- c --> ", "<a>&x;</a>", "<a>&amp</a>", "<a>&#0;</a>", "<a>&#xZ;</a>", "<a>& b</a>",
        "<a>\u{1}</a>", "<a>]]></a>", "<a><!-- x -- y --></a>", "<a><!-- x</a>", "<a><![CDATA[x</a>", "<?xml version='1.0'?>\n<a>1</b>", " <?xml version='1.0'?><a/>", "<?xml version='1.0' encoding='x'?><a/>",
        "<a><1/></a>", "<a>\n<b>\n</c>\n</b></a>", "</a>", "<a></ a>", "<a></a x>", "<x:a/>", "<a x:b='1'/>",
    ] { told(one) }
}
xmlErrors()
