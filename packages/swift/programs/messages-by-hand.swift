// Messages of HTTP that an app reads and writes by hand: what is taken for one, when its head is whole, how names are written
import Foundation
import CFNetwork
nonisolated(unsafe) var only = ""
func out(_ s: String) { print(s) }
func part(_ n: String, _ body: () async -> Void) async { if only.isEmpty || only == n { await body() } }

func raw(_ b: Data) -> String { b.map { $0 == 13 ? "\\r" : $0 == 10 ? "\\n" : $0 < 32 || $0 > 126 ? "<\(String($0, radix: 16))>" : String(UnicodeScalar($0)) }.joined() }
func text(_ d: Unmanaged<CFData>?) -> String { d.map { "\"" + raw($0.takeRetainedValue() as Data) + "\"" } ?? "nil" }
func word(_ d: Unmanaged<CFString>?) -> String { d.map { "\"" + String($0.takeRetainedValue()) + "\"" } ?? "nil" }
func fields(_ m: CFHTTPMessage) -> String { guard let d = CFHTTPMessageCopyAllHeaderFields(m)?.takeRetainedValue() as? [String: Any] else { return "nil" }; return "[" + d.keys.sorted().map { "\($0): \(d[$0]!)" }.joined(separator: ", ") + "]" }
/// Without the body, as asking for it may change what the message is.
func show(_ n: String, _ m: CFHTTPMessage) {
    let whole = CFHTTPMessageIsHeaderComplete(m)
    out("\(n) | request \(CFHTTPMessageIsRequest(m)) complete \(whole) status \(CFHTTPMessageGetResponseStatusCode(m)) line \(word(CFHTTPMessageCopyResponseStatusLine(m))) method \(word(CFHTTPMessageCopyRequestMethod(m))) url \((CFHTTPMessageCopyRequestURL(m)?.takeRetainedValue() as URL?)?.absoluteString ?? "nil")")
    out("\(n) | fields \(fields(m))")
    if whole { out("\(n) | version \(word(CFHTTPMessageCopyVersion(m)))") }
    out("\(n) | whole \(text(CFHTTPMessageCopySerializedMessage(m)))")
    out("\(n) | body \(text(CFHTTPMessageCopyBody(m))) complete \(CFHTTPMessageIsHeaderComplete(m))")
}
func request(_ u: String, _ method: String = "GET") -> CFHTTPMessage { CFHTTPMessageCreateRequest(nil, method as CFString, URL(string: u)! as CFURL, kCFHTTPVersion1_1).takeRetainedValue() }
func add(_ m: CFHTTPMessage, _ s: String) -> Bool { let b = Array(s.utf8); return CFHTTPMessageAppendBytes(m, b, b.count) }
func empty(_ isRequest: Bool = false) -> CFHTTPMessage { CFHTTPMessageCreateEmpty(nil, isRequest).takeRetainedValue() }
func set(_ m: CFHTTPMessage, _ n: String, _ v: String?) { CFHTTPMessageSetHeaderFieldValue(m, n as CFString, v as CFString?) }

func parts() {
    let m = empty()
    for p in ["HTT", "P/1.1 200 OK\r", "\nA: 1\r\nB", ": 2\r\n", "\r", "\nbody", " more"] { let r = add(m, p); out("part \(p.debugDescription) \(r) complete \(CFHTTPMessageIsHeaderComplete(m)) status \(CFHTTPMessageGetResponseStatusCode(m)) line \(word(CFHTTPMessageCopyResponseStatusLine(m))) fields \(fields(m)) whole \(text(CFHTTPMessageCopySerializedMessage(m)))") }
    show("parts", m)
    let n = empty(); _ = add(n, "HTTP/1.1 404 No\r\nA: 1\r\n"); out("asked early \(text(CFHTTPMessageCopyBody(n))) \(CFHTTPMessageIsHeaderComplete(n))"); _ = add(n, "B: 2\r\n\r\nbody"); show("after asking early", n)
    let s = empty(); _ = add(s, "HTTP/1.1 404 No\r\nA: 1\r\n"); set(s, "C", "3"); show("set early", s); _ = add(s, "B: 2\r\n\r\nbody"); show("after setting early", s)
    show("empty", empty())
}
func answers() {
    for (n, s) in [("lf", "HTTP/1.1 200 OK\nA: 1\n\nbody"), ("twice", "HTTP/1.1 200 OK\r\nA: 1\r\nSet-Cookie: a=1\r\na: 2\r\nSet-Cookie: b=2\r\nWWW-Authenticate: x\r\nwww-authenticate: y\r\n\r\n"), ("folded", "HTTP/1.1 200 OK\r\nA: 1\r\n  more\r\n\tand\r\nB:2\r\nC:   3  \r\nD:\r\n\r\n"), ("no words", "HTTP/1.1 204\r\n\r\n"), ("no words, a space", "HTTP/1.1 204 \r\n\r\n"), ("1.0", "HTTP/1.0 302 Found it\r\nLocation: /x\r\n\r\n"), ("2", "HTTP/2 200\r\n\r\n"), ("2.0", "HTTP/2.0 200 \r\n\r\n"), ("length", "HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nbody"), ("length, more to come", "HTTP/1.1 200 OK\r\nContent-Length: 9\r\n\r\nbody"), ("chunks", "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n2\r\nhi\r\n0\r\n\r\n"), ("switch", "HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: s3pPLMBiTxaQ9kYGzzhZRbK+xOo=\r\n\r\n\u{1}\u{2}"), ("lower", "http/1.1 200 ok\r\ncontent-type: a\r\nx-own: b\r\n\r\n"), ("no fields", "HTTP/1.1 200 OK\r\n\r\n")] { let m = empty(); let r = add(m, s); out("\(n) \(r)"); show(n, m) }
    let bytes: [UInt8] = Array("HTTP/1.1 200 ".utf8) + [0xe9] + Array("\r\nA: ".utf8) + [0xe9, 0x80] + Array("\r\n\r\n".utf8), m = empty(); out("latin \(CFHTTPMessageAppendBytes(m, bytes, bytes.count))"); show("latin", m)
}
func wrong() {
    for (n, s) in [("no colon", "HTTP/1.1 200 OK\r\nA 1\r\nB: 2\r\n\r\n"), ("space before", "HTTP/1.1 200 OK\r\nA : 1\r\n\r\n"), ("no name", "HTTP/1.1 200 OK\r\n: 1\r\nB: 2\r\n\r\n"), ("two at once", "HTTP/1.1 100 Continue\r\n\r\nHTTP/1.1 200 OK\r\n\r\n"), ("blank first", "\r\n\r\nHTTP/1.1 200 OK\r\n\r\n"), ("utf8", "HTTP/1.1 200 \u{e9}\r\nA: \u{e9}\r\n\r\n"), ("garbage", "hello there\r\n\r\n"), ("bad code", "HTTP/1.1 abc OK\r\n\r\n"), ("long code", "HTTP/1.1 2000 OK\r\n\r\n"), ("html", "<html></html>"), ("html lines", "<html>\r\n\r\n</html>"), ("request", "GET / HTTP/1.1\r\n\r\n"), ("icy", "ICY 200 OK\r\nA: 1\r\n\r\n"), ("old", "HTTP 200 OK\r\n\r\n"), ("spaces", "HTTP/1.1  200  OK  \r\n\r\n")] { let m = empty(); let r = add(m, s); out("\(n) \(r)"); show(n, m); out("\(n) then \(add(m, "x"))") }
}
func requests() {
    for (n, s) in [("get", "GET /a/b?c=d HTTP/1.1\r\nHost: a.test:81\r\n\r\n"), ("absolute", "GET http://a.test/x HTTP/1.1\r\nHost: b.test\r\n\r\n"), ("no host", "PUT /a HTTP/1.0\r\nContent-Length: 3\r\n\r\nabc"), ("star", "OPTIONS * HTTP/1.1\r\nHost: a\r\n\r\n"), ("connect", "CONNECT a.test:443 HTTP/1.1\r\n\r\n"), ("old", "GET /\r\n\r\n"), ("nothing", "\r\n\r\n"), ("answer", "HTTP/1.1 200 OK\r\n\r\n"), ("lower", "get / http/1.1\r\n\r\n"), ("strange", "GET /a b HTTP/1.1\r\n\r\n"), ("quoted", "GET /%20a|b HTTP/1.1\r\n\r\n")] { let m = empty(true); let r = add(m, s); out("\(n) \(r)"); show(n, m) }
    let m = empty(true); _ = add(m, "GET /a HT"); show("part", m); _ = add(m, "TP/1.1\r\nhost: b.test\r\n\r\n"); show("rest", m); show("empty", empty(true))
}
func names() {
    let all = ["accept", "accept-charset", "accept-encoding", "accept-language", "accept-ranges", "access-control-allow-origin", "access-control-allow-headers", "age", "allow", "authorization", "cache-control", "connection", "content-base", "content-disposition", "content-encoding", "content-language", "content-length", "content-location", "content-md5", "content-range", "content-security-policy", "content-type", "cookie", "cookie2", "date", "depth", "destination", "dnt", "etag", "expect", "expires", "forwarded", "from", "host", "if-match", "if-modified-since", "if-none-match", "if-range", "if-unmodified-since", "keep-alive", "last-modified", "link", "location", "max-forwards", "mime-version", "origin", "pragma", "priority", "proxy-authenticate", "proxy-authorization", "proxy-connection", "public", "range", "referer", "refresh", "retry-after", "sec-websocket-accept", "sec-websocket-extensions", "sec-websocket-key", "sec-websocket-protocol", "sec-websocket-version", "server", "set-cookie", "set-cookie2", "soapaction", "strict-transport-security", "te", "trailer", "transfer-encoding", "upgrade", "user-agent", "vary", "via", "warning", "www-authenticate", "x-content-type-options", "x-forwarded-for", "x-frame-options", "x-own", "x-powered-by", "x-requested-with", "x-xss-protection", "apns-id", "alt-svc", "content-id", "last-event-id", "status", "title", "uri", "version"]
    func key(_ m: CFHTTPMessage) -> String { (CFHTTPMessageCopyAllHeaderFields(m)?.takeRetainedValue() as? [String: Any])?.keys.joined(separator: ",") ?? "nil" }
    out(all.map { let m = request("http://a.test/"); set(m, $0, "1"); return key(m) }.joined(separator: " "))
    out(all.map { let m = request("http://a.test/"); set(m, $0.uppercased(), "1"); return key(m) }.joined(separator: " "))
    out(all.map { let m = empty(); _ = add(m, "HTTP/1.1 200 OK\r\n\($0): 1\r\n\r\n"); return key(m) }.joined(separator: " "))
    let m = request("http://a.test/"); set(m, "x-Own", "1"); set(m, "X-OWN", "2"); set(m, "x-own", nil); out("gone \(fields(m))"); set(m, "x-own", "3"); out("again \(fields(m))")
    for v in ["", " a ", "a\nb", "a\rb", "a\r\n b", "é", "€", "a\u{1}b", "a\u{0}b", "日本"] { let m = request("http://a.test/"); set(m, "A", v); out("value \(v.debugDescription) \(fields(m)) \(word(CFHTTPMessageCopyHeaderFieldValue(m, "a" as CFString))) \(text(CFHTTPMessageCopySerializedMessage(m)))") }
    for n in ["", "a b", "a:b", "é", "a\r\nb", "a\nb"] { let m = request("http://a.test/"); set(m, n, "1"); out("name \(n.debugDescription) \(fields(m)) \(text(CFHTTPMessageCopySerializedMessage(m)))") }
}
func order() {
    func line(_ m: CFHTTPMessage) -> String { (CFHTTPMessageCopySerializedMessage(m)?.takeRetainedValue()).map { String(decoding: $0 as Data, as: UTF8.self).components(separatedBy: "\r\n").dropFirst().map { String($0.prefix(while: { $0 != ":" })) }.filter { !$0.isEmpty }.joined(separator: " ") } ?? "nil" }
    for l in ["a b c d e f g h i j", "j i h g f e d c b a", "Host User-Agent Accept Content-Type Content-Length Authorization Cookie", "Cookie Authorization Content-Length Content-Type Accept User-Agent Host", "X-A X-B X-C Host", "b a", "a b", "a b c", "c b a", "Upgrade Connection Host Origin Sec-WebSocket-Key Sec-WebSocket-Version Sec-WebSocket-Protocol"] {
        let m = request("http://a.test/"); for n in l.split(separator: " ") { set(m, String(n), "1") }; out("\(l) -> \(line(m))")
        let r = empty(true); _ = add(r, "GET / HTTP/1.1\r\n" + l.split(separator: " ").map { "\($0): 1\r\n" }.joined() + "\r\n"); out("   read -> \(line(r))")
    }
}
func built() {
    let m = request("http://a.test/p", "POST"); out("added \(add(m, "more"))"); show("added", m)
    let a = CFHTTPMessageCreateResponse(nil, 200, nil, kCFHTTPVersion1_1).takeRetainedValue(); out("added \(add(a, "A: 1\r\n\r\nmore"))"); show("added to an answer", a)
    let b = request("http://a.test/p", "POST"); CFHTTPMessageSetBody(b, Data() as CFData); show("nothing as body", b)
    let c = empty(); CFHTTPMessageSetBody(c, Data("x".utf8) as CFData); show("body of an empty one", c)
    let d = empty(); _ = add(d, "HTTP/1.1 200 OK\r\nA: 1\r\n\r\nbody"); set(d, "a", "2"); set(d, "B", "3"); show("changed", d); let e = CFHTTPMessageCreateCopy(nil, d).takeRetainedValue(); show("copy", e); out("equal \(CFEqual(d, e))")
    for (u, v) in [("http://a.test/é", "HTTP/1.1"), ("http://a.test", "HTTP/9"), ("http://a.test/a b", ""), ("mailto:x@a.test", "HTTP/1.0"), ("file:///a/b", "HTTP/1.1")] { if let url = URL(string: u) { let m = CFHTTPMessageCreateRequest(nil, "get" as CFString, url as CFURL, v as CFString).takeRetainedValue(); out("\(u) \(v) \(text(CFHTTPMessageCopySerializedMessage(m))) \(word(CFHTTPMessageCopyRequestMethod(m)))") } else { out("\(u) is no address") } }
    for n in [-1, 7, 42, 1000] { let m = CFHTTPMessageCreateResponse(nil, n, nil, kCFHTTPVersion1_1).takeRetainedValue(); out("\(n) \(CFHTTPMessageGetResponseStatusCode(m)) \(word(CFHTTPMessageCopyResponseStatusLine(m)))") }
}
func question() async throws {
    await part("parts") { parts() }
    await part("answers") { answers() }
    await part("wrong") { wrong() }
    await part("requests") { requests() }
    await part("names") { names() }
    await part("order") { order() }
    await part("built") { built() }
}
try await question()
