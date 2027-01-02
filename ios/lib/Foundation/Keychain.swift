import Native

// The keychain, as long as the process. What an item has besides what it was given, which names go with which kind, and what is refused
// with which number is what an iPhone simulator answers. Two things are left out: `sha1`, whose reckoning isn't public, and the groups
// that an app has no right to, as nobody here knows its rights.

/// A certificate and the secret key that goes with it
public final class SecIdentity: NSObject, @unchecked Sendable { public let _certificate: SecCertificate, _key: SecKey; init(_ c: SecCertificate, _ k: SecKey) { (_certificate, _key) = (c, k) }
    public override func isEqual(_ other: Any?) -> Bool { (other as? SecIdentity).map { $0._certificate == _certificate && $0._key == _key } ?? false }
    public override var hash: Int { _certificate.hash }
}
extension SecIdentity {
    /// What TLS has to know of who is there: the certificates, this one's first, and what signs, by the numbers that RFC 8446 has in 4.2.3
    public func _show(_ s: _Secure, _ others: [SecCertificate] = []) {
        let kind: _Secure.Key
        switch _key.own { case .rsa: kind = .rsa; case .curve(let c, _, _): kind = c == .p256 ? .p256 : c == .p384 ? .p384 : .p521; case .twisted: return }
        s.show(kind, ([_certificate] + others).map(\.der))
        s.sign = { [_key] way, text in
            let a: SecKeyAlgorithm
            switch way {
            case 0x0403: a = .ecdsaSignatureMessageX962SHA256
            case 0x0503: a = .ecdsaSignatureMessageX962SHA384
            case 0x0603: a = .ecdsaSignatureMessageX962SHA512
            case 0x0804: a = .rsaSignatureMessagePSSSHA256
            case 0x0805: a = .rsaSignatureMessagePSSSHA384
            case 0x0806: a = .rsaSignatureMessagePSSSHA512
            case 0x0401: a = .rsaSignatureMessagePKCS1v15SHA256
            case 0x0501: a = .rsaSignatureMessagePKCS1v15SHA384
            case 0x0601: a = .rsaSignatureMessagePKCS1v15SHA512
            default: return nil
            }
            return SecKeyCreateSignature(_key, a, Data(text) as CFData, nil).map { Array($0 as Data) }
        }
    }
}
public func SecIdentityGetTypeID() -> CFTypeID { 77 }
public func SecIdentityCopyCertificate(_ i: SecIdentity, _ to: UnsafeMutablePointer<SecCertificate?>) -> OSStatus { to.pointee = i._certificate; return errSecSuccess }
/// Of two that go together, or nothing
public func SecIdentityCreate(_ a: CFAllocator?, _ c: SecCertificate, _ k: SecKey) -> SecIdentity? {
    guard let has = c.key, let mine = SecKeyCopyPublicKey(k), SecKeyCopyExternalRepresentation(has, nil) == SecKeyCopyExternalRepresentation(mine, nil) else { return nil }
    return SecIdentity(c, k)
}
public func SecIdentityCopyPrivateKey(_ i: SecIdentity, _ to: UnsafeMutablePointer<SecKey?>) -> OSStatus { to.pointee = i._key; return errSecSuccess }

private struct Refused: Error { let code: OSStatus; init(_ c: OSStatus) { code = c } }
private struct Item {
    let kind: String, id: [UInt8]
    var all: [String: Any], data: Data?, ref: AnyObject?, control: SecAccessControl
    var persistent: Data { Data(Array(kind.utf8) + id) }
    /// What it stands for: what it was made of, or what its bytes are
    var made: AnyObject? {
        if let ref { return ref }
        guard let data else { return nil }
        if kind == "cert" { return SecCertificateCreateWithData(nil, data as CFData) }
        return kind == "keys" ? SecKeyCreateWithData(data as CFData, all as CFDictionary, nil) : nil
    }
    func same(_ o: Item) -> Bool { kind == o.kind && Keychain.first[kind]!.allSatisfy { Keychain.equal(all[$0], o.all[$0]) } }
}
private enum Keychain {
    static let lock = NSLock()
    nonisolated(unsafe) static var items: [Item] = []
    private static let common = "agrp pdmn accc labl sync cdat mdat musr tomb vwht persistref ", certificate = "ctyp cenc subj issr slnr skid pkhh ", key = "kcls klbl perm priv modi atag crtr type bsiz esiz sdat edat sens asen extr next encr decr drve sign vrfy snrc vyrc wrap unwp tkid "
    static let names: [String: Set<String>] = ["genp": common + "desc icmt crtr type invi nega acct svce gena", "inet": common + "desc icmt crtr type invi nega acct sdmn srvr ptcl atyp port path", "cert": common + certificate, "keys": common + key, "idnt": common + certificate + key].mapValues { Set($0.split(separator: " ").map { String($0) }) }
    /// By what an item is told from others
    static let first: [String: [String]] = ["genp": ["acct", "svce", "agrp", "sync"], "inet": ["acct", "sdmn", "srvr", "ptcl", "atyp", "port", "path", "agrp", "sync"], "cert": ["ctyp", "issr", "slnr", "agrp", "sync"], "keys": ["kcls", "klbl", "atag", "crtr", "type", "bsiz", "esiz", "sdat", "edat", "agrp", "sync"]]
    private static let start = Date(timeIntervalSinceReferenceDate: 0)
    static func empty(_ kind: String) -> [String: Any] {
        switch kind {
        case "genp": ["acct": "", "svce": ""]
        case "inet": ["acct": "", "sdmn": "", "srvr": "", "ptcl": 0, "atyp": "", "port": 0, "path": ""]
        case "cert": ["ctyp": 0, "issr": Data(), "slnr": Data()]
        default: ["kcls": 0, "klbl": Data(), "atag": "", "crtr": 0, "type": 0, "bsiz": 0, "esiz": 0, "sdat": start, "edat": start]
        }
    }
    static var group: String { Bundle.main.bundleIdentifier ?? ProcessInfo.processInfo.processName }
    /// Bytes and text are one where it is bytes that count.
    static func equal(_ a: Any?, _ b: Any?) -> Bool {
        guard let a, let b else { return a == nil && b == nil }
        if let a = a as? String, let b = b as? String { return a == b }
        if let a = a as? Data, let b = b as? String { return a == Data(b.utf8) }
        if let a = a as? String, let b = b as? Data { return b == Data(a.utf8) }
        return (a as AnyObject as? NSObject).map { $0.isEqual(b) } ?? false
    }
    /// What a key or a certificate says of itself
    static func facts(_ ref: AnyObject) -> [String: Any] {
        if let k = ref as? SecKey {
            var all: [String: Any] = ["crtr": 0, "sdat": start, "edat": start, "atag": ""]
            for (n, v) in SecKeyCopyAttributes(k) as! [String: Any] where names["keys"]!.contains(n) && n != "accc" { all[n] = CFGetTypeID(v as AnyObject) == CFBooleanGetTypeID() ? ((v as! Bool) ? 1 : 0) : v }
            return all
        }
        let c = ref as! SecCertificate
        var all: [String: Any] = ["ctyp": 3, "cenc": 3, "slnr": SecCertificateCopySerialNumberData(c, nil)! as Data]
        all["labl"] = SecCertificateCopySubjectSummary(c) as String?
        // The names without what says how long they are
        func inside(_ d: CFData?) -> Data? { (d as Data?).map { Data($0.dropFirst($0[1] < 128 ? 2 : 2 + Int($0[1] & 127))) } }
        (all["subj"], all["issr"]) = (inside(SecCertificateCopyNormalizedSubjectSequence(c)), inside(SecCertificateCopyNormalizedIssuerSequence(c)))
        all["pkhh"] = SecCertificateCopyKey(c).flatMap { (SecKeyCopyAttributes($0) as! [String: Any])["klbl"] }
        all["skid"] = c._identifier.map { Data($0) }
        return all
    }
}

/// A dictionary that was understood
private struct Asked {
    enum Use { case add, find, change, delete }
    var kind = "", all: [String: Any] = [:], data: Data?, ref: AnyObject?, id: Data?, control: SecAccessControl?
    /// How many, and what of them is given back
    var most = 1, isMany = false, gives: Set<String> = [], anywhere = false, trusted = false

    init(_ from: CFDictionary, _ use: Use) throws {
        for (k, v) in from {
            let name = "\(k)"
            if use == .change, name.utf8.count != 4, name != "v_Data" { throw Refused(errSecNoSuchAttr) }
            switch name {
            case "class": guard let s = v as? String else { throw Refused(errSecParam) }; if Keychain.names[s] == nil { throw Refused(errSecNoSuchClass) }; kind = s
            case "v_Data": guard let d = v as? Data else { throw Refused(errSecParam) }; data = d
            case "v_Ref":
                let o = v as AnyObject
                guard o is SecKey || o is SecCertificate || o is SecIdentity else { throw Refused(errSecParam) }
                ref = o
            case "v_PersistentRef": guard let d = v as? Data, d.count == 20, Keychain.names[String(decoding: d.prefix(4), as: UTF8.self)] != nil else { throw Refused(errSecParam) }; id = d
            case "r_Data", "r_Attributes", "r_Ref", "r_PersistentRef": guard CFGetTypeID(v as AnyObject) == CFBooleanGetTypeID() else { throw Refused(errSecParam) }; if v as! Bool { gives.insert(name) }; if use == .change { throw Refused(errSecNoSuchAttr) }
            case "m_Limit":
                if use == .delete { throw Refused(errSecParam) }
                if let s = v as? String { guard ["m_LimitOne", "m_LimitAll"].contains(s) else { throw Refused(errSecParam) }; most = s == "m_LimitOne" ? 1 : .max }
                else if let n = v as? NSNumber { guard n.doubleValue == n.doubleValue.rounded() else { throw Refused(errSecDecode) }; most = n.intValue < 0 ? .max : n.intValue } else { throw Refused(errSecParam) }
                isMany = most != 1
            case "m_TrustedOnly": trusted = v as? Bool ?? false
            case "nleg": break
            case "accc": guard let c = v as? SecAccessControl else { throw Refused(errSecParam) }; control = c
            case "sync":
                if v as? String == "syna" { anywhere = true } else { guard let n = v as? NSNumber ?? (v as? String).flatMap({ Int($0) }).map({ NSNumber(value: $0) }) else { throw Refused(errSecParam) }; all["sync"] = n.intValue }
            default:
                if name.hasPrefix("m_") || name.hasPrefix("u_") { break }
                guard name.utf8.count == 4 else { throw Refused(errSecParam) }
                if v is NSNull { throw Refused(errSecParam) }
                if name == "pdmn" { guard let s = v as? String, ["ak", "aku", "ck", "cku", "akpu", "dk", "dku"].contains(s) else { throw Refused(errSecParam) } }
                // What a key goes by is always bytes.
                all[name] = name == "klbl" ? (v as? String).map { Data($0.utf8) } ?? v : CFGetTypeID(v as AnyObject) == CFBooleanGetTypeID() ? ((v as! Bool) ? 1 : 0) : v
            }
        }
        if use == .change { return }
        if let ref { kind = ref is SecKey ? "keys" : ref is SecCertificate ? "cert" : "idnt" } else if let id, kind.isEmpty { kind = String(decoding: id.prefix(4), as: UTF8.self) }
        if kind.isEmpty { throw Refused(errSecParam) }
        try check(kind)
    }
    func check(_ kind: String) throws {
        if !all.keys.allSatisfy({ Keychain.names[kind]!.contains($0) }) { throw Refused(errSecNoSuchAttr) }
        if control != nil, all["pdmn"] != nil { throw Refused(errSecParam) }
    }
    /// Those that it means, by their places
    func found() -> [Int] {
        var wanted = all
        if let ref, !(ref is SecIdentity) { let f = Keychain.facts(ref); for n in ref is SecKey ? ["kcls", "klbl"] : ["ctyp", "issr", "slnr"] { wanted[n] = f[n] } }
        if anywhere || id != nil { wanted["sync"] = nil } else if wanted["sync"] == nil { wanted["sync"] = 0 }
        return Keychain.items.indices.filter { i in
            let one = Keychain.items[i]
            return one.kind == kind && (id == nil || id == one.persistent) && (data == nil || data == one.data) && (control == nil || control == one.control) && wanted.allSatisfy { Keychain.equal(one.all[$0], $1) } && (!trusted || isTrusted(one))
        }
    }
    private func isTrusted(_ i: Item) -> Bool {
        var t: SecTrust?
        guard let c = i.made as? SecCertificate else { return true }
        return SecTrustCreateWithCertificates(c, SecPolicyCreateBasicX509(), &t) == errSecSuccess && SecTrustEvaluateWithError(t!, nil)
    }
    /// What is given back of one. Of a new one less is said than of one that is looked for.
    func given(_ i: Item, new: Bool = false) -> AnyObject? {
        let made = gives.contains("r_Ref") ? i.made : nil
        if gives.count == 1 {
            if gives.contains("r_Data") { return i.data.map { $0 as NSData } }
            if gives.contains("r_Ref") { return made }
            if gives.contains("r_PersistentRef") { return i.persistent as NSData }
        } else if gives.isEmpty { return nil }
        var out: [String: Any] = [:]
        if !gives.isDisjoint(with: ["r_Attributes", "r_Ref"]) { out = i.all; if !new { out["accc"] = i.control; out["musr"] = Data(); out["tomb"] = 0 } else if control != nil { out["accc"] = i.control } }
        if gives.contains("r_Ref") { out["class"] = i.kind; out["UUID"] = UUID(uuid: i.id.withUnsafeBytes { $0.loadUnaligned(as: uuid_t.self) }).uuidString; out["v_Ref"] = made }
        if gives.contains("r_Data") || gives.contains("r_Ref") && made == nil && i.kind == "keys" { out["v_Data"] = i.data }
        if gives.contains("r_PersistentRef") { out["v_PersistentRef"] = i.persistent }
        return out as NSDictionary
    }
}
private func answer(_ body: () throws -> OSStatus) -> OSStatus { Keychain.lock.withLock { do { return try body() } catch { return (error as! Refused).code } } }

@discardableResult public func SecItemAdd(_ attributes: CFDictionary, _ result: UnsafeMutablePointer<CFTypeRef?>?) -> OSStatus {
    answer {
        let q = try Asked(attributes, .add)
        if let pair = q.ref as? SecIdentity {
            for r in [pair._certificate, pair._key] as [AnyObject] { var one = attributes as! [String: Any]; (one["v_Ref"], one["class"]) = (r, nil); _ = try add(Asked(one as CFDictionary, .add)) }
            return errSecSuccess
        }
        if q.kind == "idnt" { throw Refused(errSecParam) }
        // With a limit, which says nothing here, an iPhone says that it went well and keeps nothing.
        if attributes["m_Limit"] != nil { return errSecSuccess }
        let one = try add(q)
        result?.pointee = q.given(one, new: true)
        return errSecSuccess
    }
}
private func add(_ q: Asked) throws -> Item {
    let now = Date(), sealed = (q.ref as? SecKey)?._enclave, when = q.control?._when ?? q.all["pdmn"] as? String ?? (q.kind == "cert" || sealed != nil ? "dk" : "ak")
    var all = q.ref.map { Keychain.facts($0) } ?? Keychain.empty(q.kind)
    all.merge(["agrp": Keychain.group, "sync": 0]) { a, _ in a }
    all.merge(q.all) { $1 }
    all.merge(["cdat": now, "mdat": now, "pdmn": when]) { $1 }
    let bytes = (q.ref as? SecKey).flatMap { SecKeyCopyExternalRepresentation($0, nil) as Data? } ?? (q.ref as? SecCertificate).map { SecCertificateCopyData($0) as Data } ?? q.data
    let one = Item(kind: q.kind, id: _chance(16), all: all, data: bytes, ref: q.ref, control: q.control ?? (sealed == nil ? SecAccessControl(_when: when) : SecAccessControlCreateWithFlags(nil, kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly, [], nil)!))
    if Keychain.items.contains(where: { $0.same(one) }) { throw Refused(errSecDuplicateItem) }
    Keychain.items.append(one)
    return one
}
@discardableResult public func SecItemUpdate(_ query: CFDictionary, _ changes: CFDictionary) -> OSStatus {
    answer {
        let q = try Asked(query, .find), c = try Asked(changes, .change), at = q.found()
        if !q.gives.isEmpty || query["m_Limit"] != nil { throw Refused(errSecParam) }
        try c.check(q.kind)
        if at.isEmpty { throw Refused(errSecItemNotFound) }
        var new = Keychain.items
        for i in at {
            new[i].all.merge(c.all) { $1 }
            new[i].all["mdat"] = Date()
            if let d = c.data { new[i].data = d; new[i].ref = nil }
            if let p = c.control?._when ?? c.all["pdmn"] as? String { new[i].control = c.control ?? SecAccessControl(_when: p); new[i].all["pdmn"] = p }
            if new.indices.contains(where: { $0 != i && new[$0].same(new[i]) }) { throw Refused(errSecDuplicateItem) }
        }
        Keychain.items = new
        return errSecSuccess
    }
}
@discardableResult public func SecItemDelete(_ query: CFDictionary) -> OSStatus {
    answer {
        let q = try Asked(query, .delete)
        var at = Set(q.found())
        if let pair = q.ref as? SecIdentity { at = Set(Keychain.items.indices.filter { let m = Keychain.items[$0].made; return pair._certificate.isEqual(m) || pair._key.isEqual(m) }) }
        if at.isEmpty { throw Refused(errSecItemNotFound) }
        Keychain.items = Keychain.items.indices.filter { !at.contains($0) }.map { Keychain.items[$0] }
        return errSecSuccess
    }
}
@discardableResult public func SecItemCopyMatching(_ query: CFDictionary, _ result: UnsafeMutablePointer<CFTypeRef?>?) -> OSStatus {
    answer {
        let q = try Asked(query, .find)
        var all: [Item]
        if q.kind == "idnt" { return try pairs(q, result) }
        all = q.found().prefix(q.most).map { Keychain.items[$0] }
        if all.isEmpty { throw Refused(errSecItemNotFound) }
        result?.pointee = q.isMany ? all.compactMap { q.given($0) } as NSArray : q.given(all[0])
        return errSecSuccess
    }
}
/// The certificates whose secret keys are here too. What is asked for is right if either has it.
private func pairs(_ q: Asked, _ result: UnsafeMutablePointer<CFTypeRef?>?) throws -> OSStatus {
    let all = Keychain.items.filter { $0.kind == "cert" }.compactMap { c in Keychain.items.first { $0.kind == "keys" && Keychain.equal($0.all["klbl"], c.all["pkhh"]) && Keychain.equal($0.all["kcls"], "1") }.map { (c, $0) } }.filter { c, k in
        q.all.allSatisfy { n, v in Keychain.equal(c.all[n], v) || Keychain.equal(k.all[n], v) } && (q.ref.map { r in let i = r as! SecIdentity; return i._certificate.isEqual(c.made) && i._key.isEqual(k.made) } ?? true)
    }
    if all.isEmpty { throw Refused(errSecItemNotFound) }
    guard q.gives.isSubset(of: ["r_Ref"]) else { unready("SecItemCopyMatching for identities with more than kSecReturnRef") }
    let made = all.prefix(q.most).compactMap { c, k in (c.made as? SecCertificate).flatMap { c in (k.made as? SecKey).map { SecIdentity(c, $0) } } }
    if !q.gives.isEmpty { result?.pointee = q.isMany ? made as NSArray : made.first }
    return errSecSuccess
}

// MARK: New keys

/// Puts one that is to stay in the keychain, with what was said for it.
private func keep(_ key: SecKey, _ said: [String: Any], _ own: String) throws {
    var all = said.filter { $0.key.utf8.count == 4 && !["bsiz", "esiz", "type", "tkid", "perm"].contains($0.key) }
    for (k, v) in said[own] as? [String: Any] ?? (said[own] as? NSDictionary) as? [String: Any] ?? [:] { all[k] = v }
    // One of the enclave stays if nobody says that it shouldn't.
    let stays = (all["perm"] ?? said["perm"]) as? Bool ?? (key._enclave != nil && own == "private")
    all["perm"] = nil
    if key._enclave != nil { all["accc"] = nil }
    if !stays { return }
    all["v_Ref"] = key
    let s = SecItemAdd(all as CFDictionary, nil)
    if s != errSecSuccess { throw NSError(domain: NSOSStatusErrorDomain, code: Int(s), userInfo: ["NSDescription": "failed to add key to keychain: <\(key)>" as CFString, "numberOfErrorsDeep": 0]) }
}
public func SecKeyCreateRandomKey(_ parameters: CFDictionary, _ error: SecKeyError?) -> SecKey? {
    var parts: [String: Any] = [:]
    for (k, v) in parameters { parts["\(k)"] = v }
    let kind = parts["type"].map { "\($0)" }, bits = (parts["bsiz"] as? NSNumber)?.intValue ?? 0
    func refuse(_ code: Int, _ words: String, _ more: [String: Any] = [:]) -> SecKey? { error?.pointee = .passRetained(NSError(domain: NSOSStatusErrorDomain, code: code, userInfo: ["NSDescription": words as CFString, "numberOfErrorsDeep": 0].merging(more) { $1 })); return nil }
    // An iPhone says nothing of why it makes none of another kind.
    guard let kind, kind == "42" || kind == "73" else { return nil }
    let key: SecKey
    if let token = parts["tkid"] {
        guard "\(token)" == "com.apple.setoken" else { return refuse(-25300, "Failed to generate keypair", [NSUnderlyingErrorKey: NSError(domain: "CryptoTokenKit", code: -7)]) }
        guard kind == "73", bits == 256 || bits == 384 else { return refuse(-50, "Failed to generate keypair", [NSUnderlyingErrorKey: NSError(domain: "CryptoTokenKit", code: -8, userInfo: [NSDebugDescriptionErrorKey: "sepkey: type requires '<null>' value when present"])]) }
        let who = (parts["private"] as? [String: Any])?["accc"] as? SecAccessControl ?? parts["accc"] as? SecAccessControl ?? SecAccessControl(_when: "ak")
        if who._asks(key: true) { return refuse(-25293, "Failed to generate keypair", [NSUnderlyingErrorKey: _nobodyToAsk()]) }
        key = SecKey(_sealed: who, bits)
    } else {
        guard let k = kind == "42" ? SecKey(_rsa: bits) : SecKey(_curve: bits) else {
            if kind == "73" ? bits == 192 || bits == 224 : bits >= 512 { unready("SecKeyCreateRandomKey with \(bits) bits") }
            return refuse(-50, "failed to generate key")
        }
        key = k
    }
    do { try keep(SecKeyCopyPublicKey(key)!, parts, "public"); try keep(key, parts, "private") } catch let e { error?.pointee = .passRetained(e as NSError); return nil }
    return key
}
public func SecKeyGeneratePair(_ parameters: CFDictionary, _ open: UnsafeMutablePointer<SecKey?>?, _ secret: UnsafeMutablePointer<SecKey?>?) -> OSStatus {
    var e: Unmanaged<CFError>?
    guard let k = SecKeyCreateRandomKey(parameters, &e) else { return OSStatus((e?.takeRetainedValue() as? NSError)?.code ?? -50) }
    open?.pointee = SecKeyCopyPublicKey(k)
    secret?.pointee = k
    return errSecSuccess
}
