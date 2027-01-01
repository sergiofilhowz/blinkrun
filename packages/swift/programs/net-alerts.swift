// with Server Secure
// Each alert that a server may send, before and after its hello; and after the handshake
nonisolated(unsafe) var kind: UInt8 = 0
let s = Server { peer, k in if peer.more() { peer.send([21, 3, 3, 0, 2, 2, kind]); Thread.sleep(forTimeInterval: 0.02) } }
let c = URLSessionConfiguration.ephemeral
c.timeoutIntervalForRequest = 3
let session = URLSession(configuration: c)
var last = ""
for a in 0...125 {
    kind = UInt8(a)
    wait { done in session.dataTask(with: URL(string: "https://127.0.0.1:\(s.port)/")!) { _, _, e in let n = e! as NSError; print(a, n.code, n.userInfo["_kCFStreamErrorCodeKey"] ?? "nil", n.userInfo["_kCFStreamErrorDomainKey"] ?? "nil"); done() }.resume() }
}
exit(0)
