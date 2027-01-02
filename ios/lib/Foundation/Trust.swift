// Certificates (RFC 5280), and whether a server's are to be believed, as an iPhone judges it: what it looks at, in which order, and how it
// says so. The roots are the system's, and a file of them is read only when somebody asks for a root.
//
// Less than an iPhone: it asks nobody whether a certificate was called back, fetches none that a server left out, and doesn't ask the
// certificates of the system's roots for the proof that they are in the public logs.

import Native

public let errSecDecode: OSStatus = -26275, errSecInternal: OSStatus = -26276, errSecCertificateExpired: OSStatus = -67818, errSecNotTrusted: OSStatus = -67843, errSecHostNameMismatch: OSStatus = -67602
public let errSecCreateChainFailed: OSStatus = -25318, errSecInvalidExtendedKeyUsage: OSStatus = -67609, errSecCertificateValidityPeriodTooLong: OSStatus = -67901

// MARK: Certificates

public final class SecCertificate: NSObject, @unchecked Sendable {
    let der: [UInt8], serial: [UInt8], body: ArraySlice<UInt8>, issuer: ArraySlice<UInt8>, subject: ArraySlice<UInt8>, info: ArraySlice<UInt8>
    let start: Double, end: Double, algorithm: String, signature: [UInt8]
    private(set) var extensions: [(name: String, critical: Bool, value: ArraySlice<UInt8>)] = []

    init(_ bytes: [UInt8]) throws {
        der = bytes
        var all = _DER(bytes), whole = try all.sequence()
        try all.end()
        let b = try whole.take(0x30)
        body = b.all
        var kind = try whole.sequence()
        algorithm = try kind.object()
        signature = try whole.bits()
        var s = b.inside
        _ = try s.takeIf(0xA0)
        serial = Array(try s.take(2).content)
        _ = try s.take(0x30)
        issuer = try s.take(0x30).all
        var times = try s.sequence()
        start = try SecCertificate.time(times.take())
        end = try SecCertificate.time(times.take())
        subject = try s.take(0x30).all
        info = try s.take(0x30).all
        _ = try s.takeIf(0x81); _ = try s.takeIf(0xA1); _ = try s.takeIf(0x82); _ = try s.takeIf(0xA2)
        if let e = try s.takeIf(0xA3) {
            var inner = e.inside, list = try inner.sequence()
            while !list.isEmpty {
                var one = try list.sequence()
                let name = try one.object(), critical = try one.takeIf(1)?.content.first ?? 0
                extensions.append((name, critical != 0, try one.take(4).content))
            }
        }
    }
    /// Seconds since 2001. A year of two digits is one from 1950 to 2049.
    private static func time(_ v: _DER.Value) throws -> Double {
        let d = v.content.map { Int($0) - 48 }
        guard v.kind == 23 && d.count == 13 || v.kind == 24 && d.count == 15, d.last == 42, d.dropLast().allSatisfy({ (0...9).contains($0) }) else { throw _DER.Wrong.badNumber }
        let two = stride(from: 0, to: d.count - 1, by: 2).map { d[$0] * 10 + d[$0 + 1] }, short = v.kind == 23
        let year: Int = !short ? two[0] * 100 + two[1] : two[0] < 50 ? 2000 + two[0] : 1900 + two[0], n: [Int] = [year] + two[(short ? 1 : 2)...]
        // Days since the first of March of the year 0
        let y = n[1] > 2 ? n[0] : n[0] - 1, m = (n[1] + 9) % 12, days = 365 * y + y / 4 - y / 100 + y / 400 + (m * 306 + 5) / 10 + n[2] - 1
        return Double((days - 730_791) * 86400 + n[3] * 3600 + n[4] * 60 + n[5])
    }
    /// The number that its own key goes by, where it says one
    public var _identifier: [UInt8]? { value("2.5.29.14").flatMap { v in var d = _DER(v); return (try? d.take(4)).map { Array($0.content) } } }
    func value(_ name: String) -> ArraySlice<UInt8>? { extensions.first { $0.name == name }?.value }
    /// The parts of a name, from the widest to the narrowest: what each is, and its text
    static func parts(_ name: ArraySlice<UInt8>) -> [(String, String)] {
        var all = _DER(name), out: [(String, String)] = []
        guard var s = try? all.sequence() else { return [] }
        while !s.isEmpty, var set = try? s.take(0x31).inside {
            while !set.isEmpty, var one = try? set.sequence(), let kind = try? one.object(), let v = try? one.take() {
                let b = v.content
                let text = switch v.kind {
                case 20: String(b.map { Character(Unicode.Scalar($0)) })
                case 30: String(decoding: stride(from: b.startIndex, to: b.endIndex - 1, by: 2).map { UInt16(b[$0]) << 8 | UInt16(b[$0 + 1]) }, as: UTF16.self)
                default: String(decoding: b, as: UTF8.self)
                }
                out.append((kind, text))
            }
        }
        return out
    }
    /// What it is for besides its name: 1 mails, 2 hosts, 7 addresses (RFC 5280, 4.2.1.6)
    func others(_ kind: UInt8) -> [ArraySlice<UInt8>] {
        guard let v = value("2.5.29.17") else { return [] }
        var all = _DER(v), out: [ArraySlice<UInt8>] = []
        guard var s = try? all.sequence() else { return [] }
        while !s.isEmpty, let one = try? s.take() { if one.kind == 0x80 | kind { out.append(one.content) } }
        return out
    }
    var mails: [String] { others(1).map { String(decoding: $0, as: UTF8.self) } + SecCertificate.parts(subject).filter { $0.0 == "1.2.840.113549.1.9.1" }.map { $0.1 } }
    private static func said(_ p: [(String, String)], _ mails: [String]) -> String? {
        func one(_ k: String) -> String? { p.last { $0.0 == k }?.1 }
        return one("2.5.4.3") ?? mails.first ?? one("2.5.4.11") ?? one("2.5.4.10") ?? one("2.5.4.6")
    }
    var commonName: String? { SecCertificate.parts(subject).last { $0.0 == "2.5.4.3" }?.1 }
    var summary: String? { SecCertificate.said(SecCertificate.parts(subject), mails) }
    var key: SecKey? { SecKey(info: info) }
    /// For what it may be used: nil if it doesn't say
    var uses: [String]? {
        guard let v = value("2.5.29.37") else { return nil }
        var all = _DER(v), out: [String] = []
        guard var s = try? all.sequence() else { return [] }
        while !s.isEmpty, let o = try? s.object() { out.append(o) }
        return out
    }
    var isAuthority: Bool {
        guard let v = value("2.5.29.19") else { return false }
        var all = _DER(v)
        guard var s = try? all.sequence(), let b = try? s.takeIf(1) else { return false }
        return b.content.first ?? 0 != 0
    }
    /// Whether it may sign others, if it says what its key may
    var signsOthers: Bool {
        guard let v = value("2.5.29.15") else { return true }
        var all = _DER(v)
        guard let b = try? all.take(3).content, b.count > 1 else { return false }
        return b[b.startIndex + 1] & 4 != 0
    }
    /// Whether this one's key has signed the other
    func signed(_ c: SecCertificate) -> Bool {
        guard let k = key else { return false }
        let text = Array(c.body)
        switch (c.algorithm, k.own) {
        case ("1.2.840.113549.1.1.5", .rsa(let n)): return SecCertificate.fits(n, c, .sha1, text)
        case ("1.2.840.113549.1.1.11", .rsa(let n)): return SecCertificate.fits(n, c, .sha256, text)
        case ("1.2.840.113549.1.1.12", .rsa(let n)): return SecCertificate.fits(n, c, .sha384, text)
        case ("1.2.840.113549.1.1.13", .rsa(let n)): return SecCertificate.fits(n, c, .sha512, text)
        case ("1.2.840.10045.4.1", .curve(let e, let p, _)): return e.pair(c.signature[...]).map { e.isValid($0, Hashed.sha1.of(text), by: p) } ?? false
        case ("1.2.840.10045.4.3.2", .curve(let e, let p, _)): return e.pair(c.signature[...]).map { e.isValid($0, Hashed.sha256.of(text), by: p) } ?? false
        case ("1.2.840.10045.4.3.3", .curve(let e, let p, _)): return e.pair(c.signature[...]).map { e.isValid($0, Hashed.sha384.of(text), by: p) } ?? false
        case ("1.2.840.10045.4.3.4", .curve(let e, let p, _)): return e.pair(c.signature[...]).map { e.isValid($0, Hashed.sha512.of(text), by: p) } ?? false
        case ("1.3.101.112", .twisted(let p)): return _Twisted.isValid(c.signature, text, by: p)
        default: return false
        }
    }
    private static func fits(_ n: _RSANumbers, _ c: SecCertificate, _ h: Hashed, _ text: [UInt8]) -> Bool { n.isSigned(c.signature, _DER.sequence(h.name, _DER.value(4, h.of(text)))) }

    public override var description: String { "<cert(0x\(String(UInt(bitPattern: Unmanaged.passUnretained(self).toOpaque()), radix: 16))) s: \(summary ?? "(null)") i: \(SecCertificate.said(SecCertificate.parts(issuer), []) ?? "(null)")>" }
    public override func isEqual(_ other: Any?) -> Bool { (other as? SecCertificate).map { $0 === self || $0.der == der } ?? false }
    public override var hash: Int { der.hashValue }
}
public func SecCertificateGetTypeID() -> CFTypeID { 73 }
public func SecCertificateCreateWithData(_ allocator: CFAllocator?, _ data: CFData) -> SecCertificate? { try? SecCertificate(Array(data as Data)) }
public func SecCertificateCopyData(_ certificate: SecCertificate) -> CFData { Data(certificate.der) as CFData }
public func SecCertificateCopySubjectSummary(_ certificate: SecCertificate) -> CFString? { certificate.summary.map { $0 as CFString } }
@discardableResult public func SecCertificateCopyCommonName(_ certificate: SecCertificate, _ commonName: UnsafeMutablePointer<CFString?>) -> OSStatus {
    commonName.pointee = certificate.commonName.map { $0 as CFString }
    return commonName.pointee == nil ? errSecInternal : errSecSuccess
}
@discardableResult public func SecCertificateCopyEmailAddresses(_ certificate: SecCertificate, _ emailAddresses: UnsafeMutablePointer<CFArray?>) -> OSStatus { emailAddresses.pointee = certificate.mails as CFArray; return errSecSuccess }
public func SecCertificateCopySerialNumberData(_ certificate: SecCertificate, _ error: SecKeyError?) -> CFData? { Data(certificate.serial) as CFData }
/// A name with what makes no difference taken out: a printable text in capitals, and without spaces that are too many
private func normal(_ name: ArraySlice<UInt8>) -> CFData? {
    func plain(_ b: ArraySlice<UInt8>) -> [UInt8] {
        var all = _DER(b), out: [UInt8] = []
        while !all.isEmpty, let v = try? all.take() {
            if v.kind & 32 != 0 { out += _DER.value(v.kind, plain(v.content)) } else if v.kind == 19 {
                out += _DER.value(19, Array(v.content.split(separator: 32).joined(separator: [32])).map { (97...122).contains($0) ? $0 - 32 : $0 })
            } else { out += v.all }
        }
        return out
    }
    return Data(plain(name)) as CFData
}
public func SecCertificateCopyNormalizedIssuerSequence(_ certificate: SecCertificate) -> CFData? { normal(certificate.issuer) }
public func SecCertificateCopyNormalizedSubjectSequence(_ certificate: SecCertificate) -> CFData? { normal(certificate.subject) }
public func SecCertificateCopyKey(_ certificate: SecCertificate) -> SecKey? { certificate.key }
public func SecCertificateCopyPublicKey(_ certificate: SecCertificate) -> SecKey? { certificate.key }
public func SecCertificateCopyNotValidBeforeDate(_ certificate: SecCertificate) -> CFDate? { Date(timeIntervalSinceReferenceDate: certificate.start) as CFDate }
public func SecCertificateCopyNotValidAfterDate(_ certificate: SecCertificate) -> CFDate? { Date(timeIntervalSinceReferenceDate: certificate.end) as CFDate }

// MARK: What is asked of them

public let kSecPolicyAppleX509Basic = "1.2.840.113635.100.1.2" as CFString, kSecPolicyAppleSSL = "1.2.840.113635.100.1.3" as CFString, kSecPolicyAppleRevocation = "1.2.840.113635.100.1.21" as CFString
public let kSecPolicyOid = "SecPolicyOid" as CFString, kSecPolicyName = "SecPolicyName" as CFString, kSecPolicyClient = "SecPolicyClient" as CFString, kSecPolicyRevocationFlags = "SecPolicyRevocationFlags" as CFString
public let kSecRevocationOCSPMethod: CFOptionFlags = 1, kSecRevocationCRLMethod: CFOptionFlags = 2, kSecRevocationPreferCRL: CFOptionFlags = 4, kSecRevocationRequirePositiveResponse: CFOptionFlags = 8, kSecRevocationNetworkAccessDisabled: CFOptionFlags = 16, kSecRevocationUseAnyAvailableMethod: CFOptionFlags = 3
public final class SecPolicy: NSObject, @unchecked Sendable {
    let oid: CFString, name: String?, server: Bool
    init(_ o: CFString, _ n: String? = nil, server: Bool = true) { (oid, name, self.server) = (o, n, server) }
    public override var description: String { "<SecPolicy: oid: \(oid == kSecPolicyAppleSSL ? server ? "1.2.840.113635.100.1.3.1 name: sslServer" : "1.2.840.113635.100.1.3.2 name: sslClient" : oid == kSecPolicyAppleX509Basic ? "\(oid) name: basicX509" : "\(oid) name: revocation")>" }
}
public func SecPolicyGetTypeID() -> CFTypeID { 74 }
public func SecPolicyCreateBasicX509() -> SecPolicy { SecPolicy(kSecPolicyAppleX509Basic) }
public func SecPolicyCreateSSL(_ server: Bool, _ hostname: CFString?) -> SecPolicy { SecPolicy(kSecPolicyAppleSSL, hostname as String?, server: server) }
public func SecPolicyCreateRevocation(_ revocationFlags: CFOptionFlags) -> SecPolicy? { revocationFlags == 0 ? nil : SecPolicy(kSecPolicyAppleRevocation) }
public func SecPolicyCreateWithProperties(_ policyIdentifier: CFTypeRef, _ properties: CFDictionary?) -> SecPolicy? {
    guard let id = policyIdentifier as? NSString else { return nil }
    switch id {
    case kSecPolicyAppleX509Basic: return SecPolicyCreateBasicX509()
    case kSecPolicyAppleSSL: return SecPolicyCreateSSL((properties?[kSecPolicyClient] as? NSNumber)?.boolValue != true, properties?[kSecPolicyName] as? NSString)
    case kSecPolicyAppleRevocation: return SecPolicyCreateRevocation((properties?[kSecPolicyRevocationFlags] as? NSNumber)?.uintValue ?? 0)
    default: unready("SecPolicyCreateWithProperties with \(id)")
    }
}
public func SecPolicyCopyProperties(_ policyRef: SecPolicy) -> CFDictionary? {
    var all: [String: Any] = ["SecPolicyOid": policyRef.oid]
    if let n = policyRef.name { all["SecPolicyName"] = n as NSString }
    if !policyRef.server { all["SecPolicyClient"] = NSNumber(value: true) }
    return all as CFDictionary
}

// MARK: Trust

@_foreign public enum SecTrustResultType: UInt32, Sendable { case invalid = 0, proceed = 1, deny = 3, unspecified = 4, recoverableTrustFailure = 5, fatalTrustFailure = 6, otherError = 7 }
public let kSecTrustEvaluationDate = "TrustEvaluationDate" as CFString, kSecTrustExtendedValidation = "TrustExtendedValidation" as CFString, kSecTrustOrganizationName = "Organization" as CFString, kSecTrustResultValue = "TrustResultValue" as CFString
public let kSecTrustRevocationChecked = "TrustRevocationChecked" as CFString, kSecTrustRevocationValidUntilDate = "TrustExpirationDate" as CFString

/// What can be wrong, in the order in which it is told
private enum Problem: String {
    case host = "SSLHostname", critical = "CriticalExtensions", authority = "BasicConstraintsCA", usage = "KeyUsage", time = "TemporalValidity", tooLong = "OtherTrustValidityPeriod", longForRoot = "SystemTrustValidityPeriod"
    case size = "KeySize", hash = "SignatureHashAlgorithms", noIssuer = "MissingIntermediate", otherUse = "ExtendedKeyUsage", notServer = "ServerAuthEKU", root = "AnchorTrusted"
    var words: String {
        switch self {
        case .host: "SSL hostname does not match name(s) in certificate"
        case .critical: "Found unknown critical extensions"
        case .authority: "Non-CA certificate used as a CA"
        case .usage: "Key usage does not match certificate usage"
        case .time: "Certificate is not temporally valid"
        case .tooLong, .longForRoot: "Certificate exceeds maximum temporal validity period"
        case .size: "Key size is not permitted for this use"
        case .hash: "Signature hash algorithm is not permitted for this use"
        case .noIssuer: "Unable to build chain to root (possible missing intermediate)"
        case .otherUse, .notServer: "Extended key usage does not match certificate usage"
        case .root: "Root is not trusted"
        }
    }
    /// The code, how much it weighs against the others, and what it makes of a certificate
    var verdict: (code: Int, weight: Int, words: String) {
        switch self {
        case .critical: (-67603, 9, "is not standards compliant")
        case .authority, .usage: (-67605, 8, "is not standards compliant")
        case .size: (-67735, 7, "is using a broken key size")
        case .hash: (-67815, 6, "is using a broken signature algorithm")
        case .tooLong, .longForRoot: (-67901, 5, "is not standards compliant")
        case .noIssuer: (-25318, 4, "is not trusted")
        case .root: (-67843, 4, "is not trusted")
        case .otherUse, .notServer: (-67609, 3, "is not permitted for this usage")
        case .host: (-67602, 2, "name does not match input")
        case .time: (-67818, 1, "is expired")
        }
    }
}

/// The system's roots. Of its file only what somebody asked for is kept.
private enum Roots {
    nonisolated(unsafe) private static var known: [[UInt8]: [SecCertificate]] = [:]
    private static let files = ["/etc/ssl/certs/ca-certificates.crt", "/etc/pki/tls/certs/ca-bundle.crt", "/etc/ssl/ca-bundle.pem", "/etc/pki/tls/cacert.pem", "/etc/pki/ca-trust/extracted/pem/tls-ca-bundle.pem", "/etc/ssl/cert.pem"]
    static func named(_ name: ArraySlice<UInt8>) -> [SecCertificate] {
        let name = Array(name)
        if let k = known[name] { return k }
        var found: [SecCertificate] = []
        if let text = files.lazy.compactMap({ FileManager.default.contents(atPath: $0) }).first {
            try? _DER.blocks(Array(text)) { _, b in if subject(b) == name[...], let c = try? SecCertificate(b) { found.append(c) }; return true }
        }
        known[name] = found
        return found
    }
    /// Without reading the rest of it
    private static func subject(_ b: [UInt8]) -> ArraySlice<UInt8>? {
        var all = _DER(b)
        guard var whole = try? all.sequence(), var s = try? whole.sequence() else { return nil }
        _ = try? s.takeIf(0xA0)
        for _ in 0..<4 { _ = try? s.take() }
        return try? s.take().all
    }
}

public final class SecTrust: NSObject, @unchecked Sendable {
    let given: [SecCertificate]
    fileprivate var policies: [SecPolicy], anchors: [SecCertificate]?, only: Bool?, at: Double?, fetches: Bool?, excused: Set<String>?
    private var answer: (chain: [SecCertificate], problems: [[Problem]], ownRoot: Bool)?
    init(_ c: [SecCertificate], _ p: [SecPolicy]) { (given, policies) = (c, p) }
    public override var description: String { "<SecTrustRef: 0x\(String(UInt(bitPattern: Unmanaged.passUnretained(self).toOpaque()), radix: 16))>" }
    fileprivate func forget() { answer = nil }
    fileprivate var time: Double { at ?? CFAbsoluteTimeGetCurrent() }

    /// Goes from the first one to who has signed it, and on, until there is one that is trusted: 2 with such a chain, 1 if its end has signed
    /// itself, 0 if who has signed the last isn't there.
    private func chain() -> ([SecCertificate], Int, Bool) {
        let own = anchors ?? [], system = anchors == nil || only == false
        var best: [SecCertificate] = [given[0]], rank = -1, fromSystem = false
        func grow(_ path: [SecCertificate]) -> Bool {
            let last = path.last!, mine = own.contains(last), root = !mine && system && Roots.named(last.subject).contains(last)
            func keep(_ r: Int) { if r > rank || r == rank && path.count > best.count { (best, rank, fromSystem) = (path, r, root) } }
            if mine || root {
                // One whose time is over is taken only if there is no other way.
                let good = path.allSatisfy { $0.start <= time && time <= $0.end }
                keep(good ? 3 : 2)
                return good
            }
            if last.issuer == last.subject && last.signed(last) { keep(1); return false }
            keep(0)
            if path.count > 8 { return false }
            var seen: [SecCertificate] = []
            for c in own + given.dropFirst() + (system ? Roots.named(last.issuer) : []) where c.subject == last.issuer && !path.contains(c) && !seen.contains(c) && c.signed(last) {
                seen.append(c)
                if grow(path + [c]) { return true }
            }
            return false
        }
        _ = grow([given[0]])
        return (best, min(rank, 2), fromSystem)
    }
    private static let understood: Set<String> = ["2.5.29.15", "2.5.29.17", "2.5.29.19", "2.5.29.32", "2.5.29.37", "2.5.29.14", "2.5.29.35", "2.5.29.31", "2.5.29.30", "2.5.29.36", "2.5.29.54", "1.3.6.1.5.5.7.1.1", "1.3.6.1.5.5.7.1.24"]
    private func judged() -> (chain: [SecCertificate], problems: [[Problem]], ownRoot: Bool) {
        if let answer { return answer }
        let (chain, rank, system) = chain(), ssl = policies.filter { $0.oid == kSecPolicyAppleSSL }, leaf = chain[0], now = time
        var all = [[Problem]](repeating: [], count: chain.count)
        if ssl.contains(where: { $0.server && $0.name != nil && !SecTrust.matches(leaf, $0.name!) }) { all[0].append(.host) }
        for (i, c) in chain.enumerated() {
            if c.extensions.contains(where: { $0.critical && !SecTrust.understood.contains($0.name) }) { all[i].append(.critical) }
            if i > 0 {
                if !c.isAuthority { all[i].append(.authority) }
                if !c.signsOthers { all[i].append(.usage) }
            }
            if now < c.start || now > c.end { all[i].append(.time) }
            guard !ssl.isEmpty else { continue }
            if i == 0 {
                // 825 days, since the first of July of 2019; and under the system's roots since March of 2018, and 398 since September of 2020
                let long = leaf.end - leaf.start
                if !system { if leaf.start >= 583_628_400, long > 71_283_600 { all[0].append(.tooLong) } }
                else if leaf.start >= 620_611_200 && long > 34_387_200 || leaf.start >= 541_555_200 && long > 71_283_600 { all[0].append(.longForRoot) }
            }
            if i > 0 && i == chain.count - 1 && rank > 0 { continue }
            switch c.key?.own { case .rsa(let n): if n.bits < 2048 { all[i].append(.size) }; case .curve: break; default: all[i].append(.size) }
            if ["1.2.840.113549.1.1.5", "1.2.840.10045.4.1", "1.2.840.113549.1.1.4", "1.2.840.113549.1.1.2"].contains(c.algorithm) { all[i].append(.hash) }
        }
        if rank == 0 { all[chain.count - 1].append(.noIssuer) }
        if let p = ssl.first {
            let wanted = p.server ? "1.3.6.1.5.5.7.3.1" : "1.3.6.1.5.5.7.3.2", uses = leaf.uses
            if let uses, !uses.contains(wanted), !uses.contains("2.5.29.37.0") { all[0].append(.otherUse) }
            if p.server, !(uses ?? []).contains(wanted) { all[0].append(.notServer) }
        }
        if rank == 1 { all[chain.count - 1].append(.root) }
        answer = (chain, all, system)
        return answer!
    }
    /// A star stands for one whole label, the first.
    private static func matches(_ c: SecCertificate, _ host: String) -> Bool {
        var h = host.lowercased()
        if let a = _Address(h.hasPrefix("[") && h.hasSuffix("]") ? String(h.dropFirst().dropLast()) : h)?.host { return c.others(7).contains { Array($0) == a } }
        if h.hasSuffix(".") { h.removeLast() }
        return !h.isEmpty && c.others(2).contains {
            var n = String(decoding: $0, as: UTF8.self).lowercased()
            if n.hasSuffix(".") { n.removeLast() }
            if n == h { return true }
            guard n.hasPrefix("*."), n.dropFirst(2).contains("."), let dot = h.firstIndex(of: ".") else { return false }
            return n.dropFirst(1) == h[dot...]
        }
    }
    private func mark(_ i: Int, _ p: Problem) -> String { "\(i) \(p.rawValue)" }
    private var left: (chain: [SecCertificate], problems: [[Problem]]) {
        let a = judged()
        guard let excused else { return (a.chain, a.problems) }
        return (a.chain, a.problems.enumerated().map { i, ps in ps.filter { !excused.contains(mark(i, $0)) } })
    }
    var result: SecTrustResultType { left.problems.contains { !$0.isEmpty } ? .recoverableTrustFailure : excused != nil ? .proceed : .unspecified }
    var chained: [SecCertificate] { judged().chain }
    /// The error, if it isn't to be believed: that of the worst, and under it all there is
    var refusal: NSError? {
        let (chain, problems) = left
        guard let (i, worst) = problems.enumerated().flatMap({ i, ps in ps.map { (i, $0) } }).max(by: { $0.1.verdict.weight < $1.1.verdict.weight || $0.1.verdict.weight == $1.1.verdict.weight && $0.0 > $1.0 }) else { return nil }
        let all = problems.enumerated().filter { !$1.isEmpty }.map { i, ps in "Certificate \(i) “\(chain[i].summary ?? "")” has errors: \(ps.map { $0.words }.joined(separator: ", "));" }.joined(), (code, _, words) = worst.verdict
        let under = NSError(domain: NSOSStatusErrorDomain, code: code, userInfo: [NSLocalizedDescriptionKey: all])
        return NSError(domain: NSOSStatusErrorDomain, code: code, userInfo: [NSLocalizedDescriptionKey: "“\(chain[i].summary ?? "")” certificate \(words)", NSUnderlyingErrorKey: under])
    }
    /// The same with all that is wrong now excused, as something to keep
    fileprivate var excuses: Data { Data(("excused " + Data(_digest(3, given[0].der)).base64EncodedString() + "\n" + judged().problems.enumerated().flatMap { i, ps in ps.map { mark(i, $0) } }.joined(separator: "\n")).utf8) }
    /// What was kept is of one certificate. For another it says nothing; what nobody can read takes back what there was.
    fileprivate func excuse(_ d: Data?) -> Bool {
        excused = nil
        guard let d else { return false }
        let lines = String(decoding: d, as: UTF8.self).split(separator: "\n").map { String($0) }
        guard let first = lines.first, first.hasPrefix("excused ") else { return true }
        guard first == "excused " + Data(_digest(3, given[0].der)).base64EncodedString() else { return false }
        excused = Set(lines.dropFirst())
        return true
    }
    fileprivate var facts: [String: Any] {
        let (chain, problems) = left
        var all: [String: Any] = ["TrustEvaluationDate": Date(timeIntervalSinceReferenceDate: time), "TrustResultValue": NSNumber(value: result.rawValue), "TrustEvaluationID": UUID().uuidString]
        all["TrustResultDetails"] = problems.map { ps in Dictionary(uniqueKeysWithValues: ps.map { ($0.rawValue, NSNumber(value: false)) }) as NSDictionary } as NSArray
        if chain.count > 1 { all["RevocationInfo"] = chain.map { _ in ["ocsp": NSDictionary()] as NSDictionary } as NSArray }
        return all
    }
}

public func SecTrustGetTypeID() -> CFTypeID { 72 }
@discardableResult public func SecTrustCreateWithCertificates(_ certificates: CFTypeRef, _ policies: CFTypeRef?, _ trust: UnsafeMutablePointer<SecTrust?>) -> OSStatus {
    let c = (certificates as? SecCertificate).map { [$0] } ?? (certificates as? NSArray)?.compactMap { $0 as? SecCertificate } ?? []
    guard !c.isEmpty else { return errSecParam }
    trust.pointee = SecTrust(c, asked(policies))
    return errSecSuccess
}
private func asked(_ p: CFTypeRef?) -> [SecPolicy] { (p as? SecPolicy).map { [$0] } ?? (p as? NSArray)?.compactMap { $0 as? SecPolicy } ?? [SecPolicyCreateBasicX509()] }
@discardableResult public func SecTrustSetPolicies(_ trust: SecTrust, _ policies: CFTypeRef) -> OSStatus { trust.policies = asked(policies); trust.forget(); return errSecSuccess }
@discardableResult public func SecTrustCopyPolicies(_ trust: SecTrust, _ policies: UnsafeMutablePointer<CFArray?>) -> OSStatus { policies.pointee = trust.policies as CFArray; return errSecSuccess }
@discardableResult public func SecTrustSetAnchorCertificates(_ trust: SecTrust, _ anchorCertificates: CFArray?) -> OSStatus { trust.anchors = anchorCertificates?.compactMap { $0 as? SecCertificate }; trust.only = nil; trust.forget(); return errSecSuccess }
@discardableResult public func SecTrustSetAnchorCertificatesOnly(_ trust: SecTrust, _ anchorCertificatesOnly: Bool) -> OSStatus { trust.only = anchorCertificatesOnly; trust.forget(); return errSecSuccess }
@discardableResult public func SecTrustCopyCustomAnchorCertificates(_ trust: SecTrust, _ anchors: UnsafeMutablePointer<CFArray?>) -> OSStatus { anchors.pointee = trust.anchors.map { $0 as CFArray }; return errSecSuccess }
@discardableResult public func SecTrustSetVerifyDate(_ trust: SecTrust, _ verifyDate: CFDate) -> OSStatus { trust.at = (verifyDate as Date).timeIntervalSinceReferenceDate; trust.forget(); return errSecSuccess }
public func SecTrustGetVerifyTime(_ trust: SecTrust) -> CFAbsoluteTime { trust.time }
/// What a server showed beside its certificate of its still being good (RFC 6960). Where it is, there is nothing to say; that somebody took one back isn't judged here.
@discardableResult public func SecTrustSetOCSPResponse(_ trust: SecTrust, _ responseData: CFTypeRef?) -> OSStatus {
    guard let responseData else { return errSecSuccess }
    guard let all = (responseData as? Data).map({ [$0] }) ?? (responseData as? NSArray)?.compactMap({ $0 as? Data }) else { return errSecParam }
    for d in all where SecTrust.isTakenBack(d.array) { unready("SecTrustSetOCSPResponse of a certificate that was revoked") }
    return errSecSuccess
}
/// That a certificate stands in public logs isn't asked for here: these have nothing to add.
@discardableResult public func SecTrustSetSignedCertificateTimestamps(_ trust: SecTrust, _ sctArray: CFArray?) -> OSStatus { errSecSuccess }
extension SecTrust {
    fileprivate static func isTakenBack(_ b: [UInt8]) -> Bool {
        var d = _DER(b)
        guard var whole = try? d.sequence(), (try? whole.take(0x0A)) != nil, var inner = try? whole.take(0xA0).inside, var typed = try? inner.sequence(), (try? typed.object()) != nil,
              var basic = try? typed.take(4).inside, var signed = try? basic.sequence(), var told = try? signed.sequence() else { return false }
        _ = try? told.takeIf(0xA0)
        guard (try? told.take()) != nil, (try? told.take()) != nil, var all = try? told.sequence() else { return false }
        while !all.isEmpty { guard var one = try? all.sequence(), (try? one.take()) != nil else { return false }; if one.next == 0xA1 { return true } }
        return false
    }
}
@discardableResult public func SecTrustSetNetworkFetchAllowed(_ trust: SecTrust, _ allowFetch: Bool) -> OSStatus { trust.fetches = allowFetch; return errSecSuccess }
@discardableResult public func SecTrustGetNetworkFetchAllowed(_ trust: SecTrust, _ allowFetch: UnsafeMutablePointer<DarwinBoolean>) -> OSStatus { allowFetch.pointee = DarwinBoolean(trust.fetches ?? trust.policies.contains { $0.oid != kSecPolicyAppleX509Basic }); return errSecSuccess }
public func SecTrustEvaluateWithError(_ trust: SecTrust, _ error: UnsafeMutablePointer<CFError?>?) -> Bool {
    let no = trust.refusal
    if let no { error?.pointee = no }
    return no == nil
}
@discardableResult public func SecTrustEvaluate(_ trust: SecTrust, _ result: UnsafeMutablePointer<SecTrustResultType>) -> OSStatus { result.pointee = trust.result; return errSecSuccess }
@discardableResult public func SecTrustGetTrustResult(_ trust: SecTrust, _ result: UnsafeMutablePointer<SecTrustResultType>) -> OSStatus { result.pointee = trust.result; return errSecSuccess }
@discardableResult public func SecTrustEvaluateAsyncWithError(_ trust: SecTrust, _ queue: DispatchQueue, _ result: @escaping @Sendable (SecTrust, Bool, CFError?) -> Void) -> OSStatus { queue.async { let no = trust.refusal; result(trust, no == nil, no) }; return errSecSuccess }
@discardableResult public func SecTrustEvaluateAsync(_ trust: SecTrust, _ queue: DispatchQueue?, _ result: @escaping @Sendable (SecTrust, SecTrustResultType) -> Void) -> OSStatus { (queue ?? .global()).async { result(trust, trust.result) }; return errSecSuccess }
public func SecTrustCopyKey(_ trust: SecTrust) -> SecKey? { trust.given[0].key }
public func SecTrustCopyPublicKey(_ trust: SecTrust) -> SecKey? { trust.given[0].key }
public func SecTrustGetCertificateCount(_ trust: SecTrust) -> CFIndex { trust.chained.count }
public func SecTrustGetCertificateAtIndex(_ trust: SecTrust, _ ix: CFIndex) -> SecCertificate? { let c = trust.chained; return c.indices.contains(ix) ? c[ix] : nil }
public func SecTrustCopyCertificateChain(_ trust: SecTrust) -> CFArray? { trust.chained as CFArray }
public func SecTrustCopyExceptions(_ trust: SecTrust) -> CFData? { trust.excuses as CFData }
@discardableResult public func SecTrustSetExceptions(_ trust: SecTrust, _ exceptions: CFData?) -> Bool { trust.excuse(exceptions as Data?) }
public func SecTrustCopyResult(_ trust: SecTrust) -> CFDictionary? { trust.facts as CFDictionary }
public typealias SecTrustCallback = (SecTrust, SecTrustResultType) -> Void
public typealias SecTrustWithErrorCallback = (SecTrust, Bool, CFError?) -> Void
public typealias SecRandomRef = OpaquePointer
