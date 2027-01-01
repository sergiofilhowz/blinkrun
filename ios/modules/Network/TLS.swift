import Foundation

// What is asked of TLS, and what came of it, by the C names that Apple's systems have for that

public class NWProtocolTLS: NWProtocol {
    public static let definition = NWProtocolDefinition("tls")
    public class Options: NWProtocolOptions, @unchecked Sendable { public let securityProtocolOptions = sec_protocol_options_t(); public override init() {} }
    public class Metadata: NWProtocolMetadata, @unchecked Sendable { public let securityProtocolMetadata: sec_protocol_metadata_t; init(_ m: sec_protocol_metadata_t) { securityProtocolMetadata = m } }
}
public typealias sec_protocol_options_t = OS_sec_protocol_options
public typealias sec_protocol_metadata_t = OS_sec_protocol_metadata
public typealias sec_trust_t = OS_sec_trust
public typealias sec_certificate_t = OS_sec_certificate
public typealias sec_identity_t = OS_sec_identity
public typealias sec_protocol_verify_complete_t = (Bool) -> Void
public typealias sec_protocol_verify_t = (sec_protocol_metadata_t, sec_trust_t, @escaping sec_protocol_verify_complete_t) -> Void
public final class OS_sec_protocol_options: NSObject, @unchecked Sendable {
    var least = tls_protocol_version_t.TLSv12, most = tls_protocol_version_t.TLSv13, protocols: [String] = [], name: String?, judge: (sec_protocol_verify_t, DispatchQueue)?, choose: (sec_protocol_challenge_t, DispatchQueue)?
    /// Whether the other end has to show a certificate: who listens doesn't ask for one if nobody says so.
    var asks: Bool?, needs = true, identity: OS_sec_identity?, suites: [UInt16] = [], known: [(name: [UInt8], key: [UInt8])] = []
}
public typealias sec_protocol_challenge_complete_t = (sec_identity_t?) -> Void
public typealias sec_protocol_challenge_t = (sec_protocol_metadata_t, @escaping sec_protocol_challenge_complete_t) -> Void
public final class OS_sec_protocol_metadata: NSObject, @unchecked Sendable {
    let version: tls_protocol_version_t, suite: tls_ciphersuite_t, chain: [SecCertificate]
    private let chosen: UnsafeMutablePointer<CChar>?, name: UnsafeMutablePointer<CChar>?
    init(_ v: tls_protocol_version_t, _ s: tls_ciphersuite_t, _ c: [SecCertificate], _ p: String, _ n: String?) { (version, suite, chain, chosen, name) = (v, s, c, p.isEmpty ? nil : strdup(p), n.map { strdup($0) }) }
    deinit { free(chosen); free(name) }
    var negotiated: UnsafePointer<CChar>? { chosen.map { UnsafePointer($0) } }
    var server: UnsafePointer<CChar>? { name.map { UnsafePointer($0) } }
}
public final class OS_sec_trust: NSObject, @unchecked Sendable { let trust: SecTrust; init(_ t: SecTrust) { trust = t } }
public final class OS_sec_certificate: NSObject, @unchecked Sendable { let certificate: SecCertificate; init(_ c: SecCertificate) { certificate = c } }
public final class OS_sec_identity: NSObject, @unchecked Sendable { let identity: SecIdentity, others: [SecCertificate]; init(_ i: SecIdentity, _ o: [SecCertificate]) { (identity, others) = (i, o) } }

public func sec_trust_create(_ t: SecTrust) -> sec_trust_t? { OS_sec_trust(t) }
public func sec_trust_copy_ref(_ t: sec_trust_t) -> Unmanaged<SecTrust> { .passRetained(t.trust) }
public func sec_certificate_create(_ c: SecCertificate) -> sec_certificate_t? { OS_sec_certificate(c) }
public func sec_certificate_copy_ref(_ c: sec_certificate_t) -> Unmanaged<SecCertificate> { .passRetained(c.certificate) }
public func sec_identity_create(_ i: SecIdentity) -> sec_identity_t? { OS_sec_identity(i, []) }
public func sec_identity_create_with_certificates(_ i: SecIdentity, _ all: CFArray) -> sec_identity_t? { OS_sec_identity(i, all as? [SecCertificate] ?? []) }
public func sec_identity_copy_ref(_ i: sec_identity_t) -> Unmanaged<SecIdentity>? { .passRetained(i.identity) }
public func sec_identity_copy_certificates_ref(_ i: sec_identity_t) -> Unmanaged<CFArray>? { .passRetained(i.others as CFArray) }
public func sec_identity_access_certificates(_ i: sec_identity_t, _ h: (sec_certificate_t) -> Void) -> Bool { for c in i.others { h(OS_sec_certificate(c)) }; return !i.others.isEmpty }

public func sec_protocol_options_set_min_tls_protocol_version(_ o: sec_protocol_options_t, _ v: tls_protocol_version_t) { o.least = v }
public func sec_protocol_options_set_max_tls_protocol_version(_ o: sec_protocol_options_t, _ v: tls_protocol_version_t) { o.most = v }
public func sec_protocol_options_get_default_min_tls_protocol_version() -> tls_protocol_version_t { .TLSv12 }
public func sec_protocol_options_get_default_max_tls_protocol_version() -> tls_protocol_version_t { .TLSv13 }
public func sec_protocol_options_add_tls_application_protocol(_ o: sec_protocol_options_t, _ p: UnsafePointer<CChar>) { o.protocols.append(String(cString: p)) }
public func sec_protocol_options_set_tls_server_name(_ o: sec_protocol_options_t, _ n: UnsafePointer<CChar>) { o.name = String(cString: n) }
public func sec_protocol_options_set_peer_authentication_required(_ o: sec_protocol_options_t, _ b: Bool) { (o.asks, o.needs) = (b, b) }
public func sec_protocol_options_set_peer_authentication_optional(_ o: sec_protocol_options_t, _ b: Bool) { if b { (o.asks, o.needs) = (true, false) } else { o.needs = true } }
public func sec_protocol_options_set_verify_block(_ o: sec_protocol_options_t, _ block: @escaping sec_protocol_verify_t, _ q: DispatchQueue) { o.judge = (block, q) }
/// Nothing of an earlier connection is used again here: each one is as the first.
public func sec_protocol_options_set_tls_resumption_enabled(_ o: sec_protocol_options_t, _ b: Bool) {}
public func sec_protocol_options_set_tls_tickets_enabled(_ o: sec_protocol_options_t, _ b: Bool) {}
public func sec_protocol_options_set_tls_false_start_enabled(_ o: sec_protocol_options_t, _ b: Bool) {}
public func sec_protocol_options_set_local_identity(_ o: sec_protocol_options_t, _ i: sec_identity_t) { o.identity = i }
public func sec_protocol_options_set_challenge_block(_ o: sec_protocol_options_t, _ block: @escaping sec_protocol_challenge_t, _ q: DispatchQueue) { o.choose = (block, q) }
/// Of those that were ever in use the ones without a proof of each message, or without a key that is forgotten, aren't here.
public func sec_protocol_options_append_tls_ciphersuite(_ o: sec_protocol_options_t, _ s: tls_ciphersuite_t) {
    guard [0x1301, 0x1302, 0x1303, 0xC02B, 0xC02C, 0xC02F, 0xC030, 0xCCA8, 0xCCA9, 0x00A8, 0x00A9].contains(s.rawValue) else { unready("the TLS cipher suite 0x\(String(s.rawValue, radix: 16))") }
    o.suites.append(s.rawValue)
}
public func sec_protocol_options_add_pre_shared_key(_ o: sec_protocol_options_t, _ key: __DispatchData, _ name: __DispatchData) { o.known.append((Array(name._data), Array(key._data))) }
public typealias SSLCipherSuite = UInt16
public let TLS_PSK_WITH_AES_128_GCM_SHA256: SSLCipherSuite = 0x00A8, TLS_PSK_WITH_AES_256_GCM_SHA384: SSLCipherSuite = 0x00A9
public let TLS_AES_128_GCM_SHA256: SSLCipherSuite = 0x1301, TLS_AES_256_GCM_SHA384: SSLCipherSuite = 0x1302, TLS_CHACHA20_POLY1305_SHA256: SSLCipherSuite = 0x1303
public let TLS_ECDHE_ECDSA_WITH_AES_128_GCM_SHA256: SSLCipherSuite = 0xC02B, TLS_ECDHE_ECDSA_WITH_AES_256_GCM_SHA384: SSLCipherSuite = 0xC02C, TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256: SSLCipherSuite = 0xC02F
public let TLS_ECDHE_RSA_WITH_AES_256_GCM_SHA384: SSLCipherSuite = 0xC030, TLS_ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256: SSLCipherSuite = 0xCCA8, TLS_ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256: SSLCipherSuite = 0xCCA9

public func sec_protocol_metadata_get_negotiated_tls_protocol_version(_ m: sec_protocol_metadata_t) -> tls_protocol_version_t { m.version }
public func sec_protocol_metadata_get_negotiated_tls_ciphersuite(_ m: sec_protocol_metadata_t) -> tls_ciphersuite_t { m.suite }
public func sec_protocol_metadata_get_negotiated_protocol(_ m: sec_protocol_metadata_t) -> UnsafePointer<CChar>? { m.negotiated }
public func sec_protocol_metadata_get_server_name(_ m: sec_protocol_metadata_t) -> UnsafePointer<CChar>? { m.server }
public func sec_protocol_metadata_get_early_data_accepted(_ m: sec_protocol_metadata_t) -> Bool { false }
public func sec_protocol_metadata_access_peer_certificate_chain(_ m: sec_protocol_metadata_t, _ h: (sec_certificate_t) -> Void) -> Bool { for c in m.chain { h(OS_sec_certificate(c)) }; return !m.chain.isEmpty }
