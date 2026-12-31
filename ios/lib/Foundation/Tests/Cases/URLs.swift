// One line for each address and each of what it is made of.
func each(_ name: String, _ all: [(String, Any?)]) { say(name, all.map { "\($0.0)=\($0.1.map { "\($0)" } ?? "nil")" }.joined(separator: " | ")) }
let all = ["http://a/%zz", "http://exämple.com/ä?q=é#ö", "http://a b/c", "http://a/b c", "", " ", "a b", "http://[::1]:80/x", "http://u:p@h:8080/p/a/t/h?q=1&r=2#frag", "mailto:a@b.c", "file:///tmp", "file:///tmp/", "//host/x", "/abs/path", "rel/path/", "http://host", "http://host/", "http://host?x", "HTTP://HOST/A/../b", "http://a:99999/", "http://a:x/", "http://a/b%2Fc/d%20e", "1http://x", "a:b:c", "http://a/{x}|y", "http://a/?q={x}|y^`", "http://a/#a#b", "x://", "data:text/plain;base64,SGk=", "http://a//b///c", "http://%41/", "http://a%20b/", "a/b:c", ":x", "http://user@/", "tel:+1 22", "http://日本.jp/", "about:blank", "iii://storage/b/k", "http://a/b;p=1;q", "http://a/%", "http://a/b%20c%zz d", "?q", "#f", "http://EXAMPLE.com:/x"]
for s in all {
    topic = "url \(s) "
    guard let u = URL(string: s) else { say("made", nil); continue }
    each("is", [("s", u.absoluteString), ("scheme", u.scheme), ("host", u.host), ("host%", u.host(percentEncoded: true)), ("port", u.port), ("user", u.user), ("password", u.password), ("path", u.path), ("path%", u.path()), ("query", u.query), ("query%", u.query()), ("fragment", u.fragment), ("last", u.lastPathComponent), ("ext", u.pathExtension), ("parts", u.pathComponents), ("dir", u.hasDirectoryPath), ("file", u.isFileURL)])
    each("made", [("up", u.deletingLastPathComponent()), ("x y", u.appendingPathComponent("x y")), ("/z/", u.appendingPathComponent("/z/")), ("e f", u.appendingPathExtension("e f")), ("-ext", u.deletingPathExtension()), ("standard", u.standardized), ("path", u.appending(path: "a/b?c")), ("component", u.appending(component: "a/b")), ("items", u.appending(queryItems: [URLQueryItem(name: "a b", value: "c&d")])), ("dir", u.appendingPathComponent("d", isDirectory: true))])
}
let base = URL(string: "http://a/b/c/d;p?q")!
for s in ["g:h", "g", "./g", "g/", "/g", "//g", "?y", "g?y", "#s", "g#s", ";x", "", ".", "./", "..", "../", "../g", "../..", "../../g", "../../../g", "/./g", "/../g", "g.", "..g", "./../g", "g/./h", "g/../h", "http:g"] {
    topic = "beside \(s) "
    let u = URL(string: s, relativeTo: base)
    each("is", [("s", u?.absoluteString), ("relative", u?.relativeString), ("path", u?.path), ("relativePath", u?.relativePath), ("said", u), ("base", u?.baseURL), ("whole", u?.absoluteURL)])
}
for s in ["/usr", "/usr/", "/nope/x", "/tmp/a b%", "/a/../b/./c", "/", "//x", "/tmp/ß", "/a:b;c?d#e&f=g+h,i@j[k]", "/x.tar.gz", "/a/"] {
    topic = "file \(s) "
    let u = URL(fileURLWithPath: s), v = URL(filePath: s, directoryHint: .isDirectory), w = URL(filePath: s, directoryHint: .notDirectory)
    each("is", [("s", u.absoluteString), ("path", u.path), ("relative", u.relativePath), ("last", u.lastPathComponent), ("parts", u.pathComponents), ("ext", u.pathExtension), ("up", u.deletingLastPathComponent().path), ("-ext", u.deletingPathExtension().path), ("standard", u.standardizedFileURL.path), ("bin", u.deletingLastPathComponent().appendingPathComponent("usr").absoluteString), ("dir", u.hasDirectoryPath), ("base", u.baseURL)])
    each("hinted", [("dir", v), ("not", w), ("asked", URL(filePath: s)), ("/q/", w.appending(path: "/q/", directoryHint: .notDirectory)), ("q", w.appending(path: "q", directoryHint: .isDirectory)), ("two", w.appending(components: "a", "b c")), ("same", v == w), ("isDirectory", URL(fileURLWithPath: s, isDirectory: true))])
}
for s in all + ["/a", "a:b/c", "http://h/?a=1&b&c=&=d&a=2", "http://h/?a=%20+%2B"] {
    topic = "parts \(s) "
    guard let c = URLComponents(string: s) else { say("made", nil); continue }
    each("are", [("s", c.string), ("scheme", c.scheme), ("host", c.host), ("host%", c.encodedHost), ("port", c.port), ("path", c.path), ("path%", c.percentEncodedPath), ("query", c.query), ("query%", c.percentEncodedQuery), ("fragment", c.fragment), ("items", c.queryItems), ("items%", c.percentEncodedQueryItems), ("url", c.url)])
}
topic = "built "
var c = URLComponents()
func now(_ what: String) { say(what, [c.string as Any, c.url as Any, c.description]) }
now("empty"); c.scheme = "https"; now("scheme"); c.host = "é.com"; now("host"); c.path = "/a b/ü?#"; now("path")
c.queryItems = [URLQueryItem(name: "a b", value: "1&2=3+4#;/?"), URLQueryItem(name: "n", value: nil), URLQueryItem(name: "", value: "")]; now("items"); say("items are", c.queryItems)
c.fragment = "x#y"; now("fragment"); c.user = "u:@"; c.password = "p/:"; c.port = 5; now("user"); c.queryItems = []; now("no items"); c.queryItems = nil; now("nil items"); c.path = "rel"; now("rel"); c.path = "/rel"
c.host = nil; now("no host"); c.user = nil; c.password = nil; c.port = nil; now("no user"); c.path = "//x"; now("//x"); c.query = "a b=ç&d"; now("query"); c.percentEncodedQuery = "a%20b"; now("query%"); say("query is", c.query)
topic = "said "
say("item", URLQueryItem(name: "a", value: "b")); say("item", URLQueryItem(name: "a", value: nil)); say("whole", URL(string: "x", relativeTo: base)!.absoluteURL)
say("debug", [URL(string: "x", relativeTo: base)!.debugDescription, "\([URL(string: "http://a/b?c")!])", "\(Optional(URL(string: "http://a/b?c")!) as Any)"])
say("strict", [URL(string: "http://a b", encodingInvalidCharacters: false) as Any, URL(string: "http://a/b", encodingInvalidCharacters: false) as Any])
say("same", [URL(string: "http://a/")! == URL(string: "http://a")!, URL(string: "x", relativeTo: base)! == URL(string: "http://a/b/c/x")!, URL(string: "http://a/x")!.hashValue == URL(string: "http://a/x")!.hashValue])
let e = JSONEncoder(); e.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
trying("coded") { String(decoding: try e.encode([URL(string: "http://a/b?c")!, URL(string: "x", relativeTo: base)!]), as: UTF8.self) }
trying("read") { try JSONDecoder().decode([URL].self, from: Data("[\"http://a b/\", \"x\"]".utf8)) }; trying("read empty") { try JSONDecoder().decode([URL].self, from: Data("[\"\"]".utf8)) }
trying("parts coded") { String(decoding: try e.encode(URLComponents(string: "http://u@a/b?c#d")!), as: UTF8.self) }
topic = "request "
var r = URLRequest(url: URL(string: "http://a/b")!)
say("new", [r.httpMethod as Any, r.timeoutInterval, r.cachePolicy.rawValue, r.allHTTPHeaderFields as Any, r.httpBody as Any, r.httpShouldHandleCookies, r.description])
r.setValue("a", forHTTPHeaderField: "x-one"); r.addValue("b", forHTTPHeaderField: "X-One"); r.setValue("c", forHTTPHeaderField: "two"); r.httpMethod = "post"; r.httpBody = Data("hi".utf8)
say("set", [r.value(forHTTPHeaderField: "X-ONE") as Any, r.httpMethod as Any, r.httpBody as Any, r.allHTTPHeaderFields!.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }]); r.setValue(nil, forHTTPHeaderField: "TWO"); say("gone", r.allHTTPHeaderFields!.count); r.setValue("z", forHTTPHeaderField: "x-ONE"); say("again", r.allHTTPHeaderFields as Any)
let h = HTTPURLResponse(url: URL(string: "http://a/b/c.txt")!, statusCode: 404, httpVersion: "HTTP/1.1", headerFields: ["content-type": "text/plain; charset=utf-8", "Content-Length": "12", "X-a": "1"])!
say("answer", [h.statusCode, h.mimeType as Any, h.textEncodingName as Any, h.expectedContentLength, h.suggestedFilename as Any, h.value(forHTTPHeaderField: "x-A") as Any, h.allHeaderFields.count])
for n in [100, 200, 201, 204, 301, 302, 304, 307, 400, 401, 403, 404, 405, 409, 410, 413, 418, 429, 500, 501, 502, 503, 504, 599] { say("\(n)", HTTPURLResponse.localizedString(forStatusCode: n)) }
