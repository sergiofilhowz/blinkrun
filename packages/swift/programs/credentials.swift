// What a store of credentials gives for a space, whose default it is, and who is told: as Apple's
import Foundation
import Security
nonisolated(unsafe) var only = ""
let lock = NSRecursiveLock()
func tell(_ s: String) { lock.withLock { Swift.print(s) } }
func part(_ n: String, _ body: () async throws -> Void) async { if ["default", "changed", "told", "equal", "streams", "tasks"].contains(n) { do { try await body() } catch { tell("thrown \(error)") } } }
func bare(_ s: String) -> String { s.replacingOccurrences(of: "0x[0-9a-f]{6,}", with: "0x", options: .regularExpression) }
func space(_ h: String, _ p: Int = 80, realm: String? = nil, way m: String = NSURLAuthenticationMethodHTTPBasic, proto: String = "http") -> URLProtectionSpace { URLProtectionSpace(host: h, port: p, protocol: proto, realm: realm, authenticationMethod: m) }
func word(_ c: URLCredential?) -> String { c.map { "\($0.user ?? "nil"):\($0.password ?? "nil"):\($0.persistence.rawValue):\($0.hasPassword)" } ?? "nil" }
func all(_ d: [String: URLCredential]?) -> String { d.map { $0.sorted { $0.key < $1.key }.map { "\($0.key)=\(word($0.value))" }.joined(separator: ", ") } ?? "nil" }
let store = URLCredentialStorage.shared
func clean(_ s: URLProtectionSpace) { for c in (store.credentials(for: s) ?? [:]).values { store.remove(c, for: s, options: [NSURLCredentialStorageRemoveSynchronizableCredentials: true]) } }
func rest() async { try? await Task.sleep(for: .milliseconds(250)) }
func items(_ server: String) -> String {
    var r: CFTypeRef?; let s = SecItemCopyMatching([kSecClass: kSecClassInternetPassword, kSecAttrServer: server, kSecMatchLimit: kSecMatchLimitAll, kSecReturnAttributes: true, kSecReturnData: true, kSecAttrSynchronizable: kSecAttrSynchronizableAny] as CFDictionary, &r)
    guard s == 0, let a = r as? [[String: Any]] else { return "\(s)" }
    return a.map { i in i.keys.sorted().filter { !["agrp", "cdat", "mdat", "sha1", "persistref", "UUID", "musr", "tomb"].contains($0) }.map { k in "\(k)=\((i[k] as? Data).map { String(decoding: $0, as: UTF8.self) } ?? "\(i[k]!)")" }.joined(separator: " ") }.sorted().joined(separator: " | ")
}
func asks() async throws {
    await part("kept") {
        let s = space("kept.test"); tell(all(store.credentials(for: s))); store.set(URLCredential(user: "a", password: "1", persistence: .forSession), for: s); await rest(); tell(all(store.credentials(for: s))); store.set(URLCredential(user: "b", password: "2", persistence: .none), for: s); await rest(); tell(all(store.credentials(for: s))); store.set(URLCredential(user: "a", password: "3", persistence: .forSession), for: s); store.set(URLCredential(user: "c", password: "4", persistence: .forSession), for: s); await rest(); tell(all(store.credentials(for: s)))
        store.set(URLCredential(user: "", password: "", persistence: .forSession), for: s); await rest(); tell(all(store.credentials(for: s)))
        tell("equal space \(all(store.credentials(for: space("kept.test")))) upper \(all(store.credentials(for: space("KEPT.test")))) port \(all(store.credentials(for: space("kept.test", 81)))) realm \(all(store.credentials(for: space("kept.test", realm: "r")))) way \(all(store.credentials(for: space("kept.test", way: NSURLAuthenticationMethodHTTPDigest)))) default way \(all(store.credentials(for: space("kept.test", way: NSURLAuthenticationMethodDefault)))) https \(all(store.credentials(for: space("kept.test", proto: "https"))))")
        tell("in all \(store.allCredentials.filter { $0.key.host.hasSuffix(".test") }.map { "\($0.key.host) \(all($0.value))" }.sorted())"); clean(s); await rest(); tell(all(store.credentials(for: s))); tell(items("kept.test"))
    }
    await part("permanent") {
        let s = space("lasting.test", 8080, realm: "r"), t = space("lasting.test", 443, way: NSURLAuthenticationMethodHTTPDigest, proto: "https"), f = space("form.test", way: NSURLAuthenticationMethodHTMLForm); for x in [s, t, f] { clean(x) }; await rest()
        store.set(URLCredential(user: "a", password: "1", persistence: .permanent), for: s); store.set(URLCredential(user: "b", password: "2", persistence: .permanent), for: t); store.set(URLCredential(user: "c", password: "3", persistence: .permanent), for: f); await rest(); tell(all(store.credentials(for: s))); tell(all(store.credentials(for: t))); tell(all(store.credentials(for: f))); tell(items("lasting.test")); tell(items("form.test"))
        store.set(URLCredential(user: "a", password: "5", persistence: .permanent), for: s); await rest(); tell(items("lasting.test")); store.set(URLCredential(user: "a", password: "6", persistence: .forSession), for: s); await rest(); tell("session over it \(all(store.credentials(for: s)))"); tell(items("lasting.test"))
        tell("removed by a stranger \(SecItemDelete([kSecClass: kSecClassInternetPassword, kSecAttrServer: "lasting.test"] as CFDictionary))"); await rest(); tell(all(store.credentials(for: s))); tell(all(store.credentials(for: t)))
        tell("added by a stranger \(SecItemAdd([kSecClass: kSecClassInternetPassword, kSecAttrServer: "added.test", kSecAttrAccount: "x", kSecAttrPort: 80, kSecAttrProtocol: kSecAttrProtocolHTTP, kSecAttrAuthenticationType: kSecAttrAuthenticationTypeHTTPBasic, kSecValueData: Data("9".utf8)] as CFDictionary, nil))"); await rest(); tell(all(store.credentials(for: space("added.test")))); SecItemDelete([kSecClass: kSecClassInternetPassword, kSecAttrServer: "added.test"] as CFDictionary)
        store.set(URLCredential(user: "s", password: "7", persistence: .synchronizable), for: s); await rest(); tell(all(store.credentials(for: s))); tell(items("lasting.test")); for x in [s, t, f] { clean(x) }; await rest(); tell(items("lasting.test")); tell(items("form.test"))
    }
    await part("default") {
        let s = space("default.test"); tell(word(store.defaultCredential(for: s))); store.set(URLCredential(user: "a", password: "1", persistence: .forSession), for: s); await rest(); tell("only one \(word(store.defaultCredential(for: s)))"); store.setDefaultCredential(URLCredential(user: "b", password: "2", persistence: .forSession), for: s); await rest(); tell("\(word(store.defaultCredential(for: s))) of \(all(store.credentials(for: s)))")
        store.set(URLCredential(user: "b", password: "3", persistence: .forSession), for: s); await rest(); tell("changed \(word(store.defaultCredential(for: s)))"); store.setDefaultCredential(URLCredential(user: "c", password: "4", persistence: .none), for: s); await rest(); tell("of none \(word(store.defaultCredential(for: s))) of \(all(store.credentials(for: s)))")
        store.remove(URLCredential(user: "b", password: "other", persistence: .forSession), for: s); await rest(); tell("another password \(word(store.defaultCredential(for: s))) of \(all(store.credentials(for: s)))"); store.setDefaultCredential(URLCredential(user: "a", password: "1", persistence: .forSession), for: s); clean(s); await rest(); tell("gone \(word(store.defaultCredential(for: s)))")
    }
    await part("changed") {
        let s = space("changed.test"); clean(s); await rest(); nonisolated(unsafe) var said: [String] = []
        let o = NotificationCenter.default.addObserver(forName: .NSURLCredentialStorageChanged, object: nil, queue: nil) { n in let l = "\(n.name.rawValue) \(n.object.map { "\(($0 as AnyObject) === store)" } ?? "nil") \(n.userInfo?.count ?? -1) main \(Thread.isMainThread)"; lock.withLock { said.append(l) } }
        func heard(_ n: String) async { await rest(); tell("\(n): \(lock.withLock { let r = said; said = []; return r })") }
        store.set(URLCredential(user: "a", password: "1", persistence: .forSession), for: s); tell("right after \(lock.withLock { said.count })"); await heard("set"); store.set(URLCredential(user: "a", password: "1", persistence: .forSession), for: s); await heard("the same"); store.set(URLCredential(user: "n", password: "1", persistence: .none), for: s); await heard("of none"); store.setDefaultCredential(URLCredential(user: "a", password: "1", persistence: .forSession), for: s); await heard("default"); store.setDefaultCredential(URLCredential(user: "a", password: "1", persistence: .forSession), for: s); await heard("default again")
        store.remove(URLCredential(user: "z", password: "1", persistence: .forSession), for: s); await heard("one that isn't there"); store.remove(URLCredential(user: "a", password: "1", persistence: .forSession), for: s); await heard("removed"); store.set(URLCredential(user: "p", password: "1", persistence: .permanent), for: s); await heard("permanent"); clean(s); await heard("removed"); NotificationCenter.default.removeObserver(o)
    }
    await part("removal") {
        let s = space("removal.test"); clean(s); await rest(); tell(NSURLCredentialStorageRemoveSynchronizableCredentials); let c = URLCredential(user: "s", password: "1", persistence: .synchronizable); store.set(c, for: s); await rest(); tell(all(store.credentials(for: s))); store.remove(c, for: s); await rest(); tell("without the option \(all(store.credentials(for: s)))"); store.remove(c, for: s, options: [NSURLCredentialStorageRemoveSynchronizableCredentials: false]); await rest(); tell("with false \(all(store.credentials(for: s)))"); store.remove(c, for: s, options: [NSURLCredentialStorageRemoveSynchronizableCredentials: true]); await rest(); tell("with true \(all(store.credentials(for: s)))")
        let p = URLCredential(user: "p", password: "1", persistence: .permanent); store.set(p, for: s); await rest(); store.remove(URLCredential(user: "p", password: "1", persistence: .forSession), for: s); await rest(); tell("a permanent one by a session's \(all(store.credentials(for: s)))"); clean(s)
    }
    await part("told") {
        for c in [URLCredential(user: "u", password: "p", persistence: .forSession), URLCredential(user: "u", password: "p", persistence: .permanent), URLCredential(user: "u", password: "", persistence: .none)] { tell(bare(c.description)); tell(bare(c.debugDescription)); tell("\(c.hasPassword) \(c.identity == nil) \(c.certificates.count)") }
        for s in [space("h.test"), space("h.test", 443, realm: "r", way: NSURLAuthenticationMethodHTTPDigest, proto: "https"), space("h.test", way: NSURLAuthenticationMethodServerTrust, proto: "https"), URLProtectionSpace(proxyHost: "p.test", port: 1, type: NSURLProtectionSpaceHTTPProxy, realm: "r", authenticationMethod: nil)] { tell(bare(s.description)); tell(bare(s.debugDescription)); tell("\(s.authenticationMethod) \(s.receivesCredentialSecurely) \(s.isProxy()) \(s.proxyType ?? "nil") \(s.protocol ?? "nil") \(s.distinguishedNames?.count ?? -1) \(s.serverTrust == nil)") }
        tell("\(type(of: URLCredential(user: "u", password: "p", persistence: .none))) \(type(of: space("a")))")
    }
    await part("equal") {
        let a = URLCredential(user: "u", password: "p", persistence: .forSession); tell("\(a == URLCredential(user: "u", password: "p", persistence: .forSession)) persistence \(a == URLCredential(user: "u", password: "p", persistence: .permanent)) password \(a == URLCredential(user: "u", password: "q", persistence: .forSession)) user \(a == URLCredential(user: "v", password: "p", persistence: .forSession)) hash \(a.hash == URLCredential(user: "u", password: "p", persistence: .forSession).hash) copy \(a.copy() as AnyObject === a)")
        let s = space("h.test", realm: "r"); tell("\(s == space("h.test", realm: "r")) upper \(s == space("H.test", realm: "r")) port \(s == space("h.test", 81, realm: "r")) realm \(s == space("h.test", realm: "q")) nil \(s == space("h.test")) way \(s == space("h.test", realm: "r", way: NSURLAuthenticationMethodHTTPDigest)) default way \(s == space("h.test", realm: "r", way: NSURLAuthenticationMethodDefault)) scheme \(s == space("h.test", realm: "r", proto: "https")) hash \(s.hash == space("h.test", realm: "r").hash)")
    }
    try await part("archived") {
        let a = URLCredential(user: "u", password: "p", persistence: .permanent), d = try NSKeyedArchiver.archivedData(withRootObject: a, requiringSecureCoding: true), b = try NSKeyedUnarchiver.unarchivedObject(ofClass: URLCredential.self, from: d); tell("\(word(b)) \(a == b)"); let s = space("h.test", 81, realm: "r", way: NSURLAuthenticationMethodHTTPDigest), t = try NSKeyedUnarchiver.unarchivedObject(ofClass: URLProtectionSpace.self, from: NSKeyedArchiver.archivedData(withRootObject: s, requiringSecureCoding: true)); tell("\(t.map { "\($0.host) \($0.port) \($0.realm ?? "nil") \($0.authenticationMethod) \($0.protocol ?? "nil")" } ?? "nil") \(s == t)")
        let keys = try PropertyListSerialization.propertyList(from: d, format: nil) as! [String: Any]; tell("\((keys["$objects"] as! [Any]).compactMap { ($0 as? [String: Any])?.keys.sorted() })")
    }
    await part("streams") { tell("\(NSStreamSOCKSErrorDomain) \(NSStreamSocketSSLErrorDomain)"); tell("\(Stream.PropertyKey.socketSecurityLevelKey.rawValue)") }
    await part("tasks") {
        let s = space("task.test"); clean(s); await rest(); let t = URLSession(configuration: .ephemeral).dataTask(with: URL(string: "http://127.0.0.1:1/")!); store.set(URLCredential(user: "a", password: "1", persistence: .forSession), for: s, task: t); await rest(); let w: String = await withCheckedContinuation { k in store.getCredentials(for: s, task: t) { k.resume(returning: "\(all($0)) main \(Thread.isMainThread)") } }; tell(w); let d: String = await withCheckedContinuation { k in store.getDefaultCredential(for: s, task: t) { k.resume(returning: "\(word($0)) main \(Thread.isMainThread)") } }; tell(d); store.remove(URLCredential(user: "a", password: "1", persistence: .forSession), for: s, options: nil, task: t); await rest(); tell(all(store.credentials(for: s)))
        tell("ephemeral's own \(URLSessionConfiguration.ephemeral.urlCredentialStorage.map { "\($0 === store)" } ?? "nil") default's \(URLSessionConfiguration.default.urlCredentialStorage.map { "\($0 === store)" } ?? "nil") the same each time \(URLSessionConfiguration.ephemeral.urlCredentialStorage === URLSessionConfiguration.ephemeral.urlCredentialStorage)")
    }
    await part("own") {
        let own = URLCredentialStorage(), s = space("own.test"); own.set(URLCredential(user: "a", password: "1", persistence: .forSession), for: s); await rest(); tell("own \(all(own.credentials(for: s))) shared \(all(store.credentials(for: s)))"); let e = URLSessionConfiguration.ephemeral.urlCredentialStorage!; e.set(URLCredential(user: "b", password: "1", persistence: .permanent), for: s); await rest(); tell("ephemeral \(all(e.credentials(for: s))) shared \(all(store.credentials(for: s))) \(items("own.test"))"); tell(bare("\(store)")); clean(s)
    }
}
func question() async throws { try await asks() }
try await question()
