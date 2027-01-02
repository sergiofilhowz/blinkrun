import Foundation

// What is asked of TLS, and what came of it, by the C names that Apple's systems have for that

public class NWProtocolTLS: NWProtocol {
    public static let definition = NWProtocolDefinition("tls")
    public class Options: NWProtocolOptions, @unchecked Sendable { public let securityProtocolOptions = sec_protocol_options_t(); public override init() {} }
    public class Metadata: NWProtocolMetadata, @unchecked Sendable { public let securityProtocolMetadata: sec_protocol_metadata_t; init(_ m: sec_protocol_metadata_t) { securityProtocolMetadata = m } }
}
@objc public protocol OS_sec_object: NSObjectProtocol {}
public typealias sec_object_t = any OS_sec_object
public func sec_retain(_ o: UnsafeMutableRawPointer!) -> UnsafeMutableRawPointer! { _ = Unmanaged<NSObject>.fromOpaque(o).retain(); return o }
public func sec_release(_ o: UnsafeMutableRawPointer!) { Unmanaged<NSObject>.fromOpaque(o).release() }
public typealias sec_protocol_options_t = OS_sec_protocol_options
public typealias sec_protocol_metadata_t = OS_sec_protocol_metadata
public typealias sec_trust_t = OS_sec_trust
public typealias sec_certificate_t = OS_sec_certificate
public typealias sec_identity_t = OS_sec_identity
public typealias sec_protocol_verify_complete_t = (Bool) -> Void
public typealias sec_protocol_verify_t = (sec_protocol_metadata_t, sec_trust_t, @escaping sec_protocol_verify_complete_t) -> Void
public final class OS_sec_protocol_options: NSObject, OS_sec_object, @unchecked Sendable {
    var least = tls_protocol_version_t.TLSv12, most = tls_protocol_version_t.TLSv13, protocols: [String] = [], name: String?, judge: (sec_protocol_verify_t, DispatchQueue)?, choose: (sec_protocol_challenge_t, DispatchQueue)?
    /// Whether the other end has to show a certificate: who listens doesn't ask for one if nobody says so.
    var hint: [UInt8]?, picks: (sec_protocol_pre_shared_key_selection_t, DispatchQueue)?, renews: (sec_protocol_key_update_t, DispatchQueue)?
    /// What an app says of these changes nothing of what is seen from here: what each is for is at its function.
    var said: [String: Bool] = [:]
    var asks: Bool?, needs = true, identity: OS_sec_identity?, suites: [UInt16] = [], known: [(name: [UInt8], key: [UInt8])] = []
}
public typealias sec_protocol_pre_shared_key_selection_complete_t = (__DispatchData?) -> Void
public typealias sec_protocol_pre_shared_key_selection_t = (sec_protocol_metadata_t, __DispatchData?, @escaping sec_protocol_pre_shared_key_selection_complete_t) -> Void
public typealias sec_protocol_key_update_complete_t = () -> Void
public typealias sec_protocol_key_update_t = (sec_protocol_metadata_t, @escaping sec_protocol_key_update_complete_t) -> Void
public typealias sec_protocol_challenge_complete_t = (sec_identity_t?) -> Void
public typealias sec_protocol_challenge_t = (sec_protocol_metadata_t, @escaping sec_protocol_challenge_complete_t) -> Void
public final class OS_sec_protocol_metadata: NSObject, OS_sec_object, @unchecked Sendable {
    let version: tls_protocol_version_t, suite: tls_ciphersuite_t, chain: [SecCertificate]
    private let chosen: UnsafeMutablePointer<CChar>?, name: UnsafeMutablePointer<CChar>?
    /// The connection itself, for what is only made when somebody asks
    let secure: _Secure, shared: [(name: [UInt8], key: [UInt8])]
    init(_ v: tls_protocol_version_t, _ s: tls_ciphersuite_t, _ c: [SecCertificate], _ p: String, _ n: String?, _ w: _Secure, _ k: [(name: [UInt8], key: [UInt8])]) { (version, suite, chain, chosen, name, secure, shared) = (v, s, c, p.isEmpty ? nil : strdup(p), n.map { strdup($0) }, w, k) }
    deinit { free(chosen); free(name) }
    var negotiated: UnsafePointer<CChar>? { chosen.map { UnsafePointer($0) } }
    var server: UnsafePointer<CChar>? { name.map { UnsafePointer($0) } }
}
public final class OS_sec_trust: NSObject, OS_sec_object, @unchecked Sendable { let trust: SecTrust; init(_ t: SecTrust) { trust = t } }
public final class OS_sec_certificate: NSObject, OS_sec_object, @unchecked Sendable { let certificate: SecCertificate; init(_ c: SecCertificate) { certificate = c } }
public final class OS_sec_identity: NSObject, OS_sec_object, @unchecked Sendable { let identity: SecIdentity, others: [SecCertificate]; init(_ i: SecIdentity, _ o: [SecCertificate]) { (identity, others) = (i, o) } }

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
public func sec_protocol_options_get_default_min_dtls_protocol_version() -> tls_protocol_version_t { .DTLSv12 }
public func sec_protocol_options_get_default_max_dtls_protocol_version() -> tls_protocol_version_t { .DTLSv12 }
public func sec_protocol_options_set_tls_min_version(_ o: sec_protocol_options_t, _ v: SSLProtocol) { o.least = v._version }
public func sec_protocol_options_set_tls_max_version(_ o: sec_protocol_options_t, _ v: SSLProtocol) { o.most = v._version }
public func sec_protocol_options_add_tls_ciphersuite(_ o: sec_protocol_options_t, _ s: SSLCipherSuite) { sec_protocol_options_append_tls_ciphersuite(o, tls_ciphersuite_t(rawValue: s)!) }
public func sec_protocol_options_add_tls_application_protocol(_ o: sec_protocol_options_t, _ p: UnsafePointer<CChar>) { o.protocols.append(String(cString: p)) }
public func sec_protocol_options_set_tls_server_name(_ o: sec_protocol_options_t, _ n: UnsafePointer<CChar>) { o.name = String(cString: n) }
public func sec_protocol_options_set_peer_authentication_required(_ o: sec_protocol_options_t, _ b: Bool) { (o.asks, o.needs) = (b, b) }
@available(iOS, unavailable) public func sec_protocol_options_set_peer_authentication_optional(_ o: sec_protocol_options_t, _ b: Bool) { fatalError() }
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
public enum tls_ciphersuite_group_t: UInt16, Sendable { case `default`, compatibility, legacy, ats, ats_compatibility, ats_fcp_v2_1 }
public enum SSLCiphersuiteGroup: Int32, Sendable { case `default`, compatibility, legacy, ATS, atsCompatibility, atsfcp_v2_1 }
public func sec_protocol_options_append_tls_ciphersuite_group(_ o: sec_protocol_options_t, _ g: tls_ciphersuite_group_t) { o.suites += [0x1301, 0x1302, 0x1303, 0xC02C, 0xC02B, 0xCCA9, 0xC030, 0xC02F, 0xCCA8] }
public func sec_protocol_options_add_tls_ciphersuite_group(_ o: sec_protocol_options_t, _ g: SSLCiphersuiteGroup) { sec_protocol_options_append_tls_ciphersuite_group(o, tls_ciphersuite_group_t(rawValue: UInt16(g.rawValue))!) }
public func sec_protocol_options_set_pre_shared_key_selection_block(_ o: sec_protocol_options_t, _ block: @escaping sec_protocol_pre_shared_key_selection_t, _ q: DispatchQueue) { o.picks = (block, q) }
public func sec_protocol_options_set_tls_pre_shared_key_identity_hint(_ o: sec_protocol_options_t, _ hint: __DispatchData) { o.hint = Array(hint._data) }
public func sec_protocol_options_set_key_update_block(_ o: sec_protocol_options_t, _ block: @escaping sec_protocol_key_update_t, _ q: DispatchQueue) { o.renews = (block, q) }
/// The client would like to be shown what a certificate's maker says of it, and where it is written down that it was made.
public func sec_protocol_options_set_tls_ocsp_enabled(_ o: sec_protocol_options_t, _ b: Bool) { o.said["ocsp"] = b }
public func sec_protocol_options_set_tls_sct_enabled(_ o: sec_protocol_options_t, _ b: Bool) { o.said["sct"] = b }
public func sec_protocol_options_set_tls_is_fallback_attempt(_ o: sec_protocol_options_t, _ b: Bool) { o.said["fallback"] = b }
public func sec_protocol_options_set_tls_renegotiation_enabled(_ o: sec_protocol_options_t, _ b: Bool) { o.said["renegotiation"] = b }
public func sec_protocol_options_set_enable_encrypted_client_hello(_ o: sec_protocol_options_t, _ b: Bool) { o.said["ech"] = b }
public func sec_protocol_options_get_enable_encrypted_client_hello(_ o: sec_protocol_options_t) -> Bool { o.said["ech"] ?? false }
public func sec_protocol_options_set_quic_use_legacy_codepoint(_ o: sec_protocol_options_t, _ b: Bool) { o.said["codepoint"] = b }
public func sec_protocol_options_get_quic_use_legacy_codepoint(_ o: sec_protocol_options_t) -> Bool { o.said["codepoint"] ?? false }
/// Of a way to agree on a key that isn't used any more
public func sec_protocol_options_set_tls_diffie_hellman_parameters(_ o: sec_protocol_options_t, _ p: __DispatchData) {}
public func sec_protocol_options_are_equal(_ a: sec_protocol_options_t, _ b: sec_protocol_options_t) -> Bool {
    a === b || a.least == b.least && a.most == b.most && a.protocols == b.protocols && a.name == b.name && a.suites == b.suites && a.asks == b.asks && a.needs == b.needs && a.identity === b.identity && a.said == b.said && a.hint == b.hint && a.known.elementsEqual(b.known) { $0.name == $1.name && $0.key == $1.key }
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
public func sec_protocol_metadata_copy_negotiated_protocol(_ m: sec_protocol_metadata_t) -> UnsafePointer<CChar>? { m.negotiated.map { UnsafePointer(strdup($0)) } }
public func sec_protocol_metadata_copy_server_name(_ m: sec_protocol_metadata_t) -> UnsafePointer<CChar>? { m.server.map { UnsafePointer(strdup($0)) } }
private func given(_ b: some Sequence<UInt8>) -> __DispatchData { Array(b).withUnsafeBytes { DispatchData(bytes: $0) } as __DispatchData }
public func sec_protocol_metadata_access_distinguished_names(_ m: sec_protocol_metadata_t, _ h: (__DispatchData) -> Void) -> Bool { let all = m.secure.authorities; for n in all { h(given(n)) }; return !all.isEmpty }
/// A server's answer about a certificate of its own isn't asked for here, and so none comes.
public func sec_protocol_metadata_access_ocsp_response(_ m: sec_protocol_metadata_t, _ h: (__DispatchData) -> Void) -> Bool { false }
public func sec_protocol_metadata_access_supported_signature_algorithms(_ m: sec_protocol_metadata_t, _ h: (UInt16) -> Void) -> Bool { let all = m.secure.verifies; for n in all { h(n) }; return !all.isEmpty }
public func sec_protocol_metadata_access_pre_shared_keys(_ m: sec_protocol_metadata_t, _ h: (__DispatchData, __DispatchData) -> Void) -> Bool { for k in m.shared { h(given(k.key), given(k.name)) }; return !m.shared.isEmpty }
public func sec_protocol_metadata_copy_peer_public_key(_ m: sec_protocol_metadata_t) -> __DispatchData? { m.chain.first.flatMap { SecCertificateCopyKey($0) }.flatMap { SecKeyCopyExternalRepresentation($0, nil) }.map { given($0 as Data) } }
public func sec_protocol_metadata_create_secret(_ m: sec_protocol_metadata_t, _ count: Int, _ label: UnsafePointer<CChar>, _ size: Int) -> __DispatchData? { made(m, count, label, nil, size) }
public func sec_protocol_metadata_create_secret_with_context(_ m: sec_protocol_metadata_t, _ count: Int, _ label: UnsafePointer<CChar>, _ contextCount: Int, _ context: UnsafePointer<UInt8>, _ size: Int) -> __DispatchData? { made(m, count, label, Array(UnsafeBufferPointer(start: context, count: contextCount)), size) }
private func made(_ m: sec_protocol_metadata_t, _ count: Int, _ label: UnsafePointer<CChar>, _ context: [UInt8]?, _ size: Int) -> __DispatchData? { m.secure.secret(Array(UnsafeRawBufferPointer(start: label, count: count)), context, size).map { given($0) } }
public func sec_protocol_metadata_peers_are_equal(_ a: sec_protocol_metadata_t, _ b: sec_protocol_metadata_t) -> Bool { a.chain == b.chain && a.server.map { String(cString: $0) } == b.server.map { String(cString: $0) } }
public func sec_protocol_metadata_challenge_parameters_are_equal(_ a: sec_protocol_metadata_t, _ b: sec_protocol_metadata_t) -> Bool { a.secure.authorities == b.secure.authorities && a.secure.verifies == b.secure.verifies }
public func sec_protocol_metadata_get_negotiated_ciphersuite(_ m: sec_protocol_metadata_t) -> SSLCipherSuite { m.suite.rawValue }
public func sec_protocol_metadata_get_negotiated_protocol_version(_ m: sec_protocol_metadata_t) -> SSLProtocol { SSLProtocol(m.version) }
public func sec_protocol_metadata_get_early_data_accepted(_ m: sec_protocol_metadata_t) -> Bool { false }
public func sec_protocol_metadata_access_peer_certificate_chain(_ m: sec_protocol_metadata_t, _ h: (sec_certificate_t) -> Void) -> Bool { for c in m.chain { h(OS_sec_certificate(c)) }; return !m.chain.isEmpty }
