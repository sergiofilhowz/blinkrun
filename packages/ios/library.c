// Written by tools/embed.py: the modules in Swift and the library of C that an app finds.
#include "c.h"
#include <string.h>

static const uint8_t f0[] = {
#embed "../../ios/lib/C/include/Availability.h"
};
static const uint8_t f1[] = {
#embed "../../ios/lib/C/include/AvailabilityMacros.h"
};
static const uint8_t f2[] = {
#embed "../../ios/lib/C/include/TargetConditionals.h"
};
static const uint8_t f3[] = {
#embed "../../ios/lib/C/include/_types.h"
};
static const uint8_t f4[] = {
#embed "../../ios/lib/C/include/alloca.h"
};
static const uint8_t f5[] = {
#embed "../../ios/lib/C/include/assert.h"
};
static const uint8_t f6[] = {
#embed "../../ios/lib/C/include/byteswap.h"
};
static const uint8_t f7[] = {
#embed "../../ios/lib/C/include/ctype.h"
};
static const uint8_t f8[] = {
#embed "../../ios/lib/C/include/dirent.h"
};
static const uint8_t f9[] = {
#embed "../../ios/lib/C/include/dlfcn.h"
};
static const uint8_t f10[] = {
#embed "../../ios/lib/C/include/endian.h"
};
static const uint8_t f11[] = {
#embed "../../ios/lib/C/include/errno.h"
};
static const uint8_t f12[] = {
#embed "../../ios/lib/C/include/fcntl.h"
};
static const uint8_t f13[] = {
#embed "../../ios/lib/C/include/features.h"
};
static const uint8_t f14[] = {
#embed "../../ios/lib/C/include/fenv.h"
};
static const uint8_t f15[] = {
#embed "../../ios/lib/C/include/float.h"
};
static const uint8_t f16[] = {
#embed "../../ios/lib/C/include/fts.h"
};
static const uint8_t f17[] = {
#embed "../../ios/lib/C/include/getopt.h"
};
static const uint8_t f18[] = {
#embed "../../ios/lib/C/include/ifaddrs.h"
};
static const uint8_t f19[] = {
#embed "../../ios/lib/C/include/inttypes.h"
};
static const uint8_t f20[] = {
#embed "../../ios/lib/C/include/iso646.h"
};
static const uint8_t f21[] = {
#embed "../../ios/lib/C/include/limits.h"
};
static const uint8_t f22[] = {
#embed "../../ios/lib/C/include/locale.h"
};
static const uint8_t f23[] = {
#embed "../../ios/lib/C/include/malloc.h"
};
static const uint8_t f24[] = {
#embed "../../ios/lib/C/include/math.h"
};
static const uint8_t f25[] = {
#embed "../../ios/lib/C/include/netdb.h"
};
static const uint8_t f26[] = {
#embed "../../ios/lib/C/include/poll.h"
};
static const uint8_t f27[] = {
#embed "../../ios/lib/C/include/pthread.h"
};
static const uint8_t f28[] = {
#embed "../../ios/lib/C/include/sched.h"
};
static const uint8_t f29[] = {
#embed "../../ios/lib/C/include/setjmp.h"
};
static const uint8_t f30[] = {
#embed "../../ios/lib/C/include/signal.h"
};
static const uint8_t f31[] = {
#embed "../../ios/lib/C/include/stdalign.h"
};
static const uint8_t f32[] = {
#embed "../../ios/lib/C/include/stdarg.h"
};
static const uint8_t f33[] = {
#embed "../../ios/lib/C/include/stdatomic.h"
};
static const uint8_t f34[] = {
#embed "../../ios/lib/C/include/stdbool.h"
};
static const uint8_t f35[] = {
#embed "../../ios/lib/C/include/stddef.h"
};
static const uint8_t f36[] = {
#embed "../../ios/lib/C/include/stdint.h"
};
static const uint8_t f37[] = {
#embed "../../ios/lib/C/include/stdio.h"
};
static const uint8_t f38[] = {
#embed "../../ios/lib/C/include/stdlib.h"
};
static const uint8_t f39[] = {
#embed "../../ios/lib/C/include/stdnoreturn.h"
};
static const uint8_t f40[] = {
#embed "../../ios/lib/C/include/string.h"
};
static const uint8_t f41[] = {
#embed "../../ios/lib/C/include/strings.h"
};
static const uint8_t f42[] = {
#embed "../../ios/lib/C/include/time.h"
};
static const uint8_t f43[] = {
#embed "../../ios/lib/C/include/unistd.h"
};
static const uint8_t f44[] = {
#embed "../../ios/lib/C/include/wchar.h"
};
static const uint8_t f45[] = {
#embed "../../ios/lib/C/include/wctype.h"
};
static const uint8_t f46[] = {
#embed "../../ios/lib/C/include/xlocale.h"
};
static const uint8_t f47[] = {
#embed "../../ios/lib/C/include/arpa/inet.h"
};
static const uint8_t f48[] = {
#embed "../../ios/lib/C/include/linux/fs.h"
};
static const uint8_t f49[] = {
#embed "../../ios/lib/C/include/linux/magic.h"
};
static const uint8_t f50[] = {
#embed "../../ios/lib/C/include/linux/mptcp.h"
};
static const uint8_t f51[] = {
#embed "../../ios/lib/C/include/linux/time_types.h"
};
static const uint8_t f52[] = {
#embed "../../ios/lib/C/include/linux/types.h"
};
static const uint8_t f53[] = {
#embed "../../ios/lib/C/include/linux/udp.h"
};
static const uint8_t f54[] = {
#embed "../../ios/lib/C/include/linux/vm_sockets.h"
};
static const uint8_t f55[] = {
#embed "../../ios/lib/C/include/malloc/malloc.h"
};
static const uint8_t f56[] = {
#embed "../../ios/lib/C/include/net/if.h"
};
static const uint8_t f57[] = {
#embed "../../ios/lib/C/include/netinet/in.h"
};
static const uint8_t f58[] = {
#embed "../../ios/lib/C/include/netinet/ip.h"
};
static const uint8_t f59[] = {
#embed "../../ios/lib/C/include/netinet/tcp.h"
};
static const uint8_t f60[] = {
#embed "../../ios/lib/C/include/netinet/udp.h"
};
static const uint8_t f61[] = {
#embed "../../ios/lib/C/include/sys/_threads.h"
};
static const uint8_t f62[] = {
#embed "../../ios/lib/C/include/sys/cdefs.h"
};
static const uint8_t f63[] = {
#embed "../../ios/lib/C/include/sys/epoll.h"
};
static const uint8_t f64[] = {
#embed "../../ios/lib/C/include/sys/errno.h"
};
static const uint8_t f65[] = {
#embed "../../ios/lib/C/include/sys/eventfd.h"
};
static const uint8_t f66[] = {
#embed "../../ios/lib/C/include/sys/fcntl.h"
};
static const uint8_t f67[] = {
#embed "../../ios/lib/C/include/sys/file.h"
};
static const uint8_t f68[] = {
#embed "../../ios/lib/C/include/sys/ioctl.h"
};
static const uint8_t f69[] = {
#embed "../../ios/lib/C/include/sys/mman.h"
};
static const uint8_t f70[] = {
#embed "../../ios/lib/C/include/sys/param.h"
};
static const uint8_t f71[] = {
#embed "../../ios/lib/C/include/sys/poll.h"
};
static const uint8_t f72[] = {
#embed "../../ios/lib/C/include/sys/prctl.h"
};
static const uint8_t f73[] = {
#embed "../../ios/lib/C/include/sys/random.h"
};
static const uint8_t f74[] = {
#embed "../../ios/lib/C/include/sys/resource.h"
};
static const uint8_t f75[] = {
#embed "../../ios/lib/C/include/sys/select.h"
};
static const uint8_t f76[] = {
#embed "../../ios/lib/C/include/sys/signal.h"
};
static const uint8_t f77[] = {
#embed "../../ios/lib/C/include/sys/signalfd.h"
};
static const uint8_t f78[] = {
#embed "../../ios/lib/C/include/sys/socket.h"
};
static const uint8_t f79[] = {
#embed "../../ios/lib/C/include/sys/stat.h"
};
static const uint8_t f80[] = {
#embed "../../ios/lib/C/include/sys/statfs.h"
};
static const uint8_t f81[] = {
#embed "../../ios/lib/C/include/sys/statvfs.h"
};
static const uint8_t f82[] = {
#embed "../../ios/lib/C/include/sys/syscall.h"
};
static const uint8_t f83[] = {
#embed "../../ios/lib/C/include/sys/sysinfo.h"
};
static const uint8_t f84[] = {
#embed "../../ios/lib/C/include/sys/time.h"
};
static const uint8_t f85[] = {
#embed "../../ios/lib/C/include/sys/timerfd.h"
};
static const uint8_t f86[] = {
#embed "../../ios/lib/C/include/sys/types.h"
};
static const uint8_t f87[] = {
#embed "../../ios/lib/C/include/sys/uio.h"
};
static const uint8_t f88[] = {
#embed "../../ios/lib/C/include/sys/un.h"
};
static const uint8_t f89[] = {
#embed "../../ios/lib/C/include/sys/utsname.h"
};
static const uint8_t f90[] = {
#embed "../../ios/lib/C/include/sys/vfs.h"
};
static const uint8_t f91[] = {
#embed "../../ios/lib/C/include/sys/wait.h"
};
static const uint8_t f92[] = {
#embed "../../ios/lib/C/include/sys/xattr.h"
};
static const uint8_t f93[] = {
#embed "../../ios/lib/C/src/ctype.c"
};
static const uint8_t f94[] = {
#embed "../../ios/lib/C/src/file.h"
};
static const uint8_t f95[] = {
#embed "../../ios/lib/C/src/format.c"
};
static const uint8_t f96[] = {
#embed "../../ios/lib/C/src/fts.c"
};
static const uint8_t f97[] = {
#embed "../../ios/lib/C/src/math.c"
};
static const uint8_t f98[] = {
#embed "../../ios/lib/C/src/memory.c"
};
static const uint8_t f99[] = {
#embed "../../ios/lib/C/src/native.h"
};
static const uint8_t f100[] = {
#embed "../../ios/lib/C/src/number.c"
};
static const uint8_t f101[] = {
#embed "../../ios/lib/C/src/signal.c"
};
static const uint8_t f102[] = {
#embed "../../ios/lib/C/src/socket.c"
};
static const uint8_t f103[] = {
#embed "../../ios/lib/C/src/start.c"
};
static const uint8_t f104[] = {
#embed "../../ios/lib/C/src/stdio.c"
};
static const uint8_t f105[] = {
#embed "../../ios/lib/C/src/string.c"
};
static const uint8_t f106[] = {
#embed "../../ios/lib/C/src/system.c"
};
static const uint8_t f107[] = {
#embed "../../ios/lib/C/src/thread.c"
};
static const uint8_t f108[] = {
#embed "../../ios/lib/C/src/time.c"
};
static const uint8_t f109[] = {
#embed "../../ios/lib/C/src/wchar.c"
};
static const uint8_t f110[] = {
#embed "../../ios/lib/C/src/wide.c"
};
static const uint8_t f111[] = {
#embed "../../ios/lib/Combine/Combine.swift"
};
static const uint8_t f112[] = {
#embed "../../ios/lib/Darwin/Apple.swift"
};
static const uint8_t f113[] = {
#embed "../../ios/lib/Darwin/Darwin.swift"
};
static const uint8_t f114[] = {
#embed "../../ios/lib/Darwin/Errors.swift"
};
static const uint8_t f115[] = {
#embed "../../ios/lib/Darwin/Files.swift"
};
static const uint8_t f116[] = {
#embed "../../ios/lib/Darwin/Memory.swift"
};
static const uint8_t f117[] = {
#embed "../../ios/lib/Darwin/Texts.swift"
};
static const uint8_t f118[] = {
#embed "../../ios/lib/Darwin/Threads.swift"
};
static const uint8_t f119[] = {
#embed "../../ios/lib/Darwin/Time.swift"
};
static const uint8_t f120[] = {
#embed "../../ios/lib/Dispatch/Queue.swift"
};
static const uint8_t f121[] = {
#embed "../../ios/lib/Dispatch/Time.swift"
};
static const uint8_t f122[] = {
#embed "../../ios/lib/Foundation/AttributedString.swift"
};
static const uint8_t f123[] = {
#embed "../../ios/lib/Foundation/Bridge.swift"
};
static const uint8_t f124[] = {
#embed "../../ios/lib/Foundation/Bundle.swift"
};
static const uint8_t f125[] = {
#embed "../../ios/lib/Foundation/Calendar.swift"
};
static const uint8_t f126[] = {
#embed "../../ios/lib/Foundation/CalendarSearch.swift"
};
static const uint8_t f127[] = {
#embed "../../ios/lib/Foundation/CharacterSet.swift"
};
static const uint8_t f128[] = {
#embed "../../ios/lib/Foundation/Coder.swift"
};
static const uint8_t f129[] = {
#embed "../../ios/lib/Foundation/Collections.swift"
};
static const uint8_t f130[] = {
#embed "../../ios/lib/Foundation/CoreFoundation.swift"
};
static const uint8_t f131[] = {
#embed "../../ios/lib/Foundation/Data.swift"
};
static const uint8_t f132[] = {
#embed "../../ios/lib/Foundation/Date.swift"
};
static const uint8_t f133[] = {
#embed "../../ios/lib/Foundation/DateComponentsFormatter.swift"
};
static const uint8_t f134[] = {
#embed "../../ios/lib/Foundation/DateFormatter.swift"
};
static const uint8_t f135[] = {
#embed "../../ios/lib/Foundation/DatePattern.swift"
};
static const uint8_t f136[] = {
#embed "../../ios/lib/Foundation/DateStyle.swift"
};
static const uint8_t f137[] = {
#embed "../../ios/lib/Foundation/Decimal.swift"
};
static const uint8_t f138[] = {
#embed "../../ios/lib/Foundation/ErrorCodes.swift"
};
static const uint8_t f139[] = {
#embed "../../ios/lib/Foundation/Errors.swift"
};
static const uint8_t f140[] = {
#embed "../../ios/lib/Foundation/Export.swift"
};
static const uint8_t f141[] = {
#embed "../../ios/lib/Foundation/FileManager.swift"
};
static const uint8_t f142[] = {
#embed "../../ios/lib/Foundation/Files.swift"
};
static const uint8_t f143[] = {
#embed "../../ios/lib/Foundation/FormatStyle.swift"
};
static const uint8_t f144[] = {
#embed "../../ios/lib/Foundation/Geometry.swift"
};
static const uint8_t f145[] = {
#embed "../../ios/lib/Foundation/JSONCoders.swift"
};
static const uint8_t f146[] = {
#embed "../../ios/lib/Foundation/JSONText.swift"
};
static const uint8_t f147[] = {
#embed "../../ios/lib/Foundation/Locale.swift"
};
static const uint8_t f148[] = {
#embed "../../ios/lib/Foundation/LocaleNames.swift"
};
static const uint8_t f149[] = {
#embed "../../ios/lib/Foundation/LocaleTables.swift"
};
static const uint8_t f150[] = {
#embed "../../ios/lib/Foundation/Markdown.swift"
};
static const uint8_t f151[] = {
#embed "../../ios/lib/Foundation/Math.swift"
};
static const uint8_t f152[] = {
#embed "../../ios/lib/Foundation/Measurement.swift"
};
static const uint8_t f153[] = {
#embed "../../ios/lib/Foundation/NSAttributedString.swift"
};
static const uint8_t f154[] = {
#embed "../../ios/lib/Foundation/NSString.swift"
};
static const uint8_t f155[] = {
#embed "../../ios/lib/Foundation/Notifications.swift"
};
static const uint8_t f156[] = {
#embed "../../ios/lib/Foundation/NumberFormatter.swift"
};
static const uint8_t f157[] = {
#embed "../../ios/lib/Foundation/NumberText.swift"
};
static const uint8_t f158[] = {
#embed "../../ios/lib/Foundation/Objects.swift"
};
static const uint8_t f159[] = {
#embed "../../ios/lib/Foundation/Operation.swift"
};
static const uint8_t f160[] = {
#embed "../../ios/lib/Foundation/Paths.swift"
};
static const uint8_t f161[] = {
#embed "../../ios/lib/Foundation/Process.swift"
};
static const uint8_t f162[] = {
#embed "../../ios/lib/Foundation/Progress.swift"
};
static const uint8_t f163[] = {
#embed "../../ios/lib/Foundation/PropertyList.swift"
};
static const uint8_t f164[] = {
#embed "../../ios/lib/Foundation/PropertyListCoders.swift"
};
static const uint8_t f165[] = {
#embed "../../ios/lib/Foundation/Ranges.swift"
};
static const uint8_t f166[] = {
#embed "../../ios/lib/Foundation/RegularExpression.swift"
};
static const uint8_t f167[] = {
#embed "../../ios/lib/Foundation/Requests.swift"
};
static const uint8_t f168[] = {
#embed "../../ios/lib/Foundation/RunLoop.swift"
};
static const uint8_t f169[] = {
#embed "../../ios/lib/Foundation/Runtime.swift"
};
static const uint8_t f170[] = {
#embed "../../ios/lib/Foundation/Scanner.swift"
};
static const uint8_t f171[] = {
#embed "../../ios/lib/Foundation/Sharing.swift"
};
static const uint8_t f172[] = {
#embed "../../ios/lib/Foundation/StringEncoding.swift"
};
static const uint8_t f173[] = {
#embed "../../ios/lib/Foundation/StringFormat.swift"
};
static const uint8_t f174[] = {
#embed "../../ios/lib/Foundation/StringMore.swift"
};
static const uint8_t f175[] = {
#embed "../../ios/lib/Foundation/StringSearch.swift"
};
static const uint8_t f176[] = {
#embed "../../ios/lib/Foundation/Thread.swift"
};
static const uint8_t f177[] = {
#embed "../../ios/lib/Foundation/TimeZone.swift"
};
static const uint8_t f178[] = {
#embed "../../ios/lib/Foundation/URL.swift"
};
static const uint8_t f179[] = {
#embed "../../ios/lib/Foundation/URLParts.swift"
};
static const uint8_t f180[] = {
#embed "../../ios/lib/Foundation/URLResource.swift"
};
static const uint8_t f181[] = {
#embed "../../ios/lib/Foundation/UUID.swift"
};
static const uint8_t f182[] = {
#embed "../../ios/lib/Foundation/UserDefaults.swift"
};
static const uint8_t f183[] = {
#embed "../../ios/lib/Native/Named.swift"
};
static const uint8_t f184[] = {
#embed "../../ios/lib/Native/Shapes.swift"
};
static const uint8_t f185[] = {
#embed "../../ios/lib/Native/System.swift"
};
static const uint8_t f186[] = {
#embed "../../ios/lib/Native/Unready.swift"
};
static const uint8_t f187[] = {
#embed "../../ios/lib/Native/Waiting.swift"
};
static const uint8_t f188[] = {
#embed "../../ios/lib/OSLog/OSLog.swift"
};
static const uint8_t f189[] = {
#embed "../../ios/lib/Observation/Observation.swift"
};
static const uint8_t f190[] = {
#embed "../../ios/lib/PackageDescription/PackageDescription.swift"
};
static const uint8_t f191[] = {
#embed "../../ios/lib/PackageDescription/Targets.swift"
};
static const uint8_t f192[] = {
#embed "../../ios/lib/Regex/Engine.swift"
};
static const uint8_t f193[] = {
#embed "../../ios/lib/Regex/Parser.swift"
};
static const uint8_t f194[] = {
#embed "../../ios/lib/Regex/Regex.swift"
};
static const uint8_t f195[] = {
#embed "../../ios/lib/Swift/Array.swift"
};
static const uint8_t f196[] = {
#embed "../../ios/lib/Swift/Codable.swift"
};
static const uint8_t f197[] = {
#embed "../../ios/lib/Swift/Collection.swift"
};
static const uint8_t f198[] = {
#embed "../../ios/lib/Swift/Concurrency.swift"
};
static const uint8_t f199[] = {
#embed "../../ios/lib/Swift/Core.swift"
};
static const uint8_t f200[] = {
#embed "../../ios/lib/Swift/Dictionary.swift"
};
static const uint8_t f201[] = {
#embed "../../ios/lib/Swift/Floats.swift"
};
static const uint8_t f202[] = {
#embed "../../ios/lib/Swift/Integers.swift"
};
static const uint8_t f203[] = {
#embed "../../ios/lib/Swift/KeyPath.swift"
};
static const uint8_t f204[] = {
#embed "../../ios/lib/Swift/Numbers.swift"
};
static const uint8_t f205[] = {
#embed "../../ios/lib/Swift/Optional.swift"
};
static const uint8_t f206[] = {
#embed "../../ios/lib/Swift/Output.swift"
};
static const uint8_t f207[] = {
#embed "../../ios/lib/Swift/Pointers.swift"
};
static const uint8_t f208[] = {
#embed "../../ios/lib/Swift/Range.swift"
};
static const uint8_t f209[] = {
#embed "../../ios/lib/Swift/Sequence.swift"
};
static const uint8_t f210[] = {
#embed "../../ios/lib/Swift/String.swift"
};
static const uint8_t f211[] = {
#embed "../../ios/lib/Swift/Wide.swift"
};
static const uint8_t f212[] = {
#embed "../../ios/lib/os/os.swift"
};
static const uint8_t f213[] = {
#embed "../../ios/modules/AVFAudio/AVFAudio.swift"
};
static const uint8_t f214[] = {
#embed "../../ios/modules/AVFoundation/AVFoundation.swift"
};
static const uint8_t f215[] = {
#embed "../../ios/modules/Accessibility/Accessibility.swift"
};
static const uint8_t f216[] = {
#embed "../../ios/modules/AudioToolbox/AudioToolbox.swift"
};
static const uint8_t f217[] = {
#embed "../../ios/modules/CoreGraphics/Color.swift"
};
static const uint8_t f218[] = {
#embed "../../ios/modules/CoreGraphics/Context.swift"
};
static const uint8_t f219[] = {
#embed "../../ios/modules/CoreGraphics/Corners.swift"
};
static const uint8_t f220[] = {
#embed "../../ios/modules/CoreGraphics/DisplayList.swift"
};
static const uint8_t f221[] = {
#embed "../../ios/modules/CoreGraphics/Image.swift"
};
static const uint8_t f222[] = {
#embed "../../ios/modules/CoreGraphics/Painter.swift"
};
static const uint8_t f223[] = {
#embed "../../ios/modules/CoreGraphics/Path.swift"
};
static const uint8_t f224[] = {
#embed "../../ios/modules/CoreGraphics/Regions.swift"
};
static const uint8_t f225[] = {
#embed "../../ios/modules/CoreMedia/CoreMedia.swift"
};
static const uint8_t f226[] = {
#embed "../../ios/modules/CoreText/CoreText.swift"
};
static const uint8_t f227[] = {
#embed "../../ios/modules/CoreText/Cut.swift"
};
static const uint8_t f228[] = {
#embed "../../ios/modules/CoreText/Drawing.swift"
};
static const uint8_t f229[] = {
#embed "../../ios/modules/CoreText/Font.swift"
};
static const uint8_t f230[] = {
#embed "../../ios/modules/CoreText/Letters.swift"
};
static const uint8_t f231[] = {
#embed "../../ios/modules/CoreVideo/CoreVideo.swift"
};
static const uint8_t f232[] = {
#embed "../../ios/modules/CryptoKit/CryptoKit.swift"
};
static const uint8_t f233[] = {
#embed "../../ios/modules/GameController/GameController.swift"
};
static const uint8_t f234[] = {
#embed "../../ios/modules/ImageIO/ImageIO.swift"
};
static const uint8_t f235[] = {
#embed "../../ios/modules/JavaScriptCore/JavaScriptCore.swift"
};
static const uint8_t f236[] = {
#embed "../../ios/modules/NaturalLanguage/NaturalLanguage.swift"
};
static const uint8_t f237[] = {
#embed "../../ios/modules/Network/Connection.swift"
};
static const uint8_t f238[] = {
#embed "../../ios/modules/Network/Network.swift"
};
static const uint8_t f239[] = {
#embed "../../ios/modules/PDFKit/PDFKit.swift"
};
static const uint8_t f240[] = {
#embed "../../ios/modules/PhotosUI/PhotosUI.swift"
};
static const uint8_t f241[] = {
#embed "../../ios/modules/QuartzCore/Animations.swift"
};
static const uint8_t f242[] = {
#embed "../../ios/modules/QuartzCore/Drawing.swift"
};
static const uint8_t f243[] = {
#embed "../../ios/modules/QuartzCore/Layers.swift"
};
static const uint8_t f244[] = {
#embed "../../ios/modules/QuartzCore/Movement.swift"
};
static const uint8_t f245[] = {
#embed "../../ios/modules/QuickLook/QuickLook.swift"
};
static const uint8_t f246[] = {
#embed "../../ios/modules/SafariServices/SafariServices.swift"
};
static const uint8_t f247[] = {
#embed "../../ios/modules/Security/Security.swift"
};
static const uint8_t f248[] = {
#embed "../../ios/modules/SwiftUI/Accessibility.swift"
};
static const uint8_t f249[] = {
#embed "../../ios/modules/SwiftUI/Animation.swift"
};
static const uint8_t f250[] = {
#embed "../../ios/modules/SwiftUI/Bars.swift"
};
static const uint8_t f251[] = {
#embed "../../ios/modules/SwiftUI/Boxes.swift"
};
static const uint8_t f252[] = {
#embed "../../ios/modules/SwiftUI/Bridge.swift"
};
static const uint8_t f253[] = {
#embed "../../ios/modules/SwiftUI/Controls.swift"
};
static const uint8_t f254[] = {
#embed "../../ios/modules/SwiftUI/Doing.swift"
};
static const uint8_t f255[] = {
#embed "../../ios/modules/SwiftUI/Drawing.swift"
};
static const uint8_t f256[] = {
#embed "../../ios/modules/SwiftUI/Gestures.swift"
};
static const uint8_t f257[] = {
#embed "../../ios/modules/SwiftUI/Glass.swift"
};
static const uint8_t f258[] = {
#embed "../../ios/modules/SwiftUI/Graphics.swift"
};
static const uint8_t f259[] = {
#embed "../../ios/modules/SwiftUI/Host.swift"
};
static const uint8_t f260[] = {
#embed "../../ios/modules/SwiftUI/Hosted.swift"
};
static const uint8_t f261[] = {
#embed "../../ios/modules/SwiftUI/Keys.swift"
};
static const uint8_t f262[] = {
#embed "../../ios/modules/SwiftUI/Layout.swift"
};
static const uint8_t f263[] = {
#embed "../../ios/modules/SwiftUI/Lazy.swift"
};
static const uint8_t f264[] = {
#embed "../../ios/modules/SwiftUI/Looks.swift"
};
static const uint8_t f265[] = {
#embed "../../ios/modules/SwiftUI/Menus.swift"
};
static const uint8_t f266[] = {
#embed "../../ios/modules/SwiftUI/Modifiers.swift"
};
static const uint8_t f267[] = {
#embed "../../ios/modules/SwiftUI/Moving.swift"
};
static const uint8_t f268[] = {
#embed "../../ios/modules/SwiftUI/Nodes.swift"
};
static const uint8_t f269[] = {
#embed "../../ios/modules/SwiftUI/Opening.swift"
};
static const uint8_t f270[] = {
#embed "../../ios/modules/SwiftUI/Phases.swift"
};
static const uint8_t f271[] = {
#embed "../../ios/modules/SwiftUI/Presenting.swift"
};
static const uint8_t f272[] = {
#embed "../../ios/modules/SwiftUI/Pressing.swift"
};
static const uint8_t f273[] = {
#embed "../../ios/modules/SwiftUI/Rows.swift"
};
static const uint8_t f274[] = {
#embed "../../ios/modules/SwiftUI/Scrolling.swift"
};
static const uint8_t f275[] = {
#embed "../../ios/modules/SwiftUI/Shapes.swift"
};
static const uint8_t f276[] = {
#embed "../../ios/modules/SwiftUI/Sides.swift"
};
static const uint8_t f277[] = {
#embed "../../ios/modules/SwiftUI/Spacing.swift"
};
static const uint8_t f278[] = {
#embed "../../ios/modules/SwiftUI/Speaking.swift"
};
static const uint8_t f279[] = {
#embed "../../ios/modules/SwiftUI/Springs.swift"
};
static const uint8_t f280[] = {
#embed "../../ios/modules/SwiftUI/State.swift"
};
static const uint8_t f281[] = {
#embed "../../ios/modules/SwiftUI/Tabs.swift"
};
static const uint8_t f282[] = {
#embed "../../ios/modules/SwiftUI/Text.swift"
};
static const uint8_t f283[] = {
#embed "../../ios/modules/SwiftUI/Touching.swift"
};
static const uint8_t f284[] = {
#embed "../../ios/modules/SwiftUI/Tree.swift"
};
static const uint8_t f285[] = {
#embed "../../ios/modules/SwiftUI/Values.swift"
};
static const uint8_t f286[] = {
#embed "../../ios/modules/SwiftUI/Views.swift"
};
static const uint8_t f287[] = {
#embed "../../ios/modules/SwiftUI/Wheels.swift"
};
static const uint8_t f288[] = {
#embed "../../ios/modules/SwiftUI/Words.swift"
};
static const uint8_t f289[] = {
#embed "../../ios/modules/Testing/Testing.swift"
};
static const uint8_t f290[] = {
#embed "../../ios/modules/UIKit/Accessibility.swift"
};
static const uint8_t f291[] = {
#embed "../../ios/modules/UIKit/Animating.swift"
};
static const uint8_t f292[] = {
#embed "../../ios/modules/UIKit/Application.swift"
};
static const uint8_t f293[] = {
#embed "../../ios/modules/UIKit/Bars.swift"
};
static const uint8_t f294[] = {
#embed "../../ios/modules/UIKit/Calendar.swift"
};
static const uint8_t f295[] = {
#embed "../../ios/modules/UIKit/Choosing.swift"
};
static const uint8_t f296[] = {
#embed "../../ios/modules/UIKit/Coasting.swift"
};
static const uint8_t f297[] = {
#embed "../../ios/modules/UIKit/Constraints.swift"
};
static const uint8_t f298[] = {
#embed "../../ios/modules/UIKit/Controllers.swift"
};
static const uint8_t f299[] = {
#embed "../../ios/modules/UIKit/Controls.swift"
};
static const uint8_t f300[] = {
#embed "../../ios/modules/UIKit/Drawing.swift"
};
static const uint8_t f301[] = {
#embed "../../ios/modules/UIKit/Events.swift"
};
static const uint8_t f302[] = {
#embed "../../ios/modules/UIKit/Fingers.swift"
};
static const uint8_t f303[] = {
#embed "../../ios/modules/UIKit/Gestures.swift"
};
static const uint8_t f304[] = {
#embed "../../ios/modules/UIKit/Interactions.swift"
};
static const uint8_t f305[] = {
#embed "../../ios/modules/UIKit/Keyboard.swift"
};
static const uint8_t f306[] = {
#embed "../../ios/modules/UIKit/Lines.swift"
};
static const uint8_t f307[] = {
#embed "../../ios/modules/UIKit/Looks.swift"
};
static const uint8_t f308[] = {
#embed "../../ios/modules/UIKit/Menus.swift"
};
static const uint8_t f309[] = {
#embed "../../ios/modules/UIKit/Scroll.swift"
};
static const uint8_t f310[] = {
#embed "../../ios/modules/UIKit/Sheets.swift"
};
static const uint8_t f311[] = {
#embed "../../ios/modules/UIKit/Status.swift"
};
static const uint8_t f312[] = {
#embed "../../ios/modules/UIKit/SymbolDrawings.swift"
};
static const uint8_t f313[] = {
#embed "../../ios/modules/UIKit/SymbolSizes.swift"
};
static const uint8_t f314[] = {
#embed "../../ios/modules/UIKit/Symbols.swift"
};
static const uint8_t f315[] = {
#embed "../../ios/modules/UIKit/Text.swift"
};
static const uint8_t f316[] = {
#embed "../../ios/modules/UIKit/TextInput.swift"
};
static const uint8_t f317[] = {
#embed "../../ios/modules/UIKit/Values.swift"
};
static const uint8_t f318[] = {
#embed "../../ios/modules/UIKit/View.swift"
};
static const uint8_t f319[] = {
#embed "../../ios/modules/UIKit/Wheels.swift"
};
static const uint8_t f320[] = {
#embed "../../ios/modules/UniformTypeIdentifiers/UTType.swift"
};
static const uint8_t f321[] = {
#embed "../../ios/modules/UserNotifications/UserNotifications.swift"
};
static const uint8_t f322[] = {
#embed "../../ios/modules/VideoToolbox/VideoToolbox.swift"
};
static const uint8_t f323[] = {
#embed "../../ios/modules/WebKit/WebKit.swift"
};
static const uint8_t f324[] = {
#embed "../../ios/modules/WebRTC/WebRTC.swift"
};
static const uint8_t f325[] = {
#embed "../../ios/modules/XCTest/Assertions.swift"
};
static const uint8_t f326[] = {
#embed "../../ios/modules/XCTest/XCTest.swift"
};

static const struct {
  const char *name;
  const uint8_t *text;
  size_t length;
} files[] = {
    {"lib/C/include/Availability.h", f0, sizeof f0},
    {"lib/C/include/AvailabilityMacros.h", f1, sizeof f1},
    {"lib/C/include/TargetConditionals.h", f2, sizeof f2},
    {"lib/C/include/_types.h", f3, sizeof f3},
    {"lib/C/include/alloca.h", f4, sizeof f4},
    {"lib/C/include/assert.h", f5, sizeof f5},
    {"lib/C/include/byteswap.h", f6, sizeof f6},
    {"lib/C/include/ctype.h", f7, sizeof f7},
    {"lib/C/include/dirent.h", f8, sizeof f8},
    {"lib/C/include/dlfcn.h", f9, sizeof f9},
    {"lib/C/include/endian.h", f10, sizeof f10},
    {"lib/C/include/errno.h", f11, sizeof f11},
    {"lib/C/include/fcntl.h", f12, sizeof f12},
    {"lib/C/include/features.h", f13, sizeof f13},
    {"lib/C/include/fenv.h", f14, sizeof f14},
    {"lib/C/include/float.h", f15, sizeof f15},
    {"lib/C/include/fts.h", f16, sizeof f16},
    {"lib/C/include/getopt.h", f17, sizeof f17},
    {"lib/C/include/ifaddrs.h", f18, sizeof f18},
    {"lib/C/include/inttypes.h", f19, sizeof f19},
    {"lib/C/include/iso646.h", f20, sizeof f20},
    {"lib/C/include/limits.h", f21, sizeof f21},
    {"lib/C/include/locale.h", f22, sizeof f22},
    {"lib/C/include/malloc.h", f23, sizeof f23},
    {"lib/C/include/math.h", f24, sizeof f24},
    {"lib/C/include/netdb.h", f25, sizeof f25},
    {"lib/C/include/poll.h", f26, sizeof f26},
    {"lib/C/include/pthread.h", f27, sizeof f27},
    {"lib/C/include/sched.h", f28, sizeof f28},
    {"lib/C/include/setjmp.h", f29, sizeof f29},
    {"lib/C/include/signal.h", f30, sizeof f30},
    {"lib/C/include/stdalign.h", f31, sizeof f31},
    {"lib/C/include/stdarg.h", f32, sizeof f32},
    {"lib/C/include/stdatomic.h", f33, sizeof f33},
    {"lib/C/include/stdbool.h", f34, sizeof f34},
    {"lib/C/include/stddef.h", f35, sizeof f35},
    {"lib/C/include/stdint.h", f36, sizeof f36},
    {"lib/C/include/stdio.h", f37, sizeof f37},
    {"lib/C/include/stdlib.h", f38, sizeof f38},
    {"lib/C/include/stdnoreturn.h", f39, sizeof f39},
    {"lib/C/include/string.h", f40, sizeof f40},
    {"lib/C/include/strings.h", f41, sizeof f41},
    {"lib/C/include/time.h", f42, sizeof f42},
    {"lib/C/include/unistd.h", f43, sizeof f43},
    {"lib/C/include/wchar.h", f44, sizeof f44},
    {"lib/C/include/wctype.h", f45, sizeof f45},
    {"lib/C/include/xlocale.h", f46, sizeof f46},
    {"lib/C/include/arpa/inet.h", f47, sizeof f47},
    {"lib/C/include/linux/fs.h", f48, sizeof f48},
    {"lib/C/include/linux/magic.h", f49, sizeof f49},
    {"lib/C/include/linux/mptcp.h", f50, sizeof f50},
    {"lib/C/include/linux/time_types.h", f51, sizeof f51},
    {"lib/C/include/linux/types.h", f52, sizeof f52},
    {"lib/C/include/linux/udp.h", f53, sizeof f53},
    {"lib/C/include/linux/vm_sockets.h", f54, sizeof f54},
    {"lib/C/include/malloc/malloc.h", f55, sizeof f55},
    {"lib/C/include/net/if.h", f56, sizeof f56},
    {"lib/C/include/netinet/in.h", f57, sizeof f57},
    {"lib/C/include/netinet/ip.h", f58, sizeof f58},
    {"lib/C/include/netinet/tcp.h", f59, sizeof f59},
    {"lib/C/include/netinet/udp.h", f60, sizeof f60},
    {"lib/C/include/sys/_threads.h", f61, sizeof f61},
    {"lib/C/include/sys/cdefs.h", f62, sizeof f62},
    {"lib/C/include/sys/epoll.h", f63, sizeof f63},
    {"lib/C/include/sys/errno.h", f64, sizeof f64},
    {"lib/C/include/sys/eventfd.h", f65, sizeof f65},
    {"lib/C/include/sys/fcntl.h", f66, sizeof f66},
    {"lib/C/include/sys/file.h", f67, sizeof f67},
    {"lib/C/include/sys/ioctl.h", f68, sizeof f68},
    {"lib/C/include/sys/mman.h", f69, sizeof f69},
    {"lib/C/include/sys/param.h", f70, sizeof f70},
    {"lib/C/include/sys/poll.h", f71, sizeof f71},
    {"lib/C/include/sys/prctl.h", f72, sizeof f72},
    {"lib/C/include/sys/random.h", f73, sizeof f73},
    {"lib/C/include/sys/resource.h", f74, sizeof f74},
    {"lib/C/include/sys/select.h", f75, sizeof f75},
    {"lib/C/include/sys/signal.h", f76, sizeof f76},
    {"lib/C/include/sys/signalfd.h", f77, sizeof f77},
    {"lib/C/include/sys/socket.h", f78, sizeof f78},
    {"lib/C/include/sys/stat.h", f79, sizeof f79},
    {"lib/C/include/sys/statfs.h", f80, sizeof f80},
    {"lib/C/include/sys/statvfs.h", f81, sizeof f81},
    {"lib/C/include/sys/syscall.h", f82, sizeof f82},
    {"lib/C/include/sys/sysinfo.h", f83, sizeof f83},
    {"lib/C/include/sys/time.h", f84, sizeof f84},
    {"lib/C/include/sys/timerfd.h", f85, sizeof f85},
    {"lib/C/include/sys/types.h", f86, sizeof f86},
    {"lib/C/include/sys/uio.h", f87, sizeof f87},
    {"lib/C/include/sys/un.h", f88, sizeof f88},
    {"lib/C/include/sys/utsname.h", f89, sizeof f89},
    {"lib/C/include/sys/vfs.h", f90, sizeof f90},
    {"lib/C/include/sys/wait.h", f91, sizeof f91},
    {"lib/C/include/sys/xattr.h", f92, sizeof f92},
    {"lib/C/src/ctype.c", f93, sizeof f93},
    {"lib/C/src/file.h", f94, sizeof f94},
    {"lib/C/src/format.c", f95, sizeof f95},
    {"lib/C/src/fts.c", f96, sizeof f96},
    {"lib/C/src/math.c", f97, sizeof f97},
    {"lib/C/src/memory.c", f98, sizeof f98},
    {"lib/C/src/native.h", f99, sizeof f99},
    {"lib/C/src/number.c", f100, sizeof f100},
    {"lib/C/src/signal.c", f101, sizeof f101},
    {"lib/C/src/socket.c", f102, sizeof f102},
    {"lib/C/src/start.c", f103, sizeof f103},
    {"lib/C/src/stdio.c", f104, sizeof f104},
    {"lib/C/src/string.c", f105, sizeof f105},
    {"lib/C/src/system.c", f106, sizeof f106},
    {"lib/C/src/thread.c", f107, sizeof f107},
    {"lib/C/src/time.c", f108, sizeof f108},
    {"lib/C/src/wchar.c", f109, sizeof f109},
    {"lib/C/src/wide.c", f110, sizeof f110},
    {"lib/Combine/Combine.swift", f111, sizeof f111},
    {"lib/Darwin/Apple.swift", f112, sizeof f112},
    {"lib/Darwin/Darwin.swift", f113, sizeof f113},
    {"lib/Darwin/Errors.swift", f114, sizeof f114},
    {"lib/Darwin/Files.swift", f115, sizeof f115},
    {"lib/Darwin/Memory.swift", f116, sizeof f116},
    {"lib/Darwin/Texts.swift", f117, sizeof f117},
    {"lib/Darwin/Threads.swift", f118, sizeof f118},
    {"lib/Darwin/Time.swift", f119, sizeof f119},
    {"lib/Dispatch/Queue.swift", f120, sizeof f120},
    {"lib/Dispatch/Time.swift", f121, sizeof f121},
    {"lib/Foundation/AttributedString.swift", f122, sizeof f122},
    {"lib/Foundation/Bridge.swift", f123, sizeof f123},
    {"lib/Foundation/Bundle.swift", f124, sizeof f124},
    {"lib/Foundation/Calendar.swift", f125, sizeof f125},
    {"lib/Foundation/CalendarSearch.swift", f126, sizeof f126},
    {"lib/Foundation/CharacterSet.swift", f127, sizeof f127},
    {"lib/Foundation/Coder.swift", f128, sizeof f128},
    {"lib/Foundation/Collections.swift", f129, sizeof f129},
    {"lib/Foundation/CoreFoundation.swift", f130, sizeof f130},
    {"lib/Foundation/Data.swift", f131, sizeof f131},
    {"lib/Foundation/Date.swift", f132, sizeof f132},
    {"lib/Foundation/DateComponentsFormatter.swift", f133, sizeof f133},
    {"lib/Foundation/DateFormatter.swift", f134, sizeof f134},
    {"lib/Foundation/DatePattern.swift", f135, sizeof f135},
    {"lib/Foundation/DateStyle.swift", f136, sizeof f136},
    {"lib/Foundation/Decimal.swift", f137, sizeof f137},
    {"lib/Foundation/ErrorCodes.swift", f138, sizeof f138},
    {"lib/Foundation/Errors.swift", f139, sizeof f139},
    {"lib/Foundation/Export.swift", f140, sizeof f140},
    {"lib/Foundation/FileManager.swift", f141, sizeof f141},
    {"lib/Foundation/Files.swift", f142, sizeof f142},
    {"lib/Foundation/FormatStyle.swift", f143, sizeof f143},
    {"lib/Foundation/Geometry.swift", f144, sizeof f144},
    {"lib/Foundation/JSONCoders.swift", f145, sizeof f145},
    {"lib/Foundation/JSONText.swift", f146, sizeof f146},
    {"lib/Foundation/Locale.swift", f147, sizeof f147},
    {"lib/Foundation/LocaleNames.swift", f148, sizeof f148},
    {"lib/Foundation/LocaleTables.swift", f149, sizeof f149},
    {"lib/Foundation/Markdown.swift", f150, sizeof f150},
    {"lib/Foundation/Math.swift", f151, sizeof f151},
    {"lib/Foundation/Measurement.swift", f152, sizeof f152},
    {"lib/Foundation/NSAttributedString.swift", f153, sizeof f153},
    {"lib/Foundation/NSString.swift", f154, sizeof f154},
    {"lib/Foundation/Notifications.swift", f155, sizeof f155},
    {"lib/Foundation/NumberFormatter.swift", f156, sizeof f156},
    {"lib/Foundation/NumberText.swift", f157, sizeof f157},
    {"lib/Foundation/Objects.swift", f158, sizeof f158},
    {"lib/Foundation/Operation.swift", f159, sizeof f159},
    {"lib/Foundation/Paths.swift", f160, sizeof f160},
    {"lib/Foundation/Process.swift", f161, sizeof f161},
    {"lib/Foundation/Progress.swift", f162, sizeof f162},
    {"lib/Foundation/PropertyList.swift", f163, sizeof f163},
    {"lib/Foundation/PropertyListCoders.swift", f164, sizeof f164},
    {"lib/Foundation/Ranges.swift", f165, sizeof f165},
    {"lib/Foundation/RegularExpression.swift", f166, sizeof f166},
    {"lib/Foundation/Requests.swift", f167, sizeof f167},
    {"lib/Foundation/RunLoop.swift", f168, sizeof f168},
    {"lib/Foundation/Runtime.swift", f169, sizeof f169},
    {"lib/Foundation/Scanner.swift", f170, sizeof f170},
    {"lib/Foundation/Sharing.swift", f171, sizeof f171},
    {"lib/Foundation/StringEncoding.swift", f172, sizeof f172},
    {"lib/Foundation/StringFormat.swift", f173, sizeof f173},
    {"lib/Foundation/StringMore.swift", f174, sizeof f174},
    {"lib/Foundation/StringSearch.swift", f175, sizeof f175},
    {"lib/Foundation/Thread.swift", f176, sizeof f176},
    {"lib/Foundation/TimeZone.swift", f177, sizeof f177},
    {"lib/Foundation/URL.swift", f178, sizeof f178},
    {"lib/Foundation/URLParts.swift", f179, sizeof f179},
    {"lib/Foundation/URLResource.swift", f180, sizeof f180},
    {"lib/Foundation/UUID.swift", f181, sizeof f181},
    {"lib/Foundation/UserDefaults.swift", f182, sizeof f182},
    {"lib/Native/Named.swift", f183, sizeof f183},
    {"lib/Native/Shapes.swift", f184, sizeof f184},
    {"lib/Native/System.swift", f185, sizeof f185},
    {"lib/Native/Unready.swift", f186, sizeof f186},
    {"lib/Native/Waiting.swift", f187, sizeof f187},
    {"lib/OSLog/OSLog.swift", f188, sizeof f188},
    {"lib/Observation/Observation.swift", f189, sizeof f189},
    {"lib/PackageDescription/PackageDescription.swift", f190, sizeof f190},
    {"lib/PackageDescription/Targets.swift", f191, sizeof f191},
    {"lib/Regex/Engine.swift", f192, sizeof f192},
    {"lib/Regex/Parser.swift", f193, sizeof f193},
    {"lib/Regex/Regex.swift", f194, sizeof f194},
    {"lib/Swift/Array.swift", f195, sizeof f195},
    {"lib/Swift/Codable.swift", f196, sizeof f196},
    {"lib/Swift/Collection.swift", f197, sizeof f197},
    {"lib/Swift/Concurrency.swift", f198, sizeof f198},
    {"lib/Swift/Core.swift", f199, sizeof f199},
    {"lib/Swift/Dictionary.swift", f200, sizeof f200},
    {"lib/Swift/Floats.swift", f201, sizeof f201},
    {"lib/Swift/Integers.swift", f202, sizeof f202},
    {"lib/Swift/KeyPath.swift", f203, sizeof f203},
    {"lib/Swift/Numbers.swift", f204, sizeof f204},
    {"lib/Swift/Optional.swift", f205, sizeof f205},
    {"lib/Swift/Output.swift", f206, sizeof f206},
    {"lib/Swift/Pointers.swift", f207, sizeof f207},
    {"lib/Swift/Range.swift", f208, sizeof f208},
    {"lib/Swift/Sequence.swift", f209, sizeof f209},
    {"lib/Swift/String.swift", f210, sizeof f210},
    {"lib/Swift/Wide.swift", f211, sizeof f211},
    {"lib/os/os.swift", f212, sizeof f212},
    {"modules/AVFAudio/AVFAudio.swift", f213, sizeof f213},
    {"modules/AVFoundation/AVFoundation.swift", f214, sizeof f214},
    {"modules/Accessibility/Accessibility.swift", f215, sizeof f215},
    {"modules/AudioToolbox/AudioToolbox.swift", f216, sizeof f216},
    {"modules/CoreGraphics/Color.swift", f217, sizeof f217},
    {"modules/CoreGraphics/Context.swift", f218, sizeof f218},
    {"modules/CoreGraphics/Corners.swift", f219, sizeof f219},
    {"modules/CoreGraphics/DisplayList.swift", f220, sizeof f220},
    {"modules/CoreGraphics/Image.swift", f221, sizeof f221},
    {"modules/CoreGraphics/Painter.swift", f222, sizeof f222},
    {"modules/CoreGraphics/Path.swift", f223, sizeof f223},
    {"modules/CoreGraphics/Regions.swift", f224, sizeof f224},
    {"modules/CoreMedia/CoreMedia.swift", f225, sizeof f225},
    {"modules/CoreText/CoreText.swift", f226, sizeof f226},
    {"modules/CoreText/Cut.swift", f227, sizeof f227},
    {"modules/CoreText/Drawing.swift", f228, sizeof f228},
    {"modules/CoreText/Font.swift", f229, sizeof f229},
    {"modules/CoreText/Letters.swift", f230, sizeof f230},
    {"modules/CoreVideo/CoreVideo.swift", f231, sizeof f231},
    {"modules/CryptoKit/CryptoKit.swift", f232, sizeof f232},
    {"modules/GameController/GameController.swift", f233, sizeof f233},
    {"modules/ImageIO/ImageIO.swift", f234, sizeof f234},
    {"modules/JavaScriptCore/JavaScriptCore.swift", f235, sizeof f235},
    {"modules/NaturalLanguage/NaturalLanguage.swift", f236, sizeof f236},
    {"modules/Network/Connection.swift", f237, sizeof f237},
    {"modules/Network/Network.swift", f238, sizeof f238},
    {"modules/PDFKit/PDFKit.swift", f239, sizeof f239},
    {"modules/PhotosUI/PhotosUI.swift", f240, sizeof f240},
    {"modules/QuartzCore/Animations.swift", f241, sizeof f241},
    {"modules/QuartzCore/Drawing.swift", f242, sizeof f242},
    {"modules/QuartzCore/Layers.swift", f243, sizeof f243},
    {"modules/QuartzCore/Movement.swift", f244, sizeof f244},
    {"modules/QuickLook/QuickLook.swift", f245, sizeof f245},
    {"modules/SafariServices/SafariServices.swift", f246, sizeof f246},
    {"modules/Security/Security.swift", f247, sizeof f247},
    {"modules/SwiftUI/Accessibility.swift", f248, sizeof f248},
    {"modules/SwiftUI/Animation.swift", f249, sizeof f249},
    {"modules/SwiftUI/Bars.swift", f250, sizeof f250},
    {"modules/SwiftUI/Boxes.swift", f251, sizeof f251},
    {"modules/SwiftUI/Bridge.swift", f252, sizeof f252},
    {"modules/SwiftUI/Controls.swift", f253, sizeof f253},
    {"modules/SwiftUI/Doing.swift", f254, sizeof f254},
    {"modules/SwiftUI/Drawing.swift", f255, sizeof f255},
    {"modules/SwiftUI/Gestures.swift", f256, sizeof f256},
    {"modules/SwiftUI/Glass.swift", f257, sizeof f257},
    {"modules/SwiftUI/Graphics.swift", f258, sizeof f258},
    {"modules/SwiftUI/Host.swift", f259, sizeof f259},
    {"modules/SwiftUI/Hosted.swift", f260, sizeof f260},
    {"modules/SwiftUI/Keys.swift", f261, sizeof f261},
    {"modules/SwiftUI/Layout.swift", f262, sizeof f262},
    {"modules/SwiftUI/Lazy.swift", f263, sizeof f263},
    {"modules/SwiftUI/Looks.swift", f264, sizeof f264},
    {"modules/SwiftUI/Menus.swift", f265, sizeof f265},
    {"modules/SwiftUI/Modifiers.swift", f266, sizeof f266},
    {"modules/SwiftUI/Moving.swift", f267, sizeof f267},
    {"modules/SwiftUI/Nodes.swift", f268, sizeof f268},
    {"modules/SwiftUI/Opening.swift", f269, sizeof f269},
    {"modules/SwiftUI/Phases.swift", f270, sizeof f270},
    {"modules/SwiftUI/Presenting.swift", f271, sizeof f271},
    {"modules/SwiftUI/Pressing.swift", f272, sizeof f272},
    {"modules/SwiftUI/Rows.swift", f273, sizeof f273},
    {"modules/SwiftUI/Scrolling.swift", f274, sizeof f274},
    {"modules/SwiftUI/Shapes.swift", f275, sizeof f275},
    {"modules/SwiftUI/Sides.swift", f276, sizeof f276},
    {"modules/SwiftUI/Spacing.swift", f277, sizeof f277},
    {"modules/SwiftUI/Speaking.swift", f278, sizeof f278},
    {"modules/SwiftUI/Springs.swift", f279, sizeof f279},
    {"modules/SwiftUI/State.swift", f280, sizeof f280},
    {"modules/SwiftUI/Tabs.swift", f281, sizeof f281},
    {"modules/SwiftUI/Text.swift", f282, sizeof f282},
    {"modules/SwiftUI/Touching.swift", f283, sizeof f283},
    {"modules/SwiftUI/Tree.swift", f284, sizeof f284},
    {"modules/SwiftUI/Values.swift", f285, sizeof f285},
    {"modules/SwiftUI/Views.swift", f286, sizeof f286},
    {"modules/SwiftUI/Wheels.swift", f287, sizeof f287},
    {"modules/SwiftUI/Words.swift", f288, sizeof f288},
    {"modules/Testing/Testing.swift", f289, sizeof f289},
    {"modules/UIKit/Accessibility.swift", f290, sizeof f290},
    {"modules/UIKit/Animating.swift", f291, sizeof f291},
    {"modules/UIKit/Application.swift", f292, sizeof f292},
    {"modules/UIKit/Bars.swift", f293, sizeof f293},
    {"modules/UIKit/Calendar.swift", f294, sizeof f294},
    {"modules/UIKit/Choosing.swift", f295, sizeof f295},
    {"modules/UIKit/Coasting.swift", f296, sizeof f296},
    {"modules/UIKit/Constraints.swift", f297, sizeof f297},
    {"modules/UIKit/Controllers.swift", f298, sizeof f298},
    {"modules/UIKit/Controls.swift", f299, sizeof f299},
    {"modules/UIKit/Drawing.swift", f300, sizeof f300},
    {"modules/UIKit/Events.swift", f301, sizeof f301},
    {"modules/UIKit/Fingers.swift", f302, sizeof f302},
    {"modules/UIKit/Gestures.swift", f303, sizeof f303},
    {"modules/UIKit/Interactions.swift", f304, sizeof f304},
    {"modules/UIKit/Keyboard.swift", f305, sizeof f305},
    {"modules/UIKit/Lines.swift", f306, sizeof f306},
    {"modules/UIKit/Looks.swift", f307, sizeof f307},
    {"modules/UIKit/Menus.swift", f308, sizeof f308},
    {"modules/UIKit/Scroll.swift", f309, sizeof f309},
    {"modules/UIKit/Sheets.swift", f310, sizeof f310},
    {"modules/UIKit/Status.swift", f311, sizeof f311},
    {"modules/UIKit/SymbolDrawings.swift", f312, sizeof f312},
    {"modules/UIKit/SymbolSizes.swift", f313, sizeof f313},
    {"modules/UIKit/Symbols.swift", f314, sizeof f314},
    {"modules/UIKit/Text.swift", f315, sizeof f315},
    {"modules/UIKit/TextInput.swift", f316, sizeof f316},
    {"modules/UIKit/Values.swift", f317, sizeof f317},
    {"modules/UIKit/View.swift", f318, sizeof f318},
    {"modules/UIKit/Wheels.swift", f319, sizeof f319},
    {"modules/UniformTypeIdentifiers/UTType.swift", f320, sizeof f320},
    {"modules/UserNotifications/UserNotifications.swift", f321, sizeof f321},
    {"modules/VideoToolbox/VideoToolbox.swift", f322, sizeof f322},
    {"modules/WebKit/WebKit.swift", f323, sizeof f323},
    {"modules/WebRTC/WebRTC.swift", f324, sizeof f324},
    {"modules/XCTest/Assertions.swift", f325, sizeof f325},
    {"modules/XCTest/XCTest.swift", f326, sizeof f326},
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
