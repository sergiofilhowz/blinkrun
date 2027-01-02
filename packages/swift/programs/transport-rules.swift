// An app's rules for what it reaches without TLS: names with and without what is below them, its own network, addresses. As Apple's.
import Foundation
import Network
let folder = NSTemporaryDirectory() + "/rules.app"
try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
try """
<plist version="1.0"><dict><key>CFBundleIdentifier</key><string>test.rules</string><key>NSAppTransportSecurity</key><dict><key>NSAllowsLocalNetworking</key><true/><key>NSExceptionDomains</key><dict><key>allowed.test</key><dict><key>NSExceptionAllowsInsecureHTTPLoads</key><true/></dict><key>with.test</key><dict><key>NSIncludesSubdomains</key><true/><key>NSExceptionAllowsInsecureHTTPLoads</key><true/></dict><key>temp.test</key><dict><key>NSTemporaryExceptionAllowsInsecureHTTPLoads</key><true/></dict><key>strict.test</key><dict><key>NSExceptionRequiresForwardSecrecy</key><true/></dict><key>open.test</key><dict><key>NSExceptionRequiresForwardSecrecy</key><false/></dict><key>a.local</key><dict><key>NSIncludesSubdomains</key><true/></dict><key>localhost</key><dict><key>NSIncludesSubdomains</key><true/></dict><key>1.2.3.4</key><dict><key>NSExceptionAllowsInsecureHTTPLoads</key><true/></dict><key>Big.Test</key><dict><key>NSExceptionAllowsInsecureHTTPLoads</key><true/></dict></dict></dict></dict></plist>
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
try await tries(["allowed.test", "x.allowed.test", "with.test", "x.with.test", "x.y.with.test", "ALLOWED.TEST", "allowed.test.", "temp.test", "strict.test", "open.test", "big.test", "BIG.test", "other.test", "nowith.test"])
try await tries(["a", "a.local", "b.a.local", "b.local", "localhost", "x.localhost", "a."])
try await tries(["1.2.3.4", "5.6.7.8", "10.0.0.1", "127.0.0.1", "169.254.1.1", "172.20.1.1", "[fe80::1]", "[2001:db8::1]"])
