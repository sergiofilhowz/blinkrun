import Dispatch
import Foundation

// The same connections, listeners, browsers and protocols as C has them: each object holds one of Swift's, and each call is one of its.

public protocol OS_nw_object: NSObjectProtocol {}
public protocol OS_nw_endpoint: NSObjectProtocol, Sendable {}
public protocol OS_nw_parameters: NSObjectProtocol {}
public protocol OS_nw_protocol_stack: NSObjectProtocol {}
public protocol OS_nw_protocol_definition: NSObjectProtocol {}
public protocol OS_nw_protocol_options: NSObjectProtocol {}
public protocol OS_nw_protocol_metadata: NSObjectProtocol {}
public protocol OS_nw_connection: NSObjectProtocol {}
public protocol OS_nw_content_context: NSObjectProtocol {}
public protocol OS_nw_connection_group: NSObjectProtocol {}
public protocol OS_nw_group_descriptor: NSObjectProtocol {}
public protocol OS_nw_listener: NSObjectProtocol {}
public protocol OS_nw_advertise_descriptor: NSObjectProtocol {}
public protocol OS_nw_browser: NSObjectProtocol {}
public protocol OS_nw_browse_descriptor: NSObjectProtocol {}
public protocol OS_nw_browse_result: NSObjectProtocol {}
public protocol OS_nw_txt_record: NSObjectProtocol {}
public protocol OS_nw_path: NSObjectProtocol {}
public protocol OS_nw_path_monitor: NSObjectProtocol {}
public protocol OS_nw_interface: NSObjectProtocol {}
public protocol OS_nw_error: NSObjectProtocol {}
public protocol OS_nw_establishment_report: NSObjectProtocol {}
public protocol OS_nw_resolution_report: NSObjectProtocol {}
public protocol OS_nw_data_transfer_report: NSObjectProtocol {}
public protocol OS_nw_framer: NSObjectProtocol {}
public protocol OS_nw_ws_request: NSObjectProtocol {}
public protocol OS_nw_ws_response: NSObjectProtocol {}
public protocol OS_nw_privacy_context: NSObjectProtocol {}
public protocol OS_nw_proxy_config: NSObjectProtocol {}
public protocol OS_nw_relay_hop: NSObjectProtocol {}
public protocol OS_nw_resolver_config: NSObjectProtocol {}
/// Only a Mac has those.
public protocol OS_nw_ethernet_channel: NSObjectProtocol {}
public typealias nw_object_t = any OS_nw_object; public typealias nw_endpoint_t = any OS_nw_endpoint; public typealias nw_parameters_t = any OS_nw_parameters; public typealias nw_protocol_stack_t = any OS_nw_protocol_stack; public typealias nw_protocol_definition_t = any OS_nw_protocol_definition
public typealias nw_protocol_options_t = any OS_nw_protocol_options; public typealias nw_protocol_metadata_t = any OS_nw_protocol_metadata; public typealias nw_connection_t = any OS_nw_connection; public typealias nw_content_context_t = any OS_nw_content_context
public typealias nw_connection_group_t = any OS_nw_connection_group; public typealias nw_group_descriptor_t = any OS_nw_group_descriptor; public typealias nw_listener_t = any OS_nw_listener; public typealias nw_advertise_descriptor_t = any OS_nw_advertise_descriptor
public typealias nw_browser_t = any OS_nw_browser; public typealias nw_browse_descriptor_t = any OS_nw_browse_descriptor; public typealias nw_browse_result_t = any OS_nw_browse_result; public typealias nw_txt_record_t = any OS_nw_txt_record; public typealias nw_path_t = any OS_nw_path
public typealias nw_path_monitor_t = any OS_nw_path_monitor; public typealias nw_interface_t = any OS_nw_interface; public typealias nw_error_t = any OS_nw_error; public typealias nw_establishment_report_t = any OS_nw_establishment_report; public typealias nw_resolution_report_t = any OS_nw_resolution_report
public typealias nw_data_transfer_report_t = any OS_nw_data_transfer_report; public typealias nw_framer_t = any OS_nw_framer; public typealias nw_framer_message_t = nw_protocol_metadata_t; public typealias nw_ws_request_t = any OS_nw_ws_request; public typealias nw_ws_response_t = any OS_nw_ws_response
public typealias nw_privacy_context_t = any OS_nw_privacy_context; public typealias nw_proxy_config_t = any OS_nw_proxy_config; public typealias nw_relay_hop_t = any OS_nw_relay_hop; public typealias nw_resolver_config_t = any OS_nw_resolver_config; public typealias nw_ethernet_channel_t = any OS_nw_ethernet_channel

// MARK: Numbers

public protocol _CNumber: RawRepresentable, Hashable, Sendable { init(rawValue: RawValue) }
extension _CNumber { public init(_ n: RawValue) { self.init(rawValue: n) } }
public struct nw_connection_state_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_connection_state_invalid = nw_connection_state_t(0), nw_connection_state_waiting = nw_connection_state_t(1), nw_connection_state_preparing = nw_connection_state_t(2), nw_connection_state_ready = nw_connection_state_t(3), nw_connection_state_failed = nw_connection_state_t(4), nw_connection_state_cancelled = nw_connection_state_t(5)
public struct nw_listener_state_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_listener_state_invalid = nw_listener_state_t(0), nw_listener_state_waiting = nw_listener_state_t(1), nw_listener_state_ready = nw_listener_state_t(2), nw_listener_state_failed = nw_listener_state_t(3), nw_listener_state_cancelled = nw_listener_state_t(4)
public struct nw_browser_state_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_browser_state_invalid = nw_browser_state_t(0), nw_browser_state_ready = nw_browser_state_t(1), nw_browser_state_failed = nw_browser_state_t(2), nw_browser_state_cancelled = nw_browser_state_t(3), nw_browser_state_waiting = nw_browser_state_t(4)
public struct nw_connection_group_state_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_connection_group_state_invalid = nw_connection_group_state_t(0), nw_connection_group_state_waiting = nw_connection_group_state_t(1), nw_connection_group_state_ready = nw_connection_group_state_t(2), nw_connection_group_state_failed = nw_connection_group_state_t(3), nw_connection_group_state_cancelled = nw_connection_group_state_t(4)
public struct nw_ethernet_channel_state_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_ethernet_channel_state_invalid = nw_ethernet_channel_state_t(0), nw_ethernet_channel_state_waiting = nw_ethernet_channel_state_t(1), nw_ethernet_channel_state_preparing = nw_ethernet_channel_state_t(2), nw_ethernet_channel_state_ready = nw_ethernet_channel_state_t(3), nw_ethernet_channel_state_failed = nw_ethernet_channel_state_t(4), nw_ethernet_channel_state_cancelled = nw_ethernet_channel_state_t(5)
public struct nw_data_transfer_report_state_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_data_transfer_report_state_collecting = nw_data_transfer_report_state_t(1), nw_data_transfer_report_state_collected = nw_data_transfer_report_state_t(2), NW_ALL_PATHS = UInt32.max
public struct nw_endpoint_type_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_endpoint_type_invalid = nw_endpoint_type_t(0), nw_endpoint_type_address = nw_endpoint_type_t(1), nw_endpoint_type_host = nw_endpoint_type_t(2), nw_endpoint_type_bonjour_service = nw_endpoint_type_t(3), nw_endpoint_type_url = nw_endpoint_type_t(4)
public struct nw_error_domain_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_error_domain_invalid = nw_error_domain_t(0), nw_error_domain_posix = nw_error_domain_t(1), nw_error_domain_dns = nw_error_domain_t(2), nw_error_domain_tls = nw_error_domain_t(3), nw_error_domain_wifi_aware = nw_error_domain_t(4)
nonisolated(unsafe) public let kNWErrorDomainPOSIX = "NSPOSIXErrorDomain" as CFString, kNWErrorDomainDNS = "kNWErrorDomainDNS" as CFString, kNWErrorDomainTLS = "NSOSStatusErrorDomain" as CFString, kNWErrorDomainWiFiAware = "kNWErrorDomainWiFiAware" as CFString
public struct nw_framer_start_result_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_framer_start_result_ready = nw_framer_start_result_t(1), nw_framer_start_result_will_mark_ready = nw_framer_start_result_t(2), NW_FRAMER_CREATE_FLAGS_DEFAULT: Int32 = 0, NW_FRAMER_WAKEUP_TIME_FOREVER = UInt64.max, NW_LISTENER_INFINITE_CONNECTION_LIMIT = UInt32.max
public struct nw_interface_type_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_interface_type_other = nw_interface_type_t(0), nw_interface_type_wifi = nw_interface_type_t(1), nw_interface_type_cellular = nw_interface_type_t(2), nw_interface_type_wired = nw_interface_type_t(3), nw_interface_type_loopback = nw_interface_type_t(4)
public struct nw_interface_radio_type_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_interface_radio_type_unknown = nw_interface_radio_type_t(0), nw_interface_radio_type_wifi_b = nw_interface_radio_type_t(1), nw_interface_radio_type_wifi_a = nw_interface_radio_type_t(2), nw_interface_radio_type_wifi_g = nw_interface_radio_type_t(3), nw_interface_radio_type_wifi_n = nw_interface_radio_type_t(4), nw_interface_radio_type_wifi_ac = nw_interface_radio_type_t(5), nw_interface_radio_type_wifi_ax = nw_interface_radio_type_t(6)
public let nw_interface_radio_type_cell_lte = nw_interface_radio_type_t(128), nw_interface_radio_type_cell_endc_sub6 = nw_interface_radio_type_t(129), nw_interface_radio_type_cell_endc_mmw = nw_interface_radio_type_t(130), nw_interface_radio_type_cell_nr_sa_sub6 = nw_interface_radio_type_t(131), nw_interface_radio_type_cell_nr_sa_mmw = nw_interface_radio_type_t(132)
public let nw_interface_radio_type_cell_wcdma = nw_interface_radio_type_t(133), nw_interface_radio_type_cell_gsm = nw_interface_radio_type_t(134), nw_interface_radio_type_cell_cdma = nw_interface_radio_type_t(135), nw_interface_radio_type_cell_evdo = nw_interface_radio_type_t(136)
public struct nw_ip_ecn_flag_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_ip_ecn_flag_non_ect = nw_ip_ecn_flag_t(0), nw_ip_ecn_flag_ect_1 = nw_ip_ecn_flag_t(1), nw_ip_ecn_flag_ect_0 = nw_ip_ecn_flag_t(2), nw_ip_ecn_flag_ce = nw_ip_ecn_flag_t(3)
public struct nw_ip_local_address_preference_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_ip_local_address_preference_default = nw_ip_local_address_preference_t(0), nw_ip_local_address_preference_temporary = nw_ip_local_address_preference_t(1), nw_ip_local_address_preference_stable = nw_ip_local_address_preference_t(2)
public struct nw_ip_version_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_ip_version_any = nw_ip_version_t(0), nw_ip_version_4 = nw_ip_version_t(4), nw_ip_version_6 = nw_ip_version_t(6)
public struct nw_multipath_service_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_multipath_service_disabled = nw_multipath_service_t(0), nw_multipath_service_handover = nw_multipath_service_t(1), nw_multipath_service_interactive = nw_multipath_service_t(2), nw_multipath_service_aggregate = nw_multipath_service_t(3)
public struct nw_multipath_version_t: _CNumber { public var rawValue: Int32; public init(rawValue n: Int32) { rawValue = n } }
public let nw_multipath_version_unspecified = nw_multipath_version_t(-1), nw_multipath_version_0 = nw_multipath_version_t(0), nw_multipath_version_1 = nw_multipath_version_t(1)
@_foreign public enum nw_parameters_attribution_t: UInt8, Sendable { case developer = 1, user }
public struct nw_parameters_expired_dns_behavior_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_parameters_expired_dns_behavior_default = nw_parameters_expired_dns_behavior_t(0), nw_parameters_expired_dns_behavior_allow = nw_parameters_expired_dns_behavior_t(1), nw_parameters_expired_dns_behavior_prohibit = nw_parameters_expired_dns_behavior_t(2), nw_parameters_expired_dns_behavior_persistent = nw_parameters_expired_dns_behavior_t(3)
public struct nw_path_status_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_path_status_invalid = nw_path_status_t(0), nw_path_status_satisfied = nw_path_status_t(1), nw_path_status_unsatisfied = nw_path_status_t(2), nw_path_status_satisfiable = nw_path_status_t(3)
public struct nw_path_unsatisfied_reason_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_path_unsatisfied_reason_not_available = nw_path_unsatisfied_reason_t(0), nw_path_unsatisfied_reason_cellular_denied = nw_path_unsatisfied_reason_t(1), nw_path_unsatisfied_reason_wifi_denied = nw_path_unsatisfied_reason_t(2), nw_path_unsatisfied_reason_local_network_denied = nw_path_unsatisfied_reason_t(3), nw_path_unsatisfied_reason_vpn_inactive = nw_path_unsatisfied_reason_t(4)
public struct nw_link_quality_t: _CNumber { public var rawValue: UInt8; public init(rawValue n: UInt8) { rawValue = n } }
public let nw_link_quality_unknown = nw_link_quality_t(0), nw_link_quality_minimal = nw_link_quality_t(10), nw_link_quality_moderate = nw_link_quality_t(20), nw_link_quality_good = nw_link_quality_t(30)
public struct nw_quic_stream_type_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_quic_stream_type_unknown = nw_quic_stream_type_t(0), nw_quic_stream_type_bidirectional = nw_quic_stream_type_t(1), nw_quic_stream_type_unidirectional = nw_quic_stream_type_t(2), nw_quic_stream_type_datagram = nw_quic_stream_type_t(3), NW_QUIC_CONNECTION_DEFAULT_KEEPALIVE: Int32 = 20
public struct nw_report_resolution_protocol_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_report_resolution_protocol_unknown = nw_report_resolution_protocol_t(0), nw_report_resolution_protocol_udp = nw_report_resolution_protocol_t(1), nw_report_resolution_protocol_tcp = nw_report_resolution_protocol_t(2), nw_report_resolution_protocol_tls = nw_report_resolution_protocol_t(3), nw_report_resolution_protocol_https = nw_report_resolution_protocol_t(4)
public struct nw_report_resolution_source_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_report_resolution_source_query = nw_report_resolution_source_t(1), nw_report_resolution_source_cache = nw_report_resolution_source_t(2), nw_report_resolution_source_expired_cache = nw_report_resolution_source_t(3)
public struct nw_service_class_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_service_class_best_effort = nw_service_class_t(0), nw_service_class_background = nw_service_class_t(1), nw_service_class_interactive_video = nw_service_class_t(2), nw_service_class_interactive_voice = nw_service_class_t(3), nw_service_class_responsive_data = nw_service_class_t(4), nw_service_class_signaling = nw_service_class_t(5)
public struct nw_txt_record_find_key_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_txt_record_find_key_invalid = nw_txt_record_find_key_t(0), nw_txt_record_find_key_not_present = nw_txt_record_find_key_t(1), nw_txt_record_find_key_no_value = nw_txt_record_find_key_t(2), nw_txt_record_find_key_empty_value = nw_txt_record_find_key_t(3), nw_txt_record_find_key_non_empty_value = nw_txt_record_find_key_t(4)
public struct nw_ws_close_code_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_ws_close_code_normal_closure = nw_ws_close_code_t(1000), nw_ws_close_code_going_away = nw_ws_close_code_t(1001), nw_ws_close_code_protocol_error = nw_ws_close_code_t(1002), nw_ws_close_code_unsupported_data = nw_ws_close_code_t(1003), nw_ws_close_code_no_status_received = nw_ws_close_code_t(1005), nw_ws_close_code_abnormal_closure = nw_ws_close_code_t(1006), nw_ws_close_code_invalid_frame_payload_data = nw_ws_close_code_t(1007)
public let nw_ws_close_code_policy_violation = nw_ws_close_code_t(1008), nw_ws_close_code_message_too_big = nw_ws_close_code_t(1009), nw_ws_close_code_mandatory_extension = nw_ws_close_code_t(1010), nw_ws_close_code_internal_server_error = nw_ws_close_code_t(1011), nw_ws_close_code_tls_handshake = nw_ws_close_code_t(1015)
public struct nw_ws_opcode_t: _CNumber { public var rawValue: Int32; public init(rawValue n: Int32) { rawValue = n } }
public let nw_ws_opcode_invalid = nw_ws_opcode_t(-1), nw_ws_opcode_cont = nw_ws_opcode_t(0), nw_ws_opcode_text = nw_ws_opcode_t(1), nw_ws_opcode_binary = nw_ws_opcode_t(2), nw_ws_opcode_close = nw_ws_opcode_t(8), nw_ws_opcode_ping = nw_ws_opcode_t(9), nw_ws_opcode_pong = nw_ws_opcode_t(10)
public struct nw_ws_response_status_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_ws_response_status_invalid = nw_ws_response_status_t(0), nw_ws_response_status_accept = nw_ws_response_status_t(1), nw_ws_response_status_reject = nw_ws_response_status_t(2)
public struct nw_ws_version_t: _CNumber { public var rawValue: UInt32; public init(rawValue n: UInt32) { rawValue = n } }
public let nw_ws_version_invalid = nw_ws_version_t(0), nw_ws_version_13 = nw_ws_version_t(1)
public typealias nw_browse_result_change_t = UInt64
public let nw_browse_result_change_invalid = 0, nw_browse_result_change_identical = 1, nw_browse_result_change_result_added = 2, nw_browse_result_change_result_removed = 4, nw_browse_result_change_interface_added = 8, nw_browse_result_change_interface_removed = 16, nw_browse_result_change_txt_record_changed = 32

// MARK: Blocks

public typealias nw_parameters_configure_protocol_block_t = (nw_protocol_options_t) -> Void; public typealias nw_parameters_iterate_interfaces_block_t = (nw_interface_t) -> Bool; public typealias nw_parameters_iterate_interface_types_block_t = (nw_interface_type_t) -> Bool; public typealias nw_protocol_stack_iterate_protocols_block_t = (nw_protocol_options_t) -> Void
public typealias nw_browse_result_enumerate_interface_t = (nw_interface_t) -> Bool; public typealias nw_browser_browse_results_changed_handler_t = (nw_browse_result_t, nw_browse_result_t, Bool) -> Void; public typealias nw_browser_state_changed_handler_t = (nw_browser_state_t, nw_error_t?) -> Void
public typealias nw_txt_record_applier_t = (UnsafePointer<CChar>, nw_txt_record_find_key_t, UnsafePointer<UInt8>, Int) -> Bool; public typealias nw_txt_record_access_key_t = (UnsafePointer<CChar>, nw_txt_record_find_key_t, UnsafePointer<UInt8>?, Int) -> Bool; public typealias nw_txt_record_access_bytes_t = (UnsafePointer<UInt8>, Int) -> Bool
public typealias nw_connection_boolean_event_handler_t = (Bool) -> Void; public typealias nw_connection_path_event_handler_t = (nw_path_t) -> Void; public typealias nw_connection_state_changed_handler_t = (nw_connection_state_t, nw_error_t?) -> Void; public typealias nw_connection_send_completion_t = (nw_error_t?) -> Void
public typealias nw_connection_receive_completion_t = (dispatch_data_t?, nw_content_context_t?, Bool, nw_error_t?) -> Void; public typealias nw_connection_group_new_connection_handler_t = (nw_connection_t) -> Void; public typealias nw_connection_group_receive_handler_t = (dispatch_data_t?, nw_content_context_t, Bool) -> Void
public typealias nw_connection_group_send_completion_t = (nw_error_t?) -> Void; public typealias nw_connection_group_state_changed_handler_t = (nw_connection_group_state_t, nw_error_t?) -> Void; public typealias nw_group_descriptor_enumerate_endpoints_block_t = (nw_endpoint_t) -> Bool
public typealias nw_report_resolution_report_enumerator_t = (nw_resolution_report_t) -> Bool; public typealias nw_report_resolution_enumerator_t = (nw_report_resolution_source_t, UInt64, UInt32, nw_endpoint_t, nw_endpoint_t) -> Bool; public typealias nw_report_protocol_enumerator_t = (nw_protocol_definition_t, UInt64, UInt64) -> Bool
public typealias nw_establishment_report_access_block_t = (nw_establishment_report_t?) -> Void; public typealias nw_data_transfer_report_collect_block_t = (nw_data_transfer_report_t) -> Void
public typealias nw_framer_block_t = () -> Void; public typealias nw_framer_cleanup_handler_t = (nw_framer_t) -> Void; public typealias nw_framer_input_handler_t = (nw_framer_t) -> Int; public typealias nw_framer_message_dispose_value_t = (UnsafeMutableRawPointer) -> Void; public typealias nw_framer_output_handler_t = (nw_framer_t, nw_framer_message_t, Int, Bool) -> Void
public typealias nw_framer_parse_completion_t = (UnsafeMutablePointer<UInt8>?, Int, Bool) -> Int; public typealias nw_framer_start_handler_t = (nw_framer_t) -> nw_framer_start_result_t; public typealias nw_framer_stop_handler_t = (nw_framer_t) -> Bool; public typealias nw_framer_wakeup_handler_t = (nw_framer_t) -> Void
public typealias nw_listener_advertised_endpoint_changed_handler_t = (nw_endpoint_t, Bool) -> Void; public typealias nw_listener_new_connection_group_handler_t = (nw_connection_group_t) -> Void; public typealias nw_listener_new_connection_handler_t = (nw_connection_t) -> Void; public typealias nw_listener_state_changed_handler_t = (nw_listener_state_t, nw_error_t?) -> Void
public typealias nw_path_enumerate_gateways_block_t = (nw_endpoint_t) -> Bool; public typealias nw_path_enumerate_interfaces_block_t = (nw_interface_t) -> Bool; public typealias nw_path_monitor_cancel_handler_t = () -> Void; public typealias nw_path_monitor_update_handler_t = (nw_path_t) -> Void; public typealias nw_proxy_domain_enumerator_t = (UnsafePointer<CChar>) -> Void
public typealias nw_ws_additional_header_enumerator_t = (UnsafePointer<CChar>, UnsafePointer<CChar>) -> Bool; public typealias nw_ws_client_request_handler_t = (nw_ws_request_t) -> nw_ws_response_t; public typealias nw_ws_pong_handler_t = (nw_error_t?) -> Void; public typealias nw_ws_subprotocol_enumerator_t = (UnsafePointer<CChar>) -> Bool

// MARK: The objects

class CObject<T>: NSObject, @unchecked Sendable {
    var v: T
    init(_ v: T) { self.v = v }
    override var description: String { "\(v)" }
    /// What is given as a pointer lasts as long as the object.
    private var kept: [UnsafeMutableRawPointer] = []
    func keep(_ b: [UInt8]) -> UnsafeMutableRawPointer { let p = malloc(max(1, b.count))!; p.copyMemory(from: b, byteCount: b.count); kept.append(p); return p }
    private var texts: [String: UnsafePointer<CChar>] = [:]
    func text(_ s: String) -> UnsafePointer<CChar> { if let p = texts[s] { return p }; let p = UnsafePointer(keep(Array(s.utf8) + [0]).assumingMemoryBound(to: CChar.self)); texts[s] = p; return p }
    deinit { for p in kept { free(p) } }
}
final class CEndpoint: CObject<NWEndpoint>, OS_nw_endpoint, @unchecked Sendable { var txt: NWTXTRecord? }
final class CParameters: CObject<NWParameters>, OS_nw_parameters, @unchecked Sendable {}
final class CStack: CObject<NWParameters.ProtocolStack>, OS_nw_protocol_stack, @unchecked Sendable { override var description: String { "Network.ProtocolStack" } }
final class CDefinition: CObject<NWProtocolDefinition>, OS_nw_protocol_definition, @unchecked Sendable {}
final class COptions: CObject<NWProtocolOptions>, OS_nw_protocol_options, @unchecked Sendable { override var description: String { "Network.ProtocolOptions<\(named(definition(v)))>" } }
final class CMetadata: CObject<NWProtocolMetadata>, OS_nw_protocol_metadata, @unchecked Sendable { override var description: String { "Network.ProtocolMetadata<\(named(definition(v)))>" } }
final class CError: CObject<NWError>, OS_nw_error, @unchecked Sendable {}
final class CPath: CObject<NWPath>, OS_nw_path, @unchecked Sendable {}
final class CInterface: CObject<NWInterface>, OS_nw_interface, @unchecked Sendable {}
final class CTXT: CObject<NWTXTRecord>, OS_nw_txt_record, @unchecked Sendable { var isDictionary = true; override var description: String { v.map { k, e in k + (e.data.map { "=" + String(decoding: $0, as: UTF8.self) } ?? "") }.joined(separator: "\n") } }
final class CConnection: CObject<NWConnection>, OS_nw_connection, @unchecked Sendable { var queue: DispatchQueue?; lazy var to = CEndpoint(v.endpoint); lazy var using = CParameters(v.parameters) }
final class CGroup: CObject<NWConnectionGroup>, OS_nw_connection_group, @unchecked Sendable { var queue: DispatchQueue?, descriptor: nw_group_descriptor_t?; lazy var using = CParameters(v.parameters) }
final class CListener: CObject<NWListener>, OS_nw_listener, @unchecked Sendable { var queue: DispatchQueue? }
final class CBrowser: CObject<NWBrowser>, OS_nw_browser, @unchecked Sendable { var queue: DispatchQueue?; lazy var descriptor = CBrowse(v.descriptor); lazy var using = CParameters(v.parameters) }
final class CAdvertise: CObject<NWListener.Service>, OS_nw_advertise_descriptor, @unchecked Sendable { var ofApp: String? }
final class CBrowse: CObject<NWBrowser.Descriptor>, OS_nw_browse_descriptor, @unchecked Sendable {}
final class CFound: CObject<NWBrowser.Result>, OS_nw_browse_result, @unchecked Sendable {}
final class CMonitor: CObject<NWPathMonitor>, OS_nw_path_monitor, @unchecked Sendable { var queue: DispatchQueue?, over: (() -> Void)? }
final class CReport: CObject<NWConnection.EstablishmentReport>, OS_nw_establishment_report, @unchecked Sendable {}
final class CResolution: CObject<NWConnection.EstablishmentReport.Resolution>, OS_nw_resolution_report, @unchecked Sendable {}
final class CTransfer: CObject<NWConnection.PendingDataTransferReport>, OS_nw_data_transfer_report, @unchecked Sendable { var done: NWConnection.DataTransferReport? }
final class CFramer: CObject<NWProtocolFramer.Instance>, OS_nw_framer, @unchecked Sendable { var input: nw_framer_input_handler_t?, output: nw_framer_output_handler_t?, stop: nw_framer_stop_handler_t?, wakeup: nw_framer_wakeup_handler_t?, cleanup: nw_framer_cleanup_handler_t? }
final class CRequest: CObject<(protocols: [String], headers: [(name: String, value: String)])>, OS_nw_ws_request, @unchecked Sendable {}
final class CResponse: CObject<NWProtocolWebSocket.Response>, OS_nw_ws_response, @unchecked Sendable {}
final class CPrivacy: CObject<NWParameters.PrivacyContext>, OS_nw_privacy_context, @unchecked Sendable {}
final class CProxy: CObject<ProxyConfiguration>, OS_nw_proxy_config, @unchecked Sendable {}
final class CHop: CObject<ProxyConfiguration.RelayHop>, OS_nw_relay_hop, @unchecked Sendable {}
final class CResolver: CObject<(url: URL?, host: NWEndpoint?, servers: [NWEndpoint])>, OS_nw_resolver_config, @unchecked Sendable {}
/// Its parts are set one by one, until something is sent with it.
final class CContext: NSObject, OS_nw_content_context, @unchecked Sendable {
    var identifier: UnsafeMutablePointer<CChar>, expiration: UInt64, priority: Double, isFinal: Bool, antecedent: CContext?, metadata: [CMetadata], made: NWConnection.ContentContext?
    init(_ n: String) { (identifier, expiration, priority, isFinal, metadata) = (strdup(n)!, 0, 0.5, false, []) }
    init(_ c: NWConnection.ContentContext) { (identifier, expiration, priority, isFinal) = (strdup(c.identifier)!, c.expirationMilliseconds, c.relativePriority, c.isFinal); (antecedent, metadata, made) = (c.antecedent.map { CContext($0) }, c.protocolMetadata.map { CMetadata($0) }, c) }
    deinit { free(identifier) }
    /// Every part of one message says the same one.
    var v: NWConnection.ContentContext { if let made { return made }; let c = NWConnectionGroup.Message(identifier: String(cString: identifier), expiration: expiration, priority: priority, isFinal: isFinal, antecedent: antecedent?.v, metadata: metadata.map(\.v)); made = c; return c }
    func set(_ f: (CContext) -> Void) { f(self); made = nil }
}
final class CMembers: NSObject, OS_nw_group_descriptor, @unchecked Sendable {
    var members: [NWEndpoint], isMultiplex: Bool, source: NWEndpoint?, isUnicastDisabled = false
    init(_ m: [NWEndpoint], multiplex: Bool) { (members, isMultiplex) = (m, multiplex) }
}
private func text(_ p: UnsafePointer<CChar>) -> String { String(cString: p) }
/// What C says to have and hasn't: who asks a service for its host gets a pointer to nowhere.
private func nowhere<T>() -> UnsafePointer<T> { unsafeBitCast(0, to: UnsafePointer<T>.self) }
private func named(_ d: NWProtocolDefinition) -> String { "Network." + (["tcp": "TCP", "tls": "TLS", "udp": "UDP", "ip": "IP", "quic": "QUICStream"][d.name] ?? "C") + "Protocol" }
private func v(_ o: nw_endpoint_t) -> NWEndpoint { (o as! CEndpoint).v }
private func v(_ o: nw_parameters_t) -> NWParameters { (o as! CParameters).v }
private func v(_ o: nw_protocol_stack_t) -> NWParameters.ProtocolStack { (o as! CStack).v }
private func v(_ o: nw_protocol_definition_t) -> NWProtocolDefinition { (o as! CDefinition).v }
private func v(_ o: nw_connection_t) -> NWConnection { (o as! CConnection).v }
private func v(_ o: nw_connection_group_t) -> NWConnectionGroup { (o as! CGroup).v }
private func v(_ o: nw_listener_t) -> NWListener { (o as! CListener).v }
private func v(_ o: nw_browser_t) -> NWBrowser { (o as! CBrowser).v }
private func v(_ o: nw_browse_result_t) -> NWBrowser.Result { (o as! CFound).v }
private func v(_ o: nw_path_t) -> NWPath { (o as! CPath).v }
private func v(_ o: nw_interface_t) -> NWInterface { (o as! CInterface).v }
private func v(_ o: nw_establishment_report_t) -> NWConnection.EstablishmentReport { (o as! CReport).v }
private func v(_ o: nw_resolution_report_t) -> NWConnection.EstablishmentReport.Resolution { (o as! CResolution).v }
private func v(_ o: nw_framer_t) -> NWProtocolFramer.Instance { (o as! CFramer).v }
private func c(_ e: NWError?) -> nw_error_t? { e.map { CError($0) } }
private func c(_ d: Data?) -> dispatch_data_t? { d.map { b in b.withUnsafeBytes { DispatchData(bytes: $0) }._bridgeToObjectiveC() } }
private func d(_ d: dispatch_data_t?) -> Data? { d.map { Data($0._data) } }
private func own<T>(_ o: nw_protocol_options_t, _ t: T.Type = T.self) -> T { (o as! COptions).v as! T }
private func own<T>(_ m: nw_protocol_metadata_t, _ t: T.Type = T.self) -> T { (m as! CMetadata).v as! T }
private func ms(_ t: TimeInterval) -> UInt64 { UInt64((t * 1000).rounded()) }
private func isOf(_ m: NWProtocolMetadata, _ d: NWProtocolDefinition) -> Bool { definition(m) == d }
private func definition(_ m: NWProtocolMetadata) -> NWProtocolDefinition {
    switch m {
    case is NWProtocolTCP.Metadata: NWProtocolTCP.definition
    case is NWProtocolUDP.Metadata: NWProtocolUDP.definition
    case is NWProtocolIP.Metadata: NWProtocolIP.definition
    case is NWProtocolTLS.Metadata: NWProtocolTLS.definition
    case is NWProtocolWebSocket.Metadata: NWProtocolWebSocket.definition
    case is NWProtocolQUIC.Metadata: NWProtocolQUIC.definition
    default: (m as! NWProtocolFramer.Message).definition
    }
}
private func definition(_ o: NWProtocolOptions) -> NWProtocolDefinition {
    switch o {
    case is NWProtocolTCP.Options: NWProtocolTCP.definition
    case is NWProtocolUDP.Options: NWProtocolUDP.definition
    case is NWProtocolIP.Options: NWProtocolIP.definition
    case is NWProtocolTLS.Options: NWProtocolTLS.definition
    case is NWProtocolWebSocket.Options: NWProtocolWebSocket.definition
    case is NWProtocolQUIC.Options: NWProtocolQUIC.definition
    default: (o as! NWProtocolFramer.Options).definition
    }
}
private func number(_ t: NWInterface.InterfaceType) -> nw_interface_type_t { switch t { case .other: nw_interface_type_other; case .wifi: nw_interface_type_wifi; case .cellular: nw_interface_type_cellular; case .wiredEthernet: nw_interface_type_wired; case .loopback: nw_interface_type_loopback } }
private func kind(_ t: nw_interface_type_t) -> NWInterface.InterfaceType { switch t { case nw_interface_type_wifi: .wifi; case nw_interface_type_cellular: .cellular; case nw_interface_type_wired: .wiredEthernet; case nw_interface_type_loopback: .loopback; default: .other } }
private func number(_ s: NWParameters.ServiceClass) -> nw_service_class_t { switch s { case .bestEffort: nw_service_class_best_effort; case .background: nw_service_class_background; case .interactiveVideo: nw_service_class_interactive_video; case .interactiveVoice: nw_service_class_interactive_voice; case .responsiveData: nw_service_class_responsive_data; case .signaling: nw_service_class_signaling } }
private func kind(_ s: nw_service_class_t) -> NWParameters.ServiceClass { switch s { case nw_service_class_background: .background; case nw_service_class_interactive_video: .interactiveVideo; case nw_service_class_interactive_voice: .interactiveVoice; case nw_service_class_responsive_data: .responsiveData; case nw_service_class_signaling: .signaling; default: .bestEffort } }

// MARK: Where

public func nw_endpoint_create_host(_ h: UnsafePointer<CChar>, _ p: UnsafePointer<CChar>) -> nw_endpoint_t {
    let named = getservbyname(p, nil).map { NWEndpoint.Port(rawValue: UInt16(bigEndian: UInt16(truncatingIfNeeded: $0.pointee.s_port)))! }
    return CEndpoint(.hostPort(host: .init(text(h)), port: .init(text(p)) ?? named ?? .any))
}
public func nw_endpoint_create_address(_ a: UnsafePointer<sockaddr>) -> nw_endpoint_t {
    let p = UnsafeRawPointer(a), port = NWEndpoint.Port(rawValue: UInt16(bigEndian: p.load(fromByteOffset: 2, as: UInt16.self)))!
    if a.pointee.sa_family == UInt8(AF_INET6) { return CEndpoint(.hostPort(host: .ipv6(IPv6Address(Data(bytes: p + 8, count: 16))!), port: port)) }
    return CEndpoint(.hostPort(host: .ipv4(IPv4Address(Data(bytes: p + 4, count: 4))!), port: port))
}
public func nw_endpoint_create_bonjour_service(_ n: UnsafePointer<CChar>, _ t: UnsafePointer<CChar>, _ d: UnsafePointer<CChar>) -> nw_endpoint_t { CEndpoint(.service(name: text(n), type: text(t), domain: text(d), interface: nil)) }
public func nw_endpoint_create_url(_ u: UnsafePointer<CChar>) -> nw_endpoint_t { CEndpoint(.url(URL(string: text(u))!)) }
public func nw_endpoint_get_type(_ e: nw_endpoint_t) -> nw_endpoint_type_t { switch v(e) { case .hostPort(.name, _): nw_endpoint_type_host; case .hostPort, .unix: nw_endpoint_type_address; case .service: nw_endpoint_type_bonjour_service; case .url, .opaque: nw_endpoint_type_url } }
public func nw_endpoint_get_hostname(_ e: nw_endpoint_t) -> UnsafePointer<CChar> { let n: String? = switch v(e) { case .hostPort(let h, _): "\(h)"; case .url(let u): u.host; default: nil }; return n.map { (e as! CEndpoint).text($0) } ?? nowhere() }
public func nw_endpoint_get_port(_ e: nw_endpoint_t) -> UInt16 { switch v(e) { case .hostPort(_, let p): p.rawValue; case .url(let u): UInt16(truncatingIfNeeded: u.port ?? (u.scheme == "https" || u.scheme == "wss" ? 443 : 80)); default: 0 } }
public func nw_endpoint_copy_port_string(_ e: nw_endpoint_t) -> UnsafeMutablePointer<CChar> { strdup("\(nw_endpoint_get_port(e))") }
public func nw_endpoint_copy_address_string(_ e: nw_endpoint_t) -> UnsafeMutablePointer<CChar> { strdup("\({ if case .hostPort(let h, _) = v(e) { return "\(h)" }; return "" }() as String)") }
public func nw_endpoint_get_address(_ e: nw_endpoint_t) -> UnsafePointer<sockaddr> {
    var b: [UInt8] = []
    if case .hostPort(let h, let p) = v(e) {
        let port = [UInt8(p.rawValue >> 8), UInt8(p.rawValue & 255)]
        if case .ipv4(let a) = h { b = [16, 2] + port + [UInt8](a.rawValue) + [UInt8](repeating: 0, count: 8) }
        if case .ipv6(let a) = h { b = [28, 30] + port + [0, 0, 0, 0] + [UInt8](a.rawValue) + [0, 0, 0, 0] }
    }
    return b.isEmpty ? nowhere() : UnsafePointer((e as! CEndpoint).keep(b).assumingMemoryBound(to: sockaddr.self))
}
private func part(_ e: nw_endpoint_t, _ i: Int) -> UnsafePointer<CChar> { if case .service(let n, let t, let d, _) = v(e) { return (e as! CEndpoint).text([n, t, d][i]) }; return nowhere() }
public func nw_endpoint_get_bonjour_service_name(_ e: nw_endpoint_t) -> UnsafePointer<CChar> { part(e, 0) }
public func nw_endpoint_get_bonjour_service_type(_ e: nw_endpoint_t) -> UnsafePointer<CChar> { part(e, 1) }
public func nw_endpoint_get_bonjour_service_domain(_ e: nw_endpoint_t) -> UnsafePointer<CChar> { part(e, 2) }
public func nw_endpoint_get_url(_ e: nw_endpoint_t) -> UnsafePointer<CChar> { if case .url(let u) = v(e) { return (e as! CEndpoint).text(u.absoluteString) }; return nowhere() }
public func nw_endpoint_copy_txt_record(_ e: nw_endpoint_t) -> nw_txt_record_t? { (e as! CEndpoint).txt.map { CTXT($0) } }
public func nw_endpoint_get_signature(_ e: nw_endpoint_t, _ n: UnsafeMutablePointer<Int>) -> UnsafePointer<UInt8>? { n.pointee = 0; return nil }
public func nw_interface_get_type(_ i: nw_interface_t) -> nw_interface_type_t { number(v(i).type) }
/// There are few, and their names stay: who asks often lets go of the object at once.
nonisolated(unsafe) private var names: [String: UnsafePointer<CChar>] = [:]
public func nw_interface_get_name(_ i: nw_interface_t) -> UnsafePointer<CChar> { let n = v(i).name; if let p = names[n] { return p }; let p = UnsafePointer(strdup(n)!); names[n] = p; return p }
public func nw_interface_get_index(_ i: nw_interface_t) -> UInt32 { UInt32(v(i).index) }

public func nw_path_get_status(_ p: nw_path_t) -> nw_path_status_t { switch v(p).status { case .satisfied: nw_path_status_satisfied; case .unsatisfied: nw_path_status_unsatisfied; case .requiresConnection: nw_path_status_satisfiable } }
public func nw_path_get_unsatisfied_reason(_ p: nw_path_t) -> nw_path_unsatisfied_reason_t { switch v(p).unsatisfiedReason { case .notAvailable: nw_path_unsatisfied_reason_not_available; case .cellularDenied: nw_path_unsatisfied_reason_cellular_denied; case .wifiDenied: nw_path_unsatisfied_reason_wifi_denied; case .localNetworkDenied: nw_path_unsatisfied_reason_local_network_denied; case .vpnInactive: nw_path_unsatisfied_reason_vpn_inactive } }
public func nw_path_get_link_quality(_ p: nw_path_t) -> nw_link_quality_t { switch v(p).linkQuality { case .unknown: nw_link_quality_unknown; case .minimal: nw_link_quality_minimal; case .moderate: nw_link_quality_moderate; case .good: nw_link_quality_good } }
public func nw_path_enumerate_interfaces(_ p: nw_path_t, _ f: (nw_interface_t) -> Bool) { for i in v(p).availableInterfaces where !f(CInterface(i)) { return } }
public func nw_path_enumerate_gateways(_ p: nw_path_t, _ f: (nw_endpoint_t) -> Bool) { for g in v(p).gateways where !f(CEndpoint(g)) { return } }
public func nw_path_copy_effective_local_endpoint(_ p: nw_path_t) -> nw_endpoint_t? { v(p).localEndpoint.map { CEndpoint($0) } }
public func nw_path_copy_effective_remote_endpoint(_ p: nw_path_t) -> nw_endpoint_t? { v(p).remoteEndpoint.map { CEndpoint($0) } }
public func nw_path_has_dns(_ p: nw_path_t) -> Bool { v(p).supportsDNS }
public func nw_path_has_ipv4(_ p: nw_path_t) -> Bool { v(p).supportsIPv4 }
public func nw_path_has_ipv6(_ p: nw_path_t) -> Bool { v(p).supportsIPv6 }
public func nw_path_is_expensive(_ p: nw_path_t) -> Bool { v(p).isExpensive }
public func nw_path_is_constrained(_ p: nw_path_t) -> Bool { v(p).isConstrained }
public func nw_path_is_ultra_constrained(_ p: nw_path_t) -> Bool { v(p).isUltraConstrained }
public func nw_path_is_equal(_ a: nw_path_t, _ b: nw_path_t) -> Bool { v(a) == v(b) }
public func nw_path_uses_interface_type(_ p: nw_path_t, _ t: nw_interface_type_t) -> Bool { v(p).usesInterfaceType(kind(t)) }
private func monitor(_ m: nw_path_monitor_t) -> CMonitor { m as! CMonitor }
public func nw_path_monitor_create() -> nw_path_monitor_t { CMonitor(NWPathMonitor()) }
public func nw_path_monitor_create_with_type(_ t: nw_interface_type_t) -> nw_path_monitor_t { CMonitor(NWPathMonitor(requiredInterfaceType: kind(t))) }
/// (Said before it starts.)
public func nw_path_monitor_prohibit_interface_type(_ m: nw_path_monitor_t, _ t: nw_interface_type_t) { let m = monitor(m), f = m.v.pathUpdateHandler, n = NWPathMonitor(prohibitedInterfaceTypes: m.v.refused + [kind(t)]); n.pathUpdateHandler = f; m.v = n }
public func nw_path_monitor_set_queue(_ m: nw_path_monitor_t, _ q: DispatchQueue) { monitor(m).queue = q }
public func nw_path_monitor_set_update_handler(_ m: nw_path_monitor_t, _ f: @escaping nw_path_monitor_update_handler_t) { monitor(m).v.pathUpdateHandler = { f(CPath($0)) } }
public func nw_path_monitor_set_cancel_handler(_ m: nw_path_monitor_t, _ f: @escaping nw_path_monitor_cancel_handler_t) { monitor(m).over = f }
public func nw_path_monitor_start(_ m: nw_path_monitor_t) { let m = monitor(m); m.v.start(queue: m.queue!) }
public func nw_path_monitor_cancel(_ m: nw_path_monitor_t) { let m = monitor(m); guard m.v.queue != nil else { return }; m.v.cancel(); if let f = m.over { m.over = nil; m.queue!.async(execute: f) } }

public func nw_error_get_error_domain(_ e: nw_error_t) -> nw_error_domain_t { switch (e as! CError).v { case .posix: nw_error_domain_posix; case .dns: nw_error_domain_dns; case .tls: nw_error_domain_tls; case .wifiAware: nw_error_domain_wifi_aware } }
public func nw_error_get_error_code(_ e: nw_error_t) -> Int32 { Int32((e as! CError).v.errorCode) }
public func nw_error_copy_cf_error(_ e: nw_error_t) -> Unmanaged<CFError> {
    let e = (e as! CError).v, domain = switch e { case .posix: kNWErrorDomainPOSIX; case .dns: kNWErrorDomainDNS; case .tls: kNWErrorDomainTLS; case .wifiAware: kNWErrorDomainWiFiAware }
    return .passRetained(CFErrorCreate(nil, domain, e.errorCode, e.errorUserInfo as NSDictionary))
}

// MARK: With what

public func nw_parameters_create() -> nw_parameters_t { CParameters(NWParameters()) }
private func set(_ p: NWParameters, _ over: NWProtocolOptions, _ below: NWProtocolOptions, _ f: nw_parameters_configure_protocol_block_t, _ g: nw_parameters_configure_protocol_block_t) -> nw_parameters_t { f(COptions(over)); g(COptions(below)); return CParameters(p) }
public func nw_parameters_create_secure_tcp(_ tls: @escaping nw_parameters_configure_protocol_block_t, _ tcp: @escaping nw_parameters_configure_protocol_block_t) -> nw_parameters_t { let a = NWProtocolTLS.Options(), b = NWProtocolTCP.Options(); return set(NWParameters(tls: a, tcp: b), a, b, tls, tcp) }
public func nw_parameters_create_secure_udp(_ dtls: @escaping nw_parameters_configure_protocol_block_t, _ udp: @escaping nw_parameters_configure_protocol_block_t) -> nw_parameters_t { let a = NWProtocolTLS.Options(), b = NWProtocolUDP.Options(); return set(NWParameters(dtls: a, udp: b), a, b, dtls, udp) }
public func nw_parameters_create_quic(_ f: @escaping nw_parameters_configure_protocol_block_t) -> nw_parameters_t { let o = NWProtocolQUIC.Options(); f(COptions(o)); return CParameters(NWParameters(quic: o)) }
public func nw_parameters_create_custom_ip(_ n: UInt8, _ f: @escaping nw_parameters_configure_protocol_block_t) -> nw_parameters_t { CParameters(NWParameters(customIPProtocolNumber: n)) }
public func nw_parameters_create_application_service() -> nw_parameters_t { CParameters(.applicationService) }
public func nw_parameters_copy(_ p: nw_parameters_t) -> nw_parameters_t { CParameters(v(p).copy()) }
public func nw_parameters_copy_default_protocol_stack(_ p: nw_parameters_t) -> nw_protocol_stack_t { CStack(v(p).defaultProtocolStack) }
public func nw_parameters_set_privacy_context(_ p: nw_parameters_t, _ c: nw_privacy_context_t) { v(p).setPrivacyContext((c as! CPrivacy).v) }
public func nw_parameters_require_interface(_ p: nw_parameters_t, _ i: nw_interface_t?) { v(p).requiredInterface = i.map { v($0) } }
public func nw_parameters_copy_required_interface(_ p: nw_parameters_t) -> nw_interface_t? { v(p).requiredInterface.map { CInterface($0) } }
public func nw_parameters_prohibit_interface(_ p: nw_parameters_t, _ i: nw_interface_t) { v(p).prohibitedInterfaces = (v(p).prohibitedInterfaces ?? []) + [v(i)] }
public func nw_parameters_clear_prohibited_interfaces(_ p: nw_parameters_t) { v(p).prohibitedInterfaces = nil }
public func nw_parameters_iterate_prohibited_interfaces(_ p: nw_parameters_t, _ f: nw_parameters_iterate_interfaces_block_t) { for i in v(p).prohibitedInterfaces ?? [] where !f(CInterface(i)) { return } }
public func nw_parameters_set_required_interface_type(_ p: nw_parameters_t, _ t: nw_interface_type_t) { v(p).requiredInterfaceType = kind(t) }
public func nw_parameters_get_required_interface_type(_ p: nw_parameters_t) -> nw_interface_type_t { number(v(p).requiredInterfaceType) }
public func nw_parameters_prohibit_interface_type(_ p: nw_parameters_t, _ t: nw_interface_type_t) { v(p).prohibitedInterfaceTypes = (v(p).prohibitedInterfaceTypes ?? []) + [kind(t)] }
public func nw_parameters_clear_prohibited_interface_types(_ p: nw_parameters_t) { v(p).prohibitedInterfaceTypes = nil }
public func nw_parameters_iterate_prohibited_interface_types(_ p: nw_parameters_t, _ f: nw_parameters_iterate_interface_types_block_t) { for t in v(p).prohibitedInterfaceTypes ?? [] where !f(number(t)) { return } }
public func nw_parameters_set_prohibit_expensive(_ p: nw_parameters_t, _ b: Bool) { v(p).prohibitExpensivePaths = b }
public func nw_parameters_get_prohibit_expensive(_ p: nw_parameters_t) -> Bool { v(p).prohibitExpensivePaths }
public func nw_parameters_set_prohibit_constrained(_ p: nw_parameters_t, _ b: Bool) { v(p).prohibitConstrainedPaths = b }
public func nw_parameters_get_prohibit_constrained(_ p: nw_parameters_t) -> Bool { v(p).prohibitConstrainedPaths }
public func nw_parameters_set_allow_ultra_constrained(_ p: nw_parameters_t, _ b: Bool) { v(p).allowUltraConstrainedPaths = b }
public func nw_parameters_get_allow_ultra_constrained(_ p: nw_parameters_t) -> Bool { v(p).allowUltraConstrainedPaths }
public func nw_parameters_set_reuse_local_address(_ p: nw_parameters_t, _ b: Bool) { v(p).allowLocalEndpointReuse = b }
public func nw_parameters_get_reuse_local_address(_ p: nw_parameters_t) -> Bool { v(p).allowLocalEndpointReuse }
public func nw_parameters_set_local_endpoint(_ p: nw_parameters_t, _ e: nw_endpoint_t?) { v(p).requiredLocalEndpoint = e.map { v($0) } }
public func nw_parameters_copy_local_endpoint(_ p: nw_parameters_t) -> nw_endpoint_t? { v(p).requiredLocalEndpoint.map { CEndpoint($0) } }
public func nw_parameters_set_include_peer_to_peer(_ p: nw_parameters_t, _ b: Bool) { v(p).includePeerToPeer = b }
public func nw_parameters_get_include_peer_to_peer(_ p: nw_parameters_t) -> Bool { v(p).includePeerToPeer }
public func nw_parameters_set_fast_open_enabled(_ p: nw_parameters_t, _ b: Bool) { v(p).allowFastOpen = b }
public func nw_parameters_get_fast_open_enabled(_ p: nw_parameters_t) -> Bool { v(p).allowFastOpen }
public func nw_parameters_set_local_only(_ p: nw_parameters_t, _ b: Bool) { v(p).acceptLocalOnly = b }
public func nw_parameters_get_local_only(_ p: nw_parameters_t) -> Bool { v(p).acceptLocalOnly }
public func nw_parameters_set_prefer_no_proxy(_ p: nw_parameters_t, _ b: Bool) { v(p).preferNoProxies = b }
public func nw_parameters_get_prefer_no_proxy(_ p: nw_parameters_t) -> Bool { v(p).preferNoProxies }
public func nw_parameters_set_requires_dnssec_validation(_ p: nw_parameters_t, _ b: Bool) { v(p).requiresDNSSECValidation = b }
public func nw_parameters_requires_dnssec_validation(_ p: nw_parameters_t) -> Bool { v(p).requiresDNSSECValidation }
public func nw_parameters_set_attribution(_ p: nw_parameters_t, _ a: nw_parameters_attribution_t) { v(p).attribution = a == .user ? .user : .developer }
public func nw_parameters_get_attribution(_ p: nw_parameters_t) -> nw_parameters_attribution_t { v(p).attribution == .user ? .user : .developer }
public func nw_parameters_set_service_class(_ p: nw_parameters_t, _ s: nw_service_class_t) { v(p).serviceClass = kind(s) }
public func nw_parameters_get_service_class(_ p: nw_parameters_t) -> nw_service_class_t { number(v(p).serviceClass) }
public func nw_parameters_set_multipath_service(_ p: nw_parameters_t, _ s: nw_multipath_service_t) { v(p).multipathServiceType = s == nw_multipath_service_handover ? .handover : s == nw_multipath_service_interactive ? .interactive : s == nw_multipath_service_aggregate ? .aggregate : .disabled }
public func nw_parameters_get_multipath_service(_ p: nw_parameters_t) -> nw_multipath_service_t { switch v(p).multipathServiceType { case .disabled: nw_multipath_service_disabled; case .handover: nw_multipath_service_handover; case .interactive: nw_multipath_service_interactive; case .aggregate: nw_multipath_service_aggregate } }
public func nw_parameters_set_expired_dns_behavior(_ p: nw_parameters_t, _ b: nw_parameters_expired_dns_behavior_t) { v(p).expiredDNSBehavior = b == nw_parameters_expired_dns_behavior_allow ? .allow : b == nw_parameters_expired_dns_behavior_prohibit ? .prohibit : b == nw_parameters_expired_dns_behavior_persistent ? .persistent : .systemDefault }
public func nw_parameters_get_expired_dns_behavior(_ p: nw_parameters_t) -> nw_parameters_expired_dns_behavior_t { switch v(p).expiredDNSBehavior { case .systemDefault: nw_parameters_expired_dns_behavior_default; case .allow: nw_parameters_expired_dns_behavior_allow; case .prohibit: nw_parameters_expired_dns_behavior_prohibit; case .persistent: nw_parameters_expired_dns_behavior_persistent } }

public func nw_protocol_stack_prepend_application_protocol(_ s: nw_protocol_stack_t, _ o: nw_protocol_options_t) { v(s).applicationProtocols.insert(own(o), at: 0) }
public func nw_protocol_stack_clear_application_protocols(_ s: nw_protocol_stack_t) { v(s).applicationProtocols = [] }
public func nw_protocol_stack_iterate_application_protocols(_ s: nw_protocol_stack_t, _ f: nw_protocol_stack_iterate_protocols_block_t) { for o in v(s).applicationProtocols { f(COptions(o)) } }
public func nw_protocol_stack_copy_transport_protocol(_ s: nw_protocol_stack_t) -> nw_protocol_options_t? { v(s).transportProtocol.map { COptions($0) } }
public func nw_protocol_stack_set_transport_protocol(_ s: nw_protocol_stack_t, _ o: nw_protocol_options_t) { v(s).transportProtocol = own(o) }
public func nw_protocol_stack_copy_internet_protocol(_ s: nw_protocol_stack_t) -> nw_protocol_options_t? { v(s).internetProtocol.map { COptions($0) } }
public func nw_protocol_copy_ip_definition() -> nw_protocol_definition_t { CDefinition(NWProtocolIP.definition) }
public func nw_protocol_copy_tcp_definition() -> nw_protocol_definition_t { CDefinition(NWProtocolTCP.definition) }
public func nw_protocol_copy_udp_definition() -> nw_protocol_definition_t { CDefinition(NWProtocolUDP.definition) }
public func nw_protocol_copy_tls_definition() -> nw_protocol_definition_t { CDefinition(NWProtocolTLS.definition) }
public func nw_protocol_copy_ws_definition() -> nw_protocol_definition_t { CDefinition(NWProtocolWebSocket.definition) }
public func nw_protocol_copy_quic_definition() -> nw_protocol_definition_t { CDefinition(NWProtocolQUIC.definition) }
public func nw_protocol_definition_is_equal(_ a: nw_protocol_definition_t, _ b: nw_protocol_definition_t) -> Bool { v(a) == v(b) }
public func nw_protocol_options_copy_definition(_ o: nw_protocol_options_t) -> nw_protocol_definition_t { CDefinition(definition(own(o, NWProtocolOptions.self))) }
public func nw_protocol_options_is_quic(_ o: nw_protocol_options_t) -> Bool { own(o, NWProtocolOptions.self) is NWProtocolQUIC.Options }
public func nw_protocol_metadata_copy_definition(_ m: nw_protocol_metadata_t) -> nw_protocol_definition_t { CDefinition(definition(own(m, NWProtocolMetadata.self))) }
public func nw_protocol_metadata_is_ip(_ m: nw_protocol_metadata_t) -> Bool { isOf(own(m), NWProtocolIP.definition) }
public func nw_protocol_metadata_is_tcp(_ m: nw_protocol_metadata_t) -> Bool { isOf(own(m), NWProtocolTCP.definition) }
public func nw_protocol_metadata_is_udp(_ m: nw_protocol_metadata_t) -> Bool { isOf(own(m), NWProtocolUDP.definition) }
public func nw_protocol_metadata_is_tls(_ m: nw_protocol_metadata_t) -> Bool { isOf(own(m), NWProtocolTLS.definition) }
public func nw_protocol_metadata_is_ws(_ m: nw_protocol_metadata_t) -> Bool { isOf(own(m), NWProtocolWebSocket.definition) }
public func nw_protocol_metadata_is_quic(_ m: nw_protocol_metadata_t) -> Bool { isOf(own(m), NWProtocolQUIC.definition) }
public func nw_protocol_metadata_is_framer_message(_ m: nw_protocol_metadata_t) -> Bool { own(m, NWProtocolMetadata.self) is NWProtocolFramer.Message }

public func nw_ip_create_metadata() -> nw_protocol_metadata_t { CMetadata(NWProtocolIP.Metadata()) }
public func nw_ip_metadata_set_ecn_flag(_ m: nw_protocol_metadata_t, _ f: nw_ip_ecn_flag_t) { own(m, NWProtocolIP.Metadata.self).ecn = f == nw_ip_ecn_flag_ect_0 ? .ect0 : f == nw_ip_ecn_flag_ect_1 ? .ect1 : f == nw_ip_ecn_flag_ce ? .ce : .nonECT }
public func nw_ip_metadata_get_ecn_flag(_ m: nw_protocol_metadata_t) -> nw_ip_ecn_flag_t { switch own(m, NWProtocolIP.Metadata.self).ecn { case .nonECT: nw_ip_ecn_flag_non_ect; case .ect0: nw_ip_ecn_flag_ect_0; case .ect1: nw_ip_ecn_flag_ect_1; case .ce: nw_ip_ecn_flag_ce } }
public func nw_ip_metadata_set_service_class(_ m: nw_protocol_metadata_t, _ s: nw_service_class_t) { own(m, NWProtocolIP.Metadata.self).serviceClass = kind(s) }
public func nw_ip_metadata_get_service_class(_ m: nw_protocol_metadata_t) -> nw_service_class_t { number(own(m, NWProtocolIP.Metadata.self).serviceClass) }
public func nw_ip_metadata_get_receive_time(_ m: nw_protocol_metadata_t) -> UInt64 { own(m, NWProtocolIP.Metadata.self).receiveTime }
public func nw_ip_options_set_version(_ o: nw_protocol_options_t, _ n: nw_ip_version_t) { own(o, NWProtocolIP.Options.self).version = n == nw_ip_version_4 ? .v4 : n == nw_ip_version_6 ? .v6 : .any }
public func nw_ip_options_set_hop_limit(_ o: nw_protocol_options_t, _ n: UInt8) { own(o, NWProtocolIP.Options.self).hopLimit = n }
public func nw_ip_options_set_use_minimum_mtu(_ o: nw_protocol_options_t, _ b: Bool) { own(o, NWProtocolIP.Options.self).useMinimumMTU = b }
public func nw_ip_options_set_disable_fragmentation(_ o: nw_protocol_options_t, _ b: Bool) { own(o, NWProtocolIP.Options.self).disableFragmentation = b }
public func nw_ip_options_set_calculate_receive_time(_ o: nw_protocol_options_t, _ b: Bool) { own(o, NWProtocolIP.Options.self).shouldCalculateReceiveTime = b }
public func nw_ip_options_set_disable_multicast_loopback(_ o: nw_protocol_options_t, _ b: Bool) { own(o, NWProtocolIP.Options.self).disableMulticastLoopback = b }
public func nw_ip_options_set_local_address_preference(_ o: nw_protocol_options_t, _ p: nw_ip_local_address_preference_t) { own(o, NWProtocolIP.Options.self).localAddressPreference = p == nw_ip_local_address_preference_temporary ? .temporary : p == nw_ip_local_address_preference_stable ? .stable : .default }
public func nw_udp_create_options() -> nw_protocol_options_t { COptions(NWProtocolUDP.Options()) }
public func nw_udp_create_metadata() -> nw_protocol_metadata_t { CMetadata(NWProtocolUDP.Metadata()) }
public func nw_udp_options_set_prefer_no_checksum(_ o: nw_protocol_options_t, _ b: Bool) { own(o, NWProtocolUDP.Options.self).preferNoChecksum = b }
public func nw_tcp_create_options() -> nw_protocol_options_t { COptions(NWProtocolTCP.Options()) }
private func tcp(_ o: nw_protocol_options_t) -> NWProtocolTCP.Options { own(o) }
public func nw_tcp_options_set_no_delay(_ o: nw_protocol_options_t, _ b: Bool) { tcp(o).noDelay = b }
public func nw_tcp_options_set_no_push(_ o: nw_protocol_options_t, _ b: Bool) { tcp(o).noPush = b }
public func nw_tcp_options_set_no_options(_ o: nw_protocol_options_t, _ b: Bool) { tcp(o).noOptions = b }
public func nw_tcp_options_set_enable_keepalive(_ o: nw_protocol_options_t, _ b: Bool) { tcp(o).enableKeepalive = b }
public func nw_tcp_options_set_keepalive_count(_ o: nw_protocol_options_t, _ n: UInt32) { tcp(o).keepaliveCount = Int(n) }
public func nw_tcp_options_set_keepalive_idle_time(_ o: nw_protocol_options_t, _ n: UInt32) { tcp(o).keepaliveIdle = Int(n) }
public func nw_tcp_options_set_keepalive_interval(_ o: nw_protocol_options_t, _ n: UInt32) { tcp(o).keepaliveInterval = Int(n) }
public func nw_tcp_options_set_maximum_segment_size(_ o: nw_protocol_options_t, _ n: UInt32) { tcp(o).maximumSegmentSize = Int(n) }
public func nw_tcp_options_set_connection_timeout(_ o: nw_protocol_options_t, _ n: UInt32) { tcp(o).connectionTimeout = Int(n) }
public func nw_tcp_options_set_persist_timeout(_ o: nw_protocol_options_t, _ n: UInt32) { tcp(o).persistTimeout = Int(n) }
public func nw_tcp_options_set_retransmit_connection_drop_time(_ o: nw_protocol_options_t, _ n: UInt32) { tcp(o).connectionDropTime = Int(n) }
public func nw_tcp_options_set_retransmit_fin_drop(_ o: nw_protocol_options_t, _ b: Bool) { tcp(o).retransmitFinDrop = b }
public func nw_tcp_options_set_disable_ack_stretching(_ o: nw_protocol_options_t, _ b: Bool) { tcp(o).disableAckStretching = b }
public func nw_tcp_options_set_enable_fast_open(_ o: nw_protocol_options_t, _ b: Bool) { tcp(o).enableFastOpen = b }
public func nw_tcp_options_set_disable_ecn(_ o: nw_protocol_options_t, _ b: Bool) { tcp(o).disableECN = b }
public func nw_tcp_options_set_multipath_force_version(_ o: nw_protocol_options_t, _ n: nw_multipath_version_t) { tcp(o).multipathForceVersion = n == nw_multipath_version_0 ? .version0 : n == nw_multipath_version_1 ? .version1 : .unspecified }
public func nw_tcp_get_available_receive_buffer(_ m: nw_protocol_metadata_t) -> UInt32 { own(m, NWProtocolTCP.Metadata.self).availableReceiveBuffer }
public func nw_tcp_get_available_send_buffer(_ m: nw_protocol_metadata_t) -> UInt32 { own(m, NWProtocolTCP.Metadata.self).availableSendBuffer }
public func nw_tcp_set_max_pacing_rate(_ m: nw_protocol_metadata_t, _ n: UInt64) -> Int32 { own(m, NWProtocolTCP.Metadata.self).setMaximumPacingRateBytesPerSecond(n); return 0 }
public func nw_tls_create_options() -> nw_protocol_options_t { COptions(NWProtocolTLS.Options()) }
public func nw_tls_copy_sec_protocol_options(_ o: nw_protocol_options_t) -> sec_protocol_options_t { own(o, NWProtocolTLS.Options.self).securityProtocolOptions }
public func nw_tls_copy_sec_protocol_metadata(_ m: nw_protocol_metadata_t) -> sec_protocol_metadata_t { own(m, NWProtocolTLS.Metadata.self).securityProtocolMetadata }

private func quic(_ o: nw_protocol_options_t) -> NWProtocolQUIC.Options { own(o) }
private func quic(_ m: nw_protocol_metadata_t) -> NWProtocolQUIC.Metadata { own(m) }
public func nw_quic_create_options() -> nw_protocol_options_t { COptions(NWProtocolQUIC.Options()) }
public func nw_quic_add_tls_application_protocol(_ o: nw_protocol_options_t, _ p: UnsafePointer<CChar>) { quic(o).alpn.append(text(p)) }
public func nw_quic_copy_sec_protocol_options(_ o: nw_protocol_options_t) -> sec_protocol_options_t { quic(o).securityProtocolOptions }
public func nw_quic_copy_sec_protocol_metadata(_ m: nw_protocol_metadata_t) -> sec_protocol_metadata_t { quic(m).securityProtocolMetadata }
public func nw_quic_set_idle_timeout(_ o: nw_protocol_options_t, _ n: UInt32) { quic(o).idleTimeout = Int(n) }
public func nw_quic_get_idle_timeout(_ o: nw_protocol_options_t) -> UInt32 { UInt32(quic(o).idleTimeout) }
public func nw_quic_set_initial_max_data(_ o: nw_protocol_options_t, _ n: UInt64) { quic(o).most.data = n }
public func nw_quic_get_initial_max_data(_ o: nw_protocol_options_t) -> UInt64 { quic(o).most.data }
public func nw_quic_set_initial_max_stream_data_bidirectional_local(_ o: nw_protocol_options_t, _ n: UInt64) { quic(o).most.local = n }
public func nw_quic_get_initial_max_stream_data_bidirectional_local(_ o: nw_protocol_options_t) -> UInt64 { quic(o).most.local }
public func nw_quic_set_initial_max_stream_data_bidirectional_remote(_ o: nw_protocol_options_t, _ n: UInt64) { quic(o).most.remote = n }
public func nw_quic_get_initial_max_stream_data_bidirectional_remote(_ o: nw_protocol_options_t) -> UInt64 { quic(o).most.remote }
public func nw_quic_set_initial_max_stream_data_unidirectional(_ o: nw_protocol_options_t, _ n: UInt64) { quic(o).most.one = n }
public func nw_quic_get_initial_max_stream_data_unidirectional(_ o: nw_protocol_options_t) -> UInt64 { quic(o).most.one }
public func nw_quic_set_initial_max_streams_bidirectional(_ o: nw_protocol_options_t, _ n: UInt64) { quic(o).most.both = n }
public func nw_quic_get_initial_max_streams_bidirectional(_ o: nw_protocol_options_t) -> UInt64 { quic(o).most.both }
public func nw_quic_set_initial_max_streams_unidirectional(_ o: nw_protocol_options_t, _ n: UInt64) { quic(o).most.single = n }
public func nw_quic_get_initial_max_streams_unidirectional(_ o: nw_protocol_options_t) -> UInt64 { quic(o).most.single }
public func nw_quic_set_max_datagram_frame_size(_ o: nw_protocol_options_t, _ n: UInt16) { quic(o).maxDatagramFrameSize = Int(n) }
public func nw_quic_get_max_datagram_frame_size(_ o: nw_protocol_options_t) -> UInt16 { UInt16(quic(o).maxDatagramFrameSize) }
public func nw_quic_set_max_udp_payload_size(_ o: nw_protocol_options_t, _ n: UInt16) { quic(o).maxUDPPayloadSize = Int(n) }
public func nw_quic_get_max_udp_payload_size(_ o: nw_protocol_options_t) -> UInt16 { UInt16(quic(o).maxUDPPayloadSize) }
public func nw_quic_set_stream_is_datagram(_ o: nw_protocol_options_t, _ b: Bool) { quic(o).isDatagram = b }
public func nw_quic_get_stream_is_datagram(_ o: nw_protocol_options_t) -> Bool { quic(o).isDatagram }
public func nw_quic_set_stream_is_unidirectional(_ o: nw_protocol_options_t, _ b: Bool) { quic(o).direction = b ? .unidirectional : .bidirectional }
public func nw_quic_get_stream_is_unidirectional(_ o: nw_protocol_options_t) -> Bool { quic(o).direction == .unidirectional }
public func nw_quic_get_application_error(_ m: nw_protocol_metadata_t) -> UInt64 { quic(m).applicationError.code }
public func nw_quic_get_application_error_reason(_ m: nw_protocol_metadata_t) -> UnsafePointer<CChar>? { quic(m).applicationError.reason.map { (m as! CMetadata).text($0) } }
public func nw_quic_set_application_error(_ m: nw_protocol_metadata_t, _ n: UInt64, _ why: UnsafePointer<CChar>?) { quic(m).applicationError = .init(code: n, reason: why.map(text)) }
public func nw_quic_get_keepalive_interval(_ m: nw_protocol_metadata_t) -> UInt16 { switch quic(m).keepAlive { case .off: 0; case .on: UInt16(NW_QUIC_CONNECTION_DEFAULT_KEEPALIVE); case .seconds(let n): UInt16(n) } }
public func nw_quic_set_keepalive_interval(_ m: nw_protocol_metadata_t, _ n: UInt16) { quic(m).keepAlive = n == 0 ? .off : .seconds(Int(n)) }
public func nw_quic_get_local_max_streams_bidirectional(_ m: nw_protocol_metadata_t) -> UInt64 { UInt64(quic(m).localMaxStreamsBidirectional) }
public func nw_quic_set_local_max_streams_bidirectional(_ m: nw_protocol_metadata_t, _ n: UInt64) { quic(m).localMaxStreamsBidirectional = Int(n) }
public func nw_quic_get_local_max_streams_unidirectional(_ m: nw_protocol_metadata_t) -> UInt64 { UInt64(quic(m).localMaxStreamsUnidirectional) }
public func nw_quic_set_local_max_streams_unidirectional(_ m: nw_protocol_metadata_t, _ n: UInt64) { quic(m).localMaxStreamsUnidirectional = Int(n) }
public func nw_quic_get_remote_idle_timeout(_ m: nw_protocol_metadata_t) -> UInt64 { UInt64(quic(m).remoteIdleTimeout) }
public func nw_quic_get_remote_max_streams_bidirectional(_ m: nw_protocol_metadata_t) -> UInt64 { UInt64(quic(m).remoteMaxStreamsBidirectional) }
public func nw_quic_get_remote_max_streams_unidirectional(_ m: nw_protocol_metadata_t) -> UInt64 { UInt64(quic(m).remoteMaxStreamsUnidirectional) }
public func nw_quic_get_stream_application_error(_ m: nw_protocol_metadata_t) -> UInt64 { quic(m).streamApplicationErrorCode }
public func nw_quic_set_stream_application_error(_ m: nw_protocol_metadata_t, _ n: UInt64) { quic(m).streamApplicationErrorCode = n }
public func nw_quic_get_stream_id(_ m: nw_protocol_metadata_t) -> UInt64 { quic(m).streamIdentifier }
public func nw_quic_get_stream_type(_ m: nw_protocol_metadata_t) -> UInt8 { UInt8((quic(m).streamIdentifier & 2 == 0 ? nw_quic_stream_type_bidirectional : nw_quic_stream_type_unidirectional).rawValue) }
public func nw_quic_get_stream_usable_datagram_frame_size(_ m: nw_protocol_metadata_t) -> UInt16 { UInt16(quic(m).usableDatagramFrameSize) }

private func ws(_ o: nw_protocol_options_t) -> NWProtocolWebSocket.Options { own(o) }
private func ws(_ m: nw_protocol_metadata_t) -> NWProtocolWebSocket.Metadata { own(m) }
public func nw_ws_create_options(_ n: nw_ws_version_t) -> nw_protocol_options_t { COptions(NWProtocolWebSocket.Options()) }
public func nw_ws_options_add_additional_header(_ o: nw_protocol_options_t, _ n: UnsafePointer<CChar>, _ w: UnsafePointer<CChar>) { ws(o).headers.append((text(n), text(w))) }
public func nw_ws_options_add_subprotocol(_ o: nw_protocol_options_t, _ p: UnsafePointer<CChar>) { ws(o).protocols.append(text(p)) }
public func nw_ws_options_set_auto_reply_ping(_ o: nw_protocol_options_t, _ b: Bool) { ws(o).autoReplyPing = b }
public func nw_ws_options_set_skip_handshake(_ o: nw_protocol_options_t, _ b: Bool) { ws(o).skipHandshake = b }
public func nw_ws_options_set_maximum_message_size(_ o: nw_protocol_options_t, _ n: Int) { ws(o).maximumMessageSize = n }
public func nw_ws_options_set_client_request_handler(_ o: nw_protocol_options_t, _ q: DispatchQueue, _ f: @escaping nw_ws_client_request_handler_t) { ws(o).setClientRequestHandler(q) { p, h in (f(CRequest((p, h))) as! CResponse).v } }
public func nw_ws_request_enumerate_subprotocols(_ r: nw_ws_request_t, _ f: (UnsafePointer<CChar>) -> Bool) -> Bool { (r as! CRequest).v.protocols.allSatisfy { $0.withCString(f) } }
public func nw_ws_request_enumerate_additional_headers(_ r: nw_ws_request_t, _ f: (UnsafePointer<CChar>, UnsafePointer<CChar>) -> Bool) -> Bool { (r as! CRequest).v.headers.allSatisfy { h in h.name.withCString { n in h.value.withCString { f(n, $0) } } } }
public func nw_ws_response_create(_ s: nw_ws_response_status_t, _ p: UnsafePointer<CChar>?) -> nw_ws_response_t { CResponse(.init(status: s == nw_ws_response_status_accept ? .accept : .reject, subprotocol: p.map(text), additionalHeaders: [])) }
public func nw_ws_response_get_status(_ r: nw_ws_response_t?) -> nw_ws_response_status_t { switch (r as? CResponse)?.v.status { case .accept?: nw_ws_response_status_accept; case .reject?: nw_ws_response_status_reject; case nil: nw_ws_response_status_invalid } }
public func nw_ws_response_get_selected_subprotocol(_ r: nw_ws_response_t) -> UnsafePointer<CChar>? { let r = r as! CResponse; return r.v.subprotocol.map { r.text($0) } }
public func nw_ws_response_add_additional_header(_ r: nw_ws_response_t, _ n: UnsafePointer<CChar>, _ w: UnsafePointer<CChar>) { let r = r as! CResponse; r.v = .init(status: r.v.status, subprotocol: r.v.subprotocol, additionalHeaders: (r.v.additionalHeaders ?? []) + [(text(n), text(w))]) }
public func nw_ws_response_enumerate_additional_headers(_ r: nw_ws_response_t, _ f: (UnsafePointer<CChar>, UnsafePointer<CChar>) -> Bool) -> Bool { ((r as! CResponse).v.additionalHeaders ?? []).allSatisfy { h in h.name.withCString { n in h.value.withCString { f(n, $0) } } } }
public func nw_ws_create_metadata(_ o: nw_ws_opcode_t) -> nw_protocol_metadata_t { CMetadata(NWProtocolWebSocket.Metadata(opcode: .init(rawValue: Int(o.rawValue)) ?? .cont)) }
public func nw_ws_metadata_get_opcode(_ m: nw_protocol_metadata_t) -> nw_ws_opcode_t { nw_ws_opcode_t(Int32(ws(m).opcode.rawValue)) }
public func nw_ws_metadata_get_close_code(_ m: nw_protocol_metadata_t) -> nw_ws_close_code_t { nw_ws_close_code_t(UInt32(ws(m).closeCode.number)) }
public func nw_ws_metadata_set_close_code(_ m: nw_protocol_metadata_t, _ n: nw_ws_close_code_t) { ws(m).closeCode = .init(UInt16(truncatingIfNeeded: n.rawValue)) }
public func nw_ws_metadata_set_pong_handler(_ m: nw_protocol_metadata_t, _ q: DispatchQueue, _ f: @escaping nw_ws_pong_handler_t) { ws(m).setPongHandler(q) { f(c($0)) } }
public func nw_ws_metadata_copy_server_response(_ m: nw_protocol_metadata_t) -> nw_ws_response_t { CResponse(.init(status: .accept, subprotocol: ws(m).selectedSubprotocol, additionalHeaders: ws(m).additionalServerHeaders?.map { (name: $0.0, value: $0.1) })) }

// MARK: Going about it

private func number(_ s: NWConnection.State) -> (nw_connection_state_t, nw_error_t?) { switch s { case .setup: (nw_connection_state_invalid, nil); case .waiting(let e): (nw_connection_state_waiting, c(e)); case .preparing: (nw_connection_state_preparing, nil); case .ready: (nw_connection_state_ready, nil); case .failed(let e): (nw_connection_state_failed, c(e)); case .cancelled: (nw_connection_state_cancelled, nil) } }
public func nw_connection_create(_ e: nw_endpoint_t, _ p: nw_parameters_t) -> nw_connection_t { CConnection(NWConnection(to: v(e), using: v(p))) }
public func nw_connection_copy_endpoint(_ o: nw_connection_t) -> nw_endpoint_t { (o as! CConnection).to }
public func nw_connection_copy_parameters(_ o: nw_connection_t) -> nw_parameters_t { (o as! CConnection).using }
public func nw_connection_set_queue(_ o: nw_connection_t, _ q: DispatchQueue) { (o as! CConnection).queue = q }
public func nw_connection_set_state_changed_handler(_ o: nw_connection_t, _ f: nw_connection_state_changed_handler_t?) { v(o).stateUpdateHandler = f.map { f in { let (n, e) = number($0); f(n, e) } } }
public func nw_connection_set_viability_changed_handler(_ o: nw_connection_t, _ f: nw_connection_boolean_event_handler_t?) { v(o).viabilityUpdateHandler = f.map { f in { f($0) } } }
public func nw_connection_set_better_path_available_handler(_ o: nw_connection_t, _ f: nw_connection_boolean_event_handler_t?) { v(o).betterPathUpdateHandler = f.map { f in { f($0) } } }
public func nw_connection_set_path_changed_handler(_ o: nw_connection_t, _ f: nw_connection_path_event_handler_t?) { v(o).pathUpdateHandler = f.map { f in { f(CPath($0)) } } }
public func nw_connection_start(_ o: nw_connection_t) { v(o).start(queue: (o as! CConnection).queue!) }
public func nw_connection_restart(_ o: nw_connection_t) { v(o).restart() }
public func nw_connection_cancel(_ o: nw_connection_t) { v(o).cancel() }
public func nw_connection_force_cancel(_ o: nw_connection_t) { v(o).forceCancel() }
public func nw_connection_cancel_current_endpoint(_ o: nw_connection_t) { v(o).cancelCurrentEndpoint() }
public func nw_connection_batch(_ o: nw_connection_t, _ f: () -> Void) { v(o).batch(f) }
public func nw_connection_receive(_ o: nw_connection_t, _ least: UInt32, _ most: UInt32, _ f: @escaping nw_connection_receive_completion_t) { v(o).receive(minimumIncompleteLength: Int(least), maximumLength: Int(most)) { f(c($0), $1.map { CContext($0) }, $2, c($3)) } }
public func nw_connection_receive_message(_ o: nw_connection_t, _ f: @escaping nw_connection_receive_completion_t) { v(o).receiveMessage { f(c($0), $1.map { CContext($0) }, $2, c($3)) } }
public func nw_connection_send(_ o: nw_connection_t, _ b: dispatch_data_t?, _ x: nw_content_context_t, _ whole: Bool, _ f: @escaping nw_connection_send_completion_t) { v(o).send(content: d(b), contentContext: (x as! CContext).v, isComplete: whole, completion: .contentProcessed { f(c($0)) }) }
public func nw_connection_copy_description(_ o: nw_connection_t) -> UnsafeMutablePointer<CChar> { strdup("\(v(o))") }
public func nw_connection_copy_current_path(_ o: nw_connection_t) -> nw_path_t? { v(o).currentPath.map { CPath($0) } }
public func nw_connection_copy_protocol_metadata(_ o: nw_connection_t, _ k: nw_protocol_definition_t) -> nw_protocol_metadata_t? { v(o).metadata(definition: v(k)).map { CMetadata($0) } }
public func nw_connection_get_maximum_datagram_size(_ o: nw_connection_t) -> UInt32 { UInt32(v(o).maximumDatagramSize) }
public func nw_connection_access_establishment_report(_ o: nw_connection_t, _ q: DispatchQueue, _ f: @escaping nw_establishment_report_access_block_t) { v(o).requestEstablishmentReport(queue: q) { f($0.map { CReport($0) }) } }
public func nw_connection_create_new_data_transfer_report(_ o: nw_connection_t) -> nw_data_transfer_report_t { CTransfer(v(o).startDataTransferReport()) }

private func context(_ x: nw_content_context_t) -> CContext { x as! CContext }
public func nw_content_context_create(_ n: UnsafePointer<CChar>) -> nw_content_context_t { CContext(text(n)) }
public func nw_content_context_get_identifier(_ x: nw_content_context_t) -> UnsafePointer<CChar> { UnsafePointer(context(x).identifier) }
public func nw_content_context_get_is_final(_ x: nw_content_context_t) -> Bool { context(x).isFinal }
public func nw_content_context_set_is_final(_ x: nw_content_context_t, _ b: Bool) { context(x).set { $0.isFinal = b } }
public func nw_content_context_get_expiration_milliseconds(_ x: nw_content_context_t) -> UInt64 { context(x).expiration }
public func nw_content_context_set_expiration_milliseconds(_ x: nw_content_context_t, _ n: UInt64) { context(x).set { $0.expiration = n } }
public func nw_content_context_get_relative_priority(_ x: nw_content_context_t) -> Double { context(x).priority }
public func nw_content_context_set_relative_priority(_ x: nw_content_context_t, _ n: Double) { context(x).set { $0.priority = n } }
public func nw_content_context_copy_antecedent(_ x: nw_content_context_t) -> nw_content_context_t? { context(x).antecedent }
public func nw_content_context_set_antecedent(_ x: nw_content_context_t, _ a: nw_content_context_t?) { context(x).set { $0.antecedent = a.map(context) } }
public func nw_content_context_set_metadata_for_protocol(_ x: nw_content_context_t, _ m: nw_protocol_metadata_t) { let m = m as! CMetadata, k = definition(m.v); context(x).set { $0.metadata.removeAll { isOf($0.v, k) }; $0.metadata.append(m) } }
public func nw_content_context_copy_protocol_metadata(_ x: nw_content_context_t, _ k: nw_protocol_definition_t) -> nw_protocol_metadata_t? { context(x).metadata.first { isOf($0.v, v(k)) } }
public func nw_content_context_foreach_protocol_metadata(_ x: nw_content_context_t, _ f: @escaping (nw_protocol_definition_t, nw_protocol_metadata_t) -> Void) { for m in context(x).metadata { f(CDefinition(definition(m.v)), m) } }

public func nw_establishment_report_get_duration_milliseconds(_ r: nw_establishment_report_t) -> UInt64 { ms(v(r).duration) }
public func nw_establishment_report_get_attempt_started_after_milliseconds(_ r: nw_establishment_report_t) -> UInt64 { ms(v(r).attemptStartedAfterInterval) }
public func nw_establishment_report_get_previous_attempt_count(_ r: nw_establishment_report_t) -> UInt32 { UInt32(v(r).previousAttemptCount) }
public func nw_establishment_report_get_used_proxy(_ r: nw_establishment_report_t) -> Bool { v(r).usedProxy }
public func nw_establishment_report_get_proxy_configured(_ r: nw_establishment_report_t) -> Bool { v(r).proxyConfigured }
public func nw_establishment_report_copy_proxy_endpoint(_ r: nw_establishment_report_t) -> nw_endpoint_t? { v(r).proxyEndpoint.map { CEndpoint($0) } }
public func nw_establishment_report_enumerate_protocols(_ r: nw_establishment_report_t, _ f: (nw_protocol_definition_t, UInt64, UInt64) -> Bool) { for h in v(r).handshakes where !f(CDefinition(h.definition), ms(h.handshakeDuration), ms(h.handshakeRTT)) { return } }
public func nw_establishment_report_enumerate_resolution_reports(_ r: nw_establishment_report_t, _ f: (nw_resolution_report_t) -> Bool) { for s in v(r).resolutions where !f(CResolution(s)) { return } }
public func nw_establishment_report_enumerate_resolutions(_ r: nw_establishment_report_t, _ f: (nw_report_resolution_source_t, UInt64, UInt32, nw_endpoint_t, nw_endpoint_t) -> Bool) { for s in v(r).resolutions where !f(source(s), ms(s.duration), UInt32(s.endpointCount), CEndpoint(s.successfulEndpoint), CEndpoint(s.preferredEndpoint)) { return } }
private func source(_ s: NWConnection.EstablishmentReport.Resolution) -> nw_report_resolution_source_t { switch s.source { case .query: nw_report_resolution_source_query; case .cache: nw_report_resolution_source_cache; case .expiredCache: nw_report_resolution_source_expired_cache } }
public func nw_resolution_report_get_source(_ r: nw_resolution_report_t) -> nw_report_resolution_source_t { source(v(r)) }
public func nw_resolution_report_get_milliseconds(_ r: nw_resolution_report_t) -> UInt64 { ms(v(r).duration) }
public func nw_resolution_report_get_endpoint_count(_ r: nw_resolution_report_t) -> UInt32 { UInt32(v(r).endpointCount) }
public func nw_resolution_report_copy_successful_endpoint(_ r: nw_resolution_report_t) -> nw_endpoint_t { CEndpoint(v(r).successfulEndpoint) }
public func nw_resolution_report_copy_preferred_endpoint(_ r: nw_resolution_report_t) -> nw_endpoint_t { CEndpoint(v(r).preferredEndpoint) }
public func nw_resolution_report_get_protocol(_ r: nw_resolution_report_t) -> nw_report_resolution_protocol_t { switch v(r).dnsProtocol { case .unknown: nw_report_resolution_protocol_unknown; case .udp: nw_report_resolution_protocol_udp; case .tcp: nw_report_resolution_protocol_tcp; case .tls: nw_report_resolution_protocol_tls; case .https: nw_report_resolution_protocol_https } }
public func nw_data_transfer_report_get_state(_ r: nw_data_transfer_report_t) -> nw_data_transfer_report_state_t { (r as! CTransfer).done == nil ? nw_data_transfer_report_state_collecting : nw_data_transfer_report_state_collected }
public func nw_data_transfer_report_collect(_ r: nw_data_transfer_report_t, _ q: DispatchQueue, _ f: @escaping nw_data_transfer_report_collect_block_t) { let r = r as! CTransfer; r.v.collect(queue: q) { r.done = $0; f(r) } }
public func nw_data_transfer_report_get_duration_milliseconds(_ r: nw_data_transfer_report_t) -> UInt64 { ms((r as! CTransfer).done?.duration ?? 0) }
public func nw_data_transfer_report_get_path_count(_ r: nw_data_transfer_report_t) -> UInt32 { UInt32((r as! CTransfer).done?.pathReports.count ?? 0) }
/// All paths together, or one of them
private func path(_ r: nw_data_transfer_report_t, _ i: UInt32) -> NWConnection.DataTransferReport.PathReport? { let d = (r as! CTransfer).done; return i == NW_ALL_PATHS ? d?.aggregatePathReport : d.flatMap { Int(i) < $0.pathReports.count ? $0.pathReports[Int(i)] : nil } }
public func nw_data_transfer_report_copy_path_interface(_ r: nw_data_transfer_report_t, _ i: UInt32) -> nw_interface_t { CInterface(path(r, i)?.interface ?? .loopback) }
public func nw_data_transfer_report_get_path_radio_type(_ r: nw_data_transfer_report_t, _ i: UInt32) -> nw_interface_radio_type_t { nw_interface_radio_type_unknown }
public func nw_data_transfer_report_get_received_application_byte_count(_ r: nw_data_transfer_report_t, _ i: UInt32) -> UInt64 { path(r, i)?.receivedApplicationByteCount ?? 0 }
public func nw_data_transfer_report_get_sent_application_byte_count(_ r: nw_data_transfer_report_t, _ i: UInt32) -> UInt64 { path(r, i)?.sentApplicationByteCount ?? 0 }
public func nw_data_transfer_report_get_received_ip_packet_count(_ r: nw_data_transfer_report_t, _ i: UInt32) -> UInt64 { path(r, i)?.receivedIPPacketCount ?? 0 }
public func nw_data_transfer_report_get_sent_ip_packet_count(_ r: nw_data_transfer_report_t, _ i: UInt32) -> UInt64 { path(r, i)?.sentIPPacketCount ?? 0 }
public func nw_data_transfer_report_get_received_transport_byte_count(_ r: nw_data_transfer_report_t, _ i: UInt32) -> UInt64 { path(r, i)?.receivedTransportByteCount ?? 0 }
public func nw_data_transfer_report_get_received_transport_duplicate_byte_count(_ r: nw_data_transfer_report_t, _ i: UInt32) -> UInt64 { path(r, i)?.receivedTransportDuplicateByteCount ?? 0 }
public func nw_data_transfer_report_get_received_transport_out_of_order_byte_count(_ r: nw_data_transfer_report_t, _ i: UInt32) -> UInt64 { path(r, i)?.receivedTransportOutOfOrderByteCount ?? 0 }
public func nw_data_transfer_report_get_sent_transport_byte_count(_ r: nw_data_transfer_report_t, _ i: UInt32) -> UInt64 { path(r, i)?.sentTransportByteCount ?? 0 }
public func nw_data_transfer_report_get_sent_transport_retransmitted_byte_count(_ r: nw_data_transfer_report_t, _ i: UInt32) -> UInt64 { path(r, i)?.retransmittedTransportByteCount ?? 0 }
public func nw_data_transfer_report_get_transport_smoothed_rtt_milliseconds(_ r: nw_data_transfer_report_t, _ i: UInt32) -> UInt64 { ms(path(r, i)?.transportSmoothedRTT ?? 0) }
public func nw_data_transfer_report_get_transport_minimum_rtt_milliseconds(_ r: nw_data_transfer_report_t, _ i: UInt32) -> UInt64 { ms(path(r, i)?.transportMinimumRTT ?? 0) }
public func nw_data_transfer_report_get_transport_rtt_variance(_ r: nw_data_transfer_report_t, _ i: UInt32) -> UInt64 { ms(path(r, i)?.transportRTTVariance ?? 0) }

// MARK: Groups

private func number(_ s: NWConnectionGroup.State) -> (nw_connection_group_state_t, nw_error_t?) { switch s { case .setup: (nw_connection_group_state_invalid, nil); case .waiting(let e): (nw_connection_group_state_waiting, c(e)); case .ready: (nw_connection_group_state_ready, nil); case .failed(let e): (nw_connection_group_state_failed, c(e)); case .cancelled: (nw_connection_group_state_cancelled, nil) } }
private func members(_ g: nw_group_descriptor_t) -> CMembers { g as! CMembers }
private func message(_ x: nw_content_context_t) -> NWConnectionGroup.Message { context(x).v as? NWConnectionGroup.Message ?? .default }
public func nw_group_descriptor_create_multicast(_ e: nw_endpoint_t) -> nw_group_descriptor_t { CMembers([v(e)], multiplex: false) }
public func nw_group_descriptor_create_multiplex(_ e: nw_endpoint_t) -> nw_group_descriptor_t { CMembers([v(e)], multiplex: true) }
public func nw_group_descriptor_add_endpoint(_ g: nw_group_descriptor_t, _ e: nw_endpoint_t) -> Bool { let g = members(g); if g.isMultiplex || (try? NWMulticastGroup(for: g.members + [v(e)])) == nil { return false }; g.members.append(v(e)); return true }
public func nw_group_descriptor_enumerate_endpoints(_ g: nw_group_descriptor_t, _ f: (nw_endpoint_t) -> Bool) { for e in members(g).members where !f(CEndpoint(e)) { return } }
public func nw_multicast_group_descriptor_set_specific_source(_ g: nw_group_descriptor_t, _ e: nw_endpoint_t) { members(g).source = v(e) }
public func nw_multicast_group_descriptor_set_disable_unicast_traffic(_ g: nw_group_descriptor_t, _ b: Bool) { members(g).isUnicastDisabled = b }
public func nw_multicast_group_descriptor_get_disable_unicast_traffic(_ g: nw_group_descriptor_t) -> Bool { members(g).isUnicastDisabled }
public func nw_connection_group_create(_ g: nw_group_descriptor_t, _ p: nw_parameters_t) -> nw_connection_group_t {
    let m = members(g), d: any NWGroupDescriptor = m.isMultiplex ? NWMultiplexGroup(to: m.members[0]) : try! NWMulticastGroup(for: m.members, from: m.source, disableUnicast: m.isUnicastDisabled)
    let o = CGroup(NWConnectionGroup(with: d, using: v(p)))
    o.descriptor = g
    return o
}
public func nw_connection_group_copy_descriptor(_ g: nw_connection_group_t) -> nw_group_descriptor_t { (g as! CGroup).descriptor ?? CMembers(v(g).descriptor.members, multiplex: v(g).descriptor is NWMultiplexGroup) }
public func nw_connection_group_copy_parameters(_ g: nw_connection_group_t) -> nw_parameters_t { (g as! CGroup).using }
public func nw_connection_group_set_queue(_ g: nw_connection_group_t, _ q: DispatchQueue) { (g as! CGroup).queue = q }
public func nw_connection_group_set_state_changed_handler(_ g: nw_connection_group_t, _ f: nw_connection_group_state_changed_handler_t?) { v(g).stateUpdateHandler = f.map { f in { let (n, e) = number($0); f(n, e) } } }
public func nw_connection_group_set_new_connection_handler(_ g: nw_connection_group_t, _ f: nw_connection_group_new_connection_handler_t?) { v(g).newConnectionHandler = f.map { f in { f(CConnection($0)) } } }
public func nw_connection_group_set_receive_handler(_ g: nw_connection_group_t, _ most: UInt32, _ rejects: Bool, _ f: nw_connection_group_receive_handler_t?) { v(g).setReceiveHandler(maximumMessageSize: Int(most), rejectOversizedMessages: rejects, handler: f.map { f in { f(c($1), CContext($0), $2) } }) }
public func nw_connection_group_start(_ g: nw_connection_group_t) { v(g).start(queue: (g as! CGroup).queue!) }
public func nw_connection_group_cancel(_ g: nw_connection_group_t) { v(g).cancel() }
public func nw_connection_group_send_message(_ g: nw_connection_group_t, _ b: dispatch_data_t?, _ e: nw_endpoint_t?, _ x: nw_content_context_t, _ f: @escaping nw_connection_group_send_completion_t) { v(g).send(content: d(b), to: e.map { v($0) }, message: message(x)) { f(c($0)) } }
public func nw_connection_group_reply(_ g: nw_connection_group_t, _ came: nw_content_context_t, _ x: nw_content_context_t, _ b: dispatch_data_t?) { message(came).reply(content: d(b), message: message(x)) }
public func nw_connection_group_copy_remote_endpoint_for_message(_ g: nw_connection_group_t, _ x: nw_content_context_t) -> nw_endpoint_t? { message(x).remoteEndpoint.map { CEndpoint($0) } }
public func nw_connection_group_copy_local_endpoint_for_message(_ g: nw_connection_group_t, _ x: nw_content_context_t) -> nw_endpoint_t? { message(x).localEndpoint.map { CEndpoint($0) } }
public func nw_connection_group_copy_path_for_message(_ g: nw_connection_group_t, _ x: nw_content_context_t) -> nw_path_t? { message(x).path.map { CPath($0) } }
public func nw_connection_group_copy_protocol_metadata_for_message(_ g: nw_connection_group_t, _ x: nw_content_context_t, _ k: nw_protocol_definition_t) -> nw_protocol_metadata_t? { message(x).metadata(definition: v(k)).map { CMetadata($0) } }
public func nw_connection_group_copy_protocol_metadata(_ g: nw_connection_group_t, _ k: nw_protocol_definition_t) -> nw_protocol_metadata_t? { v(g).metadata(definition: v(k)).map { CMetadata($0) } }
public func nw_connection_group_extract_connection_for_message(_ g: nw_connection_group_t, _ x: nw_content_context_t) -> nw_connection_t? { message(x).extractConnection().map { CConnection($0) } }
public func nw_connection_group_extract_connection(_ g: nw_connection_group_t, _ e: nw_endpoint_t?, _ o: nw_protocol_options_t?) -> nw_connection_t? { v(g).extract(connectionTo: e.map { v($0) }, using: o.map { own($0) }).map { CConnection($0) } }
public func nw_connection_group_reinsert_extracted_connection(_ g: nw_connection_group_t, _ o: nw_connection_t) -> Bool { v(g).reinsert(connection: v(o)) }

// MARK: Listeners and services

private func number(_ s: NWListener.State) -> (nw_listener_state_t, nw_error_t?) { switch s { case .setup: (nw_listener_state_invalid, nil); case .waiting(let e): (nw_listener_state_waiting, c(e)); case .ready: (nw_listener_state_ready, nil); case .failed(let e): (nw_listener_state_failed, c(e)); case .cancelled: (nw_listener_state_cancelled, nil) } }
public func nw_listener_create(_ p: nw_parameters_t) -> nw_listener_t? { (try? NWListener(using: v(p))).map { CListener($0) } }
public func nw_listener_create_with_port(_ n: UnsafePointer<CChar>, _ p: nw_parameters_t) -> nw_listener_t? { NWEndpoint.Port(text(n)).flatMap { try? NWListener(using: v(p), on: $0) }.map { CListener($0) } }
/// Streams of one that the other side opens: only QUIC has them.
public func nw_listener_create_with_connection(_ o: nw_connection_t, _ p: nw_parameters_t) -> nw_listener_t? { unready("QUIC") }
public func nw_listener_set_queue(_ l: nw_listener_t, _ q: DispatchQueue) { (l as! CListener).queue = q }
public func nw_listener_set_state_changed_handler(_ l: nw_listener_t, _ f: nw_listener_state_changed_handler_t?) { v(l).stateUpdateHandler = f.map { f in { let (n, e) = number($0); f(n, e) } } }
public func nw_listener_set_new_connection_handler(_ l: nw_listener_t, _ f: nw_listener_new_connection_handler_t?) { v(l).newConnectionHandler = f.map { f in { f(CConnection($0)) } } }
public func nw_listener_set_new_connection_group_handler(_ l: nw_listener_t, _ f: nw_listener_new_connection_group_handler_t?) { v(l).newConnectionGroupHandler = f.map { f in { f(CGroup($0)) } } }
public func nw_listener_set_advertised_endpoint_changed_handler(_ l: nw_listener_t, _ f: nw_listener_advertised_endpoint_changed_handler_t?) { v(l).serviceRegistrationUpdateHandler = f.map { f in { switch $0 { case .add(let e): f(CEndpoint(e), true); case .remove(let e): f(CEndpoint(e), false) } } } }
public func nw_listener_get_new_connection_limit(_ l: nw_listener_t) -> UInt32 { UInt32(clamping: v(l).newConnectionLimit) }
public func nw_listener_set_new_connection_limit(_ l: nw_listener_t, _ n: UInt32) { v(l).newConnectionLimit = n == NW_LISTENER_INFINITE_CONNECTION_LIMIT ? NWListener.InfiniteConnectionLimit : Int(n) }
public func nw_listener_get_port(_ l: nw_listener_t) -> UInt16 { v(l).port?.rawValue ?? 0 }
public func nw_listener_set_advertise_descriptor(_ l: nw_listener_t, _ a: nw_advertise_descriptor_t?) { v(l).service = (a as? CAdvertise)?.v }
public func nw_listener_start(_ l: nw_listener_t) { v(l).start(queue: (l as! CListener).queue!) }
public func nw_listener_cancel(_ l: nw_listener_t) { v(l).cancel() }
private func service(_ a: nw_advertise_descriptor_t) -> CAdvertise { a as! CAdvertise }
public func nw_advertise_descriptor_create_bonjour_service(_ n: UnsafePointer<CChar>?, _ t: UnsafePointer<CChar>, _ d: UnsafePointer<CChar>?) -> nw_advertise_descriptor_t? { CAdvertise(.init(name: n.map(text), type: text(t), domain: d.map(text))) }
public func nw_advertise_descriptor_create_application_service(_ n: UnsafePointer<CChar>) -> nw_advertise_descriptor_t { let a = CAdvertise(.init(applicationService: text(n))); a.ofApp = text(n); return a }
public func nw_advertise_descriptor_get_application_service_name(_ a: nw_advertise_descriptor_t) -> UnsafePointer<CChar>? { service(a).ofApp.map { service(a).text($0) } }
public func nw_advertise_descriptor_get_no_auto_rename(_ a: nw_advertise_descriptor_t) -> Bool { service(a).v.noAutoRename }
public func nw_advertise_descriptor_set_no_auto_rename(_ a: nw_advertise_descriptor_t, _ b: Bool) { service(a).v.noAutoRename = b }
public func nw_advertise_descriptor_set_txt_record(_ a: nw_advertise_descriptor_t, _ p: UnsafeRawPointer?, _ n: Int) { service(a).v.txtRecord = p.map { Data(bytes: $0, count: n) } }
public func nw_advertise_descriptor_set_txt_record_object(_ a: nw_advertise_descriptor_t, _ t: nw_txt_record_t?) { service(a).v.txtRecordObject = t.map { record($0).v } }
public func nw_advertise_descriptor_copy_txt_record_object(_ a: nw_advertise_descriptor_t) -> nw_txt_record_t? { (service(a).v.txtRecordObject ?? service(a).v.txtRecord.map { NWTXTRecord($0) }).map { CTXT($0) } }

private func number(_ s: NWBrowser.State) -> (nw_browser_state_t, nw_error_t?) { switch s { case .setup: (nw_browser_state_invalid, nil); case .ready: (nw_browser_state_ready, nil); case .failed(let e): (nw_browser_state_failed, c(e)); case .cancelled: (nw_browser_state_cancelled, nil); case .waiting(let e): (nw_browser_state_waiting, c(e)) } }
private func browse(_ b: nw_browse_descriptor_t) -> CBrowse { b as! CBrowse }
public func nw_browse_descriptor_create_bonjour_service(_ t: UnsafePointer<CChar>, _ d: UnsafePointer<CChar>?) -> nw_browse_descriptor_t { CBrowse(.bonjour(type: text(t), domain: d.map(text))) }
public func nw_browse_descriptor_create_application_service(_ n: UnsafePointer<CChar>) -> nw_browse_descriptor_t { CBrowse(.applicationService(name: text(n))) }
private func asked(_ b: nw_browse_descriptor_t) -> (type: String, domain: String?, withText: Bool)? { switch browse(b).v { case .bonjour(let t, let d): (t, d, false); case .bonjourWithTXTRecord(let t, let d): (t, d, true); case .applicationService: nil } }
public func nw_browse_descriptor_get_bonjour_service_type(_ b: nw_browse_descriptor_t) -> UnsafePointer<CChar> { browse(b).text(asked(b)?.type ?? "") }
public func nw_browse_descriptor_get_bonjour_service_domain(_ b: nw_browse_descriptor_t) -> UnsafePointer<CChar>? { asked(b)?.domain.map { browse(b).text($0) } }
public func nw_browse_descriptor_get_application_service_name(_ b: nw_browse_descriptor_t) -> UnsafePointer<CChar>? { if case .applicationService(let n) = browse(b).v { return browse(b).text(n) }; return nil }
public func nw_browse_descriptor_get_include_txt_record(_ b: nw_browse_descriptor_t) -> Bool { asked(b)?.withText ?? false }
public func nw_browse_descriptor_set_include_txt_record(_ b: nw_browse_descriptor_t, _ yes: Bool) { if let (t, d, _) = asked(b) { browse(b).v = yes ? .bonjourWithTXTRecord(type: t, domain: d) : .bonjour(type: t, domain: d) } }
public func nw_browser_create(_ b: nw_browse_descriptor_t, _ p: nw_parameters_t?) -> nw_browser_t { CBrowser(NWBrowser(for: browse(b).v, using: p.map { v($0) } ?? NWParameters())) }
public func nw_browser_copy_browse_descriptor(_ b: nw_browser_t) -> nw_browse_descriptor_t { (b as! CBrowser).descriptor }
public func nw_browser_copy_parameters(_ b: nw_browser_t) -> nw_parameters_t { (b as! CBrowser).using }
public func nw_browser_set_queue(_ b: nw_browser_t, _ q: DispatchQueue) { (b as! CBrowser).queue = q }
public func nw_browser_set_state_changed_handler(_ b: nw_browser_t, _ f: nw_browser_state_changed_handler_t?) { v(b).stateUpdateHandler = f.map { f in { let (n, e) = number($0); f(n, e) } } }
/// Each change by itself, and whether it is the last of those that came together. UNMEASURED: what stands for the one that isn't there
public func nw_browser_set_browse_results_changed_handler(_ b: nw_browser_t, _ f: nw_browser_browse_results_changed_handler_t?) {
    v(b).browseResultsChangedHandler = f.map { f in
        { _, all in
            let all = all.compactMap { (k: NWBrowser.Result.Change) -> (NWBrowser.Result, NWBrowser.Result)? in switch k { case .identical: nil; case .added(let r), .removed(let r): (r, r); case .changed(let a, let b, _): (a, b) } }
            for (i, (a, b)) in all.enumerated() { f(CFound(a), CFound(b), i == all.count - 1) }
        }
    }
}
public func nw_browser_start(_ b: nw_browser_t) { v(b).start(queue: (b as! CBrowser).queue!) }
public func nw_browser_cancel(_ b: nw_browser_t) { v(b).cancel() }
public func nw_browse_result_copy_endpoint(_ r: nw_browse_result_t) -> nw_endpoint_t { let e = CEndpoint(v(r).endpoint); if case .bonjour(let t) = v(r).metadata { e.txt = t }; return e }
public func nw_browse_result_copy_txt_record_object(_ r: nw_browse_result_t) -> nw_txt_record_t? { if case .bonjour(let t) = v(r).metadata { return CTXT(t) }; return nil }
public func nw_browse_result_get_interfaces_count(_ r: nw_browse_result_t) -> Int { v(r).interfaces.count }
public func nw_browse_result_enumerate_interfaces(_ r: nw_browse_result_t, _ f: (nw_interface_t) -> Bool) { for i in v(r).interfaces where !f(CInterface(i)) { return } }
public func nw_browse_result_get_changes(_ a: nw_browse_result_t?, _ b: nw_browse_result_t?) -> nw_browse_result_change_t {
    if a == nil, b == nil { return UInt64(nw_browse_result_change_invalid) }
    switch NWBrowser.Result.Change(between: a.map { v($0) }, b.map { v($0) }) {
    case .identical: return UInt64(nw_browse_result_change_identical)
    case .added: return UInt64(nw_browse_result_change_result_added)
    case .removed: return UInt64(nw_browse_result_change_result_removed)
    case .changed(_, _, let f): return UInt64((f.contains(.interfaceAdded) ? nw_browse_result_change_interface_added : 0) | (f.contains(.interfaceRemoved) ? nw_browse_result_change_interface_removed : 0) | (f.contains(.metadataChanged) ? nw_browse_result_change_txt_record_changed : 0))
    }
}

private func record(_ t: nw_txt_record_t) -> CTXT { t as! CTXT }
private func found(_ e: NWTXTRecord.Entry?) -> nw_txt_record_find_key_t { switch e { case nil: nw_txt_record_find_key_not_present; case .some(.none): nw_txt_record_find_key_no_value; case .empty?: nw_txt_record_find_key_empty_value; default: nw_txt_record_find_key_non_empty_value } }
public func nw_txt_record_create_dictionary() -> nw_txt_record_t { CTXT(NWTXTRecord()) }
public func nw_txt_record_create_with_bytes(_ p: UnsafePointer<UInt8>, _ n: Int) -> nw_txt_record_t { let t = CTXT(NWTXTRecord(Data(bytes: p, count: n))); t.isDictionary = !t.v.isEmpty; return t }
public func nw_txt_record_copy(_ t: nw_txt_record_t?) -> nw_txt_record_t? { t.map { let n = CTXT(record($0).v); n.isDictionary = record($0).isDictionary; return n } }
public func nw_txt_record_is_dictionary(_ t: nw_txt_record_t) -> Bool { record(t).isDictionary }
public func nw_txt_record_is_equal(_ a: nw_txt_record_t?, _ b: nw_txt_record_t?) -> Bool { a.map { record($0).v } == b.map { record($0).v } }
public func nw_txt_record_get_key_count(_ t: nw_txt_record_t?) -> Int { t.map { record($0).v.count } ?? 0 }
public func nw_txt_record_find_key(_ t: nw_txt_record_t, _ k: UnsafePointer<CChar>) -> nw_txt_record_find_key_t { text(k).isEmpty ? nw_txt_record_find_key_invalid : found(record(t).v.getEntry(for: text(k))) }
public func nw_txt_record_set_key(_ t: nw_txt_record_t, _ k: UnsafePointer<CChar>, _ p: UnsafePointer<UInt8>?, _ n: Int) -> Bool { record(t).v.setEntry(.init(p.map { Data(bytes: $0, count: n) }), for: text(k)) }
public func nw_txt_record_remove_key(_ t: nw_txt_record_t, _ k: UnsafePointer<CChar>) -> Bool { record(t).v.removeEntry(key: text(k)) }
public func nw_txt_record_access_key(_ t: nw_txt_record_t, _ k: UnsafePointer<CChar>, _ f: @escaping nw_txt_record_access_key_t) -> Bool { let e = record(t).v.getEntry(for: text(k)); guard let b = e?.data else { return f(k, found(e), nil, 0) }; return [UInt8](b).withUnsafeBufferPointer { f(k, found(e), $0.baseAddress, $0.count) } }
public func nw_txt_record_access_bytes(_ t: nw_txt_record_t, _ f: @escaping nw_txt_record_access_bytes_t) -> Bool { [UInt8](record(t).v.data).withUnsafeBufferPointer { f($0.baseAddress!, $0.count) } }
public func nw_txt_record_apply(_ t: nw_txt_record_t, _ f: @escaping nw_txt_record_applier_t) -> Bool { record(t).v.allSatisfy { k, e in ([UInt8](e.data ?? Data()) + [0]).withUnsafeBufferPointer { b in k.withCString { f($0, found(e), b.baseAddress!, b.count - 1) } } } }

// MARK: Protocols of an app's own

final class CValue { let p: UnsafeMutableRawPointer?, over: nw_framer_message_dispose_value_t?; init(_ p: UnsafeMutableRawPointer?, _ f: nw_framer_message_dispose_value_t?) { (self.p, over) = (p, f) }; deinit { if let p, let over { over(p) } } }
/// What C says by its handlers, as a kind of framer
final class CFraming: NWProtocolFramerImplementation {
    static let label = ""
    let c: CFramer
    init(framer i: NWProtocolFramer.Instance) { c = CFramer(i) }
    func start(framer i: NWProtocolFramer.Instance) -> NWProtocolFramer.StartResult { i.options.definition.starts!(c) == nw_framer_start_result_ready ? .ready : .willMarkReady }
    func handleInput(framer: NWProtocolFramer.Instance) -> Int { c.input?(c) ?? 0 }
    func handleOutput(framer: NWProtocolFramer.Instance, message: NWProtocolFramer.Message, messageLength: Int, isComplete: Bool) { c.output?(c, CMetadata(message), messageLength, isComplete) }
    func wakeup(framer: NWProtocolFramer.Instance) { c.wakeup?(c) }
    func stop(framer: NWProtocolFramer.Instance) -> Bool { c.stop?(c) ?? true }
    func cleanup(framer: NWProtocolFramer.Instance) { c.cleanup?(c); (c.input, c.output, c.stop, c.wakeup, c.cleanup) = (nil, nil, nil, nil, nil) }
}
private func framer(_ f: nw_framer_t) -> CFramer { f as! CFramer }
private func said(_ m: nw_framer_message_t) -> NWProtocolFramer.Message { own(m) }
public func nw_framer_create_definition(_ n: UnsafePointer<CChar>, _ flags: UInt32, _ f: @escaping nw_framer_start_handler_t) -> nw_protocol_definition_t { CDefinition(NWProtocolFramer.Definition(text(n), f)) }
public func nw_framer_create_options(_ k: nw_protocol_definition_t) -> nw_protocol_options_t { COptions(NWProtocolFramer.Options(definition: v(k) as! NWProtocolFramer.Definition)) }
public func nw_framer_options_set_object_value(_ o: nw_protocol_options_t, _ k: UnsafePointer<CChar>, _ w: Any?) { own(o, NWProtocolFramer.Options.self)[text(k)] = w }
public func nw_framer_options_copy_object_value(_ o: nw_protocol_options_t, _ k: UnsafePointer<CChar>) -> Any? { own(o, NWProtocolFramer.Options.self)[text(k)] }
public func nw_framer_copy_options(_ f: nw_framer_t) -> nw_protocol_options_t { COptions(v(f).options) }
public func nw_framer_copy_parameters(_ f: nw_framer_t) -> nw_parameters_t { CParameters(v(f).parameters ?? NWParameters()) }
public func nw_framer_copy_remote_endpoint(_ f: nw_framer_t) -> nw_endpoint_t { CEndpoint(v(f).remote!) }
public func nw_framer_copy_local_endpoint(_ f: nw_framer_t) -> nw_endpoint_t { CEndpoint(v(f).local!) }
public func nw_framer_set_input_handler(_ f: nw_framer_t, _ h: @escaping nw_framer_input_handler_t) { framer(f).input = h }
public func nw_framer_set_output_handler(_ f: nw_framer_t, _ h: @escaping nw_framer_output_handler_t) { framer(f).output = h }
public func nw_framer_set_wakeup_handler(_ f: nw_framer_t, _ h: @escaping nw_framer_wakeup_handler_t) { framer(f).wakeup = h }
public func nw_framer_set_stop_handler(_ f: nw_framer_t, _ h: @escaping nw_framer_stop_handler_t) { framer(f).stop = h }
public func nw_framer_set_cleanup_handler(_ f: nw_framer_t, _ h: @escaping nw_framer_cleanup_handler_t) { framer(f).cleanup = h }
public func nw_framer_mark_ready(_ f: nw_framer_t) { v(f).markReady() }
public func nw_framer_mark_failed_with_error(_ f: nw_framer_t, _ n: Int32) { v(f).markFailed(error: POSIXErrorCode(rawValue: n).map { .posix($0) }) }
public func nw_framer_prepend_application_protocol(_ f: nw_framer_t, _ o: nw_protocol_options_t) -> Bool { (try? v(f).prependApplicationProtocol(options: own(o))) != nil }
public func nw_framer_pass_through_input(_ f: nw_framer_t) { v(f).passThroughInput() }
public func nw_framer_pass_through_output(_ f: nw_framer_t) { v(f).passThroughOutput() }
public func nw_framer_schedule_wakeup(_ f: nw_framer_t, _ n: UInt64) { v(f).scheduleWakeup(wakeupTime: n == NW_FRAMER_WAKEUP_TIME_FOREVER ? .forever : .milliseconds(n)) }
public func nw_framer_async(_ f: nw_framer_t, _ h: @escaping nw_framer_block_t) { v(f).async(execute: h) }
/// What is asked for together is there together already: the app's own room is filled too, as it may look there.
private func parsed(_ b: UnsafeMutableRawBufferPointer?, _ room: UnsafeMutablePointer<UInt8>?, _ whole: Bool, _ f: nw_framer_parse_completion_t) -> Int {
    guard let b, let p = b.baseAddress else { return f(nil, 0, whole) }
    if let room { room.update(from: p.assumingMemoryBound(to: UInt8.self), count: b.count); return f(room, b.count, whole) }
    return f(p.assumingMemoryBound(to: UInt8.self), b.count, whole)
}
public func nw_framer_parse_input(_ f: nw_framer_t, _ least: Int, _ most: Int, _ room: UnsafeMutablePointer<UInt8>?, _ h: (UnsafeMutablePointer<UInt8>?, Int, Bool) -> Int) -> Bool { v(f).parseInput(minimumIncompleteLength: least, maximumLength: most) { parsed($0, room, $1, h) } }
public func nw_framer_parse_output(_ f: nw_framer_t, _ least: Int, _ most: Int, _ room: UnsafeMutablePointer<UInt8>?, _ h: (UnsafeMutablePointer<UInt8>?, Int, Bool) -> Int) -> Bool { v(f).parseOutput(minimumIncompleteLength: least, maximumLength: most) { parsed($0, room, $1, h) } }
public func nw_framer_deliver_input(_ f: nw_framer_t, _ p: UnsafePointer<UInt8>, _ n: Int, _ m: nw_framer_message_t, _ whole: Bool) { v(f).deliverInput(data: Data(bytes: p, count: n), message: said(m), isComplete: whole) }
public func nw_framer_deliver_input_no_copy(_ f: nw_framer_t, _ n: Int, _ m: nw_framer_message_t, _ whole: Bool) -> Bool { v(f).deliverInputNoCopy(length: n, message: said(m), isComplete: whole) }
public func nw_framer_write_output(_ f: nw_framer_t, _ p: UnsafePointer<UInt8>, _ n: Int) { v(f).writeOutput(data: Data(bytes: p, count: n)) }
public func nw_framer_write_output_data(_ f: nw_framer_t, _ b: dispatch_data_t) { v(f).writeOutput(data: d(b)!) }
public func nw_framer_write_output_no_copy(_ f: nw_framer_t, _ n: Int) -> Bool { (try? v(f).writeOutputNoCopy(length: n)) != nil }
public func nw_framer_message_create(_ f: nw_framer_t) -> nw_framer_message_t { CMetadata(NWProtocolFramer.Message(instance: v(f))) }
public func nw_framer_protocol_create_message(_ k: nw_protocol_definition_t) -> nw_framer_message_t { CMetadata(NWProtocolFramer.Message(definition: v(k) as! NWProtocolFramer.Definition)) }
public func nw_framer_message_set_object_value(_ m: nw_framer_message_t, _ k: UnsafePointer<CChar>, _ w: Any?) { said(m)[text(k)] = w }
public func nw_framer_message_copy_object_value(_ m: nw_framer_message_t, _ k: UnsafePointer<CChar>) -> Any? { said(m)[text(k)] }
/// A value of C's goes with the message, and not only with this object of it.
public func nw_framer_message_set_value(_ m: nw_framer_message_t, _ k: UnsafePointer<CChar>, _ p: UnsafeMutableRawPointer?, _ f: nw_framer_message_dispose_value_t?) { said(m)["\u{0}" + text(k)] = CValue(p, f) }
public func nw_framer_message_access_value(_ m: nw_framer_message_t, _ k: UnsafePointer<CChar>, _ f: (UnsafeRawPointer?) -> Bool) -> Bool { f((said(m)["\u{0}" + text(k)] as? CValue)?.p.map { UnsafeRawPointer($0) }) }

// MARK: Ways around

public func nw_privacy_context_create(_ n: UnsafePointer<CChar>) -> nw_privacy_context_t { CPrivacy(NWParameters.PrivacyContext(description: text(n))) }
public func nw_privacy_context_flush_cache(_ c: nw_privacy_context_t) { (c as! CPrivacy).v.flushCache() }
public func nw_privacy_context_disable_logging(_ c: nw_privacy_context_t) { (c as! CPrivacy).v.disableLogging() }
public func nw_privacy_context_add_proxy(_ c: nw_privacy_context_t, _ p: nw_proxy_config_t) { (c as! CPrivacy).v.proxyConfigurations.append((p as! CProxy).v) }
public func nw_privacy_context_clear_proxies(_ c: nw_privacy_context_t) { (c as! CPrivacy).v.proxyConfigurations = [] }
public func nw_privacy_context_require_encrypted_name_resolution(_ c: nw_privacy_context_t, _ must: Bool, _ r: nw_resolver_config_t?) {
    let r = (r as? CResolver)?.v
    (c as! CPrivacy).v.requireEncryptedNameResolution(must, fallbackResolver: r.flatMap { r in r.url.map { .https($0, serverAddresses: r.servers) } ?? r.host.map { .tls($0, serverAddresses: r.servers) } })
}
public func nw_resolver_config_create_https(_ e: nw_endpoint_t) -> nw_resolver_config_t { if case .url(let u) = v(e) { return CResolver((u, nil, [])) }; return CResolver((nil, v(e), [])) }
public func nw_resolver_config_create_tls(_ e: nw_endpoint_t) -> nw_resolver_config_t { CResolver((nil, v(e), [])) }
public func nw_resolver_config_add_server_address(_ r: nw_resolver_config_t, _ e: nw_endpoint_t) { (r as! CResolver).v.servers.append(v(e)) }
private func proxy(_ p: nw_proxy_config_t) -> CProxy { p as! CProxy }
private func tls(_ o: nw_protocol_options_t?) -> NWProtocolTLS.Options? { o.map { own($0) } }
public func nw_proxy_config_create_http_connect(_ e: nw_endpoint_t, _ o: nw_protocol_options_t?) -> nw_proxy_config_t { CProxy(ProxyConfiguration(httpCONNECTProxy: v(e), tlsOptions: tls(o))) }
public func nw_proxy_config_create_socksv5(_ e: nw_endpoint_t) -> nw_proxy_config_t { CProxy(ProxyConfiguration(socksv5Proxy: v(e))) }
public func nw_proxy_config_create_relay(_ a: nw_relay_hop_t, _ b: nw_relay_hop_t?) -> nw_proxy_config_t { CProxy(ProxyConfiguration(relayHops: [a, b].compactMap { ($0 as? CHop)?.v })) }
public func nw_proxy_config_create_oblivious_http(_ r: nw_relay_hop_t, _ path: UnsafePointer<CChar>, _ key: UnsafePointer<UInt8>, _ n: Int) -> nw_proxy_config_t { CProxy(ProxyConfiguration(obliviousHTTPRelay: (r as! CHop).v, relayResourcePath: text(path), gatewayKeyConfig: Data(bytes: key, count: n), matchDomains: [])) }
public func nw_proxy_config_set_username_and_password(_ p: nw_proxy_config_t, _ n: UnsafePointer<CChar>, _ w: UnsafePointer<CChar>?) { proxy(p).v.applyCredential(username: text(n), password: w.map(text) ?? "") }
public func nw_proxy_config_set_failover_allowed(_ p: nw_proxy_config_t, _ b: Bool) { proxy(p).v.allowFailover = b }
public func nw_proxy_config_get_failover_allowed(_ p: nw_proxy_config_t) -> Bool { proxy(p).v.allowFailover }
public func nw_proxy_config_add_match_domain(_ p: nw_proxy_config_t, _ n: UnsafePointer<CChar>) { proxy(p).v.matchDomains.append(text(n)) }
public func nw_proxy_config_clear_match_domains(_ p: nw_proxy_config_t) { proxy(p).v.matchDomains = [] }
public func nw_proxy_config_enumerate_match_domains(_ p: nw_proxy_config_t, _ f: (UnsafePointer<CChar>) -> Void) { for n in proxy(p).v.matchDomains { n.withCString(f) } }
public func nw_proxy_config_add_excluded_domain(_ p: nw_proxy_config_t, _ n: UnsafePointer<CChar>) { proxy(p).v.excludedDomains.append(text(n)) }
public func nw_proxy_config_clear_excluded_domains(_ p: nw_proxy_config_t) { proxy(p).v.excludedDomains = [] }
public func nw_proxy_config_enumerate_excluded_domains(_ p: nw_proxy_config_t, _ f: (UnsafePointer<CChar>) -> Void) { for n in proxy(p).v.excludedDomains { n.withCString(f) } }
public func nw_relay_hop_create(_ h3: nw_endpoint_t?, _ h2: nw_endpoint_t?, _ o: nw_protocol_options_t?) -> nw_relay_hop_t { CHop(h3.map { .init(http3RelayEndpoint: v($0), http2RelayEndpoint: h2.map { v($0) }, tlsOptions: tls(o) ?? .init()) } ?? .init(http2RelayEndpoint: v(h2!), tlsOptions: tls(o) ?? .init())) }
public func nw_relay_hop_add_additional_http_header_field(_ h: nw_relay_hop_t, _ n: UnsafePointer<CChar>, _ w: UnsafePointer<CChar>) { unready("relays") }
