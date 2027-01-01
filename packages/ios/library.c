// Written by tools/embed.py: the modules in Swift and the library of C that an app finds.
#include "c.h"
#include <string.h>

static const uint8_t f0[] = {
#embed "../../ios/lib/Builtin/Builtin.swift"
};
static const uint8_t f1[] = {
#embed "../../ios/lib/C/Darwin.names"
};
static const uint8_t f2[] = {
#embed "../../ios/lib/C/include/Availability.h"
};
static const uint8_t f3[] = {
#embed "../../ios/lib/C/include/AvailabilityInternal.h"
};
static const uint8_t f4[] = {
#embed "../../ios/lib/C/include/AvailabilityMacros.h"
};
static const uint8_t f5[] = {
#embed "../../ios/lib/C/include/AvailabilityVersions.h"
};
static const uint8_t f6[] = {
#embed "../../ios/lib/C/include/ConditionalMacros.h"
};
static const uint8_t f7[] = {
#embed "../../ios/lib/C/include/MacTypes.h"
};
static const uint8_t f8[] = {
#embed "../../ios/lib/C/include/TargetConditionals.h"
};
static const uint8_t f9[] = {
#embed "../../ios/lib/C/include/_types.h"
};
static const uint8_t f10[] = {
#embed "../../ios/lib/C/include/alloca.h"
};
static const uint8_t f11[] = {
#embed "../../ios/lib/C/include/assert.h"
};
static const uint8_t f12[] = {
#embed "../../ios/lib/C/include/copyfile.h"
};
static const uint8_t f13[] = {
#embed "../../ios/lib/C/include/crt_externs.h"
};
static const uint8_t f14[] = {
#embed "../../ios/lib/C/include/ctype.h"
};
static const uint8_t f15[] = {
#embed "../../ios/lib/C/include/dirent.h"
};
static const uint8_t f16[] = {
#embed "../../ios/lib/C/include/dlfcn.h"
};
static const uint8_t f17[] = {
#embed "../../ios/lib/C/include/err.h"
};
static const uint8_t f18[] = {
#embed "../../ios/lib/C/include/errno.h"
};
static const uint8_t f19[] = {
#embed "../../ios/lib/C/include/execinfo.h"
};
static const uint8_t f20[] = {
#embed "../../ios/lib/C/include/fcntl.h"
};
static const uint8_t f21[] = {
#embed "../../ios/lib/C/include/fenv.h"
};
static const uint8_t f22[] = {
#embed "../../ios/lib/C/include/float.h"
};
static const uint8_t f23[] = {
#embed "../../ios/lib/C/include/fnmatch.h"
};
static const uint8_t f24[] = {
#embed "../../ios/lib/C/include/fts.h"
};
static const uint8_t f25[] = {
#embed "../../ios/lib/C/include/gethostuuid.h"
};
static const uint8_t f26[] = {
#embed "../../ios/lib/C/include/getopt.h"
};
static const uint8_t f27[] = {
#embed "../../ios/lib/C/include/glob.h"
};
static const uint8_t f28[] = {
#embed "../../ios/lib/C/include/grp.h"
};
static const uint8_t f29[] = {
#embed "../../ios/lib/C/include/ifaddrs.h"
};
static const uint8_t f30[] = {
#embed "../../ios/lib/C/include/inttypes.h"
};
static const uint8_t f31[] = {
#embed "../../ios/lib/C/include/iso646.h"
};
static const uint8_t f32[] = {
#embed "../../ios/lib/C/include/libgen.h"
};
static const uint8_t f33[] = {
#embed "../../ios/lib/C/include/limits.h"
};
static const uint8_t f34[] = {
#embed "../../ios/lib/C/include/locale.h"
};
static const uint8_t f35[] = {
#embed "../../ios/lib/C/include/math.h"
};
static const uint8_t f36[] = {
#embed "../../ios/lib/C/include/memory.h"
};
static const uint8_t f37[] = {
#embed "../../ios/lib/C/include/netdb.h"
};
static const uint8_t f38[] = {
#embed "../../ios/lib/C/include/nl_types.h"
};
static const uint8_t f39[] = {
#embed "../../ios/lib/C/include/paths.h"
};
static const uint8_t f40[] = {
#embed "../../ios/lib/C/include/poll.h"
};
static const uint8_t f41[] = {
#embed "../../ios/lib/C/include/pthread.h"
};
static const uint8_t f42[] = {
#embed "../../ios/lib/C/include/pwd.h"
};
static const uint8_t f43[] = {
#embed "../../ios/lib/C/include/regex.h"
};
static const uint8_t f44[] = {
#embed "../../ios/lib/C/include/removefile.h"
};
static const uint8_t f45[] = {
#embed "../../ios/lib/C/include/sched.h"
};
static const uint8_t f46[] = {
#embed "../../ios/lib/C/include/search.h"
};
static const uint8_t f47[] = {
#embed "../../ios/lib/C/include/semaphore.h"
};
static const uint8_t f48[] = {
#embed "../../ios/lib/C/include/setjmp.h"
};
static const uint8_t f49[] = {
#embed "../../ios/lib/C/include/signal.h"
};
static const uint8_t f50[] = {
#embed "../../ios/lib/C/include/spawn.h"
};
static const uint8_t f51[] = {
#embed "../../ios/lib/C/include/standards.h"
};
static const uint8_t f52[] = {
#embed "../../ios/lib/C/include/stdalign.h"
};
static const uint8_t f53[] = {
#embed "../../ios/lib/C/include/stdarg.h"
};
static const uint8_t f54[] = {
#embed "../../ios/lib/C/include/stdatomic.h"
};
static const uint8_t f55[] = {
#embed "../../ios/lib/C/include/stdbool.h"
};
static const uint8_t f56[] = {
#embed "../../ios/lib/C/include/stddef.h"
};
static const uint8_t f57[] = {
#embed "../../ios/lib/C/include/stdint.h"
};
static const uint8_t f58[] = {
#embed "../../ios/lib/C/include/stdio.h"
};
static const uint8_t f59[] = {
#embed "../../ios/lib/C/include/stdlib.h"
};
static const uint8_t f60[] = {
#embed "../../ios/lib/C/include/stdnoreturn.h"
};
static const uint8_t f61[] = {
#embed "../../ios/lib/C/include/string.h"
};
static const uint8_t f62[] = {
#embed "../../ios/lib/C/include/strings.h"
};
static const uint8_t f63[] = {
#embed "../../ios/lib/C/include/sysexits.h"
};
static const uint8_t f64[] = {
#embed "../../ios/lib/C/include/syslog.h"
};
static const uint8_t f65[] = {
#embed "../../ios/lib/C/include/termios.h"
};
static const uint8_t f66[] = {
#embed "../../ios/lib/C/include/time.h"
};
static const uint8_t f67[] = {
#embed "../../ios/lib/C/include/ulimit.h"
};
static const uint8_t f68[] = {
#embed "../../ios/lib/C/include/unistd.h"
};
static const uint8_t f69[] = {
#embed "../../ios/lib/C/include/util.h"
};
static const uint8_t f70[] = {
#embed "../../ios/lib/C/include/utime.h"
};
static const uint8_t f71[] = {
#embed "../../ios/lib/C/include/wchar.h"
};
static const uint8_t f72[] = {
#embed "../../ios/lib/C/include/wctype.h"
};
static const uint8_t f73[] = {
#embed "../../ios/lib/C/include/xlocale.h"
};
static const uint8_t f74[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonCrypto.h"
};
static const uint8_t f75[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonCryptoError.h"
};
static const uint8_t f76[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonCryptor.h"
};
static const uint8_t f77[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonDigest.h"
};
static const uint8_t f78[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonHMAC.h"
};
static const uint8_t f79[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonKeyDerivation.h"
};
static const uint8_t f80[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonRandom.h"
};
static const uint8_t f81[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonSymmetricKeywrap.h"
};
static const uint8_t f82[] = {
#embed "../../ios/lib/C/include/arpa/inet.h"
};
static const uint8_t f83[] = {
#embed "../../ios/lib/C/include/libkern/OSAtomic.h"
};
static const uint8_t f84[] = {
#embed "../../ios/lib/C/include/libkern/OSAtomicDeprecated.h"
};
static const uint8_t f85[] = {
#embed "../../ios/lib/C/include/libkern/OSAtomicQueue.h"
};
static const uint8_t f86[] = {
#embed "../../ios/lib/C/include/libkern/OSByteOrder.h"
};
static const uint8_t f87[] = {
#embed "../../ios/lib/C/include/libkern/OSCacheControl.h"
};
static const uint8_t f88[] = {
#embed "../../ios/lib/C/include/libkern/OSReturn.h"
};
static const uint8_t f89[] = {
#embed "../../ios/lib/C/include/libkern/OSSpinLockDeprecated.h"
};
static const uint8_t f90[] = {
#embed "../../ios/lib/C/include/libkern/OSTypes.h"
};
static const uint8_t f91[] = {
#embed "../../ios/lib/C/include/libkern/_OSByteOrder.h"
};
static const uint8_t f92[] = {
#embed "../../ios/lib/C/include/mach/boolean.h"
};
static const uint8_t f93[] = {
#embed "../../ios/lib/C/include/mach/clock.h"
};
static const uint8_t f94[] = {
#embed "../../ios/lib/C/include/mach/clock_types.h"
};
static const uint8_t f95[] = {
#embed "../../ios/lib/C/include/mach/error.h"
};
static const uint8_t f96[] = {
#embed "../../ios/lib/C/include/mach/exception_types.h"
};
static const uint8_t f97[] = {
#embed "../../ios/lib/C/include/mach/host_info.h"
};
static const uint8_t f98[] = {
#embed "../../ios/lib/C/include/mach/kern_return.h"
};
static const uint8_t f99[] = {
#embed "../../ios/lib/C/include/mach/mach.h"
};
static const uint8_t f100[] = {
#embed "../../ios/lib/C/include/mach/mach_error.h"
};
static const uint8_t f101[] = {
#embed "../../ios/lib/C/include/mach/mach_host.h"
};
static const uint8_t f102[] = {
#embed "../../ios/lib/C/include/mach/mach_init.h"
};
static const uint8_t f103[] = {
#embed "../../ios/lib/C/include/mach/mach_interface.h"
};
static const uint8_t f104[] = {
#embed "../../ios/lib/C/include/mach/mach_port.h"
};
static const uint8_t f105[] = {
#embed "../../ios/lib/C/include/mach/mach_time.h"
};
static const uint8_t f106[] = {
#embed "../../ios/lib/C/include/mach/mach_traps.h"
};
static const uint8_t f107[] = {
#embed "../../ios/lib/C/include/mach/mach_types.h"
};
static const uint8_t f108[] = {
#embed "../../ios/lib/C/include/mach/mach_vm.h"
};
static const uint8_t f109[] = {
#embed "../../ios/lib/C/include/mach/machine.h"
};
static const uint8_t f110[] = {
#embed "../../ios/lib/C/include/mach/message.h"
};
static const uint8_t f111[] = {
#embed "../../ios/lib/C/include/mach/policy.h"
};
static const uint8_t f112[] = {
#embed "../../ios/lib/C/include/mach/port.h"
};
static const uint8_t f113[] = {
#embed "../../ios/lib/C/include/mach/semaphore.h"
};
static const uint8_t f114[] = {
#embed "../../ios/lib/C/include/mach/std_types.h"
};
static const uint8_t f115[] = {
#embed "../../ios/lib/C/include/mach/sync_policy.h"
};
static const uint8_t f116[] = {
#embed "../../ios/lib/C/include/mach/task.h"
};
static const uint8_t f117[] = {
#embed "../../ios/lib/C/include/mach/task_info.h"
};
static const uint8_t f118[] = {
#embed "../../ios/lib/C/include/mach/task_policy.h"
};
static const uint8_t f119[] = {
#embed "../../ios/lib/C/include/mach/task_special_ports.h"
};
static const uint8_t f120[] = {
#embed "../../ios/lib/C/include/mach/thread_act.h"
};
static const uint8_t f121[] = {
#embed "../../ios/lib/C/include/mach/thread_info.h"
};
static const uint8_t f122[] = {
#embed "../../ios/lib/C/include/mach/thread_policy.h"
};
static const uint8_t f123[] = {
#embed "../../ios/lib/C/include/mach/thread_status.h"
};
static const uint8_t f124[] = {
#embed "../../ios/lib/C/include/mach/thread_switch.h"
};
static const uint8_t f125[] = {
#embed "../../ios/lib/C/include/mach/time_value.h"
};
static const uint8_t f126[] = {
#embed "../../ios/lib/C/include/mach/vm_behavior.h"
};
static const uint8_t f127[] = {
#embed "../../ios/lib/C/include/mach/vm_inherit.h"
};
static const uint8_t f128[] = {
#embed "../../ios/lib/C/include/mach/vm_map.h"
};
static const uint8_t f129[] = {
#embed "../../ios/lib/C/include/mach/vm_page_size.h"
};
static const uint8_t f130[] = {
#embed "../../ios/lib/C/include/mach/vm_param.h"
};
static const uint8_t f131[] = {
#embed "../../ios/lib/C/include/mach/vm_prot.h"
};
static const uint8_t f132[] = {
#embed "../../ios/lib/C/include/mach/vm_purgable.h"
};
static const uint8_t f133[] = {
#embed "../../ios/lib/C/include/mach/vm_region.h"
};
static const uint8_t f134[] = {
#embed "../../ios/lib/C/include/mach/vm_statistics.h"
};
static const uint8_t f135[] = {
#embed "../../ios/lib/C/include/mach/vm_sync.h"
};
static const uint8_t f136[] = {
#embed "../../ios/lib/C/include/mach/vm_types.h"
};
static const uint8_t f137[] = {
#embed "../../ios/lib/C/include/mach-o/dyld.h"
};
static const uint8_t f138[] = {
#embed "../../ios/lib/C/include/mach-o/fat.h"
};
static const uint8_t f139[] = {
#embed "../../ios/lib/C/include/mach-o/getsect.h"
};
static const uint8_t f140[] = {
#embed "../../ios/lib/C/include/mach-o/ldsyms.h"
};
static const uint8_t f141[] = {
#embed "../../ios/lib/C/include/mach-o/loader.h"
};
static const uint8_t f142[] = {
#embed "../../ios/lib/C/include/mach-o/nlist.h"
};
static const uint8_t f143[] = {
#embed "../../ios/lib/C/include/machine/endian.h"
};
static const uint8_t f144[] = {
#embed "../../ios/lib/C/include/malloc/malloc.h"
};
static const uint8_t f145[] = {
#embed "../../ios/lib/C/include/net/ethernet.h"
};
static const uint8_t f146[] = {
#embed "../../ios/lib/C/include/net/if.h"
};
static const uint8_t f147[] = {
#embed "../../ios/lib/C/include/net/if_dl.h"
};
static const uint8_t f148[] = {
#embed "../../ios/lib/C/include/net/if_types.h"
};
static const uint8_t f149[] = {
#embed "../../ios/lib/C/include/netinet/icmp6.h"
};
static const uint8_t f150[] = {
#embed "../../ios/lib/C/include/netinet/in.h"
};
static const uint8_t f151[] = {
#embed "../../ios/lib/C/include/netinet/in_systm.h"
};
static const uint8_t f152[] = {
#embed "../../ios/lib/C/include/netinet/ip.h"
};
static const uint8_t f153[] = {
#embed "../../ios/lib/C/include/netinet/ip6.h"
};
static const uint8_t f154[] = {
#embed "../../ios/lib/C/include/netinet/ip_icmp.h"
};
static const uint8_t f155[] = {
#embed "../../ios/lib/C/include/netinet/tcp.h"
};
static const uint8_t f156[] = {
#embed "../../ios/lib/C/include/netinet/udp.h"
};
static const uint8_t f157[] = {
#embed "../../ios/lib/C/include/os/availability.h"
};
static const uint8_t f158[] = {
#embed "../../ios/lib/C/include/os/base.h"
};
static const uint8_t f159[] = {
#embed "../../ios/lib/C/include/os/clock.h"
};
static const uint8_t f160[] = {
#embed "../../ios/lib/C/include/os/lock.h"
};
static const uint8_t f161[] = {
#embed "../../ios/lib/C/include/os/os_sync_wait_on_address.h"
};
static const uint8_t f162[] = {
#embed "../../ios/lib/C/include/os/overflow.h"
};
static const uint8_t f163[] = {
#embed "../../ios/lib/C/include/os/proc.h"
};
static const uint8_t f164[] = {
#embed "../../ios/lib/C/include/pthread/introspection.h"
};
static const uint8_t f165[] = {
#embed "../../ios/lib/C/include/pthread/pthread.h"
};
static const uint8_t f166[] = {
#embed "../../ios/lib/C/include/pthread/qos.h"
};
static const uint8_t f167[] = {
#embed "../../ios/lib/C/include/pthread/sched.h"
};
static const uint8_t f168[] = {
#embed "../../ios/lib/C/include/pthread/stack_np.h"
};
static const uint8_t f169[] = {
#embed "../../ios/lib/C/include/sys/_threads.h"
};
static const uint8_t f170[] = {
#embed "../../ios/lib/C/include/sys/appleapiopts.h"
};
static const uint8_t f171[] = {
#embed "../../ios/lib/C/include/sys/cdefs.h"
};
static const uint8_t f172[] = {
#embed "../../ios/lib/C/include/sys/clonefile.h"
};
static const uint8_t f173[] = {
#embed "../../ios/lib/C/include/sys/dirent.h"
};
static const uint8_t f174[] = {
#embed "../../ios/lib/C/include/sys/endian.h"
};
static const uint8_t f175[] = {
#embed "../../ios/lib/C/include/sys/errno.h"
};
static const uint8_t f176[] = {
#embed "../../ios/lib/C/include/sys/event.h"
};
static const uint8_t f177[] = {
#embed "../../ios/lib/C/include/sys/fcntl.h"
};
static const uint8_t f178[] = {
#embed "../../ios/lib/C/include/sys/file.h"
};
static const uint8_t f179[] = {
#embed "../../ios/lib/C/include/sys/filio.h"
};
static const uint8_t f180[] = {
#embed "../../ios/lib/C/include/sys/ioccom.h"
};
static const uint8_t f181[] = {
#embed "../../ios/lib/C/include/sys/ioctl.h"
};
static const uint8_t f182[] = {
#embed "../../ios/lib/C/include/sys/ipc.h"
};
static const uint8_t f183[] = {
#embed "../../ios/lib/C/include/sys/mman.h"
};
static const uint8_t f184[] = {
#embed "../../ios/lib/C/include/sys/mount.h"
};
static const uint8_t f185[] = {
#embed "../../ios/lib/C/include/sys/param.h"
};
static const uint8_t f186[] = {
#embed "../../ios/lib/C/include/sys/poll.h"
};
static const uint8_t f187[] = {
#embed "../../ios/lib/C/include/sys/proc.h"
};
static const uint8_t f188[] = {
#embed "../../ios/lib/C/include/sys/qos.h"
};
static const uint8_t f189[] = {
#embed "../../ios/lib/C/include/sys/queue.h"
};
static const uint8_t f190[] = {
#embed "../../ios/lib/C/include/sys/resource.h"
};
static const uint8_t f191[] = {
#embed "../../ios/lib/C/include/sys/select.h"
};
static const uint8_t f192[] = {
#embed "../../ios/lib/C/include/sys/sem.h"
};
static const uint8_t f193[] = {
#embed "../../ios/lib/C/include/sys/semaphore.h"
};
static const uint8_t f194[] = {
#embed "../../ios/lib/C/include/sys/shm.h"
};
static const uint8_t f195[] = {
#embed "../../ios/lib/C/include/sys/signal.h"
};
static const uint8_t f196[] = {
#embed "../../ios/lib/C/include/sys/socket.h"
};
static const uint8_t f197[] = {
#embed "../../ios/lib/C/include/sys/sockio.h"
};
static const uint8_t f198[] = {
#embed "../../ios/lib/C/include/sys/spawn.h"
};
static const uint8_t f199[] = {
#embed "../../ios/lib/C/include/sys/stat.h"
};
static const uint8_t f200[] = {
#embed "../../ios/lib/C/include/sys/statvfs.h"
};
static const uint8_t f201[] = {
#embed "../../ios/lib/C/include/sys/sysctl.h"
};
static const uint8_t f202[] = {
#embed "../../ios/lib/C/include/sys/syslimits.h"
};
static const uint8_t f203[] = {
#embed "../../ios/lib/C/include/sys/syslog.h"
};
static const uint8_t f204[] = {
#embed "../../ios/lib/C/include/sys/termios.h"
};
static const uint8_t f205[] = {
#embed "../../ios/lib/C/include/sys/time.h"
};
static const uint8_t f206[] = {
#embed "../../ios/lib/C/include/sys/timeb.h"
};
static const uint8_t f207[] = {
#embed "../../ios/lib/C/include/sys/times.h"
};
static const uint8_t f208[] = {
#embed "../../ios/lib/C/include/sys/ttycom.h"
};
static const uint8_t f209[] = {
#embed "../../ios/lib/C/include/sys/types.h"
};
static const uint8_t f210[] = {
#embed "../../ios/lib/C/include/sys/ucred.h"
};
static const uint8_t f211[] = {
#embed "../../ios/lib/C/include/sys/uio.h"
};
static const uint8_t f212[] = {
#embed "../../ios/lib/C/include/sys/un.h"
};
static const uint8_t f213[] = {
#embed "../../ios/lib/C/include/sys/unistd.h"
};
static const uint8_t f214[] = {
#embed "../../ios/lib/C/include/sys/utsname.h"
};
static const uint8_t f215[] = {
#embed "../../ios/lib/C/include/sys/vsock.h"
};
static const uint8_t f216[] = {
#embed "../../ios/lib/C/include/sys/wait.h"
};
static const uint8_t f217[] = {
#embed "../../ios/lib/C/include/sys/xattr.h"
};
static const uint8_t f218[] = {
#embed "../../ios/lib/C/include/uuid/uuid.h"
};
static const uint8_t f219[] = {
#embed "../../ios/lib/C/src/apple.c"
};
static const uint8_t f220[] = {
#embed "../../ios/lib/C/src/crypto.c"
};
static const uint8_t f221[] = {
#embed "../../ios/lib/C/src/ctype.c"
};
static const uint8_t f222[] = {
#embed "../../ios/lib/C/src/file.h"
};
static const uint8_t f223[] = {
#embed "../../ios/lib/C/src/format.c"
};
static const uint8_t f224[] = {
#embed "../../ios/lib/C/src/fts.c"
};
static const uint8_t f225[] = {
#embed "../../ios/lib/C/src/kernel.c"
};
static const uint8_t f226[] = {
#embed "../../ios/lib/C/src/kernel.h"
};
static const uint8_t f227[] = {
#embed "../../ios/lib/C/src/math.c"
};
static const uint8_t f228[] = {
#embed "../../ios/lib/C/src/memory.c"
};
static const uint8_t f229[] = {
#embed "../../ios/lib/C/src/native.h"
};
static const uint8_t f230[] = {
#embed "../../ios/lib/C/src/number.c"
};
static const uint8_t f231[] = {
#embed "../../ios/lib/C/src/ports.c"
};
static const uint8_t f232[] = {
#embed "../../ios/lib/C/src/signal.c"
};
static const uint8_t f233[] = {
#embed "../../ios/lib/C/src/small.c"
};
static const uint8_t f234[] = {
#embed "../../ios/lib/C/src/socket.c"
};
static const uint8_t f235[] = {
#embed "../../ios/lib/C/src/start.c"
};
static const uint8_t f236[] = {
#embed "../../ios/lib/C/src/stdio.c"
};
static const uint8_t f237[] = {
#embed "../../ios/lib/C/src/string.c"
};
static const uint8_t f238[] = {
#embed "../../ios/lib/C/src/system.c"
};
static const uint8_t f239[] = {
#embed "../../ios/lib/C/src/thread.c"
};
static const uint8_t f240[] = {
#embed "../../ios/lib/C/src/time.c"
};
static const uint8_t f241[] = {
#embed "../../ios/lib/C/src/waiting.h"
};
static const uint8_t f242[] = {
#embed "../../ios/lib/C/src/wchar.c"
};
static const uint8_t f243[] = {
#embed "../../ios/lib/C/src/wide.c"
};
static const uint8_t f244[] = {
#embed "../../ios/lib/C/src/sys/random.h"
};
static const uint8_t f245[] = {
#embed "../../ios/lib/C/src/sys/syscall.h"
};
static const uint8_t f246[] = {
#embed "../../ios/lib/Combine/Combine.swift"
};
static const uint8_t f247[] = {
#embed "../../ios/lib/CommonCrypto/CommonCrypto.swift"
};
static const uint8_t f248[] = {
#embed "../../ios/lib/CoreFoundation/CoreFoundation.swift"
};
static const uint8_t f249[] = {
#embed "../../ios/lib/Crypto/Crypto.swift"
};
static const uint8_t f250[] = {
#embed "../../ios/lib/CryptoKit/Ciphers.swift"
};
static const uint8_t f251[] = {
#embed "../../ios/lib/CryptoKit/Curves.swift"
};
static const uint8_t f252[] = {
#embed "../../ios/lib/CryptoKit/Enclave.swift"
};
static const uint8_t f253[] = {
#embed "../../ios/lib/CryptoKit/HPKE.swift"
};
static const uint8_t f254[] = {
#embed "../../ios/lib/CryptoKit/Hashes.swift"
};
static const uint8_t f255[] = {
#embed "../../ios/lib/Darwin/Apple.swift"
};
static const uint8_t f256[] = {
#embed "../../ios/lib/Darwin/Constants.swift"
};
static const uint8_t f257[] = {
#embed "../../ios/lib/Darwin/Darwin.swift"
};
static const uint8_t f258[] = {
#embed "../../ios/lib/Darwin/Errors.swift"
};
static const uint8_t f259[] = {
#embed "../../ios/lib/Darwin/Events.swift"
};
static const uint8_t f260[] = {
#embed "../../ios/lib/Darwin/Files.swift"
};
static const uint8_t f261[] = {
#embed "../../ios/lib/Darwin/Folders.swift"
};
static const uint8_t f262[] = {
#embed "../../ios/lib/Darwin/Memory.swift"
};
static const uint8_t f263[] = {
#embed "../../ios/lib/Darwin/Messages.swift"
};
static const uint8_t f264[] = {
#embed "../../ios/lib/Darwin/Numbers.swift"
};
static const uint8_t f265[] = {
#embed "../../ios/lib/Darwin/Options.swift"
};
static const uint8_t f266[] = {
#embed "../../ios/lib/Darwin/Sockets.swift"
};
static const uint8_t f267[] = {
#embed "../../ios/lib/Darwin/Texts.swift"
};
static const uint8_t f268[] = {
#embed "../../ios/lib/Darwin/Threads.swift"
};
static const uint8_t f269[] = {
#embed "../../ios/lib/Darwin/Time.swift"
};
static const uint8_t f270[] = {
#embed "../../ios/lib/Darwin/Types.swift"
};
static const uint8_t f271[] = {
#embed "../../ios/lib/Dispatch/Data.swift"
};
static const uint8_t f272[] = {
#embed "../../ios/lib/Dispatch/Queue.swift"
};
static const uint8_t f273[] = {
#embed "../../ios/lib/Dispatch/Time.swift"
};
static const uint8_t f274[] = {
#embed "../../ios/lib/Foundation/AccessControl.swift"
};
static const uint8_t f275[] = {
#embed "../../ios/lib/Foundation/AsyncText.swift"
};
static const uint8_t f276[] = {
#embed "../../ios/lib/Foundation/AttributedString.swift"
};
static const uint8_t f277[] = {
#embed "../../ios/lib/Foundation/Bridge.swift"
};
static const uint8_t f278[] = {
#embed "../../ios/lib/Foundation/Bundle.swift"
};
static const uint8_t f279[] = {
#embed "../../ios/lib/Foundation/Calendar.swift"
};
static const uint8_t f280[] = {
#embed "../../ios/lib/Foundation/CalendarSearch.swift"
};
static const uint8_t f281[] = {
#embed "../../ios/lib/Foundation/CharacterSet.swift"
};
static const uint8_t f282[] = {
#embed "../../ios/lib/Foundation/Coder.swift"
};
static const uint8_t f283[] = {
#embed "../../ios/lib/Foundation/CodingConfiguration.swift"
};
static const uint8_t f284[] = {
#embed "../../ios/lib/Foundation/Collections.swift"
};
static const uint8_t f285[] = {
#embed "../../ios/lib/Foundation/Connections.swift"
};
static const uint8_t f286[] = {
#embed "../../ios/lib/Foundation/CoreFoundation.swift"
};
static const uint8_t f287[] = {
#embed "../../ios/lib/Foundation/Credentials.swift"
};
static const uint8_t f288[] = {
#embed "../../ios/lib/Foundation/Data.swift"
};
static const uint8_t f289[] = {
#embed "../../ios/lib/Foundation/Date.swift"
};
static const uint8_t f290[] = {
#embed "../../ios/lib/Foundation/DateComponentsFormatter.swift"
};
static const uint8_t f291[] = {
#embed "../../ios/lib/Foundation/DateFormatter.swift"
};
static const uint8_t f292[] = {
#embed "../../ios/lib/Foundation/DatePattern.swift"
};
static const uint8_t f293[] = {
#embed "../../ios/lib/Foundation/DateStyle.swift"
};
static const uint8_t f294[] = {
#embed "../../ios/lib/Foundation/Decimal.swift"
};
static const uint8_t f295[] = {
#embed "../../ios/lib/Foundation/DispatchData.swift"
};
static const uint8_t f296[] = {
#embed "../../ios/lib/Foundation/ErrorCodes.swift"
};
static const uint8_t f297[] = {
#embed "../../ios/lib/Foundation/Errors.swift"
};
static const uint8_t f298[] = {
#embed "../../ios/lib/Foundation/Exceptions.swift"
};
static const uint8_t f299[] = {
#embed "../../ios/lib/Foundation/Export.swift"
};
static const uint8_t f300[] = {
#embed "../../ios/lib/Foundation/FileManager.swift"
};
static const uint8_t f301[] = {
#embed "../../ios/lib/Foundation/Files.swift"
};
static const uint8_t f302[] = {
#embed "../../ios/lib/Foundation/FormatStyle.swift"
};
static const uint8_t f303[] = {
#embed "../../ios/lib/Foundation/Geometry.swift"
};
static const uint8_t f304[] = {
#embed "../../ios/lib/Foundation/HTTP2.swift"
};
static const uint8_t f305[] = {
#embed "../../ios/lib/Foundation/JSON5.swift"
};
static const uint8_t f306[] = {
#embed "../../ios/lib/Foundation/JSONCoders.swift"
};
static const uint8_t f307[] = {
#embed "../../ios/lib/Foundation/JSONText.swift"
};
static const uint8_t f308[] = {
#embed "../../ios/lib/Foundation/Kinds.swift"
};
static const uint8_t f309[] = {
#embed "../../ios/lib/Foundation/Loading.swift"
};
static const uint8_t f310[] = {
#embed "../../ios/lib/Foundation/Locale.swift"
};
static const uint8_t f311[] = {
#embed "../../ios/lib/Foundation/LocaleNames.swift"
};
static const uint8_t f312[] = {
#embed "../../ios/lib/Foundation/LocaleTables.swift"
};
static const uint8_t f313[] = {
#embed "../../ios/lib/Foundation/Markdown.swift"
};
static const uint8_t f314[] = {
#embed "../../ios/lib/Foundation/Measurement.swift"
};
static const uint8_t f315[] = {
#embed "../../ios/lib/Foundation/Mirrors.swift"
};
static const uint8_t f316[] = {
#embed "../../ios/lib/Foundation/NSAttributedString.swift"
};
static const uint8_t f317[] = {
#embed "../../ios/lib/Foundation/NSString.swift"
};
static const uint8_t f318[] = {
#embed "../../ios/lib/Foundation/Notifications.swift"
};
static const uint8_t f319[] = {
#embed "../../ios/lib/Foundation/NumberFormatter.swift"
};
static const uint8_t f320[] = {
#embed "../../ios/lib/Foundation/NumberText.swift"
};
static const uint8_t f321[] = {
#embed "../../ios/lib/Foundation/Objects.swift"
};
static const uint8_t f322[] = {
#embed "../../ios/lib/Foundation/Operation.swift"
};
static const uint8_t f323[] = {
#embed "../../ios/lib/Foundation/Paths.swift"
};
static const uint8_t f324[] = {
#embed "../../ios/lib/Foundation/Predicates.swift"
};
static const uint8_t f325[] = {
#embed "../../ios/lib/Foundation/Process.swift"
};
static const uint8_t f326[] = {
#embed "../../ios/lib/Foundation/Progress.swift"
};
static const uint8_t f327[] = {
#embed "../../ios/lib/Foundation/PropertyList.swift"
};
static const uint8_t f328[] = {
#embed "../../ios/lib/Foundation/PropertyListCoders.swift"
};
static const uint8_t f329[] = {
#embed "../../ios/lib/Foundation/Ranges.swift"
};
static const uint8_t f330[] = {
#embed "../../ios/lib/Foundation/RegularExpression.swift"
};
static const uint8_t f331[] = {
#embed "../../ios/lib/Foundation/Requests.swift"
};
static const uint8_t f332[] = {
#embed "../../ios/lib/Foundation/RunLoop.swift"
};
static const uint8_t f333[] = {
#embed "../../ios/lib/Foundation/Runtime.swift"
};
static const uint8_t f334[] = {
#embed "../../ios/lib/Foundation/Scanner.swift"
};
static const uint8_t f335[] = {
#embed "../../ios/lib/Foundation/SecKeys.swift"
};
static const uint8_t f336[] = {
#embed "../../ios/lib/Foundation/SecTexts.swift"
};
static const uint8_t f337[] = {
#embed "../../ios/lib/Foundation/Sharing.swift"
};
static const uint8_t f338[] = {
#embed "../../ios/lib/Foundation/Sockets.swift"
};
static const uint8_t f339[] = {
#embed "../../ios/lib/Foundation/Streams.swift"
};
static const uint8_t f340[] = {
#embed "../../ios/lib/Foundation/StringEncoding.swift"
};
static const uint8_t f341[] = {
#embed "../../ios/lib/Foundation/StringFormat.swift"
};
static const uint8_t f342[] = {
#embed "../../ios/lib/Foundation/StringMore.swift"
};
static const uint8_t f343[] = {
#embed "../../ios/lib/Foundation/StringSearch.swift"
};
static const uint8_t f344[] = {
#embed "../../ios/lib/Foundation/Thread.swift"
};
static const uint8_t f345[] = {
#embed "../../ios/lib/Foundation/TimeZone.swift"
};
static const uint8_t f346[] = {
#embed "../../ios/lib/Foundation/Trust.swift"
};
static const uint8_t f347[] = {
#embed "../../ios/lib/Foundation/URL.swift"
};
static const uint8_t f348[] = {
#embed "../../ios/lib/Foundation/URLCache.swift"
};
static const uint8_t f349[] = {
#embed "../../ios/lib/Foundation/URLParts.swift"
};
static const uint8_t f350[] = {
#embed "../../ios/lib/Foundation/URLProtocol.swift"
};
static const uint8_t f351[] = {
#embed "../../ios/lib/Foundation/URLResource.swift"
};
static const uint8_t f352[] = {
#embed "../../ios/lib/Foundation/URLSession.swift"
};
static const uint8_t f353[] = {
#embed "../../ios/lib/Foundation/UUID.swift"
};
static const uint8_t f354[] = {
#embed "../../ios/lib/Foundation/UserDefaults.swift"
};
static const uint8_t f355[] = {
#embed "../../ios/lib/Foundation/XMLParser.swift"
};
static const uint8_t f356[] = {
#embed "../../ios/lib/Native/Crypt.swift"
};
static const uint8_t f357[] = {
#embed "../../ios/lib/Native/DER.swift"
};
static const uint8_t f358[] = {
#embed "../../ios/lib/Native/Interfaces.swift"
};
static const uint8_t f359[] = {
#embed "../../ios/lib/Native/Keys.swift"
};
static const uint8_t f360[] = {
#embed "../../ios/lib/Native/Named.swift"
};
static const uint8_t f361[] = {
#embed "../../ios/lib/Native/Names.swift"
};
static const uint8_t f362[] = {
#embed "../../ios/lib/Native/Secure.swift"
};
static const uint8_t f363[] = {
#embed "../../ios/lib/Native/Shapes.swift"
};
static const uint8_t f364[] = {
#embed "../../ios/lib/Native/Sockets.swift"
};
static const uint8_t f365[] = {
#embed "../../ios/lib/Native/System.swift"
};
static const uint8_t f366[] = {
#embed "../../ios/lib/Native/Unpacker.swift"
};
static const uint8_t f367[] = {
#embed "../../ios/lib/Native/Unready.swift"
};
static const uint8_t f368[] = {
#embed "../../ios/lib/Native/Waiting.swift"
};
static const uint8_t f369[] = {
#embed "../../ios/lib/OSLog/OSLog.swift"
};
static const uint8_t f370[] = {
#embed "../../ios/lib/ObjectiveC/ObjectiveC.swift"
};
static const uint8_t f371[] = {
#embed "../../ios/lib/Observation/Observation.swift"
};
static const uint8_t f372[] = {
#embed "../../ios/lib/PackageDescription/PackageDescription.swift"
};
static const uint8_t f373[] = {
#embed "../../ios/lib/PackageDescription/Targets.swift"
};
static const uint8_t f374[] = {
#embed "../../ios/lib/Regex/Engine.swift"
};
static const uint8_t f375[] = {
#embed "../../ios/lib/Regex/Parser.swift"
};
static const uint8_t f376[] = {
#embed "../../ios/lib/Regex/Regex.swift"
};
static const uint8_t f377[] = {
#embed "../../ios/lib/Swift/Array.swift"
};
static const uint8_t f378[] = {
#embed "../../ios/lib/Swift/Codable.swift"
};
static const uint8_t f379[] = {
#embed "../../ios/lib/Swift/Collection.swift"
};
static const uint8_t f380[] = {
#embed "../../ios/lib/Swift/Concurrency.swift"
};
static const uint8_t f381[] = {
#embed "../../ios/lib/Swift/Core.swift"
};
static const uint8_t f382[] = {
#embed "../../ios/lib/Swift/Dictionary.swift"
};
static const uint8_t f383[] = {
#embed "../../ios/lib/Swift/Differences.swift"
};
static const uint8_t f384[] = {
#embed "../../ios/lib/Swift/Floats.swift"
};
static const uint8_t f385[] = {
#embed "../../ios/lib/Swift/InlineArray.swift"
};
static const uint8_t f386[] = {
#embed "../../ios/lib/Swift/Integers.swift"
};
static const uint8_t f387[] = {
#embed "../../ios/lib/Swift/KeyPath.swift"
};
static const uint8_t f388[] = {
#embed "../../ios/lib/Swift/Lazy.swift"
};
static const uint8_t f389[] = {
#embed "../../ios/lib/Swift/Memory.swift"
};
static const uint8_t f390[] = {
#embed "../../ios/lib/Swift/Numbers.swift"
};
static const uint8_t f391[] = {
#embed "../../ios/lib/Swift/Optional.swift"
};
static const uint8_t f392[] = {
#embed "../../ios/lib/Swift/Output.swift"
};
static const uint8_t f393[] = {
#embed "../../ios/lib/Swift/Pointers.swift"
};
static const uint8_t f394[] = {
#embed "../../ios/lib/Swift/Range.swift"
};
static const uint8_t f395[] = {
#embed "../../ios/lib/Swift/RangeSets.swift"
};
static const uint8_t f396[] = {
#embed "../../ios/lib/Swift/Sequence.swift"
};
static const uint8_t f397[] = {
#embed "../../ios/lib/Swift/Span.swift"
};
static const uint8_t f398[] = {
#embed "../../ios/lib/Swift/String.swift"
};
static const uint8_t f399[] = {
#embed "../../ios/lib/Swift/Unicode.swift"
};
static const uint8_t f400[] = {
#embed "../../ios/lib/Swift/Vectors.swift"
};
static const uint8_t f401[] = {
#embed "../../ios/lib/Swift/Views.swift"
};
static const uint8_t f402[] = {
#embed "../../ios/lib/Swift/Wide.swift"
};
static const uint8_t f403[] = {
#embed "../../ios/lib/Synchronization/Atomic.swift"
};
static const uint8_t f404[] = {
#embed "../../ios/lib/Synchronization/Mutex.swift"
};
static const uint8_t f405[] = {
#embed "../../ios/lib/Synchronization/Values.swift"
};
static const uint8_t f406[] = {
#embed "../../ios/lib/__C/Streams.swift"
};
static const uint8_t f407[] = {
#embed "../../ios/lib/os/os.swift"
};
static const uint8_t f408[] = {
#embed "../../ios/lib/zlib/Zlib.swift"
};
static const uint8_t f409[] = {
#embed "../../ios/modules/AVFAudio/AVFAudio.swift"
};
static const uint8_t f410[] = {
#embed "../../ios/modules/AVFoundation/AVFoundation.swift"
};
static const uint8_t f411[] = {
#embed "../../ios/modules/AVFoundation/Films.swift"
};
static const uint8_t f412[] = {
#embed "../../ios/modules/AVFoundation/Player.swift"
};
static const uint8_t f413[] = {
#embed "../../ios/modules/Accessibility/Accessibility.swift"
};
static const uint8_t f414[] = {
#embed "../../ios/modules/AudioToolbox/AudioToolbox.swift"
};
static const uint8_t f415[] = {
#embed "../../ios/modules/CoreGraphics/Color.swift"
};
static const uint8_t f416[] = {
#embed "../../ios/modules/CoreGraphics/Context.swift"
};
static const uint8_t f417[] = {
#embed "../../ios/modules/CoreGraphics/Corners.swift"
};
static const uint8_t f418[] = {
#embed "../../ios/modules/CoreGraphics/DisplayList.swift"
};
static const uint8_t f419[] = {
#embed "../../ios/modules/CoreGraphics/Image.swift"
};
static const uint8_t f420[] = {
#embed "../../ios/modules/CoreGraphics/Painter.swift"
};
static const uint8_t f421[] = {
#embed "../../ios/modules/CoreGraphics/Path.swift"
};
static const uint8_t f422[] = {
#embed "../../ios/modules/CoreGraphics/Regions.swift"
};
static const uint8_t f423[] = {
#embed "../../ios/modules/CoreMedia/CoreMedia.swift"
};
static const uint8_t f424[] = {
#embed "../../ios/modules/CoreText/CoreText.swift"
};
static const uint8_t f425[] = {
#embed "../../ios/modules/CoreText/Cut.swift"
};
static const uint8_t f426[] = {
#embed "../../ios/modules/CoreText/Drawing.swift"
};
static const uint8_t f427[] = {
#embed "../../ios/modules/CoreText/Font.swift"
};
static const uint8_t f428[] = {
#embed "../../ios/modules/CoreText/Forms.swift"
};
static const uint8_t f429[] = {
#embed "../../ios/modules/CoreText/Joined.swift"
};
static const uint8_t f430[] = {
#embed "../../ios/modules/CoreText/Letters.swift"
};
static const uint8_t f431[] = {
#embed "../../ios/modules/CoreText/Signs.swift"
};
static const uint8_t f432[] = {
#embed "../../ios/modules/CoreText/Ways.swift"
};
static const uint8_t f433[] = {
#embed "../../ios/modules/CoreTransferable/CoreTransferable.swift"
};
static const uint8_t f434[] = {
#embed "../../ios/modules/CoreVideo/CoreVideo.swift"
};
static const uint8_t f435[] = {
#embed "../../ios/modules/GameController/GameController.swift"
};
static const uint8_t f436[] = {
#embed "../../ios/modules/ImageIO/ImageIO.swift"
};
static const uint8_t f437[] = {
#embed "../../ios/modules/JavaScriptCore/Functions.swift"
};
static const uint8_t f438[] = {
#embed "../../ios/modules/JavaScriptCore/JSContext.swift"
};
static const uint8_t f439[] = {
#embed "../../ios/modules/JavaScriptCore/JSExport.swift"
};
static const uint8_t f440[] = {
#embed "../../ios/modules/JavaScriptCore/JSValue.swift"
};
static const uint8_t f441[] = {
#embed "../../ios/modules/JavaScriptCore/JSVirtualMachine.swift"
};
static const uint8_t f442[] = {
#embed "../../ios/modules/JavaScriptCore/Wire.swift"
};
static const uint8_t f443[] = {
#embed "../../ios/modules/Metal/Metal.swift"
};
static const uint8_t f444[] = {
#embed "../../ios/modules/MetalKit/MetalKit.swift"
};
static const uint8_t f445[] = {
#embed "../../ios/modules/NaturalLanguage/NaturalLanguage.swift"
};
static const uint8_t f446[] = {
#embed "../../ios/modules/Network/Connection.swift"
};
static const uint8_t f447[] = {
#embed "../../ios/modules/Network/Network.swift"
};
static const uint8_t f448[] = {
#embed "../../ios/modules/Network/TLS.swift"
};
static const uint8_t f449[] = {
#embed "../../ios/modules/Network/WebSocket.swift"
};
static const uint8_t f450[] = {
#embed "../../ios/modules/PDFKit/PDFKit.swift"
};
static const uint8_t f451[] = {
#embed "../../ios/modules/PhotosUI/Library.swift"
};
static const uint8_t f452[] = {
#embed "../../ios/modules/PhotosUI/PhotosUI.swift"
};
static const uint8_t f453[] = {
#embed "../../ios/modules/QuartzCore/Animations.swift"
};
static const uint8_t f454[] = {
#embed "../../ios/modules/QuartzCore/Drawing.swift"
};
static const uint8_t f455[] = {
#embed "../../ios/modules/QuartzCore/Layers.swift"
};
static const uint8_t f456[] = {
#embed "../../ios/modules/QuartzCore/Metal.swift"
};
static const uint8_t f457[] = {
#embed "../../ios/modules/QuartzCore/Movement.swift"
};
static const uint8_t f458[] = {
#embed "../../ios/modules/QuickLook/QuickLook.swift"
};
static const uint8_t f459[] = {
#embed "../../ios/modules/SafariServices/SafariServices.swift"
};
static const uint8_t f460[] = {
#embed "../../ios/modules/Security/Keychain.swift"
};
static const uint8_t f461[] = {
#embed "../../ios/modules/Security/Names.swift"
};
static const uint8_t f462[] = {
#embed "../../ios/modules/Security/Security.swift"
};
static const uint8_t f463[] = {
#embed "../../ios/modules/SwiftUI/Accessibility.swift"
};
static const uint8_t f464[] = {
#embed "../../ios/modules/SwiftUI/Animation.swift"
};
static const uint8_t f465[] = {
#embed "../../ios/modules/SwiftUI/Asking.swift"
};
static const uint8_t f466[] = {
#embed "../../ios/modules/SwiftUI/Bars.swift"
};
static const uint8_t f467[] = {
#embed "../../ios/modules/SwiftUI/Boxes.swift"
};
static const uint8_t f468[] = {
#embed "../../ios/modules/SwiftUI/Bridge.swift"
};
static const uint8_t f469[] = {
#embed "../../ios/modules/SwiftUI/Carrying.swift"
};
static const uint8_t f470[] = {
#embed "../../ios/modules/SwiftUI/Controls.swift"
};
static const uint8_t f471[] = {
#embed "../../ios/modules/SwiftUI/Doing.swift"
};
static const uint8_t f472[] = {
#embed "../../ios/modules/SwiftUI/Dragging.swift"
};
static const uint8_t f473[] = {
#embed "../../ios/modules/SwiftUI/Drawing.swift"
};
static const uint8_t f474[] = {
#embed "../../ios/modules/SwiftUI/Focusing.swift"
};
static const uint8_t f475[] = {
#embed "../../ios/modules/SwiftUI/Gestures.swift"
};
static const uint8_t f476[] = {
#embed "../../ios/modules/SwiftUI/Glass.swift"
};
static const uint8_t f477[] = {
#embed "../../ios/modules/SwiftUI/Graphics.swift"
};
static const uint8_t f478[] = {
#embed "../../ios/modules/SwiftUI/Host.swift"
};
static const uint8_t f479[] = {
#embed "../../ios/modules/SwiftUI/Hosted.swift"
};
static const uint8_t f480[] = {
#embed "../../ios/modules/SwiftUI/Keeping.swift"
};
static const uint8_t f481[] = {
#embed "../../ios/modules/SwiftUI/Keys.swift"
};
static const uint8_t f482[] = {
#embed "../../ios/modules/SwiftUI/Layout.swift"
};
static const uint8_t f483[] = {
#embed "../../ios/modules/SwiftUI/Lazy.swift"
};
static const uint8_t f484[] = {
#embed "../../ios/modules/SwiftUI/Letters.swift"
};
static const uint8_t f485[] = {
#embed "../../ios/modules/SwiftUI/Looks.swift"
};
static const uint8_t f486[] = {
#embed "../../ios/modules/SwiftUI/Menus.swift"
};
static const uint8_t f487[] = {
#embed "../../ios/modules/SwiftUI/Modifiers.swift"
};
static const uint8_t f488[] = {
#embed "../../ios/modules/SwiftUI/Moving.swift"
};
static const uint8_t f489[] = {
#embed "../../ios/modules/SwiftUI/Nodes.swift"
};
static const uint8_t f490[] = {
#embed "../../ios/modules/SwiftUI/Opening.swift"
};
static const uint8_t f491[] = {
#embed "../../ios/modules/SwiftUI/Phases.swift"
};
static const uint8_t f492[] = {
#embed "../../ios/modules/SwiftUI/Presenting.swift"
};
static const uint8_t f493[] = {
#embed "../../ios/modules/SwiftUI/Pressing.swift"
};
static const uint8_t f494[] = {
#embed "../../ios/modules/SwiftUI/Rows.swift"
};
static const uint8_t f495[] = {
#embed "../../ios/modules/SwiftUI/Scrolling.swift"
};
static const uint8_t f496[] = {
#embed "../../ios/modules/SwiftUI/Searching.swift"
};
static const uint8_t f497[] = {
#embed "../../ios/modules/SwiftUI/Shapes.swift"
};
static const uint8_t f498[] = {
#embed "../../ios/modules/SwiftUI/Sides.swift"
};
static const uint8_t f499[] = {
#embed "../../ios/modules/SwiftUI/Spacing.swift"
};
static const uint8_t f500[] = {
#embed "../../ios/modules/SwiftUI/Speaking.swift"
};
static const uint8_t f501[] = {
#embed "../../ios/modules/SwiftUI/Springs.swift"
};
static const uint8_t f502[] = {
#embed "../../ios/modules/SwiftUI/State.swift"
};
static const uint8_t f503[] = {
#embed "../../ios/modules/SwiftUI/Tabs.swift"
};
static const uint8_t f504[] = {
#embed "../../ios/modules/SwiftUI/Text.swift"
};
static const uint8_t f505[] = {
#embed "../../ios/modules/SwiftUI/Touching.swift"
};
static const uint8_t f506[] = {
#embed "../../ios/modules/SwiftUI/Tree.swift"
};
static const uint8_t f507[] = {
#embed "../../ios/modules/SwiftUI/Values.swift"
};
static const uint8_t f508[] = {
#embed "../../ios/modules/SwiftUI/Views.swift"
};
static const uint8_t f509[] = {
#embed "../../ios/modules/SwiftUI/Wheels.swift"
};
static const uint8_t f510[] = {
#embed "../../ios/modules/SwiftUI/Words.swift"
};
static const uint8_t f511[] = {
#embed "../../ios/modules/SystemConfiguration/Reachability.swift"
};
static const uint8_t f512[] = {
#embed "../../ios/modules/Testing/Exits.swift"
};
static const uint8_t f513[] = {
#embed "../../ios/modules/Testing/Testing.swift"
};
static const uint8_t f514[] = {
#embed "../../ios/modules/UIKit/Accessibility.swift"
};
static const uint8_t f515[] = {
#embed "../../ios/modules/UIKit/Animating.swift"
};
static const uint8_t f516[] = {
#embed "../../ios/modules/UIKit/Application.swift"
};
static const uint8_t f517[] = {
#embed "../../ios/modules/UIKit/Around.swift"
};
static const uint8_t f518[] = {
#embed "../../ios/modules/UIKit/AskedApp.swift"
};
static const uint8_t f519[] = {
#embed "../../ios/modules/UIKit/Bars.swift"
};
static const uint8_t f520[] = {
#embed "../../ios/modules/UIKit/ButtonLook.swift"
};
static const uint8_t f521[] = {
#embed "../../ios/modules/UIKit/Calendar.swift"
};
static const uint8_t f522[] = {
#embed "../../ios/modules/UIKit/Catalogue.swift"
};
static const uint8_t f523[] = {
#embed "../../ios/modules/UIKit/Cells.swift"
};
static const uint8_t f524[] = {
#embed "../../ios/modules/UIKit/Choosing.swift"
};
static const uint8_t f525[] = {
#embed "../../ios/modules/UIKit/Coasting.swift"
};
static const uint8_t f526[] = {
#embed "../../ios/modules/UIKit/Collection.swift"
};
static const uint8_t f527[] = {
#embed "../../ios/modules/UIKit/CollectionCells.swift"
};
static const uint8_t f528[] = {
#embed "../../ios/modules/UIKit/CollectionLayout.swift"
};
static const uint8_t f529[] = {
#embed "../../ios/modules/UIKit/CollectionSource.swift"
};
static const uint8_t f530[] = {
#embed "../../ios/modules/UIKit/CollectionTold.swift"
};
static const uint8_t f531[] = {
#embed "../../ios/modules/UIKit/Compositional.swift"
};
static const uint8_t f532[] = {
#embed "../../ios/modules/UIKit/Constraints.swift"
};
static const uint8_t f533[] = {
#embed "../../ios/modules/UIKit/Content.swift"
};
static const uint8_t f534[] = {
#embed "../../ios/modules/UIKit/Controllers.swift"
};
static const uint8_t f535[] = {
#embed "../../ios/modules/UIKit/Controls.swift"
};
static const uint8_t f536[] = {
#embed "../../ios/modules/UIKit/Diffable.swift"
};
static const uint8_t f537[] = {
#embed "../../ios/modules/UIKit/DragFigure.swift"
};
static const uint8_t f538[] = {
#embed "../../ios/modules/UIKit/Dragging.swift"
};
static const uint8_t f539[] = {
#embed "../../ios/modules/UIKit/Drawing.swift"
};
static const uint8_t f540[] = {
#embed "../../ios/modules/UIKit/Events.swift"
};
static const uint8_t f541[] = {
#embed "../../ios/modules/UIKit/Fingers.swift"
};
static const uint8_t f542[] = {
#embed "../../ios/modules/UIKit/FlowLayout.swift"
};
static const uint8_t f543[] = {
#embed "../../ios/modules/UIKit/Gestures.swift"
};
static const uint8_t f544[] = {
#embed "../../ios/modules/UIKit/Heights.swift"
};
static const uint8_t f545[] = {
#embed "../../ios/modules/UIKit/Interactions.swift"
};
static const uint8_t f546[] = {
#embed "../../ios/modules/UIKit/Keyboard.swift"
};
static const uint8_t f547[] = {
#embed "../../ios/modules/UIKit/LayoutSpecs.swift"
};
static const uint8_t f548[] = {
#embed "../../ios/modules/UIKit/Lines.swift"
};
static const uint8_t f549[] = {
#embed "../../ios/modules/UIKit/Looks.swift"
};
static const uint8_t f550[] = {
#embed "../../ios/modules/UIKit/Menus.swift"
};
static const uint8_t f551[] = {
#embed "../../ios/modules/UIKit/OpenApp.swift"
};
static const uint8_t f552[] = {
#embed "../../ios/modules/UIKit/Pages.swift"
};
static const uint8_t f553[] = {
#embed "../../ios/modules/UIKit/Pinching.swift"
};
static const uint8_t f554[] = {
#embed "../../ios/modules/UIKit/RowFingers.swift"
};
static const uint8_t f555[] = {
#embed "../../ios/modules/UIKit/RowMenus.swift"
};
static const uint8_t f556[] = {
#embed "../../ios/modules/UIKit/RowSide.swift"
};
static const uint8_t f557[] = {
#embed "../../ios/modules/UIKit/Scroll.swift"
};
static const uint8_t f558[] = {
#embed "../../ios/modules/UIKit/Search.swift"
};
static const uint8_t f559[] = {
#embed "../../ios/modules/UIKit/Segments.swift"
};
static const uint8_t f560[] = {
#embed "../../ios/modules/UIKit/Sheets.swift"
};
static const uint8_t f561[] = {
#embed "../../ios/modules/UIKit/Slider.swift"
};
static const uint8_t f562[] = {
#embed "../../ios/modules/UIKit/SmallControls.swift"
};
static const uint8_t f563[] = {
#embed "../../ios/modules/UIKit/Solver.swift"
};
static const uint8_t f564[] = {
#embed "../../ios/modules/UIKit/Split.swift"
};
static const uint8_t f565[] = {
#embed "../../ios/modules/UIKit/Stack.swift"
};
static const uint8_t f566[] = {
#embed "../../ios/modules/UIKit/Status.swift"
};
static const uint8_t f567[] = {
#embed "../../ios/modules/UIKit/SymbolDrawings.swift"
};
static const uint8_t f568[] = {
#embed "../../ios/modules/UIKit/SymbolSizes.swift"
};
static const uint8_t f569[] = {
#embed "../../ios/modules/UIKit/Symbols.swift"
};
static const uint8_t f570[] = {
#embed "../../ios/modules/UIKit/Table.swift"
};
static const uint8_t f571[] = {
#embed "../../ios/modules/UIKit/TableChanges.swift"
};
static const uint8_t f572[] = {
#embed "../../ios/modules/UIKit/TableTold.swift"
};
static const uint8_t f573[] = {
#embed "../../ios/modules/UIKit/Tabs.swift"
};
static const uint8_t f574[] = {
#embed "../../ios/modules/UIKit/Text.swift"
};
static const uint8_t f575[] = {
#embed "../../ios/modules/UIKit/TextDrag.swift"
};
static const uint8_t f576[] = {
#embed "../../ios/modules/UIKit/TextDrop.swift"
};
static const uint8_t f577[] = {
#embed "../../ios/modules/UIKit/TextInput.swift"
};
static const uint8_t f578[] = {
#embed "../../ios/modules/UIKit/TextScope.swift"
};
static const uint8_t f579[] = {
#embed "../../ios/modules/UIKit/Things.swift"
};
static const uint8_t f580[] = {
#embed "../../ios/modules/UIKit/Ties.swift"
};
static const uint8_t f581[] = {
#embed "../../ios/modules/UIKit/Turning.swift"
};
static const uint8_t f582[] = {
#embed "../../ios/modules/UIKit/Values.swift"
};
static const uint8_t f583[] = {
#embed "../../ios/modules/UIKit/Vectors.swift"
};
static const uint8_t f584[] = {
#embed "../../ios/modules/UIKit/View.swift"
};
static const uint8_t f585[] = {
#embed "../../ios/modules/UIKit/Wheels.swift"
};
static const uint8_t f586[] = {
#embed "../../ios/modules/UIKit/Zooming.swift"
};
static const uint8_t f587[] = {
#embed "../../ios/modules/UniformTypeIdentifiers/UTType.swift"
};
static const uint8_t f588[] = {
#embed "../../ios/modules/UserNotifications/UserNotifications.swift"
};
static const uint8_t f589[] = {
#embed "../../ios/modules/VideoToolbox/VideoToolbox.swift"
};
static const uint8_t f590[] = {
#embed "../../ios/modules/WebKit/WebKit.swift"
};
static const uint8_t f591[] = {
#embed "../../ios/modules/WebRTC/WebRTC.swift"
};
static const uint8_t f592[] = {
#embed "../../ios/modules/XCTest/Assertions.swift"
};
static const uint8_t f593[] = {
#embed "../../ios/modules/XCTest/Issues.swift"
};
static const uint8_t f594[] = {
#embed "../../ios/modules/XCTest/Measuring.swift"
};
static const uint8_t f595[] = {
#embed "../../ios/modules/XCTest/Waiting.swift"
};
static const uint8_t f596[] = {
#embed "../../ios/modules/XCTest/XCTest.swift"
};
static const uint8_t f597[] = {
#embed "../../ios/modules/XCUIAutomation/Application.swift"
};
static const uint8_t f598[] = {
#embed "../../ios/modules/XCUIAutomation/Elements.swift"
};

static const struct {
  const char *name;
  const uint8_t *text;
  size_t length;
} files[] = {
    {"lib/Builtin/Builtin.swift", f0, sizeof f0},
    {"lib/C/Darwin.names", f1, sizeof f1},
    {"lib/C/include/Availability.h", f2, sizeof f2},
    {"lib/C/include/AvailabilityInternal.h", f3, sizeof f3},
    {"lib/C/include/AvailabilityMacros.h", f4, sizeof f4},
    {"lib/C/include/AvailabilityVersions.h", f5, sizeof f5},
    {"lib/C/include/ConditionalMacros.h", f6, sizeof f6},
    {"lib/C/include/MacTypes.h", f7, sizeof f7},
    {"lib/C/include/TargetConditionals.h", f8, sizeof f8},
    {"lib/C/include/_types.h", f9, sizeof f9},
    {"lib/C/include/alloca.h", f10, sizeof f10},
    {"lib/C/include/assert.h", f11, sizeof f11},
    {"lib/C/include/copyfile.h", f12, sizeof f12},
    {"lib/C/include/crt_externs.h", f13, sizeof f13},
    {"lib/C/include/ctype.h", f14, sizeof f14},
    {"lib/C/include/dirent.h", f15, sizeof f15},
    {"lib/C/include/dlfcn.h", f16, sizeof f16},
    {"lib/C/include/err.h", f17, sizeof f17},
    {"lib/C/include/errno.h", f18, sizeof f18},
    {"lib/C/include/execinfo.h", f19, sizeof f19},
    {"lib/C/include/fcntl.h", f20, sizeof f20},
    {"lib/C/include/fenv.h", f21, sizeof f21},
    {"lib/C/include/float.h", f22, sizeof f22},
    {"lib/C/include/fnmatch.h", f23, sizeof f23},
    {"lib/C/include/fts.h", f24, sizeof f24},
    {"lib/C/include/gethostuuid.h", f25, sizeof f25},
    {"lib/C/include/getopt.h", f26, sizeof f26},
    {"lib/C/include/glob.h", f27, sizeof f27},
    {"lib/C/include/grp.h", f28, sizeof f28},
    {"lib/C/include/ifaddrs.h", f29, sizeof f29},
    {"lib/C/include/inttypes.h", f30, sizeof f30},
    {"lib/C/include/iso646.h", f31, sizeof f31},
    {"lib/C/include/libgen.h", f32, sizeof f32},
    {"lib/C/include/limits.h", f33, sizeof f33},
    {"lib/C/include/locale.h", f34, sizeof f34},
    {"lib/C/include/math.h", f35, sizeof f35},
    {"lib/C/include/memory.h", f36, sizeof f36},
    {"lib/C/include/netdb.h", f37, sizeof f37},
    {"lib/C/include/nl_types.h", f38, sizeof f38},
    {"lib/C/include/paths.h", f39, sizeof f39},
    {"lib/C/include/poll.h", f40, sizeof f40},
    {"lib/C/include/pthread.h", f41, sizeof f41},
    {"lib/C/include/pwd.h", f42, sizeof f42},
    {"lib/C/include/regex.h", f43, sizeof f43},
    {"lib/C/include/removefile.h", f44, sizeof f44},
    {"lib/C/include/sched.h", f45, sizeof f45},
    {"lib/C/include/search.h", f46, sizeof f46},
    {"lib/C/include/semaphore.h", f47, sizeof f47},
    {"lib/C/include/setjmp.h", f48, sizeof f48},
    {"lib/C/include/signal.h", f49, sizeof f49},
    {"lib/C/include/spawn.h", f50, sizeof f50},
    {"lib/C/include/standards.h", f51, sizeof f51},
    {"lib/C/include/stdalign.h", f52, sizeof f52},
    {"lib/C/include/stdarg.h", f53, sizeof f53},
    {"lib/C/include/stdatomic.h", f54, sizeof f54},
    {"lib/C/include/stdbool.h", f55, sizeof f55},
    {"lib/C/include/stddef.h", f56, sizeof f56},
    {"lib/C/include/stdint.h", f57, sizeof f57},
    {"lib/C/include/stdio.h", f58, sizeof f58},
    {"lib/C/include/stdlib.h", f59, sizeof f59},
    {"lib/C/include/stdnoreturn.h", f60, sizeof f60},
    {"lib/C/include/string.h", f61, sizeof f61},
    {"lib/C/include/strings.h", f62, sizeof f62},
    {"lib/C/include/sysexits.h", f63, sizeof f63},
    {"lib/C/include/syslog.h", f64, sizeof f64},
    {"lib/C/include/termios.h", f65, sizeof f65},
    {"lib/C/include/time.h", f66, sizeof f66},
    {"lib/C/include/ulimit.h", f67, sizeof f67},
    {"lib/C/include/unistd.h", f68, sizeof f68},
    {"lib/C/include/util.h", f69, sizeof f69},
    {"lib/C/include/utime.h", f70, sizeof f70},
    {"lib/C/include/wchar.h", f71, sizeof f71},
    {"lib/C/include/wctype.h", f72, sizeof f72},
    {"lib/C/include/xlocale.h", f73, sizeof f73},
    {"lib/C/include/CommonCrypto/CommonCrypto.h", f74, sizeof f74},
    {"lib/C/include/CommonCrypto/CommonCryptoError.h", f75, sizeof f75},
    {"lib/C/include/CommonCrypto/CommonCryptor.h", f76, sizeof f76},
    {"lib/C/include/CommonCrypto/CommonDigest.h", f77, sizeof f77},
    {"lib/C/include/CommonCrypto/CommonHMAC.h", f78, sizeof f78},
    {"lib/C/include/CommonCrypto/CommonKeyDerivation.h", f79, sizeof f79},
    {"lib/C/include/CommonCrypto/CommonRandom.h", f80, sizeof f80},
    {"lib/C/include/CommonCrypto/CommonSymmetricKeywrap.h", f81, sizeof f81},
    {"lib/C/include/arpa/inet.h", f82, sizeof f82},
    {"lib/C/include/libkern/OSAtomic.h", f83, sizeof f83},
    {"lib/C/include/libkern/OSAtomicDeprecated.h", f84, sizeof f84},
    {"lib/C/include/libkern/OSAtomicQueue.h", f85, sizeof f85},
    {"lib/C/include/libkern/OSByteOrder.h", f86, sizeof f86},
    {"lib/C/include/libkern/OSCacheControl.h", f87, sizeof f87},
    {"lib/C/include/libkern/OSReturn.h", f88, sizeof f88},
    {"lib/C/include/libkern/OSSpinLockDeprecated.h", f89, sizeof f89},
    {"lib/C/include/libkern/OSTypes.h", f90, sizeof f90},
    {"lib/C/include/libkern/_OSByteOrder.h", f91, sizeof f91},
    {"lib/C/include/mach/boolean.h", f92, sizeof f92},
    {"lib/C/include/mach/clock.h", f93, sizeof f93},
    {"lib/C/include/mach/clock_types.h", f94, sizeof f94},
    {"lib/C/include/mach/error.h", f95, sizeof f95},
    {"lib/C/include/mach/exception_types.h", f96, sizeof f96},
    {"lib/C/include/mach/host_info.h", f97, sizeof f97},
    {"lib/C/include/mach/kern_return.h", f98, sizeof f98},
    {"lib/C/include/mach/mach.h", f99, sizeof f99},
    {"lib/C/include/mach/mach_error.h", f100, sizeof f100},
    {"lib/C/include/mach/mach_host.h", f101, sizeof f101},
    {"lib/C/include/mach/mach_init.h", f102, sizeof f102},
    {"lib/C/include/mach/mach_interface.h", f103, sizeof f103},
    {"lib/C/include/mach/mach_port.h", f104, sizeof f104},
    {"lib/C/include/mach/mach_time.h", f105, sizeof f105},
    {"lib/C/include/mach/mach_traps.h", f106, sizeof f106},
    {"lib/C/include/mach/mach_types.h", f107, sizeof f107},
    {"lib/C/include/mach/mach_vm.h", f108, sizeof f108},
    {"lib/C/include/mach/machine.h", f109, sizeof f109},
    {"lib/C/include/mach/message.h", f110, sizeof f110},
    {"lib/C/include/mach/policy.h", f111, sizeof f111},
    {"lib/C/include/mach/port.h", f112, sizeof f112},
    {"lib/C/include/mach/semaphore.h", f113, sizeof f113},
    {"lib/C/include/mach/std_types.h", f114, sizeof f114},
    {"lib/C/include/mach/sync_policy.h", f115, sizeof f115},
    {"lib/C/include/mach/task.h", f116, sizeof f116},
    {"lib/C/include/mach/task_info.h", f117, sizeof f117},
    {"lib/C/include/mach/task_policy.h", f118, sizeof f118},
    {"lib/C/include/mach/task_special_ports.h", f119, sizeof f119},
    {"lib/C/include/mach/thread_act.h", f120, sizeof f120},
    {"lib/C/include/mach/thread_info.h", f121, sizeof f121},
    {"lib/C/include/mach/thread_policy.h", f122, sizeof f122},
    {"lib/C/include/mach/thread_status.h", f123, sizeof f123},
    {"lib/C/include/mach/thread_switch.h", f124, sizeof f124},
    {"lib/C/include/mach/time_value.h", f125, sizeof f125},
    {"lib/C/include/mach/vm_behavior.h", f126, sizeof f126},
    {"lib/C/include/mach/vm_inherit.h", f127, sizeof f127},
    {"lib/C/include/mach/vm_map.h", f128, sizeof f128},
    {"lib/C/include/mach/vm_page_size.h", f129, sizeof f129},
    {"lib/C/include/mach/vm_param.h", f130, sizeof f130},
    {"lib/C/include/mach/vm_prot.h", f131, sizeof f131},
    {"lib/C/include/mach/vm_purgable.h", f132, sizeof f132},
    {"lib/C/include/mach/vm_region.h", f133, sizeof f133},
    {"lib/C/include/mach/vm_statistics.h", f134, sizeof f134},
    {"lib/C/include/mach/vm_sync.h", f135, sizeof f135},
    {"lib/C/include/mach/vm_types.h", f136, sizeof f136},
    {"lib/C/include/mach-o/dyld.h", f137, sizeof f137},
    {"lib/C/include/mach-o/fat.h", f138, sizeof f138},
    {"lib/C/include/mach-o/getsect.h", f139, sizeof f139},
    {"lib/C/include/mach-o/ldsyms.h", f140, sizeof f140},
    {"lib/C/include/mach-o/loader.h", f141, sizeof f141},
    {"lib/C/include/mach-o/nlist.h", f142, sizeof f142},
    {"lib/C/include/machine/endian.h", f143, sizeof f143},
    {"lib/C/include/malloc/malloc.h", f144, sizeof f144},
    {"lib/C/include/net/ethernet.h", f145, sizeof f145},
    {"lib/C/include/net/if.h", f146, sizeof f146},
    {"lib/C/include/net/if_dl.h", f147, sizeof f147},
    {"lib/C/include/net/if_types.h", f148, sizeof f148},
    {"lib/C/include/netinet/icmp6.h", f149, sizeof f149},
    {"lib/C/include/netinet/in.h", f150, sizeof f150},
    {"lib/C/include/netinet/in_systm.h", f151, sizeof f151},
    {"lib/C/include/netinet/ip.h", f152, sizeof f152},
    {"lib/C/include/netinet/ip6.h", f153, sizeof f153},
    {"lib/C/include/netinet/ip_icmp.h", f154, sizeof f154},
    {"lib/C/include/netinet/tcp.h", f155, sizeof f155},
    {"lib/C/include/netinet/udp.h", f156, sizeof f156},
    {"lib/C/include/os/availability.h", f157, sizeof f157},
    {"lib/C/include/os/base.h", f158, sizeof f158},
    {"lib/C/include/os/clock.h", f159, sizeof f159},
    {"lib/C/include/os/lock.h", f160, sizeof f160},
    {"lib/C/include/os/os_sync_wait_on_address.h", f161, sizeof f161},
    {"lib/C/include/os/overflow.h", f162, sizeof f162},
    {"lib/C/include/os/proc.h", f163, sizeof f163},
    {"lib/C/include/pthread/introspection.h", f164, sizeof f164},
    {"lib/C/include/pthread/pthread.h", f165, sizeof f165},
    {"lib/C/include/pthread/qos.h", f166, sizeof f166},
    {"lib/C/include/pthread/sched.h", f167, sizeof f167},
    {"lib/C/include/pthread/stack_np.h", f168, sizeof f168},
    {"lib/C/include/sys/_threads.h", f169, sizeof f169},
    {"lib/C/include/sys/appleapiopts.h", f170, sizeof f170},
    {"lib/C/include/sys/cdefs.h", f171, sizeof f171},
    {"lib/C/include/sys/clonefile.h", f172, sizeof f172},
    {"lib/C/include/sys/dirent.h", f173, sizeof f173},
    {"lib/C/include/sys/endian.h", f174, sizeof f174},
    {"lib/C/include/sys/errno.h", f175, sizeof f175},
    {"lib/C/include/sys/event.h", f176, sizeof f176},
    {"lib/C/include/sys/fcntl.h", f177, sizeof f177},
    {"lib/C/include/sys/file.h", f178, sizeof f178},
    {"lib/C/include/sys/filio.h", f179, sizeof f179},
    {"lib/C/include/sys/ioccom.h", f180, sizeof f180},
    {"lib/C/include/sys/ioctl.h", f181, sizeof f181},
    {"lib/C/include/sys/ipc.h", f182, sizeof f182},
    {"lib/C/include/sys/mman.h", f183, sizeof f183},
    {"lib/C/include/sys/mount.h", f184, sizeof f184},
    {"lib/C/include/sys/param.h", f185, sizeof f185},
    {"lib/C/include/sys/poll.h", f186, sizeof f186},
    {"lib/C/include/sys/proc.h", f187, sizeof f187},
    {"lib/C/include/sys/qos.h", f188, sizeof f188},
    {"lib/C/include/sys/queue.h", f189, sizeof f189},
    {"lib/C/include/sys/resource.h", f190, sizeof f190},
    {"lib/C/include/sys/select.h", f191, sizeof f191},
    {"lib/C/include/sys/sem.h", f192, sizeof f192},
    {"lib/C/include/sys/semaphore.h", f193, sizeof f193},
    {"lib/C/include/sys/shm.h", f194, sizeof f194},
    {"lib/C/include/sys/signal.h", f195, sizeof f195},
    {"lib/C/include/sys/socket.h", f196, sizeof f196},
    {"lib/C/include/sys/sockio.h", f197, sizeof f197},
    {"lib/C/include/sys/spawn.h", f198, sizeof f198},
    {"lib/C/include/sys/stat.h", f199, sizeof f199},
    {"lib/C/include/sys/statvfs.h", f200, sizeof f200},
    {"lib/C/include/sys/sysctl.h", f201, sizeof f201},
    {"lib/C/include/sys/syslimits.h", f202, sizeof f202},
    {"lib/C/include/sys/syslog.h", f203, sizeof f203},
    {"lib/C/include/sys/termios.h", f204, sizeof f204},
    {"lib/C/include/sys/time.h", f205, sizeof f205},
    {"lib/C/include/sys/timeb.h", f206, sizeof f206},
    {"lib/C/include/sys/times.h", f207, sizeof f207},
    {"lib/C/include/sys/ttycom.h", f208, sizeof f208},
    {"lib/C/include/sys/types.h", f209, sizeof f209},
    {"lib/C/include/sys/ucred.h", f210, sizeof f210},
    {"lib/C/include/sys/uio.h", f211, sizeof f211},
    {"lib/C/include/sys/un.h", f212, sizeof f212},
    {"lib/C/include/sys/unistd.h", f213, sizeof f213},
    {"lib/C/include/sys/utsname.h", f214, sizeof f214},
    {"lib/C/include/sys/vsock.h", f215, sizeof f215},
    {"lib/C/include/sys/wait.h", f216, sizeof f216},
    {"lib/C/include/sys/xattr.h", f217, sizeof f217},
    {"lib/C/include/uuid/uuid.h", f218, sizeof f218},
    {"lib/C/src/apple.c", f219, sizeof f219},
    {"lib/C/src/crypto.c", f220, sizeof f220},
    {"lib/C/src/ctype.c", f221, sizeof f221},
    {"lib/C/src/file.h", f222, sizeof f222},
    {"lib/C/src/format.c", f223, sizeof f223},
    {"lib/C/src/fts.c", f224, sizeof f224},
    {"lib/C/src/kernel.c", f225, sizeof f225},
    {"lib/C/src/kernel.h", f226, sizeof f226},
    {"lib/C/src/math.c", f227, sizeof f227},
    {"lib/C/src/memory.c", f228, sizeof f228},
    {"lib/C/src/native.h", f229, sizeof f229},
    {"lib/C/src/number.c", f230, sizeof f230},
    {"lib/C/src/ports.c", f231, sizeof f231},
    {"lib/C/src/signal.c", f232, sizeof f232},
    {"lib/C/src/small.c", f233, sizeof f233},
    {"lib/C/src/socket.c", f234, sizeof f234},
    {"lib/C/src/start.c", f235, sizeof f235},
    {"lib/C/src/stdio.c", f236, sizeof f236},
    {"lib/C/src/string.c", f237, sizeof f237},
    {"lib/C/src/system.c", f238, sizeof f238},
    {"lib/C/src/thread.c", f239, sizeof f239},
    {"lib/C/src/time.c", f240, sizeof f240},
    {"lib/C/src/waiting.h", f241, sizeof f241},
    {"lib/C/src/wchar.c", f242, sizeof f242},
    {"lib/C/src/wide.c", f243, sizeof f243},
    {"lib/C/src/sys/random.h", f244, sizeof f244},
    {"lib/C/src/sys/syscall.h", f245, sizeof f245},
    {"lib/Combine/Combine.swift", f246, sizeof f246},
    {"lib/CommonCrypto/CommonCrypto.swift", f247, sizeof f247},
    {"lib/CoreFoundation/CoreFoundation.swift", f248, sizeof f248},
    {"lib/Crypto/Crypto.swift", f249, sizeof f249},
    {"lib/CryptoKit/Ciphers.swift", f250, sizeof f250},
    {"lib/CryptoKit/Curves.swift", f251, sizeof f251},
    {"lib/CryptoKit/Enclave.swift", f252, sizeof f252},
    {"lib/CryptoKit/HPKE.swift", f253, sizeof f253},
    {"lib/CryptoKit/Hashes.swift", f254, sizeof f254},
    {"lib/Darwin/Apple.swift", f255, sizeof f255},
    {"lib/Darwin/Constants.swift", f256, sizeof f256},
    {"lib/Darwin/Darwin.swift", f257, sizeof f257},
    {"lib/Darwin/Errors.swift", f258, sizeof f258},
    {"lib/Darwin/Events.swift", f259, sizeof f259},
    {"lib/Darwin/Files.swift", f260, sizeof f260},
    {"lib/Darwin/Folders.swift", f261, sizeof f261},
    {"lib/Darwin/Memory.swift", f262, sizeof f262},
    {"lib/Darwin/Messages.swift", f263, sizeof f263},
    {"lib/Darwin/Numbers.swift", f264, sizeof f264},
    {"lib/Darwin/Options.swift", f265, sizeof f265},
    {"lib/Darwin/Sockets.swift", f266, sizeof f266},
    {"lib/Darwin/Texts.swift", f267, sizeof f267},
    {"lib/Darwin/Threads.swift", f268, sizeof f268},
    {"lib/Darwin/Time.swift", f269, sizeof f269},
    {"lib/Darwin/Types.swift", f270, sizeof f270},
    {"lib/Dispatch/Data.swift", f271, sizeof f271},
    {"lib/Dispatch/Queue.swift", f272, sizeof f272},
    {"lib/Dispatch/Time.swift", f273, sizeof f273},
    {"lib/Foundation/AccessControl.swift", f274, sizeof f274},
    {"lib/Foundation/AsyncText.swift", f275, sizeof f275},
    {"lib/Foundation/AttributedString.swift", f276, sizeof f276},
    {"lib/Foundation/Bridge.swift", f277, sizeof f277},
    {"lib/Foundation/Bundle.swift", f278, sizeof f278},
    {"lib/Foundation/Calendar.swift", f279, sizeof f279},
    {"lib/Foundation/CalendarSearch.swift", f280, sizeof f280},
    {"lib/Foundation/CharacterSet.swift", f281, sizeof f281},
    {"lib/Foundation/Coder.swift", f282, sizeof f282},
    {"lib/Foundation/CodingConfiguration.swift", f283, sizeof f283},
    {"lib/Foundation/Collections.swift", f284, sizeof f284},
    {"lib/Foundation/Connections.swift", f285, sizeof f285},
    {"lib/Foundation/CoreFoundation.swift", f286, sizeof f286},
    {"lib/Foundation/Credentials.swift", f287, sizeof f287},
    {"lib/Foundation/Data.swift", f288, sizeof f288},
    {"lib/Foundation/Date.swift", f289, sizeof f289},
    {"lib/Foundation/DateComponentsFormatter.swift", f290, sizeof f290},
    {"lib/Foundation/DateFormatter.swift", f291, sizeof f291},
    {"lib/Foundation/DatePattern.swift", f292, sizeof f292},
    {"lib/Foundation/DateStyle.swift", f293, sizeof f293},
    {"lib/Foundation/Decimal.swift", f294, sizeof f294},
    {"lib/Foundation/DispatchData.swift", f295, sizeof f295},
    {"lib/Foundation/ErrorCodes.swift", f296, sizeof f296},
    {"lib/Foundation/Errors.swift", f297, sizeof f297},
    {"lib/Foundation/Exceptions.swift", f298, sizeof f298},
    {"lib/Foundation/Export.swift", f299, sizeof f299},
    {"lib/Foundation/FileManager.swift", f300, sizeof f300},
    {"lib/Foundation/Files.swift", f301, sizeof f301},
    {"lib/Foundation/FormatStyle.swift", f302, sizeof f302},
    {"lib/Foundation/Geometry.swift", f303, sizeof f303},
    {"lib/Foundation/HTTP2.swift", f304, sizeof f304},
    {"lib/Foundation/JSON5.swift", f305, sizeof f305},
    {"lib/Foundation/JSONCoders.swift", f306, sizeof f306},
    {"lib/Foundation/JSONText.swift", f307, sizeof f307},
    {"lib/Foundation/Kinds.swift", f308, sizeof f308},
    {"lib/Foundation/Loading.swift", f309, sizeof f309},
    {"lib/Foundation/Locale.swift", f310, sizeof f310},
    {"lib/Foundation/LocaleNames.swift", f311, sizeof f311},
    {"lib/Foundation/LocaleTables.swift", f312, sizeof f312},
    {"lib/Foundation/Markdown.swift", f313, sizeof f313},
    {"lib/Foundation/Measurement.swift", f314, sizeof f314},
    {"lib/Foundation/Mirrors.swift", f315, sizeof f315},
    {"lib/Foundation/NSAttributedString.swift", f316, sizeof f316},
    {"lib/Foundation/NSString.swift", f317, sizeof f317},
    {"lib/Foundation/Notifications.swift", f318, sizeof f318},
    {"lib/Foundation/NumberFormatter.swift", f319, sizeof f319},
    {"lib/Foundation/NumberText.swift", f320, sizeof f320},
    {"lib/Foundation/Objects.swift", f321, sizeof f321},
    {"lib/Foundation/Operation.swift", f322, sizeof f322},
    {"lib/Foundation/Paths.swift", f323, sizeof f323},
    {"lib/Foundation/Predicates.swift", f324, sizeof f324},
    {"lib/Foundation/Process.swift", f325, sizeof f325},
    {"lib/Foundation/Progress.swift", f326, sizeof f326},
    {"lib/Foundation/PropertyList.swift", f327, sizeof f327},
    {"lib/Foundation/PropertyListCoders.swift", f328, sizeof f328},
    {"lib/Foundation/Ranges.swift", f329, sizeof f329},
    {"lib/Foundation/RegularExpression.swift", f330, sizeof f330},
    {"lib/Foundation/Requests.swift", f331, sizeof f331},
    {"lib/Foundation/RunLoop.swift", f332, sizeof f332},
    {"lib/Foundation/Runtime.swift", f333, sizeof f333},
    {"lib/Foundation/Scanner.swift", f334, sizeof f334},
    {"lib/Foundation/SecKeys.swift", f335, sizeof f335},
    {"lib/Foundation/SecTexts.swift", f336, sizeof f336},
    {"lib/Foundation/Sharing.swift", f337, sizeof f337},
    {"lib/Foundation/Sockets.swift", f338, sizeof f338},
    {"lib/Foundation/Streams.swift", f339, sizeof f339},
    {"lib/Foundation/StringEncoding.swift", f340, sizeof f340},
    {"lib/Foundation/StringFormat.swift", f341, sizeof f341},
    {"lib/Foundation/StringMore.swift", f342, sizeof f342},
    {"lib/Foundation/StringSearch.swift", f343, sizeof f343},
    {"lib/Foundation/Thread.swift", f344, sizeof f344},
    {"lib/Foundation/TimeZone.swift", f345, sizeof f345},
    {"lib/Foundation/Trust.swift", f346, sizeof f346},
    {"lib/Foundation/URL.swift", f347, sizeof f347},
    {"lib/Foundation/URLCache.swift", f348, sizeof f348},
    {"lib/Foundation/URLParts.swift", f349, sizeof f349},
    {"lib/Foundation/URLProtocol.swift", f350, sizeof f350},
    {"lib/Foundation/URLResource.swift", f351, sizeof f351},
    {"lib/Foundation/URLSession.swift", f352, sizeof f352},
    {"lib/Foundation/UUID.swift", f353, sizeof f353},
    {"lib/Foundation/UserDefaults.swift", f354, sizeof f354},
    {"lib/Foundation/XMLParser.swift", f355, sizeof f355},
    {"lib/Native/Crypt.swift", f356, sizeof f356},
    {"lib/Native/DER.swift", f357, sizeof f357},
    {"lib/Native/Interfaces.swift", f358, sizeof f358},
    {"lib/Native/Keys.swift", f359, sizeof f359},
    {"lib/Native/Named.swift", f360, sizeof f360},
    {"lib/Native/Names.swift", f361, sizeof f361},
    {"lib/Native/Secure.swift", f362, sizeof f362},
    {"lib/Native/Shapes.swift", f363, sizeof f363},
    {"lib/Native/Sockets.swift", f364, sizeof f364},
    {"lib/Native/System.swift", f365, sizeof f365},
    {"lib/Native/Unpacker.swift", f366, sizeof f366},
    {"lib/Native/Unready.swift", f367, sizeof f367},
    {"lib/Native/Waiting.swift", f368, sizeof f368},
    {"lib/OSLog/OSLog.swift", f369, sizeof f369},
    {"lib/ObjectiveC/ObjectiveC.swift", f370, sizeof f370},
    {"lib/Observation/Observation.swift", f371, sizeof f371},
    {"lib/PackageDescription/PackageDescription.swift", f372, sizeof f372},
    {"lib/PackageDescription/Targets.swift", f373, sizeof f373},
    {"lib/Regex/Engine.swift", f374, sizeof f374},
    {"lib/Regex/Parser.swift", f375, sizeof f375},
    {"lib/Regex/Regex.swift", f376, sizeof f376},
    {"lib/Swift/Array.swift", f377, sizeof f377},
    {"lib/Swift/Codable.swift", f378, sizeof f378},
    {"lib/Swift/Collection.swift", f379, sizeof f379},
    {"lib/Swift/Concurrency.swift", f380, sizeof f380},
    {"lib/Swift/Core.swift", f381, sizeof f381},
    {"lib/Swift/Dictionary.swift", f382, sizeof f382},
    {"lib/Swift/Differences.swift", f383, sizeof f383},
    {"lib/Swift/Floats.swift", f384, sizeof f384},
    {"lib/Swift/InlineArray.swift", f385, sizeof f385},
    {"lib/Swift/Integers.swift", f386, sizeof f386},
    {"lib/Swift/KeyPath.swift", f387, sizeof f387},
    {"lib/Swift/Lazy.swift", f388, sizeof f388},
    {"lib/Swift/Memory.swift", f389, sizeof f389},
    {"lib/Swift/Numbers.swift", f390, sizeof f390},
    {"lib/Swift/Optional.swift", f391, sizeof f391},
    {"lib/Swift/Output.swift", f392, sizeof f392},
    {"lib/Swift/Pointers.swift", f393, sizeof f393},
    {"lib/Swift/Range.swift", f394, sizeof f394},
    {"lib/Swift/RangeSets.swift", f395, sizeof f395},
    {"lib/Swift/Sequence.swift", f396, sizeof f396},
    {"lib/Swift/Span.swift", f397, sizeof f397},
    {"lib/Swift/String.swift", f398, sizeof f398},
    {"lib/Swift/Unicode.swift", f399, sizeof f399},
    {"lib/Swift/Vectors.swift", f400, sizeof f400},
    {"lib/Swift/Views.swift", f401, sizeof f401},
    {"lib/Swift/Wide.swift", f402, sizeof f402},
    {"lib/Synchronization/Atomic.swift", f403, sizeof f403},
    {"lib/Synchronization/Mutex.swift", f404, sizeof f404},
    {"lib/Synchronization/Values.swift", f405, sizeof f405},
    {"lib/__C/Streams.swift", f406, sizeof f406},
    {"lib/os/os.swift", f407, sizeof f407},
    {"lib/zlib/Zlib.swift", f408, sizeof f408},
    {"modules/AVFAudio/AVFAudio.swift", f409, sizeof f409},
    {"modules/AVFoundation/AVFoundation.swift", f410, sizeof f410},
    {"modules/AVFoundation/Films.swift", f411, sizeof f411},
    {"modules/AVFoundation/Player.swift", f412, sizeof f412},
    {"modules/Accessibility/Accessibility.swift", f413, sizeof f413},
    {"modules/AudioToolbox/AudioToolbox.swift", f414, sizeof f414},
    {"modules/CoreGraphics/Color.swift", f415, sizeof f415},
    {"modules/CoreGraphics/Context.swift", f416, sizeof f416},
    {"modules/CoreGraphics/Corners.swift", f417, sizeof f417},
    {"modules/CoreGraphics/DisplayList.swift", f418, sizeof f418},
    {"modules/CoreGraphics/Image.swift", f419, sizeof f419},
    {"modules/CoreGraphics/Painter.swift", f420, sizeof f420},
    {"modules/CoreGraphics/Path.swift", f421, sizeof f421},
    {"modules/CoreGraphics/Regions.swift", f422, sizeof f422},
    {"modules/CoreMedia/CoreMedia.swift", f423, sizeof f423},
    {"modules/CoreText/CoreText.swift", f424, sizeof f424},
    {"modules/CoreText/Cut.swift", f425, sizeof f425},
    {"modules/CoreText/Drawing.swift", f426, sizeof f426},
    {"modules/CoreText/Font.swift", f427, sizeof f427},
    {"modules/CoreText/Forms.swift", f428, sizeof f428},
    {"modules/CoreText/Joined.swift", f429, sizeof f429},
    {"modules/CoreText/Letters.swift", f430, sizeof f430},
    {"modules/CoreText/Signs.swift", f431, sizeof f431},
    {"modules/CoreText/Ways.swift", f432, sizeof f432},
    {"modules/CoreTransferable/CoreTransferable.swift", f433, sizeof f433},
    {"modules/CoreVideo/CoreVideo.swift", f434, sizeof f434},
    {"modules/GameController/GameController.swift", f435, sizeof f435},
    {"modules/ImageIO/ImageIO.swift", f436, sizeof f436},
    {"modules/JavaScriptCore/Functions.swift", f437, sizeof f437},
    {"modules/JavaScriptCore/JSContext.swift", f438, sizeof f438},
    {"modules/JavaScriptCore/JSExport.swift", f439, sizeof f439},
    {"modules/JavaScriptCore/JSValue.swift", f440, sizeof f440},
    {"modules/JavaScriptCore/JSVirtualMachine.swift", f441, sizeof f441},
    {"modules/JavaScriptCore/Wire.swift", f442, sizeof f442},
    {"modules/Metal/Metal.swift", f443, sizeof f443},
    {"modules/MetalKit/MetalKit.swift", f444, sizeof f444},
    {"modules/NaturalLanguage/NaturalLanguage.swift", f445, sizeof f445},
    {"modules/Network/Connection.swift", f446, sizeof f446},
    {"modules/Network/Network.swift", f447, sizeof f447},
    {"modules/Network/TLS.swift", f448, sizeof f448},
    {"modules/Network/WebSocket.swift", f449, sizeof f449},
    {"modules/PDFKit/PDFKit.swift", f450, sizeof f450},
    {"modules/PhotosUI/Library.swift", f451, sizeof f451},
    {"modules/PhotosUI/PhotosUI.swift", f452, sizeof f452},
    {"modules/QuartzCore/Animations.swift", f453, sizeof f453},
    {"modules/QuartzCore/Drawing.swift", f454, sizeof f454},
    {"modules/QuartzCore/Layers.swift", f455, sizeof f455},
    {"modules/QuartzCore/Metal.swift", f456, sizeof f456},
    {"modules/QuartzCore/Movement.swift", f457, sizeof f457},
    {"modules/QuickLook/QuickLook.swift", f458, sizeof f458},
    {"modules/SafariServices/SafariServices.swift", f459, sizeof f459},
    {"modules/Security/Keychain.swift", f460, sizeof f460},
    {"modules/Security/Names.swift", f461, sizeof f461},
    {"modules/Security/Security.swift", f462, sizeof f462},
    {"modules/SwiftUI/Accessibility.swift", f463, sizeof f463},
    {"modules/SwiftUI/Animation.swift", f464, sizeof f464},
    {"modules/SwiftUI/Asking.swift", f465, sizeof f465},
    {"modules/SwiftUI/Bars.swift", f466, sizeof f466},
    {"modules/SwiftUI/Boxes.swift", f467, sizeof f467},
    {"modules/SwiftUI/Bridge.swift", f468, sizeof f468},
    {"modules/SwiftUI/Carrying.swift", f469, sizeof f469},
    {"modules/SwiftUI/Controls.swift", f470, sizeof f470},
    {"modules/SwiftUI/Doing.swift", f471, sizeof f471},
    {"modules/SwiftUI/Dragging.swift", f472, sizeof f472},
    {"modules/SwiftUI/Drawing.swift", f473, sizeof f473},
    {"modules/SwiftUI/Focusing.swift", f474, sizeof f474},
    {"modules/SwiftUI/Gestures.swift", f475, sizeof f475},
    {"modules/SwiftUI/Glass.swift", f476, sizeof f476},
    {"modules/SwiftUI/Graphics.swift", f477, sizeof f477},
    {"modules/SwiftUI/Host.swift", f478, sizeof f478},
    {"modules/SwiftUI/Hosted.swift", f479, sizeof f479},
    {"modules/SwiftUI/Keeping.swift", f480, sizeof f480},
    {"modules/SwiftUI/Keys.swift", f481, sizeof f481},
    {"modules/SwiftUI/Layout.swift", f482, sizeof f482},
    {"modules/SwiftUI/Lazy.swift", f483, sizeof f483},
    {"modules/SwiftUI/Letters.swift", f484, sizeof f484},
    {"modules/SwiftUI/Looks.swift", f485, sizeof f485},
    {"modules/SwiftUI/Menus.swift", f486, sizeof f486},
    {"modules/SwiftUI/Modifiers.swift", f487, sizeof f487},
    {"modules/SwiftUI/Moving.swift", f488, sizeof f488},
    {"modules/SwiftUI/Nodes.swift", f489, sizeof f489},
    {"modules/SwiftUI/Opening.swift", f490, sizeof f490},
    {"modules/SwiftUI/Phases.swift", f491, sizeof f491},
    {"modules/SwiftUI/Presenting.swift", f492, sizeof f492},
    {"modules/SwiftUI/Pressing.swift", f493, sizeof f493},
    {"modules/SwiftUI/Rows.swift", f494, sizeof f494},
    {"modules/SwiftUI/Scrolling.swift", f495, sizeof f495},
    {"modules/SwiftUI/Searching.swift", f496, sizeof f496},
    {"modules/SwiftUI/Shapes.swift", f497, sizeof f497},
    {"modules/SwiftUI/Sides.swift", f498, sizeof f498},
    {"modules/SwiftUI/Spacing.swift", f499, sizeof f499},
    {"modules/SwiftUI/Speaking.swift", f500, sizeof f500},
    {"modules/SwiftUI/Springs.swift", f501, sizeof f501},
    {"modules/SwiftUI/State.swift", f502, sizeof f502},
    {"modules/SwiftUI/Tabs.swift", f503, sizeof f503},
    {"modules/SwiftUI/Text.swift", f504, sizeof f504},
    {"modules/SwiftUI/Touching.swift", f505, sizeof f505},
    {"modules/SwiftUI/Tree.swift", f506, sizeof f506},
    {"modules/SwiftUI/Values.swift", f507, sizeof f507},
    {"modules/SwiftUI/Views.swift", f508, sizeof f508},
    {"modules/SwiftUI/Wheels.swift", f509, sizeof f509},
    {"modules/SwiftUI/Words.swift", f510, sizeof f510},
    {"modules/SystemConfiguration/Reachability.swift", f511, sizeof f511},
    {"modules/Testing/Exits.swift", f512, sizeof f512},
    {"modules/Testing/Testing.swift", f513, sizeof f513},
    {"modules/UIKit/Accessibility.swift", f514, sizeof f514},
    {"modules/UIKit/Animating.swift", f515, sizeof f515},
    {"modules/UIKit/Application.swift", f516, sizeof f516},
    {"modules/UIKit/Around.swift", f517, sizeof f517},
    {"modules/UIKit/AskedApp.swift", f518, sizeof f518},
    {"modules/UIKit/Bars.swift", f519, sizeof f519},
    {"modules/UIKit/ButtonLook.swift", f520, sizeof f520},
    {"modules/UIKit/Calendar.swift", f521, sizeof f521},
    {"modules/UIKit/Catalogue.swift", f522, sizeof f522},
    {"modules/UIKit/Cells.swift", f523, sizeof f523},
    {"modules/UIKit/Choosing.swift", f524, sizeof f524},
    {"modules/UIKit/Coasting.swift", f525, sizeof f525},
    {"modules/UIKit/Collection.swift", f526, sizeof f526},
    {"modules/UIKit/CollectionCells.swift", f527, sizeof f527},
    {"modules/UIKit/CollectionLayout.swift", f528, sizeof f528},
    {"modules/UIKit/CollectionSource.swift", f529, sizeof f529},
    {"modules/UIKit/CollectionTold.swift", f530, sizeof f530},
    {"modules/UIKit/Compositional.swift", f531, sizeof f531},
    {"modules/UIKit/Constraints.swift", f532, sizeof f532},
    {"modules/UIKit/Content.swift", f533, sizeof f533},
    {"modules/UIKit/Controllers.swift", f534, sizeof f534},
    {"modules/UIKit/Controls.swift", f535, sizeof f535},
    {"modules/UIKit/Diffable.swift", f536, sizeof f536},
    {"modules/UIKit/DragFigure.swift", f537, sizeof f537},
    {"modules/UIKit/Dragging.swift", f538, sizeof f538},
    {"modules/UIKit/Drawing.swift", f539, sizeof f539},
    {"modules/UIKit/Events.swift", f540, sizeof f540},
    {"modules/UIKit/Fingers.swift", f541, sizeof f541},
    {"modules/UIKit/FlowLayout.swift", f542, sizeof f542},
    {"modules/UIKit/Gestures.swift", f543, sizeof f543},
    {"modules/UIKit/Heights.swift", f544, sizeof f544},
    {"modules/UIKit/Interactions.swift", f545, sizeof f545},
    {"modules/UIKit/Keyboard.swift", f546, sizeof f546},
    {"modules/UIKit/LayoutSpecs.swift", f547, sizeof f547},
    {"modules/UIKit/Lines.swift", f548, sizeof f548},
    {"modules/UIKit/Looks.swift", f549, sizeof f549},
    {"modules/UIKit/Menus.swift", f550, sizeof f550},
    {"modules/UIKit/OpenApp.swift", f551, sizeof f551},
    {"modules/UIKit/Pages.swift", f552, sizeof f552},
    {"modules/UIKit/Pinching.swift", f553, sizeof f553},
    {"modules/UIKit/RowFingers.swift", f554, sizeof f554},
    {"modules/UIKit/RowMenus.swift", f555, sizeof f555},
    {"modules/UIKit/RowSide.swift", f556, sizeof f556},
    {"modules/UIKit/Scroll.swift", f557, sizeof f557},
    {"modules/UIKit/Search.swift", f558, sizeof f558},
    {"modules/UIKit/Segments.swift", f559, sizeof f559},
    {"modules/UIKit/Sheets.swift", f560, sizeof f560},
    {"modules/UIKit/Slider.swift", f561, sizeof f561},
    {"modules/UIKit/SmallControls.swift", f562, sizeof f562},
    {"modules/UIKit/Solver.swift", f563, sizeof f563},
    {"modules/UIKit/Split.swift", f564, sizeof f564},
    {"modules/UIKit/Stack.swift", f565, sizeof f565},
    {"modules/UIKit/Status.swift", f566, sizeof f566},
    {"modules/UIKit/SymbolDrawings.swift", f567, sizeof f567},
    {"modules/UIKit/SymbolSizes.swift", f568, sizeof f568},
    {"modules/UIKit/Symbols.swift", f569, sizeof f569},
    {"modules/UIKit/Table.swift", f570, sizeof f570},
    {"modules/UIKit/TableChanges.swift", f571, sizeof f571},
    {"modules/UIKit/TableTold.swift", f572, sizeof f572},
    {"modules/UIKit/Tabs.swift", f573, sizeof f573},
    {"modules/UIKit/Text.swift", f574, sizeof f574},
    {"modules/UIKit/TextDrag.swift", f575, sizeof f575},
    {"modules/UIKit/TextDrop.swift", f576, sizeof f576},
    {"modules/UIKit/TextInput.swift", f577, sizeof f577},
    {"modules/UIKit/TextScope.swift", f578, sizeof f578},
    {"modules/UIKit/Things.swift", f579, sizeof f579},
    {"modules/UIKit/Ties.swift", f580, sizeof f580},
    {"modules/UIKit/Turning.swift", f581, sizeof f581},
    {"modules/UIKit/Values.swift", f582, sizeof f582},
    {"modules/UIKit/Vectors.swift", f583, sizeof f583},
    {"modules/UIKit/View.swift", f584, sizeof f584},
    {"modules/UIKit/Wheels.swift", f585, sizeof f585},
    {"modules/UIKit/Zooming.swift", f586, sizeof f586},
    {"modules/UniformTypeIdentifiers/UTType.swift", f587, sizeof f587},
    {"modules/UserNotifications/UserNotifications.swift", f588, sizeof f588},
    {"modules/VideoToolbox/VideoToolbox.swift", f589, sizeof f589},
    {"modules/WebKit/WebKit.swift", f590, sizeof f590},
    {"modules/WebRTC/WebRTC.swift", f591, sizeof f591},
    {"modules/XCTest/Assertions.swift", f592, sizeof f592},
    {"modules/XCTest/Issues.swift", f593, sizeof f593},
    {"modules/XCTest/Measuring.swift", f594, sizeof f594},
    {"modules/XCTest/Waiting.swift", f595, sizeof f595},
    {"modules/XCTest/XCTest.swift", f596, sizeof f596},
    {"modules/XCUIAutomation/Application.swift", f597, sizeof f597},
    {"modules/XCUIAutomation/Elements.swift", f598, sizeof f598},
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
