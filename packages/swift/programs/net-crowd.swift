// with Server
// Tasks that come while others wait and end: a server has no more connections of a session than the session says
final class Crowd: @unchecked Sendable {
    let lock = NSLock()
    var open = 0, most = 0, served = 0
    func come() { lock.withLock { open += 1; most = max(most, open) } }
    func go() { lock.withLock { open -= 1 } }
}
for (limit, hangs) in [(1, false), (2, false), (6, true)] {
    let crowd = Crowd()
    let server = Server { p, _ in
        crowd.come()
        while let _ = p.request() {
            usleep(200)
            // A server that ends the connection after some answers
            let last = hangs && crowd.lock.withLock { crowd.served += 1; return crowd.served % 7 == 0 }
            if last { crowd.go() }
            p.answer("200 OK", last ? "Connection: close\r\n" : "", "here")
            if last { return }
        }
        crowd.go()
    }
    let c = URLSessionConfiguration.ephemeral
    c.httpMaximumConnectionsPerHost = limit
    let session = URLSession(configuration: c), url = server.url("/")
    let all = DispatchGroup()
    for i in 0..<600 {
        all.enter()
        session.dataTask(with: url) { d, _, e in
            if d.map({ String(decoding: $0, as: UTF8.self) }) != "here" { print("wrong", e as Any) }
            all.leave()
        }.resume()
        if i % 3 == 0 { usleep(useconds_t(i % 11) * 40) }
    }
    all.wait()
    print("limit \(limit): \(crowd.most) at once", crowd.most <= limit)
    session.invalidateAndCancel()
}
