// What an app without rules of its own reaches without TLS: names, addresses, WebSockets. As Apple's.
import Foundation
import Network
let folder = NSTemporaryDirectory() + "/rules.app"
try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
try """
<plist version="1.0"><dict><key>CFBundleIdentifier</key><string>test.rules</string></dict></plist>
""".write(toFile: folder + "/Info.plist", atomically: true, encoding: .utf8)
setenv("BLINKRUN_BUNDLE", folder, 1)
final class Proxy: @unchecked Sendable {
    let l: NWListener, q = DispatchQueue(label: "proxy"); var asked = false
    init() async throws {
        let p = NWParameters.tcp; p.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any); l = try NWListener(using: p)
        l.newConnectionHandler = { [self] c in
            c.start(queue: q)
            c.receive(minimumIncompleteLength: 1, maximumLength: 9999) { [self] _, _, _, _ in asked = true; c.send(content: Data("HTTP/1.1 200 OK\r\nContent-Length: 2\r\nConnection: close\r\n\r\nhi".utf8), contentContext: .finalMessage, isComplete: true, completion: .contentProcessed { _ in }) }
        }
        await withCheckedContinuation { k in l.stateUpdateHandler = { if $0 == .ready { k.resume() } }; l.start(queue: q) }
    }
}
/// Everything goes to a proxy of this program's own: nothing leaves it, whatever the name says.
func tries(_ hosts: [String], scheme: String = "http") async throws {
    for h in hosts {
        let s = try await Proxy(), c = URLSessionConfiguration.ephemeral, port = Int(s.l.port!.rawValue)
        c.connectionProxyDictionary = ["HTTPEnable": 1, "HTTPProxy": "127.0.0.1", "HTTPPort": port, "HTTPSEnable": 1, "HTTPSProxy": "127.0.0.1", "HTTPSPort": port]; c.timeoutIntervalForRequest = 3
        var end = "nothing"
        do { let u = URL(string: "\(scheme)://\(h)/one")!; if scheme == "ws" { let t = URLSession(configuration: c).webSocketTask(with: u); t.resume(); _ = try await t.receive() } else { _ = try await URLSession(configuration: c).data(from: u) } } catch { end = (error as NSError).code == -1022 ? "refused" : "\(error)" }
        let asked = s.q.sync { s.asked }; print(h, "the proxy", asked ? "was asked" : "wasn't asked", end == "refused" ? end : asked ? "let through" : end); s.l.cancel()
    }
}
try await tries(["a", "a.b", "a.test", "a.local", "A.LOCAL", "x.a.local", "localhost", "x.localhost", "a.", "a.local.", "localhost.", "a.test.", "local", "a.internal", "a.home.arpa", "a.lan", "a_b", "com"])
try await tries(["10.0.0.1", "192.168.1.1", "172.16.0.1", "172.31.255.1", "172.32.0.1", "169.254.1.1", "127.1.2.3", "0.0.0.0", "1.2.3.4", "224.0.0.251", "255.255.255.255", "100.64.0.1", "2130706433", "127.1", "0x7f000001"])
try await tries(["[::1]", "[::]", "[fe80::1]", "[fd00::1]", "[fc00::1]", "[2001:db8::1]", "[::ffff:127.0.0.1]", "[::ffff:1.2.3.4]", "[ff02::1]", "[fec0::1]"])
try await tries(["a", "a.test", "a.local", "127.0.0.1", "10.0.0.1", "1.2.3.4", "localhost"], scheme: "ws")
