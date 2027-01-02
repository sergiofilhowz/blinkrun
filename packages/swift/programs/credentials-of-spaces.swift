// Spaces of proxies, of no realm and of protocols that nobody knows; which credential is taken where several are kept
import Foundation
import Security
nonisolated(unsafe) var only = ""
let lock = NSRecursiveLock()
func tell(_ s: String) { lock.withLock { Swift.print(s) } }
func part(_ n: String, _ body: () async throws -> Void) async { if only.isEmpty || only == n { do { try await body() } catch { tell("thrown \(error)") } } }
func bare(_ s: String) -> String { s.replacingOccurrences(of: "0x[0-9a-f]{6,}", with: "0x", options: .regularExpression) }
func space(_ h: String, _ p: Int = 80, realm: String? = nil, way m: String = NSURLAuthenticationMethodHTTPBasic, proto: String = "http") -> URLProtectionSpace { URLProtectionSpace(host: h, port: p, protocol: proto, realm: realm, authenticationMethod: m) }
func word(_ c: URLCredential?) -> String { c.map { "\($0.user ?? "nil"):\($0.password ?? "nil"):\($0.persistence.rawValue):\($0.hasPassword)" } ?? "nil" }
func all(_ d: [String: URLCredential]?) -> String { d.map { $0.sorted { $0.key < $1.key }.map { "\($0.key)=\(word($0.value))" }.joined(separator: ", ") } ?? "nil" }
let store = URLCredentialStorage.shared
func clean(_ s: URLProtectionSpace) { for c in (store.credentials(for: s) ?? [:]).values { store.remove(c, for: s, options: [NSURLCredentialStorageRemoveSynchronizableCredentials: true]) } }
func rest() async { try? await Task.sleep(for: .milliseconds(250)) }
func says(_ s: URLProtectionSpace) -> String { "\(s.host) \(s.port) \(s.protocol ?? "nil") \(s.proxyType ?? "nil") \(s.realm ?? "nil") \(s.authenticationMethod) \(s.isProxy()) \(s.receivesCredentialSecurely)" }
func asks() async throws {
    await part("proxies") {
        let ways: [String?] = [nil, NSURLAuthenticationMethodHTTPBasic, NSURLAuthenticationMethodHTTPDigest, NSURLAuthenticationMethodNTLM]
        for t: String? in [NSURLProtectionSpaceHTTPProxy, NSURLProtectionSpaceHTTPSProxy, NSURLProtectionSpaceFTPProxy, NSURLProtectionSpaceSOCKSProxy, "else", nil] { for w in ways { for r in ["r", nil] as [String?] { tell("\(t ?? "nil") \(r ?? "nil"): \(says(URLProtectionSpace(proxyHost: "p.test", port: 1, type: t, realm: r, authenticationMethod: w)))") } } }
        for p: String? in ["http", "https", "ftp", "ftps", "HTTP", "else", nil] { tell("\(p ?? "nil"): \(says(URLProtectionSpace(host: "h.test", port: 0, protocol: p, realm: "", authenticationMethod: nil)))") }
    }
    await part("defaults") {
        func one(_ u: String, _ p: URLCredential.Persistence = .forSession) -> URLCredential { URLCredential(user: u, password: "1", persistence: p) }
        let s = space("more.test"); store.set(one("b"), for: s); await rest(); tell("first \(word(store.defaultCredential(for: s)))"); store.set(one("a"), for: s); await rest(); tell("second \(word(store.defaultCredential(for: s)))"); store.remove(one("b"), for: s); await rest(); tell("first gone \(word(store.defaultCredential(for: s)))"); store.set(one("c"), for: s); await rest(); tell("third \(word(store.defaultCredential(for: s)))"); clean(s); await rest(); store.set(one("d"), for: s); await rest(); tell("anew \(word(store.defaultCredential(for: s)))")
        store.setDefaultCredential(one("z", .none), for: s); await rest(); tell("of none \(word(store.defaultCredential(for: s)))"); store.set(one("e"), for: s); await rest(); tell("another \(word(store.defaultCredential(for: s))) of \(all(store.credentials(for: s)))"); store.setDefaultCredential(one("e"), for: s); await rest(); store.remove(one("d"), for: s); await rest(); tell("the other gone \(word(store.defaultCredential(for: s)))"); clean(s)
        let t = space("none.test"); store.setDefaultCredential(one("n", .none), for: t); await rest(); tell("nobody \(word(store.defaultCredential(for: t)))"); store.setDefaultCredential(one("m"), for: t); await rest(); tell("default first \(word(store.defaultCredential(for: t))) of \(all(store.credentials(for: t)))"); clean(t)
    }
    await part("others") {
        let c = URLCredential(user: "", password: "", persistence: .forSession); tell("\(bare("\(c)")) \(c.hasPassword) \(c.user ?? "nil")")
        let s = space("empty.test"); store.set(c, for: s); await rest(); tell(all(store.credentials(for: s))); clean(s)
    }
    await part("hosts") {
        let s = space("Upper.test"); store.set(URLCredential(user: "a", password: "1", persistence: .forSession), for: s); await rest(); tell("lower \(all(store.credentials(for: space("upper.test")))) way \(all(store.credentials(for: space("Upper.test", way: NSURLAuthenticationMethodDefault)))) realm \(all(store.credentials(for: space("Upper.test", realm: "r")))) empty realm \(all(store.credentials(for: space("Upper.test", realm: "")))) port 0 \(all(store.credentials(for: space("Upper.test", 0))))"); tell("\(space("a.test", realm: "") == space("a.test")) \(space("a.test", 0) == space("a.test", 80))"); clean(s)
    }
}
func question() async throws { try await asks() }
try await question()
