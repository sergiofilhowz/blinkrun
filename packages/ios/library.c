// Written by tools/embed.py: the modules in Swift and the library of C that an app finds.
#include "c.h"
#include <string.h>

static const uint8_t lib_Builtin_Builtin_swift[] = {
#embed "../../ios/lib/Builtin/Builtin.swift"
};
static const uint8_t lib_C_Darwin_names[] = {
#embed "../../ios/lib/C/Darwin.names"
};
static const uint8_t lib_C_include_Availability_h[] = {
#embed "../../ios/lib/C/include/Availability.h"
};
static const uint8_t lib_C_include_AvailabilityInternal_h[] = {
#embed "../../ios/lib/C/include/AvailabilityInternal.h"
};
static const uint8_t lib_C_include_AvailabilityMacros_h[] = {
#embed "../../ios/lib/C/include/AvailabilityMacros.h"
};
static const uint8_t lib_C_include_AvailabilityVersions_h[] = {
#embed "../../ios/lib/C/include/AvailabilityVersions.h"
};
static const uint8_t lib_C_include_ConditionalMacros_h[] = {
#embed "../../ios/lib/C/include/ConditionalMacros.h"
};
static const uint8_t lib_C_include_MacTypes_h[] = {
#embed "../../ios/lib/C/include/MacTypes.h"
};
static const uint8_t lib_C_include_TargetConditionals_h[] = {
#embed "../../ios/lib/C/include/TargetConditionals.h"
};
static const uint8_t lib_C_include__types_h[] = {
#embed "../../ios/lib/C/include/_types.h"
};
static const uint8_t lib_C_include_alloca_h[] = {
#embed "../../ios/lib/C/include/alloca.h"
};
static const uint8_t lib_C_include_assert_h[] = {
#embed "../../ios/lib/C/include/assert.h"
};
static const uint8_t lib_C_include_copyfile_h[] = {
#embed "../../ios/lib/C/include/copyfile.h"
};
static const uint8_t lib_C_include_crt_externs_h[] = {
#embed "../../ios/lib/C/include/crt_externs.h"
};
static const uint8_t lib_C_include_ctype_h[] = {
#embed "../../ios/lib/C/include/ctype.h"
};
static const uint8_t lib_C_include_dirent_h[] = {
#embed "../../ios/lib/C/include/dirent.h"
};
static const uint8_t lib_C_include_dlfcn_h[] = {
#embed "../../ios/lib/C/include/dlfcn.h"
};
static const uint8_t lib_C_include_err_h[] = {
#embed "../../ios/lib/C/include/err.h"
};
static const uint8_t lib_C_include_errno_h[] = {
#embed "../../ios/lib/C/include/errno.h"
};
static const uint8_t lib_C_include_execinfo_h[] = {
#embed "../../ios/lib/C/include/execinfo.h"
};
static const uint8_t lib_C_include_fcntl_h[] = {
#embed "../../ios/lib/C/include/fcntl.h"
};
static const uint8_t lib_C_include_fenv_h[] = {
#embed "../../ios/lib/C/include/fenv.h"
};
static const uint8_t lib_C_include_float_h[] = {
#embed "../../ios/lib/C/include/float.h"
};
static const uint8_t lib_C_include_fnmatch_h[] = {
#embed "../../ios/lib/C/include/fnmatch.h"
};
static const uint8_t lib_C_include_fts_h[] = {
#embed "../../ios/lib/C/include/fts.h"
};
static const uint8_t lib_C_include_gethostuuid_h[] = {
#embed "../../ios/lib/C/include/gethostuuid.h"
};
static const uint8_t lib_C_include_getopt_h[] = {
#embed "../../ios/lib/C/include/getopt.h"
};
static const uint8_t lib_C_include_glob_h[] = {
#embed "../../ios/lib/C/include/glob.h"
};
static const uint8_t lib_C_include_grp_h[] = {
#embed "../../ios/lib/C/include/grp.h"
};
static const uint8_t lib_C_include_ifaddrs_h[] = {
#embed "../../ios/lib/C/include/ifaddrs.h"
};
static const uint8_t lib_C_include_inttypes_h[] = {
#embed "../../ios/lib/C/include/inttypes.h"
};
static const uint8_t lib_C_include_iso646_h[] = {
#embed "../../ios/lib/C/include/iso646.h"
};
static const uint8_t lib_C_include_libgen_h[] = {
#embed "../../ios/lib/C/include/libgen.h"
};
static const uint8_t lib_C_include_limits_h[] = {
#embed "../../ios/lib/C/include/limits.h"
};
static const uint8_t lib_C_include_locale_h[] = {
#embed "../../ios/lib/C/include/locale.h"
};
static const uint8_t lib_C_include_math_h[] = {
#embed "../../ios/lib/C/include/math.h"
};
static const uint8_t lib_C_include_memory_h[] = {
#embed "../../ios/lib/C/include/memory.h"
};
static const uint8_t lib_C_include_netdb_h[] = {
#embed "../../ios/lib/C/include/netdb.h"
};
static const uint8_t lib_C_include_nl_types_h[] = {
#embed "../../ios/lib/C/include/nl_types.h"
};
static const uint8_t lib_C_include_paths_h[] = {
#embed "../../ios/lib/C/include/paths.h"
};
static const uint8_t lib_C_include_poll_h[] = {
#embed "../../ios/lib/C/include/poll.h"
};
static const uint8_t lib_C_include_pthread_h[] = {
#embed "../../ios/lib/C/include/pthread.h"
};
static const uint8_t lib_C_include_pwd_h[] = {
#embed "../../ios/lib/C/include/pwd.h"
};
static const uint8_t lib_C_include_regex_h[] = {
#embed "../../ios/lib/C/include/regex.h"
};
static const uint8_t lib_C_include_removefile_h[] = {
#embed "../../ios/lib/C/include/removefile.h"
};
static const uint8_t lib_C_include_sched_h[] = {
#embed "../../ios/lib/C/include/sched.h"
};
static const uint8_t lib_C_include_search_h[] = {
#embed "../../ios/lib/C/include/search.h"
};
static const uint8_t lib_C_include_semaphore_h[] = {
#embed "../../ios/lib/C/include/semaphore.h"
};
static const uint8_t lib_C_include_setjmp_h[] = {
#embed "../../ios/lib/C/include/setjmp.h"
};
static const uint8_t lib_C_include_signal_h[] = {
#embed "../../ios/lib/C/include/signal.h"
};
static const uint8_t lib_C_include_spawn_h[] = {
#embed "../../ios/lib/C/include/spawn.h"
};
static const uint8_t lib_C_include_sqlite3_h[] = {
#embed "../../ios/lib/C/include/sqlite3.h"
};
static const uint8_t lib_C_include_standards_h[] = {
#embed "../../ios/lib/C/include/standards.h"
};
static const uint8_t lib_C_include_stdalign_h[] = {
#embed "../../ios/lib/C/include/stdalign.h"
};
static const uint8_t lib_C_include_stdarg_h[] = {
#embed "../../ios/lib/C/include/stdarg.h"
};
static const uint8_t lib_C_include_stdatomic_h[] = {
#embed "../../ios/lib/C/include/stdatomic.h"
};
static const uint8_t lib_C_include_stdbool_h[] = {
#embed "../../ios/lib/C/include/stdbool.h"
};
static const uint8_t lib_C_include_stddef_h[] = {
#embed "../../ios/lib/C/include/stddef.h"
};
static const uint8_t lib_C_include_stdint_h[] = {
#embed "../../ios/lib/C/include/stdint.h"
};
static const uint8_t lib_C_include_stdio_h[] = {
#embed "../../ios/lib/C/include/stdio.h"
};
static const uint8_t lib_C_include_stdlib_h[] = {
#embed "../../ios/lib/C/include/stdlib.h"
};
static const uint8_t lib_C_include_stdnoreturn_h[] = {
#embed "../../ios/lib/C/include/stdnoreturn.h"
};
static const uint8_t lib_C_include_string_h[] = {
#embed "../../ios/lib/C/include/string.h"
};
static const uint8_t lib_C_include_strings_h[] = {
#embed "../../ios/lib/C/include/strings.h"
};
static const uint8_t lib_C_include_sysexits_h[] = {
#embed "../../ios/lib/C/include/sysexits.h"
};
static const uint8_t lib_C_include_syslog_h[] = {
#embed "../../ios/lib/C/include/syslog.h"
};
static const uint8_t lib_C_include_termios_h[] = {
#embed "../../ios/lib/C/include/termios.h"
};
static const uint8_t lib_C_include_time_h[] = {
#embed "../../ios/lib/C/include/time.h"
};
static const uint8_t lib_C_include_ulimit_h[] = {
#embed "../../ios/lib/C/include/ulimit.h"
};
static const uint8_t lib_C_include_unistd_h[] = {
#embed "../../ios/lib/C/include/unistd.h"
};
static const uint8_t lib_C_include_util_h[] = {
#embed "../../ios/lib/C/include/util.h"
};
static const uint8_t lib_C_include_utime_h[] = {
#embed "../../ios/lib/C/include/utime.h"
};
static const uint8_t lib_C_include_wchar_h[] = {
#embed "../../ios/lib/C/include/wchar.h"
};
static const uint8_t lib_C_include_wctype_h[] = {
#embed "../../ios/lib/C/include/wctype.h"
};
static const uint8_t lib_C_include_xlocale_h[] = {
#embed "../../ios/lib/C/include/xlocale.h"
};
static const uint8_t lib_C_include_zconf_h[] = {
#embed "../../ios/lib/C/include/zconf.h"
};
static const uint8_t lib_C_include_zlib_h[] = {
#embed "../../ios/lib/C/include/zlib.h"
};
static const uint8_t lib_C_include_CommonCrypto_CommonCrypto_h[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonCrypto.h"
};
static const uint8_t lib_C_include_CommonCrypto_CommonCryptoError_h[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonCryptoError.h"
};
static const uint8_t lib_C_include_CommonCrypto_CommonCryptor_h[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonCryptor.h"
};
static const uint8_t lib_C_include_CommonCrypto_CommonDigest_h[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonDigest.h"
};
static const uint8_t lib_C_include_CommonCrypto_CommonHMAC_h[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonHMAC.h"
};
static const uint8_t lib_C_include_CommonCrypto_CommonKeyDerivation_h[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonKeyDerivation.h"
};
static const uint8_t lib_C_include_CommonCrypto_CommonRandom_h[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonRandom.h"
};
static const uint8_t lib_C_include_CommonCrypto_CommonSymmetricKeywrap_h[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonSymmetricKeywrap.h"
};
static const uint8_t lib_C_include_arpa_inet_h[] = {
#embed "../../ios/lib/C/include/arpa/inet.h"
};
static const uint8_t lib_C_include_libkern_OSAtomic_h[] = {
#embed "../../ios/lib/C/include/libkern/OSAtomic.h"
};
static const uint8_t lib_C_include_libkern_OSAtomicDeprecated_h[] = {
#embed "../../ios/lib/C/include/libkern/OSAtomicDeprecated.h"
};
static const uint8_t lib_C_include_libkern_OSAtomicQueue_h[] = {
#embed "../../ios/lib/C/include/libkern/OSAtomicQueue.h"
};
static const uint8_t lib_C_include_libkern_OSByteOrder_h[] = {
#embed "../../ios/lib/C/include/libkern/OSByteOrder.h"
};
static const uint8_t lib_C_include_libkern_OSCacheControl_h[] = {
#embed "../../ios/lib/C/include/libkern/OSCacheControl.h"
};
static const uint8_t lib_C_include_libkern_OSReturn_h[] = {
#embed "../../ios/lib/C/include/libkern/OSReturn.h"
};
static const uint8_t lib_C_include_libkern_OSSpinLockDeprecated_h[] = {
#embed "../../ios/lib/C/include/libkern/OSSpinLockDeprecated.h"
};
static const uint8_t lib_C_include_libkern_OSTypes_h[] = {
#embed "../../ios/lib/C/include/libkern/OSTypes.h"
};
static const uint8_t lib_C_include_libkern__OSByteOrder_h[] = {
#embed "../../ios/lib/C/include/libkern/_OSByteOrder.h"
};
static const uint8_t lib_C_include_mach_boolean_h[] = {
#embed "../../ios/lib/C/include/mach/boolean.h"
};
static const uint8_t lib_C_include_mach_clock_h[] = {
#embed "../../ios/lib/C/include/mach/clock.h"
};
static const uint8_t lib_C_include_mach_clock_types_h[] = {
#embed "../../ios/lib/C/include/mach/clock_types.h"
};
static const uint8_t lib_C_include_mach_error_h[] = {
#embed "../../ios/lib/C/include/mach/error.h"
};
static const uint8_t lib_C_include_mach_exception_types_h[] = {
#embed "../../ios/lib/C/include/mach/exception_types.h"
};
static const uint8_t lib_C_include_mach_host_info_h[] = {
#embed "../../ios/lib/C/include/mach/host_info.h"
};
static const uint8_t lib_C_include_mach_kern_return_h[] = {
#embed "../../ios/lib/C/include/mach/kern_return.h"
};
static const uint8_t lib_C_include_mach_mach_h[] = {
#embed "../../ios/lib/C/include/mach/mach.h"
};
static const uint8_t lib_C_include_mach_mach_error_h[] = {
#embed "../../ios/lib/C/include/mach/mach_error.h"
};
static const uint8_t lib_C_include_mach_mach_host_h[] = {
#embed "../../ios/lib/C/include/mach/mach_host.h"
};
static const uint8_t lib_C_include_mach_mach_init_h[] = {
#embed "../../ios/lib/C/include/mach/mach_init.h"
};
static const uint8_t lib_C_include_mach_mach_interface_h[] = {
#embed "../../ios/lib/C/include/mach/mach_interface.h"
};
static const uint8_t lib_C_include_mach_mach_port_h[] = {
#embed "../../ios/lib/C/include/mach/mach_port.h"
};
static const uint8_t lib_C_include_mach_mach_time_h[] = {
#embed "../../ios/lib/C/include/mach/mach_time.h"
};
static const uint8_t lib_C_include_mach_mach_traps_h[] = {
#embed "../../ios/lib/C/include/mach/mach_traps.h"
};
static const uint8_t lib_C_include_mach_mach_types_h[] = {
#embed "../../ios/lib/C/include/mach/mach_types.h"
};
static const uint8_t lib_C_include_mach_mach_vm_h[] = {
#embed "../../ios/lib/C/include/mach/mach_vm.h"
};
static const uint8_t lib_C_include_mach_machine_h[] = {
#embed "../../ios/lib/C/include/mach/machine.h"
};
static const uint8_t lib_C_include_mach_message_h[] = {
#embed "../../ios/lib/C/include/mach/message.h"
};
static const uint8_t lib_C_include_mach_policy_h[] = {
#embed "../../ios/lib/C/include/mach/policy.h"
};
static const uint8_t lib_C_include_mach_port_h[] = {
#embed "../../ios/lib/C/include/mach/port.h"
};
static const uint8_t lib_C_include_mach_semaphore_h[] = {
#embed "../../ios/lib/C/include/mach/semaphore.h"
};
static const uint8_t lib_C_include_mach_std_types_h[] = {
#embed "../../ios/lib/C/include/mach/std_types.h"
};
static const uint8_t lib_C_include_mach_sync_policy_h[] = {
#embed "../../ios/lib/C/include/mach/sync_policy.h"
};
static const uint8_t lib_C_include_mach_task_h[] = {
#embed "../../ios/lib/C/include/mach/task.h"
};
static const uint8_t lib_C_include_mach_task_info_h[] = {
#embed "../../ios/lib/C/include/mach/task_info.h"
};
static const uint8_t lib_C_include_mach_task_policy_h[] = {
#embed "../../ios/lib/C/include/mach/task_policy.h"
};
static const uint8_t lib_C_include_mach_task_special_ports_h[] = {
#embed "../../ios/lib/C/include/mach/task_special_ports.h"
};
static const uint8_t lib_C_include_mach_thread_act_h[] = {
#embed "../../ios/lib/C/include/mach/thread_act.h"
};
static const uint8_t lib_C_include_mach_thread_info_h[] = {
#embed "../../ios/lib/C/include/mach/thread_info.h"
};
static const uint8_t lib_C_include_mach_thread_policy_h[] = {
#embed "../../ios/lib/C/include/mach/thread_policy.h"
};
static const uint8_t lib_C_include_mach_thread_status_h[] = {
#embed "../../ios/lib/C/include/mach/thread_status.h"
};
static const uint8_t lib_C_include_mach_thread_switch_h[] = {
#embed "../../ios/lib/C/include/mach/thread_switch.h"
};
static const uint8_t lib_C_include_mach_time_value_h[] = {
#embed "../../ios/lib/C/include/mach/time_value.h"
};
static const uint8_t lib_C_include_mach_vm_behavior_h[] = {
#embed "../../ios/lib/C/include/mach/vm_behavior.h"
};
static const uint8_t lib_C_include_mach_vm_inherit_h[] = {
#embed "../../ios/lib/C/include/mach/vm_inherit.h"
};
static const uint8_t lib_C_include_mach_vm_map_h[] = {
#embed "../../ios/lib/C/include/mach/vm_map.h"
};
static const uint8_t lib_C_include_mach_vm_page_size_h[] = {
#embed "../../ios/lib/C/include/mach/vm_page_size.h"
};
static const uint8_t lib_C_include_mach_vm_param_h[] = {
#embed "../../ios/lib/C/include/mach/vm_param.h"
};
static const uint8_t lib_C_include_mach_vm_prot_h[] = {
#embed "../../ios/lib/C/include/mach/vm_prot.h"
};
static const uint8_t lib_C_include_mach_vm_purgable_h[] = {
#embed "../../ios/lib/C/include/mach/vm_purgable.h"
};
static const uint8_t lib_C_include_mach_vm_region_h[] = {
#embed "../../ios/lib/C/include/mach/vm_region.h"
};
static const uint8_t lib_C_include_mach_vm_statistics_h[] = {
#embed "../../ios/lib/C/include/mach/vm_statistics.h"
};
static const uint8_t lib_C_include_mach_vm_sync_h[] = {
#embed "../../ios/lib/C/include/mach/vm_sync.h"
};
static const uint8_t lib_C_include_mach_vm_types_h[] = {
#embed "../../ios/lib/C/include/mach/vm_types.h"
};
static const uint8_t lib_C_include_mach_o_dyld_h[] = {
#embed "../../ios/lib/C/include/mach-o/dyld.h"
};
static const uint8_t lib_C_include_mach_o_fat_h[] = {
#embed "../../ios/lib/C/include/mach-o/fat.h"
};
static const uint8_t lib_C_include_mach_o_getsect_h[] = {
#embed "../../ios/lib/C/include/mach-o/getsect.h"
};
static const uint8_t lib_C_include_mach_o_ldsyms_h[] = {
#embed "../../ios/lib/C/include/mach-o/ldsyms.h"
};
static const uint8_t lib_C_include_mach_o_loader_h[] = {
#embed "../../ios/lib/C/include/mach-o/loader.h"
};
static const uint8_t lib_C_include_mach_o_nlist_h[] = {
#embed "../../ios/lib/C/include/mach-o/nlist.h"
};
static const uint8_t lib_C_include_machine_endian_h[] = {
#embed "../../ios/lib/C/include/machine/endian.h"
};
static const uint8_t lib_C_include_malloc_malloc_h[] = {
#embed "../../ios/lib/C/include/malloc/malloc.h"
};
static const uint8_t lib_C_include_net_ethernet_h[] = {
#embed "../../ios/lib/C/include/net/ethernet.h"
};
static const uint8_t lib_C_include_net_if_h[] = {
#embed "../../ios/lib/C/include/net/if.h"
};
static const uint8_t lib_C_include_net_if_dl_h[] = {
#embed "../../ios/lib/C/include/net/if_dl.h"
};
static const uint8_t lib_C_include_net_if_types_h[] = {
#embed "../../ios/lib/C/include/net/if_types.h"
};
static const uint8_t lib_C_include_netinet_icmp6_h[] = {
#embed "../../ios/lib/C/include/netinet/icmp6.h"
};
static const uint8_t lib_C_include_netinet_in_h[] = {
#embed "../../ios/lib/C/include/netinet/in.h"
};
static const uint8_t lib_C_include_netinet_in_systm_h[] = {
#embed "../../ios/lib/C/include/netinet/in_systm.h"
};
static const uint8_t lib_C_include_netinet_ip_h[] = {
#embed "../../ios/lib/C/include/netinet/ip.h"
};
static const uint8_t lib_C_include_netinet_ip6_h[] = {
#embed "../../ios/lib/C/include/netinet/ip6.h"
};
static const uint8_t lib_C_include_netinet_ip_icmp_h[] = {
#embed "../../ios/lib/C/include/netinet/ip_icmp.h"
};
static const uint8_t lib_C_include_netinet_tcp_h[] = {
#embed "../../ios/lib/C/include/netinet/tcp.h"
};
static const uint8_t lib_C_include_netinet_udp_h[] = {
#embed "../../ios/lib/C/include/netinet/udp.h"
};
static const uint8_t lib_C_include_os_availability_h[] = {
#embed "../../ios/lib/C/include/os/availability.h"
};
static const uint8_t lib_C_include_os_base_h[] = {
#embed "../../ios/lib/C/include/os/base.h"
};
static const uint8_t lib_C_include_os_clock_h[] = {
#embed "../../ios/lib/C/include/os/clock.h"
};
static const uint8_t lib_C_include_os_lock_h[] = {
#embed "../../ios/lib/C/include/os/lock.h"
};
static const uint8_t lib_C_include_os_os_sync_wait_on_address_h[] = {
#embed "../../ios/lib/C/include/os/os_sync_wait_on_address.h"
};
static const uint8_t lib_C_include_os_overflow_h[] = {
#embed "../../ios/lib/C/include/os/overflow.h"
};
static const uint8_t lib_C_include_os_proc_h[] = {
#embed "../../ios/lib/C/include/os/proc.h"
};
static const uint8_t lib_C_include_pthread_introspection_h[] = {
#embed "../../ios/lib/C/include/pthread/introspection.h"
};
static const uint8_t lib_C_include_pthread_pthread_h[] = {
#embed "../../ios/lib/C/include/pthread/pthread.h"
};
static const uint8_t lib_C_include_pthread_qos_h[] = {
#embed "../../ios/lib/C/include/pthread/qos.h"
};
static const uint8_t lib_C_include_pthread_sched_h[] = {
#embed "../../ios/lib/C/include/pthread/sched.h"
};
static const uint8_t lib_C_include_pthread_stack_np_h[] = {
#embed "../../ios/lib/C/include/pthread/stack_np.h"
};
static const uint8_t lib_C_include_sys__threads_h[] = {
#embed "../../ios/lib/C/include/sys/_threads.h"
};
static const uint8_t lib_C_include_sys_appleapiopts_h[] = {
#embed "../../ios/lib/C/include/sys/appleapiopts.h"
};
static const uint8_t lib_C_include_sys_cdefs_h[] = {
#embed "../../ios/lib/C/include/sys/cdefs.h"
};
static const uint8_t lib_C_include_sys_clonefile_h[] = {
#embed "../../ios/lib/C/include/sys/clonefile.h"
};
static const uint8_t lib_C_include_sys_dirent_h[] = {
#embed "../../ios/lib/C/include/sys/dirent.h"
};
static const uint8_t lib_C_include_sys_endian_h[] = {
#embed "../../ios/lib/C/include/sys/endian.h"
};
static const uint8_t lib_C_include_sys_errno_h[] = {
#embed "../../ios/lib/C/include/sys/errno.h"
};
static const uint8_t lib_C_include_sys_event_h[] = {
#embed "../../ios/lib/C/include/sys/event.h"
};
static const uint8_t lib_C_include_sys_fcntl_h[] = {
#embed "../../ios/lib/C/include/sys/fcntl.h"
};
static const uint8_t lib_C_include_sys_file_h[] = {
#embed "../../ios/lib/C/include/sys/file.h"
};
static const uint8_t lib_C_include_sys_filio_h[] = {
#embed "../../ios/lib/C/include/sys/filio.h"
};
static const uint8_t lib_C_include_sys_ioccom_h[] = {
#embed "../../ios/lib/C/include/sys/ioccom.h"
};
static const uint8_t lib_C_include_sys_ioctl_h[] = {
#embed "../../ios/lib/C/include/sys/ioctl.h"
};
static const uint8_t lib_C_include_sys_ipc_h[] = {
#embed "../../ios/lib/C/include/sys/ipc.h"
};
static const uint8_t lib_C_include_sys_mman_h[] = {
#embed "../../ios/lib/C/include/sys/mman.h"
};
static const uint8_t lib_C_include_sys_mount_h[] = {
#embed "../../ios/lib/C/include/sys/mount.h"
};
static const uint8_t lib_C_include_sys_param_h[] = {
#embed "../../ios/lib/C/include/sys/param.h"
};
static const uint8_t lib_C_include_sys_poll_h[] = {
#embed "../../ios/lib/C/include/sys/poll.h"
};
static const uint8_t lib_C_include_sys_proc_h[] = {
#embed "../../ios/lib/C/include/sys/proc.h"
};
static const uint8_t lib_C_include_sys_qos_h[] = {
#embed "../../ios/lib/C/include/sys/qos.h"
};
static const uint8_t lib_C_include_sys_queue_h[] = {
#embed "../../ios/lib/C/include/sys/queue.h"
};
static const uint8_t lib_C_include_sys_resource_h[] = {
#embed "../../ios/lib/C/include/sys/resource.h"
};
static const uint8_t lib_C_include_sys_select_h[] = {
#embed "../../ios/lib/C/include/sys/select.h"
};
static const uint8_t lib_C_include_sys_sem_h[] = {
#embed "../../ios/lib/C/include/sys/sem.h"
};
static const uint8_t lib_C_include_sys_semaphore_h[] = {
#embed "../../ios/lib/C/include/sys/semaphore.h"
};
static const uint8_t lib_C_include_sys_shm_h[] = {
#embed "../../ios/lib/C/include/sys/shm.h"
};
static const uint8_t lib_C_include_sys_signal_h[] = {
#embed "../../ios/lib/C/include/sys/signal.h"
};
static const uint8_t lib_C_include_sys_socket_h[] = {
#embed "../../ios/lib/C/include/sys/socket.h"
};
static const uint8_t lib_C_include_sys_sockio_h[] = {
#embed "../../ios/lib/C/include/sys/sockio.h"
};
static const uint8_t lib_C_include_sys_spawn_h[] = {
#embed "../../ios/lib/C/include/sys/spawn.h"
};
static const uint8_t lib_C_include_sys_stat_h[] = {
#embed "../../ios/lib/C/include/sys/stat.h"
};
static const uint8_t lib_C_include_sys_statvfs_h[] = {
#embed "../../ios/lib/C/include/sys/statvfs.h"
};
static const uint8_t lib_C_include_sys_sysctl_h[] = {
#embed "../../ios/lib/C/include/sys/sysctl.h"
};
static const uint8_t lib_C_include_sys_syslimits_h[] = {
#embed "../../ios/lib/C/include/sys/syslimits.h"
};
static const uint8_t lib_C_include_sys_syslog_h[] = {
#embed "../../ios/lib/C/include/sys/syslog.h"
};
static const uint8_t lib_C_include_sys_termios_h[] = {
#embed "../../ios/lib/C/include/sys/termios.h"
};
static const uint8_t lib_C_include_sys_time_h[] = {
#embed "../../ios/lib/C/include/sys/time.h"
};
static const uint8_t lib_C_include_sys_timeb_h[] = {
#embed "../../ios/lib/C/include/sys/timeb.h"
};
static const uint8_t lib_C_include_sys_times_h[] = {
#embed "../../ios/lib/C/include/sys/times.h"
};
static const uint8_t lib_C_include_sys_ttycom_h[] = {
#embed "../../ios/lib/C/include/sys/ttycom.h"
};
static const uint8_t lib_C_include_sys_types_h[] = {
#embed "../../ios/lib/C/include/sys/types.h"
};
static const uint8_t lib_C_include_sys_ucred_h[] = {
#embed "../../ios/lib/C/include/sys/ucred.h"
};
static const uint8_t lib_C_include_sys_uio_h[] = {
#embed "../../ios/lib/C/include/sys/uio.h"
};
static const uint8_t lib_C_include_sys_un_h[] = {
#embed "../../ios/lib/C/include/sys/un.h"
};
static const uint8_t lib_C_include_sys_unistd_h[] = {
#embed "../../ios/lib/C/include/sys/unistd.h"
};
static const uint8_t lib_C_include_sys_utsname_h[] = {
#embed "../../ios/lib/C/include/sys/utsname.h"
};
static const uint8_t lib_C_include_sys_vsock_h[] = {
#embed "../../ios/lib/C/include/sys/vsock.h"
};
static const uint8_t lib_C_include_sys_wait_h[] = {
#embed "../../ios/lib/C/include/sys/wait.h"
};
static const uint8_t lib_C_include_sys_xattr_h[] = {
#embed "../../ios/lib/C/include/sys/xattr.h"
};
static const uint8_t lib_C_include_uuid_uuid_h[] = {
#embed "../../ios/lib/C/include/uuid/uuid.h"
};
static const uint8_t lib_C_src_apple_c[] = {
#embed "../../ios/lib/C/src/apple.c"
};
static const uint8_t lib_C_src_crypto_c[] = {
#embed "../../ios/lib/C/src/crypto.c"
};
static const uint8_t lib_C_src_ctype_c[] = {
#embed "../../ios/lib/C/src/ctype.c"
};
static const uint8_t lib_C_src_file_h[] = {
#embed "../../ios/lib/C/src/file.h"
};
static const uint8_t lib_C_src_format_c[] = {
#embed "../../ios/lib/C/src/format.c"
};
static const uint8_t lib_C_src_fts_c[] = {
#embed "../../ios/lib/C/src/fts.c"
};
static const uint8_t lib_C_src_kernel_c[] = {
#embed "../../ios/lib/C/src/kernel.c"
};
static const uint8_t lib_C_src_kernel_h[] = {
#embed "../../ios/lib/C/src/kernel.h"
};
static const uint8_t lib_C_src_math_c[] = {
#embed "../../ios/lib/C/src/math.c"
};
static const uint8_t lib_C_src_memory_c[] = {
#embed "../../ios/lib/C/src/memory.c"
};
static const uint8_t lib_C_src_native_h[] = {
#embed "../../ios/lib/C/src/native.h"
};
static const uint8_t lib_C_src_number_c[] = {
#embed "../../ios/lib/C/src/number.c"
};
static const uint8_t lib_C_src_ports_c[] = {
#embed "../../ios/lib/C/src/ports.c"
};
static const uint8_t lib_C_src_signal_c[] = {
#embed "../../ios/lib/C/src/signal.c"
};
static const uint8_t lib_C_src_small_c[] = {
#embed "../../ios/lib/C/src/small.c"
};
static const uint8_t lib_C_src_socket_c[] = {
#embed "../../ios/lib/C/src/socket.c"
};
static const uint8_t lib_C_src_sqlite3_c_z[] = {
#embed "../../ios/lib/C/src/sqlite3.c.z"
};
static const uint8_t lib_C_src_start_c[] = {
#embed "../../ios/lib/C/src/start.c"
};
static const uint8_t lib_C_src_stdio_c[] = {
#embed "../../ios/lib/C/src/stdio.c"
};
static const uint8_t lib_C_src_string_c[] = {
#embed "../../ios/lib/C/src/string.c"
};
static const uint8_t lib_C_src_system_c[] = {
#embed "../../ios/lib/C/src/system.c"
};
static const uint8_t lib_C_src_thread_c[] = {
#embed "../../ios/lib/C/src/thread.c"
};
static const uint8_t lib_C_src_time_c[] = {
#embed "../../ios/lib/C/src/time.c"
};
static const uint8_t lib_C_src_waiting_h[] = {
#embed "../../ios/lib/C/src/waiting.h"
};
static const uint8_t lib_C_src_wchar_c[] = {
#embed "../../ios/lib/C/src/wchar.c"
};
static const uint8_t lib_C_src_wide_c[] = {
#embed "../../ios/lib/C/src/wide.c"
};
static const uint8_t lib_C_src_zlib_c_z[] = {
#embed "../../ios/lib/C/src/zlib.c.z"
};
static const uint8_t lib_C_src_sys_random_h[] = {
#embed "../../ios/lib/C/src/sys/random.h"
};
static const uint8_t lib_C_src_sys_syscall_h[] = {
#embed "../../ios/lib/C/src/sys/syscall.h"
};
static const uint8_t lib_Combine_Combine_swift[] = {
#embed "../../ios/lib/Combine/Combine.swift"
};
static const uint8_t lib_Combine_Joins_swift[] = {
#embed "../../ios/lib/Combine/Joins.swift"
};
static const uint8_t lib_Combine_OfFoundation_swift[] = {
#embed "../../ios/lib/Combine/OfFoundation.swift"
};
static const uint8_t lib_Combine_Sources_swift[] = {
#embed "../../ios/lib/Combine/Sources.swift"
};
static const uint8_t lib_Combine_Steps_swift[] = {
#embed "../../ios/lib/Combine/Steps.swift"
};
static const uint8_t lib_Combine_Subjects_swift[] = {
#embed "../../ios/lib/Combine/Subjects.swift"
};
static const uint8_t lib_Combine_Times_swift[] = {
#embed "../../ios/lib/Combine/Times.swift"
};
static const uint8_t lib_CommonCrypto_CommonCrypto_swift[] = {
#embed "../../ios/lib/CommonCrypto/CommonCrypto.swift"
};
static const uint8_t lib_Compression_Compression_swift[] = {
#embed "../../ios/lib/Compression/Compression.swift"
};
static const uint8_t lib_CoreFoundation_CoreFoundation_swift[] = {
#embed "../../ios/lib/CoreFoundation/CoreFoundation.swift"
};
static const uint8_t lib_Crypto_Crypto_swift[] = {
#embed "../../ios/lib/Crypto/Crypto.swift"
};
static const uint8_t lib_CryptoKit_Ciphers_swift[] = {
#embed "../../ios/lib/CryptoKit/Ciphers.swift"
};
static const uint8_t lib_CryptoKit_Curves_swift[] = {
#embed "../../ios/lib/CryptoKit/Curves.swift"
};
static const uint8_t lib_CryptoKit_Enclave_swift[] = {
#embed "../../ios/lib/CryptoKit/Enclave.swift"
};
static const uint8_t lib_CryptoKit_HPKE_swift[] = {
#embed "../../ios/lib/CryptoKit/HPKE.swift"
};
static const uint8_t lib_CryptoKit_Hashes_swift[] = {
#embed "../../ios/lib/CryptoKit/Hashes.swift"
};
static const uint8_t lib_Darwin_Apple_swift[] = {
#embed "../../ios/lib/Darwin/Apple.swift"
};
static const uint8_t lib_Darwin_Constants_swift[] = {
#embed "../../ios/lib/Darwin/Constants.swift"
};
static const uint8_t lib_Darwin_Darwin_swift[] = {
#embed "../../ios/lib/Darwin/Darwin.swift"
};
static const uint8_t lib_Darwin_Errors_swift[] = {
#embed "../../ios/lib/Darwin/Errors.swift"
};
static const uint8_t lib_Darwin_Events_swift[] = {
#embed "../../ios/lib/Darwin/Events.swift"
};
static const uint8_t lib_Darwin_Files_swift[] = {
#embed "../../ios/lib/Darwin/Files.swift"
};
static const uint8_t lib_Darwin_Folders_swift[] = {
#embed "../../ios/lib/Darwin/Folders.swift"
};
static const uint8_t lib_Darwin_Memory_swift[] = {
#embed "../../ios/lib/Darwin/Memory.swift"
};
static const uint8_t lib_Darwin_Messages_swift[] = {
#embed "../../ios/lib/Darwin/Messages.swift"
};
static const uint8_t lib_Darwin_Numbers_swift[] = {
#embed "../../ios/lib/Darwin/Numbers.swift"
};
static const uint8_t lib_Darwin_Options_swift[] = {
#embed "../../ios/lib/Darwin/Options.swift"
};
static const uint8_t lib_Darwin_Sockets_swift[] = {
#embed "../../ios/lib/Darwin/Sockets.swift"
};
static const uint8_t lib_Darwin_Texts_swift[] = {
#embed "../../ios/lib/Darwin/Texts.swift"
};
static const uint8_t lib_Darwin_Threads_swift[] = {
#embed "../../ios/lib/Darwin/Threads.swift"
};
static const uint8_t lib_Darwin_Time_swift[] = {
#embed "../../ios/lib/Darwin/Time.swift"
};
static const uint8_t lib_Darwin_Types_swift[] = {
#embed "../../ios/lib/Darwin/Types.swift"
};
static const uint8_t lib_Dispatch_Data_swift[] = {
#embed "../../ios/lib/Dispatch/Data.swift"
};
static const uint8_t lib_Dispatch_Queue_swift[] = {
#embed "../../ios/lib/Dispatch/Queue.swift"
};
static const uint8_t lib_Dispatch_Time_swift[] = {
#embed "../../ios/lib/Dispatch/Time.swift"
};
static const uint8_t lib_Foundation_AccessControl_swift[] = {
#embed "../../ios/lib/Foundation/AccessControl.swift"
};
static const uint8_t lib_Foundation_Associated_swift[] = {
#embed "../../ios/lib/Foundation/Associated.swift"
};
static const uint8_t lib_Foundation_AsyncText_swift[] = {
#embed "../../ios/lib/Foundation/AsyncText.swift"
};
static const uint8_t lib_Foundation_AttributedRanges_swift[] = {
#embed "../../ios/lib/Foundation/AttributedRanges.swift"
};
static const uint8_t lib_Foundation_AttributedString_swift[] = {
#embed "../../ios/lib/Foundation/AttributedString.swift"
};
static const uint8_t lib_Foundation_Bridge_swift[] = {
#embed "../../ios/lib/Foundation/Bridge.swift"
};
static const uint8_t lib_Foundation_Bundle_swift[] = {
#embed "../../ios/lib/Foundation/Bundle.swift"
};
static const uint8_t lib_Foundation_Calendar_swift[] = {
#embed "../../ios/lib/Foundation/Calendar.swift"
};
static const uint8_t lib_Foundation_CalendarSearch_swift[] = {
#embed "../../ios/lib/Foundation/CalendarSearch.swift"
};
static const uint8_t lib_Foundation_CharacterSet_swift[] = {
#embed "../../ios/lib/Foundation/CharacterSet.swift"
};
static const uint8_t lib_Foundation_Coder_swift[] = {
#embed "../../ios/lib/Foundation/Coder.swift"
};
static const uint8_t lib_Foundation_CodingConfiguration_swift[] = {
#embed "../../ios/lib/Foundation/CodingConfiguration.swift"
};
static const uint8_t lib_Foundation_Collections_swift[] = {
#embed "../../ios/lib/Foundation/Collections.swift"
};
static const uint8_t lib_Foundation_ComponentsStyle_swift[] = {
#embed "../../ios/lib/Foundation/ComponentsStyle.swift"
};
static const uint8_t lib_Foundation_Compressed_swift[] = {
#embed "../../ios/lib/Foundation/Compressed.swift"
};
static const uint8_t lib_Foundation_Connections_swift[] = {
#embed "../../ios/lib/Foundation/Connections.swift"
};
static const uint8_t lib_Foundation_CoreFoundation_swift[] = {
#embed "../../ios/lib/Foundation/CoreFoundation.swift"
};
static const uint8_t lib_Foundation_Credentials_swift[] = {
#embed "../../ios/lib/Foundation/Credentials.swift"
};
static const uint8_t lib_Foundation_Data_swift[] = {
#embed "../../ios/lib/Foundation/Data.swift"
};
static const uint8_t lib_Foundation_Date_swift[] = {
#embed "../../ios/lib/Foundation/Date.swift"
};
static const uint8_t lib_Foundation_DateComponentsFormatter_swift[] = {
#embed "../../ios/lib/Foundation/DateComponentsFormatter.swift"
};
static const uint8_t lib_Foundation_DateFormatter_swift[] = {
#embed "../../ios/lib/Foundation/DateFormatter.swift"
};
static const uint8_t lib_Foundation_DateIntervals_swift[] = {
#embed "../../ios/lib/Foundation/DateIntervals.swift"
};
static const uint8_t lib_Foundation_DatePattern_swift[] = {
#embed "../../ios/lib/Foundation/DatePattern.swift"
};
static const uint8_t lib_Foundation_DateStyle_swift[] = {
#embed "../../ios/lib/Foundation/DateStyle.swift"
};
static const uint8_t lib_Foundation_Decimal_swift[] = {
#embed "../../ios/lib/Foundation/Decimal.swift"
};
static const uint8_t lib_Foundation_DispatchData_swift[] = {
#embed "../../ios/lib/Foundation/DispatchData.swift"
};
static const uint8_t lib_Foundation_ErrorCodes_swift[] = {
#embed "../../ios/lib/Foundation/ErrorCodes.swift"
};
static const uint8_t lib_Foundation_Errors_swift[] = {
#embed "../../ios/lib/Foundation/Errors.swift"
};
static const uint8_t lib_Foundation_Exceptions_swift[] = {
#embed "../../ios/lib/Foundation/Exceptions.swift"
};
static const uint8_t lib_Foundation_Export_swift[] = {
#embed "../../ios/lib/Foundation/Export.swift"
};
static const uint8_t lib_Foundation_FileManager_swift[] = {
#embed "../../ios/lib/Foundation/FileManager.swift"
};
static const uint8_t lib_Foundation_FileWrapper_swift[] = {
#embed "../../ios/lib/Foundation/FileWrapper.swift"
};
static const uint8_t lib_Foundation_Files_swift[] = {
#embed "../../ios/lib/Foundation/Files.swift"
};
static const uint8_t lib_Foundation_FormatStyle_swift[] = {
#embed "../../ios/lib/Foundation/FormatStyle.swift"
};
static const uint8_t lib_Foundation_Geometry_swift[] = {
#embed "../../ios/lib/Foundation/Geometry.swift"
};
static const uint8_t lib_Foundation_Grammar_swift[] = {
#embed "../../ios/lib/Foundation/Grammar.swift"
};
static const uint8_t lib_Foundation_HTTP2_swift[] = {
#embed "../../ios/lib/Foundation/HTTP2.swift"
};
static const uint8_t lib_Foundation_ItemProvider_swift[] = {
#embed "../../ios/lib/Foundation/ItemProvider.swift"
};
static const uint8_t lib_Foundation_JSON5_swift[] = {
#embed "../../ios/lib/Foundation/JSON5.swift"
};
static const uint8_t lib_Foundation_JSONCoders_swift[] = {
#embed "../../ios/lib/Foundation/JSONCoders.swift"
};
static const uint8_t lib_Foundation_JSONText_swift[] = {
#embed "../../ios/lib/Foundation/JSONText.swift"
};
static const uint8_t lib_Foundation_Keychain_swift[] = {
#embed "../../ios/lib/Foundation/Keychain.swift"
};
static const uint8_t lib_Foundation_KeychainNames_swift[] = {
#embed "../../ios/lib/Foundation/KeychainNames.swift"
};
static const uint8_t lib_Foundation_Kinds_swift[] = {
#embed "../../ios/lib/Foundation/Kinds.swift"
};
static const uint8_t lib_Foundation_Languages_swift[] = {
#embed "../../ios/lib/Foundation/Languages.swift"
};
static const uint8_t lib_Foundation_Loading_swift[] = {
#embed "../../ios/lib/Foundation/Loading.swift"
};
static const uint8_t lib_Foundation_Locale_swift[] = {
#embed "../../ios/lib/Foundation/Locale.swift"
};
static const uint8_t lib_Foundation_LocaleNames_swift[] = {
#embed "../../ios/lib/Foundation/LocaleNames.swift"
};
static const uint8_t lib_Foundation_LocaleText_swift[] = {
#embed "../../ios/lib/Foundation/LocaleText.swift"
};
static const uint8_t lib_Foundation_Markdown_swift[] = {
#embed "../../ios/lib/Foundation/Markdown.swift"
};
static const uint8_t lib_Foundation_Measurement_swift[] = {
#embed "../../ios/lib/Foundation/Measurement.swift"
};
static const uint8_t lib_Foundation_MeasurementFormatter_swift[] = {
#embed "../../ios/lib/Foundation/MeasurementFormatter.swift"
};
static const uint8_t lib_Foundation_MeasurementStyle_swift[] = {
#embed "../../ios/lib/Foundation/MeasurementStyle.swift"
};
static const uint8_t lib_Foundation_Messages_swift[] = {
#embed "../../ios/lib/Foundation/Messages.swift"
};
static const uint8_t lib_Foundation_Mirrors_swift[] = {
#embed "../../ios/lib/Foundation/Mirrors.swift"
};
static const uint8_t lib_Foundation_NSAttributedString_swift[] = {
#embed "../../ios/lib/Foundation/NSAttributedString.swift"
};
static const uint8_t lib_Foundation_NSString_swift[] = {
#embed "../../ios/lib/Foundation/NSString.swift"
};
static const uint8_t lib_Foundation_Neighbours_swift[] = {
#embed "../../ios/lib/Foundation/Neighbours.swift"
};
static const uint8_t lib_Foundation_NetServices_swift[] = {
#embed "../../ios/lib/Foundation/NetServices.swift"
};
static const uint8_t lib_Foundation_Notifications_swift[] = {
#embed "../../ios/lib/Foundation/Notifications.swift"
};
static const uint8_t lib_Foundation_NumberFormatter_swift[] = {
#embed "../../ios/lib/Foundation/NumberFormatter.swift"
};
static const uint8_t lib_Foundation_NumberText_swift[] = {
#embed "../../ios/lib/Foundation/NumberText.swift"
};
static const uint8_t lib_Foundation_NumberWords_swift[] = {
#embed "../../ios/lib/Foundation/NumberWords.swift"
};
static const uint8_t lib_Foundation_Objects_swift[] = {
#embed "../../ios/lib/Foundation/Objects.swift"
};
static const uint8_t lib_Foundation_Operation_swift[] = {
#embed "../../ios/lib/Foundation/Operation.swift"
};
static const uint8_t lib_Foundation_Paths_swift[] = {
#embed "../../ios/lib/Foundation/Paths.swift"
};
static const uint8_t lib_Foundation_Permissions_swift[] = {
#embed "../../ios/lib/Foundation/Permissions.swift"
};
static const uint8_t lib_Foundation_PersonNames_swift[] = {
#embed "../../ios/lib/Foundation/PersonNames.swift"
};
static const uint8_t lib_Foundation_Places_swift[] = {
#embed "../../ios/lib/Foundation/Places.swift"
};
static const uint8_t lib_Foundation_Predicate_swift[] = {
#embed "../../ios/lib/Foundation/Predicate.swift"
};
static const uint8_t lib_Foundation_Predicates_swift[] = {
#embed "../../ios/lib/Foundation/Predicates.swift"
};
static const uint8_t lib_Foundation_Process_swift[] = {
#embed "../../ios/lib/Foundation/Process.swift"
};
static const uint8_t lib_Foundation_Progress_swift[] = {
#embed "../../ios/lib/Foundation/Progress.swift"
};
static const uint8_t lib_Foundation_PropertyList_swift[] = {
#embed "../../ios/lib/Foundation/PropertyList.swift"
};
static const uint8_t lib_Foundation_PropertyListCoders_swift[] = {
#embed "../../ios/lib/Foundation/PropertyListCoders.swift"
};
static const uint8_t lib_Foundation_Ranges_swift[] = {
#embed "../../ios/lib/Foundation/Ranges.swift"
};
static const uint8_t lib_Foundation_RegexParts_swift[] = {
#embed "../../ios/lib/Foundation/RegexParts.swift"
};
static const uint8_t lib_Foundation_RegularExpression_swift[] = {
#embed "../../ios/lib/Foundation/RegularExpression.swift"
};
static const uint8_t lib_Foundation_Requests_swift[] = {
#embed "../../ios/lib/Foundation/Requests.swift"
};
static const uint8_t lib_Foundation_RunLoop_swift[] = {
#embed "../../ios/lib/Foundation/RunLoop.swift"
};
static const uint8_t lib_Foundation_Runtime_swift[] = {
#embed "../../ios/lib/Foundation/Runtime.swift"
};
static const uint8_t lib_Foundation_Scanner_swift[] = {
#embed "../../ios/lib/Foundation/Scanner.swift"
};
static const uint8_t lib_Foundation_SecKeys_swift[] = {
#embed "../../ios/lib/Foundation/SecKeys.swift"
};
static const uint8_t lib_Foundation_SecTexts_swift[] = {
#embed "../../ios/lib/Foundation/SecTexts.swift"
};
static const uint8_t lib_Foundation_Sharing_swift[] = {
#embed "../../ios/lib/Foundation/Sharing.swift"
};
static const uint8_t lib_Foundation_Snapshots_swift[] = {
#embed "../../ios/lib/Foundation/Snapshots.swift"
};
static const uint8_t lib_Foundation_SocketStreams_swift[] = {
#embed "../../ios/lib/Foundation/SocketStreams.swift"
};
static const uint8_t lib_Foundation_Sockets_swift[] = {
#embed "../../ios/lib/Foundation/Sockets.swift"
};
static const uint8_t lib_Foundation_Sorting_swift[] = {
#embed "../../ios/lib/Foundation/Sorting.swift"
};
static const uint8_t lib_Foundation_Streams_swift[] = {
#embed "../../ios/lib/Foundation/Streams.swift"
};
static const uint8_t lib_Foundation_StringEncoding_swift[] = {
#embed "../../ios/lib/Foundation/StringEncoding.swift"
};
static const uint8_t lib_Foundation_StringFormat_swift[] = {
#embed "../../ios/lib/Foundation/StringFormat.swift"
};
static const uint8_t lib_Foundation_StringMore_swift[] = {
#embed "../../ios/lib/Foundation/StringMore.swift"
};
static const uint8_t lib_Foundation_StringSearch_swift[] = {
#embed "../../ios/lib/Foundation/StringSearch.swift"
};
static const uint8_t lib_Foundation_Thread_swift[] = {
#embed "../../ios/lib/Foundation/Thread.swift"
};
static const uint8_t lib_Foundation_TimeZone_swift[] = {
#embed "../../ios/lib/Foundation/TimeZone.swift"
};
static const uint8_t lib_Foundation_Transforms_swift[] = {
#embed "../../ios/lib/Foundation/Transforms.swift"
};
static const uint8_t lib_Foundation_Truncating_swift[] = {
#embed "../../ios/lib/Foundation/Truncating.swift"
};
static const uint8_t lib_Foundation_Trust_swift[] = {
#embed "../../ios/lib/Foundation/Trust.swift"
};
static const uint8_t lib_Foundation_URL_swift[] = {
#embed "../../ios/lib/Foundation/URL.swift"
};
static const uint8_t lib_Foundation_URLCache_swift[] = {
#embed "../../ios/lib/Foundation/URLCache.swift"
};
static const uint8_t lib_Foundation_URLParts_swift[] = {
#embed "../../ios/lib/Foundation/URLParts.swift"
};
static const uint8_t lib_Foundation_URLProtocol_swift[] = {
#embed "../../ios/lib/Foundation/URLProtocol.swift"
};
static const uint8_t lib_Foundation_URLResource_swift[] = {
#embed "../../ios/lib/Foundation/URLResource.swift"
};
static const uint8_t lib_Foundation_URLSession_swift[] = {
#embed "../../ios/lib/Foundation/URLSession.swift"
};
static const uint8_t lib_Foundation_URLStyle_swift[] = {
#embed "../../ios/lib/Foundation/URLStyle.swift"
};
static const uint8_t lib_Foundation_UUID_swift[] = {
#embed "../../ios/lib/Foundation/UUID.swift"
};
static const uint8_t lib_Foundation_Ubiquitous_swift[] = {
#embed "../../ios/lib/Foundation/Ubiquitous.swift"
};
static const uint8_t lib_Foundation_Units_swift[] = {
#embed "../../ios/lib/Foundation/Units.swift"
};
static const uint8_t lib_Foundation_UserDefaults_swift[] = {
#embed "../../ios/lib/Foundation/UserDefaults.swift"
};
static const uint8_t lib_Foundation_ValueTransformer_swift[] = {
#embed "../../ios/lib/Foundation/ValueTransformer.swift"
};
static const uint8_t lib_Foundation_Wording_swift[] = {
#embed "../../ios/lib/Foundation/Wording.swift"
};
static const uint8_t lib_Foundation_XMLParser_swift[] = {
#embed "../../ios/lib/Foundation/XMLParser.swift"
};
static const uint8_t lib_Native_Crypt_swift[] = {
#embed "../../ios/lib/Native/Crypt.swift"
};
static const uint8_t lib_Native_DER_swift[] = {
#embed "../../ios/lib/Native/DER.swift"
};
static const uint8_t lib_Native_Interfaces_swift[] = {
#embed "../../ios/lib/Native/Interfaces.swift"
};
static const uint8_t lib_Native_Keys_swift[] = {
#embed "../../ios/lib/Native/Keys.swift"
};
static const uint8_t lib_Native_Named_swift[] = {
#embed "../../ios/lib/Native/Named.swift"
};
static const uint8_t lib_Native_Names_swift[] = {
#embed "../../ios/lib/Native/Names.swift"
};
static const uint8_t lib_Native_Secure_swift[] = {
#embed "../../ios/lib/Native/Secure.swift"
};
static const uint8_t lib_Native_Shapes_swift[] = {
#embed "../../ios/lib/Native/Shapes.swift"
};
static const uint8_t lib_Native_Sockets_swift[] = {
#embed "../../ios/lib/Native/Sockets.swift"
};
static const uint8_t lib_Native_System_swift[] = {
#embed "../../ios/lib/Native/System.swift"
};
static const uint8_t lib_Native_Unpacker_swift[] = {
#embed "../../ios/lib/Native/Unpacker.swift"
};
static const uint8_t lib_Native_Unready_swift[] = {
#embed "../../ios/lib/Native/Unready.swift"
};
static const uint8_t lib_Native_Waiting_swift[] = {
#embed "../../ios/lib/Native/Waiting.swift"
};
static const uint8_t lib_OSLog_OSLog_swift[] = {
#embed "../../ios/lib/OSLog/OSLog.swift"
};
static const uint8_t lib_ObjectiveC_ObjectiveC_swift[] = {
#embed "../../ios/lib/ObjectiveC/ObjectiveC.swift"
};
static const uint8_t lib_Observation_Observation_swift[] = {
#embed "../../ios/lib/Observation/Observation.swift"
};
static const uint8_t lib_PackageDescription_PackageDescription_swift[] = {
#embed "../../ios/lib/PackageDescription/PackageDescription.swift"
};
static const uint8_t lib_PackageDescription_Targets_swift[] = {
#embed "../../ios/lib/PackageDescription/Targets.swift"
};
static const uint8_t lib_Regex_Engine_swift[] = {
#embed "../../ios/lib/Regex/Engine.swift"
};
static const uint8_t lib_Regex_Kinds_swift[] = {
#embed "../../ios/lib/Regex/Kinds.swift"
};
static const uint8_t lib_Regex_Parser_swift[] = {
#embed "../../ios/lib/Regex/Parser.swift"
};
static const uint8_t lib_Regex_Regex_swift[] = {
#embed "../../ios/lib/Regex/Regex.swift"
};
static const uint8_t lib_Regex_Tree_swift[] = {
#embed "../../ios/lib/Regex/Tree.swift"
};
static const uint8_t lib_RegexBuilder_RegexBuilder_swift[] = {
#embed "../../ios/lib/RegexBuilder/RegexBuilder.swift"
};
static const uint8_t lib_Swift_Array_swift[] = {
#embed "../../ios/lib/Swift/Array.swift"
};
static const uint8_t lib_Swift_Codable_swift[] = {
#embed "../../ios/lib/Swift/Codable.swift"
};
static const uint8_t lib_Swift_Collection_swift[] = {
#embed "../../ios/lib/Swift/Collection.swift"
};
static const uint8_t lib_Swift_Concurrency_swift[] = {
#embed "../../ios/lib/Swift/Concurrency.swift"
};
static const uint8_t lib_Swift_Core_swift[] = {
#embed "../../ios/lib/Swift/Core.swift"
};
static const uint8_t lib_Swift_Dictionary_swift[] = {
#embed "../../ios/lib/Swift/Dictionary.swift"
};
static const uint8_t lib_Swift_Differences_swift[] = {
#embed "../../ios/lib/Swift/Differences.swift"
};
static const uint8_t lib_Swift_Floats_swift[] = {
#embed "../../ios/lib/Swift/Floats.swift"
};
static const uint8_t lib_Swift_InlineArray_swift[] = {
#embed "../../ios/lib/Swift/InlineArray.swift"
};
static const uint8_t lib_Swift_Integers_swift[] = {
#embed "../../ios/lib/Swift/Integers.swift"
};
static const uint8_t lib_Swift_KeyPath_swift[] = {
#embed "../../ios/lib/Swift/KeyPath.swift"
};
static const uint8_t lib_Swift_Lazy_swift[] = {
#embed "../../ios/lib/Swift/Lazy.swift"
};
static const uint8_t lib_Swift_Memory_swift[] = {
#embed "../../ios/lib/Swift/Memory.swift"
};
static const uint8_t lib_Swift_Numbers_swift[] = {
#embed "../../ios/lib/Swift/Numbers.swift"
};
static const uint8_t lib_Swift_Optional_swift[] = {
#embed "../../ios/lib/Swift/Optional.swift"
};
static const uint8_t lib_Swift_Output_swift[] = {
#embed "../../ios/lib/Swift/Output.swift"
};
static const uint8_t lib_Swift_Pointers_swift[] = {
#embed "../../ios/lib/Swift/Pointers.swift"
};
static const uint8_t lib_Swift_Range_swift[] = {
#embed "../../ios/lib/Swift/Range.swift"
};
static const uint8_t lib_Swift_RangeSets_swift[] = {
#embed "../../ios/lib/Swift/RangeSets.swift"
};
static const uint8_t lib_Swift_ScalarNames_swift[] = {
#embed "../../ios/lib/Swift/ScalarNames.swift"
};
static const uint8_t lib_Swift_Sequence_swift[] = {
#embed "../../ios/lib/Swift/Sequence.swift"
};
static const uint8_t lib_Swift_Span_swift[] = {
#embed "../../ios/lib/Swift/Span.swift"
};
static const uint8_t lib_Swift_String_swift[] = {
#embed "../../ios/lib/Swift/String.swift"
};
static const uint8_t lib_Swift_Unicode_swift[] = {
#embed "../../ios/lib/Swift/Unicode.swift"
};
static const uint8_t lib_Swift_Vectors_swift[] = {
#embed "../../ios/lib/Swift/Vectors.swift"
};
static const uint8_t lib_Swift_Views_swift[] = {
#embed "../../ios/lib/Swift/Views.swift"
};
static const uint8_t lib_Swift_Wide_swift[] = {
#embed "../../ios/lib/Swift/Wide.swift"
};
static const uint8_t lib_Synchronization_Atomic_swift[] = {
#embed "../../ios/lib/Synchronization/Atomic.swift"
};
static const uint8_t lib_Synchronization_Mutex_swift[] = {
#embed "../../ios/lib/Synchronization/Mutex.swift"
};
static const uint8_t lib_Synchronization_Values_swift[] = {
#embed "../../ios/lib/Synchronization/Values.swift"
};
static const uint8_t lib___C_Streams_swift[] = {
#embed "../../ios/lib/__C/Streams.swift"
};
static const uint8_t lib_os_os_swift[] = {
#embed "../../ios/lib/os/os.swift"
};
static const uint8_t lib_simd_Functions_swift[] = {
#embed "../../ios/lib/simd/Functions.swift"
};
static const uint8_t lib_simd_Lengths_swift[] = {
#embed "../../ios/lib/simd/Lengths.swift"
};
static const uint8_t lib_simd_Matrices_swift[] = {
#embed "../../ios/lib/simd/Matrices.swift"
};
static const uint8_t lib_simd_Names_swift[] = {
#embed "../../ios/lib/simd/Names.swift"
};
static const uint8_t lib_simd_Quaternions_swift[] = {
#embed "../../ios/lib/simd/Quaternions.swift"
};
static const uint8_t modules_AVFAudio_AVFAudio_swift[] = {
#embed "../../ios/modules/AVFAudio/AVFAudio.swift"
};
static const uint8_t modules_AVFAudio_Films_swift[] = {
#embed "../../ios/modules/AVFAudio/Films.swift"
};
static const uint8_t modules_AVFAudio_Tapes_swift[] = {
#embed "../../ios/modules/AVFAudio/Tapes.swift"
};
static const uint8_t modules_AVFoundation_AVFoundation_swift[] = {
#embed "../../ios/modules/AVFoundation/AVFoundation.swift"
};
static const uint8_t modules_AVFoundation_Capture_swift[] = {
#embed "../../ios/modules/AVFoundation/Capture.swift"
};
static const uint8_t modules_AVFoundation_Films_swift[] = {
#embed "../../ios/modules/AVFoundation/Films.swift"
};
static const uint8_t modules_AVFoundation_Player_swift[] = {
#embed "../../ios/modules/AVFoundation/Player.swift"
};
static const uint8_t modules_AVKit_AVKit_swift[] = {
#embed "../../ios/modules/AVKit/AVKit.swift"
};
static const uint8_t modules_Accelerate_Lines_swift[] = {
#embed "../../ios/modules/Accelerate/Lines.swift"
};
static const uint8_t modules_Accelerate_Numbers_swift[] = {
#embed "../../ios/modules/Accelerate/Numbers.swift"
};
static const uint8_t modules_Accelerate_Pictures_swift[] = {
#embed "../../ios/modules/Accelerate/Pictures.swift"
};
static const uint8_t modules_Accelerate_Waves_swift[] = {
#embed "../../ios/modules/Accelerate/Waves.swift"
};
static const uint8_t modules_Accessibility_Accessibility_swift[] = {
#embed "../../ios/modules/Accessibility/Accessibility.swift"
};
static const uint8_t modules_Accessibility_Charts_swift[] = {
#embed "../../ios/modules/Accessibility/Charts.swift"
};
static const uint8_t modules_ActivityKit_Activities_swift[] = {
#embed "../../ios/modules/ActivityKit/Activities.swift"
};
static const uint8_t modules_AdServices_AdServices_swift[] = {
#embed "../../ios/modules/AdServices/AdServices.swift"
};
static const uint8_t modules_AdSupport_AdSupport_swift[] = {
#embed "../../ios/modules/AdSupport/AdSupport.swift"
};
static const uint8_t modules_AppIntents_Entities_swift[] = {
#embed "../../ios/modules/AppIntents/Entities.swift"
};
static const uint8_t modules_AppIntents_Intents_swift[] = {
#embed "../../ios/modules/AppIntents/Intents.swift"
};
static const uint8_t modules_AppIntents_Summaries_swift[] = {
#embed "../../ios/modules/AppIntents/Summaries.swift"
};
static const uint8_t modules_AppIntents_Views_swift[] = {
#embed "../../ios/modules/AppIntents/Views.swift"
};
static const uint8_t modules_AppIntents_Words_swift[] = {
#embed "../../ios/modules/AppIntents/Words.swift"
};
static const uint8_t modules_AppTrackingTransparency_AppTrackingTransparency_swift[] = {
#embed "../../ios/modules/AppTrackingTransparency/AppTrackingTransparency.swift"
};
static const uint8_t modules_AudioToolbox_AudioToolbox_swift[] = {
#embed "../../ios/modules/AudioToolbox/AudioToolbox.swift"
};
static const uint8_t modules_AuthenticationServices_Authorization_swift[] = {
#embed "../../ios/modules/AuthenticationServices/Authorization.swift"
};
static const uint8_t modules_AuthenticationServices_Views_swift[] = {
#embed "../../ios/modules/AuthenticationServices/Views.swift"
};
static const uint8_t modules_BackgroundTasks_BackgroundTasks_swift[] = {
#embed "../../ios/modules/BackgroundTasks/BackgroundTasks.swift"
};
static const uint8_t modules_CallKit_CallKit_swift[] = {
#embed "../../ios/modules/CallKit/CallKit.swift"
};
static const uint8_t modules_Charts_Axis_swift[] = {
#embed "../../ios/modules/Charts/Axis.swift"
};
static const uint8_t modules_Charts_Chart_swift[] = {
#embed "../../ios/modules/Charts/Chart.swift"
};
static const uint8_t modules_Charts_Content_swift[] = {
#embed "../../ios/modules/Charts/Content.swift"
};
static const uint8_t modules_Charts_Curves_swift[] = {
#embed "../../ios/modules/Charts/Curves.swift"
};
static const uint8_t modules_Charts_Marks_swift[] = {
#embed "../../ios/modules/Charts/Marks.swift"
};
static const uint8_t modules_Charts_Measures_swift[] = {
#embed "../../ios/modules/Charts/Measures.swift"
};
static const uint8_t modules_Charts_Places_swift[] = {
#embed "../../ios/modules/Charts/Places.swift"
};
static const uint8_t modules_Charts_Plots_swift[] = {
#embed "../../ios/modules/Charts/Plots.swift"
};
static const uint8_t modules_Charts_Plottable_swift[] = {
#embed "../../ios/modules/Charts/Plottable.swift"
};
static const uint8_t modules_Charts_Proxy_swift[] = {
#embed "../../ios/modules/Charts/Proxy.swift"
};
static const uint8_t modules_Charts_Scales_swift[] = {
#embed "../../ios/modules/Charts/Scales.swift"
};
static const uint8_t modules_Charts_Solved_swift[] = {
#embed "../../ios/modules/Charts/Solved.swift"
};
static const uint8_t modules_Charts_Symbols_swift[] = {
#embed "../../ios/modules/Charts/Symbols.swift"
};
static const uint8_t modules_Charts_Ticks_swift[] = {
#embed "../../ios/modules/Charts/Ticks.swift"
};
static const uint8_t modules_CloudKit_Databases_swift[] = {
#embed "../../ios/modules/CloudKit/Databases.swift"
};
static const uint8_t modules_CloudKit_Records_swift[] = {
#embed "../../ios/modules/CloudKit/Records.swift"
};
static const uint8_t modules_Contacts_Contact_swift[] = {
#embed "../../ios/modules/Contacts/Contact.swift"
};
static const uint8_t modules_Contacts_Store_swift[] = {
#embed "../../ios/modules/Contacts/Store.swift"
};
static const uint8_t modules_ContactsUI_ContactsUI_swift[] = {
#embed "../../ios/modules/ContactsUI/ContactsUI.swift"
};
static const uint8_t modules_CoreBluetooth_CoreBluetooth_swift[] = {
#embed "../../ios/modules/CoreBluetooth/CoreBluetooth.swift"
};
static const uint8_t modules_CoreData_Batch_swift[] = {
#embed "../../ios/modules/CoreData/Batch.swift"
};
static const uint8_t modules_CoreData_Context_swift[] = {
#embed "../../ios/modules/CoreData/Context.swift"
};
static const uint8_t modules_CoreData_Controller_swift[] = {
#embed "../../ios/modules/CoreData/Controller.swift"
};
static const uint8_t modules_CoreData_Coordinator_swift[] = {
#embed "../../ios/modules/CoreData/Coordinator.swift"
};
static const uint8_t modules_CoreData_Errors_swift[] = {
#embed "../../ios/modules/CoreData/Errors.swift"
};
static const uint8_t modules_CoreData_Fetch_swift[] = {
#embed "../../ios/modules/CoreData/Fetch.swift"
};
static const uint8_t modules_CoreData_File_swift[] = {
#embed "../../ios/modules/CoreData/File.swift"
};
static const uint8_t modules_CoreData_Inquiry_swift[] = {
#embed "../../ios/modules/CoreData/Inquiry.swift"
};
static const uint8_t modules_CoreData_Managed_swift[] = {
#embed "../../ios/modules/CoreData/Managed.swift"
};
static const uint8_t modules_CoreData_Merge_swift[] = {
#embed "../../ios/modules/CoreData/Merge.swift"
};
static const uint8_t modules_CoreData_Migration_swift[] = {
#embed "../../ios/modules/CoreData/Migration.swift"
};
static const uint8_t modules_CoreData_Model_swift[] = {
#embed "../../ios/modules/CoreData/Model.swift"
};
static const uint8_t modules_CoreData_ModelFile_swift[] = {
#embed "../../ios/modules/CoreData/ModelFile.swift"
};
static const uint8_t modules_CoreData_Object_swift[] = {
#embed "../../ios/modules/CoreData/Object.swift"
};
static const uint8_t modules_CoreData_Question_swift[] = {
#embed "../../ios/modules/CoreData/Question.swift"
};
static const uint8_t modules_CoreData_Shelf_swift[] = {
#embed "../../ios/modules/CoreData/Shelf.swift"
};
static const uint8_t modules_CoreData_Turning_swift[] = {
#embed "../../ios/modules/CoreData/Turning.swift"
};
static const uint8_t modules_CoreData_Values_swift[] = {
#embed "../../ios/modules/CoreData/Values.swift"
};
static const uint8_t modules_CoreData_Written_swift[] = {
#embed "../../ios/modules/CoreData/Written.swift"
};
static const uint8_t modules_CoreGraphics_Color_swift[] = {
#embed "../../ios/modules/CoreGraphics/Color.swift"
};
static const uint8_t modules_CoreGraphics_Context_swift[] = {
#embed "../../ios/modules/CoreGraphics/Context.swift"
};
static const uint8_t modules_CoreGraphics_Corners_swift[] = {
#embed "../../ios/modules/CoreGraphics/Corners.swift"
};
static const uint8_t modules_CoreGraphics_DisplayList_swift[] = {
#embed "../../ios/modules/CoreGraphics/DisplayList.swift"
};
static const uint8_t modules_CoreGraphics_Fax_swift[] = {
#embed "../../ios/modules/CoreGraphics/Fax.swift"
};
static const uint8_t modules_CoreGraphics_Image_swift[] = {
#embed "../../ios/modules/CoreGraphics/Image.swift"
};
static const uint8_t modules_CoreGraphics_Inks_swift[] = {
#embed "../../ios/modules/CoreGraphics/Inks.swift"
};
static const uint8_t modules_CoreGraphics_Kinds_swift[] = {
#embed "../../ios/modules/CoreGraphics/Kinds.swift"
};
static const uint8_t modules_CoreGraphics_Layer_swift[] = {
#embed "../../ios/modules/CoreGraphics/Layer.swift"
};
static const uint8_t modules_CoreGraphics_OldFont_swift[] = {
#embed "../../ios/modules/CoreGraphics/OldFont.swift"
};
static const uint8_t modules_CoreGraphics_PDFColor_swift[] = {
#embed "../../ios/modules/CoreGraphics/PDFColor.swift"
};
static const uint8_t modules_CoreGraphics_PDFDrawing_swift[] = {
#embed "../../ios/modules/CoreGraphics/PDFDrawing.swift"
};
static const uint8_t modules_CoreGraphics_PDFFile_swift[] = {
#embed "../../ios/modules/CoreGraphics/PDFFile.swift"
};
static const uint8_t modules_CoreGraphics_PDFFont_swift[] = {
#embed "../../ios/modules/CoreGraphics/PDFFont.swift"
};
static const uint8_t modules_CoreGraphics_PDFKey_swift[] = {
#embed "../../ios/modules/CoreGraphics/PDFKey.swift"
};
static const uint8_t modules_CoreGraphics_PDFKeys_swift[] = {
#embed "../../ios/modules/CoreGraphics/PDFKeys.swift"
};
static const uint8_t modules_CoreGraphics_PDFNames_swift[] = {
#embed "../../ios/modules/CoreGraphics/PDFNames.swift"
};
static const uint8_t modules_CoreGraphics_PDFPages_swift[] = {
#embed "../../ios/modules/CoreGraphics/PDFPages.swift"
};
static const uint8_t modules_CoreGraphics_PDFPicture_swift[] = {
#embed "../../ios/modules/CoreGraphics/PDFPicture.swift"
};
static const uint8_t modules_CoreGraphics_PDFWriting_swift[] = {
#embed "../../ios/modules/CoreGraphics/PDFWriting.swift"
};
static const uint8_t modules_CoreGraphics_Painter_swift[] = {
#embed "../../ios/modules/CoreGraphics/Painter.swift"
};
static const uint8_t modules_CoreGraphics_Path_swift[] = {
#embed "../../ios/modules/CoreGraphics/Path.swift"
};
static const uint8_t modules_CoreGraphics_PictureFile_swift[] = {
#embed "../../ios/modules/CoreGraphics/PictureFile.swift"
};
static const uint8_t modules_CoreGraphics_Pixels_swift[] = {
#embed "../../ios/modules/CoreGraphics/Pixels.swift"
};
static const uint8_t modules_CoreGraphics_PlainWords_swift[] = {
#embed "../../ios/modules/CoreGraphics/PlainWords.swift"
};
static const uint8_t modules_CoreGraphics_Regions_swift[] = {
#embed "../../ios/modules/CoreGraphics/Regions.swift"
};
static const uint8_t modules_CoreGraphics_Shading_swift[] = {
#embed "../../ios/modules/CoreGraphics/Shading.swift"
};
static const uint8_t modules_CoreHaptics_CoreHaptics_swift[] = {
#embed "../../ios/modules/CoreHaptics/CoreHaptics.swift"
};
static const uint8_t modules_CoreImage_Blurs_swift[] = {
#embed "../../ios/modules/CoreImage/Blurs.swift"
};
static const uint8_t modules_CoreImage_BuiltIns_swift[] = {
#embed "../../ios/modules/CoreImage/BuiltIns.swift"
};
static const uint8_t modules_CoreImage_Codes_swift[] = {
#embed "../../ios/modules/CoreImage/Codes.swift"
};
static const uint8_t modules_CoreImage_Context_swift[] = {
#embed "../../ios/modules/CoreImage/Context.swift"
};
static const uint8_t modules_CoreImage_Descriptors_swift[] = {
#embed "../../ios/modules/CoreImage/Descriptors.swift"
};
static const uint8_t modules_CoreImage_Filter_swift[] = {
#embed "../../ios/modules/CoreImage/Filter.swift"
};
static const uint8_t modules_CoreImage_Image_swift[] = {
#embed "../../ios/modules/CoreImage/Image.swift"
};
static const uint8_t modules_CoreImage_Kit_swift[] = {
#embed "../../ios/modules/CoreImage/Kit.swift"
};
static const uint8_t modules_CoreImage_Looks_swift[] = {
#embed "../../ios/modules/CoreImage/Looks.swift"
};
static const uint8_t modules_CoreImage_Makers_swift[] = {
#embed "../../ios/modules/CoreImage/Makers.swift"
};
static const uint8_t modules_CoreImage_Pieces_swift[] = {
#embed "../../ios/modules/CoreImage/Pieces.swift"
};
static const uint8_t modules_CoreImage_Shapes_swift[] = {
#embed "../../ios/modules/CoreImage/Shapes.swift"
};
static const uint8_t modules_CoreImage_Table_swift[] = {
#embed "../../ios/modules/CoreImage/Table.swift"
};
static const uint8_t modules_CoreImage_Values_swift[] = {
#embed "../../ios/modules/CoreImage/Values.swift"
};
static const uint8_t modules_CoreLocation_Live_swift[] = {
#embed "../../ios/modules/CoreLocation/Live.swift"
};
static const uint8_t modules_CoreLocation_Manager_swift[] = {
#embed "../../ios/modules/CoreLocation/Manager.swift"
};
static const uint8_t modules_CoreLocation_Values_swift[] = {
#embed "../../ios/modules/CoreLocation/Values.swift"
};
static const uint8_t modules_CoreLocationUI_CoreLocationUI_swift[] = {
#embed "../../ios/modules/CoreLocationUI/CoreLocationUI.swift"
};
static const uint8_t modules_CoreMedia_CoreMedia_swift[] = {
#embed "../../ios/modules/CoreMedia/CoreMedia.swift"
};
static const uint8_t modules_CoreMotion_CoreMotion_swift[] = {
#embed "../../ios/modules/CoreMotion/CoreMotion.swift"
};
static const uint8_t modules_CoreServices_CoreServices_swift[] = {
#embed "../../ios/modules/CoreServices/CoreServices.swift"
};
static const uint8_t modules_CoreSpotlight_CoreSpotlight_swift[] = {
#embed "../../ios/modules/CoreSpotlight/CoreSpotlight.swift"
};
static const uint8_t modules_CoreTelephony_CoreTelephony_swift[] = {
#embed "../../ios/modules/CoreTelephony/CoreTelephony.swift"
};
static const uint8_t modules_CoreText_Beside_swift[] = {
#embed "../../ios/modules/CoreText/Beside.swift"
};
static const uint8_t modules_CoreText_Breaks_swift[] = {
#embed "../../ios/modules/CoreText/Breaks.swift"
};
static const uint8_t modules_CoreText_CoreText_swift[] = {
#embed "../../ios/modules/CoreText/CoreText.swift"
};
static const uint8_t modules_CoreText_Cut_swift[] = {
#embed "../../ios/modules/CoreText/Cut.swift"
};
static const uint8_t modules_CoreText_Drawing_swift[] = {
#embed "../../ios/modules/CoreText/Drawing.swift"
};
static const uint8_t modules_CoreText_FaceTables_swift[] = {
#embed "../../ios/modules/CoreText/FaceTables.swift"
};
static const uint8_t modules_CoreText_Faces_swift[] = {
#embed "../../ios/modules/CoreText/Faces.swift"
};
static const uint8_t modules_CoreText_Font_swift[] = {
#embed "../../ios/modules/CoreText/Font.swift"
};
static const uint8_t modules_CoreText_Forms_swift[] = {
#embed "../../ios/modules/CoreText/Forms.swift"
};
static const uint8_t modules_CoreText_Frames_swift[] = {
#embed "../../ios/modules/CoreText/Frames.swift"
};
static const uint8_t modules_CoreText_GraphicsFont_swift[] = {
#embed "../../ios/modules/CoreText/GraphicsFont.swift"
};
static const uint8_t modules_CoreText_Joined_swift[] = {
#embed "../../ios/modules/CoreText/Joined.swift"
};
static const uint8_t modules_CoreText_Letters_swift[] = {
#embed "../../ios/modules/CoreText/Letters.swift"
};
static const uint8_t modules_CoreText_Pairs_swift[] = {
#embed "../../ios/modules/CoreText/Pairs.swift"
};
static const uint8_t modules_CoreText_Scripts_swift[] = {
#embed "../../ios/modules/CoreText/Scripts.swift"
};
static const uint8_t modules_CoreText_Signs_swift[] = {
#embed "../../ios/modules/CoreText/Signs.swift"
};
static const uint8_t modules_CoreText_Systems_swift[] = {
#embed "../../ios/modules/CoreText/Systems.swift"
};
static const uint8_t modules_CoreText_Ways_swift[] = {
#embed "../../ios/modules/CoreText/Ways.swift"
};
static const uint8_t modules_CoreText_Widths_swift[] = {
#embed "../../ios/modules/CoreText/Widths.swift"
};
static const uint8_t modules_CoreTransferable_CoreTransferable_swift[] = {
#embed "../../ios/modules/CoreTransferable/CoreTransferable.swift"
};
static const uint8_t modules_CoreVideo_CoreVideo_swift[] = {
#embed "../../ios/modules/CoreVideo/CoreVideo.swift"
};
static const uint8_t modules_DeveloperToolsSupport_Resources_swift[] = {
#embed "../../ios/modules/DeveloperToolsSupport/Resources.swift"
};
static const uint8_t modules_DeviceCheck_DeviceCheck_swift[] = {
#embed "../../ios/modules/DeviceCheck/DeviceCheck.swift"
};
static const uint8_t modules_EventKit_Store_swift[] = {
#embed "../../ios/modules/EventKit/Store.swift"
};
static const uint8_t modules_EventKit_Things_swift[] = {
#embed "../../ios/modules/EventKit/Things.swift"
};
static const uint8_t modules_EventKitUI_Controllers_swift[] = {
#embed "../../ios/modules/EventKitUI/Controllers.swift"
};
static const uint8_t modules_FoundationModels_Content_swift[] = {
#embed "../../ios/modules/FoundationModels/Content.swift"
};
static const uint8_t modules_FoundationModels_Session_swift[] = {
#embed "../../ios/modules/FoundationModels/Session.swift"
};
static const uint8_t modules_GameController_GameController_swift[] = {
#embed "../../ios/modules/GameController/GameController.swift"
};
static const uint8_t modules_GameKit_GameKit_swift[] = {
#embed "../../ios/modules/GameKit/GameKit.swift"
};
static const uint8_t modules_GameplayKit_Chance_swift[] = {
#embed "../../ios/modules/GameplayKit/Chance.swift"
};
static const uint8_t modules_GameplayKit_Worlds_swift[] = {
#embed "../../ios/modules/GameplayKit/Worlds.swift"
};
static const uint8_t modules_HealthKit_Queries_swift[] = {
#embed "../../ios/modules/HealthKit/Queries.swift"
};
static const uint8_t modules_HealthKit_Samples_swift[] = {
#embed "../../ios/modules/HealthKit/Samples.swift"
};
static const uint8_t modules_HealthKit_Store_swift[] = {
#embed "../../ios/modules/HealthKit/Store.swift"
};
static const uint8_t modules_HealthKit_Types_swift[] = {
#embed "../../ios/modules/HealthKit/Types.swift"
};
static const uint8_t modules_HealthKit_Units_swift[] = {
#embed "../../ios/modules/HealthKit/Units.swift"
};
static const uint8_t modules_HealthKit_Workouts_swift[] = {
#embed "../../ios/modules/HealthKit/Workouts.swift"
};
static const uint8_t modules_ImageIO_Files_swift[] = {
#embed "../../ios/modules/ImageIO/Files.swift"
};
static const uint8_t modules_ImageIO_ImageIO_swift[] = {
#embed "../../ios/modules/ImageIO/ImageIO.swift"
};
static const uint8_t modules_ImageIO_Keys_swift[] = {
#embed "../../ios/modules/ImageIO/Keys.swift"
};
static const uint8_t modules_ImageIO_Notes_swift[] = {
#embed "../../ios/modules/ImageIO/Notes.swift"
};
static const uint8_t modules_Intents_Intents_swift[] = {
#embed "../../ios/modules/Intents/Intents.swift"
};
static const uint8_t modules_IntentsUI_IntentsUI_swift[] = {
#embed "../../ios/modules/IntentsUI/IntentsUI.swift"
};
static const uint8_t modules_JavaScriptCore_Functions_swift[] = {
#embed "../../ios/modules/JavaScriptCore/Functions.swift"
};
static const uint8_t modules_JavaScriptCore_JSContext_swift[] = {
#embed "../../ios/modules/JavaScriptCore/JSContext.swift"
};
static const uint8_t modules_JavaScriptCore_JSExport_swift[] = {
#embed "../../ios/modules/JavaScriptCore/JSExport.swift"
};
static const uint8_t modules_JavaScriptCore_JSValue_swift[] = {
#embed "../../ios/modules/JavaScriptCore/JSValue.swift"
};
static const uint8_t modules_JavaScriptCore_JSVirtualMachine_swift[] = {
#embed "../../ios/modules/JavaScriptCore/JSVirtualMachine.swift"
};
static const uint8_t modules_JavaScriptCore_Wire_swift[] = {
#embed "../../ios/modules/JavaScriptCore/Wire.swift"
};
static const uint8_t modules_LinkPresentation_LinkPresentation_swift[] = {
#embed "../../ios/modules/LinkPresentation/LinkPresentation.swift"
};
static const uint8_t modules_LocalAuthentication_LocalAuthentication_swift[] = {
#embed "../../ios/modules/LocalAuthentication/LocalAuthentication.swift"
};
static const uint8_t modules_MapKit_AnnotationViews_swift[] = {
#embed "../../ios/modules/MapKit/AnnotationViews.swift"
};
static const uint8_t modules_MapKit_Camera_swift[] = {
#embed "../../ios/modules/MapKit/Camera.swift"
};
static const uint8_t modules_MapKit_Controls_swift[] = {
#embed "../../ios/modules/MapKit/Controls.swift"
};
static const uint8_t modules_MapKit_Geometry_swift[] = {
#embed "../../ios/modules/MapKit/Geometry.swift"
};
static const uint8_t modules_MapKit_Map_swift[] = {
#embed "../../ios/modules/MapKit/Map.swift"
};
static const uint8_t modules_MapKit_MapContent_swift[] = {
#embed "../../ios/modules/MapKit/MapContent.swift"
};
static const uint8_t modules_MapKit_MapView_swift[] = {
#embed "../../ios/modules/MapKit/MapView.swift"
};
static const uint8_t modules_MapKit_Renderers_swift[] = {
#embed "../../ios/modules/MapKit/Renderers.swift"
};
static const uint8_t modules_MapKit_Services_swift[] = {
#embed "../../ios/modules/MapKit/Services.swift"
};
static const uint8_t modules_MapKit_Shapes_swift[] = {
#embed "../../ios/modules/MapKit/Shapes.swift"
};
static const uint8_t modules_MediaPlayer_Library_swift[] = {
#embed "../../ios/modules/MediaPlayer/Library.swift"
};
static const uint8_t modules_MediaPlayer_NowPlaying_swift[] = {
#embed "../../ios/modules/MediaPlayer/NowPlaying.swift"
};
static const uint8_t modules_MediaPlayer_Player_swift[] = {
#embed "../../ios/modules/MediaPlayer/Player.swift"
};
static const uint8_t modules_MessageUI_MessageUI_swift[] = {
#embed "../../ios/modules/MessageUI/MessageUI.swift"
};
static const uint8_t modules_Metal_Metal_swift[] = {
#embed "../../ios/modules/Metal/Metal.swift"
};
static const uint8_t modules_MetalKit_MetalKit_swift[] = {
#embed "../../ios/modules/MetalKit/MetalKit.swift"
};
static const uint8_t modules_MetalPerformanceShaders_MetalPerformanceShaders_swift[] = {
#embed "../../ios/modules/MetalPerformanceShaders/MetalPerformanceShaders.swift"
};
static const uint8_t modules_MetricKit_MetricKit_swift[] = {
#embed "../../ios/modules/MetricKit/MetricKit.swift"
};
static const uint8_t modules_MobileCoreServices_MobileCoreServices_swift[] = {
#embed "../../ios/modules/MobileCoreServices/MobileCoreServices.swift"
};
static const uint8_t modules_MultipeerConnectivity_Browser_swift[] = {
#embed "../../ios/modules/MultipeerConnectivity/Browser.swift"
};
static const uint8_t modules_MultipeerConnectivity_Nearby_swift[] = {
#embed "../../ios/modules/MultipeerConnectivity/Nearby.swift"
};
static const uint8_t modules_MultipeerConnectivity_Peers_swift[] = {
#embed "../../ios/modules/MultipeerConnectivity/Peers.swift"
};
static const uint8_t modules_MultipeerConnectivity_Session_swift[] = {
#embed "../../ios/modules/MultipeerConnectivity/Session.swift"
};
static const uint8_t modules_NaturalLanguage_NaturalLanguage_swift[] = {
#embed "../../ios/modules/NaturalLanguage/NaturalLanguage.swift"
};
static const uint8_t modules_NaturalLanguage_Tokens_swift[] = {
#embed "../../ios/modules/NaturalLanguage/Tokens.swift"
};
static const uint8_t modules_Network_Browser_swift[] = {
#embed "../../ios/modules/Network/Browser.swift"
};
static const uint8_t modules_Network_Connection_swift[] = {
#embed "../../ios/modules/Network/Connection.swift"
};
static const uint8_t modules_Network_Framer_swift[] = {
#embed "../../ios/modules/Network/Framer.swift"
};
static const uint8_t modules_Network_Network_swift[] = {
#embed "../../ios/modules/Network/Network.swift"
};
static const uint8_t modules_Network_Reports_swift[] = {
#embed "../../ios/modules/Network/Reports.swift"
};
static const uint8_t modules_Network_TLS_swift[] = {
#embed "../../ios/modules/Network/TLS.swift"
};
static const uint8_t modules_Network_WebSocket_swift[] = {
#embed "../../ios/modules/Network/WebSocket.swift"
};
static const uint8_t modules_NotificationCenter_NotificationCenter_swift[] = {
#embed "../../ios/modules/NotificationCenter/NotificationCenter.swift"
};
static const uint8_t modules_PDFKit_Annotation_swift[] = {
#embed "../../ios/modules/PDFKit/Annotation.swift"
};
static const uint8_t modules_PDFKit_Document_swift[] = {
#embed "../../ios/modules/PDFKit/Document.swift"
};
static const uint8_t modules_PDFKit_Outline_swift[] = {
#embed "../../ios/modules/PDFKit/Outline.swift"
};
static const uint8_t modules_PDFKit_Page_swift[] = {
#embed "../../ios/modules/PDFKit/Page.swift"
};
static const uint8_t modules_PDFKit_Selection_swift[] = {
#embed "../../ios/modules/PDFKit/Selection.swift"
};
static const uint8_t modules_PDFKit_View_swift[] = {
#embed "../../ios/modules/PDFKit/View.swift"
};
static const uint8_t modules_PDFKit_Words_swift[] = {
#embed "../../ios/modules/PDFKit/Words.swift"
};
static const uint8_t modules_PDFKit_Writing_swift[] = {
#embed "../../ios/modules/PDFKit/Writing.swift"
};
static const uint8_t modules_PassKit_Passes_swift[] = {
#embed "../../ios/modules/PassKit/Passes.swift"
};
static const uint8_t modules_PassKit_Payments_swift[] = {
#embed "../../ios/modules/PassKit/Payments.swift"
};
static const uint8_t modules_PencilKit_Canvas_swift[] = {
#embed "../../ios/modules/PencilKit/Canvas.swift"
};
static const uint8_t modules_PencilKit_Drawing_swift[] = {
#embed "../../ios/modules/PencilKit/Drawing.swift"
};
static const uint8_t modules_PencilKit_Tools_swift[] = {
#embed "../../ios/modules/PencilKit/Tools.swift"
};
static const uint8_t modules_Photos_Changes_swift[] = {
#embed "../../ios/modules/Photos/Changes.swift"
};
static const uint8_t modules_Photos_Images_swift[] = {
#embed "../../ios/modules/Photos/Images.swift"
};
static const uint8_t modules_Photos_Photos_swift[] = {
#embed "../../ios/modules/Photos/Photos.swift"
};
static const uint8_t modules_PhotosUI_Library_swift[] = {
#embed "../../ios/modules/PhotosUI/Library.swift"
};
static const uint8_t modules_PhotosUI_PhotosUI_swift[] = {
#embed "../../ios/modules/PhotosUI/PhotosUI.swift"
};
static const uint8_t modules_PushKit_PushKit_swift[] = {
#embed "../../ios/modules/PushKit/PushKit.swift"
};
static const uint8_t modules_QuartzCore_Animations_swift[] = {
#embed "../../ios/modules/QuartzCore/Animations.swift"
};
static const uint8_t modules_QuartzCore_Drawing_swift[] = {
#embed "../../ios/modules/QuartzCore/Drawing.swift"
};
static const uint8_t modules_QuartzCore_Emitters_swift[] = {
#embed "../../ios/modules/QuartzCore/Emitters.swift"
};
static const uint8_t modules_QuartzCore_Kinds_swift[] = {
#embed "../../ios/modules/QuartzCore/Kinds.swift"
};
static const uint8_t modules_QuartzCore_Layers_swift[] = {
#embed "../../ios/modules/QuartzCore/Layers.swift"
};
static const uint8_t modules_QuartzCore_Metal_swift[] = {
#embed "../../ios/modules/QuartzCore/Metal.swift"
};
static const uint8_t modules_QuartzCore_Movement_swift[] = {
#embed "../../ios/modules/QuartzCore/Movement.swift"
};
static const uint8_t modules_QuickLook_QuickLook_swift[] = {
#embed "../../ios/modules/QuickLook/QuickLook.swift"
};
static const uint8_t modules_SafariServices_PageScreen_swift[] = {
#embed "../../ios/modules/SafariServices/PageScreen.swift"
};
static const uint8_t modules_SafariServices_SafariServices_swift[] = {
#embed "../../ios/modules/SafariServices/SafariServices.swift"
};
static const uint8_t modules_SceneKit_Actions_swift[] = {
#embed "../../ios/modules/SceneKit/Actions.swift"
};
static const uint8_t modules_SceneKit_Brush_swift[] = {
#embed "../../ios/modules/SceneKit/Brush.swift"
};
static const uint8_t modules_SceneKit_Files_swift[] = {
#embed "../../ios/modules/SceneKit/Files.swift"
};
static const uint8_t modules_SceneKit_Geometry_swift[] = {
#embed "../../ios/modules/SceneKit/Geometry.swift"
};
static const uint8_t modules_SceneKit_Materials_swift[] = {
#embed "../../ios/modules/SceneKit/Materials.swift"
};
static const uint8_t modules_SceneKit_Moves_swift[] = {
#embed "../../ios/modules/SceneKit/Moves.swift"
};
static const uint8_t modules_SceneKit_Node_swift[] = {
#embed "../../ios/modules/SceneKit/Node.swift"
};
static const uint8_t modules_SceneKit_Paint_swift[] = {
#embed "../../ios/modules/SceneKit/Paint.swift"
};
static const uint8_t modules_SceneKit_Room_swift[] = {
#embed "../../ios/modules/SceneKit/Room.swift"
};
static const uint8_t modules_SceneKit_Scene_swift[] = {
#embed "../../ios/modules/SceneKit/Scene.swift"
};
static const uint8_t modules_SceneKit_Shapes_swift[] = {
#embed "../../ios/modules/SceneKit/Shapes.swift"
};
static const uint8_t modules_SceneKit_Texture_swift[] = {
#embed "../../ios/modules/SceneKit/Texture.swift"
};
static const uint8_t modules_SceneKit_Vectors_swift[] = {
#embed "../../ios/modules/SceneKit/Vectors.swift"
};
static const uint8_t modules_SceneKit_View_swift[] = {
#embed "../../ios/modules/SceneKit/View.swift"
};
static const uint8_t modules_Security_Security_swift[] = {
#embed "../../ios/modules/Security/Security.swift"
};
static const uint8_t modules_Speech_Speech_swift[] = {
#embed "../../ios/modules/Speech/Speech.swift"
};
static const uint8_t modules_SpriteKit_Actions_swift[] = {
#embed "../../ios/modules/SpriteKit/Actions.swift"
};
static const uint8_t modules_SpriteKit_Archive_swift[] = {
#embed "../../ios/modules/SpriteKit/Archive.swift"
};
static const uint8_t modules_SpriteKit_Constraints_swift[] = {
#embed "../../ios/modules/SpriteKit/Constraints.swift"
};
static const uint8_t modules_SpriteKit_Emitter_swift[] = {
#embed "../../ios/modules/SpriteKit/Emitter.swift"
};
static const uint8_t modules_SpriteKit_Node_swift[] = {
#embed "../../ios/modules/SpriteKit/Node.swift"
};
static const uint8_t modules_SpriteKit_Physics_swift[] = {
#embed "../../ios/modules/SpriteKit/Physics.swift"
};
static const uint8_t modules_SpriteKit_Scene_swift[] = {
#embed "../../ios/modules/SpriteKit/Scene.swift"
};
static const uint8_t modules_SpriteKit_Solver_swift[] = {
#embed "../../ios/modules/SpriteKit/Solver.swift"
};
static const uint8_t modules_SpriteKit_Sprites_swift[] = {
#embed "../../ios/modules/SpriteKit/Sprites.swift"
};
static const uint8_t modules_SpriteKit_Textures_swift[] = {
#embed "../../ios/modules/SpriteKit/Textures.swift"
};
static const uint8_t modules_SpriteKit_Tiles_swift[] = {
#embed "../../ios/modules/SpriteKit/Tiles.swift"
};
static const uint8_t modules_StoreKit_Older_swift[] = {
#embed "../../ios/modules/StoreKit/Older.swift"
};
static const uint8_t modules_StoreKit_Product_swift[] = {
#embed "../../ios/modules/StoreKit/Product.swift"
};
static const uint8_t modules_StoreKit_Shop_swift[] = {
#embed "../../ios/modules/StoreKit/Shop.swift"
};
static const uint8_t modules_StoreKit_Views_swift[] = {
#embed "../../ios/modules/StoreKit/Views.swift"
};
static const uint8_t modules_StoreKitTest_StoreKitTest_swift[] = {
#embed "../../ios/modules/StoreKitTest/StoreKitTest.swift"
};
static const uint8_t modules_SwiftData_Container_swift[] = {
#embed "../../ios/modules/SwiftData/Container.swift"
};
static const uint8_t modules_SwiftData_Context_swift[] = {
#embed "../../ios/modules/SwiftData/Context.swift"
};
static const uint8_t modules_SwiftData_History_swift[] = {
#embed "../../ios/modules/SwiftData/History.swift"
};
static const uint8_t modules_SwiftData_Model_swift[] = {
#embed "../../ios/modules/SwiftData/Model.swift"
};
static const uint8_t modules_SwiftData_Schema_swift[] = {
#embed "../../ios/modules/SwiftData/Schema.swift"
};
static const uint8_t modules_SwiftUI_Accessibility_swift[] = {
#embed "../../ios/modules/SwiftUI/Accessibility.swift"
};
static const uint8_t modules_SwiftUI_Alerting_swift[] = {
#embed "../../ios/modules/SwiftUI/Alerting.swift"
};
static const uint8_t modules_SwiftUI_Animation_swift[] = {
#embed "../../ios/modules/SwiftUI/Animation.swift"
};
static const uint8_t modules_SwiftUI_Asking_swift[] = {
#embed "../../ios/modules/SwiftUI/Asking.swift"
};
static const uint8_t modules_SwiftUI_AsyncImage_swift[] = {
#embed "../../ios/modules/SwiftUI/AsyncImage.swift"
};
static const uint8_t modules_SwiftUI_Bars_swift[] = {
#embed "../../ios/modules/SwiftUI/Bars.swift"
};
static const uint8_t modules_SwiftUI_Boxes_swift[] = {
#embed "../../ios/modules/SwiftUI/Boxes.swift"
};
static const uint8_t modules_SwiftUI_Bridge_swift[] = {
#embed "../../ios/modules/SwiftUI/Bridge.swift"
};
static const uint8_t modules_SwiftUI_Carrying_swift[] = {
#embed "../../ios/modules/SwiftUI/Carrying.swift"
};
static const uint8_t modules_SwiftUI_Choosing_swift[] = {
#embed "../../ios/modules/SwiftUI/Choosing.swift"
};
static const uint8_t modules_SwiftUI_Columns_swift[] = {
#embed "../../ios/modules/SwiftUI/Columns.swift"
};
static const uint8_t modules_SwiftUI_Concentric_swift[] = {
#embed "../../ios/modules/SwiftUI/Concentric.swift"
};
static const uint8_t modules_SwiftUI_Containers_swift[] = {
#embed "../../ios/modules/SwiftUI/Containers.swift"
};
static const uint8_t modules_SwiftUI_Controls_swift[] = {
#embed "../../ios/modules/SwiftUI/Controls.swift"
};
static const uint8_t modules_SwiftUI_Doing_swift[] = {
#embed "../../ios/modules/SwiftUI/Doing.swift"
};
static const uint8_t modules_SwiftUI_Dragging_swift[] = {
#embed "../../ios/modules/SwiftUI/Dragging.swift"
};
static const uint8_t modules_SwiftUI_Drawing_swift[] = {
#embed "../../ios/modules/SwiftUI/Drawing.swift"
};
static const uint8_t modules_SwiftUI_Edges_swift[] = {
#embed "../../ios/modules/SwiftUI/Edges.swift"
};
static const uint8_t modules_SwiftUI_Finer_swift[] = {
#embed "../../ios/modules/SwiftUI/Finer.swift"
};
static const uint8_t modules_SwiftUI_Focusing_swift[] = {
#embed "../../ios/modules/SwiftUI/Focusing.swift"
};
static const uint8_t modules_SwiftUI_Gauges_swift[] = {
#embed "../../ios/modules/SwiftUI/Gauges.swift"
};
static const uint8_t modules_SwiftUI_Gestures_swift[] = {
#embed "../../ios/modules/SwiftUI/Gestures.swift"
};
static const uint8_t modules_SwiftUI_Glass_swift[] = {
#embed "../../ios/modules/SwiftUI/Glass.swift"
};
static const uint8_t modules_SwiftUI_Graphics_swift[] = {
#embed "../../ios/modules/SwiftUI/Graphics.swift"
};
static const uint8_t modules_SwiftUI_Host_swift[] = {
#embed "../../ios/modules/SwiftUI/Host.swift"
};
static const uint8_t modules_SwiftUI_Hosted_swift[] = {
#embed "../../ios/modules/SwiftUI/Hosted.swift"
};
static const uint8_t modules_SwiftUI_Keeping_swift[] = {
#embed "../../ios/modules/SwiftUI/Keeping.swift"
};
static const uint8_t modules_SwiftUI_Keys_swift[] = {
#embed "../../ios/modules/SwiftUI/Keys.swift"
};
static const uint8_t modules_SwiftUI_Layout_swift[] = {
#embed "../../ios/modules/SwiftUI/Layout.swift"
};
static const uint8_t modules_SwiftUI_Lazy_swift[] = {
#embed "../../ios/modules/SwiftUI/Lazy.swift"
};
static const uint8_t modules_SwiftUI_Lent_swift[] = {
#embed "../../ios/modules/SwiftUI/Lent.swift"
};
static const uint8_t modules_SwiftUI_Letters_swift[] = {
#embed "../../ios/modules/SwiftUI/Letters.swift"
};
static const uint8_t modules_SwiftUI_Looks_swift[] = {
#embed "../../ios/modules/SwiftUI/Looks.swift"
};
static const uint8_t modules_SwiftUI_Menus_swift[] = {
#embed "../../ios/modules/SwiftUI/Menus.swift"
};
static const uint8_t modules_SwiftUI_Meshes_swift[] = {
#embed "../../ios/modules/SwiftUI/Meshes.swift"
};
static const uint8_t modules_SwiftUI_Modifiers_swift[] = {
#embed "../../ios/modules/SwiftUI/Modifiers.swift"
};
static const uint8_t modules_SwiftUI_Moving_swift[] = {
#embed "../../ios/modules/SwiftUI/Moving.swift"
};
static const uint8_t modules_SwiftUI_Newer_swift[] = {
#embed "../../ios/modules/SwiftUI/Newer.swift"
};
static const uint8_t modules_SwiftUI_Nodes_swift[] = {
#embed "../../ios/modules/SwiftUI/Nodes.swift"
};
static const uint8_t modules_SwiftUI_Older_swift[] = {
#embed "../../ios/modules/SwiftUI/Older.swift"
};
static const uint8_t modules_SwiftUI_Opening_swift[] = {
#embed "../../ios/modules/SwiftUI/Opening.swift"
};
static const uint8_t modules_SwiftUI_Outlines_swift[] = {
#embed "../../ios/modules/SwiftUI/Outlines.swift"
};
static const uint8_t modules_SwiftUI_Parts_swift[] = {
#embed "../../ios/modules/SwiftUI/Parts.swift"
};
static const uint8_t modules_SwiftUI_Phases_swift[] = {
#embed "../../ios/modules/SwiftUI/Phases.swift"
};
static const uint8_t modules_SwiftUI_Picked_swift[] = {
#embed "../../ios/modules/SwiftUI/Picked.swift"
};
static const uint8_t modules_SwiftUI_Presenting_swift[] = {
#embed "../../ios/modules/SwiftUI/Presenting.swift"
};
static const uint8_t modules_SwiftUI_Pressing_swift[] = {
#embed "../../ios/modules/SwiftUI/Pressing.swift"
};
static const uint8_t modules_SwiftUI_Resources_swift[] = {
#embed "../../ios/modules/SwiftUI/Resources.swift"
};
static const uint8_t modules_SwiftUI_Rows_swift[] = {
#embed "../../ios/modules/SwiftUI/Rows.swift"
};
static const uint8_t modules_SwiftUI_Scrolling_swift[] = {
#embed "../../ios/modules/SwiftUI/Scrolling.swift"
};
static const uint8_t modules_SwiftUI_Searching_swift[] = {
#embed "../../ios/modules/SwiftUI/Searching.swift"
};
static const uint8_t modules_SwiftUI_Shapes_swift[] = {
#embed "../../ios/modules/SwiftUI/Shapes.swift"
};
static const uint8_t modules_SwiftUI_Sides_swift[] = {
#embed "../../ios/modules/SwiftUI/Sides.swift"
};
static const uint8_t modules_SwiftUI_Spacing_swift[] = {
#embed "../../ios/modules/SwiftUI/Spacing.swift"
};
static const uint8_t modules_SwiftUI_Speaking_swift[] = {
#embed "../../ios/modules/SwiftUI/Speaking.swift"
};
static const uint8_t modules_SwiftUI_Springs_swift[] = {
#embed "../../ios/modules/SwiftUI/Springs.swift"
};
static const uint8_t modules_SwiftUI_Stacks_swift[] = {
#embed "../../ios/modules/SwiftUI/Stacks.swift"
};
static const uint8_t modules_SwiftUI_State_swift[] = {
#embed "../../ios/modules/SwiftUI/State.swift"
};
static const uint8_t modules_SwiftUI_Styles_swift[] = {
#embed "../../ios/modules/SwiftUI/Styles.swift"
};
static const uint8_t modules_SwiftUI_Symbols_swift[] = {
#embed "../../ios/modules/SwiftUI/Symbols.swift"
};
static const uint8_t modules_SwiftUI_TabContents_swift[] = {
#embed "../../ios/modules/SwiftUI/TabContents.swift"
};
static const uint8_t modules_SwiftUI_Tables_swift[] = {
#embed "../../ios/modules/SwiftUI/Tables.swift"
};
static const uint8_t modules_SwiftUI_Tabs_swift[] = {
#embed "../../ios/modules/SwiftUI/Tabs.swift"
};
static const uint8_t modules_SwiftUI_Text_swift[] = {
#embed "../../ios/modules/SwiftUI/Text.swift"
};
static const uint8_t modules_SwiftUI_Titles_swift[] = {
#embed "../../ios/modules/SwiftUI/Titles.swift"
};
static const uint8_t modules_SwiftUI_Touching_swift[] = {
#embed "../../ios/modules/SwiftUI/Touching.swift"
};
static const uint8_t modules_SwiftUI_Tree_swift[] = {
#embed "../../ios/modules/SwiftUI/Tree.swift"
};
static const uint8_t modules_SwiftUI_Values_swift[] = {
#embed "../../ios/modules/SwiftUI/Values.swift"
};
static const uint8_t modules_SwiftUI_Views_swift[] = {
#embed "../../ios/modules/SwiftUI/Views.swift"
};
static const uint8_t modules_SwiftUI_Wheels_swift[] = {
#embed "../../ios/modules/SwiftUI/Wheels.swift"
};
static const uint8_t modules_SwiftUI_Words_swift[] = {
#embed "../../ios/modules/SwiftUI/Words.swift"
};
static const uint8_t modules_SwiftUI_Worth_swift[] = {
#embed "../../ios/modules/SwiftUI/Worth.swift"
};
static const uint8_t modules_SwiftUI_Zooming_swift[] = {
#embed "../../ios/modules/SwiftUI/Zooming.swift"
};
static const uint8_t modules_Symbols_Effects_swift[] = {
#embed "../../ios/modules/Symbols/Effects.swift"
};
static const uint8_t modules_SystemConfiguration_Reachability_swift[] = {
#embed "../../ios/modules/SystemConfiguration/Reachability.swift"
};
static const uint8_t modules_Testing_Attachments_swift[] = {
#embed "../../ios/modules/Testing/Attachments.swift"
};
static const uint8_t modules_Testing_Exits_swift[] = {
#embed "../../ios/modules/Testing/Exits.swift"
};
static const uint8_t modules_Testing_Running_swift[] = {
#embed "../../ios/modules/Testing/Running.swift"
};
static const uint8_t modules_Testing_Testing_swift[] = {
#embed "../../ios/modules/Testing/Testing.swift"
};
static const uint8_t modules_Testing_Tests_swift[] = {
#embed "../../ios/modules/Testing/Tests.swift"
};
static const uint8_t modules_Testing_Traits_swift[] = {
#embed "../../ios/modules/Testing/Traits.swift"
};
static const uint8_t modules_TipKit_Tips_swift[] = {
#embed "../../ios/modules/TipKit/Tips.swift"
};
static const uint8_t modules_TipKit_Views_swift[] = {
#embed "../../ios/modules/TipKit/Views.swift"
};
static const uint8_t modules_Translation_Translation_swift[] = {
#embed "../../ios/modules/Translation/Translation.swift"
};
static const uint8_t modules_UIKit_Accessibility_swift[] = {
#embed "../../ios/modules/UIKit/Accessibility.swift"
};
static const uint8_t modules_UIKit_AccessibilityNames_swift[] = {
#embed "../../ios/modules/UIKit/AccessibilityNames.swift"
};
static const uint8_t modules_UIKit_Animating_swift[] = {
#embed "../../ios/modules/UIKit/Animating.swift"
};
static const uint8_t modules_UIKit_Animators_swift[] = {
#embed "../../ios/modules/UIKit/Animators.swift"
};
static const uint8_t modules_UIKit_Appearing_swift[] = {
#embed "../../ios/modules/UIKit/Appearing.swift"
};
static const uint8_t modules_UIKit_Application_swift[] = {
#embed "../../ios/modules/UIKit/Application.swift"
};
static const uint8_t modules_UIKit_Around_swift[] = {
#embed "../../ios/modules/UIKit/Around.swift"
};
static const uint8_t modules_UIKit_AskedApp_swift[] = {
#embed "../../ios/modules/UIKit/AskedApp.swift"
};
static const uint8_t modules_UIKit_Audits_swift[] = {
#embed "../../ios/modules/UIKit/Audits.swift"
};
static const uint8_t modules_UIKit_BarItems_swift[] = {
#embed "../../ios/modules/UIKit/BarItems.swift"
};
static const uint8_t modules_UIKit_BarLooks_swift[] = {
#embed "../../ios/modules/UIKit/BarLooks.swift"
};
static const uint8_t modules_UIKit_Bars_swift[] = {
#embed "../../ios/modules/UIKit/Bars.swift"
};
static const uint8_t modules_UIKit_BarsHiding_swift[] = {
#embed "../../ios/modules/UIKit/BarsHiding.swift"
};
static const uint8_t modules_UIKit_BoardCells_swift[] = {
#embed "../../ios/modules/UIKit/BoardCells.swift"
};
static const uint8_t modules_UIKit_BoardControllers_swift[] = {
#embed "../../ios/modules/UIKit/BoardControllers.swift"
};
static const uint8_t modules_UIKit_BoardControls_swift[] = {
#embed "../../ios/modules/UIKit/BoardControls.swift"
};
static const uint8_t modules_UIKit_BoardFile_swift[] = {
#embed "../../ios/modules/UIKit/BoardFile.swift"
};
static const uint8_t modules_UIKit_BoardLaunch_swift[] = {
#embed "../../ios/modules/UIKit/BoardLaunch.swift"
};
static const uint8_t modules_UIKit_BoardTurns_swift[] = {
#embed "../../ios/modules/UIKit/BoardTurns.swift"
};
static const uint8_t modules_UIKit_BoardViews_swift[] = {
#embed "../../ios/modules/UIKit/BoardViews.swift"
};
static const uint8_t modules_UIKit_Boards_swift[] = {
#embed "../../ios/modules/UIKit/Boards.swift"
};
static const uint8_t modules_UIKit_Bodies_swift[] = {
#embed "../../ios/modules/UIKit/Bodies.swift"
};
static const uint8_t modules_UIKit_ButtonLook_swift[] = {
#embed "../../ios/modules/UIKit/ButtonLook.swift"
};
static const uint8_t modules_UIKit_Calendar_swift[] = {
#embed "../../ios/modules/UIKit/Calendar.swift"
};
static const uint8_t modules_UIKit_CalendarView_swift[] = {
#embed "../../ios/modules/UIKit/CalendarView.swift"
};
static const uint8_t modules_UIKit_Catalogue_swift[] = {
#embed "../../ios/modules/UIKit/Catalogue.swift"
};
static const uint8_t modules_UIKit_Cells_swift[] = {
#embed "../../ios/modules/UIKit/Cells.swift"
};
static const uint8_t modules_UIKit_Choosing_swift[] = {
#embed "../../ios/modules/UIKit/Choosing.swift"
};
static const uint8_t modules_UIKit_Coasting_swift[] = {
#embed "../../ios/modules/UIKit/Coasting.swift"
};
static const uint8_t modules_UIKit_Collation_swift[] = {
#embed "../../ios/modules/UIKit/Collation.swift"
};
static const uint8_t modules_UIKit_Collection_swift[] = {
#embed "../../ios/modules/UIKit/Collection.swift"
};
static const uint8_t modules_UIKit_CollectionCells_swift[] = {
#embed "../../ios/modules/UIKit/CollectionCells.swift"
};
static const uint8_t modules_UIKit_CollectionLayout_swift[] = {
#embed "../../ios/modules/UIKit/CollectionLayout.swift"
};
static const uint8_t modules_UIKit_CollectionSource_swift[] = {
#embed "../../ios/modules/UIKit/CollectionSource.swift"
};
static const uint8_t modules_UIKit_CollectionTold_swift[] = {
#embed "../../ios/modules/UIKit/CollectionTold.swift"
};
static const uint8_t modules_UIKit_ColorPicker_swift[] = {
#embed "../../ios/modules/UIKit/ColorPicker.swift"
};
static const uint8_t modules_UIKit_Compositional_swift[] = {
#embed "../../ios/modules/UIKit/Compositional.swift"
};
static const uint8_t modules_UIKit_Constraints_swift[] = {
#embed "../../ios/modules/UIKit/Constraints.swift"
};
static const uint8_t modules_UIKit_Content_swift[] = {
#embed "../../ios/modules/UIKit/Content.swift"
};
static const uint8_t modules_UIKit_Controllers_swift[] = {
#embed "../../ios/modules/UIKit/Controllers.swift"
};
static const uint8_t modules_UIKit_Controls_swift[] = {
#embed "../../ios/modules/UIKit/Controls.swift"
};
static const uint8_t modules_UIKit_Diffable_swift[] = {
#embed "../../ios/modules/UIKit/Diffable.swift"
};
static const uint8_t modules_UIKit_DocumentPicker_swift[] = {
#embed "../../ios/modules/UIKit/DocumentPicker.swift"
};
static const uint8_t modules_UIKit_Documents_swift[] = {
#embed "../../ios/modules/UIKit/Documents.swift"
};
static const uint8_t modules_UIKit_DragFigure_swift[] = {
#embed "../../ios/modules/UIKit/DragFigure.swift"
};
static const uint8_t modules_UIKit_Dragging_swift[] = {
#embed "../../ios/modules/UIKit/Dragging.swift"
};
static const uint8_t modules_UIKit_Drawing_swift[] = {
#embed "../../ios/modules/UIKit/Drawing.swift"
};
static const uint8_t modules_UIKit_Dynamics_swift[] = {
#embed "../../ios/modules/UIKit/Dynamics.swift"
};
static const uint8_t modules_UIKit_Events_swift[] = {
#embed "../../ios/modules/UIKit/Events.swift"
};
static const uint8_t modules_UIKit_FilePages_swift[] = {
#embed "../../ios/modules/UIKit/FilePages.swift"
};
static const uint8_t modules_UIKit_Fingers_swift[] = {
#embed "../../ios/modules/UIKit/Fingers.swift"
};
static const uint8_t modules_UIKit_FlowLayout_swift[] = {
#embed "../../ios/modules/UIKit/FlowLayout.swift"
};
static const uint8_t modules_UIKit_FocusNames_swift[] = {
#embed "../../ios/modules/UIKit/FocusNames.swift"
};
static const uint8_t modules_UIKit_FontPicker_swift[] = {
#embed "../../ios/modules/UIKit/FontPicker.swift"
};
static const uint8_t modules_UIKit_Fragments_swift[] = {
#embed "../../ios/modules/UIKit/Fragments.swift"
};
static const uint8_t modules_UIKit_Gestures_swift[] = {
#embed "../../ios/modules/UIKit/Gestures.swift"
};
static const uint8_t modules_UIKit_Heights_swift[] = {
#embed "../../ios/modules/UIKit/Heights.swift"
};
static const uint8_t modules_UIKit_Html_swift[] = {
#embed "../../ios/modules/UIKit/Html.swift"
};
static const uint8_t modules_UIKit_HtmlStyles_swift[] = {
#embed "../../ios/modules/UIKit/HtmlStyles.swift"
};
static const uint8_t modules_UIKit_HtmlTables_swift[] = {
#embed "../../ios/modules/UIKit/HtmlTables.swift"
};
static const uint8_t modules_UIKit_HtmlText_swift[] = {
#embed "../../ios/modules/UIKit/HtmlText.swift"
};
static const uint8_t modules_UIKit_Ink_swift[] = {
#embed "../../ios/modules/UIKit/Ink.swift"
};
static const uint8_t modules_UIKit_Interactions_swift[] = {
#embed "../../ios/modules/UIKit/Interactions.swift"
};
static const uint8_t modules_UIKit_Keyboard_swift[] = {
#embed "../../ios/modules/UIKit/Keyboard.swift"
};
static const uint8_t modules_UIKit_LayoutSpecs_swift[] = {
#embed "../../ios/modules/UIKit/LayoutSpecs.swift"
};
static const uint8_t modules_UIKit_Lines_swift[] = {
#embed "../../ios/modules/UIKit/Lines.swift"
};
static const uint8_t modules_UIKit_Looks_swift[] = {
#embed "../../ios/modules/UIKit/Looks.swift"
};
static const uint8_t modules_UIKit_MainLoop_swift[] = {
#embed "../../ios/modules/UIKit/MainLoop.swift"
};
static const uint8_t modules_UIKit_Melting_swift[] = {
#embed "../../ios/modules/UIKit/Melting.swift"
};
static const uint8_t modules_UIKit_MenuMore_swift[] = {
#embed "../../ios/modules/UIKit/MenuMore.swift"
};
static const uint8_t modules_UIKit_Menus_swift[] = {
#embed "../../ios/modules/UIKit/Menus.swift"
};
static const uint8_t modules_UIKit_OldNames_swift[] = {
#embed "../../ios/modules/UIKit/OldNames.swift"
};
static const uint8_t modules_UIKit_OpenApp_swift[] = {
#embed "../../ios/modules/UIKit/OpenApp.swift"
};
static const uint8_t modules_UIKit_Pages_swift[] = {
#embed "../../ios/modules/UIKit/Pages.swift"
};
static const uint8_t modules_UIKit_Paper_swift[] = {
#embed "../../ios/modules/UIKit/Paper.swift"
};
static const uint8_t modules_UIKit_Pasting_swift[] = {
#embed "../../ios/modules/UIKit/Pasting.swift"
};
static const uint8_t modules_UIKit_PencilNames_swift[] = {
#embed "../../ios/modules/UIKit/PencilNames.swift"
};
static const uint8_t modules_UIKit_PictureLibrary_swift[] = {
#embed "../../ios/modules/UIKit/PictureLibrary.swift"
};
static const uint8_t modules_UIKit_Pictures_swift[] = {
#embed "../../ios/modules/UIKit/Pictures.swift"
};
static const uint8_t modules_UIKit_Pinching_swift[] = {
#embed "../../ios/modules/UIKit/Pinching.swift"
};
static const uint8_t modules_UIKit_Printing_swift[] = {
#embed "../../ios/modules/UIKit/Printing.swift"
};
static const uint8_t modules_UIKit_Pulling_swift[] = {
#embed "../../ios/modules/UIKit/Pulling.swift"
};
static const uint8_t modules_UIKit_RowDrag_swift[] = {
#embed "../../ios/modules/UIKit/RowDrag.swift"
};
static const uint8_t modules_UIKit_RowFingers_swift[] = {
#embed "../../ios/modules/UIKit/RowFingers.swift"
};
static const uint8_t modules_UIKit_RowMenus_swift[] = {
#embed "../../ios/modules/UIKit/RowMenus.swift"
};
static const uint8_t modules_UIKit_RowSide_swift[] = {
#embed "../../ios/modules/UIKit/RowSide.swift"
};
static const uint8_t modules_UIKit_RowSizes_swift[] = {
#embed "../../ios/modules/UIKit/RowSizes.swift"
};
static const uint8_t modules_UIKit_Rtf_swift[] = {
#embed "../../ios/modules/UIKit/Rtf.swift"
};
static const uint8_t modules_UIKit_Scenes_swift[] = {
#embed "../../ios/modules/UIKit/Scenes.swift"
};
static const uint8_t modules_UIKit_Scroll_swift[] = {
#embed "../../ios/modules/UIKit/Scroll.swift"
};
static const uint8_t modules_UIKit_Search_swift[] = {
#embed "../../ios/modules/UIKit/Search.swift"
};
static const uint8_t modules_UIKit_Segments_swift[] = {
#embed "../../ios/modules/UIKit/Segments.swift"
};
static const uint8_t modules_UIKit_ShareSheet_swift[] = {
#embed "../../ios/modules/UIKit/ShareSheet.swift"
};
static const uint8_t modules_UIKit_Sheets_swift[] = {
#embed "../../ios/modules/UIKit/Sheets.swift"
};
static const uint8_t modules_UIKit_Shortcuts_swift[] = {
#embed "../../ios/modules/UIKit/Shortcuts.swift"
};
static const uint8_t modules_UIKit_SideIndex_swift[] = {
#embed "../../ios/modules/UIKit/SideIndex.swift"
};
static const uint8_t modules_UIKit_Slider_swift[] = {
#embed "../../ios/modules/UIKit/Slider.swift"
};
static const uint8_t modules_UIKit_SmallControls_swift[] = {
#embed "../../ios/modules/UIKit/SmallControls.swift"
};
static const uint8_t modules_UIKit_Solver_swift[] = {
#embed "../../ios/modules/UIKit/Solver.swift"
};
static const uint8_t modules_UIKit_Split_swift[] = {
#embed "../../ios/modules/UIKit/Split.swift"
};
static const uint8_t modules_UIKit_Stack_swift[] = {
#embed "../../ios/modules/UIKit/Stack.swift"
};
static const uint8_t modules_UIKit_Status_swift[] = {
#embed "../../ios/modules/UIKit/Status.swift"
};
static const uint8_t modules_UIKit_SymbolEffects_swift[] = {
#embed "../../ios/modules/UIKit/SymbolEffects.swift"
};
static const uint8_t modules_UIKit_SymbolLaw_swift[] = {
#embed "../../ios/modules/UIKit/SymbolLaw.swift"
};
static const uint8_t modules_UIKit_SymbolMoves_swift[] = {
#embed "../../ios/modules/UIKit/SymbolMoves.swift"
};
static const uint8_t modules_UIKit_SymbolNames_swift[] = {
#embed "../../ios/modules/UIKit/SymbolNames.swift"
};
static const uint8_t modules_UIKit_SymbolPaint_swift[] = {
#embed "../../ios/modules/UIKit/SymbolPaint.swift"
};
static const uint8_t modules_UIKit_SymbolParts_swift[] = {
#embed "../../ios/modules/UIKit/SymbolParts.swift"
};
static const uint8_t modules_UIKit_SymbolTemplate_swift[] = {
#embed "../../ios/modules/UIKit/SymbolTemplate.swift"
};
static const uint8_t modules_UIKit_SymbolWords_swift[] = {
#embed "../../ios/modules/UIKit/SymbolWords.swift"
};
static const uint8_t modules_UIKit_SymbolWriting_swift[] = {
#embed "../../ios/modules/UIKit/SymbolWriting.swift"
};
static const uint8_t modules_UIKit_Symbols_swift[] = {
#embed "../../ios/modules/UIKit/Symbols.swift"
};
static const uint8_t modules_UIKit_SystemAsks_swift[] = {
#embed "../../ios/modules/UIKit/SystemAsks.swift"
};
static const uint8_t modules_UIKit_SystemMore_swift[] = {
#embed "../../ios/modules/UIKit/SystemMore.swift"
};
static const uint8_t modules_UIKit_Table_swift[] = {
#embed "../../ios/modules/UIKit/Table.swift"
};
static const uint8_t modules_UIKit_TableChanges_swift[] = {
#embed "../../ios/modules/UIKit/TableChanges.swift"
};
static const uint8_t modules_UIKit_TableFar_swift[] = {
#embed "../../ios/modules/UIKit/TableFar.swift"
};
static const uint8_t modules_UIKit_TableTold_swift[] = {
#embed "../../ios/modules/UIKit/TableTold.swift"
};
static const uint8_t modules_UIKit_Tables_swift[] = {
#embed "../../ios/modules/UIKit/Tables.swift"
};
static const uint8_t modules_UIKit_Tabs_swift[] = {
#embed "../../ios/modules/UIKit/Tabs.swift"
};
static const uint8_t modules_UIKit_Text_swift[] = {
#embed "../../ios/modules/UIKit/Text.swift"
};
static const uint8_t modules_UIKit_TextChecker_swift[] = {
#embed "../../ios/modules/UIKit/TextChecker.swift"
};
static const uint8_t modules_UIKit_TextDrag_swift[] = {
#embed "../../ios/modules/UIKit/TextDrag.swift"
};
static const uint8_t modules_UIKit_TextDrop_swift[] = {
#embed "../../ios/modules/UIKit/TextDrop.swift"
};
static const uint8_t modules_UIKit_TextInput_swift[] = {
#embed "../../ios/modules/UIKit/TextInput.swift"
};
static const uint8_t modules_UIKit_TextNames_swift[] = {
#embed "../../ios/modules/UIKit/TextNames.swift"
};
static const uint8_t modules_UIKit_TextScope_swift[] = {
#embed "../../ios/modules/UIKit/TextScope.swift"
};
static const uint8_t modules_UIKit_Things_swift[] = {
#embed "../../ios/modules/UIKit/Things.swift"
};
static const uint8_t modules_UIKit_Ties_swift[] = {
#embed "../../ios/modules/UIKit/Ties.swift"
};
static const uint8_t modules_UIKit_Traits_swift[] = {
#embed "../../ios/modules/UIKit/Traits.swift"
};
static const uint8_t modules_UIKit_Transitions_swift[] = {
#embed "../../ios/modules/UIKit/Transitions.swift"
};
static const uint8_t modules_UIKit_Turning_swift[] = {
#embed "../../ios/modules/UIKit/Turning.swift"
};
static const uint8_t modules_UIKit_Unavailable_swift[] = {
#embed "../../ios/modules/UIKit/Unavailable.swift"
};
static const uint8_t modules_UIKit_Updates_swift[] = {
#embed "../../ios/modules/UIKit/Updates.swift"
};
static const uint8_t modules_UIKit_Values_swift[] = {
#embed "../../ios/modules/UIKit/Values.swift"
};
static const uint8_t modules_UIKit_Vectors_swift[] = {
#embed "../../ios/modules/UIKit/Vectors.swift"
};
static const uint8_t modules_UIKit_View_swift[] = {
#embed "../../ios/modules/UIKit/View.swift"
};
static const uint8_t modules_UIKit_ViewMore_swift[] = {
#embed "../../ios/modules/UIKit/ViewMore.swift"
};
static const uint8_t modules_UIKit_Wheels_swift[] = {
#embed "../../ios/modules/UIKit/Wheels.swift"
};
static const uint8_t modules_UIKit_Zooming_swift[] = {
#embed "../../ios/modules/UIKit/Zooming.swift"
};
static const uint8_t modules_UniformTypeIdentifiers_UTType_swift[] = {
#embed "../../ios/modules/UniformTypeIdentifiers/UTType.swift"
};
static const uint8_t modules_UserNotifications_UserNotifications_swift[] = {
#embed "../../ios/modules/UserNotifications/UserNotifications.swift"
};
static const uint8_t modules_VideoToolbox_VideoToolbox_swift[] = {
#embed "../../ios/modules/VideoToolbox/VideoToolbox.swift"
};
static const uint8_t modules_Vision_Requests_swift[] = {
#embed "../../ios/modules/Vision/Requests.swift"
};
static const uint8_t modules_Vision_Vision_swift[] = {
#embed "../../ios/modules/Vision/Vision.swift"
};
static const uint8_t modules_VisionKit_VisionKit_swift[] = {
#embed "../../ios/modules/VisionKit/VisionKit.swift"
};
static const uint8_t modules_WatchConnectivity_WatchConnectivity_swift[] = {
#embed "../../ios/modules/WatchConnectivity/WatchConnectivity.swift"
};
static const uint8_t modules_WeatherKit_WeatherKit_swift[] = {
#embed "../../ios/modules/WeatherKit/WeatherKit.swift"
};
static const uint8_t modules_WebKit_Challenges_swift[] = {
#embed "../../ios/modules/WebKit/Challenges.swift"
};
static const uint8_t modules_WebKit_Choices_swift[] = {
#embed "../../ios/modules/WebKit/Choices.swift"
};
static const uint8_t modules_WebKit_Downloads_swift[] = {
#embed "../../ios/modules/WebKit/Downloads.swift"
};
static const uint8_t modules_WebKit_Heard_swift[] = {
#embed "../../ios/modules/WebKit/Heard.swift"
};
static const uint8_t modules_WebKit_Pages_swift[] = {
#embed "../../ios/modules/WebKit/Pages.swift"
};
static const uint8_t modules_WebKit_Paper_swift[] = {
#embed "../../ios/modules/WebKit/Paper.swift"
};
static const uint8_t modules_WebKit_Rules_swift[] = {
#embed "../../ios/modules/WebKit/Rules.swift"
};
static const uint8_t modules_WebKit_Showing_swift[] = {
#embed "../../ios/modules/WebKit/Showing.swift"
};
static const uint8_t modules_WebKit_Stores_swift[] = {
#embed "../../ios/modules/WebKit/Stores.swift"
};
static const uint8_t modules_WebKit_Swiping_swift[] = {
#embed "../../ios/modules/WebKit/Swiping.swift"
};
static const uint8_t modules_WebKit_WebKit_swift[] = {
#embed "../../ios/modules/WebKit/WebKit.swift"
};
static const uint8_t modules_WebKit_WebView_swift[] = {
#embed "../../ios/modules/WebKit/WebView.swift"
};
static const uint8_t modules_WebKit_Wire_swift[] = {
#embed "../../ios/modules/WebKit/Wire.swift"
};
static const uint8_t modules_WebRTC_WebRTC_swift[] = {
#embed "../../ios/modules/WebRTC/WebRTC.swift"
};
static const uint8_t modules_WidgetKit_Views_swift[] = {
#embed "../../ios/modules/WidgetKit/Views.swift"
};
static const uint8_t modules_WidgetKit_Widgets_swift[] = {
#embed "../../ios/modules/WidgetKit/Widgets.swift"
};
static const uint8_t modules_XCTest_Assertions_swift[] = {
#embed "../../ios/modules/XCTest/Assertions.swift"
};
static const uint8_t modules_XCTest_Issues_swift[] = {
#embed "../../ios/modules/XCTest/Issues.swift"
};
static const uint8_t modules_XCTest_Measuring_swift[] = {
#embed "../../ios/modules/XCTest/Measuring.swift"
};
static const uint8_t modules_XCTest_Suites_swift[] = {
#embed "../../ios/modules/XCTest/Suites.swift"
};
static const uint8_t modules_XCTest_Waiting_swift[] = {
#embed "../../ios/modules/XCTest/Waiting.swift"
};
static const uint8_t modules_XCTest_XCTest_swift[] = {
#embed "../../ios/modules/XCTest/XCTest.swift"
};
static const uint8_t modules_XCUIAutomation_Application_swift[] = {
#embed "../../ios/modules/XCUIAutomation/Application.swift"
};
static const uint8_t modules_XCUIAutomation_Audits_swift[] = {
#embed "../../ios/modules/XCUIAutomation/Audits.swift"
};
static const uint8_t modules_XCUIAutomation_Elements_swift[] = {
#embed "../../ios/modules/XCUIAutomation/Elements.swift"
};
static const uint8_t modules_XCUIAutomation_Interruptions_swift[] = {
#embed "../../ios/modules/XCUIAutomation/Interruptions.swift"
};
static const uint8_t modules_XCUIAutomation_Location_swift[] = {
#embed "../../ios/modules/XCUIAutomation/Location.swift"
};
static const uint8_t modules__CoreData_SwiftUI_Fetching_swift[] = {
#embed "../../ios/modules/_CoreData_SwiftUI/Fetching.swift"
};
static const uint8_t modules__PassKit_SwiftUI_Buttons_swift[] = {
#embed "../../ios/modules/_PassKit_SwiftUI/Buttons.swift"
};
static const uint8_t modules__SceneKit_SwiftUI_SceneView_swift[] = {
#embed "../../ios/modules/_SceneKit_SwiftUI/SceneView.swift"
};
static const uint8_t modules__SpriteKit_SwiftUI_SpriteView_swift[] = {
#embed "../../ios/modules/_SpriteKit_SwiftUI/SpriteView.swift"
};
static const uint8_t modules__SwiftData_SwiftUI_Query_swift[] = {
#embed "../../ios/modules/_SwiftData_SwiftUI/Query.swift"
};
static const uint8_t modules__Translation_SwiftUI_Asking_swift[] = {
#embed "../../ios/modules/_Translation_SwiftUI/Asking.swift"
};

static const struct {
  const char *name;
  const uint8_t *text;
  size_t length;
} files[] = {
    {"lib/Builtin/Builtin.swift", lib_Builtin_Builtin_swift, sizeof lib_Builtin_Builtin_swift},
    {"lib/C/Darwin.names", lib_C_Darwin_names, sizeof lib_C_Darwin_names},
    {"lib/C/include/Availability.h", lib_C_include_Availability_h, sizeof lib_C_include_Availability_h},
    {"lib/C/include/AvailabilityInternal.h", lib_C_include_AvailabilityInternal_h, sizeof lib_C_include_AvailabilityInternal_h},
    {"lib/C/include/AvailabilityMacros.h", lib_C_include_AvailabilityMacros_h, sizeof lib_C_include_AvailabilityMacros_h},
    {"lib/C/include/AvailabilityVersions.h", lib_C_include_AvailabilityVersions_h, sizeof lib_C_include_AvailabilityVersions_h},
    {"lib/C/include/ConditionalMacros.h", lib_C_include_ConditionalMacros_h, sizeof lib_C_include_ConditionalMacros_h},
    {"lib/C/include/MacTypes.h", lib_C_include_MacTypes_h, sizeof lib_C_include_MacTypes_h},
    {"lib/C/include/TargetConditionals.h", lib_C_include_TargetConditionals_h, sizeof lib_C_include_TargetConditionals_h},
    {"lib/C/include/_types.h", lib_C_include__types_h, sizeof lib_C_include__types_h},
    {"lib/C/include/alloca.h", lib_C_include_alloca_h, sizeof lib_C_include_alloca_h},
    {"lib/C/include/assert.h", lib_C_include_assert_h, sizeof lib_C_include_assert_h},
    {"lib/C/include/copyfile.h", lib_C_include_copyfile_h, sizeof lib_C_include_copyfile_h},
    {"lib/C/include/crt_externs.h", lib_C_include_crt_externs_h, sizeof lib_C_include_crt_externs_h},
    {"lib/C/include/ctype.h", lib_C_include_ctype_h, sizeof lib_C_include_ctype_h},
    {"lib/C/include/dirent.h", lib_C_include_dirent_h, sizeof lib_C_include_dirent_h},
    {"lib/C/include/dlfcn.h", lib_C_include_dlfcn_h, sizeof lib_C_include_dlfcn_h},
    {"lib/C/include/err.h", lib_C_include_err_h, sizeof lib_C_include_err_h},
    {"lib/C/include/errno.h", lib_C_include_errno_h, sizeof lib_C_include_errno_h},
    {"lib/C/include/execinfo.h", lib_C_include_execinfo_h, sizeof lib_C_include_execinfo_h},
    {"lib/C/include/fcntl.h", lib_C_include_fcntl_h, sizeof lib_C_include_fcntl_h},
    {"lib/C/include/fenv.h", lib_C_include_fenv_h, sizeof lib_C_include_fenv_h},
    {"lib/C/include/float.h", lib_C_include_float_h, sizeof lib_C_include_float_h},
    {"lib/C/include/fnmatch.h", lib_C_include_fnmatch_h, sizeof lib_C_include_fnmatch_h},
    {"lib/C/include/fts.h", lib_C_include_fts_h, sizeof lib_C_include_fts_h},
    {"lib/C/include/gethostuuid.h", lib_C_include_gethostuuid_h, sizeof lib_C_include_gethostuuid_h},
    {"lib/C/include/getopt.h", lib_C_include_getopt_h, sizeof lib_C_include_getopt_h},
    {"lib/C/include/glob.h", lib_C_include_glob_h, sizeof lib_C_include_glob_h},
    {"lib/C/include/grp.h", lib_C_include_grp_h, sizeof lib_C_include_grp_h},
    {"lib/C/include/ifaddrs.h", lib_C_include_ifaddrs_h, sizeof lib_C_include_ifaddrs_h},
    {"lib/C/include/inttypes.h", lib_C_include_inttypes_h, sizeof lib_C_include_inttypes_h},
    {"lib/C/include/iso646.h", lib_C_include_iso646_h, sizeof lib_C_include_iso646_h},
    {"lib/C/include/libgen.h", lib_C_include_libgen_h, sizeof lib_C_include_libgen_h},
    {"lib/C/include/limits.h", lib_C_include_limits_h, sizeof lib_C_include_limits_h},
    {"lib/C/include/locale.h", lib_C_include_locale_h, sizeof lib_C_include_locale_h},
    {"lib/C/include/math.h", lib_C_include_math_h, sizeof lib_C_include_math_h},
    {"lib/C/include/memory.h", lib_C_include_memory_h, sizeof lib_C_include_memory_h},
    {"lib/C/include/netdb.h", lib_C_include_netdb_h, sizeof lib_C_include_netdb_h},
    {"lib/C/include/nl_types.h", lib_C_include_nl_types_h, sizeof lib_C_include_nl_types_h},
    {"lib/C/include/paths.h", lib_C_include_paths_h, sizeof lib_C_include_paths_h},
    {"lib/C/include/poll.h", lib_C_include_poll_h, sizeof lib_C_include_poll_h},
    {"lib/C/include/pthread.h", lib_C_include_pthread_h, sizeof lib_C_include_pthread_h},
    {"lib/C/include/pwd.h", lib_C_include_pwd_h, sizeof lib_C_include_pwd_h},
    {"lib/C/include/regex.h", lib_C_include_regex_h, sizeof lib_C_include_regex_h},
    {"lib/C/include/removefile.h", lib_C_include_removefile_h, sizeof lib_C_include_removefile_h},
    {"lib/C/include/sched.h", lib_C_include_sched_h, sizeof lib_C_include_sched_h},
    {"lib/C/include/search.h", lib_C_include_search_h, sizeof lib_C_include_search_h},
    {"lib/C/include/semaphore.h", lib_C_include_semaphore_h, sizeof lib_C_include_semaphore_h},
    {"lib/C/include/setjmp.h", lib_C_include_setjmp_h, sizeof lib_C_include_setjmp_h},
    {"lib/C/include/signal.h", lib_C_include_signal_h, sizeof lib_C_include_signal_h},
    {"lib/C/include/spawn.h", lib_C_include_spawn_h, sizeof lib_C_include_spawn_h},
    {"lib/C/include/sqlite3.h", lib_C_include_sqlite3_h, sizeof lib_C_include_sqlite3_h},
    {"lib/C/include/standards.h", lib_C_include_standards_h, sizeof lib_C_include_standards_h},
    {"lib/C/include/stdalign.h", lib_C_include_stdalign_h, sizeof lib_C_include_stdalign_h},
    {"lib/C/include/stdarg.h", lib_C_include_stdarg_h, sizeof lib_C_include_stdarg_h},
    {"lib/C/include/stdatomic.h", lib_C_include_stdatomic_h, sizeof lib_C_include_stdatomic_h},
    {"lib/C/include/stdbool.h", lib_C_include_stdbool_h, sizeof lib_C_include_stdbool_h},
    {"lib/C/include/stddef.h", lib_C_include_stddef_h, sizeof lib_C_include_stddef_h},
    {"lib/C/include/stdint.h", lib_C_include_stdint_h, sizeof lib_C_include_stdint_h},
    {"lib/C/include/stdio.h", lib_C_include_stdio_h, sizeof lib_C_include_stdio_h},
    {"lib/C/include/stdlib.h", lib_C_include_stdlib_h, sizeof lib_C_include_stdlib_h},
    {"lib/C/include/stdnoreturn.h", lib_C_include_stdnoreturn_h, sizeof lib_C_include_stdnoreturn_h},
    {"lib/C/include/string.h", lib_C_include_string_h, sizeof lib_C_include_string_h},
    {"lib/C/include/strings.h", lib_C_include_strings_h, sizeof lib_C_include_strings_h},
    {"lib/C/include/sysexits.h", lib_C_include_sysexits_h, sizeof lib_C_include_sysexits_h},
    {"lib/C/include/syslog.h", lib_C_include_syslog_h, sizeof lib_C_include_syslog_h},
    {"lib/C/include/termios.h", lib_C_include_termios_h, sizeof lib_C_include_termios_h},
    {"lib/C/include/time.h", lib_C_include_time_h, sizeof lib_C_include_time_h},
    {"lib/C/include/ulimit.h", lib_C_include_ulimit_h, sizeof lib_C_include_ulimit_h},
    {"lib/C/include/unistd.h", lib_C_include_unistd_h, sizeof lib_C_include_unistd_h},
    {"lib/C/include/util.h", lib_C_include_util_h, sizeof lib_C_include_util_h},
    {"lib/C/include/utime.h", lib_C_include_utime_h, sizeof lib_C_include_utime_h},
    {"lib/C/include/wchar.h", lib_C_include_wchar_h, sizeof lib_C_include_wchar_h},
    {"lib/C/include/wctype.h", lib_C_include_wctype_h, sizeof lib_C_include_wctype_h},
    {"lib/C/include/xlocale.h", lib_C_include_xlocale_h, sizeof lib_C_include_xlocale_h},
    {"lib/C/include/zconf.h", lib_C_include_zconf_h, sizeof lib_C_include_zconf_h},
    {"lib/C/include/zlib.h", lib_C_include_zlib_h, sizeof lib_C_include_zlib_h},
    {"lib/C/include/CommonCrypto/CommonCrypto.h", lib_C_include_CommonCrypto_CommonCrypto_h, sizeof lib_C_include_CommonCrypto_CommonCrypto_h},
    {"lib/C/include/CommonCrypto/CommonCryptoError.h", lib_C_include_CommonCrypto_CommonCryptoError_h, sizeof lib_C_include_CommonCrypto_CommonCryptoError_h},
    {"lib/C/include/CommonCrypto/CommonCryptor.h", lib_C_include_CommonCrypto_CommonCryptor_h, sizeof lib_C_include_CommonCrypto_CommonCryptor_h},
    {"lib/C/include/CommonCrypto/CommonDigest.h", lib_C_include_CommonCrypto_CommonDigest_h, sizeof lib_C_include_CommonCrypto_CommonDigest_h},
    {"lib/C/include/CommonCrypto/CommonHMAC.h", lib_C_include_CommonCrypto_CommonHMAC_h, sizeof lib_C_include_CommonCrypto_CommonHMAC_h},
    {"lib/C/include/CommonCrypto/CommonKeyDerivation.h", lib_C_include_CommonCrypto_CommonKeyDerivation_h, sizeof lib_C_include_CommonCrypto_CommonKeyDerivation_h},
    {"lib/C/include/CommonCrypto/CommonRandom.h", lib_C_include_CommonCrypto_CommonRandom_h, sizeof lib_C_include_CommonCrypto_CommonRandom_h},
    {"lib/C/include/CommonCrypto/CommonSymmetricKeywrap.h", lib_C_include_CommonCrypto_CommonSymmetricKeywrap_h, sizeof lib_C_include_CommonCrypto_CommonSymmetricKeywrap_h},
    {"lib/C/include/arpa/inet.h", lib_C_include_arpa_inet_h, sizeof lib_C_include_arpa_inet_h},
    {"lib/C/include/libkern/OSAtomic.h", lib_C_include_libkern_OSAtomic_h, sizeof lib_C_include_libkern_OSAtomic_h},
    {"lib/C/include/libkern/OSAtomicDeprecated.h", lib_C_include_libkern_OSAtomicDeprecated_h, sizeof lib_C_include_libkern_OSAtomicDeprecated_h},
    {"lib/C/include/libkern/OSAtomicQueue.h", lib_C_include_libkern_OSAtomicQueue_h, sizeof lib_C_include_libkern_OSAtomicQueue_h},
    {"lib/C/include/libkern/OSByteOrder.h", lib_C_include_libkern_OSByteOrder_h, sizeof lib_C_include_libkern_OSByteOrder_h},
    {"lib/C/include/libkern/OSCacheControl.h", lib_C_include_libkern_OSCacheControl_h, sizeof lib_C_include_libkern_OSCacheControl_h},
    {"lib/C/include/libkern/OSReturn.h", lib_C_include_libkern_OSReturn_h, sizeof lib_C_include_libkern_OSReturn_h},
    {"lib/C/include/libkern/OSSpinLockDeprecated.h", lib_C_include_libkern_OSSpinLockDeprecated_h, sizeof lib_C_include_libkern_OSSpinLockDeprecated_h},
    {"lib/C/include/libkern/OSTypes.h", lib_C_include_libkern_OSTypes_h, sizeof lib_C_include_libkern_OSTypes_h},
    {"lib/C/include/libkern/_OSByteOrder.h", lib_C_include_libkern__OSByteOrder_h, sizeof lib_C_include_libkern__OSByteOrder_h},
    {"lib/C/include/mach/boolean.h", lib_C_include_mach_boolean_h, sizeof lib_C_include_mach_boolean_h},
    {"lib/C/include/mach/clock.h", lib_C_include_mach_clock_h, sizeof lib_C_include_mach_clock_h},
    {"lib/C/include/mach/clock_types.h", lib_C_include_mach_clock_types_h, sizeof lib_C_include_mach_clock_types_h},
    {"lib/C/include/mach/error.h", lib_C_include_mach_error_h, sizeof lib_C_include_mach_error_h},
    {"lib/C/include/mach/exception_types.h", lib_C_include_mach_exception_types_h, sizeof lib_C_include_mach_exception_types_h},
    {"lib/C/include/mach/host_info.h", lib_C_include_mach_host_info_h, sizeof lib_C_include_mach_host_info_h},
    {"lib/C/include/mach/kern_return.h", lib_C_include_mach_kern_return_h, sizeof lib_C_include_mach_kern_return_h},
    {"lib/C/include/mach/mach.h", lib_C_include_mach_mach_h, sizeof lib_C_include_mach_mach_h},
    {"lib/C/include/mach/mach_error.h", lib_C_include_mach_mach_error_h, sizeof lib_C_include_mach_mach_error_h},
    {"lib/C/include/mach/mach_host.h", lib_C_include_mach_mach_host_h, sizeof lib_C_include_mach_mach_host_h},
    {"lib/C/include/mach/mach_init.h", lib_C_include_mach_mach_init_h, sizeof lib_C_include_mach_mach_init_h},
    {"lib/C/include/mach/mach_interface.h", lib_C_include_mach_mach_interface_h, sizeof lib_C_include_mach_mach_interface_h},
    {"lib/C/include/mach/mach_port.h", lib_C_include_mach_mach_port_h, sizeof lib_C_include_mach_mach_port_h},
    {"lib/C/include/mach/mach_time.h", lib_C_include_mach_mach_time_h, sizeof lib_C_include_mach_mach_time_h},
    {"lib/C/include/mach/mach_traps.h", lib_C_include_mach_mach_traps_h, sizeof lib_C_include_mach_mach_traps_h},
    {"lib/C/include/mach/mach_types.h", lib_C_include_mach_mach_types_h, sizeof lib_C_include_mach_mach_types_h},
    {"lib/C/include/mach/mach_vm.h", lib_C_include_mach_mach_vm_h, sizeof lib_C_include_mach_mach_vm_h},
    {"lib/C/include/mach/machine.h", lib_C_include_mach_machine_h, sizeof lib_C_include_mach_machine_h},
    {"lib/C/include/mach/message.h", lib_C_include_mach_message_h, sizeof lib_C_include_mach_message_h},
    {"lib/C/include/mach/policy.h", lib_C_include_mach_policy_h, sizeof lib_C_include_mach_policy_h},
    {"lib/C/include/mach/port.h", lib_C_include_mach_port_h, sizeof lib_C_include_mach_port_h},
    {"lib/C/include/mach/semaphore.h", lib_C_include_mach_semaphore_h, sizeof lib_C_include_mach_semaphore_h},
    {"lib/C/include/mach/std_types.h", lib_C_include_mach_std_types_h, sizeof lib_C_include_mach_std_types_h},
    {"lib/C/include/mach/sync_policy.h", lib_C_include_mach_sync_policy_h, sizeof lib_C_include_mach_sync_policy_h},
    {"lib/C/include/mach/task.h", lib_C_include_mach_task_h, sizeof lib_C_include_mach_task_h},
    {"lib/C/include/mach/task_info.h", lib_C_include_mach_task_info_h, sizeof lib_C_include_mach_task_info_h},
    {"lib/C/include/mach/task_policy.h", lib_C_include_mach_task_policy_h, sizeof lib_C_include_mach_task_policy_h},
    {"lib/C/include/mach/task_special_ports.h", lib_C_include_mach_task_special_ports_h, sizeof lib_C_include_mach_task_special_ports_h},
    {"lib/C/include/mach/thread_act.h", lib_C_include_mach_thread_act_h, sizeof lib_C_include_mach_thread_act_h},
    {"lib/C/include/mach/thread_info.h", lib_C_include_mach_thread_info_h, sizeof lib_C_include_mach_thread_info_h},
    {"lib/C/include/mach/thread_policy.h", lib_C_include_mach_thread_policy_h, sizeof lib_C_include_mach_thread_policy_h},
    {"lib/C/include/mach/thread_status.h", lib_C_include_mach_thread_status_h, sizeof lib_C_include_mach_thread_status_h},
    {"lib/C/include/mach/thread_switch.h", lib_C_include_mach_thread_switch_h, sizeof lib_C_include_mach_thread_switch_h},
    {"lib/C/include/mach/time_value.h", lib_C_include_mach_time_value_h, sizeof lib_C_include_mach_time_value_h},
    {"lib/C/include/mach/vm_behavior.h", lib_C_include_mach_vm_behavior_h, sizeof lib_C_include_mach_vm_behavior_h},
    {"lib/C/include/mach/vm_inherit.h", lib_C_include_mach_vm_inherit_h, sizeof lib_C_include_mach_vm_inherit_h},
    {"lib/C/include/mach/vm_map.h", lib_C_include_mach_vm_map_h, sizeof lib_C_include_mach_vm_map_h},
    {"lib/C/include/mach/vm_page_size.h", lib_C_include_mach_vm_page_size_h, sizeof lib_C_include_mach_vm_page_size_h},
    {"lib/C/include/mach/vm_param.h", lib_C_include_mach_vm_param_h, sizeof lib_C_include_mach_vm_param_h},
    {"lib/C/include/mach/vm_prot.h", lib_C_include_mach_vm_prot_h, sizeof lib_C_include_mach_vm_prot_h},
    {"lib/C/include/mach/vm_purgable.h", lib_C_include_mach_vm_purgable_h, sizeof lib_C_include_mach_vm_purgable_h},
    {"lib/C/include/mach/vm_region.h", lib_C_include_mach_vm_region_h, sizeof lib_C_include_mach_vm_region_h},
    {"lib/C/include/mach/vm_statistics.h", lib_C_include_mach_vm_statistics_h, sizeof lib_C_include_mach_vm_statistics_h},
    {"lib/C/include/mach/vm_sync.h", lib_C_include_mach_vm_sync_h, sizeof lib_C_include_mach_vm_sync_h},
    {"lib/C/include/mach/vm_types.h", lib_C_include_mach_vm_types_h, sizeof lib_C_include_mach_vm_types_h},
    {"lib/C/include/mach-o/dyld.h", lib_C_include_mach_o_dyld_h, sizeof lib_C_include_mach_o_dyld_h},
    {"lib/C/include/mach-o/fat.h", lib_C_include_mach_o_fat_h, sizeof lib_C_include_mach_o_fat_h},
    {"lib/C/include/mach-o/getsect.h", lib_C_include_mach_o_getsect_h, sizeof lib_C_include_mach_o_getsect_h},
    {"lib/C/include/mach-o/ldsyms.h", lib_C_include_mach_o_ldsyms_h, sizeof lib_C_include_mach_o_ldsyms_h},
    {"lib/C/include/mach-o/loader.h", lib_C_include_mach_o_loader_h, sizeof lib_C_include_mach_o_loader_h},
    {"lib/C/include/mach-o/nlist.h", lib_C_include_mach_o_nlist_h, sizeof lib_C_include_mach_o_nlist_h},
    {"lib/C/include/machine/endian.h", lib_C_include_machine_endian_h, sizeof lib_C_include_machine_endian_h},
    {"lib/C/include/malloc/malloc.h", lib_C_include_malloc_malloc_h, sizeof lib_C_include_malloc_malloc_h},
    {"lib/C/include/net/ethernet.h", lib_C_include_net_ethernet_h, sizeof lib_C_include_net_ethernet_h},
    {"lib/C/include/net/if.h", lib_C_include_net_if_h, sizeof lib_C_include_net_if_h},
    {"lib/C/include/net/if_dl.h", lib_C_include_net_if_dl_h, sizeof lib_C_include_net_if_dl_h},
    {"lib/C/include/net/if_types.h", lib_C_include_net_if_types_h, sizeof lib_C_include_net_if_types_h},
    {"lib/C/include/netinet/icmp6.h", lib_C_include_netinet_icmp6_h, sizeof lib_C_include_netinet_icmp6_h},
    {"lib/C/include/netinet/in.h", lib_C_include_netinet_in_h, sizeof lib_C_include_netinet_in_h},
    {"lib/C/include/netinet/in_systm.h", lib_C_include_netinet_in_systm_h, sizeof lib_C_include_netinet_in_systm_h},
    {"lib/C/include/netinet/ip.h", lib_C_include_netinet_ip_h, sizeof lib_C_include_netinet_ip_h},
    {"lib/C/include/netinet/ip6.h", lib_C_include_netinet_ip6_h, sizeof lib_C_include_netinet_ip6_h},
    {"lib/C/include/netinet/ip_icmp.h", lib_C_include_netinet_ip_icmp_h, sizeof lib_C_include_netinet_ip_icmp_h},
    {"lib/C/include/netinet/tcp.h", lib_C_include_netinet_tcp_h, sizeof lib_C_include_netinet_tcp_h},
    {"lib/C/include/netinet/udp.h", lib_C_include_netinet_udp_h, sizeof lib_C_include_netinet_udp_h},
    {"lib/C/include/os/availability.h", lib_C_include_os_availability_h, sizeof lib_C_include_os_availability_h},
    {"lib/C/include/os/base.h", lib_C_include_os_base_h, sizeof lib_C_include_os_base_h},
    {"lib/C/include/os/clock.h", lib_C_include_os_clock_h, sizeof lib_C_include_os_clock_h},
    {"lib/C/include/os/lock.h", lib_C_include_os_lock_h, sizeof lib_C_include_os_lock_h},
    {"lib/C/include/os/os_sync_wait_on_address.h", lib_C_include_os_os_sync_wait_on_address_h, sizeof lib_C_include_os_os_sync_wait_on_address_h},
    {"lib/C/include/os/overflow.h", lib_C_include_os_overflow_h, sizeof lib_C_include_os_overflow_h},
    {"lib/C/include/os/proc.h", lib_C_include_os_proc_h, sizeof lib_C_include_os_proc_h},
    {"lib/C/include/pthread/introspection.h", lib_C_include_pthread_introspection_h, sizeof lib_C_include_pthread_introspection_h},
    {"lib/C/include/pthread/pthread.h", lib_C_include_pthread_pthread_h, sizeof lib_C_include_pthread_pthread_h},
    {"lib/C/include/pthread/qos.h", lib_C_include_pthread_qos_h, sizeof lib_C_include_pthread_qos_h},
    {"lib/C/include/pthread/sched.h", lib_C_include_pthread_sched_h, sizeof lib_C_include_pthread_sched_h},
    {"lib/C/include/pthread/stack_np.h", lib_C_include_pthread_stack_np_h, sizeof lib_C_include_pthread_stack_np_h},
    {"lib/C/include/sys/_threads.h", lib_C_include_sys__threads_h, sizeof lib_C_include_sys__threads_h},
    {"lib/C/include/sys/appleapiopts.h", lib_C_include_sys_appleapiopts_h, sizeof lib_C_include_sys_appleapiopts_h},
    {"lib/C/include/sys/cdefs.h", lib_C_include_sys_cdefs_h, sizeof lib_C_include_sys_cdefs_h},
    {"lib/C/include/sys/clonefile.h", lib_C_include_sys_clonefile_h, sizeof lib_C_include_sys_clonefile_h},
    {"lib/C/include/sys/dirent.h", lib_C_include_sys_dirent_h, sizeof lib_C_include_sys_dirent_h},
    {"lib/C/include/sys/endian.h", lib_C_include_sys_endian_h, sizeof lib_C_include_sys_endian_h},
    {"lib/C/include/sys/errno.h", lib_C_include_sys_errno_h, sizeof lib_C_include_sys_errno_h},
    {"lib/C/include/sys/event.h", lib_C_include_sys_event_h, sizeof lib_C_include_sys_event_h},
    {"lib/C/include/sys/fcntl.h", lib_C_include_sys_fcntl_h, sizeof lib_C_include_sys_fcntl_h},
    {"lib/C/include/sys/file.h", lib_C_include_sys_file_h, sizeof lib_C_include_sys_file_h},
    {"lib/C/include/sys/filio.h", lib_C_include_sys_filio_h, sizeof lib_C_include_sys_filio_h},
    {"lib/C/include/sys/ioccom.h", lib_C_include_sys_ioccom_h, sizeof lib_C_include_sys_ioccom_h},
    {"lib/C/include/sys/ioctl.h", lib_C_include_sys_ioctl_h, sizeof lib_C_include_sys_ioctl_h},
    {"lib/C/include/sys/ipc.h", lib_C_include_sys_ipc_h, sizeof lib_C_include_sys_ipc_h},
    {"lib/C/include/sys/mman.h", lib_C_include_sys_mman_h, sizeof lib_C_include_sys_mman_h},
    {"lib/C/include/sys/mount.h", lib_C_include_sys_mount_h, sizeof lib_C_include_sys_mount_h},
    {"lib/C/include/sys/param.h", lib_C_include_sys_param_h, sizeof lib_C_include_sys_param_h},
    {"lib/C/include/sys/poll.h", lib_C_include_sys_poll_h, sizeof lib_C_include_sys_poll_h},
    {"lib/C/include/sys/proc.h", lib_C_include_sys_proc_h, sizeof lib_C_include_sys_proc_h},
    {"lib/C/include/sys/qos.h", lib_C_include_sys_qos_h, sizeof lib_C_include_sys_qos_h},
    {"lib/C/include/sys/queue.h", lib_C_include_sys_queue_h, sizeof lib_C_include_sys_queue_h},
    {"lib/C/include/sys/resource.h", lib_C_include_sys_resource_h, sizeof lib_C_include_sys_resource_h},
    {"lib/C/include/sys/select.h", lib_C_include_sys_select_h, sizeof lib_C_include_sys_select_h},
    {"lib/C/include/sys/sem.h", lib_C_include_sys_sem_h, sizeof lib_C_include_sys_sem_h},
    {"lib/C/include/sys/semaphore.h", lib_C_include_sys_semaphore_h, sizeof lib_C_include_sys_semaphore_h},
    {"lib/C/include/sys/shm.h", lib_C_include_sys_shm_h, sizeof lib_C_include_sys_shm_h},
    {"lib/C/include/sys/signal.h", lib_C_include_sys_signal_h, sizeof lib_C_include_sys_signal_h},
    {"lib/C/include/sys/socket.h", lib_C_include_sys_socket_h, sizeof lib_C_include_sys_socket_h},
    {"lib/C/include/sys/sockio.h", lib_C_include_sys_sockio_h, sizeof lib_C_include_sys_sockio_h},
    {"lib/C/include/sys/spawn.h", lib_C_include_sys_spawn_h, sizeof lib_C_include_sys_spawn_h},
    {"lib/C/include/sys/stat.h", lib_C_include_sys_stat_h, sizeof lib_C_include_sys_stat_h},
    {"lib/C/include/sys/statvfs.h", lib_C_include_sys_statvfs_h, sizeof lib_C_include_sys_statvfs_h},
    {"lib/C/include/sys/sysctl.h", lib_C_include_sys_sysctl_h, sizeof lib_C_include_sys_sysctl_h},
    {"lib/C/include/sys/syslimits.h", lib_C_include_sys_syslimits_h, sizeof lib_C_include_sys_syslimits_h},
    {"lib/C/include/sys/syslog.h", lib_C_include_sys_syslog_h, sizeof lib_C_include_sys_syslog_h},
    {"lib/C/include/sys/termios.h", lib_C_include_sys_termios_h, sizeof lib_C_include_sys_termios_h},
    {"lib/C/include/sys/time.h", lib_C_include_sys_time_h, sizeof lib_C_include_sys_time_h},
    {"lib/C/include/sys/timeb.h", lib_C_include_sys_timeb_h, sizeof lib_C_include_sys_timeb_h},
    {"lib/C/include/sys/times.h", lib_C_include_sys_times_h, sizeof lib_C_include_sys_times_h},
    {"lib/C/include/sys/ttycom.h", lib_C_include_sys_ttycom_h, sizeof lib_C_include_sys_ttycom_h},
    {"lib/C/include/sys/types.h", lib_C_include_sys_types_h, sizeof lib_C_include_sys_types_h},
    {"lib/C/include/sys/ucred.h", lib_C_include_sys_ucred_h, sizeof lib_C_include_sys_ucred_h},
    {"lib/C/include/sys/uio.h", lib_C_include_sys_uio_h, sizeof lib_C_include_sys_uio_h},
    {"lib/C/include/sys/un.h", lib_C_include_sys_un_h, sizeof lib_C_include_sys_un_h},
    {"lib/C/include/sys/unistd.h", lib_C_include_sys_unistd_h, sizeof lib_C_include_sys_unistd_h},
    {"lib/C/include/sys/utsname.h", lib_C_include_sys_utsname_h, sizeof lib_C_include_sys_utsname_h},
    {"lib/C/include/sys/vsock.h", lib_C_include_sys_vsock_h, sizeof lib_C_include_sys_vsock_h},
    {"lib/C/include/sys/wait.h", lib_C_include_sys_wait_h, sizeof lib_C_include_sys_wait_h},
    {"lib/C/include/sys/xattr.h", lib_C_include_sys_xattr_h, sizeof lib_C_include_sys_xattr_h},
    {"lib/C/include/uuid/uuid.h", lib_C_include_uuid_uuid_h, sizeof lib_C_include_uuid_uuid_h},
    {"lib/C/src/apple.c", lib_C_src_apple_c, sizeof lib_C_src_apple_c},
    {"lib/C/src/crypto.c", lib_C_src_crypto_c, sizeof lib_C_src_crypto_c},
    {"lib/C/src/ctype.c", lib_C_src_ctype_c, sizeof lib_C_src_ctype_c},
    {"lib/C/src/file.h", lib_C_src_file_h, sizeof lib_C_src_file_h},
    {"lib/C/src/format.c", lib_C_src_format_c, sizeof lib_C_src_format_c},
    {"lib/C/src/fts.c", lib_C_src_fts_c, sizeof lib_C_src_fts_c},
    {"lib/C/src/kernel.c", lib_C_src_kernel_c, sizeof lib_C_src_kernel_c},
    {"lib/C/src/kernel.h", lib_C_src_kernel_h, sizeof lib_C_src_kernel_h},
    {"lib/C/src/math.c", lib_C_src_math_c, sizeof lib_C_src_math_c},
    {"lib/C/src/memory.c", lib_C_src_memory_c, sizeof lib_C_src_memory_c},
    {"lib/C/src/native.h", lib_C_src_native_h, sizeof lib_C_src_native_h},
    {"lib/C/src/number.c", lib_C_src_number_c, sizeof lib_C_src_number_c},
    {"lib/C/src/ports.c", lib_C_src_ports_c, sizeof lib_C_src_ports_c},
    {"lib/C/src/signal.c", lib_C_src_signal_c, sizeof lib_C_src_signal_c},
    {"lib/C/src/small.c", lib_C_src_small_c, sizeof lib_C_src_small_c},
    {"lib/C/src/socket.c", lib_C_src_socket_c, sizeof lib_C_src_socket_c},
    {"lib/C/src/sqlite3.c.z", lib_C_src_sqlite3_c_z, sizeof lib_C_src_sqlite3_c_z},
    {"lib/C/src/start.c", lib_C_src_start_c, sizeof lib_C_src_start_c},
    {"lib/C/src/stdio.c", lib_C_src_stdio_c, sizeof lib_C_src_stdio_c},
    {"lib/C/src/string.c", lib_C_src_string_c, sizeof lib_C_src_string_c},
    {"lib/C/src/system.c", lib_C_src_system_c, sizeof lib_C_src_system_c},
    {"lib/C/src/thread.c", lib_C_src_thread_c, sizeof lib_C_src_thread_c},
    {"lib/C/src/time.c", lib_C_src_time_c, sizeof lib_C_src_time_c},
    {"lib/C/src/waiting.h", lib_C_src_waiting_h, sizeof lib_C_src_waiting_h},
    {"lib/C/src/wchar.c", lib_C_src_wchar_c, sizeof lib_C_src_wchar_c},
    {"lib/C/src/wide.c", lib_C_src_wide_c, sizeof lib_C_src_wide_c},
    {"lib/C/src/zlib.c.z", lib_C_src_zlib_c_z, sizeof lib_C_src_zlib_c_z},
    {"lib/C/src/sys/random.h", lib_C_src_sys_random_h, sizeof lib_C_src_sys_random_h},
    {"lib/C/src/sys/syscall.h", lib_C_src_sys_syscall_h, sizeof lib_C_src_sys_syscall_h},
    {"lib/Combine/Combine.swift", lib_Combine_Combine_swift, sizeof lib_Combine_Combine_swift},
    {"lib/Combine/Joins.swift", lib_Combine_Joins_swift, sizeof lib_Combine_Joins_swift},
    {"lib/Combine/OfFoundation.swift", lib_Combine_OfFoundation_swift, sizeof lib_Combine_OfFoundation_swift},
    {"lib/Combine/Sources.swift", lib_Combine_Sources_swift, sizeof lib_Combine_Sources_swift},
    {"lib/Combine/Steps.swift", lib_Combine_Steps_swift, sizeof lib_Combine_Steps_swift},
    {"lib/Combine/Subjects.swift", lib_Combine_Subjects_swift, sizeof lib_Combine_Subjects_swift},
    {"lib/Combine/Times.swift", lib_Combine_Times_swift, sizeof lib_Combine_Times_swift},
    {"lib/CommonCrypto/CommonCrypto.swift", lib_CommonCrypto_CommonCrypto_swift, sizeof lib_CommonCrypto_CommonCrypto_swift},
    {"lib/Compression/Compression.swift", lib_Compression_Compression_swift, sizeof lib_Compression_Compression_swift},
    {"lib/CoreFoundation/CoreFoundation.swift", lib_CoreFoundation_CoreFoundation_swift, sizeof lib_CoreFoundation_CoreFoundation_swift},
    {"lib/Crypto/Crypto.swift", lib_Crypto_Crypto_swift, sizeof lib_Crypto_Crypto_swift},
    {"lib/CryptoKit/Ciphers.swift", lib_CryptoKit_Ciphers_swift, sizeof lib_CryptoKit_Ciphers_swift},
    {"lib/CryptoKit/Curves.swift", lib_CryptoKit_Curves_swift, sizeof lib_CryptoKit_Curves_swift},
    {"lib/CryptoKit/Enclave.swift", lib_CryptoKit_Enclave_swift, sizeof lib_CryptoKit_Enclave_swift},
    {"lib/CryptoKit/HPKE.swift", lib_CryptoKit_HPKE_swift, sizeof lib_CryptoKit_HPKE_swift},
    {"lib/CryptoKit/Hashes.swift", lib_CryptoKit_Hashes_swift, sizeof lib_CryptoKit_Hashes_swift},
    {"lib/Darwin/Apple.swift", lib_Darwin_Apple_swift, sizeof lib_Darwin_Apple_swift},
    {"lib/Darwin/Constants.swift", lib_Darwin_Constants_swift, sizeof lib_Darwin_Constants_swift},
    {"lib/Darwin/Darwin.swift", lib_Darwin_Darwin_swift, sizeof lib_Darwin_Darwin_swift},
    {"lib/Darwin/Errors.swift", lib_Darwin_Errors_swift, sizeof lib_Darwin_Errors_swift},
    {"lib/Darwin/Events.swift", lib_Darwin_Events_swift, sizeof lib_Darwin_Events_swift},
    {"lib/Darwin/Files.swift", lib_Darwin_Files_swift, sizeof lib_Darwin_Files_swift},
    {"lib/Darwin/Folders.swift", lib_Darwin_Folders_swift, sizeof lib_Darwin_Folders_swift},
    {"lib/Darwin/Memory.swift", lib_Darwin_Memory_swift, sizeof lib_Darwin_Memory_swift},
    {"lib/Darwin/Messages.swift", lib_Darwin_Messages_swift, sizeof lib_Darwin_Messages_swift},
    {"lib/Darwin/Numbers.swift", lib_Darwin_Numbers_swift, sizeof lib_Darwin_Numbers_swift},
    {"lib/Darwin/Options.swift", lib_Darwin_Options_swift, sizeof lib_Darwin_Options_swift},
    {"lib/Darwin/Sockets.swift", lib_Darwin_Sockets_swift, sizeof lib_Darwin_Sockets_swift},
    {"lib/Darwin/Texts.swift", lib_Darwin_Texts_swift, sizeof lib_Darwin_Texts_swift},
    {"lib/Darwin/Threads.swift", lib_Darwin_Threads_swift, sizeof lib_Darwin_Threads_swift},
    {"lib/Darwin/Time.swift", lib_Darwin_Time_swift, sizeof lib_Darwin_Time_swift},
    {"lib/Darwin/Types.swift", lib_Darwin_Types_swift, sizeof lib_Darwin_Types_swift},
    {"lib/Dispatch/Data.swift", lib_Dispatch_Data_swift, sizeof lib_Dispatch_Data_swift},
    {"lib/Dispatch/Queue.swift", lib_Dispatch_Queue_swift, sizeof lib_Dispatch_Queue_swift},
    {"lib/Dispatch/Time.swift", lib_Dispatch_Time_swift, sizeof lib_Dispatch_Time_swift},
    {"lib/Foundation/AccessControl.swift", lib_Foundation_AccessControl_swift, sizeof lib_Foundation_AccessControl_swift},
    {"lib/Foundation/Associated.swift", lib_Foundation_Associated_swift, sizeof lib_Foundation_Associated_swift},
    {"lib/Foundation/AsyncText.swift", lib_Foundation_AsyncText_swift, sizeof lib_Foundation_AsyncText_swift},
    {"lib/Foundation/AttributedRanges.swift", lib_Foundation_AttributedRanges_swift, sizeof lib_Foundation_AttributedRanges_swift},
    {"lib/Foundation/AttributedString.swift", lib_Foundation_AttributedString_swift, sizeof lib_Foundation_AttributedString_swift},
    {"lib/Foundation/Bridge.swift", lib_Foundation_Bridge_swift, sizeof lib_Foundation_Bridge_swift},
    {"lib/Foundation/Bundle.swift", lib_Foundation_Bundle_swift, sizeof lib_Foundation_Bundle_swift},
    {"lib/Foundation/Calendar.swift", lib_Foundation_Calendar_swift, sizeof lib_Foundation_Calendar_swift},
    {"lib/Foundation/CalendarSearch.swift", lib_Foundation_CalendarSearch_swift, sizeof lib_Foundation_CalendarSearch_swift},
    {"lib/Foundation/CharacterSet.swift", lib_Foundation_CharacterSet_swift, sizeof lib_Foundation_CharacterSet_swift},
    {"lib/Foundation/Coder.swift", lib_Foundation_Coder_swift, sizeof lib_Foundation_Coder_swift},
    {"lib/Foundation/CodingConfiguration.swift", lib_Foundation_CodingConfiguration_swift, sizeof lib_Foundation_CodingConfiguration_swift},
    {"lib/Foundation/Collections.swift", lib_Foundation_Collections_swift, sizeof lib_Foundation_Collections_swift},
    {"lib/Foundation/ComponentsStyle.swift", lib_Foundation_ComponentsStyle_swift, sizeof lib_Foundation_ComponentsStyle_swift},
    {"lib/Foundation/Compressed.swift", lib_Foundation_Compressed_swift, sizeof lib_Foundation_Compressed_swift},
    {"lib/Foundation/Connections.swift", lib_Foundation_Connections_swift, sizeof lib_Foundation_Connections_swift},
    {"lib/Foundation/CoreFoundation.swift", lib_Foundation_CoreFoundation_swift, sizeof lib_Foundation_CoreFoundation_swift},
    {"lib/Foundation/Credentials.swift", lib_Foundation_Credentials_swift, sizeof lib_Foundation_Credentials_swift},
    {"lib/Foundation/Data.swift", lib_Foundation_Data_swift, sizeof lib_Foundation_Data_swift},
    {"lib/Foundation/Date.swift", lib_Foundation_Date_swift, sizeof lib_Foundation_Date_swift},
    {"lib/Foundation/DateComponentsFormatter.swift", lib_Foundation_DateComponentsFormatter_swift, sizeof lib_Foundation_DateComponentsFormatter_swift},
    {"lib/Foundation/DateFormatter.swift", lib_Foundation_DateFormatter_swift, sizeof lib_Foundation_DateFormatter_swift},
    {"lib/Foundation/DateIntervals.swift", lib_Foundation_DateIntervals_swift, sizeof lib_Foundation_DateIntervals_swift},
    {"lib/Foundation/DatePattern.swift", lib_Foundation_DatePattern_swift, sizeof lib_Foundation_DatePattern_swift},
    {"lib/Foundation/DateStyle.swift", lib_Foundation_DateStyle_swift, sizeof lib_Foundation_DateStyle_swift},
    {"lib/Foundation/Decimal.swift", lib_Foundation_Decimal_swift, sizeof lib_Foundation_Decimal_swift},
    {"lib/Foundation/DispatchData.swift", lib_Foundation_DispatchData_swift, sizeof lib_Foundation_DispatchData_swift},
    {"lib/Foundation/ErrorCodes.swift", lib_Foundation_ErrorCodes_swift, sizeof lib_Foundation_ErrorCodes_swift},
    {"lib/Foundation/Errors.swift", lib_Foundation_Errors_swift, sizeof lib_Foundation_Errors_swift},
    {"lib/Foundation/Exceptions.swift", lib_Foundation_Exceptions_swift, sizeof lib_Foundation_Exceptions_swift},
    {"lib/Foundation/Export.swift", lib_Foundation_Export_swift, sizeof lib_Foundation_Export_swift},
    {"lib/Foundation/FileManager.swift", lib_Foundation_FileManager_swift, sizeof lib_Foundation_FileManager_swift},
    {"lib/Foundation/FileWrapper.swift", lib_Foundation_FileWrapper_swift, sizeof lib_Foundation_FileWrapper_swift},
    {"lib/Foundation/Files.swift", lib_Foundation_Files_swift, sizeof lib_Foundation_Files_swift},
    {"lib/Foundation/FormatStyle.swift", lib_Foundation_FormatStyle_swift, sizeof lib_Foundation_FormatStyle_swift},
    {"lib/Foundation/Geometry.swift", lib_Foundation_Geometry_swift, sizeof lib_Foundation_Geometry_swift},
    {"lib/Foundation/Grammar.swift", lib_Foundation_Grammar_swift, sizeof lib_Foundation_Grammar_swift},
    {"lib/Foundation/HTTP2.swift", lib_Foundation_HTTP2_swift, sizeof lib_Foundation_HTTP2_swift},
    {"lib/Foundation/ItemProvider.swift", lib_Foundation_ItemProvider_swift, sizeof lib_Foundation_ItemProvider_swift},
    {"lib/Foundation/JSON5.swift", lib_Foundation_JSON5_swift, sizeof lib_Foundation_JSON5_swift},
    {"lib/Foundation/JSONCoders.swift", lib_Foundation_JSONCoders_swift, sizeof lib_Foundation_JSONCoders_swift},
    {"lib/Foundation/JSONText.swift", lib_Foundation_JSONText_swift, sizeof lib_Foundation_JSONText_swift},
    {"lib/Foundation/Keychain.swift", lib_Foundation_Keychain_swift, sizeof lib_Foundation_Keychain_swift},
    {"lib/Foundation/KeychainNames.swift", lib_Foundation_KeychainNames_swift, sizeof lib_Foundation_KeychainNames_swift},
    {"lib/Foundation/Kinds.swift", lib_Foundation_Kinds_swift, sizeof lib_Foundation_Kinds_swift},
    {"lib/Foundation/Languages.swift", lib_Foundation_Languages_swift, sizeof lib_Foundation_Languages_swift},
    {"lib/Foundation/Loading.swift", lib_Foundation_Loading_swift, sizeof lib_Foundation_Loading_swift},
    {"lib/Foundation/Locale.swift", lib_Foundation_Locale_swift, sizeof lib_Foundation_Locale_swift},
    {"lib/Foundation/LocaleNames.swift", lib_Foundation_LocaleNames_swift, sizeof lib_Foundation_LocaleNames_swift},
    {"lib/Foundation/LocaleText.swift", lib_Foundation_LocaleText_swift, sizeof lib_Foundation_LocaleText_swift},
    {"lib/Foundation/Markdown.swift", lib_Foundation_Markdown_swift, sizeof lib_Foundation_Markdown_swift},
    {"lib/Foundation/Measurement.swift", lib_Foundation_Measurement_swift, sizeof lib_Foundation_Measurement_swift},
    {"lib/Foundation/MeasurementFormatter.swift", lib_Foundation_MeasurementFormatter_swift, sizeof lib_Foundation_MeasurementFormatter_swift},
    {"lib/Foundation/MeasurementStyle.swift", lib_Foundation_MeasurementStyle_swift, sizeof lib_Foundation_MeasurementStyle_swift},
    {"lib/Foundation/Messages.swift", lib_Foundation_Messages_swift, sizeof lib_Foundation_Messages_swift},
    {"lib/Foundation/Mirrors.swift", lib_Foundation_Mirrors_swift, sizeof lib_Foundation_Mirrors_swift},
    {"lib/Foundation/NSAttributedString.swift", lib_Foundation_NSAttributedString_swift, sizeof lib_Foundation_NSAttributedString_swift},
    {"lib/Foundation/NSString.swift", lib_Foundation_NSString_swift, sizeof lib_Foundation_NSString_swift},
    {"lib/Foundation/Neighbours.swift", lib_Foundation_Neighbours_swift, sizeof lib_Foundation_Neighbours_swift},
    {"lib/Foundation/NetServices.swift", lib_Foundation_NetServices_swift, sizeof lib_Foundation_NetServices_swift},
    {"lib/Foundation/Notifications.swift", lib_Foundation_Notifications_swift, sizeof lib_Foundation_Notifications_swift},
    {"lib/Foundation/NumberFormatter.swift", lib_Foundation_NumberFormatter_swift, sizeof lib_Foundation_NumberFormatter_swift},
    {"lib/Foundation/NumberText.swift", lib_Foundation_NumberText_swift, sizeof lib_Foundation_NumberText_swift},
    {"lib/Foundation/NumberWords.swift", lib_Foundation_NumberWords_swift, sizeof lib_Foundation_NumberWords_swift},
    {"lib/Foundation/Objects.swift", lib_Foundation_Objects_swift, sizeof lib_Foundation_Objects_swift},
    {"lib/Foundation/Operation.swift", lib_Foundation_Operation_swift, sizeof lib_Foundation_Operation_swift},
    {"lib/Foundation/Paths.swift", lib_Foundation_Paths_swift, sizeof lib_Foundation_Paths_swift},
    {"lib/Foundation/Permissions.swift", lib_Foundation_Permissions_swift, sizeof lib_Foundation_Permissions_swift},
    {"lib/Foundation/PersonNames.swift", lib_Foundation_PersonNames_swift, sizeof lib_Foundation_PersonNames_swift},
    {"lib/Foundation/Places.swift", lib_Foundation_Places_swift, sizeof lib_Foundation_Places_swift},
    {"lib/Foundation/Predicate.swift", lib_Foundation_Predicate_swift, sizeof lib_Foundation_Predicate_swift},
    {"lib/Foundation/Predicates.swift", lib_Foundation_Predicates_swift, sizeof lib_Foundation_Predicates_swift},
    {"lib/Foundation/Process.swift", lib_Foundation_Process_swift, sizeof lib_Foundation_Process_swift},
    {"lib/Foundation/Progress.swift", lib_Foundation_Progress_swift, sizeof lib_Foundation_Progress_swift},
    {"lib/Foundation/PropertyList.swift", lib_Foundation_PropertyList_swift, sizeof lib_Foundation_PropertyList_swift},
    {"lib/Foundation/PropertyListCoders.swift", lib_Foundation_PropertyListCoders_swift, sizeof lib_Foundation_PropertyListCoders_swift},
    {"lib/Foundation/Ranges.swift", lib_Foundation_Ranges_swift, sizeof lib_Foundation_Ranges_swift},
    {"lib/Foundation/RegexParts.swift", lib_Foundation_RegexParts_swift, sizeof lib_Foundation_RegexParts_swift},
    {"lib/Foundation/RegularExpression.swift", lib_Foundation_RegularExpression_swift, sizeof lib_Foundation_RegularExpression_swift},
    {"lib/Foundation/Requests.swift", lib_Foundation_Requests_swift, sizeof lib_Foundation_Requests_swift},
    {"lib/Foundation/RunLoop.swift", lib_Foundation_RunLoop_swift, sizeof lib_Foundation_RunLoop_swift},
    {"lib/Foundation/Runtime.swift", lib_Foundation_Runtime_swift, sizeof lib_Foundation_Runtime_swift},
    {"lib/Foundation/Scanner.swift", lib_Foundation_Scanner_swift, sizeof lib_Foundation_Scanner_swift},
    {"lib/Foundation/SecKeys.swift", lib_Foundation_SecKeys_swift, sizeof lib_Foundation_SecKeys_swift},
    {"lib/Foundation/SecTexts.swift", lib_Foundation_SecTexts_swift, sizeof lib_Foundation_SecTexts_swift},
    {"lib/Foundation/Sharing.swift", lib_Foundation_Sharing_swift, sizeof lib_Foundation_Sharing_swift},
    {"lib/Foundation/Snapshots.swift", lib_Foundation_Snapshots_swift, sizeof lib_Foundation_Snapshots_swift},
    {"lib/Foundation/SocketStreams.swift", lib_Foundation_SocketStreams_swift, sizeof lib_Foundation_SocketStreams_swift},
    {"lib/Foundation/Sockets.swift", lib_Foundation_Sockets_swift, sizeof lib_Foundation_Sockets_swift},
    {"lib/Foundation/Sorting.swift", lib_Foundation_Sorting_swift, sizeof lib_Foundation_Sorting_swift},
    {"lib/Foundation/Streams.swift", lib_Foundation_Streams_swift, sizeof lib_Foundation_Streams_swift},
    {"lib/Foundation/StringEncoding.swift", lib_Foundation_StringEncoding_swift, sizeof lib_Foundation_StringEncoding_swift},
    {"lib/Foundation/StringFormat.swift", lib_Foundation_StringFormat_swift, sizeof lib_Foundation_StringFormat_swift},
    {"lib/Foundation/StringMore.swift", lib_Foundation_StringMore_swift, sizeof lib_Foundation_StringMore_swift},
    {"lib/Foundation/StringSearch.swift", lib_Foundation_StringSearch_swift, sizeof lib_Foundation_StringSearch_swift},
    {"lib/Foundation/Thread.swift", lib_Foundation_Thread_swift, sizeof lib_Foundation_Thread_swift},
    {"lib/Foundation/TimeZone.swift", lib_Foundation_TimeZone_swift, sizeof lib_Foundation_TimeZone_swift},
    {"lib/Foundation/Transforms.swift", lib_Foundation_Transforms_swift, sizeof lib_Foundation_Transforms_swift},
    {"lib/Foundation/Truncating.swift", lib_Foundation_Truncating_swift, sizeof lib_Foundation_Truncating_swift},
    {"lib/Foundation/Trust.swift", lib_Foundation_Trust_swift, sizeof lib_Foundation_Trust_swift},
    {"lib/Foundation/URL.swift", lib_Foundation_URL_swift, sizeof lib_Foundation_URL_swift},
    {"lib/Foundation/URLCache.swift", lib_Foundation_URLCache_swift, sizeof lib_Foundation_URLCache_swift},
    {"lib/Foundation/URLParts.swift", lib_Foundation_URLParts_swift, sizeof lib_Foundation_URLParts_swift},
    {"lib/Foundation/URLProtocol.swift", lib_Foundation_URLProtocol_swift, sizeof lib_Foundation_URLProtocol_swift},
    {"lib/Foundation/URLResource.swift", lib_Foundation_URLResource_swift, sizeof lib_Foundation_URLResource_swift},
    {"lib/Foundation/URLSession.swift", lib_Foundation_URLSession_swift, sizeof lib_Foundation_URLSession_swift},
    {"lib/Foundation/URLStyle.swift", lib_Foundation_URLStyle_swift, sizeof lib_Foundation_URLStyle_swift},
    {"lib/Foundation/UUID.swift", lib_Foundation_UUID_swift, sizeof lib_Foundation_UUID_swift},
    {"lib/Foundation/Ubiquitous.swift", lib_Foundation_Ubiquitous_swift, sizeof lib_Foundation_Ubiquitous_swift},
    {"lib/Foundation/Units.swift", lib_Foundation_Units_swift, sizeof lib_Foundation_Units_swift},
    {"lib/Foundation/UserDefaults.swift", lib_Foundation_UserDefaults_swift, sizeof lib_Foundation_UserDefaults_swift},
    {"lib/Foundation/ValueTransformer.swift", lib_Foundation_ValueTransformer_swift, sizeof lib_Foundation_ValueTransformer_swift},
    {"lib/Foundation/Wording.swift", lib_Foundation_Wording_swift, sizeof lib_Foundation_Wording_swift},
    {"lib/Foundation/XMLParser.swift", lib_Foundation_XMLParser_swift, sizeof lib_Foundation_XMLParser_swift},
    {"lib/Native/Crypt.swift", lib_Native_Crypt_swift, sizeof lib_Native_Crypt_swift},
    {"lib/Native/DER.swift", lib_Native_DER_swift, sizeof lib_Native_DER_swift},
    {"lib/Native/Interfaces.swift", lib_Native_Interfaces_swift, sizeof lib_Native_Interfaces_swift},
    {"lib/Native/Keys.swift", lib_Native_Keys_swift, sizeof lib_Native_Keys_swift},
    {"lib/Native/Named.swift", lib_Native_Named_swift, sizeof lib_Native_Named_swift},
    {"lib/Native/Names.swift", lib_Native_Names_swift, sizeof lib_Native_Names_swift},
    {"lib/Native/Secure.swift", lib_Native_Secure_swift, sizeof lib_Native_Secure_swift},
    {"lib/Native/Shapes.swift", lib_Native_Shapes_swift, sizeof lib_Native_Shapes_swift},
    {"lib/Native/Sockets.swift", lib_Native_Sockets_swift, sizeof lib_Native_Sockets_swift},
    {"lib/Native/System.swift", lib_Native_System_swift, sizeof lib_Native_System_swift},
    {"lib/Native/Unpacker.swift", lib_Native_Unpacker_swift, sizeof lib_Native_Unpacker_swift},
    {"lib/Native/Unready.swift", lib_Native_Unready_swift, sizeof lib_Native_Unready_swift},
    {"lib/Native/Waiting.swift", lib_Native_Waiting_swift, sizeof lib_Native_Waiting_swift},
    {"lib/OSLog/OSLog.swift", lib_OSLog_OSLog_swift, sizeof lib_OSLog_OSLog_swift},
    {"lib/ObjectiveC/ObjectiveC.swift", lib_ObjectiveC_ObjectiveC_swift, sizeof lib_ObjectiveC_ObjectiveC_swift},
    {"lib/Observation/Observation.swift", lib_Observation_Observation_swift, sizeof lib_Observation_Observation_swift},
    {"lib/PackageDescription/PackageDescription.swift", lib_PackageDescription_PackageDescription_swift, sizeof lib_PackageDescription_PackageDescription_swift},
    {"lib/PackageDescription/Targets.swift", lib_PackageDescription_Targets_swift, sizeof lib_PackageDescription_Targets_swift},
    {"lib/Regex/Engine.swift", lib_Regex_Engine_swift, sizeof lib_Regex_Engine_swift},
    {"lib/Regex/Kinds.swift", lib_Regex_Kinds_swift, sizeof lib_Regex_Kinds_swift},
    {"lib/Regex/Parser.swift", lib_Regex_Parser_swift, sizeof lib_Regex_Parser_swift},
    {"lib/Regex/Regex.swift", lib_Regex_Regex_swift, sizeof lib_Regex_Regex_swift},
    {"lib/Regex/Tree.swift", lib_Regex_Tree_swift, sizeof lib_Regex_Tree_swift},
    {"lib/RegexBuilder/RegexBuilder.swift", lib_RegexBuilder_RegexBuilder_swift, sizeof lib_RegexBuilder_RegexBuilder_swift},
    {"lib/Swift/Array.swift", lib_Swift_Array_swift, sizeof lib_Swift_Array_swift},
    {"lib/Swift/Codable.swift", lib_Swift_Codable_swift, sizeof lib_Swift_Codable_swift},
    {"lib/Swift/Collection.swift", lib_Swift_Collection_swift, sizeof lib_Swift_Collection_swift},
    {"lib/Swift/Concurrency.swift", lib_Swift_Concurrency_swift, sizeof lib_Swift_Concurrency_swift},
    {"lib/Swift/Core.swift", lib_Swift_Core_swift, sizeof lib_Swift_Core_swift},
    {"lib/Swift/Dictionary.swift", lib_Swift_Dictionary_swift, sizeof lib_Swift_Dictionary_swift},
    {"lib/Swift/Differences.swift", lib_Swift_Differences_swift, sizeof lib_Swift_Differences_swift},
    {"lib/Swift/Floats.swift", lib_Swift_Floats_swift, sizeof lib_Swift_Floats_swift},
    {"lib/Swift/InlineArray.swift", lib_Swift_InlineArray_swift, sizeof lib_Swift_InlineArray_swift},
    {"lib/Swift/Integers.swift", lib_Swift_Integers_swift, sizeof lib_Swift_Integers_swift},
    {"lib/Swift/KeyPath.swift", lib_Swift_KeyPath_swift, sizeof lib_Swift_KeyPath_swift},
    {"lib/Swift/Lazy.swift", lib_Swift_Lazy_swift, sizeof lib_Swift_Lazy_swift},
    {"lib/Swift/Memory.swift", lib_Swift_Memory_swift, sizeof lib_Swift_Memory_swift},
    {"lib/Swift/Numbers.swift", lib_Swift_Numbers_swift, sizeof lib_Swift_Numbers_swift},
    {"lib/Swift/Optional.swift", lib_Swift_Optional_swift, sizeof lib_Swift_Optional_swift},
    {"lib/Swift/Output.swift", lib_Swift_Output_swift, sizeof lib_Swift_Output_swift},
    {"lib/Swift/Pointers.swift", lib_Swift_Pointers_swift, sizeof lib_Swift_Pointers_swift},
    {"lib/Swift/Range.swift", lib_Swift_Range_swift, sizeof lib_Swift_Range_swift},
    {"lib/Swift/RangeSets.swift", lib_Swift_RangeSets_swift, sizeof lib_Swift_RangeSets_swift},
    {"lib/Swift/ScalarNames.swift", lib_Swift_ScalarNames_swift, sizeof lib_Swift_ScalarNames_swift},
    {"lib/Swift/Sequence.swift", lib_Swift_Sequence_swift, sizeof lib_Swift_Sequence_swift},
    {"lib/Swift/Span.swift", lib_Swift_Span_swift, sizeof lib_Swift_Span_swift},
    {"lib/Swift/String.swift", lib_Swift_String_swift, sizeof lib_Swift_String_swift},
    {"lib/Swift/Unicode.swift", lib_Swift_Unicode_swift, sizeof lib_Swift_Unicode_swift},
    {"lib/Swift/Vectors.swift", lib_Swift_Vectors_swift, sizeof lib_Swift_Vectors_swift},
    {"lib/Swift/Views.swift", lib_Swift_Views_swift, sizeof lib_Swift_Views_swift},
    {"lib/Swift/Wide.swift", lib_Swift_Wide_swift, sizeof lib_Swift_Wide_swift},
    {"lib/Synchronization/Atomic.swift", lib_Synchronization_Atomic_swift, sizeof lib_Synchronization_Atomic_swift},
    {"lib/Synchronization/Mutex.swift", lib_Synchronization_Mutex_swift, sizeof lib_Synchronization_Mutex_swift},
    {"lib/Synchronization/Values.swift", lib_Synchronization_Values_swift, sizeof lib_Synchronization_Values_swift},
    {"lib/__C/Streams.swift", lib___C_Streams_swift, sizeof lib___C_Streams_swift},
    {"lib/os/os.swift", lib_os_os_swift, sizeof lib_os_os_swift},
    {"lib/simd/Functions.swift", lib_simd_Functions_swift, sizeof lib_simd_Functions_swift},
    {"lib/simd/Lengths.swift", lib_simd_Lengths_swift, sizeof lib_simd_Lengths_swift},
    {"lib/simd/Matrices.swift", lib_simd_Matrices_swift, sizeof lib_simd_Matrices_swift},
    {"lib/simd/Names.swift", lib_simd_Names_swift, sizeof lib_simd_Names_swift},
    {"lib/simd/Quaternions.swift", lib_simd_Quaternions_swift, sizeof lib_simd_Quaternions_swift},
    {"modules/AVFAudio/AVFAudio.swift", modules_AVFAudio_AVFAudio_swift, sizeof modules_AVFAudio_AVFAudio_swift},
    {"modules/AVFAudio/Films.swift", modules_AVFAudio_Films_swift, sizeof modules_AVFAudio_Films_swift},
    {"modules/AVFAudio/Tapes.swift", modules_AVFAudio_Tapes_swift, sizeof modules_AVFAudio_Tapes_swift},
    {"modules/AVFoundation/AVFoundation.swift", modules_AVFoundation_AVFoundation_swift, sizeof modules_AVFoundation_AVFoundation_swift},
    {"modules/AVFoundation/Capture.swift", modules_AVFoundation_Capture_swift, sizeof modules_AVFoundation_Capture_swift},
    {"modules/AVFoundation/Films.swift", modules_AVFoundation_Films_swift, sizeof modules_AVFoundation_Films_swift},
    {"modules/AVFoundation/Player.swift", modules_AVFoundation_Player_swift, sizeof modules_AVFoundation_Player_swift},
    {"modules/AVKit/AVKit.swift", modules_AVKit_AVKit_swift, sizeof modules_AVKit_AVKit_swift},
    {"modules/Accelerate/Lines.swift", modules_Accelerate_Lines_swift, sizeof modules_Accelerate_Lines_swift},
    {"modules/Accelerate/Numbers.swift", modules_Accelerate_Numbers_swift, sizeof modules_Accelerate_Numbers_swift},
    {"modules/Accelerate/Pictures.swift", modules_Accelerate_Pictures_swift, sizeof modules_Accelerate_Pictures_swift},
    {"modules/Accelerate/Waves.swift", modules_Accelerate_Waves_swift, sizeof modules_Accelerate_Waves_swift},
    {"modules/Accessibility/Accessibility.swift", modules_Accessibility_Accessibility_swift, sizeof modules_Accessibility_Accessibility_swift},
    {"modules/Accessibility/Charts.swift", modules_Accessibility_Charts_swift, sizeof modules_Accessibility_Charts_swift},
    {"modules/ActivityKit/Activities.swift", modules_ActivityKit_Activities_swift, sizeof modules_ActivityKit_Activities_swift},
    {"modules/AdServices/AdServices.swift", modules_AdServices_AdServices_swift, sizeof modules_AdServices_AdServices_swift},
    {"modules/AdSupport/AdSupport.swift", modules_AdSupport_AdSupport_swift, sizeof modules_AdSupport_AdSupport_swift},
    {"modules/AppIntents/Entities.swift", modules_AppIntents_Entities_swift, sizeof modules_AppIntents_Entities_swift},
    {"modules/AppIntents/Intents.swift", modules_AppIntents_Intents_swift, sizeof modules_AppIntents_Intents_swift},
    {"modules/AppIntents/Summaries.swift", modules_AppIntents_Summaries_swift, sizeof modules_AppIntents_Summaries_swift},
    {"modules/AppIntents/Views.swift", modules_AppIntents_Views_swift, sizeof modules_AppIntents_Views_swift},
    {"modules/AppIntents/Words.swift", modules_AppIntents_Words_swift, sizeof modules_AppIntents_Words_swift},
    {"modules/AppTrackingTransparency/AppTrackingTransparency.swift", modules_AppTrackingTransparency_AppTrackingTransparency_swift, sizeof modules_AppTrackingTransparency_AppTrackingTransparency_swift},
    {"modules/AudioToolbox/AudioToolbox.swift", modules_AudioToolbox_AudioToolbox_swift, sizeof modules_AudioToolbox_AudioToolbox_swift},
    {"modules/AuthenticationServices/Authorization.swift", modules_AuthenticationServices_Authorization_swift, sizeof modules_AuthenticationServices_Authorization_swift},
    {"modules/AuthenticationServices/Views.swift", modules_AuthenticationServices_Views_swift, sizeof modules_AuthenticationServices_Views_swift},
    {"modules/BackgroundTasks/BackgroundTasks.swift", modules_BackgroundTasks_BackgroundTasks_swift, sizeof modules_BackgroundTasks_BackgroundTasks_swift},
    {"modules/CallKit/CallKit.swift", modules_CallKit_CallKit_swift, sizeof modules_CallKit_CallKit_swift},
    {"modules/Charts/Axis.swift", modules_Charts_Axis_swift, sizeof modules_Charts_Axis_swift},
    {"modules/Charts/Chart.swift", modules_Charts_Chart_swift, sizeof modules_Charts_Chart_swift},
    {"modules/Charts/Content.swift", modules_Charts_Content_swift, sizeof modules_Charts_Content_swift},
    {"modules/Charts/Curves.swift", modules_Charts_Curves_swift, sizeof modules_Charts_Curves_swift},
    {"modules/Charts/Marks.swift", modules_Charts_Marks_swift, sizeof modules_Charts_Marks_swift},
    {"modules/Charts/Measures.swift", modules_Charts_Measures_swift, sizeof modules_Charts_Measures_swift},
    {"modules/Charts/Places.swift", modules_Charts_Places_swift, sizeof modules_Charts_Places_swift},
    {"modules/Charts/Plots.swift", modules_Charts_Plots_swift, sizeof modules_Charts_Plots_swift},
    {"modules/Charts/Plottable.swift", modules_Charts_Plottable_swift, sizeof modules_Charts_Plottable_swift},
    {"modules/Charts/Proxy.swift", modules_Charts_Proxy_swift, sizeof modules_Charts_Proxy_swift},
    {"modules/Charts/Scales.swift", modules_Charts_Scales_swift, sizeof modules_Charts_Scales_swift},
    {"modules/Charts/Solved.swift", modules_Charts_Solved_swift, sizeof modules_Charts_Solved_swift},
    {"modules/Charts/Symbols.swift", modules_Charts_Symbols_swift, sizeof modules_Charts_Symbols_swift},
    {"modules/Charts/Ticks.swift", modules_Charts_Ticks_swift, sizeof modules_Charts_Ticks_swift},
    {"modules/CloudKit/Databases.swift", modules_CloudKit_Databases_swift, sizeof modules_CloudKit_Databases_swift},
    {"modules/CloudKit/Records.swift", modules_CloudKit_Records_swift, sizeof modules_CloudKit_Records_swift},
    {"modules/Contacts/Contact.swift", modules_Contacts_Contact_swift, sizeof modules_Contacts_Contact_swift},
    {"modules/Contacts/Store.swift", modules_Contacts_Store_swift, sizeof modules_Contacts_Store_swift},
    {"modules/ContactsUI/ContactsUI.swift", modules_ContactsUI_ContactsUI_swift, sizeof modules_ContactsUI_ContactsUI_swift},
    {"modules/CoreBluetooth/CoreBluetooth.swift", modules_CoreBluetooth_CoreBluetooth_swift, sizeof modules_CoreBluetooth_CoreBluetooth_swift},
    {"modules/CoreData/Batch.swift", modules_CoreData_Batch_swift, sizeof modules_CoreData_Batch_swift},
    {"modules/CoreData/Context.swift", modules_CoreData_Context_swift, sizeof modules_CoreData_Context_swift},
    {"modules/CoreData/Controller.swift", modules_CoreData_Controller_swift, sizeof modules_CoreData_Controller_swift},
    {"modules/CoreData/Coordinator.swift", modules_CoreData_Coordinator_swift, sizeof modules_CoreData_Coordinator_swift},
    {"modules/CoreData/Errors.swift", modules_CoreData_Errors_swift, sizeof modules_CoreData_Errors_swift},
    {"modules/CoreData/Fetch.swift", modules_CoreData_Fetch_swift, sizeof modules_CoreData_Fetch_swift},
    {"modules/CoreData/File.swift", modules_CoreData_File_swift, sizeof modules_CoreData_File_swift},
    {"modules/CoreData/Inquiry.swift", modules_CoreData_Inquiry_swift, sizeof modules_CoreData_Inquiry_swift},
    {"modules/CoreData/Managed.swift", modules_CoreData_Managed_swift, sizeof modules_CoreData_Managed_swift},
    {"modules/CoreData/Merge.swift", modules_CoreData_Merge_swift, sizeof modules_CoreData_Merge_swift},
    {"modules/CoreData/Migration.swift", modules_CoreData_Migration_swift, sizeof modules_CoreData_Migration_swift},
    {"modules/CoreData/Model.swift", modules_CoreData_Model_swift, sizeof modules_CoreData_Model_swift},
    {"modules/CoreData/ModelFile.swift", modules_CoreData_ModelFile_swift, sizeof modules_CoreData_ModelFile_swift},
    {"modules/CoreData/Object.swift", modules_CoreData_Object_swift, sizeof modules_CoreData_Object_swift},
    {"modules/CoreData/Question.swift", modules_CoreData_Question_swift, sizeof modules_CoreData_Question_swift},
    {"modules/CoreData/Shelf.swift", modules_CoreData_Shelf_swift, sizeof modules_CoreData_Shelf_swift},
    {"modules/CoreData/Turning.swift", modules_CoreData_Turning_swift, sizeof modules_CoreData_Turning_swift},
    {"modules/CoreData/Values.swift", modules_CoreData_Values_swift, sizeof modules_CoreData_Values_swift},
    {"modules/CoreData/Written.swift", modules_CoreData_Written_swift, sizeof modules_CoreData_Written_swift},
    {"modules/CoreGraphics/Color.swift", modules_CoreGraphics_Color_swift, sizeof modules_CoreGraphics_Color_swift},
    {"modules/CoreGraphics/Context.swift", modules_CoreGraphics_Context_swift, sizeof modules_CoreGraphics_Context_swift},
    {"modules/CoreGraphics/Corners.swift", modules_CoreGraphics_Corners_swift, sizeof modules_CoreGraphics_Corners_swift},
    {"modules/CoreGraphics/DisplayList.swift", modules_CoreGraphics_DisplayList_swift, sizeof modules_CoreGraphics_DisplayList_swift},
    {"modules/CoreGraphics/Fax.swift", modules_CoreGraphics_Fax_swift, sizeof modules_CoreGraphics_Fax_swift},
    {"modules/CoreGraphics/Image.swift", modules_CoreGraphics_Image_swift, sizeof modules_CoreGraphics_Image_swift},
    {"modules/CoreGraphics/Inks.swift", modules_CoreGraphics_Inks_swift, sizeof modules_CoreGraphics_Inks_swift},
    {"modules/CoreGraphics/Kinds.swift", modules_CoreGraphics_Kinds_swift, sizeof modules_CoreGraphics_Kinds_swift},
    {"modules/CoreGraphics/Layer.swift", modules_CoreGraphics_Layer_swift, sizeof modules_CoreGraphics_Layer_swift},
    {"modules/CoreGraphics/OldFont.swift", modules_CoreGraphics_OldFont_swift, sizeof modules_CoreGraphics_OldFont_swift},
    {"modules/CoreGraphics/PDFColor.swift", modules_CoreGraphics_PDFColor_swift, sizeof modules_CoreGraphics_PDFColor_swift},
    {"modules/CoreGraphics/PDFDrawing.swift", modules_CoreGraphics_PDFDrawing_swift, sizeof modules_CoreGraphics_PDFDrawing_swift},
    {"modules/CoreGraphics/PDFFile.swift", modules_CoreGraphics_PDFFile_swift, sizeof modules_CoreGraphics_PDFFile_swift},
    {"modules/CoreGraphics/PDFFont.swift", modules_CoreGraphics_PDFFont_swift, sizeof modules_CoreGraphics_PDFFont_swift},
    {"modules/CoreGraphics/PDFKey.swift", modules_CoreGraphics_PDFKey_swift, sizeof modules_CoreGraphics_PDFKey_swift},
    {"modules/CoreGraphics/PDFKeys.swift", modules_CoreGraphics_PDFKeys_swift, sizeof modules_CoreGraphics_PDFKeys_swift},
    {"modules/CoreGraphics/PDFNames.swift", modules_CoreGraphics_PDFNames_swift, sizeof modules_CoreGraphics_PDFNames_swift},
    {"modules/CoreGraphics/PDFPages.swift", modules_CoreGraphics_PDFPages_swift, sizeof modules_CoreGraphics_PDFPages_swift},
    {"modules/CoreGraphics/PDFPicture.swift", modules_CoreGraphics_PDFPicture_swift, sizeof modules_CoreGraphics_PDFPicture_swift},
    {"modules/CoreGraphics/PDFWriting.swift", modules_CoreGraphics_PDFWriting_swift, sizeof modules_CoreGraphics_PDFWriting_swift},
    {"modules/CoreGraphics/Painter.swift", modules_CoreGraphics_Painter_swift, sizeof modules_CoreGraphics_Painter_swift},
    {"modules/CoreGraphics/Path.swift", modules_CoreGraphics_Path_swift, sizeof modules_CoreGraphics_Path_swift},
    {"modules/CoreGraphics/PictureFile.swift", modules_CoreGraphics_PictureFile_swift, sizeof modules_CoreGraphics_PictureFile_swift},
    {"modules/CoreGraphics/Pixels.swift", modules_CoreGraphics_Pixels_swift, sizeof modules_CoreGraphics_Pixels_swift},
    {"modules/CoreGraphics/PlainWords.swift", modules_CoreGraphics_PlainWords_swift, sizeof modules_CoreGraphics_PlainWords_swift},
    {"modules/CoreGraphics/Regions.swift", modules_CoreGraphics_Regions_swift, sizeof modules_CoreGraphics_Regions_swift},
    {"modules/CoreGraphics/Shading.swift", modules_CoreGraphics_Shading_swift, sizeof modules_CoreGraphics_Shading_swift},
    {"modules/CoreHaptics/CoreHaptics.swift", modules_CoreHaptics_CoreHaptics_swift, sizeof modules_CoreHaptics_CoreHaptics_swift},
    {"modules/CoreImage/Blurs.swift", modules_CoreImage_Blurs_swift, sizeof modules_CoreImage_Blurs_swift},
    {"modules/CoreImage/BuiltIns.swift", modules_CoreImage_BuiltIns_swift, sizeof modules_CoreImage_BuiltIns_swift},
    {"modules/CoreImage/Codes.swift", modules_CoreImage_Codes_swift, sizeof modules_CoreImage_Codes_swift},
    {"modules/CoreImage/Context.swift", modules_CoreImage_Context_swift, sizeof modules_CoreImage_Context_swift},
    {"modules/CoreImage/Descriptors.swift", modules_CoreImage_Descriptors_swift, sizeof modules_CoreImage_Descriptors_swift},
    {"modules/CoreImage/Filter.swift", modules_CoreImage_Filter_swift, sizeof modules_CoreImage_Filter_swift},
    {"modules/CoreImage/Image.swift", modules_CoreImage_Image_swift, sizeof modules_CoreImage_Image_swift},
    {"modules/CoreImage/Kit.swift", modules_CoreImage_Kit_swift, sizeof modules_CoreImage_Kit_swift},
    {"modules/CoreImage/Looks.swift", modules_CoreImage_Looks_swift, sizeof modules_CoreImage_Looks_swift},
    {"modules/CoreImage/Makers.swift", modules_CoreImage_Makers_swift, sizeof modules_CoreImage_Makers_swift},
    {"modules/CoreImage/Pieces.swift", modules_CoreImage_Pieces_swift, sizeof modules_CoreImage_Pieces_swift},
    {"modules/CoreImage/Shapes.swift", modules_CoreImage_Shapes_swift, sizeof modules_CoreImage_Shapes_swift},
    {"modules/CoreImage/Table.swift", modules_CoreImage_Table_swift, sizeof modules_CoreImage_Table_swift},
    {"modules/CoreImage/Values.swift", modules_CoreImage_Values_swift, sizeof modules_CoreImage_Values_swift},
    {"modules/CoreLocation/Live.swift", modules_CoreLocation_Live_swift, sizeof modules_CoreLocation_Live_swift},
    {"modules/CoreLocation/Manager.swift", modules_CoreLocation_Manager_swift, sizeof modules_CoreLocation_Manager_swift},
    {"modules/CoreLocation/Values.swift", modules_CoreLocation_Values_swift, sizeof modules_CoreLocation_Values_swift},
    {"modules/CoreLocationUI/CoreLocationUI.swift", modules_CoreLocationUI_CoreLocationUI_swift, sizeof modules_CoreLocationUI_CoreLocationUI_swift},
    {"modules/CoreMedia/CoreMedia.swift", modules_CoreMedia_CoreMedia_swift, sizeof modules_CoreMedia_CoreMedia_swift},
    {"modules/CoreMotion/CoreMotion.swift", modules_CoreMotion_CoreMotion_swift, sizeof modules_CoreMotion_CoreMotion_swift},
    {"modules/CoreServices/CoreServices.swift", modules_CoreServices_CoreServices_swift, sizeof modules_CoreServices_CoreServices_swift},
    {"modules/CoreSpotlight/CoreSpotlight.swift", modules_CoreSpotlight_CoreSpotlight_swift, sizeof modules_CoreSpotlight_CoreSpotlight_swift},
    {"modules/CoreTelephony/CoreTelephony.swift", modules_CoreTelephony_CoreTelephony_swift, sizeof modules_CoreTelephony_CoreTelephony_swift},
    {"modules/CoreText/Beside.swift", modules_CoreText_Beside_swift, sizeof modules_CoreText_Beside_swift},
    {"modules/CoreText/Breaks.swift", modules_CoreText_Breaks_swift, sizeof modules_CoreText_Breaks_swift},
    {"modules/CoreText/CoreText.swift", modules_CoreText_CoreText_swift, sizeof modules_CoreText_CoreText_swift},
    {"modules/CoreText/Cut.swift", modules_CoreText_Cut_swift, sizeof modules_CoreText_Cut_swift},
    {"modules/CoreText/Drawing.swift", modules_CoreText_Drawing_swift, sizeof modules_CoreText_Drawing_swift},
    {"modules/CoreText/FaceTables.swift", modules_CoreText_FaceTables_swift, sizeof modules_CoreText_FaceTables_swift},
    {"modules/CoreText/Faces.swift", modules_CoreText_Faces_swift, sizeof modules_CoreText_Faces_swift},
    {"modules/CoreText/Font.swift", modules_CoreText_Font_swift, sizeof modules_CoreText_Font_swift},
    {"modules/CoreText/Forms.swift", modules_CoreText_Forms_swift, sizeof modules_CoreText_Forms_swift},
    {"modules/CoreText/Frames.swift", modules_CoreText_Frames_swift, sizeof modules_CoreText_Frames_swift},
    {"modules/CoreText/GraphicsFont.swift", modules_CoreText_GraphicsFont_swift, sizeof modules_CoreText_GraphicsFont_swift},
    {"modules/CoreText/Joined.swift", modules_CoreText_Joined_swift, sizeof modules_CoreText_Joined_swift},
    {"modules/CoreText/Letters.swift", modules_CoreText_Letters_swift, sizeof modules_CoreText_Letters_swift},
    {"modules/CoreText/Pairs.swift", modules_CoreText_Pairs_swift, sizeof modules_CoreText_Pairs_swift},
    {"modules/CoreText/Scripts.swift", modules_CoreText_Scripts_swift, sizeof modules_CoreText_Scripts_swift},
    {"modules/CoreText/Signs.swift", modules_CoreText_Signs_swift, sizeof modules_CoreText_Signs_swift},
    {"modules/CoreText/Systems.swift", modules_CoreText_Systems_swift, sizeof modules_CoreText_Systems_swift},
    {"modules/CoreText/Ways.swift", modules_CoreText_Ways_swift, sizeof modules_CoreText_Ways_swift},
    {"modules/CoreText/Widths.swift", modules_CoreText_Widths_swift, sizeof modules_CoreText_Widths_swift},
    {"modules/CoreTransferable/CoreTransferable.swift", modules_CoreTransferable_CoreTransferable_swift, sizeof modules_CoreTransferable_CoreTransferable_swift},
    {"modules/CoreVideo/CoreVideo.swift", modules_CoreVideo_CoreVideo_swift, sizeof modules_CoreVideo_CoreVideo_swift},
    {"modules/DeveloperToolsSupport/Resources.swift", modules_DeveloperToolsSupport_Resources_swift, sizeof modules_DeveloperToolsSupport_Resources_swift},
    {"modules/DeviceCheck/DeviceCheck.swift", modules_DeviceCheck_DeviceCheck_swift, sizeof modules_DeviceCheck_DeviceCheck_swift},
    {"modules/EventKit/Store.swift", modules_EventKit_Store_swift, sizeof modules_EventKit_Store_swift},
    {"modules/EventKit/Things.swift", modules_EventKit_Things_swift, sizeof modules_EventKit_Things_swift},
    {"modules/EventKitUI/Controllers.swift", modules_EventKitUI_Controllers_swift, sizeof modules_EventKitUI_Controllers_swift},
    {"modules/FoundationModels/Content.swift", modules_FoundationModels_Content_swift, sizeof modules_FoundationModels_Content_swift},
    {"modules/FoundationModels/Session.swift", modules_FoundationModels_Session_swift, sizeof modules_FoundationModels_Session_swift},
    {"modules/GameController/GameController.swift", modules_GameController_GameController_swift, sizeof modules_GameController_GameController_swift},
    {"modules/GameKit/GameKit.swift", modules_GameKit_GameKit_swift, sizeof modules_GameKit_GameKit_swift},
    {"modules/GameplayKit/Chance.swift", modules_GameplayKit_Chance_swift, sizeof modules_GameplayKit_Chance_swift},
    {"modules/GameplayKit/Worlds.swift", modules_GameplayKit_Worlds_swift, sizeof modules_GameplayKit_Worlds_swift},
    {"modules/HealthKit/Queries.swift", modules_HealthKit_Queries_swift, sizeof modules_HealthKit_Queries_swift},
    {"modules/HealthKit/Samples.swift", modules_HealthKit_Samples_swift, sizeof modules_HealthKit_Samples_swift},
    {"modules/HealthKit/Store.swift", modules_HealthKit_Store_swift, sizeof modules_HealthKit_Store_swift},
    {"modules/HealthKit/Types.swift", modules_HealthKit_Types_swift, sizeof modules_HealthKit_Types_swift},
    {"modules/HealthKit/Units.swift", modules_HealthKit_Units_swift, sizeof modules_HealthKit_Units_swift},
    {"modules/HealthKit/Workouts.swift", modules_HealthKit_Workouts_swift, sizeof modules_HealthKit_Workouts_swift},
    {"modules/ImageIO/Files.swift", modules_ImageIO_Files_swift, sizeof modules_ImageIO_Files_swift},
    {"modules/ImageIO/ImageIO.swift", modules_ImageIO_ImageIO_swift, sizeof modules_ImageIO_ImageIO_swift},
    {"modules/ImageIO/Keys.swift", modules_ImageIO_Keys_swift, sizeof modules_ImageIO_Keys_swift},
    {"modules/ImageIO/Notes.swift", modules_ImageIO_Notes_swift, sizeof modules_ImageIO_Notes_swift},
    {"modules/Intents/Intents.swift", modules_Intents_Intents_swift, sizeof modules_Intents_Intents_swift},
    {"modules/IntentsUI/IntentsUI.swift", modules_IntentsUI_IntentsUI_swift, sizeof modules_IntentsUI_IntentsUI_swift},
    {"modules/JavaScriptCore/Functions.swift", modules_JavaScriptCore_Functions_swift, sizeof modules_JavaScriptCore_Functions_swift},
    {"modules/JavaScriptCore/JSContext.swift", modules_JavaScriptCore_JSContext_swift, sizeof modules_JavaScriptCore_JSContext_swift},
    {"modules/JavaScriptCore/JSExport.swift", modules_JavaScriptCore_JSExport_swift, sizeof modules_JavaScriptCore_JSExport_swift},
    {"modules/JavaScriptCore/JSValue.swift", modules_JavaScriptCore_JSValue_swift, sizeof modules_JavaScriptCore_JSValue_swift},
    {"modules/JavaScriptCore/JSVirtualMachine.swift", modules_JavaScriptCore_JSVirtualMachine_swift, sizeof modules_JavaScriptCore_JSVirtualMachine_swift},
    {"modules/JavaScriptCore/Wire.swift", modules_JavaScriptCore_Wire_swift, sizeof modules_JavaScriptCore_Wire_swift},
    {"modules/LinkPresentation/LinkPresentation.swift", modules_LinkPresentation_LinkPresentation_swift, sizeof modules_LinkPresentation_LinkPresentation_swift},
    {"modules/LocalAuthentication/LocalAuthentication.swift", modules_LocalAuthentication_LocalAuthentication_swift, sizeof modules_LocalAuthentication_LocalAuthentication_swift},
    {"modules/MapKit/AnnotationViews.swift", modules_MapKit_AnnotationViews_swift, sizeof modules_MapKit_AnnotationViews_swift},
    {"modules/MapKit/Camera.swift", modules_MapKit_Camera_swift, sizeof modules_MapKit_Camera_swift},
    {"modules/MapKit/Controls.swift", modules_MapKit_Controls_swift, sizeof modules_MapKit_Controls_swift},
    {"modules/MapKit/Geometry.swift", modules_MapKit_Geometry_swift, sizeof modules_MapKit_Geometry_swift},
    {"modules/MapKit/Map.swift", modules_MapKit_Map_swift, sizeof modules_MapKit_Map_swift},
    {"modules/MapKit/MapContent.swift", modules_MapKit_MapContent_swift, sizeof modules_MapKit_MapContent_swift},
    {"modules/MapKit/MapView.swift", modules_MapKit_MapView_swift, sizeof modules_MapKit_MapView_swift},
    {"modules/MapKit/Renderers.swift", modules_MapKit_Renderers_swift, sizeof modules_MapKit_Renderers_swift},
    {"modules/MapKit/Services.swift", modules_MapKit_Services_swift, sizeof modules_MapKit_Services_swift},
    {"modules/MapKit/Shapes.swift", modules_MapKit_Shapes_swift, sizeof modules_MapKit_Shapes_swift},
    {"modules/MediaPlayer/Library.swift", modules_MediaPlayer_Library_swift, sizeof modules_MediaPlayer_Library_swift},
    {"modules/MediaPlayer/NowPlaying.swift", modules_MediaPlayer_NowPlaying_swift, sizeof modules_MediaPlayer_NowPlaying_swift},
    {"modules/MediaPlayer/Player.swift", modules_MediaPlayer_Player_swift, sizeof modules_MediaPlayer_Player_swift},
    {"modules/MessageUI/MessageUI.swift", modules_MessageUI_MessageUI_swift, sizeof modules_MessageUI_MessageUI_swift},
    {"modules/Metal/Metal.swift", modules_Metal_Metal_swift, sizeof modules_Metal_Metal_swift},
    {"modules/MetalKit/MetalKit.swift", modules_MetalKit_MetalKit_swift, sizeof modules_MetalKit_MetalKit_swift},
    {"modules/MetalPerformanceShaders/MetalPerformanceShaders.swift", modules_MetalPerformanceShaders_MetalPerformanceShaders_swift, sizeof modules_MetalPerformanceShaders_MetalPerformanceShaders_swift},
    {"modules/MetricKit/MetricKit.swift", modules_MetricKit_MetricKit_swift, sizeof modules_MetricKit_MetricKit_swift},
    {"modules/MobileCoreServices/MobileCoreServices.swift", modules_MobileCoreServices_MobileCoreServices_swift, sizeof modules_MobileCoreServices_MobileCoreServices_swift},
    {"modules/MultipeerConnectivity/Browser.swift", modules_MultipeerConnectivity_Browser_swift, sizeof modules_MultipeerConnectivity_Browser_swift},
    {"modules/MultipeerConnectivity/Nearby.swift", modules_MultipeerConnectivity_Nearby_swift, sizeof modules_MultipeerConnectivity_Nearby_swift},
    {"modules/MultipeerConnectivity/Peers.swift", modules_MultipeerConnectivity_Peers_swift, sizeof modules_MultipeerConnectivity_Peers_swift},
    {"modules/MultipeerConnectivity/Session.swift", modules_MultipeerConnectivity_Session_swift, sizeof modules_MultipeerConnectivity_Session_swift},
    {"modules/NaturalLanguage/NaturalLanguage.swift", modules_NaturalLanguage_NaturalLanguage_swift, sizeof modules_NaturalLanguage_NaturalLanguage_swift},
    {"modules/NaturalLanguage/Tokens.swift", modules_NaturalLanguage_Tokens_swift, sizeof modules_NaturalLanguage_Tokens_swift},
    {"modules/Network/Browser.swift", modules_Network_Browser_swift, sizeof modules_Network_Browser_swift},
    {"modules/Network/Connection.swift", modules_Network_Connection_swift, sizeof modules_Network_Connection_swift},
    {"modules/Network/Framer.swift", modules_Network_Framer_swift, sizeof modules_Network_Framer_swift},
    {"modules/Network/Network.swift", modules_Network_Network_swift, sizeof modules_Network_Network_swift},
    {"modules/Network/Reports.swift", modules_Network_Reports_swift, sizeof modules_Network_Reports_swift},
    {"modules/Network/TLS.swift", modules_Network_TLS_swift, sizeof modules_Network_TLS_swift},
    {"modules/Network/WebSocket.swift", modules_Network_WebSocket_swift, sizeof modules_Network_WebSocket_swift},
    {"modules/NotificationCenter/NotificationCenter.swift", modules_NotificationCenter_NotificationCenter_swift, sizeof modules_NotificationCenter_NotificationCenter_swift},
    {"modules/PDFKit/Annotation.swift", modules_PDFKit_Annotation_swift, sizeof modules_PDFKit_Annotation_swift},
    {"modules/PDFKit/Document.swift", modules_PDFKit_Document_swift, sizeof modules_PDFKit_Document_swift},
    {"modules/PDFKit/Outline.swift", modules_PDFKit_Outline_swift, sizeof modules_PDFKit_Outline_swift},
    {"modules/PDFKit/Page.swift", modules_PDFKit_Page_swift, sizeof modules_PDFKit_Page_swift},
    {"modules/PDFKit/Selection.swift", modules_PDFKit_Selection_swift, sizeof modules_PDFKit_Selection_swift},
    {"modules/PDFKit/View.swift", modules_PDFKit_View_swift, sizeof modules_PDFKit_View_swift},
    {"modules/PDFKit/Words.swift", modules_PDFKit_Words_swift, sizeof modules_PDFKit_Words_swift},
    {"modules/PDFKit/Writing.swift", modules_PDFKit_Writing_swift, sizeof modules_PDFKit_Writing_swift},
    {"modules/PassKit/Passes.swift", modules_PassKit_Passes_swift, sizeof modules_PassKit_Passes_swift},
    {"modules/PassKit/Payments.swift", modules_PassKit_Payments_swift, sizeof modules_PassKit_Payments_swift},
    {"modules/PencilKit/Canvas.swift", modules_PencilKit_Canvas_swift, sizeof modules_PencilKit_Canvas_swift},
    {"modules/PencilKit/Drawing.swift", modules_PencilKit_Drawing_swift, sizeof modules_PencilKit_Drawing_swift},
    {"modules/PencilKit/Tools.swift", modules_PencilKit_Tools_swift, sizeof modules_PencilKit_Tools_swift},
    {"modules/Photos/Changes.swift", modules_Photos_Changes_swift, sizeof modules_Photos_Changes_swift},
    {"modules/Photos/Images.swift", modules_Photos_Images_swift, sizeof modules_Photos_Images_swift},
    {"modules/Photos/Photos.swift", modules_Photos_Photos_swift, sizeof modules_Photos_Photos_swift},
    {"modules/PhotosUI/Library.swift", modules_PhotosUI_Library_swift, sizeof modules_PhotosUI_Library_swift},
    {"modules/PhotosUI/PhotosUI.swift", modules_PhotosUI_PhotosUI_swift, sizeof modules_PhotosUI_PhotosUI_swift},
    {"modules/PushKit/PushKit.swift", modules_PushKit_PushKit_swift, sizeof modules_PushKit_PushKit_swift},
    {"modules/QuartzCore/Animations.swift", modules_QuartzCore_Animations_swift, sizeof modules_QuartzCore_Animations_swift},
    {"modules/QuartzCore/Drawing.swift", modules_QuartzCore_Drawing_swift, sizeof modules_QuartzCore_Drawing_swift},
    {"modules/QuartzCore/Emitters.swift", modules_QuartzCore_Emitters_swift, sizeof modules_QuartzCore_Emitters_swift},
    {"modules/QuartzCore/Kinds.swift", modules_QuartzCore_Kinds_swift, sizeof modules_QuartzCore_Kinds_swift},
    {"modules/QuartzCore/Layers.swift", modules_QuartzCore_Layers_swift, sizeof modules_QuartzCore_Layers_swift},
    {"modules/QuartzCore/Metal.swift", modules_QuartzCore_Metal_swift, sizeof modules_QuartzCore_Metal_swift},
    {"modules/QuartzCore/Movement.swift", modules_QuartzCore_Movement_swift, sizeof modules_QuartzCore_Movement_swift},
    {"modules/QuickLook/QuickLook.swift", modules_QuickLook_QuickLook_swift, sizeof modules_QuickLook_QuickLook_swift},
    {"modules/SafariServices/PageScreen.swift", modules_SafariServices_PageScreen_swift, sizeof modules_SafariServices_PageScreen_swift},
    {"modules/SafariServices/SafariServices.swift", modules_SafariServices_SafariServices_swift, sizeof modules_SafariServices_SafariServices_swift},
    {"modules/SceneKit/Actions.swift", modules_SceneKit_Actions_swift, sizeof modules_SceneKit_Actions_swift},
    {"modules/SceneKit/Brush.swift", modules_SceneKit_Brush_swift, sizeof modules_SceneKit_Brush_swift},
    {"modules/SceneKit/Files.swift", modules_SceneKit_Files_swift, sizeof modules_SceneKit_Files_swift},
    {"modules/SceneKit/Geometry.swift", modules_SceneKit_Geometry_swift, sizeof modules_SceneKit_Geometry_swift},
    {"modules/SceneKit/Materials.swift", modules_SceneKit_Materials_swift, sizeof modules_SceneKit_Materials_swift},
    {"modules/SceneKit/Moves.swift", modules_SceneKit_Moves_swift, sizeof modules_SceneKit_Moves_swift},
    {"modules/SceneKit/Node.swift", modules_SceneKit_Node_swift, sizeof modules_SceneKit_Node_swift},
    {"modules/SceneKit/Paint.swift", modules_SceneKit_Paint_swift, sizeof modules_SceneKit_Paint_swift},
    {"modules/SceneKit/Room.swift", modules_SceneKit_Room_swift, sizeof modules_SceneKit_Room_swift},
    {"modules/SceneKit/Scene.swift", modules_SceneKit_Scene_swift, sizeof modules_SceneKit_Scene_swift},
    {"modules/SceneKit/Shapes.swift", modules_SceneKit_Shapes_swift, sizeof modules_SceneKit_Shapes_swift},
    {"modules/SceneKit/Texture.swift", modules_SceneKit_Texture_swift, sizeof modules_SceneKit_Texture_swift},
    {"modules/SceneKit/Vectors.swift", modules_SceneKit_Vectors_swift, sizeof modules_SceneKit_Vectors_swift},
    {"modules/SceneKit/View.swift", modules_SceneKit_View_swift, sizeof modules_SceneKit_View_swift},
    {"modules/Security/Security.swift", modules_Security_Security_swift, sizeof modules_Security_Security_swift},
    {"modules/Speech/Speech.swift", modules_Speech_Speech_swift, sizeof modules_Speech_Speech_swift},
    {"modules/SpriteKit/Actions.swift", modules_SpriteKit_Actions_swift, sizeof modules_SpriteKit_Actions_swift},
    {"modules/SpriteKit/Archive.swift", modules_SpriteKit_Archive_swift, sizeof modules_SpriteKit_Archive_swift},
    {"modules/SpriteKit/Constraints.swift", modules_SpriteKit_Constraints_swift, sizeof modules_SpriteKit_Constraints_swift},
    {"modules/SpriteKit/Emitter.swift", modules_SpriteKit_Emitter_swift, sizeof modules_SpriteKit_Emitter_swift},
    {"modules/SpriteKit/Node.swift", modules_SpriteKit_Node_swift, sizeof modules_SpriteKit_Node_swift},
    {"modules/SpriteKit/Physics.swift", modules_SpriteKit_Physics_swift, sizeof modules_SpriteKit_Physics_swift},
    {"modules/SpriteKit/Scene.swift", modules_SpriteKit_Scene_swift, sizeof modules_SpriteKit_Scene_swift},
    {"modules/SpriteKit/Solver.swift", modules_SpriteKit_Solver_swift, sizeof modules_SpriteKit_Solver_swift},
    {"modules/SpriteKit/Sprites.swift", modules_SpriteKit_Sprites_swift, sizeof modules_SpriteKit_Sprites_swift},
    {"modules/SpriteKit/Textures.swift", modules_SpriteKit_Textures_swift, sizeof modules_SpriteKit_Textures_swift},
    {"modules/SpriteKit/Tiles.swift", modules_SpriteKit_Tiles_swift, sizeof modules_SpriteKit_Tiles_swift},
    {"modules/StoreKit/Older.swift", modules_StoreKit_Older_swift, sizeof modules_StoreKit_Older_swift},
    {"modules/StoreKit/Product.swift", modules_StoreKit_Product_swift, sizeof modules_StoreKit_Product_swift},
    {"modules/StoreKit/Shop.swift", modules_StoreKit_Shop_swift, sizeof modules_StoreKit_Shop_swift},
    {"modules/StoreKit/Views.swift", modules_StoreKit_Views_swift, sizeof modules_StoreKit_Views_swift},
    {"modules/StoreKitTest/StoreKitTest.swift", modules_StoreKitTest_StoreKitTest_swift, sizeof modules_StoreKitTest_StoreKitTest_swift},
    {"modules/SwiftData/Container.swift", modules_SwiftData_Container_swift, sizeof modules_SwiftData_Container_swift},
    {"modules/SwiftData/Context.swift", modules_SwiftData_Context_swift, sizeof modules_SwiftData_Context_swift},
    {"modules/SwiftData/History.swift", modules_SwiftData_History_swift, sizeof modules_SwiftData_History_swift},
    {"modules/SwiftData/Model.swift", modules_SwiftData_Model_swift, sizeof modules_SwiftData_Model_swift},
    {"modules/SwiftData/Schema.swift", modules_SwiftData_Schema_swift, sizeof modules_SwiftData_Schema_swift},
    {"modules/SwiftUI/Accessibility.swift", modules_SwiftUI_Accessibility_swift, sizeof modules_SwiftUI_Accessibility_swift},
    {"modules/SwiftUI/Alerting.swift", modules_SwiftUI_Alerting_swift, sizeof modules_SwiftUI_Alerting_swift},
    {"modules/SwiftUI/Animation.swift", modules_SwiftUI_Animation_swift, sizeof modules_SwiftUI_Animation_swift},
    {"modules/SwiftUI/Asking.swift", modules_SwiftUI_Asking_swift, sizeof modules_SwiftUI_Asking_swift},
    {"modules/SwiftUI/AsyncImage.swift", modules_SwiftUI_AsyncImage_swift, sizeof modules_SwiftUI_AsyncImage_swift},
    {"modules/SwiftUI/Bars.swift", modules_SwiftUI_Bars_swift, sizeof modules_SwiftUI_Bars_swift},
    {"modules/SwiftUI/Boxes.swift", modules_SwiftUI_Boxes_swift, sizeof modules_SwiftUI_Boxes_swift},
    {"modules/SwiftUI/Bridge.swift", modules_SwiftUI_Bridge_swift, sizeof modules_SwiftUI_Bridge_swift},
    {"modules/SwiftUI/Carrying.swift", modules_SwiftUI_Carrying_swift, sizeof modules_SwiftUI_Carrying_swift},
    {"modules/SwiftUI/Choosing.swift", modules_SwiftUI_Choosing_swift, sizeof modules_SwiftUI_Choosing_swift},
    {"modules/SwiftUI/Columns.swift", modules_SwiftUI_Columns_swift, sizeof modules_SwiftUI_Columns_swift},
    {"modules/SwiftUI/Concentric.swift", modules_SwiftUI_Concentric_swift, sizeof modules_SwiftUI_Concentric_swift},
    {"modules/SwiftUI/Containers.swift", modules_SwiftUI_Containers_swift, sizeof modules_SwiftUI_Containers_swift},
    {"modules/SwiftUI/Controls.swift", modules_SwiftUI_Controls_swift, sizeof modules_SwiftUI_Controls_swift},
    {"modules/SwiftUI/Doing.swift", modules_SwiftUI_Doing_swift, sizeof modules_SwiftUI_Doing_swift},
    {"modules/SwiftUI/Dragging.swift", modules_SwiftUI_Dragging_swift, sizeof modules_SwiftUI_Dragging_swift},
    {"modules/SwiftUI/Drawing.swift", modules_SwiftUI_Drawing_swift, sizeof modules_SwiftUI_Drawing_swift},
    {"modules/SwiftUI/Edges.swift", modules_SwiftUI_Edges_swift, sizeof modules_SwiftUI_Edges_swift},
    {"modules/SwiftUI/Finer.swift", modules_SwiftUI_Finer_swift, sizeof modules_SwiftUI_Finer_swift},
    {"modules/SwiftUI/Focusing.swift", modules_SwiftUI_Focusing_swift, sizeof modules_SwiftUI_Focusing_swift},
    {"modules/SwiftUI/Gauges.swift", modules_SwiftUI_Gauges_swift, sizeof modules_SwiftUI_Gauges_swift},
    {"modules/SwiftUI/Gestures.swift", modules_SwiftUI_Gestures_swift, sizeof modules_SwiftUI_Gestures_swift},
    {"modules/SwiftUI/Glass.swift", modules_SwiftUI_Glass_swift, sizeof modules_SwiftUI_Glass_swift},
    {"modules/SwiftUI/Graphics.swift", modules_SwiftUI_Graphics_swift, sizeof modules_SwiftUI_Graphics_swift},
    {"modules/SwiftUI/Host.swift", modules_SwiftUI_Host_swift, sizeof modules_SwiftUI_Host_swift},
    {"modules/SwiftUI/Hosted.swift", modules_SwiftUI_Hosted_swift, sizeof modules_SwiftUI_Hosted_swift},
    {"modules/SwiftUI/Keeping.swift", modules_SwiftUI_Keeping_swift, sizeof modules_SwiftUI_Keeping_swift},
    {"modules/SwiftUI/Keys.swift", modules_SwiftUI_Keys_swift, sizeof modules_SwiftUI_Keys_swift},
    {"modules/SwiftUI/Layout.swift", modules_SwiftUI_Layout_swift, sizeof modules_SwiftUI_Layout_swift},
    {"modules/SwiftUI/Lazy.swift", modules_SwiftUI_Lazy_swift, sizeof modules_SwiftUI_Lazy_swift},
    {"modules/SwiftUI/Lent.swift", modules_SwiftUI_Lent_swift, sizeof modules_SwiftUI_Lent_swift},
    {"modules/SwiftUI/Letters.swift", modules_SwiftUI_Letters_swift, sizeof modules_SwiftUI_Letters_swift},
    {"modules/SwiftUI/Looks.swift", modules_SwiftUI_Looks_swift, sizeof modules_SwiftUI_Looks_swift},
    {"modules/SwiftUI/Menus.swift", modules_SwiftUI_Menus_swift, sizeof modules_SwiftUI_Menus_swift},
    {"modules/SwiftUI/Meshes.swift", modules_SwiftUI_Meshes_swift, sizeof modules_SwiftUI_Meshes_swift},
    {"modules/SwiftUI/Modifiers.swift", modules_SwiftUI_Modifiers_swift, sizeof modules_SwiftUI_Modifiers_swift},
    {"modules/SwiftUI/Moving.swift", modules_SwiftUI_Moving_swift, sizeof modules_SwiftUI_Moving_swift},
    {"modules/SwiftUI/Newer.swift", modules_SwiftUI_Newer_swift, sizeof modules_SwiftUI_Newer_swift},
    {"modules/SwiftUI/Nodes.swift", modules_SwiftUI_Nodes_swift, sizeof modules_SwiftUI_Nodes_swift},
    {"modules/SwiftUI/Older.swift", modules_SwiftUI_Older_swift, sizeof modules_SwiftUI_Older_swift},
    {"modules/SwiftUI/Opening.swift", modules_SwiftUI_Opening_swift, sizeof modules_SwiftUI_Opening_swift},
    {"modules/SwiftUI/Outlines.swift", modules_SwiftUI_Outlines_swift, sizeof modules_SwiftUI_Outlines_swift},
    {"modules/SwiftUI/Parts.swift", modules_SwiftUI_Parts_swift, sizeof modules_SwiftUI_Parts_swift},
    {"modules/SwiftUI/Phases.swift", modules_SwiftUI_Phases_swift, sizeof modules_SwiftUI_Phases_swift},
    {"modules/SwiftUI/Picked.swift", modules_SwiftUI_Picked_swift, sizeof modules_SwiftUI_Picked_swift},
    {"modules/SwiftUI/Presenting.swift", modules_SwiftUI_Presenting_swift, sizeof modules_SwiftUI_Presenting_swift},
    {"modules/SwiftUI/Pressing.swift", modules_SwiftUI_Pressing_swift, sizeof modules_SwiftUI_Pressing_swift},
    {"modules/SwiftUI/Resources.swift", modules_SwiftUI_Resources_swift, sizeof modules_SwiftUI_Resources_swift},
    {"modules/SwiftUI/Rows.swift", modules_SwiftUI_Rows_swift, sizeof modules_SwiftUI_Rows_swift},
    {"modules/SwiftUI/Scrolling.swift", modules_SwiftUI_Scrolling_swift, sizeof modules_SwiftUI_Scrolling_swift},
    {"modules/SwiftUI/Searching.swift", modules_SwiftUI_Searching_swift, sizeof modules_SwiftUI_Searching_swift},
    {"modules/SwiftUI/Shapes.swift", modules_SwiftUI_Shapes_swift, sizeof modules_SwiftUI_Shapes_swift},
    {"modules/SwiftUI/Sides.swift", modules_SwiftUI_Sides_swift, sizeof modules_SwiftUI_Sides_swift},
    {"modules/SwiftUI/Spacing.swift", modules_SwiftUI_Spacing_swift, sizeof modules_SwiftUI_Spacing_swift},
    {"modules/SwiftUI/Speaking.swift", modules_SwiftUI_Speaking_swift, sizeof modules_SwiftUI_Speaking_swift},
    {"modules/SwiftUI/Springs.swift", modules_SwiftUI_Springs_swift, sizeof modules_SwiftUI_Springs_swift},
    {"modules/SwiftUI/Stacks.swift", modules_SwiftUI_Stacks_swift, sizeof modules_SwiftUI_Stacks_swift},
    {"modules/SwiftUI/State.swift", modules_SwiftUI_State_swift, sizeof modules_SwiftUI_State_swift},
    {"modules/SwiftUI/Styles.swift", modules_SwiftUI_Styles_swift, sizeof modules_SwiftUI_Styles_swift},
    {"modules/SwiftUI/Symbols.swift", modules_SwiftUI_Symbols_swift, sizeof modules_SwiftUI_Symbols_swift},
    {"modules/SwiftUI/TabContents.swift", modules_SwiftUI_TabContents_swift, sizeof modules_SwiftUI_TabContents_swift},
    {"modules/SwiftUI/Tables.swift", modules_SwiftUI_Tables_swift, sizeof modules_SwiftUI_Tables_swift},
    {"modules/SwiftUI/Tabs.swift", modules_SwiftUI_Tabs_swift, sizeof modules_SwiftUI_Tabs_swift},
    {"modules/SwiftUI/Text.swift", modules_SwiftUI_Text_swift, sizeof modules_SwiftUI_Text_swift},
    {"modules/SwiftUI/Titles.swift", modules_SwiftUI_Titles_swift, sizeof modules_SwiftUI_Titles_swift},
    {"modules/SwiftUI/Touching.swift", modules_SwiftUI_Touching_swift, sizeof modules_SwiftUI_Touching_swift},
    {"modules/SwiftUI/Tree.swift", modules_SwiftUI_Tree_swift, sizeof modules_SwiftUI_Tree_swift},
    {"modules/SwiftUI/Values.swift", modules_SwiftUI_Values_swift, sizeof modules_SwiftUI_Values_swift},
    {"modules/SwiftUI/Views.swift", modules_SwiftUI_Views_swift, sizeof modules_SwiftUI_Views_swift},
    {"modules/SwiftUI/Wheels.swift", modules_SwiftUI_Wheels_swift, sizeof modules_SwiftUI_Wheels_swift},
    {"modules/SwiftUI/Words.swift", modules_SwiftUI_Words_swift, sizeof modules_SwiftUI_Words_swift},
    {"modules/SwiftUI/Worth.swift", modules_SwiftUI_Worth_swift, sizeof modules_SwiftUI_Worth_swift},
    {"modules/SwiftUI/Zooming.swift", modules_SwiftUI_Zooming_swift, sizeof modules_SwiftUI_Zooming_swift},
    {"modules/Symbols/Effects.swift", modules_Symbols_Effects_swift, sizeof modules_Symbols_Effects_swift},
    {"modules/SystemConfiguration/Reachability.swift", modules_SystemConfiguration_Reachability_swift, sizeof modules_SystemConfiguration_Reachability_swift},
    {"modules/Testing/Attachments.swift", modules_Testing_Attachments_swift, sizeof modules_Testing_Attachments_swift},
    {"modules/Testing/Exits.swift", modules_Testing_Exits_swift, sizeof modules_Testing_Exits_swift},
    {"modules/Testing/Running.swift", modules_Testing_Running_swift, sizeof modules_Testing_Running_swift},
    {"modules/Testing/Testing.swift", modules_Testing_Testing_swift, sizeof modules_Testing_Testing_swift},
    {"modules/Testing/Tests.swift", modules_Testing_Tests_swift, sizeof modules_Testing_Tests_swift},
    {"modules/Testing/Traits.swift", modules_Testing_Traits_swift, sizeof modules_Testing_Traits_swift},
    {"modules/TipKit/Tips.swift", modules_TipKit_Tips_swift, sizeof modules_TipKit_Tips_swift},
    {"modules/TipKit/Views.swift", modules_TipKit_Views_swift, sizeof modules_TipKit_Views_swift},
    {"modules/Translation/Translation.swift", modules_Translation_Translation_swift, sizeof modules_Translation_Translation_swift},
    {"modules/UIKit/Accessibility.swift", modules_UIKit_Accessibility_swift, sizeof modules_UIKit_Accessibility_swift},
    {"modules/UIKit/AccessibilityNames.swift", modules_UIKit_AccessibilityNames_swift, sizeof modules_UIKit_AccessibilityNames_swift},
    {"modules/UIKit/Animating.swift", modules_UIKit_Animating_swift, sizeof modules_UIKit_Animating_swift},
    {"modules/UIKit/Animators.swift", modules_UIKit_Animators_swift, sizeof modules_UIKit_Animators_swift},
    {"modules/UIKit/Appearing.swift", modules_UIKit_Appearing_swift, sizeof modules_UIKit_Appearing_swift},
    {"modules/UIKit/Application.swift", modules_UIKit_Application_swift, sizeof modules_UIKit_Application_swift},
    {"modules/UIKit/Around.swift", modules_UIKit_Around_swift, sizeof modules_UIKit_Around_swift},
    {"modules/UIKit/AskedApp.swift", modules_UIKit_AskedApp_swift, sizeof modules_UIKit_AskedApp_swift},
    {"modules/UIKit/Audits.swift", modules_UIKit_Audits_swift, sizeof modules_UIKit_Audits_swift},
    {"modules/UIKit/BarItems.swift", modules_UIKit_BarItems_swift, sizeof modules_UIKit_BarItems_swift},
    {"modules/UIKit/BarLooks.swift", modules_UIKit_BarLooks_swift, sizeof modules_UIKit_BarLooks_swift},
    {"modules/UIKit/Bars.swift", modules_UIKit_Bars_swift, sizeof modules_UIKit_Bars_swift},
    {"modules/UIKit/BarsHiding.swift", modules_UIKit_BarsHiding_swift, sizeof modules_UIKit_BarsHiding_swift},
    {"modules/UIKit/BoardCells.swift", modules_UIKit_BoardCells_swift, sizeof modules_UIKit_BoardCells_swift},
    {"modules/UIKit/BoardControllers.swift", modules_UIKit_BoardControllers_swift, sizeof modules_UIKit_BoardControllers_swift},
    {"modules/UIKit/BoardControls.swift", modules_UIKit_BoardControls_swift, sizeof modules_UIKit_BoardControls_swift},
    {"modules/UIKit/BoardFile.swift", modules_UIKit_BoardFile_swift, sizeof modules_UIKit_BoardFile_swift},
    {"modules/UIKit/BoardLaunch.swift", modules_UIKit_BoardLaunch_swift, sizeof modules_UIKit_BoardLaunch_swift},
    {"modules/UIKit/BoardTurns.swift", modules_UIKit_BoardTurns_swift, sizeof modules_UIKit_BoardTurns_swift},
    {"modules/UIKit/BoardViews.swift", modules_UIKit_BoardViews_swift, sizeof modules_UIKit_BoardViews_swift},
    {"modules/UIKit/Boards.swift", modules_UIKit_Boards_swift, sizeof modules_UIKit_Boards_swift},
    {"modules/UIKit/Bodies.swift", modules_UIKit_Bodies_swift, sizeof modules_UIKit_Bodies_swift},
    {"modules/UIKit/ButtonLook.swift", modules_UIKit_ButtonLook_swift, sizeof modules_UIKit_ButtonLook_swift},
    {"modules/UIKit/Calendar.swift", modules_UIKit_Calendar_swift, sizeof modules_UIKit_Calendar_swift},
    {"modules/UIKit/CalendarView.swift", modules_UIKit_CalendarView_swift, sizeof modules_UIKit_CalendarView_swift},
    {"modules/UIKit/Catalogue.swift", modules_UIKit_Catalogue_swift, sizeof modules_UIKit_Catalogue_swift},
    {"modules/UIKit/Cells.swift", modules_UIKit_Cells_swift, sizeof modules_UIKit_Cells_swift},
    {"modules/UIKit/Choosing.swift", modules_UIKit_Choosing_swift, sizeof modules_UIKit_Choosing_swift},
    {"modules/UIKit/Coasting.swift", modules_UIKit_Coasting_swift, sizeof modules_UIKit_Coasting_swift},
    {"modules/UIKit/Collation.swift", modules_UIKit_Collation_swift, sizeof modules_UIKit_Collation_swift},
    {"modules/UIKit/Collection.swift", modules_UIKit_Collection_swift, sizeof modules_UIKit_Collection_swift},
    {"modules/UIKit/CollectionCells.swift", modules_UIKit_CollectionCells_swift, sizeof modules_UIKit_CollectionCells_swift},
    {"modules/UIKit/CollectionLayout.swift", modules_UIKit_CollectionLayout_swift, sizeof modules_UIKit_CollectionLayout_swift},
    {"modules/UIKit/CollectionSource.swift", modules_UIKit_CollectionSource_swift, sizeof modules_UIKit_CollectionSource_swift},
    {"modules/UIKit/CollectionTold.swift", modules_UIKit_CollectionTold_swift, sizeof modules_UIKit_CollectionTold_swift},
    {"modules/UIKit/ColorPicker.swift", modules_UIKit_ColorPicker_swift, sizeof modules_UIKit_ColorPicker_swift},
    {"modules/UIKit/Compositional.swift", modules_UIKit_Compositional_swift, sizeof modules_UIKit_Compositional_swift},
    {"modules/UIKit/Constraints.swift", modules_UIKit_Constraints_swift, sizeof modules_UIKit_Constraints_swift},
    {"modules/UIKit/Content.swift", modules_UIKit_Content_swift, sizeof modules_UIKit_Content_swift},
    {"modules/UIKit/Controllers.swift", modules_UIKit_Controllers_swift, sizeof modules_UIKit_Controllers_swift},
    {"modules/UIKit/Controls.swift", modules_UIKit_Controls_swift, sizeof modules_UIKit_Controls_swift},
    {"modules/UIKit/Diffable.swift", modules_UIKit_Diffable_swift, sizeof modules_UIKit_Diffable_swift},
    {"modules/UIKit/DocumentPicker.swift", modules_UIKit_DocumentPicker_swift, sizeof modules_UIKit_DocumentPicker_swift},
    {"modules/UIKit/Documents.swift", modules_UIKit_Documents_swift, sizeof modules_UIKit_Documents_swift},
    {"modules/UIKit/DragFigure.swift", modules_UIKit_DragFigure_swift, sizeof modules_UIKit_DragFigure_swift},
    {"modules/UIKit/Dragging.swift", modules_UIKit_Dragging_swift, sizeof modules_UIKit_Dragging_swift},
    {"modules/UIKit/Drawing.swift", modules_UIKit_Drawing_swift, sizeof modules_UIKit_Drawing_swift},
    {"modules/UIKit/Dynamics.swift", modules_UIKit_Dynamics_swift, sizeof modules_UIKit_Dynamics_swift},
    {"modules/UIKit/Events.swift", modules_UIKit_Events_swift, sizeof modules_UIKit_Events_swift},
    {"modules/UIKit/FilePages.swift", modules_UIKit_FilePages_swift, sizeof modules_UIKit_FilePages_swift},
    {"modules/UIKit/Fingers.swift", modules_UIKit_Fingers_swift, sizeof modules_UIKit_Fingers_swift},
    {"modules/UIKit/FlowLayout.swift", modules_UIKit_FlowLayout_swift, sizeof modules_UIKit_FlowLayout_swift},
    {"modules/UIKit/FocusNames.swift", modules_UIKit_FocusNames_swift, sizeof modules_UIKit_FocusNames_swift},
    {"modules/UIKit/FontPicker.swift", modules_UIKit_FontPicker_swift, sizeof modules_UIKit_FontPicker_swift},
    {"modules/UIKit/Fragments.swift", modules_UIKit_Fragments_swift, sizeof modules_UIKit_Fragments_swift},
    {"modules/UIKit/Gestures.swift", modules_UIKit_Gestures_swift, sizeof modules_UIKit_Gestures_swift},
    {"modules/UIKit/Heights.swift", modules_UIKit_Heights_swift, sizeof modules_UIKit_Heights_swift},
    {"modules/UIKit/Html.swift", modules_UIKit_Html_swift, sizeof modules_UIKit_Html_swift},
    {"modules/UIKit/HtmlStyles.swift", modules_UIKit_HtmlStyles_swift, sizeof modules_UIKit_HtmlStyles_swift},
    {"modules/UIKit/HtmlTables.swift", modules_UIKit_HtmlTables_swift, sizeof modules_UIKit_HtmlTables_swift},
    {"modules/UIKit/HtmlText.swift", modules_UIKit_HtmlText_swift, sizeof modules_UIKit_HtmlText_swift},
    {"modules/UIKit/Ink.swift", modules_UIKit_Ink_swift, sizeof modules_UIKit_Ink_swift},
    {"modules/UIKit/Interactions.swift", modules_UIKit_Interactions_swift, sizeof modules_UIKit_Interactions_swift},
    {"modules/UIKit/Keyboard.swift", modules_UIKit_Keyboard_swift, sizeof modules_UIKit_Keyboard_swift},
    {"modules/UIKit/LayoutSpecs.swift", modules_UIKit_LayoutSpecs_swift, sizeof modules_UIKit_LayoutSpecs_swift},
    {"modules/UIKit/Lines.swift", modules_UIKit_Lines_swift, sizeof modules_UIKit_Lines_swift},
    {"modules/UIKit/Looks.swift", modules_UIKit_Looks_swift, sizeof modules_UIKit_Looks_swift},
    {"modules/UIKit/MainLoop.swift", modules_UIKit_MainLoop_swift, sizeof modules_UIKit_MainLoop_swift},
    {"modules/UIKit/Melting.swift", modules_UIKit_Melting_swift, sizeof modules_UIKit_Melting_swift},
    {"modules/UIKit/MenuMore.swift", modules_UIKit_MenuMore_swift, sizeof modules_UIKit_MenuMore_swift},
    {"modules/UIKit/Menus.swift", modules_UIKit_Menus_swift, sizeof modules_UIKit_Menus_swift},
    {"modules/UIKit/OldNames.swift", modules_UIKit_OldNames_swift, sizeof modules_UIKit_OldNames_swift},
    {"modules/UIKit/OpenApp.swift", modules_UIKit_OpenApp_swift, sizeof modules_UIKit_OpenApp_swift},
    {"modules/UIKit/Pages.swift", modules_UIKit_Pages_swift, sizeof modules_UIKit_Pages_swift},
    {"modules/UIKit/Paper.swift", modules_UIKit_Paper_swift, sizeof modules_UIKit_Paper_swift},
    {"modules/UIKit/Pasting.swift", modules_UIKit_Pasting_swift, sizeof modules_UIKit_Pasting_swift},
    {"modules/UIKit/PencilNames.swift", modules_UIKit_PencilNames_swift, sizeof modules_UIKit_PencilNames_swift},
    {"modules/UIKit/PictureLibrary.swift", modules_UIKit_PictureLibrary_swift, sizeof modules_UIKit_PictureLibrary_swift},
    {"modules/UIKit/Pictures.swift", modules_UIKit_Pictures_swift, sizeof modules_UIKit_Pictures_swift},
    {"modules/UIKit/Pinching.swift", modules_UIKit_Pinching_swift, sizeof modules_UIKit_Pinching_swift},
    {"modules/UIKit/Printing.swift", modules_UIKit_Printing_swift, sizeof modules_UIKit_Printing_swift},
    {"modules/UIKit/Pulling.swift", modules_UIKit_Pulling_swift, sizeof modules_UIKit_Pulling_swift},
    {"modules/UIKit/RowDrag.swift", modules_UIKit_RowDrag_swift, sizeof modules_UIKit_RowDrag_swift},
    {"modules/UIKit/RowFingers.swift", modules_UIKit_RowFingers_swift, sizeof modules_UIKit_RowFingers_swift},
    {"modules/UIKit/RowMenus.swift", modules_UIKit_RowMenus_swift, sizeof modules_UIKit_RowMenus_swift},
    {"modules/UIKit/RowSide.swift", modules_UIKit_RowSide_swift, sizeof modules_UIKit_RowSide_swift},
    {"modules/UIKit/RowSizes.swift", modules_UIKit_RowSizes_swift, sizeof modules_UIKit_RowSizes_swift},
    {"modules/UIKit/Rtf.swift", modules_UIKit_Rtf_swift, sizeof modules_UIKit_Rtf_swift},
    {"modules/UIKit/Scenes.swift", modules_UIKit_Scenes_swift, sizeof modules_UIKit_Scenes_swift},
    {"modules/UIKit/Scroll.swift", modules_UIKit_Scroll_swift, sizeof modules_UIKit_Scroll_swift},
    {"modules/UIKit/Search.swift", modules_UIKit_Search_swift, sizeof modules_UIKit_Search_swift},
    {"modules/UIKit/Segments.swift", modules_UIKit_Segments_swift, sizeof modules_UIKit_Segments_swift},
    {"modules/UIKit/ShareSheet.swift", modules_UIKit_ShareSheet_swift, sizeof modules_UIKit_ShareSheet_swift},
    {"modules/UIKit/Sheets.swift", modules_UIKit_Sheets_swift, sizeof modules_UIKit_Sheets_swift},
    {"modules/UIKit/Shortcuts.swift", modules_UIKit_Shortcuts_swift, sizeof modules_UIKit_Shortcuts_swift},
    {"modules/UIKit/SideIndex.swift", modules_UIKit_SideIndex_swift, sizeof modules_UIKit_SideIndex_swift},
    {"modules/UIKit/Slider.swift", modules_UIKit_Slider_swift, sizeof modules_UIKit_Slider_swift},
    {"modules/UIKit/SmallControls.swift", modules_UIKit_SmallControls_swift, sizeof modules_UIKit_SmallControls_swift},
    {"modules/UIKit/Solver.swift", modules_UIKit_Solver_swift, sizeof modules_UIKit_Solver_swift},
    {"modules/UIKit/Split.swift", modules_UIKit_Split_swift, sizeof modules_UIKit_Split_swift},
    {"modules/UIKit/Stack.swift", modules_UIKit_Stack_swift, sizeof modules_UIKit_Stack_swift},
    {"modules/UIKit/Status.swift", modules_UIKit_Status_swift, sizeof modules_UIKit_Status_swift},
    {"modules/UIKit/SymbolEffects.swift", modules_UIKit_SymbolEffects_swift, sizeof modules_UIKit_SymbolEffects_swift},
    {"modules/UIKit/SymbolLaw.swift", modules_UIKit_SymbolLaw_swift, sizeof modules_UIKit_SymbolLaw_swift},
    {"modules/UIKit/SymbolMoves.swift", modules_UIKit_SymbolMoves_swift, sizeof modules_UIKit_SymbolMoves_swift},
    {"modules/UIKit/SymbolNames.swift", modules_UIKit_SymbolNames_swift, sizeof modules_UIKit_SymbolNames_swift},
    {"modules/UIKit/SymbolPaint.swift", modules_UIKit_SymbolPaint_swift, sizeof modules_UIKit_SymbolPaint_swift},
    {"modules/UIKit/SymbolParts.swift", modules_UIKit_SymbolParts_swift, sizeof modules_UIKit_SymbolParts_swift},
    {"modules/UIKit/SymbolTemplate.swift", modules_UIKit_SymbolTemplate_swift, sizeof modules_UIKit_SymbolTemplate_swift},
    {"modules/UIKit/SymbolWords.swift", modules_UIKit_SymbolWords_swift, sizeof modules_UIKit_SymbolWords_swift},
    {"modules/UIKit/SymbolWriting.swift", modules_UIKit_SymbolWriting_swift, sizeof modules_UIKit_SymbolWriting_swift},
    {"modules/UIKit/Symbols.swift", modules_UIKit_Symbols_swift, sizeof modules_UIKit_Symbols_swift},
    {"modules/UIKit/SystemAsks.swift", modules_UIKit_SystemAsks_swift, sizeof modules_UIKit_SystemAsks_swift},
    {"modules/UIKit/SystemMore.swift", modules_UIKit_SystemMore_swift, sizeof modules_UIKit_SystemMore_swift},
    {"modules/UIKit/Table.swift", modules_UIKit_Table_swift, sizeof modules_UIKit_Table_swift},
    {"modules/UIKit/TableChanges.swift", modules_UIKit_TableChanges_swift, sizeof modules_UIKit_TableChanges_swift},
    {"modules/UIKit/TableFar.swift", modules_UIKit_TableFar_swift, sizeof modules_UIKit_TableFar_swift},
    {"modules/UIKit/TableTold.swift", modules_UIKit_TableTold_swift, sizeof modules_UIKit_TableTold_swift},
    {"modules/UIKit/Tables.swift", modules_UIKit_Tables_swift, sizeof modules_UIKit_Tables_swift},
    {"modules/UIKit/Tabs.swift", modules_UIKit_Tabs_swift, sizeof modules_UIKit_Tabs_swift},
    {"modules/UIKit/Text.swift", modules_UIKit_Text_swift, sizeof modules_UIKit_Text_swift},
    {"modules/UIKit/TextChecker.swift", modules_UIKit_TextChecker_swift, sizeof modules_UIKit_TextChecker_swift},
    {"modules/UIKit/TextDrag.swift", modules_UIKit_TextDrag_swift, sizeof modules_UIKit_TextDrag_swift},
    {"modules/UIKit/TextDrop.swift", modules_UIKit_TextDrop_swift, sizeof modules_UIKit_TextDrop_swift},
    {"modules/UIKit/TextInput.swift", modules_UIKit_TextInput_swift, sizeof modules_UIKit_TextInput_swift},
    {"modules/UIKit/TextNames.swift", modules_UIKit_TextNames_swift, sizeof modules_UIKit_TextNames_swift},
    {"modules/UIKit/TextScope.swift", modules_UIKit_TextScope_swift, sizeof modules_UIKit_TextScope_swift},
    {"modules/UIKit/Things.swift", modules_UIKit_Things_swift, sizeof modules_UIKit_Things_swift},
    {"modules/UIKit/Ties.swift", modules_UIKit_Ties_swift, sizeof modules_UIKit_Ties_swift},
    {"modules/UIKit/Traits.swift", modules_UIKit_Traits_swift, sizeof modules_UIKit_Traits_swift},
    {"modules/UIKit/Transitions.swift", modules_UIKit_Transitions_swift, sizeof modules_UIKit_Transitions_swift},
    {"modules/UIKit/Turning.swift", modules_UIKit_Turning_swift, sizeof modules_UIKit_Turning_swift},
    {"modules/UIKit/Unavailable.swift", modules_UIKit_Unavailable_swift, sizeof modules_UIKit_Unavailable_swift},
    {"modules/UIKit/Updates.swift", modules_UIKit_Updates_swift, sizeof modules_UIKit_Updates_swift},
    {"modules/UIKit/Values.swift", modules_UIKit_Values_swift, sizeof modules_UIKit_Values_swift},
    {"modules/UIKit/Vectors.swift", modules_UIKit_Vectors_swift, sizeof modules_UIKit_Vectors_swift},
    {"modules/UIKit/View.swift", modules_UIKit_View_swift, sizeof modules_UIKit_View_swift},
    {"modules/UIKit/ViewMore.swift", modules_UIKit_ViewMore_swift, sizeof modules_UIKit_ViewMore_swift},
    {"modules/UIKit/Wheels.swift", modules_UIKit_Wheels_swift, sizeof modules_UIKit_Wheels_swift},
    {"modules/UIKit/Zooming.swift", modules_UIKit_Zooming_swift, sizeof modules_UIKit_Zooming_swift},
    {"modules/UniformTypeIdentifiers/UTType.swift", modules_UniformTypeIdentifiers_UTType_swift, sizeof modules_UniformTypeIdentifiers_UTType_swift},
    {"modules/UserNotifications/UserNotifications.swift", modules_UserNotifications_UserNotifications_swift, sizeof modules_UserNotifications_UserNotifications_swift},
    {"modules/VideoToolbox/VideoToolbox.swift", modules_VideoToolbox_VideoToolbox_swift, sizeof modules_VideoToolbox_VideoToolbox_swift},
    {"modules/Vision/Requests.swift", modules_Vision_Requests_swift, sizeof modules_Vision_Requests_swift},
    {"modules/Vision/Vision.swift", modules_Vision_Vision_swift, sizeof modules_Vision_Vision_swift},
    {"modules/VisionKit/VisionKit.swift", modules_VisionKit_VisionKit_swift, sizeof modules_VisionKit_VisionKit_swift},
    {"modules/WatchConnectivity/WatchConnectivity.swift", modules_WatchConnectivity_WatchConnectivity_swift, sizeof modules_WatchConnectivity_WatchConnectivity_swift},
    {"modules/WeatherKit/WeatherKit.swift", modules_WeatherKit_WeatherKit_swift, sizeof modules_WeatherKit_WeatherKit_swift},
    {"modules/WebKit/Challenges.swift", modules_WebKit_Challenges_swift, sizeof modules_WebKit_Challenges_swift},
    {"modules/WebKit/Choices.swift", modules_WebKit_Choices_swift, sizeof modules_WebKit_Choices_swift},
    {"modules/WebKit/Downloads.swift", modules_WebKit_Downloads_swift, sizeof modules_WebKit_Downloads_swift},
    {"modules/WebKit/Heard.swift", modules_WebKit_Heard_swift, sizeof modules_WebKit_Heard_swift},
    {"modules/WebKit/Pages.swift", modules_WebKit_Pages_swift, sizeof modules_WebKit_Pages_swift},
    {"modules/WebKit/Paper.swift", modules_WebKit_Paper_swift, sizeof modules_WebKit_Paper_swift},
    {"modules/WebKit/Rules.swift", modules_WebKit_Rules_swift, sizeof modules_WebKit_Rules_swift},
    {"modules/WebKit/Showing.swift", modules_WebKit_Showing_swift, sizeof modules_WebKit_Showing_swift},
    {"modules/WebKit/Stores.swift", modules_WebKit_Stores_swift, sizeof modules_WebKit_Stores_swift},
    {"modules/WebKit/Swiping.swift", modules_WebKit_Swiping_swift, sizeof modules_WebKit_Swiping_swift},
    {"modules/WebKit/WebKit.swift", modules_WebKit_WebKit_swift, sizeof modules_WebKit_WebKit_swift},
    {"modules/WebKit/WebView.swift", modules_WebKit_WebView_swift, sizeof modules_WebKit_WebView_swift},
    {"modules/WebKit/Wire.swift", modules_WebKit_Wire_swift, sizeof modules_WebKit_Wire_swift},
    {"modules/WebRTC/WebRTC.swift", modules_WebRTC_WebRTC_swift, sizeof modules_WebRTC_WebRTC_swift},
    {"modules/WidgetKit/Views.swift", modules_WidgetKit_Views_swift, sizeof modules_WidgetKit_Views_swift},
    {"modules/WidgetKit/Widgets.swift", modules_WidgetKit_Widgets_swift, sizeof modules_WidgetKit_Widgets_swift},
    {"modules/XCTest/Assertions.swift", modules_XCTest_Assertions_swift, sizeof modules_XCTest_Assertions_swift},
    {"modules/XCTest/Issues.swift", modules_XCTest_Issues_swift, sizeof modules_XCTest_Issues_swift},
    {"modules/XCTest/Measuring.swift", modules_XCTest_Measuring_swift, sizeof modules_XCTest_Measuring_swift},
    {"modules/XCTest/Suites.swift", modules_XCTest_Suites_swift, sizeof modules_XCTest_Suites_swift},
    {"modules/XCTest/Waiting.swift", modules_XCTest_Waiting_swift, sizeof modules_XCTest_Waiting_swift},
    {"modules/XCTest/XCTest.swift", modules_XCTest_XCTest_swift, sizeof modules_XCTest_XCTest_swift},
    {"modules/XCUIAutomation/Application.swift", modules_XCUIAutomation_Application_swift, sizeof modules_XCUIAutomation_Application_swift},
    {"modules/XCUIAutomation/Audits.swift", modules_XCUIAutomation_Audits_swift, sizeof modules_XCUIAutomation_Audits_swift},
    {"modules/XCUIAutomation/Elements.swift", modules_XCUIAutomation_Elements_swift, sizeof modules_XCUIAutomation_Elements_swift},
    {"modules/XCUIAutomation/Interruptions.swift", modules_XCUIAutomation_Interruptions_swift, sizeof modules_XCUIAutomation_Interruptions_swift},
    {"modules/XCUIAutomation/Location.swift", modules_XCUIAutomation_Location_swift, sizeof modules_XCUIAutomation_Location_swift},
    {"modules/_CoreData_SwiftUI/Fetching.swift", modules__CoreData_SwiftUI_Fetching_swift, sizeof modules__CoreData_SwiftUI_Fetching_swift},
    {"modules/_PassKit_SwiftUI/Buttons.swift", modules__PassKit_SwiftUI_Buttons_swift, sizeof modules__PassKit_SwiftUI_Buttons_swift},
    {"modules/_SceneKit_SwiftUI/SceneView.swift", modules__SceneKit_SwiftUI_SceneView_swift, sizeof modules__SceneKit_SwiftUI_SceneView_swift},
    {"modules/_SpriteKit_SwiftUI/SpriteView.swift", modules__SpriteKit_SwiftUI_SpriteView_swift, sizeof modules__SpriteKit_SwiftUI_SpriteView_swift},
    {"modules/_SwiftData_SwiftUI/Query.swift", modules__SwiftData_SwiftUI_Query_swift, sizeof modules__SwiftData_SwiftUI_Query_swift},
    {"modules/_Translation_SwiftUI/Asking.swift", modules__Translation_SwiftUI_Asking_swift, sizeof modules__Translation_SwiftUI_Asking_swift},
};

size_t ios_library_count(void) { return sizeof files / sizeof *files; }

const uint8_t *ios_library_name(size_t which, size_t *length) {
  if (which >= ios_library_count()) return NULL;
  *length = strlen(files[which].name);
  return (const uint8_t *)files[which].name;
}

const uint8_t *ios_library_text(size_t which, size_t *length) {
  if (which >= ios_library_count()) return NULL;
  *length = files[which].length;
  return files[which].text;
}
