// What Network's parameters, services, endpoints and groups are before anything is started, and the same as C has it: as Apple's answers
import Foundation
import Network
nonisolated(unsafe) var only = ""
func tell(_ s: String) { Swift.print(s) }
func part(_ n: String, _ body: () async throws -> Void) async { if ["stacks", "services", "copying", "context", "c-parameters", "c-endpoints", "c-options", "c-txt"].contains(n) { do { try await body() } catch { tell("thrown \(error)") } } }
func text(_ p: UnsafePointer<CChar>?) -> String { p.map { String(cString: $0) } ?? "nil" }
func all(_ o: NWProtocolQUIC.Options) -> String { "\(o.alpn) idle \(o.idleTimeout) data \(o.initialMaxData) local \(o.initialMaxStreamDataBidirectionalLocal) remote \(o.initialMaxStreamDataBidirectionalRemote) uni \(o.initialMaxStreamDataUnidirectional) streams \(o.initialMaxStreamsBidirectional) \(o.initialMaxStreamsUnidirectional) datagram \(o.maxDatagramFrameSize) udp \(o.maxUDPPayloadSize) \(o.direction) \(o.isDatagram)" }
func see(_ p: NWParameters) -> String { "\(p) | transport \(p.defaultProtocolStack.transportProtocol.map { "\(type(of: $0))" } ?? "nil") application \(p.defaultProtocolStack.applicationProtocols.map { "\(type(of: $0))" })" }
func cut(_ s: String) -> String { s.replacingOccurrences(of: #"0x[0-9a-f]+"#, with: "0x-", options: .regularExpression) }

func asks() async throws {
    await part("quic") {
        let o = NWProtocolQUIC.Options(); tell(all(o)); let n = NWProtocolQUIC.Options(alpn: ["a", "b"]); tell(all(n)); n.alpn = ["c"]; n.alpn.append("d"); tell("\(n.alpn)"); n.alpn = []; tell("\(n.alpn)")
        sec_protocol_options_add_tls_application_protocol(n.securityProtocolOptions, "z"); tell("\(n.alpn)")
        n.idleTimeout = -1; tell("\(n.idleTimeout)"); n.idleTimeout = 5; n.initialMaxData = 7; n.initialMaxStreamsBidirectional = 3; n.direction = .unidirectional; n.isDatagram = true; n.maxDatagramFrameSize = 70000; tell(all(n)); n.maxUDPPayloadSize = 100; tell("\(n.maxUDPPayloadSize)"); n.maxUDPPayloadSize = 70000; tell("\(n.maxUDPPayloadSize)")
        tell("\(NWProtocolQUIC.definition) \(NWProtocolQUIC.definition.name) \(NWProtocolQUIC.definition == NWProtocolQUIC.definition) \(NWProtocolQUIC.definition == NWProtocolTLS.definition)"); let e: NWProtocolQUIC.ApplicationError = 5; tell("\(e) \(e.code) \(e.reason ?? "nil") \(NWProtocolQUIC.ApplicationError(code: 1, reason: "r"))")
        tell("\(NWProtocolQUIC.Metadata.KeepAliveBehavior.on) \(NWProtocolQUIC.Metadata.KeepAliveBehavior.seconds(3)) \(NW_QUIC_CONNECTION_DEFAULT_KEEPALIVE)")
    }
    await part("parameters") {
        for p in [NWParameters.quic(alpn: ["a"]), .quicDatagram(alpn: ["a"]), NWParameters(quic: .init()), .applicationService, .dtls, NWParameters(dtls: .init(), udp: .init())] { tell(see(p)); tell(see(p.copy())) }
        let d = NWParameters.quicDatagram(alpn: ["a"]).defaultProtocolStack; if let o = (d.transportProtocol ?? d.applicationProtocols.first) as? NWProtocolQUIC.Options { tell(all(o)) }
        let c = NWConnection(host: "127.0.0.1", port: 9, using: .quic(alpn: ["a"])); tell("\(c.state) \(c.metadata(definition: NWProtocolQUIC.definition) == nil) \(c.maximumDatagramSize)")
    }
    if #available(iOS 27, *) { await part("stacks") {
        let q = QUIC(alpn: ["a"]).idleTimeout(3).initialMaxData(4).initialMaxBidirectionalStreams(5).initialMaxUnidirectionalStreams(6).initialMaxStreamDataBidirectionalLocal(7).initialMaxStreamDataBidirectionalRemote(8).initialMaxStreamDataUnidirectional(9).maxDatagramFrameSize(10).maxUDPPayloadSize(1300)
        tell("\(type(of: q)) \(type(of: q.tls)) \(type(of: q.tls.peerAuthentication(.none)))"); let b = NWParametersBuilder.parameters { q }; tell(see(b.parameters)); let c = NetworkConnection(to: .hostPort(host: "127.0.0.1", port: 9)) { q }; tell("\(c.state) \(see(c.parameters))")
        let d = c.parameters.defaultProtocolStack; if let o = (d.transportProtocol ?? d.applicationProtocols.first) as? NWProtocolQUIC.Options { tell(all(o)) }
        let e = NetworkConnection(to: .hostPort(host: "127.0.0.1", port: 9)) { DTLS().version(min: .DTLSv12) }; tell("\(e.state) \(see(e.parameters))")
    } }
    await part("services") {
        let s = NWListener.Service(applicationService: "a"); tell("\(s) name \(s.name ?? "nil") type \(s.type) domain \(s.domain ?? "nil") \(s.txtRecord.map { [UInt8]($0) } as Any) \(s.noAutoRename) \(s == NWListener.Service(applicationService: "a")) \(s == NWListener.Service(name: "a", type: s.type))")
        do { let l = try NWListener(applicationService: "a"); tell("\(l.service as Any) \(l.state) \(see(l.parameters))") } catch { tell("thrown \(error)") }
        tell("\(NWBrowser.Descriptor.applicationService(name: "a"))")
    }
    if #available(iOS 26.4, *) { await part("copying") {
        for e in [NWEndpoint.hostPort(host: "1.2.3.4", port: 5), .hostPort(host: "a.test", port: 5), .hostPort(host: "::1", port: 5), .hostPort(host: "fe80::1%lo0", port: 5), .service(name: "n", type: "_t._tcp", domain: "local.", interface: nil), .url(URL(string: "http://a.test:81/x?y")!), .url(URL(string: "http://a.test/x")!), .url(URL(string: "file:///x")!)] { let n = NWEndpoint(copying: e, newPort: 7); tell("\(e) -> \(n.map { "\($0) \(n!.txtRecord == nil)" } ?? "nil")") }
        tell("\(NWEndpoint(copying: .hostPort(host: "a", port: 1), newPort: 0).map { "\($0)" } ?? "nil")")
    } }
    await part("context") {
        let m = NWConnectionGroup.Message(identifier: "a"); tell("\(m.identifier) \(m.expirationMilliseconds) \(m.relativePriority) \(m.isFinal) \(m.antecedent == nil) \(m.protocolMetadata.count) \(m.remoteEndpoint as Any) \(m.localEndpoint as Any) \(m.path as Any) \(m.extractConnection() == nil)")
        let d = NWConnectionGroup.Message.default; tell("\(d.identifier) \(d.expirationMilliseconds) \(d.relativePriority) \(d.isFinal)"); tell("\(NWConnection(message: m) == nil)")
        let g = NWConnectionGroup(with: try NWMulticastGroup(for: [.hostPort(host: "224.0.0.251", port: 9999)]), using: .udp); tell("\(NWConnection(from: g) == nil) \(NWConnection(from: g, to: .hostPort(host: "127.0.0.1", port: 9)) == nil) \(g.extract() == nil)")
        let x = NWConnectionGroup(with: NWMultiplexGroup(to: .hostPort(host: "127.0.0.1", port: 9)), using: .quic(alpn: ["a"])); tell("\(x.descriptor.members) \(x.state) \(NWConnection(from: x) == nil) \(x.extract() == nil) \(x.metadata(definition: NWProtocolQUIC.definition) == nil)")
    }
    await part("c-parameters") {
        let p = nw_parameters_create(); tell(cut("\(p)")); let t = nw_parameters_create_secure_tcp({ _ in }, { _ in }) as nw_parameters_t; tell(cut("\(t)"))
        tell("\(nw_parameters_get_required_interface_type(t).rawValue) \(nw_parameters_get_service_class(t).rawValue) \(nw_parameters_get_multipath_service(t).rawValue) \(nw_parameters_get_expired_dns_behavior(t).rawValue) \(nw_parameters_get_prohibit_expensive(t)) \(nw_parameters_get_reuse_local_address(t)) \(nw_parameters_get_include_peer_to_peer(t)) \(nw_parameters_get_fast_open_enabled(t)) \(nw_parameters_get_attribution(t).rawValue)")
        nw_parameters_set_prohibit_expensive(t, true); let c = nw_parameters_copy(t); tell("\(nw_parameters_get_prohibit_expensive(c)) \(cut("\(c)"))"); let s = nw_parameters_copy_default_protocol_stack(t); tell(cut("\(s)")); var n = 0; nw_protocol_stack_iterate_application_protocols(s) { o in n += 1; tell("\(cut("\(o)")) \(nw_protocol_definition_is_equal(nw_protocol_options_copy_definition(o), nw_protocol_copy_tls_definition()))") }; tell("\(n) \(nw_protocol_stack_copy_transport_protocol(s).map { cut("\($0)") } ?? "nil") \(cut("\(nw_protocol_stack_copy_internet_protocol(s) as Any)"))")
        let u = nw_parameters_create_secure_udp({ _ in }, { _ in }); tell(cut("\(u)")); let q = nw_parameters_create_quic { o in nw_quic_add_tls_application_protocol(o, "a") }; tell(cut("\(q)")); tell("\(nw_parameters_copy_required_interface(u) as Any) \(nw_parameters_copy_local_endpoint(u) as Any)")
    }
    await part("c-endpoints") {
        let e = nw_endpoint_create_host("1.2.3.4", "80"); tell("\(cut("\(e)")) \(nw_endpoint_get_type(e).rawValue) host \(text(nw_endpoint_get_hostname(e))) port \(nw_endpoint_get_port(e))"); let h = nw_endpoint_create_host("a.test", "http"); tell("\(cut("\(h)")) \(nw_endpoint_get_type(h).rawValue) host \(text(nw_endpoint_get_hostname(h))) port \(nw_endpoint_get_port(h))")
        let a = nw_endpoint_copy_address_string(e), p = nw_endpoint_copy_port_string(e); tell("\(String(cString: a)) \(String(cString: p))"); let b = nw_endpoint_create_bonjour_service("n", "_t._tcp", "local"); tell("\(cut("\(b)")) \(nw_endpoint_get_type(b).rawValue) \(text(nw_endpoint_get_bonjour_service_name(b))) \(text(nw_endpoint_get_bonjour_service_type(b))) \(text(nw_endpoint_get_bonjour_service_domain(b))) host \(text(nw_endpoint_get_hostname(b)))")
        let u = nw_endpoint_create_url("http://a.test:81/x"); tell("\(cut("\(u)")) \(nw_endpoint_get_type(u).rawValue) \(text(nw_endpoint_get_url(u))) host \(text(nw_endpoint_get_hostname(u))) port \(nw_endpoint_get_port(u))"); var s = sockaddr_in(); s.sin_len = 16; s.sin_family = 2; s.sin_port = UInt16(80).bigEndian; s.sin_addr.s_addr = UInt32(0x01020304).bigEndian
        let f = withUnsafePointer(to: &s) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { nw_endpoint_create_address($0) } }; tell("\(cut("\(f)")) \(nw_endpoint_get_type(f).rawValue) host \(text(nw_endpoint_get_hostname(f))) \(nw_endpoint_get_address(f).pointee.sa_family) \(nw_endpoint_get_signature(f, UnsafeMutablePointer<Int>.allocate(capacity: 1)) == nil) \(nw_endpoint_copy_txt_record(f) == nil)")
    }
    await part("c-options") {
        for (n, o) in [("tcp", nw_tcp_create_options()), ("tls", nw_tls_create_options()), ("udp", nw_udp_create_options()), ("quic", nw_quic_create_options()), ("ws", nw_ws_create_options(nw_ws_version_13))] { tell("\(n) \(cut("\(o)")) \(cut("\(nw_protocol_options_copy_definition(o))"))") }
        let q = nw_quic_create_options(); tell("\(nw_quic_get_idle_timeout(q)) \(nw_quic_get_initial_max_data(q)) \(nw_quic_get_initial_max_streams_bidirectional(q)) \(nw_quic_get_initial_max_streams_unidirectional(q)) \(nw_quic_get_initial_max_stream_data_bidirectional_local(q)) \(nw_quic_get_initial_max_stream_data_bidirectional_remote(q)) \(nw_quic_get_initial_max_stream_data_unidirectional(q)) \(nw_quic_get_max_udp_payload_size(q)) \(nw_quic_get_max_datagram_frame_size(q)) \(nw_quic_get_stream_is_unidirectional(q)) \(nw_quic_get_stream_is_datagram(q))")
        let m = nw_ws_create_metadata(nw_ws_opcode_text); tell("\(nw_ws_metadata_get_opcode(m).rawValue) \(nw_ws_metadata_get_close_code(m).rawValue) \(nw_protocol_metadata_is_ws(m)) \(nw_protocol_metadata_is_tcp(m)) \(cut("\(m)"))"); tell("\(nw_protocol_metadata_is_udp(nw_udp_create_metadata())) \(nw_protocol_metadata_is_ip(nw_ip_create_metadata())) \(nw_ip_metadata_get_ecn_flag(nw_ip_create_metadata()).rawValue) \(nw_ip_metadata_get_service_class(nw_ip_create_metadata()).rawValue)")
    }
    await part("c-txt") {
        let t = nw_txt_record_create_dictionary(); tell("\(nw_txt_record_set_key(t, "a", [1, 2], 2)) \(nw_txt_record_set_key(t, "b", nil, 0)) \(nw_txt_record_set_key(t, "c", [], 0)) \(nw_txt_record_get_key_count(t)) \(nw_txt_record_is_dictionary(t)) \(nw_txt_record_find_key(t, "a").rawValue) \(nw_txt_record_find_key(t, "b").rawValue) \(nw_txt_record_find_key(t, "c").rawValue) \(nw_txt_record_find_key(t, "d").rawValue) \(nw_txt_record_find_key(t, "").rawValue)")
        _ = nw_txt_record_apply(t) { k, f, v, n in tell("\(String(cString: k)) \(f.rawValue) \(v == nil) \(n)"); return true }; tell("\(nw_txt_record_access_key(t, "a") { k, f, v, n in tell("\(String(cString: k)) \(f.rawValue) \(n)"); return true }) \(nw_txt_record_access_bytes(t) { p, n in tell("\(Array(UnsafeBufferPointer(start: p, count: n)))"); return true })"); tell("\(nw_txt_record_remove_key(t, "a")) \(nw_txt_record_remove_key(t, "z")) \(nw_txt_record_is_equal(t, nw_txt_record_copy(t))) \(cut("\(t)"))")
    }
    await part("c-rest") {
        tell("\(kNWErrorDomainPOSIX) \(kNWErrorDomainDNS) \(kNWErrorDomainTLS) \(NW_LISTENER_INFINITE_CONNECTION_LIMIT) \(NW_FRAMER_CREATE_FLAGS_DEFAULT) \(NW_FRAMER_WAKEUP_TIME_FOREVER)"); let c = nw_connection_create(nw_endpoint_create_host("127.0.0.1", "9"), nw_parameters_create_secure_tcp({ _ in }, { _ in })); tell("\(cut("\(c)")) \(nw_connection_copy_current_path(c) == nil) \(nw_connection_get_maximum_datagram_size(c))"); let d = nw_connection_copy_description(c); tell(cut(String(cString: d)))
        let x = nw_content_context_create("a"); tell("\(text(nw_content_context_get_identifier(x))) \(nw_content_context_get_is_final(x)) \(nw_content_context_get_relative_priority(x)) \(nw_content_context_get_expiration_milliseconds(x)) \(nw_content_context_copy_antecedent(x) == nil)"); nw_content_context_set_is_final(x, true); nw_content_context_set_relative_priority(x, 0.7); tell("\(nw_content_context_get_is_final(x)) \(nw_content_context_get_relative_priority(x))")
    }
}
func question() async throws { try await asks() }
try await question()
