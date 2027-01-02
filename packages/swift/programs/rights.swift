// LocalAuthentication without anybody to ask: rights, what the store keeps, contexts; each line is Apple's
import Foundation
import LocalAuthentication
import Security
nonisolated(unsafe) var only = ""
let lock = NSRecursiveLock()
func tell(_ all: Any..., separator: String = " ") { lock.withLock { print(all.map { "\($0)" }.joined(separator: separator)) } }
func part(_ n: String, _ body: () async -> Void) async { if only.isEmpty || only == n { await body() } }
func says(_ e: (any Error)?) -> String { guard let e else { return "nil" }; let n = e as NSError; return "\(type(of: e)) \(n.domain) \(n.code) | \(e.localizedDescription) | \(n.userInfo.keys.sorted()) | \(n.userInfo[NSDebugDescriptionErrorKey] ?? "-") | \(opt(n.userInfo[NSUnderlyingErrorKey]))" }
func opt<T>(_ v: T?) -> String { v.map { "\($0)" } ?? "nil" }
func told(_ n: String, _ f: (@escaping @Sendable (String) -> Void) -> Void) async {
    nonisolated(unsafe) var done = false
    let s: String = await withCheckedContinuation { c in
        func end(_ s: String) { lock.withLock { if !done { done = true; c.resume(returning: s) } } }
        nonisolated(unsafe) let e = end
        DispatchQueue.global().asyncAfter(deadline: .now() + 4) { e("nothing in 4 s") }
        f { e($0 + (Thread.isMainThread ? " [main]" : " [other]")) }
    }
    tell(n, "->", s)
}
nonisolated(unsafe) var kept: [NSKeyValueObservation] = []
func asks() async {
    await part("context") {
        for p in [LAPolicy.deviceOwnerAuthentication, .deviceOwnerAuthenticationWithBiometrics] { let c = LAContext(); var e: NSError?; tell(p.rawValue, c.biometryType.rawValue, c.canEvaluatePolicy(p, error: &e), says(e), c.biometryType.rawValue, opt(c.evaluatedPolicyDomainState)) }
        let c = LAContext(); tell(c.interactionNotAllowed, opt(c.localizedFallbackTitle), opt(c.localizedCancelTitle), c.localizedReason.debugDescription, c.touchIDAuthenticationAllowableReuseDuration, LATouchIDAuthenticationMaximumAllowableReuseDuration)
        if #available(iOS 18, *) { let d = c.domainState; tell(opt(d.stateHash), opt(d.biometry.stateHash), d.biometry.biometryType.rawValue, opt(d.companion.stateHash), d.companion.availableCompanionTypes) }
        for (n, f) in [("none", []), ("use", .privateKeyUsage), ("presence", .userPresence), ("any", .biometryAny), ("code", .devicePasscode), ("password", .applicationPassword)] as [(String, SecAccessControlCreateFlags)] {
            guard let a = SecAccessControlCreateWithFlags(nil, kSecAttrAccessibleWhenUnlockedThisDeviceOnly, f, nil) else { continue }
            for o in [LAAccessControlOperation.createItem, .useItem, .useKeySign] { let x = LAContext(); x.interactionNotAllowed = true; await told("access \(n) \(o.rawValue)") { done in x.evaluateAccessControl(a, operation: o, localizedReason: "why") { done("\($0) \(says($1))") } } }
        }
        tell(c.setCredential(Data("secret".utf8), type: .applicationPassword), c.isCredentialSet(.applicationPassword), c.setCredential(nil, type: .applicationPassword), c.isCredentialSet(.applicationPassword))
        c.invalidate(); var e: NSError?; tell(c.canEvaluatePolicy(.deviceOwnerAuthentication, error: &e), says(e), c.setCredential(Data(), type: .applicationPassword))
    }
    await part("right") {
        for (n, r) in [("default", LARight()), ("biometry", LARight(requirement: .biometry)), ("current", LARight(requirement: .biometryCurrentSet)), ("fallback", LARight(requirement: .biometry(fallback: .devicePasscode))), ("fallback default", LARight(requirement: .biometry(fallback: .default)))] {
            tell(n, r.state.rawValue, r.tag)
            kept.append(r.observe(\.state) { r, _ in tell(n, "state", r.state.rawValue, Thread.isMainThread) })
            await told("\(n) can") { done in r.checkCanAuthorize { done(says($0)) } }
            await told("\(n) authorize") { done in r.authorize(localizedReason: "why") { done(says($0)) } }
            tell(n, "then", r.state.rawValue)
            await told("\(n) deauthorize") { done in r.deauthorize { done("done") } }
            tell(n, "last", r.state.rawValue)
        }
        do { try await LARight().checkCanAuthorize(); tell("can") } catch { tell("async", says(error)) }
    }
    await part("store") {
        let s = LARightStore.shared; tell(s === LARightStore.shared)
        await told("none") { done in s.right(forIdentifier: "nobody") { r, e in done("\(opt(r)) \(says(e))") } }
        await told("remove none") { done in s.removeRight(forIdentifier: "nobody") { done(says($0)) } }
        for (n, r) in [("default", LARight()), ("biometry", LARight(requirement: .biometry))] {
            await told("save \(n)") { done in s.saveRight(r, identifier: "one \(n)") { r, e in done("\(r == nil ? "none" : "one \(r!.state.rawValue) \(r!.tag)") \(says(e))") } }
            await told("save \(n) with a secret") { done in s.saveRight(r, identifier: "two \(n)", secret: Data("secret".utf8)) { r, e in done("\(r == nil ? "none" : "one \(r!.state.rawValue)") \(says(e))") } }
            await told("find \(n)") { done in s.right(forIdentifier: "one \(n)") { r, e in done("\(r == nil ? "none" : "one \(r!.state.rawValue)") \(says(e))") } }
        }
    }
    await part("kept") {
        guard let r = try? await LARightStore.shared.saveRight(LARight(), identifier: "kept", secret: Data("secret".utf8)) else { tell("none is kept"); return }
        await told("secret") { done in r.secret.loadData { d, e in done("\(opt(d)) \(says(e))") } }
        await told("public") { done in r.key.publicKey.exportBytes { d, e in done("\(opt(d)) \(opt(d?.first)) \(says(e))") } }
        for a in [SecKeyAlgorithm.ecdsaSignatureMessageX962SHA256, .ecdsaSignatureDigestX962SHA256, .ecdhKeyExchangeStandard, .eciesEncryptionCofactorX963SHA256AESGCM, .rsaSignatureMessagePKCS1v15SHA256] { tell(a.rawValue, r.key.canSign(using: a), r.key.canDecrypt(using: a), r.key.canExchangeKeys(using: a), r.key.publicKey.canVerify(using: a), r.key.publicKey.canEncrypt(using: a)) }
        await told("sign before") { done in r.key.sign(Data("m".utf8), algorithm: .ecdsaSignatureMessageX962SHA256) { d, e in done("\(d == nil ? "none" : "some") \(says(e))") } }
        await told("authorize") { done in r.authorize(localizedReason: "why") { done(says($0)) } }
        nonisolated(unsafe) var signature: Data?
        await told("sign") { done in r.key.sign(Data("m".utf8), algorithm: .ecdsaSignatureMessageX962SHA256) { d, e in signature = d; done("\(d == nil ? "none" : "some") \(says(e))") } }
        if let signature { await told("verify") { done in r.key.publicKey.verify(Data("m".utf8), signature: signature, algorithm: .ecdsaSignatureMessageX962SHA256) { done(says($0)) } }; await told("verify another") { done in r.key.publicKey.verify(Data("n".utf8), signature: signature, algorithm: .ecdsaSignatureMessageX962SHA256) { done(says($0)) } } }
        nonisolated(unsafe) var sealed: Data?
        await told("encrypt") { done in r.key.publicKey.encrypt(Data("m".utf8), algorithm: .eciesEncryptionCofactorX963SHA256AESGCM) { d, e in sealed = d; done("\(opt(d)) \(says(e))") } }
        if let sealed { await told("decrypt") { done in r.key.decrypt(sealed, algorithm: .eciesEncryptionCofactorX963SHA256AESGCM) { d, e in done("\(d.map { String(decoding: $0, as: UTF8.self) } ?? "none") \(says(e))") } } }
        await told("secret after") { done in r.secret.loadData { d, e in done("\(d.map { String(decoding: $0, as: UTF8.self) } ?? "none") \(says(e))") } }
        await told("remove") { done in LARightStore.shared.removeRight(r) { done(says($0)) } }
        await told("remove again") { done in LARightStore.shared.removeRight(r) { done(says($0)) } }
        await told("remove all") { done in LARightStore.shared.removeAllRights { done(says($0)) } }
    }
    await part("numbers") {
        tell([LARight.State.unknown, .authorizing, .authorized, .notAuthorized].map(\.rawValue), [LABiometryType.none, .touchID, .faceID, .opticID].map(\.rawValue), [LAAccessControlOperation.createItem, .useItem, .createKey, .useKeySign, .useKeyDecrypt, .useKeyKeyExchange].map(\.rawValue), LACredentialType.applicationPassword.rawValue, LACredentialType.smartCardPIN.rawValue)
        for c in -14 ... 0 { tell(c, NSError(domain: LAErrorDomain, code: c).localizedDescription, "|", LAError.Code(rawValue: c).map { "\(LAError($0).localizedDescription) \(LAError($0).errorUserInfo)" } ?? "-") }
        tell(NSError(domain: LAErrorDomain, code: -1004).localizedDescription, LAError.Code.notInteractive.rawValue)
    }
}
func question() async throws { await asks() }
try await question()
