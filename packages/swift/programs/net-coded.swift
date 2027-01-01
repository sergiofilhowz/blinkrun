// with Server
// What comes packed is unpacked: gzip, deflate with and without its wrapper, in pieces, cut short, and not packed at all.
let text = String(repeating: "All work and no play makes Jack a dull boy. ", count: 60)
let gz = Data(base64Encoded: "H4sIAAAAAAAC/+3KwQ2AIBBFwVZ+BfTA1S5W8cTKGowxdC9nanjXyWR3fdGrrBW10O02dFk9H212TFZ5Z9ljJGUul8vlcrlcLne5P6inyhZQCgAA")!
let zlib = Data(base64Encoded: "eNrtysENgCAQRcFWfgX0wNUuVvHEyhqMMXQvZ2p418lkd33Rq6wVtdDtNnRZPR9tdkxWeWfZYyRlLpfL5XK5XC53uT8eL4HW")!
let raw = Data(zlib.dropFirst(2).dropLast(4))
let server = Server { peer, k in
    while let r = peer.request() {
        let p = String(r.head.split(separator: " ")[1])
        func answer(_ coding: String, _ d: Data, type: String = "text/plain; charset=utf-8", length: Bool = true, more: String = "") { peer.send(Array("HTTP/1.1 200 OK\r\nContent-Type: \(type)\r\nContent-Encoding: \(coding)\r\n\(more)\(length ? "Content-Length: \(d.count)\r\n" : "")\r\n".utf8) + [UInt8](d)) }
        switch p {
        case "/gzip": answer("gzip", gz)
        case "/x-gzip": answer("x-gzip", gz)
        case "/deflate": answer("deflate", zlib)
        case "/raw": answer("deflate", raw)
        case "/identity": answer("identity", Data(text.utf8))
        case "/unknown": answer("zoo", Data("zoo".utf8))
        case "/twice": answer("gzip, gzip", gz)
        case "/not": answer("gzip", Data("hello".utf8))
        case "/short": answer("gzip", gz.prefix(60))
        case "/longer": answer("gzip", gz + Data("more".utf8))
        case "/members": answer("gzip", gz + gz)
        case "/empty": answer("gzip", Data())
        case "/file.gz": answer("gzip", gz, type: "application/x-gzip")
        case "/close": answer("gzip", gz, length: false); return
        case "/pieces": peer.send("HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nContent-Encoding: gzip\r\nTransfer-Encoding: chunked\r\n\r\n"); for b in gz { peer.send([UInt8]("1\r\n".utf8) + [b] + [UInt8]("\r\n".utf8)) }; peer.send("0\r\n\r\n")
        case "/br": answer("br", Data([0x0B, 0x02, 0x80, 0x68, 0x65, 0x6C, 0x6C, 0x6F, 0x03]))
        default: peer.answer("200 OK", "Content-Type: text/plain\r\n", "x")
        }
    }
}
let s = URLSession(configuration: .ephemeral)
for p in ["/gzip", "/x-gzip", "/deflate", "/raw", "/identity", "/unknown", "/twice", "/not", "/short", "/longer", "/members", "/empty", "/file.gz", "/close", "/pieces", "/br"] {
    nonisolated(unsafe) var task: URLSessionDataTask!
    wait { done in
        task = s.dataTask(with: server.url(p)) { d, r, e in
            let h = r as? HTTPURLResponse
            print(p, d.map { $0 == Data(text.utf8) ? "the text" : "\($0.count) \(String(decoding: $0.prefix(8), as: UTF8.self))" } ?? "nil", p == "/close" || p == "/pieces" ? 0 : h?.expectedContentLength ?? -9, (h?.allHeaderFields ?? [:]).map { "\($0.key)=\($0.value)" }.sorted(), (e as NSError?)?.code ?? 0)
            done()
        }
        task.resume()
    }
    // Whether the end has come by then is a race for these two.
    if p != "/close", p != "/pieces" { print("  ", task.countOfBytesReceived, task.countOfBytesExpectedToReceive) }
}
