// Written by tools/embed.py: the modules in Swift and the library of C that an app finds.
#include "c.h"
#include <string.h>

static const uint8_t f0[] = {
#embed "../../ios/lib/Builtin/Builtin.swift"
};
static const uint8_t f1[] = {
#embed "../../ios/lib/C/include/Availability.h"
};
static const uint8_t f2[] = {
#embed "../../ios/lib/C/include/AvailabilityMacros.h"
};
static const uint8_t f3[] = {
#embed "../../ios/lib/C/include/TargetConditionals.h"
};
static const uint8_t f4[] = {
#embed "../../ios/lib/C/include/_types.h"
};
static const uint8_t f5[] = {
#embed "../../ios/lib/C/include/alloca.h"
};
static const uint8_t f6[] = {
#embed "../../ios/lib/C/include/assert.h"
};
static const uint8_t f7[] = {
#embed "../../ios/lib/C/include/byteswap.h"
};
static const uint8_t f8[] = {
#embed "../../ios/lib/C/include/ctype.h"
};
static const uint8_t f9[] = {
#embed "../../ios/lib/C/include/dirent.h"
};
static const uint8_t f10[] = {
#embed "../../ios/lib/C/include/dlfcn.h"
};
static const uint8_t f11[] = {
#embed "../../ios/lib/C/include/endian.h"
};
static const uint8_t f12[] = {
#embed "../../ios/lib/C/include/errno.h"
};
static const uint8_t f13[] = {
#embed "../../ios/lib/C/include/fcntl.h"
};
static const uint8_t f14[] = {
#embed "../../ios/lib/C/include/features.h"
};
static const uint8_t f15[] = {
#embed "../../ios/lib/C/include/fenv.h"
};
static const uint8_t f16[] = {
#embed "../../ios/lib/C/include/float.h"
};
static const uint8_t f17[] = {
#embed "../../ios/lib/C/include/fts.h"
};
static const uint8_t f18[] = {
#embed "../../ios/lib/C/include/getopt.h"
};
static const uint8_t f19[] = {
#embed "../../ios/lib/C/include/grp.h"
};
static const uint8_t f20[] = {
#embed "../../ios/lib/C/include/ifaddrs.h"
};
static const uint8_t f21[] = {
#embed "../../ios/lib/C/include/inttypes.h"
};
static const uint8_t f22[] = {
#embed "../../ios/lib/C/include/iso646.h"
};
static const uint8_t f23[] = {
#embed "../../ios/lib/C/include/limits.h"
};
static const uint8_t f24[] = {
#embed "../../ios/lib/C/include/locale.h"
};
static const uint8_t f25[] = {
#embed "../../ios/lib/C/include/malloc.h"
};
static const uint8_t f26[] = {
#embed "../../ios/lib/C/include/math.h"
};
static const uint8_t f27[] = {
#embed "../../ios/lib/C/include/netdb.h"
};
static const uint8_t f28[] = {
#embed "../../ios/lib/C/include/poll.h"
};
static const uint8_t f29[] = {
#embed "../../ios/lib/C/include/pthread.h"
};
static const uint8_t f30[] = {
#embed "../../ios/lib/C/include/pwd.h"
};
static const uint8_t f31[] = {
#embed "../../ios/lib/C/include/sched.h"
};
static const uint8_t f32[] = {
#embed "../../ios/lib/C/include/setjmp.h"
};
static const uint8_t f33[] = {
#embed "../../ios/lib/C/include/signal.h"
};
static const uint8_t f34[] = {
#embed "../../ios/lib/C/include/stdalign.h"
};
static const uint8_t f35[] = {
#embed "../../ios/lib/C/include/stdarg.h"
};
static const uint8_t f36[] = {
#embed "../../ios/lib/C/include/stdatomic.h"
};
static const uint8_t f37[] = {
#embed "../../ios/lib/C/include/stdbool.h"
};
static const uint8_t f38[] = {
#embed "../../ios/lib/C/include/stddef.h"
};
static const uint8_t f39[] = {
#embed "../../ios/lib/C/include/stdint.h"
};
static const uint8_t f40[] = {
#embed "../../ios/lib/C/include/stdio.h"
};
static const uint8_t f41[] = {
#embed "../../ios/lib/C/include/stdlib.h"
};
static const uint8_t f42[] = {
#embed "../../ios/lib/C/include/stdnoreturn.h"
};
static const uint8_t f43[] = {
#embed "../../ios/lib/C/include/string.h"
};
static const uint8_t f44[] = {
#embed "../../ios/lib/C/include/strings.h"
};
static const uint8_t f45[] = {
#embed "../../ios/lib/C/include/termios.h"
};
static const uint8_t f46[] = {
#embed "../../ios/lib/C/include/time.h"
};
static const uint8_t f47[] = {
#embed "../../ios/lib/C/include/unistd.h"
};
static const uint8_t f48[] = {
#embed "../../ios/lib/C/include/util.h"
};
static const uint8_t f49[] = {
#embed "../../ios/lib/C/include/wchar.h"
};
static const uint8_t f50[] = {
#embed "../../ios/lib/C/include/wctype.h"
};
static const uint8_t f51[] = {
#embed "../../ios/lib/C/include/xlocale.h"
};
static const uint8_t f52[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonCrypto.h"
};
static const uint8_t f53[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonCryptoError.h"
};
static const uint8_t f54[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonCryptor.h"
};
static const uint8_t f55[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonDigest.h"
};
static const uint8_t f56[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonHMAC.h"
};
static const uint8_t f57[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonKeyDerivation.h"
};
static const uint8_t f58[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonRandom.h"
};
static const uint8_t f59[] = {
#embed "../../ios/lib/C/include/CommonCrypto/CommonSymmetricKeywrap.h"
};
static const uint8_t f60[] = {
#embed "../../ios/lib/C/include/arpa/inet.h"
};
static const uint8_t f61[] = {
#embed "../../ios/lib/C/include/linux/fs.h"
};
static const uint8_t f62[] = {
#embed "../../ios/lib/C/include/linux/magic.h"
};
static const uint8_t f63[] = {
#embed "../../ios/lib/C/include/linux/mptcp.h"
};
static const uint8_t f64[] = {
#embed "../../ios/lib/C/include/linux/time_types.h"
};
static const uint8_t f65[] = {
#embed "../../ios/lib/C/include/linux/types.h"
};
static const uint8_t f66[] = {
#embed "../../ios/lib/C/include/linux/udp.h"
};
static const uint8_t f67[] = {
#embed "../../ios/lib/C/include/linux/vm_sockets.h"
};
static const uint8_t f68[] = {
#embed "../../ios/lib/C/include/malloc/malloc.h"
};
static const uint8_t f69[] = {
#embed "../../ios/lib/C/include/net/if.h"
};
static const uint8_t f70[] = {
#embed "../../ios/lib/C/include/netinet/in.h"
};
static const uint8_t f71[] = {
#embed "../../ios/lib/C/include/netinet/ip.h"
};
static const uint8_t f72[] = {
#embed "../../ios/lib/C/include/netinet/tcp.h"
};
static const uint8_t f73[] = {
#embed "../../ios/lib/C/include/netinet/udp.h"
};
static const uint8_t f74[] = {
#embed "../../ios/lib/C/include/os/lock.h"
};
static const uint8_t f75[] = {
#embed "../../ios/lib/C/include/pthread/qos.h"
};
static const uint8_t f76[] = {
#embed "../../ios/lib/C/include/sys/_threads.h"
};
static const uint8_t f77[] = {
#embed "../../ios/lib/C/include/sys/cdefs.h"
};
static const uint8_t f78[] = {
#embed "../../ios/lib/C/include/sys/epoll.h"
};
static const uint8_t f79[] = {
#embed "../../ios/lib/C/include/sys/errno.h"
};
static const uint8_t f80[] = {
#embed "../../ios/lib/C/include/sys/eventfd.h"
};
static const uint8_t f81[] = {
#embed "../../ios/lib/C/include/sys/fcntl.h"
};
static const uint8_t f82[] = {
#embed "../../ios/lib/C/include/sys/file.h"
};
static const uint8_t f83[] = {
#embed "../../ios/lib/C/include/sys/filio.h"
};
static const uint8_t f84[] = {
#embed "../../ios/lib/C/include/sys/ioccom.h"
};
static const uint8_t f85[] = {
#embed "../../ios/lib/C/include/sys/ioctl.h"
};
static const uint8_t f86[] = {
#embed "../../ios/lib/C/include/sys/mman.h"
};
static const uint8_t f87[] = {
#embed "../../ios/lib/C/include/sys/mount.h"
};
static const uint8_t f88[] = {
#embed "../../ios/lib/C/include/sys/param.h"
};
static const uint8_t f89[] = {
#embed "../../ios/lib/C/include/sys/poll.h"
};
static const uint8_t f90[] = {
#embed "../../ios/lib/C/include/sys/prctl.h"
};
static const uint8_t f91[] = {
#embed "../../ios/lib/C/include/sys/qos.h"
};
static const uint8_t f92[] = {
#embed "../../ios/lib/C/include/sys/random.h"
};
static const uint8_t f93[] = {
#embed "../../ios/lib/C/include/sys/resource.h"
};
static const uint8_t f94[] = {
#embed "../../ios/lib/C/include/sys/select.h"
};
static const uint8_t f95[] = {
#embed "../../ios/lib/C/include/sys/signal.h"
};
static const uint8_t f96[] = {
#embed "../../ios/lib/C/include/sys/signalfd.h"
};
static const uint8_t f97[] = {
#embed "../../ios/lib/C/include/sys/socket.h"
};
static const uint8_t f98[] = {
#embed "../../ios/lib/C/include/sys/sockio.h"
};
static const uint8_t f99[] = {
#embed "../../ios/lib/C/include/sys/stat.h"
};
static const uint8_t f100[] = {
#embed "../../ios/lib/C/include/sys/statfs.h"
};
static const uint8_t f101[] = {
#embed "../../ios/lib/C/include/sys/statvfs.h"
};
static const uint8_t f102[] = {
#embed "../../ios/lib/C/include/sys/syscall.h"
};
static const uint8_t f103[] = {
#embed "../../ios/lib/C/include/sys/sysinfo.h"
};
static const uint8_t f104[] = {
#embed "../../ios/lib/C/include/sys/syslimits.h"
};
static const uint8_t f105[] = {
#embed "../../ios/lib/C/include/sys/termios.h"
};
static const uint8_t f106[] = {
#embed "../../ios/lib/C/include/sys/time.h"
};
static const uint8_t f107[] = {
#embed "../../ios/lib/C/include/sys/timerfd.h"
};
static const uint8_t f108[] = {
#embed "../../ios/lib/C/include/sys/ttycom.h"
};
static const uint8_t f109[] = {
#embed "../../ios/lib/C/include/sys/types.h"
};
static const uint8_t f110[] = {
#embed "../../ios/lib/C/include/sys/uio.h"
};
static const uint8_t f111[] = {
#embed "../../ios/lib/C/include/sys/un.h"
};
static const uint8_t f112[] = {
#embed "../../ios/lib/C/include/sys/utsname.h"
};
static const uint8_t f113[] = {
#embed "../../ios/lib/C/include/sys/vfs.h"
};
static const uint8_t f114[] = {
#embed "../../ios/lib/C/include/sys/wait.h"
};
static const uint8_t f115[] = {
#embed "../../ios/lib/C/include/sys/xattr.h"
};
static const uint8_t f116[] = {
#embed "../../ios/lib/C/src/crypto.c"
};
static const uint8_t f117[] = {
#embed "../../ios/lib/C/src/ctype.c"
};
static const uint8_t f118[] = {
#embed "../../ios/lib/C/src/file.h"
};
static const uint8_t f119[] = {
#embed "../../ios/lib/C/src/format.c"
};
static const uint8_t f120[] = {
#embed "../../ios/lib/C/src/fts.c"
};
static const uint8_t f121[] = {
#embed "../../ios/lib/C/src/kernel.c"
};
static const uint8_t f122[] = {
#embed "../../ios/lib/C/src/kernel.h"
};
static const uint8_t f123[] = {
#embed "../../ios/lib/C/src/math.c"
};
static const uint8_t f124[] = {
#embed "../../ios/lib/C/src/memory.c"
};
static const uint8_t f125[] = {
#embed "../../ios/lib/C/src/native.h"
};
static const uint8_t f126[] = {
#embed "../../ios/lib/C/src/number.c"
};
static const uint8_t f127[] = {
#embed "../../ios/lib/C/src/signal.c"
};
static const uint8_t f128[] = {
#embed "../../ios/lib/C/src/socket.c"
};
static const uint8_t f129[] = {
#embed "../../ios/lib/C/src/start.c"
};
static const uint8_t f130[] = {
#embed "../../ios/lib/C/src/stdio.c"
};
static const uint8_t f131[] = {
#embed "../../ios/lib/C/src/string.c"
};
static const uint8_t f132[] = {
#embed "../../ios/lib/C/src/system.c"
};
static const uint8_t f133[] = {
#embed "../../ios/lib/C/src/thread.c"
};
static const uint8_t f134[] = {
#embed "../../ios/lib/C/src/time.c"
};
static const uint8_t f135[] = {
#embed "../../ios/lib/C/src/wchar.c"
};
static const uint8_t f136[] = {
#embed "../../ios/lib/C/src/wide.c"
};
static const uint8_t f137[] = {
#embed "../../ios/lib/CNIODarwin/CNIODarwin.swift"
};
static const uint8_t f138[] = {
#embed "../../ios/lib/CNIOPosix/CNIOPosix.swift"
};
static const uint8_t f139[] = {
#embed "../../ios/lib/Combine/Combine.swift"
};
static const uint8_t f140[] = {
#embed "../../ios/lib/CommonCrypto/CommonCrypto.swift"
};
static const uint8_t f141[] = {
#embed "../../ios/lib/Crypto/Crypto.swift"
};
static const uint8_t f142[] = {
#embed "../../ios/lib/CryptoKit/Ciphers.swift"
};
static const uint8_t f143[] = {
#embed "../../ios/lib/CryptoKit/Curves.swift"
};
static const uint8_t f144[] = {
#embed "../../ios/lib/CryptoKit/Enclave.swift"
};
static const uint8_t f145[] = {
#embed "../../ios/lib/CryptoKit/HPKE.swift"
};
static const uint8_t f146[] = {
#embed "../../ios/lib/CryptoKit/Hashes.swift"
};
static const uint8_t f147[] = {
#embed "../../ios/lib/Darwin/Apple.swift"
};
static const uint8_t f148[] = {
#embed "../../ios/lib/Darwin/Constants.swift"
};
static const uint8_t f149[] = {
#embed "../../ios/lib/Darwin/Darwin.swift"
};
static const uint8_t f150[] = {
#embed "../../ios/lib/Darwin/Errors.swift"
};
static const uint8_t f151[] = {
#embed "../../ios/lib/Darwin/Events.swift"
};
static const uint8_t f152[] = {
#embed "../../ios/lib/Darwin/Files.swift"
};
static const uint8_t f153[] = {
#embed "../../ios/lib/Darwin/Folders.swift"
};
static const uint8_t f154[] = {
#embed "../../ios/lib/Darwin/Memory.swift"
};
static const uint8_t f155[] = {
#embed "../../ios/lib/Darwin/Messages.swift"
};
static const uint8_t f156[] = {
#embed "../../ios/lib/Darwin/Numbers.swift"
};
static const uint8_t f157[] = {
#embed "../../ios/lib/Darwin/Options.swift"
};
static const uint8_t f158[] = {
#embed "../../ios/lib/Darwin/Sockets.swift"
};
static const uint8_t f159[] = {
#embed "../../ios/lib/Darwin/Texts.swift"
};
static const uint8_t f160[] = {
#embed "../../ios/lib/Darwin/Threads.swift"
};
static const uint8_t f161[] = {
#embed "../../ios/lib/Darwin/Time.swift"
};
static const uint8_t f162[] = {
#embed "../../ios/lib/Darwin/Types.swift"
};
static const uint8_t f163[] = {
#embed "../../ios/lib/Dispatch/Data.swift"
};
static const uint8_t f164[] = {
#embed "../../ios/lib/Dispatch/Queue.swift"
};
static const uint8_t f165[] = {
#embed "../../ios/lib/Dispatch/Time.swift"
};
static const uint8_t f166[] = {
#embed "../../ios/lib/Foundation/AccessControl.swift"
};
static const uint8_t f167[] = {
#embed "../../ios/lib/Foundation/AsyncText.swift"
};
static const uint8_t f168[] = {
#embed "../../ios/lib/Foundation/AttributedString.swift"
};
static const uint8_t f169[] = {
#embed "../../ios/lib/Foundation/Bridge.swift"
};
static const uint8_t f170[] = {
#embed "../../ios/lib/Foundation/Bundle.swift"
};
static const uint8_t f171[] = {
#embed "../../ios/lib/Foundation/Calendar.swift"
};
static const uint8_t f172[] = {
#embed "../../ios/lib/Foundation/CalendarSearch.swift"
};
static const uint8_t f173[] = {
#embed "../../ios/lib/Foundation/CharacterSet.swift"
};
static const uint8_t f174[] = {
#embed "../../ios/lib/Foundation/Coder.swift"
};
static const uint8_t f175[] = {
#embed "../../ios/lib/Foundation/Collections.swift"
};
static const uint8_t f176[] = {
#embed "../../ios/lib/Foundation/Connections.swift"
};
static const uint8_t f177[] = {
#embed "../../ios/lib/Foundation/CoreFoundation.swift"
};
static const uint8_t f178[] = {
#embed "../../ios/lib/Foundation/Credentials.swift"
};
static const uint8_t f179[] = {
#embed "../../ios/lib/Foundation/Data.swift"
};
static const uint8_t f180[] = {
#embed "../../ios/lib/Foundation/Date.swift"
};
static const uint8_t f181[] = {
#embed "../../ios/lib/Foundation/DateComponentsFormatter.swift"
};
static const uint8_t f182[] = {
#embed "../../ios/lib/Foundation/DateFormatter.swift"
};
static const uint8_t f183[] = {
#embed "../../ios/lib/Foundation/DatePattern.swift"
};
static const uint8_t f184[] = {
#embed "../../ios/lib/Foundation/DateStyle.swift"
};
static const uint8_t f185[] = {
#embed "../../ios/lib/Foundation/Decimal.swift"
};
static const uint8_t f186[] = {
#embed "../../ios/lib/Foundation/DispatchData.swift"
};
static const uint8_t f187[] = {
#embed "../../ios/lib/Foundation/ErrorCodes.swift"
};
static const uint8_t f188[] = {
#embed "../../ios/lib/Foundation/Errors.swift"
};
static const uint8_t f189[] = {
#embed "../../ios/lib/Foundation/Export.swift"
};
static const uint8_t f190[] = {
#embed "../../ios/lib/Foundation/FileManager.swift"
};
static const uint8_t f191[] = {
#embed "../../ios/lib/Foundation/Files.swift"
};
static const uint8_t f192[] = {
#embed "../../ios/lib/Foundation/FormatStyle.swift"
};
static const uint8_t f193[] = {
#embed "../../ios/lib/Foundation/Geometry.swift"
};
static const uint8_t f194[] = {
#embed "../../ios/lib/Foundation/HTTP2.swift"
};
static const uint8_t f195[] = {
#embed "../../ios/lib/Foundation/JSONCoders.swift"
};
static const uint8_t f196[] = {
#embed "../../ios/lib/Foundation/JSONText.swift"
};
static const uint8_t f197[] = {
#embed "../../ios/lib/Foundation/Kinds.swift"
};
static const uint8_t f198[] = {
#embed "../../ios/lib/Foundation/Loading.swift"
};
static const uint8_t f199[] = {
#embed "../../ios/lib/Foundation/Locale.swift"
};
static const uint8_t f200[] = {
#embed "../../ios/lib/Foundation/LocaleNames.swift"
};
static const uint8_t f201[] = {
#embed "../../ios/lib/Foundation/LocaleTables.swift"
};
static const uint8_t f202[] = {
#embed "../../ios/lib/Foundation/Markdown.swift"
};
static const uint8_t f203[] = {
#embed "../../ios/lib/Foundation/Measurement.swift"
};
static const uint8_t f204[] = {
#embed "../../ios/lib/Foundation/NSAttributedString.swift"
};
static const uint8_t f205[] = {
#embed "../../ios/lib/Foundation/NSString.swift"
};
static const uint8_t f206[] = {
#embed "../../ios/lib/Foundation/Notifications.swift"
};
static const uint8_t f207[] = {
#embed "../../ios/lib/Foundation/NumberFormatter.swift"
};
static const uint8_t f208[] = {
#embed "../../ios/lib/Foundation/NumberText.swift"
};
static const uint8_t f209[] = {
#embed "../../ios/lib/Foundation/Objects.swift"
};
static const uint8_t f210[] = {
#embed "../../ios/lib/Foundation/Operation.swift"
};
static const uint8_t f211[] = {
#embed "../../ios/lib/Foundation/Paths.swift"
};
static const uint8_t f212[] = {
#embed "../../ios/lib/Foundation/Process.swift"
};
static const uint8_t f213[] = {
#embed "../../ios/lib/Foundation/Progress.swift"
};
static const uint8_t f214[] = {
#embed "../../ios/lib/Foundation/PropertyList.swift"
};
static const uint8_t f215[] = {
#embed "../../ios/lib/Foundation/PropertyListCoders.swift"
};
static const uint8_t f216[] = {
#embed "../../ios/lib/Foundation/Ranges.swift"
};
static const uint8_t f217[] = {
#embed "../../ios/lib/Foundation/RegularExpression.swift"
};
static const uint8_t f218[] = {
#embed "../../ios/lib/Foundation/Requests.swift"
};
static const uint8_t f219[] = {
#embed "../../ios/lib/Foundation/RunLoop.swift"
};
static const uint8_t f220[] = {
#embed "../../ios/lib/Foundation/Runtime.swift"
};
static const uint8_t f221[] = {
#embed "../../ios/lib/Foundation/Scanner.swift"
};
static const uint8_t f222[] = {
#embed "../../ios/lib/Foundation/SecKeys.swift"
};
static const uint8_t f223[] = {
#embed "../../ios/lib/Foundation/SecTexts.swift"
};
static const uint8_t f224[] = {
#embed "../../ios/lib/Foundation/Sharing.swift"
};
static const uint8_t f225[] = {
#embed "../../ios/lib/Foundation/Sockets.swift"
};
static const uint8_t f226[] = {
#embed "../../ios/lib/Foundation/Streams.swift"
};
static const uint8_t f227[] = {
#embed "../../ios/lib/Foundation/StringEncoding.swift"
};
static const uint8_t f228[] = {
#embed "../../ios/lib/Foundation/StringFormat.swift"
};
static const uint8_t f229[] = {
#embed "../../ios/lib/Foundation/StringMore.swift"
};
static const uint8_t f230[] = {
#embed "../../ios/lib/Foundation/StringSearch.swift"
};
static const uint8_t f231[] = {
#embed "../../ios/lib/Foundation/Thread.swift"
};
static const uint8_t f232[] = {
#embed "../../ios/lib/Foundation/TimeZone.swift"
};
static const uint8_t f233[] = {
#embed "../../ios/lib/Foundation/Trust.swift"
};
static const uint8_t f234[] = {
#embed "../../ios/lib/Foundation/URL.swift"
};
static const uint8_t f235[] = {
#embed "../../ios/lib/Foundation/URLCache.swift"
};
static const uint8_t f236[] = {
#embed "../../ios/lib/Foundation/URLParts.swift"
};
static const uint8_t f237[] = {
#embed "../../ios/lib/Foundation/URLProtocol.swift"
};
static const uint8_t f238[] = {
#embed "../../ios/lib/Foundation/URLResource.swift"
};
static const uint8_t f239[] = {
#embed "../../ios/lib/Foundation/URLSession.swift"
};
static const uint8_t f240[] = {
#embed "../../ios/lib/Foundation/UUID.swift"
};
static const uint8_t f241[] = {
#embed "../../ios/lib/Foundation/UserDefaults.swift"
};
static const uint8_t f242[] = {
#embed "../../ios/lib/Native/Crypt.swift"
};
static const uint8_t f243[] = {
#embed "../../ios/lib/Native/DER.swift"
};
static const uint8_t f244[] = {
#embed "../../ios/lib/Native/Interfaces.swift"
};
static const uint8_t f245[] = {
#embed "../../ios/lib/Native/Keys.swift"
};
static const uint8_t f246[] = {
#embed "../../ios/lib/Native/Named.swift"
};
static const uint8_t f247[] = {
#embed "../../ios/lib/Native/Names.swift"
};
static const uint8_t f248[] = {
#embed "../../ios/lib/Native/Secure.swift"
};
static const uint8_t f249[] = {
#embed "../../ios/lib/Native/Shapes.swift"
};
static const uint8_t f250[] = {
#embed "../../ios/lib/Native/Sockets.swift"
};
static const uint8_t f251[] = {
#embed "../../ios/lib/Native/System.swift"
};
static const uint8_t f252[] = {
#embed "../../ios/lib/Native/Unpacker.swift"
};
static const uint8_t f253[] = {
#embed "../../ios/lib/Native/Unready.swift"
};
static const uint8_t f254[] = {
#embed "../../ios/lib/Native/Waiting.swift"
};
static const uint8_t f255[] = {
#embed "../../ios/lib/OSLog/OSLog.swift"
};
static const uint8_t f256[] = {
#embed "../../ios/lib/Observation/Observation.swift"
};
static const uint8_t f257[] = {
#embed "../../ios/lib/PackageDescription/PackageDescription.swift"
};
static const uint8_t f258[] = {
#embed "../../ios/lib/PackageDescription/Targets.swift"
};
static const uint8_t f259[] = {
#embed "../../ios/lib/Regex/Engine.swift"
};
static const uint8_t f260[] = {
#embed "../../ios/lib/Regex/Parser.swift"
};
static const uint8_t f261[] = {
#embed "../../ios/lib/Regex/Regex.swift"
};
static const uint8_t f262[] = {
#embed "../../ios/lib/Swift/Array.swift"
};
static const uint8_t f263[] = {
#embed "../../ios/lib/Swift/Codable.swift"
};
static const uint8_t f264[] = {
#embed "../../ios/lib/Swift/Collection.swift"
};
static const uint8_t f265[] = {
#embed "../../ios/lib/Swift/Concurrency.swift"
};
static const uint8_t f266[] = {
#embed "../../ios/lib/Swift/Core.swift"
};
static const uint8_t f267[] = {
#embed "../../ios/lib/Swift/Dictionary.swift"
};
static const uint8_t f268[] = {
#embed "../../ios/lib/Swift/Floats.swift"
};
static const uint8_t f269[] = {
#embed "../../ios/lib/Swift/Integers.swift"
};
static const uint8_t f270[] = {
#embed "../../ios/lib/Swift/KeyPath.swift"
};
static const uint8_t f271[] = {
#embed "../../ios/lib/Swift/Memory.swift"
};
static const uint8_t f272[] = {
#embed "../../ios/lib/Swift/Numbers.swift"
};
static const uint8_t f273[] = {
#embed "../../ios/lib/Swift/Optional.swift"
};
static const uint8_t f274[] = {
#embed "../../ios/lib/Swift/Output.swift"
};
static const uint8_t f275[] = {
#embed "../../ios/lib/Swift/Pointers.swift"
};
static const uint8_t f276[] = {
#embed "../../ios/lib/Swift/Range.swift"
};
static const uint8_t f277[] = {
#embed "../../ios/lib/Swift/Sequence.swift"
};
static const uint8_t f278[] = {
#embed "../../ios/lib/Swift/Span.swift"
};
static const uint8_t f279[] = {
#embed "../../ios/lib/Swift/String.swift"
};
static const uint8_t f280[] = {
#embed "../../ios/lib/Swift/Vectors.swift"
};
static const uint8_t f281[] = {
#embed "../../ios/lib/Swift/Wide.swift"
};
static const uint8_t f282[] = {
#embed "../../ios/lib/os/os.swift"
};
static const uint8_t f283[] = {
#embed "../../ios/lib/zlib/Zlib.swift"
};
static const uint8_t f284[] = {
#embed "../../ios/modules/AVFAudio/AVFAudio.swift"
};
static const uint8_t f285[] = {
#embed "../../ios/modules/AVFoundation/AVFoundation.swift"
};
static const uint8_t f286[] = {
#embed "../../ios/modules/AVFoundation/Films.swift"
};
static const uint8_t f287[] = {
#embed "../../ios/modules/AVFoundation/Player.swift"
};
static const uint8_t f288[] = {
#embed "../../ios/modules/Accessibility/Accessibility.swift"
};
static const uint8_t f289[] = {
#embed "../../ios/modules/AudioToolbox/AudioToolbox.swift"
};
static const uint8_t f290[] = {
#embed "../../ios/modules/CoreGraphics/Color.swift"
};
static const uint8_t f291[] = {
#embed "../../ios/modules/CoreGraphics/Context.swift"
};
static const uint8_t f292[] = {
#embed "../../ios/modules/CoreGraphics/Corners.swift"
};
static const uint8_t f293[] = {
#embed "../../ios/modules/CoreGraphics/DisplayList.swift"
};
static const uint8_t f294[] = {
#embed "../../ios/modules/CoreGraphics/Image.swift"
};
static const uint8_t f295[] = {
#embed "../../ios/modules/CoreGraphics/Painter.swift"
};
static const uint8_t f296[] = {
#embed "../../ios/modules/CoreGraphics/Path.swift"
};
static const uint8_t f297[] = {
#embed "../../ios/modules/CoreGraphics/Regions.swift"
};
static const uint8_t f298[] = {
#embed "../../ios/modules/CoreMedia/CoreMedia.swift"
};
static const uint8_t f299[] = {
#embed "../../ios/modules/CoreText/CoreText.swift"
};
static const uint8_t f300[] = {
#embed "../../ios/modules/CoreText/Cut.swift"
};
static const uint8_t f301[] = {
#embed "../../ios/modules/CoreText/Drawing.swift"
};
static const uint8_t f302[] = {
#embed "../../ios/modules/CoreText/Font.swift"
};
static const uint8_t f303[] = {
#embed "../../ios/modules/CoreText/Joined.swift"
};
static const uint8_t f304[] = {
#embed "../../ios/modules/CoreText/Letters.swift"
};
static const uint8_t f305[] = {
#embed "../../ios/modules/CoreText/Signs.swift"
};
static const uint8_t f306[] = {
#embed "../../ios/modules/CoreVideo/CoreVideo.swift"
};
static const uint8_t f307[] = {
#embed "../../ios/modules/GameController/GameController.swift"
};
static const uint8_t f308[] = {
#embed "../../ios/modules/ImageIO/ImageIO.swift"
};
static const uint8_t f309[] = {
#embed "../../ios/modules/JavaScriptCore/Functions.swift"
};
static const uint8_t f310[] = {
#embed "../../ios/modules/JavaScriptCore/JSContext.swift"
};
static const uint8_t f311[] = {
#embed "../../ios/modules/JavaScriptCore/JSExport.swift"
};
static const uint8_t f312[] = {
#embed "../../ios/modules/JavaScriptCore/JSValue.swift"
};
static const uint8_t f313[] = {
#embed "../../ios/modules/JavaScriptCore/JSVirtualMachine.swift"
};
static const uint8_t f314[] = {
#embed "../../ios/modules/JavaScriptCore/Wire.swift"
};
static const uint8_t f315[] = {
#embed "../../ios/modules/Metal/Metal.swift"
};
static const uint8_t f316[] = {
#embed "../../ios/modules/MetalKit/MetalKit.swift"
};
static const uint8_t f317[] = {
#embed "../../ios/modules/NaturalLanguage/NaturalLanguage.swift"
};
static const uint8_t f318[] = {
#embed "../../ios/modules/Network/Connection.swift"
};
static const uint8_t f319[] = {
#embed "../../ios/modules/Network/Network.swift"
};
static const uint8_t f320[] = {
#embed "../../ios/modules/Network/TLS.swift"
};
static const uint8_t f321[] = {
#embed "../../ios/modules/Network/WebSocket.swift"
};
static const uint8_t f322[] = {
#embed "../../ios/modules/PDFKit/PDFKit.swift"
};
static const uint8_t f323[] = {
#embed "../../ios/modules/PhotosUI/PhotosUI.swift"
};
static const uint8_t f324[] = {
#embed "../../ios/modules/QuartzCore/Animations.swift"
};
static const uint8_t f325[] = {
#embed "../../ios/modules/QuartzCore/Drawing.swift"
};
static const uint8_t f326[] = {
#embed "../../ios/modules/QuartzCore/Layers.swift"
};
static const uint8_t f327[] = {
#embed "../../ios/modules/QuartzCore/Metal.swift"
};
static const uint8_t f328[] = {
#embed "../../ios/modules/QuartzCore/Movement.swift"
};
static const uint8_t f329[] = {
#embed "../../ios/modules/QuickLook/QuickLook.swift"
};
static const uint8_t f330[] = {
#embed "../../ios/modules/SafariServices/SafariServices.swift"
};
static const uint8_t f331[] = {
#embed "../../ios/modules/Security/Keychain.swift"
};
static const uint8_t f332[] = {
#embed "../../ios/modules/Security/Names.swift"
};
static const uint8_t f333[] = {
#embed "../../ios/modules/Security/Security.swift"
};
static const uint8_t f334[] = {
#embed "../../ios/modules/SwiftUI/Accessibility.swift"
};
static const uint8_t f335[] = {
#embed "../../ios/modules/SwiftUI/Animation.swift"
};
static const uint8_t f336[] = {
#embed "../../ios/modules/SwiftUI/Bars.swift"
};
static const uint8_t f337[] = {
#embed "../../ios/modules/SwiftUI/Boxes.swift"
};
static const uint8_t f338[] = {
#embed "../../ios/modules/SwiftUI/Bridge.swift"
};
static const uint8_t f339[] = {
#embed "../../ios/modules/SwiftUI/Carrying.swift"
};
static const uint8_t f340[] = {
#embed "../../ios/modules/SwiftUI/Controls.swift"
};
static const uint8_t f341[] = {
#embed "../../ios/modules/SwiftUI/Doing.swift"
};
static const uint8_t f342[] = {
#embed "../../ios/modules/SwiftUI/Drawing.swift"
};
static const uint8_t f343[] = {
#embed "../../ios/modules/SwiftUI/Gestures.swift"
};
static const uint8_t f344[] = {
#embed "../../ios/modules/SwiftUI/Glass.swift"
};
static const uint8_t f345[] = {
#embed "../../ios/modules/SwiftUI/Graphics.swift"
};
static const uint8_t f346[] = {
#embed "../../ios/modules/SwiftUI/Host.swift"
};
static const uint8_t f347[] = {
#embed "../../ios/modules/SwiftUI/Hosted.swift"
};
static const uint8_t f348[] = {
#embed "../../ios/modules/SwiftUI/Keys.swift"
};
static const uint8_t f349[] = {
#embed "../../ios/modules/SwiftUI/Layout.swift"
};
static const uint8_t f350[] = {
#embed "../../ios/modules/SwiftUI/Lazy.swift"
};
static const uint8_t f351[] = {
#embed "../../ios/modules/SwiftUI/Letters.swift"
};
static const uint8_t f352[] = {
#embed "../../ios/modules/SwiftUI/Looks.swift"
};
static const uint8_t f353[] = {
#embed "../../ios/modules/SwiftUI/Menus.swift"
};
static const uint8_t f354[] = {
#embed "../../ios/modules/SwiftUI/Modifiers.swift"
};
static const uint8_t f355[] = {
#embed "../../ios/modules/SwiftUI/Moving.swift"
};
static const uint8_t f356[] = {
#embed "../../ios/modules/SwiftUI/Nodes.swift"
};
static const uint8_t f357[] = {
#embed "../../ios/modules/SwiftUI/Opening.swift"
};
static const uint8_t f358[] = {
#embed "../../ios/modules/SwiftUI/Phases.swift"
};
static const uint8_t f359[] = {
#embed "../../ios/modules/SwiftUI/Presenting.swift"
};
static const uint8_t f360[] = {
#embed "../../ios/modules/SwiftUI/Pressing.swift"
};
static const uint8_t f361[] = {
#embed "../../ios/modules/SwiftUI/Rows.swift"
};
static const uint8_t f362[] = {
#embed "../../ios/modules/SwiftUI/Scrolling.swift"
};
static const uint8_t f363[] = {
#embed "../../ios/modules/SwiftUI/Searching.swift"
};
static const uint8_t f364[] = {
#embed "../../ios/modules/SwiftUI/Shapes.swift"
};
static const uint8_t f365[] = {
#embed "../../ios/modules/SwiftUI/Sides.swift"
};
static const uint8_t f366[] = {
#embed "../../ios/modules/SwiftUI/Spacing.swift"
};
static const uint8_t f367[] = {
#embed "../../ios/modules/SwiftUI/Speaking.swift"
};
static const uint8_t f368[] = {
#embed "../../ios/modules/SwiftUI/Springs.swift"
};
static const uint8_t f369[] = {
#embed "../../ios/modules/SwiftUI/State.swift"
};
static const uint8_t f370[] = {
#embed "../../ios/modules/SwiftUI/Tabs.swift"
};
static const uint8_t f371[] = {
#embed "../../ios/modules/SwiftUI/Text.swift"
};
static const uint8_t f372[] = {
#embed "../../ios/modules/SwiftUI/Touching.swift"
};
static const uint8_t f373[] = {
#embed "../../ios/modules/SwiftUI/Tree.swift"
};
static const uint8_t f374[] = {
#embed "../../ios/modules/SwiftUI/Values.swift"
};
static const uint8_t f375[] = {
#embed "../../ios/modules/SwiftUI/Views.swift"
};
static const uint8_t f376[] = {
#embed "../../ios/modules/SwiftUI/Wheels.swift"
};
static const uint8_t f377[] = {
#embed "../../ios/modules/SwiftUI/Words.swift"
};
static const uint8_t f378[] = {
#embed "../../ios/modules/Testing/Testing.swift"
};
static const uint8_t f379[] = {
#embed "../../ios/modules/UIKit/Accessibility.swift"
};
static const uint8_t f380[] = {
#embed "../../ios/modules/UIKit/Animating.swift"
};
static const uint8_t f381[] = {
#embed "../../ios/modules/UIKit/Application.swift"
};
static const uint8_t f382[] = {
#embed "../../ios/modules/UIKit/Around.swift"
};
static const uint8_t f383[] = {
#embed "../../ios/modules/UIKit/Bars.swift"
};
static const uint8_t f384[] = {
#embed "../../ios/modules/UIKit/Calendar.swift"
};
static const uint8_t f385[] = {
#embed "../../ios/modules/UIKit/Choosing.swift"
};
static const uint8_t f386[] = {
#embed "../../ios/modules/UIKit/Coasting.swift"
};
static const uint8_t f387[] = {
#embed "../../ios/modules/UIKit/Constraints.swift"
};
static const uint8_t f388[] = {
#embed "../../ios/modules/UIKit/Controllers.swift"
};
static const uint8_t f389[] = {
#embed "../../ios/modules/UIKit/Controls.swift"
};
static const uint8_t f390[] = {
#embed "../../ios/modules/UIKit/Drawing.swift"
};
static const uint8_t f391[] = {
#embed "../../ios/modules/UIKit/Events.swift"
};
static const uint8_t f392[] = {
#embed "../../ios/modules/UIKit/Fingers.swift"
};
static const uint8_t f393[] = {
#embed "../../ios/modules/UIKit/Gestures.swift"
};
static const uint8_t f394[] = {
#embed "../../ios/modules/UIKit/Interactions.swift"
};
static const uint8_t f395[] = {
#embed "../../ios/modules/UIKit/Keyboard.swift"
};
static const uint8_t f396[] = {
#embed "../../ios/modules/UIKit/Lines.swift"
};
static const uint8_t f397[] = {
#embed "../../ios/modules/UIKit/Looks.swift"
};
static const uint8_t f398[] = {
#embed "../../ios/modules/UIKit/Menus.swift"
};
static const uint8_t f399[] = {
#embed "../../ios/modules/UIKit/Scroll.swift"
};
static const uint8_t f400[] = {
#embed "../../ios/modules/UIKit/Sheets.swift"
};
static const uint8_t f401[] = {
#embed "../../ios/modules/UIKit/Status.swift"
};
static const uint8_t f402[] = {
#embed "../../ios/modules/UIKit/SymbolDrawings.swift"
};
static const uint8_t f403[] = {
#embed "../../ios/modules/UIKit/SymbolSizes.swift"
};
static const uint8_t f404[] = {
#embed "../../ios/modules/UIKit/Symbols.swift"
};
static const uint8_t f405[] = {
#embed "../../ios/modules/UIKit/Text.swift"
};
static const uint8_t f406[] = {
#embed "../../ios/modules/UIKit/TextInput.swift"
};
static const uint8_t f407[] = {
#embed "../../ios/modules/UIKit/Values.swift"
};
static const uint8_t f408[] = {
#embed "../../ios/modules/UIKit/View.swift"
};
static const uint8_t f409[] = {
#embed "../../ios/modules/UIKit/Wheels.swift"
};
static const uint8_t f410[] = {
#embed "../../ios/modules/UniformTypeIdentifiers/UTType.swift"
};
static const uint8_t f411[] = {
#embed "../../ios/modules/UserNotifications/UserNotifications.swift"
};
static const uint8_t f412[] = {
#embed "../../ios/modules/VideoToolbox/VideoToolbox.swift"
};
static const uint8_t f413[] = {
#embed "../../ios/modules/WebKit/WebKit.swift"
};
static const uint8_t f414[] = {
#embed "../../ios/modules/WebRTC/WebRTC.swift"
};
static const uint8_t f415[] = {
#embed "../../ios/modules/XCTest/Assertions.swift"
};
static const uint8_t f416[] = {
#embed "../../ios/modules/XCTest/XCTest.swift"
};

static const struct {
  const char *name;
  const uint8_t *text;
  size_t length;
} files[] = {
    {"lib/Builtin/Builtin.swift", f0, sizeof f0},
    {"lib/C/include/Availability.h", f1, sizeof f1},
    {"lib/C/include/AvailabilityMacros.h", f2, sizeof f2},
    {"lib/C/include/TargetConditionals.h", f3, sizeof f3},
    {"lib/C/include/_types.h", f4, sizeof f4},
    {"lib/C/include/alloca.h", f5, sizeof f5},
    {"lib/C/include/assert.h", f6, sizeof f6},
    {"lib/C/include/byteswap.h", f7, sizeof f7},
    {"lib/C/include/ctype.h", f8, sizeof f8},
    {"lib/C/include/dirent.h", f9, sizeof f9},
    {"lib/C/include/dlfcn.h", f10, sizeof f10},
    {"lib/C/include/endian.h", f11, sizeof f11},
    {"lib/C/include/errno.h", f12, sizeof f12},
    {"lib/C/include/fcntl.h", f13, sizeof f13},
    {"lib/C/include/features.h", f14, sizeof f14},
    {"lib/C/include/fenv.h", f15, sizeof f15},
    {"lib/C/include/float.h", f16, sizeof f16},
    {"lib/C/include/fts.h", f17, sizeof f17},
    {"lib/C/include/getopt.h", f18, sizeof f18},
    {"lib/C/include/grp.h", f19, sizeof f19},
    {"lib/C/include/ifaddrs.h", f20, sizeof f20},
    {"lib/C/include/inttypes.h", f21, sizeof f21},
    {"lib/C/include/iso646.h", f22, sizeof f22},
    {"lib/C/include/limits.h", f23, sizeof f23},
    {"lib/C/include/locale.h", f24, sizeof f24},
    {"lib/C/include/malloc.h", f25, sizeof f25},
    {"lib/C/include/math.h", f26, sizeof f26},
    {"lib/C/include/netdb.h", f27, sizeof f27},
    {"lib/C/include/poll.h", f28, sizeof f28},
    {"lib/C/include/pthread.h", f29, sizeof f29},
    {"lib/C/include/pwd.h", f30, sizeof f30},
    {"lib/C/include/sched.h", f31, sizeof f31},
    {"lib/C/include/setjmp.h", f32, sizeof f32},
    {"lib/C/include/signal.h", f33, sizeof f33},
    {"lib/C/include/stdalign.h", f34, sizeof f34},
    {"lib/C/include/stdarg.h", f35, sizeof f35},
    {"lib/C/include/stdatomic.h", f36, sizeof f36},
    {"lib/C/include/stdbool.h", f37, sizeof f37},
    {"lib/C/include/stddef.h", f38, sizeof f38},
    {"lib/C/include/stdint.h", f39, sizeof f39},
    {"lib/C/include/stdio.h", f40, sizeof f40},
    {"lib/C/include/stdlib.h", f41, sizeof f41},
    {"lib/C/include/stdnoreturn.h", f42, sizeof f42},
    {"lib/C/include/string.h", f43, sizeof f43},
    {"lib/C/include/strings.h", f44, sizeof f44},
    {"lib/C/include/termios.h", f45, sizeof f45},
    {"lib/C/include/time.h", f46, sizeof f46},
    {"lib/C/include/unistd.h", f47, sizeof f47},
    {"lib/C/include/util.h", f48, sizeof f48},
    {"lib/C/include/wchar.h", f49, sizeof f49},
    {"lib/C/include/wctype.h", f50, sizeof f50},
    {"lib/C/include/xlocale.h", f51, sizeof f51},
    {"lib/C/include/CommonCrypto/CommonCrypto.h", f52, sizeof f52},
    {"lib/C/include/CommonCrypto/CommonCryptoError.h", f53, sizeof f53},
    {"lib/C/include/CommonCrypto/CommonCryptor.h", f54, sizeof f54},
    {"lib/C/include/CommonCrypto/CommonDigest.h", f55, sizeof f55},
    {"lib/C/include/CommonCrypto/CommonHMAC.h", f56, sizeof f56},
    {"lib/C/include/CommonCrypto/CommonKeyDerivation.h", f57, sizeof f57},
    {"lib/C/include/CommonCrypto/CommonRandom.h", f58, sizeof f58},
    {"lib/C/include/CommonCrypto/CommonSymmetricKeywrap.h", f59, sizeof f59},
    {"lib/C/include/arpa/inet.h", f60, sizeof f60},
    {"lib/C/include/linux/fs.h", f61, sizeof f61},
    {"lib/C/include/linux/magic.h", f62, sizeof f62},
    {"lib/C/include/linux/mptcp.h", f63, sizeof f63},
    {"lib/C/include/linux/time_types.h", f64, sizeof f64},
    {"lib/C/include/linux/types.h", f65, sizeof f65},
    {"lib/C/include/linux/udp.h", f66, sizeof f66},
    {"lib/C/include/linux/vm_sockets.h", f67, sizeof f67},
    {"lib/C/include/malloc/malloc.h", f68, sizeof f68},
    {"lib/C/include/net/if.h", f69, sizeof f69},
    {"lib/C/include/netinet/in.h", f70, sizeof f70},
    {"lib/C/include/netinet/ip.h", f71, sizeof f71},
    {"lib/C/include/netinet/tcp.h", f72, sizeof f72},
    {"lib/C/include/netinet/udp.h", f73, sizeof f73},
    {"lib/C/include/os/lock.h", f74, sizeof f74},
    {"lib/C/include/pthread/qos.h", f75, sizeof f75},
    {"lib/C/include/sys/_threads.h", f76, sizeof f76},
    {"lib/C/include/sys/cdefs.h", f77, sizeof f77},
    {"lib/C/include/sys/epoll.h", f78, sizeof f78},
    {"lib/C/include/sys/errno.h", f79, sizeof f79},
    {"lib/C/include/sys/eventfd.h", f80, sizeof f80},
    {"lib/C/include/sys/fcntl.h", f81, sizeof f81},
    {"lib/C/include/sys/file.h", f82, sizeof f82},
    {"lib/C/include/sys/filio.h", f83, sizeof f83},
    {"lib/C/include/sys/ioccom.h", f84, sizeof f84},
    {"lib/C/include/sys/ioctl.h", f85, sizeof f85},
    {"lib/C/include/sys/mman.h", f86, sizeof f86},
    {"lib/C/include/sys/mount.h", f87, sizeof f87},
    {"lib/C/include/sys/param.h", f88, sizeof f88},
    {"lib/C/include/sys/poll.h", f89, sizeof f89},
    {"lib/C/include/sys/prctl.h", f90, sizeof f90},
    {"lib/C/include/sys/qos.h", f91, sizeof f91},
    {"lib/C/include/sys/random.h", f92, sizeof f92},
    {"lib/C/include/sys/resource.h", f93, sizeof f93},
    {"lib/C/include/sys/select.h", f94, sizeof f94},
    {"lib/C/include/sys/signal.h", f95, sizeof f95},
    {"lib/C/include/sys/signalfd.h", f96, sizeof f96},
    {"lib/C/include/sys/socket.h", f97, sizeof f97},
    {"lib/C/include/sys/sockio.h", f98, sizeof f98},
    {"lib/C/include/sys/stat.h", f99, sizeof f99},
    {"lib/C/include/sys/statfs.h", f100, sizeof f100},
    {"lib/C/include/sys/statvfs.h", f101, sizeof f101},
    {"lib/C/include/sys/syscall.h", f102, sizeof f102},
    {"lib/C/include/sys/sysinfo.h", f103, sizeof f103},
    {"lib/C/include/sys/syslimits.h", f104, sizeof f104},
    {"lib/C/include/sys/termios.h", f105, sizeof f105},
    {"lib/C/include/sys/time.h", f106, sizeof f106},
    {"lib/C/include/sys/timerfd.h", f107, sizeof f107},
    {"lib/C/include/sys/ttycom.h", f108, sizeof f108},
    {"lib/C/include/sys/types.h", f109, sizeof f109},
    {"lib/C/include/sys/uio.h", f110, sizeof f110},
    {"lib/C/include/sys/un.h", f111, sizeof f111},
    {"lib/C/include/sys/utsname.h", f112, sizeof f112},
    {"lib/C/include/sys/vfs.h", f113, sizeof f113},
    {"lib/C/include/sys/wait.h", f114, sizeof f114},
    {"lib/C/include/sys/xattr.h", f115, sizeof f115},
    {"lib/C/src/crypto.c", f116, sizeof f116},
    {"lib/C/src/ctype.c", f117, sizeof f117},
    {"lib/C/src/file.h", f118, sizeof f118},
    {"lib/C/src/format.c", f119, sizeof f119},
    {"lib/C/src/fts.c", f120, sizeof f120},
    {"lib/C/src/kernel.c", f121, sizeof f121},
    {"lib/C/src/kernel.h", f122, sizeof f122},
    {"lib/C/src/math.c", f123, sizeof f123},
    {"lib/C/src/memory.c", f124, sizeof f124},
    {"lib/C/src/native.h", f125, sizeof f125},
    {"lib/C/src/number.c", f126, sizeof f126},
    {"lib/C/src/signal.c", f127, sizeof f127},
    {"lib/C/src/socket.c", f128, sizeof f128},
    {"lib/C/src/start.c", f129, sizeof f129},
    {"lib/C/src/stdio.c", f130, sizeof f130},
    {"lib/C/src/string.c", f131, sizeof f131},
    {"lib/C/src/system.c", f132, sizeof f132},
    {"lib/C/src/thread.c", f133, sizeof f133},
    {"lib/C/src/time.c", f134, sizeof f134},
    {"lib/C/src/wchar.c", f135, sizeof f135},
    {"lib/C/src/wide.c", f136, sizeof f136},
    {"lib/CNIODarwin/CNIODarwin.swift", f137, sizeof f137},
    {"lib/CNIOPosix/CNIOPosix.swift", f138, sizeof f138},
    {"lib/Combine/Combine.swift", f139, sizeof f139},
    {"lib/CommonCrypto/CommonCrypto.swift", f140, sizeof f140},
    {"lib/Crypto/Crypto.swift", f141, sizeof f141},
    {"lib/CryptoKit/Ciphers.swift", f142, sizeof f142},
    {"lib/CryptoKit/Curves.swift", f143, sizeof f143},
    {"lib/CryptoKit/Enclave.swift", f144, sizeof f144},
    {"lib/CryptoKit/HPKE.swift", f145, sizeof f145},
    {"lib/CryptoKit/Hashes.swift", f146, sizeof f146},
    {"lib/Darwin/Apple.swift", f147, sizeof f147},
    {"lib/Darwin/Constants.swift", f148, sizeof f148},
    {"lib/Darwin/Darwin.swift", f149, sizeof f149},
    {"lib/Darwin/Errors.swift", f150, sizeof f150},
    {"lib/Darwin/Events.swift", f151, sizeof f151},
    {"lib/Darwin/Files.swift", f152, sizeof f152},
    {"lib/Darwin/Folders.swift", f153, sizeof f153},
    {"lib/Darwin/Memory.swift", f154, sizeof f154},
    {"lib/Darwin/Messages.swift", f155, sizeof f155},
    {"lib/Darwin/Numbers.swift", f156, sizeof f156},
    {"lib/Darwin/Options.swift", f157, sizeof f157},
    {"lib/Darwin/Sockets.swift", f158, sizeof f158},
    {"lib/Darwin/Texts.swift", f159, sizeof f159},
    {"lib/Darwin/Threads.swift", f160, sizeof f160},
    {"lib/Darwin/Time.swift", f161, sizeof f161},
    {"lib/Darwin/Types.swift", f162, sizeof f162},
    {"lib/Dispatch/Data.swift", f163, sizeof f163},
    {"lib/Dispatch/Queue.swift", f164, sizeof f164},
    {"lib/Dispatch/Time.swift", f165, sizeof f165},
    {"lib/Foundation/AccessControl.swift", f166, sizeof f166},
    {"lib/Foundation/AsyncText.swift", f167, sizeof f167},
    {"lib/Foundation/AttributedString.swift", f168, sizeof f168},
    {"lib/Foundation/Bridge.swift", f169, sizeof f169},
    {"lib/Foundation/Bundle.swift", f170, sizeof f170},
    {"lib/Foundation/Calendar.swift", f171, sizeof f171},
    {"lib/Foundation/CalendarSearch.swift", f172, sizeof f172},
    {"lib/Foundation/CharacterSet.swift", f173, sizeof f173},
    {"lib/Foundation/Coder.swift", f174, sizeof f174},
    {"lib/Foundation/Collections.swift", f175, sizeof f175},
    {"lib/Foundation/Connections.swift", f176, sizeof f176},
    {"lib/Foundation/CoreFoundation.swift", f177, sizeof f177},
    {"lib/Foundation/Credentials.swift", f178, sizeof f178},
    {"lib/Foundation/Data.swift", f179, sizeof f179},
    {"lib/Foundation/Date.swift", f180, sizeof f180},
    {"lib/Foundation/DateComponentsFormatter.swift", f181, sizeof f181},
    {"lib/Foundation/DateFormatter.swift", f182, sizeof f182},
    {"lib/Foundation/DatePattern.swift", f183, sizeof f183},
    {"lib/Foundation/DateStyle.swift", f184, sizeof f184},
    {"lib/Foundation/Decimal.swift", f185, sizeof f185},
    {"lib/Foundation/DispatchData.swift", f186, sizeof f186},
    {"lib/Foundation/ErrorCodes.swift", f187, sizeof f187},
    {"lib/Foundation/Errors.swift", f188, sizeof f188},
    {"lib/Foundation/Export.swift", f189, sizeof f189},
    {"lib/Foundation/FileManager.swift", f190, sizeof f190},
    {"lib/Foundation/Files.swift", f191, sizeof f191},
    {"lib/Foundation/FormatStyle.swift", f192, sizeof f192},
    {"lib/Foundation/Geometry.swift", f193, sizeof f193},
    {"lib/Foundation/HTTP2.swift", f194, sizeof f194},
    {"lib/Foundation/JSONCoders.swift", f195, sizeof f195},
    {"lib/Foundation/JSONText.swift", f196, sizeof f196},
    {"lib/Foundation/Kinds.swift", f197, sizeof f197},
    {"lib/Foundation/Loading.swift", f198, sizeof f198},
    {"lib/Foundation/Locale.swift", f199, sizeof f199},
    {"lib/Foundation/LocaleNames.swift", f200, sizeof f200},
    {"lib/Foundation/LocaleTables.swift", f201, sizeof f201},
    {"lib/Foundation/Markdown.swift", f202, sizeof f202},
    {"lib/Foundation/Measurement.swift", f203, sizeof f203},
    {"lib/Foundation/NSAttributedString.swift", f204, sizeof f204},
    {"lib/Foundation/NSString.swift", f205, sizeof f205},
    {"lib/Foundation/Notifications.swift", f206, sizeof f206},
    {"lib/Foundation/NumberFormatter.swift", f207, sizeof f207},
    {"lib/Foundation/NumberText.swift", f208, sizeof f208},
    {"lib/Foundation/Objects.swift", f209, sizeof f209},
    {"lib/Foundation/Operation.swift", f210, sizeof f210},
    {"lib/Foundation/Paths.swift", f211, sizeof f211},
    {"lib/Foundation/Process.swift", f212, sizeof f212},
    {"lib/Foundation/Progress.swift", f213, sizeof f213},
    {"lib/Foundation/PropertyList.swift", f214, sizeof f214},
    {"lib/Foundation/PropertyListCoders.swift", f215, sizeof f215},
    {"lib/Foundation/Ranges.swift", f216, sizeof f216},
    {"lib/Foundation/RegularExpression.swift", f217, sizeof f217},
    {"lib/Foundation/Requests.swift", f218, sizeof f218},
    {"lib/Foundation/RunLoop.swift", f219, sizeof f219},
    {"lib/Foundation/Runtime.swift", f220, sizeof f220},
    {"lib/Foundation/Scanner.swift", f221, sizeof f221},
    {"lib/Foundation/SecKeys.swift", f222, sizeof f222},
    {"lib/Foundation/SecTexts.swift", f223, sizeof f223},
    {"lib/Foundation/Sharing.swift", f224, sizeof f224},
    {"lib/Foundation/Sockets.swift", f225, sizeof f225},
    {"lib/Foundation/Streams.swift", f226, sizeof f226},
    {"lib/Foundation/StringEncoding.swift", f227, sizeof f227},
    {"lib/Foundation/StringFormat.swift", f228, sizeof f228},
    {"lib/Foundation/StringMore.swift", f229, sizeof f229},
    {"lib/Foundation/StringSearch.swift", f230, sizeof f230},
    {"lib/Foundation/Thread.swift", f231, sizeof f231},
    {"lib/Foundation/TimeZone.swift", f232, sizeof f232},
    {"lib/Foundation/Trust.swift", f233, sizeof f233},
    {"lib/Foundation/URL.swift", f234, sizeof f234},
    {"lib/Foundation/URLCache.swift", f235, sizeof f235},
    {"lib/Foundation/URLParts.swift", f236, sizeof f236},
    {"lib/Foundation/URLProtocol.swift", f237, sizeof f237},
    {"lib/Foundation/URLResource.swift", f238, sizeof f238},
    {"lib/Foundation/URLSession.swift", f239, sizeof f239},
    {"lib/Foundation/UUID.swift", f240, sizeof f240},
    {"lib/Foundation/UserDefaults.swift", f241, sizeof f241},
    {"lib/Native/Crypt.swift", f242, sizeof f242},
    {"lib/Native/DER.swift", f243, sizeof f243},
    {"lib/Native/Interfaces.swift", f244, sizeof f244},
    {"lib/Native/Keys.swift", f245, sizeof f245},
    {"lib/Native/Named.swift", f246, sizeof f246},
    {"lib/Native/Names.swift", f247, sizeof f247},
    {"lib/Native/Secure.swift", f248, sizeof f248},
    {"lib/Native/Shapes.swift", f249, sizeof f249},
    {"lib/Native/Sockets.swift", f250, sizeof f250},
    {"lib/Native/System.swift", f251, sizeof f251},
    {"lib/Native/Unpacker.swift", f252, sizeof f252},
    {"lib/Native/Unready.swift", f253, sizeof f253},
    {"lib/Native/Waiting.swift", f254, sizeof f254},
    {"lib/OSLog/OSLog.swift", f255, sizeof f255},
    {"lib/Observation/Observation.swift", f256, sizeof f256},
    {"lib/PackageDescription/PackageDescription.swift", f257, sizeof f257},
    {"lib/PackageDescription/Targets.swift", f258, sizeof f258},
    {"lib/Regex/Engine.swift", f259, sizeof f259},
    {"lib/Regex/Parser.swift", f260, sizeof f260},
    {"lib/Regex/Regex.swift", f261, sizeof f261},
    {"lib/Swift/Array.swift", f262, sizeof f262},
    {"lib/Swift/Codable.swift", f263, sizeof f263},
    {"lib/Swift/Collection.swift", f264, sizeof f264},
    {"lib/Swift/Concurrency.swift", f265, sizeof f265},
    {"lib/Swift/Core.swift", f266, sizeof f266},
    {"lib/Swift/Dictionary.swift", f267, sizeof f267},
    {"lib/Swift/Floats.swift", f268, sizeof f268},
    {"lib/Swift/Integers.swift", f269, sizeof f269},
    {"lib/Swift/KeyPath.swift", f270, sizeof f270},
    {"lib/Swift/Memory.swift", f271, sizeof f271},
    {"lib/Swift/Numbers.swift", f272, sizeof f272},
    {"lib/Swift/Optional.swift", f273, sizeof f273},
    {"lib/Swift/Output.swift", f274, sizeof f274},
    {"lib/Swift/Pointers.swift", f275, sizeof f275},
    {"lib/Swift/Range.swift", f276, sizeof f276},
    {"lib/Swift/Sequence.swift", f277, sizeof f277},
    {"lib/Swift/Span.swift", f278, sizeof f278},
    {"lib/Swift/String.swift", f279, sizeof f279},
    {"lib/Swift/Vectors.swift", f280, sizeof f280},
    {"lib/Swift/Wide.swift", f281, sizeof f281},
    {"lib/os/os.swift", f282, sizeof f282},
    {"lib/zlib/Zlib.swift", f283, sizeof f283},
    {"modules/AVFAudio/AVFAudio.swift", f284, sizeof f284},
    {"modules/AVFoundation/AVFoundation.swift", f285, sizeof f285},
    {"modules/AVFoundation/Films.swift", f286, sizeof f286},
    {"modules/AVFoundation/Player.swift", f287, sizeof f287},
    {"modules/Accessibility/Accessibility.swift", f288, sizeof f288},
    {"modules/AudioToolbox/AudioToolbox.swift", f289, sizeof f289},
    {"modules/CoreGraphics/Color.swift", f290, sizeof f290},
    {"modules/CoreGraphics/Context.swift", f291, sizeof f291},
    {"modules/CoreGraphics/Corners.swift", f292, sizeof f292},
    {"modules/CoreGraphics/DisplayList.swift", f293, sizeof f293},
    {"modules/CoreGraphics/Image.swift", f294, sizeof f294},
    {"modules/CoreGraphics/Painter.swift", f295, sizeof f295},
    {"modules/CoreGraphics/Path.swift", f296, sizeof f296},
    {"modules/CoreGraphics/Regions.swift", f297, sizeof f297},
    {"modules/CoreMedia/CoreMedia.swift", f298, sizeof f298},
    {"modules/CoreText/CoreText.swift", f299, sizeof f299},
    {"modules/CoreText/Cut.swift", f300, sizeof f300},
    {"modules/CoreText/Drawing.swift", f301, sizeof f301},
    {"modules/CoreText/Font.swift", f302, sizeof f302},
    {"modules/CoreText/Joined.swift", f303, sizeof f303},
    {"modules/CoreText/Letters.swift", f304, sizeof f304},
    {"modules/CoreText/Signs.swift", f305, sizeof f305},
    {"modules/CoreVideo/CoreVideo.swift", f306, sizeof f306},
    {"modules/GameController/GameController.swift", f307, sizeof f307},
    {"modules/ImageIO/ImageIO.swift", f308, sizeof f308},
    {"modules/JavaScriptCore/Functions.swift", f309, sizeof f309},
    {"modules/JavaScriptCore/JSContext.swift", f310, sizeof f310},
    {"modules/JavaScriptCore/JSExport.swift", f311, sizeof f311},
    {"modules/JavaScriptCore/JSValue.swift", f312, sizeof f312},
    {"modules/JavaScriptCore/JSVirtualMachine.swift", f313, sizeof f313},
    {"modules/JavaScriptCore/Wire.swift", f314, sizeof f314},
    {"modules/Metal/Metal.swift", f315, sizeof f315},
    {"modules/MetalKit/MetalKit.swift", f316, sizeof f316},
    {"modules/NaturalLanguage/NaturalLanguage.swift", f317, sizeof f317},
    {"modules/Network/Connection.swift", f318, sizeof f318},
    {"modules/Network/Network.swift", f319, sizeof f319},
    {"modules/Network/TLS.swift", f320, sizeof f320},
    {"modules/Network/WebSocket.swift", f321, sizeof f321},
    {"modules/PDFKit/PDFKit.swift", f322, sizeof f322},
    {"modules/PhotosUI/PhotosUI.swift", f323, sizeof f323},
    {"modules/QuartzCore/Animations.swift", f324, sizeof f324},
    {"modules/QuartzCore/Drawing.swift", f325, sizeof f325},
    {"modules/QuartzCore/Layers.swift", f326, sizeof f326},
    {"modules/QuartzCore/Metal.swift", f327, sizeof f327},
    {"modules/QuartzCore/Movement.swift", f328, sizeof f328},
    {"modules/QuickLook/QuickLook.swift", f329, sizeof f329},
    {"modules/SafariServices/SafariServices.swift", f330, sizeof f330},
    {"modules/Security/Keychain.swift", f331, sizeof f331},
    {"modules/Security/Names.swift", f332, sizeof f332},
    {"modules/Security/Security.swift", f333, sizeof f333},
    {"modules/SwiftUI/Accessibility.swift", f334, sizeof f334},
    {"modules/SwiftUI/Animation.swift", f335, sizeof f335},
    {"modules/SwiftUI/Bars.swift", f336, sizeof f336},
    {"modules/SwiftUI/Boxes.swift", f337, sizeof f337},
    {"modules/SwiftUI/Bridge.swift", f338, sizeof f338},
    {"modules/SwiftUI/Carrying.swift", f339, sizeof f339},
    {"modules/SwiftUI/Controls.swift", f340, sizeof f340},
    {"modules/SwiftUI/Doing.swift", f341, sizeof f341},
    {"modules/SwiftUI/Drawing.swift", f342, sizeof f342},
    {"modules/SwiftUI/Gestures.swift", f343, sizeof f343},
    {"modules/SwiftUI/Glass.swift", f344, sizeof f344},
    {"modules/SwiftUI/Graphics.swift", f345, sizeof f345},
    {"modules/SwiftUI/Host.swift", f346, sizeof f346},
    {"modules/SwiftUI/Hosted.swift", f347, sizeof f347},
    {"modules/SwiftUI/Keys.swift", f348, sizeof f348},
    {"modules/SwiftUI/Layout.swift", f349, sizeof f349},
    {"modules/SwiftUI/Lazy.swift", f350, sizeof f350},
    {"modules/SwiftUI/Letters.swift", f351, sizeof f351},
    {"modules/SwiftUI/Looks.swift", f352, sizeof f352},
    {"modules/SwiftUI/Menus.swift", f353, sizeof f353},
    {"modules/SwiftUI/Modifiers.swift", f354, sizeof f354},
    {"modules/SwiftUI/Moving.swift", f355, sizeof f355},
    {"modules/SwiftUI/Nodes.swift", f356, sizeof f356},
    {"modules/SwiftUI/Opening.swift", f357, sizeof f357},
    {"modules/SwiftUI/Phases.swift", f358, sizeof f358},
    {"modules/SwiftUI/Presenting.swift", f359, sizeof f359},
    {"modules/SwiftUI/Pressing.swift", f360, sizeof f360},
    {"modules/SwiftUI/Rows.swift", f361, sizeof f361},
    {"modules/SwiftUI/Scrolling.swift", f362, sizeof f362},
    {"modules/SwiftUI/Searching.swift", f363, sizeof f363},
    {"modules/SwiftUI/Shapes.swift", f364, sizeof f364},
    {"modules/SwiftUI/Sides.swift", f365, sizeof f365},
    {"modules/SwiftUI/Spacing.swift", f366, sizeof f366},
    {"modules/SwiftUI/Speaking.swift", f367, sizeof f367},
    {"modules/SwiftUI/Springs.swift", f368, sizeof f368},
    {"modules/SwiftUI/State.swift", f369, sizeof f369},
    {"modules/SwiftUI/Tabs.swift", f370, sizeof f370},
    {"modules/SwiftUI/Text.swift", f371, sizeof f371},
    {"modules/SwiftUI/Touching.swift", f372, sizeof f372},
    {"modules/SwiftUI/Tree.swift", f373, sizeof f373},
    {"modules/SwiftUI/Values.swift", f374, sizeof f374},
    {"modules/SwiftUI/Views.swift", f375, sizeof f375},
    {"modules/SwiftUI/Wheels.swift", f376, sizeof f376},
    {"modules/SwiftUI/Words.swift", f377, sizeof f377},
    {"modules/Testing/Testing.swift", f378, sizeof f378},
    {"modules/UIKit/Accessibility.swift", f379, sizeof f379},
    {"modules/UIKit/Animating.swift", f380, sizeof f380},
    {"modules/UIKit/Application.swift", f381, sizeof f381},
    {"modules/UIKit/Around.swift", f382, sizeof f382},
    {"modules/UIKit/Bars.swift", f383, sizeof f383},
    {"modules/UIKit/Calendar.swift", f384, sizeof f384},
    {"modules/UIKit/Choosing.swift", f385, sizeof f385},
    {"modules/UIKit/Coasting.swift", f386, sizeof f386},
    {"modules/UIKit/Constraints.swift", f387, sizeof f387},
    {"modules/UIKit/Controllers.swift", f388, sizeof f388},
    {"modules/UIKit/Controls.swift", f389, sizeof f389},
    {"modules/UIKit/Drawing.swift", f390, sizeof f390},
    {"modules/UIKit/Events.swift", f391, sizeof f391},
    {"modules/UIKit/Fingers.swift", f392, sizeof f392},
    {"modules/UIKit/Gestures.swift", f393, sizeof f393},
    {"modules/UIKit/Interactions.swift", f394, sizeof f394},
    {"modules/UIKit/Keyboard.swift", f395, sizeof f395},
    {"modules/UIKit/Lines.swift", f396, sizeof f396},
    {"modules/UIKit/Looks.swift", f397, sizeof f397},
    {"modules/UIKit/Menus.swift", f398, sizeof f398},
    {"modules/UIKit/Scroll.swift", f399, sizeof f399},
    {"modules/UIKit/Sheets.swift", f400, sizeof f400},
    {"modules/UIKit/Status.swift", f401, sizeof f401},
    {"modules/UIKit/SymbolDrawings.swift", f402, sizeof f402},
    {"modules/UIKit/SymbolSizes.swift", f403, sizeof f403},
    {"modules/UIKit/Symbols.swift", f404, sizeof f404},
    {"modules/UIKit/Text.swift", f405, sizeof f405},
    {"modules/UIKit/TextInput.swift", f406, sizeof f406},
    {"modules/UIKit/Values.swift", f407, sizeof f407},
    {"modules/UIKit/View.swift", f408, sizeof f408},
    {"modules/UIKit/Wheels.swift", f409, sizeof f409},
    {"modules/UniformTypeIdentifiers/UTType.swift", f410, sizeof f410},
    {"modules/UserNotifications/UserNotifications.swift", f411, sizeof f411},
    {"modules/VideoToolbox/VideoToolbox.swift", f412, sizeof f412},
    {"modules/WebKit/WebKit.swift", f413, sizeof f413},
    {"modules/WebRTC/WebRTC.swift", f414, sizeof f414},
    {"modules/XCTest/Assertions.swift", f415, sizeof f415},
    {"modules/XCTest/XCTest.swift", f416, sizeof f416},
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
