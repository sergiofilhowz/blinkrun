// Messages of HTTP by hand, who is there, proxies out of settings, sockets and streams of Core Foundation
import Foundation
import CFNetwork
nonisolated(unsafe) var only = ""
let lock = NSRecursiveLock()
func tell(_ all: Any..., separator: String = " ") { lock.withLock { print(all.map { "\($0)" }.joined(separator: separator)) } }
func part(_ n: String, _ body: () async -> Void) async { if only.isEmpty || only == n { await body() } }

func text(_ d: CFData?) -> String { d.map { String(decoding: $0 as Data, as: UTF8.self).debugDescription } ?? "nil" }
func dict(_ d: CFDictionary?) -> String { guard let d = d as? [String: Any] else { return "nil" }; return "[" + d.keys.sorted().map { "\($0): \(d[$0]!)" }.joined(separator: ", ") + "]" }
func show(_ n: String, _ m: CFHTTPMessage) {
    tell(n, "request", CFHTTPMessageIsRequest(m), "complete", CFHTTPMessageIsHeaderComplete(m), "version", CFHTTPMessageCopyVersion(m).takeRetainedValue(), "method", CFHTTPMessageCopyRequestMethod(m)?.takeRetainedValue() ?? "nil" as CFString, "url", (CFHTTPMessageCopyRequestURL(m)?.takeRetainedValue() as URL?)?.absoluteString ?? "nil", "status", CFHTTPMessageGetResponseStatusCode(m), CFHTTPMessageCopyResponseStatusLine(m)?.takeRetainedValue() ?? "nil" as CFString)
    tell(n, "fields", dict(CFHTTPMessageCopyAllHeaderFields(m)?.takeRetainedValue()), "body", text(CFHTTPMessageCopyBody(m)?.takeRetainedValue()))
    tell(n, "whole", text(CFHTTPMessageCopySerializedMessage(m)?.takeRetainedValue()))
}
func request(_ u: String, _ method: String = "GET", _ v: CFString = kCFHTTPVersion1_1) -> CFHTTPMessage { CFHTTPMessageCreateRequest(nil, method as CFString, URL(string: u)! as CFURL, v).takeRetainedValue() }
func add(_ m: CFHTTPMessage, _ s: String) -> Bool { let b = Array(s.utf8); return CFHTTPMessageAppendBytes(m, b, b.count) }
func parsed(_ s: String, _ isRequest: Bool = false) -> CFHTTPMessage { let m = CFHTTPMessageCreateEmpty(nil, isRequest).takeRetainedValue(); _ = add(m, s); return m }
func message() {
    tell(kCFHTTPVersion1_0, kCFHTTPVersion1_1, kCFHTTPVersion2_0, kCFHTTPAuthenticationSchemeBasic, kCFHTTPAuthenticationSchemeDigest, kCFHTTPAuthenticationSchemeNTLM, kCFHTTPAuthenticationSchemeNegotiate, kCFHTTPAuthenticationUsername, kCFHTTPAuthenticationPassword, kCFHTTPAuthenticationAccountDomain)
    for u in ["http://a.test", "http://a.test/", "http://a.test:8080/x/y?q=1#f", "https://u:p@a.test/%20b", "http://a.test?q", "ws://a.test/chat", "/only/path", "http://[::1]:80/"] { show("of \(u)", request(u)) }
    let m = request("http://a.test/p", "POST")
    CFHTTPMessageSetHeaderFieldValue(m, "b-Two" as CFString, "2" as CFString); CFHTTPMessageSetHeaderFieldValue(m, "A-one" as CFString, "1" as CFString); CFHTTPMessageSetHeaderFieldValue(m, "B-TWO" as CFString, "two" as CFString); CFHTTPMessageSetHeaderFieldValue(m, "content-type" as CFString, "a/b" as CFString); CFHTTPMessageSetHeaderFieldValue(m, "Empty" as CFString, "" as CFString); CFHTTPMessageSetHeaderFieldValue(m, "Lines" as CFString, "a\r\nb" as CFString); CFHTTPMessageSetHeaderFieldValue(m, "Ümlaut" as CFString, "é €" as CFString)
    show("fields", m)
    tell("one", CFHTTPMessageCopyHeaderFieldValue(m, "a-ONE" as CFString)?.takeRetainedValue() ?? "nil" as CFString, CFHTTPMessageCopyHeaderFieldValue(m, "none" as CFString)?.takeRetainedValue() ?? "nil" as CFString)
    CFHTTPMessageSetBody(m, Data("body".utf8) as CFData); show("with a body", m)
    CFHTTPMessageSetHeaderFieldValue(m, "a-one" as CFString, nil); CFHTTPMessageSetHeaderFieldValue(m, "Host" as CFString, "b.test" as CFString); show("without one", m)
    let c = CFHTTPMessageCreateCopy(nil, m).takeRetainedValue(); CFHTTPMessageSetHeaderFieldValue(c, "Copy" as CFString, "yes" as CFString); tell("copy", CFHTTPMessageCopyHeaderFieldValue(m, "Copy" as CFString) == nil, text(CFHTTPMessageCopySerializedMessage(c)?.takeRetainedValue()))
    tell("appended", add(m, "more")); show("appended", m)
    for (n, d, v) in [(200, "Fine", kCFHTTPVersion1_1), (200, nil, kCFHTTPVersion1_1), (404, nil, kCFHTTPVersion1_0), (299, nil, kCFHTTPVersion1_1), (101, nil, kCFHTTPVersion1_1), (999, nil, kCFHTTPVersion2_0), (0, "", kCFHTTPVersion1_1)] as [(Int, String?, CFString)] { show("answer \(n)", CFHTTPMessageCreateResponse(nil, n, d as CFString?, v).takeRetainedValue()) }
    for n in [100, 102, 103, 201, 202, 203, 204, 205, 206, 207, 208, 226, 300, 301, 302, 303, 304, 305, 306, 307, 308, 400, 401, 402, 403, 405, 406, 407, 408, 409, 410, 411, 412, 413, 414, 415, 416, 417, 418, 421, 422, 423, 424, 425, 426, 428, 429, 431, 451, 500, 501, 502, 503, 504, 505, 506, 507, 508, 510, 511, 600] { tell(n, CFHTTPMessageCopyResponseStatusLine(CFHTTPMessageCreateResponse(nil, n, nil, kCFHTTPVersion1_1).takeRetainedValue())?.takeRetainedValue() ?? "nil" as CFString) }
    show("get with a body", { let m = request("http://a.test/"); CFHTTPMessageSetBody(m, Data("x".utf8) as CFData); return m }())
    tell("type", CFHTTPMessageGetTypeID() == CFGetTypeID(m), "same", CFEqual(m, m), CFEqual(request("http://a.test/"), request("http://a.test/")))
}
func parse() {
    let m = CFHTTPMessageCreateEmpty(nil, false).takeRetainedValue()
    for p in ["HTT", "P/1.1 200 OK\r", "\nA: 1\r\nB", ": 2\r\n", "\r", "\nbody", " more"] { tell("part \(p.debugDescription)", add(m, p), CFHTTPMessageIsHeaderComplete(m), CFHTTPMessageGetResponseStatusCode(m), text(CFHTTPMessageCopyBody(m)?.takeRetainedValue())) }
    show("parts", m)
    for (n, s) in [("lf", "HTTP/1.1 200 OK\nA: 1\n\nbody"), ("twice", "HTTP/1.1 200 OK\r\nA: 1\r\nSet-Cookie: a=1\r\na: 2\r\nSet-Cookie: b=2\r\n\r\n"), ("folded", "HTTP/1.1 200 OK\r\nA: 1\r\n  more\r\n\tand\r\nB:2\r\nC:   3  \r\nD:\r\n\r\n"), ("no words", "HTTP/1.1 204\r\n\r\n"), ("no words, a space", "HTTP/1.1 204 \r\n\r\n"), ("1.0", "HTTP/1.0 302 Found it\r\nLocation: /x\r\n\r\n"), ("2", "HTTP/2 200\r\n\r\n"), ("length", "HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nbody"), ("chunks", "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n2\r\nhi\r\n0\r\n\r\n"), ("switch", "HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: s3pPLMBiTxaQ9kYGzzhZRbK+xOo=\r\n\r\n\u{1}\u{2}"), ("no colon", "HTTP/1.1 200 OK\r\nA 1\r\nB: 2\r\n\r\n"), ("space before", "HTTP/1.1 200 OK\r\nA : 1\r\n\r\n"), ("two at once", "HTTP/1.1 100 Continue\r\n\r\nHTTP/1.1 200 OK\r\n\r\n"), ("blank first", "\r\n\r\nHTTP/1.1 200 OK\r\n\r\n"), ("latin", "HTTP/1.1 200 \u{e9}\r\nA: \u{e9}\r\n\r\n")] { let m = CFHTTPMessageCreateEmpty(nil, false).takeRetainedValue(); tell(n, add(m, s)); show(n, m) }
    for (n, s) in [("garbage", "hello there\r\n\r\n"), ("bad code", "HTTP/1.1 abc OK\r\n\r\n"), ("html", "<html></html>"), ("request", "GET / HTTP/1.1\r\n\r\n")] { let m = CFHTTPMessageCreateEmpty(nil, false).takeRetainedValue(); tell("as an answer", n, add(m, s), CFHTTPMessageIsHeaderComplete(m), CFHTTPMessageGetResponseStatusCode(m), add(m, "x")) }
    for (n, s) in [("get", "GET /a/b?c=d HTTP/1.1\r\nHost: a.test:81\r\n\r\n"), ("whole", "GET http://a.test/x HTTP/1.1\r\nHost: b.test\r\n\r\n"), ("no host", "PUT /a HTTP/1.0\r\nContent-Length: 3\r\n\r\nabc"), ("star", "OPTIONS * HTTP/1.1\r\nHost: a\r\n\r\n"), ("connect", "CONNECT a.test:443 HTTP/1.1\r\n\r\n"), ("old", "GET /\r\n\r\n"), ("nothing", "\r\n\r\n"), ("answer", "HTTP/1.1 200 OK\r\n\r\n")] { let m = CFHTTPMessageCreateEmpty(nil, true).takeRetainedValue(); tell("as a request", n, add(m, s)); show(n, m) }
    let c = parsed("HTTP/1.1 200 OK\r\nb: 2\r\nA: 1\r\n\r\nbody"); CFHTTPMessageSetHeaderFieldValue(c, "C" as CFString, "3" as CFString); CFHTTPMessageSetHeaderFieldValue(c, "B" as CFString, "4" as CFString); show("changed", c); tell("realms"); for w in ["NTLM", "Negotiate", "basic"] { let a = CFHTTPAuthenticationCreateFromResponse(nil, parsed("HTTP/1.1 401 No\r\nWWW-Authenticate: \(w)\r\n\r\n")).takeRetainedValue(); tell(w, CFHTTPAuthenticationCopyRealm(a).takeRetainedValue()) }; show("empty", CFHTTPMessageCreateEmpty(nil, false).takeRetainedValue()); show("empty request", CFHTTPMessageCreateEmpty(nil, true).takeRetainedValue())
}
func names(_ s: CFString?) -> String { guard let s = s as String? else { return "nil" }; return s.hasPrefix("Digest") ? "Digest " + s.dropFirst(7).split(separator: ",").map { let p = $0.trimmingCharacters(in: .whitespaces); return p.hasPrefix("response=") || p.hasPrefix("cnonce=") ? String(p.prefix(while: { $0 != "=" })) : p }.joined(separator: ", ") : s }
func auth() {
    for (who, word, scheme, proxy) in [("me", "pw", kCFHTTPAuthenticationSchemeBasic, false), ("me", "pw", kCFHTTPAuthenticationSchemeBasic, true), ("mé", "p:w", kCFHTTPAuthenticationSchemeBasic, false), ("me", "pw", nil, false), ("me", "pw", kCFHTTPAuthenticationSchemeDigest, false)] as [(String, String, CFString?, Bool)] { let m = request("http://a.test/x"); tell("plain", who, scheme ?? "nil" as CFString, proxy, CFHTTPMessageAddAuthentication(m, nil, who as CFString, word as CFString, scheme, proxy), dict(CFHTTPMessageCopyAllHeaderFields(m)?.takeRetainedValue())) }
    for w in ["Basic realm=\"The \\\"r\"", "basic", "Digest realm=\"r\", nonce=\"abc\", qop=\"auth\", opaque=\"o\"", "Digest realm=\"r\", nonce=\"abc\"", "Digest realm=\"r\", nonce=\"abc\", algorithm=SHA-256, qop=\"auth,auth-int\", domain=\"/a /b\"", "NTLM", "Negotiate", "Bearer realm=\"x\"", "Basic realm=\"b\", Digest realm=\"d\", nonce=\"n\"", nil] as [String?] {
        for code in [401, 407] {
            let field = code == 401 ? "WWW-Authenticate" : "Proxy-Authenticate", r = parsed("HTTP/1.1 \(code) No\r\n" + (w.map { "\(field): \($0)\r\n" } ?? "") + "\r\n"), a = CFHTTPAuthenticationCreateFromResponse(nil, r).takeRetainedValue(), m = request("http://a.test/x?y")
            var e = CFStreamError(domain: 7, error: 7)
            let ok = CFHTTPAuthenticationIsValid(a, &e); tell(code, w ?? "nil", "valid", ok, e.domain, e.error, "method", ok ? CFHTTPAuthenticationCopyMethod(a).takeRetainedValue() : "-" as CFString, "realm", ok && !w!.hasPrefix("N") && w != "basic" ? CFHTTPAuthenticationCopyRealm(a).takeRetainedValue() : "-" as CFString, "ordered", CFHTTPAuthenticationRequiresOrderedRequests(a), "user", CFHTTPAuthenticationRequiresUserNameAndPassword(a), "domain", CFHTTPAuthenticationRequiresAccountDomain(a), "applies", CFHTTPAuthenticationAppliesToRequest(a, m), "domains", !ok ? [] : (CFHTTPAuthenticationCopyDomains(a).takeRetainedValue() as? [URL])?.map(\.absoluteString) ?? [])
            if w?.hasPrefix("N") ?? false { continue }
            var f = CFStreamError(domain: 7, error: 7)
            tell("   applied", CFHTTPMessageApplyCredentials(m, a, "me" as CFString, "pw" as CFString, &f), f.domain, f.error, names(CFHTTPMessageCopyHeaderFieldValue(m, "Authorization" as CFString)?.takeRetainedValue()), names(CFHTTPMessageCopyHeaderFieldValue(m, "Proxy-Authorization" as CFString)?.takeRetainedValue()))
            let n = request("http://a.test/x"); tell("   added", CFHTTPMessageAddAuthentication(n, r, "me" as CFString, "pw" as CFString, nil, code == 407), names(CFHTTPMessageCopyHeaderFieldValue(n, "Authorization" as CFString)?.takeRetainedValue()), names(CFHTTPMessageCopyHeaderFieldValue(n, "Proxy-Authorization" as CFString)?.takeRetainedValue()))
        }
    }
}
func told(_ d: Data) -> String { d.withUnsafeBytes { p in var n = [CChar](repeating: 0, count: 64); _ = getnameinfo(p.baseAddress!.assumingMemoryBound(to: sockaddr.self), socklen_t(d.count), &n, 64, nil, 0, NI_NUMERICHOST); return "\(d.count) \(String(cString: n))" } }
nonisolated(unsafe) var heard: [String] = []
func host() async {
    let h = CFHostCreateWithName(nil, "localhost" as CFString).takeRetainedValue(); var d: DarwinBoolean = true, e = CFStreamError(domain: 7, error: 7)
    func addresses(_ h: CFHost) -> String { var d: DarwinBoolean = true; let a = CFHostGetAddressing(h, &d)?.takeUnretainedValue() as? [Data]; return "\(d) \(a.map { $0.map(told).sorted() } ?? [])\(a == nil ? " nil" : "")" }
    func all(_ h: CFHost) -> String { var d: DarwinBoolean = true; let a = CFHostGetNames(h, &d)?.takeUnretainedValue() as? [String]; return "\(d) \(a ?? [])\(a == nil ? " nil" : "")" }
    tell("new", addresses(h), all(h), CFHostGetReachability(h, &d) == nil, d)
    tell("resolved", CFHostStartInfoResolution(h, .addresses, &e), e.domain, e.error, addresses(h), all(h))
    tell("again", CFHostStartInfoResolution(h, .addresses, nil), addresses(h))
    tell("reachable", CFHostStartInfoResolution(h, .reachability, nil), CFHostGetReachability(h, &d).map { [UInt8]($0.takeUnretainedValue() as Data) } ?? [], d)
    var a = sockaddr_in(); a.sin_len = 16; a.sin_family = 2; a.sin_addr.s_addr = 0x0100007f
    let b = CFHostCreateWithAddress(nil, Data(bytes: &a, count: 16) as CFData).takeRetainedValue(); tell("of an address", addresses(b), all(b)); tell("names", CFHostStartInfoResolution(b, .names, &e), e.domain, e.error, all(b))
    for n in ["127.0.0.1", "::1"] { let h = CFHostCreateWithName(nil, n as CFString).takeRetainedValue(); tell(n, CFHostStartInfoResolution(h, .addresses, nil), addresses(h)) }
    let late = CFHostCreateWithName(nil, "localhost" as CFString).takeRetainedValue(); var c = CFHostClientContext()
    tell("client", CFHostSetClient(late, { h, t, e, _ in heard.append("heard \(t.rawValue) \(e?.pointee.domain ?? -1) \(e?.pointee.error ?? -1) main \(Thread.isMainThread)") }, &c)); CFHostScheduleWithRunLoop(late, CFRunLoopGetMain(), CFRunLoopMode.commonModes!.rawValue)
    tell("starts", CFHostStartInfoResolution(late, .addresses, nil), addresses(late)); for _ in 0..<200 where heard.isEmpty { try? await Task.sleep(for: .milliseconds(10)) }; tell(heard, addresses(late)); CFHostUnscheduleFromRunLoop(late, CFRunLoopGetMain(), CFRunLoopMode.commonModes!.rawValue); _ = CFHostSetClient(late, nil, nil)
    let copy = CFHostCreateCopy(nil, h).takeRetainedValue(); tell("copy", addresses(copy), all(copy), CFGetTypeID(h) == CFHostGetTypeID())
}
func proxies() {
    tell(kCFProxyTypeKey, kCFProxyHostNameKey, kCFProxyPortNumberKey, kCFProxyAutoConfigurationURLKey, kCFProxyUsernameKey, kCFProxyPasswordKey, kCFProxyTypeNone, kCFProxyTypeHTTP, kCFProxyTypeHTTPS, kCFProxyTypeSOCKS, kCFProxyTypeAutoConfigurationURL, kCFProxyTypeAutoConfigurationJavaScript, kCFNetworkProxiesHTTPEnable, kCFNetworkProxiesHTTPPort, kCFNetworkProxiesHTTPProxy, kCFNetworkProxiesProxyAutoConfigEnable, kCFNetworkProxiesProxyAutoConfigURLString)
    let http: [String: Any] = ["HTTPEnable": 1, "HTTPProxy": "p.test", "HTTPPort": 8080]
    for (n, s) in [("none", [:]), ("http", http), ("off", ["HTTPEnable": 0, "HTTPProxy": "p.test", "HTTPPort": 8080]), ("no port", ["HTTPEnable": 1, "HTTPProxy": "p.test"]), ("https", ["HTTPSEnable": 1, "HTTPSProxy": "s.test", "HTTPSPort": 8443]), ("both", http.merging(["HTTPSEnable": 1, "HTTPSProxy": "s.test", "HTTPSPort": 8443]) { a, _ in a }), ("socks", ["SOCKSEnable": 1, "SOCKSProxy": "k.test", "SOCKSPort": 1080]), ("all", http.merging(["SOCKSEnable": 1, "SOCKSProxy": "k.test", "SOCKSPort": 1080]) { a, _ in a }), ("but some", http.merging(["ExceptionsList": ["*.in.test", "a.test", "10.0/16"], "ExcludeSimpleHostnames": 1]) { a, _ in a }), ("script", ["ProxyAutoConfigEnable": 1, "ProxyAutoConfigURLString": "http://w.test/p.pac"]), ("script and http", http.merging(["ProxyAutoConfigEnable": 1, "ProxyAutoConfigURLString": "http://w.test/p.pac"]) { a, _ in a }), ("finds", ["ProxyAutoDiscoveryEnable": 1])] as [(String, [String: Any])] {
        for u in ["http://a.test/", "https://a.test/", "http://b.in.test/", "http://10.0.3.4/", "http://plain/", "ftp://a.test/", "http://127.0.0.1/", "http://localhost/"] where n == "but some" || !u.contains("in.test") && !u.contains("10.0") && !u.contains("plain") { let l = CFNetworkCopyProxiesForURL(URL(string: u)! as CFURL, s as CFDictionary).takeRetainedValue() as! [CFDictionary]; tell(n, u, l.map(dict)) }
    }
    tell("system", CFNetworkCopySystemProxySettings() != nil)
}
final class Words: @unchecked Sendable { let l = NSLock(); var all: [String] = []; func add(_ s: String) { l.withLock { all.append(s) } } }
func socket() async {
    let w = Words(); var p: [Int32] = [0, 0]; tell(socketpair(AF_UNIX, SOCK_STREAM, 0, &p))
    var c = CFSocketContext(); c.info = Unmanaged.passUnretained(w).toOpaque()
    let back: CFSocketCallBack = { s, t, a, d, i in
        let w = Unmanaged<Words>.fromOpaque(i!).takeUnretainedValue()
        switch t { case .dataCallBack: w.add("data \(text(Unmanaged<CFData>.fromOpaque(d!).takeUnretainedValue())) \(a.map { CFDataGetLength($0) } ?? -1)"); case .acceptCallBack: w.add("accepted \(d!.load(as: Int32.self) >= 0) \(a.map { CFDataGetLength($0) } ?? -1)"); close(d!.load(as: Int32.self)); case .connectCallBack: w.add("connected \(d.map { $0.load(as: Int32.self) } ?? 0)"); default: w.add("other \(t.rawValue)") }
    }
    let s = CFSocketCreateWithNative(nil, p[0], CFSocketCallBackType.dataCallBack.rawValue, back, &c)!, r = CFSocketCreateRunLoopSource(nil, s, 0)!
    tell("native", CFSocketGetNative(s) == p[0], CFSocketIsValid(s), CFSocketGetSocketFlags(s), CFSocketCreateWithNative(nil, p[0], 0, nil, nil) === s, CFGetTypeID(s) == CFSocketGetTypeID())
    CFRunLoopAddSource(CFRunLoopGetMain(), r, .commonModes)
    func rest() async { try? await Task.sleep(for: .milliseconds(100)) }
    _ = write(p[1], "one", 3); await rest(); _ = write(p[1], "two", 3); await rest()
    tell("sent", CFSocketSendData(s, nil, Data("back".utf8) as CFData, 1).rawValue); var b = [UInt8](repeating: 0, count: 10); tell("came", read(p[1], &b, 10))
    close(p[1]); await rest(); tell(w.all, CFSocketIsValid(s)); w.all = []; CFSocketInvalidate(s); tell("valid", CFSocketIsValid(s), CFRunLoopSourceIsValid(r), fcntl(p[0], F_GETFD))
    let l = CFSocketCreate(nil, PF_INET, SOCK_STREAM, IPPROTO_TCP, CFSocketCallBackType.acceptCallBack.rawValue, back, &c)!; var a = sockaddr_in(); a.sin_len = 16; a.sin_family = 2; a.sin_addr.s_addr = 0x0100007f
    tell("bound", CFSocketSetAddress(l, Data(bytes: &a, count: 16) as CFData).rawValue); CFRunLoopAddSource(CFRunLoopGetMain(), CFSocketCreateRunLoopSource(nil, l, 0), .commonModes)
    let at = CFSocketCopyAddress(l)!; tell("address", told(at as Data), CFSocketCopyPeerAddress(l) == nil)
    let t = CFSocketCreate(nil, 0, 0, 0, CFSocketCallBackType.connectCallBack.rawValue | CFSocketCallBackType.writeCallBack.rawValue, back, &c)!; CFRunLoopAddSource(CFRunLoopGetMain(), CFSocketCreateRunLoopSource(nil, t, 0), .commonModes)
    tell("connects", CFSocketConnectToAddress(t, at, -1).rawValue); await rest(); tell(w.all.sorted(), CFSocketCopyPeerAddress(t).map { ($0 as Data) == (at as Data) } ?? false); w.all = []
    CFSocketInvalidate(l); let u = CFSocketCreate(nil, 0, 0, 0, CFSocketCallBackType.connectCallBack.rawValue, back, &c)!; CFRunLoopAddSource(CFRunLoopGetMain(), CFSocketCreateRunLoopSource(nil, u, 0), .commonModes)
    tell("refused", CFSocketConnectToAddress(u, at, -1).rawValue); await rest(); tell(w.all); tell("refused at once", CFSocketConnectToAddress(CFSocketCreate(nil, 0, 0, 0, 0, nil, nil)!, at, 1).rawValue); CFSocketInvalidate(t); CFSocketInvalidate(u)
}
func pair() {
    for closes in [false, true] {
        var p: [Int32] = [0, 0]; _ = socketpair(AF_UNIX, SOCK_STREAM, 0, &p); var i: Unmanaged<CFReadStream>?, o: Unmanaged<CFWriteStream>?
        CFStreamCreatePairWithSocket(nil, p[0], &i, &o); let r = i!.takeRetainedValue(), w = o!.takeRetainedValue()
        if closes { tell("closes", CFReadStreamSetProperty(r, CFStreamPropertyKey(rawValue: kCFStreamPropertyShouldCloseNativeSocket), kCFBooleanTrue), CFWriteStreamSetProperty(w, CFStreamPropertyKey(rawValue: kCFStreamPropertyShouldCloseNativeSocket), kCFBooleanTrue)) }
        tell("status", CFReadStreamGetStatus(r).rawValue, CFWriteStreamGetStatus(w).rawValue, "open", CFReadStreamOpen(r), CFWriteStreamOpen(w), CFReadStreamGetStatus(r).rawValue, CFWriteStreamGetStatus(w).rawValue)
        tell("wrote", CFWriteStreamWrite(w, Array("hello".utf8), 5)); var b = [UInt8](repeating: 0, count: 10); tell("came", read(p[1], &b, 10)); _ = write(p[1], "there", 5); tell("read", CFReadStreamRead(r, &b, 10), String(decoding: b[..<5], as: UTF8.self))
        let n = CFReadStreamCopyProperty(r, CFStreamPropertyKey.socketNativeHandle) as? Data; tell("handle", n.map { $0.withUnsafeBytes { $0.load(as: Int32.self) } == p[0] } ?? false)
        close(p[1]); tell("end", CFReadStreamRead(r, &b, 10), CFReadStreamGetStatus(r).rawValue); CFReadStreamClose(r); CFWriteStreamClose(w); tell("still open", fcntl(p[0], F_GETFD) >= 0); if !closes { close(p[0]) }
    }
}
func asks() async {
    await part("message") { message() }
    await part("auth") { auth() }
    await part("proxies") { proxies() }
    await part("socket") { await socket() }
    await part("pair") { pair() }
}
func question() async throws { await asks() }
try await question()
