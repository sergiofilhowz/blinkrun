// Written by tools/embed.py: the modules in Swift that an app finds.
#include "c.h"
#include <string.h>

static const uint8_t f0[] = {
#embed "../../ios/lib/Combine/Combine.swift"
};
static const uint8_t f1[] = {
#embed "../../ios/lib/Darwin/Apple.swift"
};
static const uint8_t f2[] = {
#embed "../../ios/lib/Darwin/Darwin.swift"
};
static const uint8_t f3[] = {
#embed "../../ios/lib/Darwin/Errors.swift"
};
static const uint8_t f4[] = {
#embed "../../ios/lib/Darwin/Files.swift"
};
static const uint8_t f5[] = {
#embed "../../ios/lib/Darwin/Memory.swift"
};
static const uint8_t f6[] = {
#embed "../../ios/lib/Darwin/Texts.swift"
};
static const uint8_t f7[] = {
#embed "../../ios/lib/Darwin/Threads.swift"
};
static const uint8_t f8[] = {
#embed "../../ios/lib/Darwin/Time.swift"
};
static const uint8_t f9[] = {
#embed "../../ios/lib/Dispatch/Queue.swift"
};
static const uint8_t f10[] = {
#embed "../../ios/lib/Dispatch/Time.swift"
};
static const uint8_t f11[] = {
#embed "../../ios/lib/Foundation/AttributedString.swift"
};
static const uint8_t f12[] = {
#embed "../../ios/lib/Foundation/Bridge.swift"
};
static const uint8_t f13[] = {
#embed "../../ios/lib/Foundation/Bundle.swift"
};
static const uint8_t f14[] = {
#embed "../../ios/lib/Foundation/Calendar.swift"
};
static const uint8_t f15[] = {
#embed "../../ios/lib/Foundation/CalendarSearch.swift"
};
static const uint8_t f16[] = {
#embed "../../ios/lib/Foundation/CharacterSet.swift"
};
static const uint8_t f17[] = {
#embed "../../ios/lib/Foundation/Coder.swift"
};
static const uint8_t f18[] = {
#embed "../../ios/lib/Foundation/Collections.swift"
};
static const uint8_t f19[] = {
#embed "../../ios/lib/Foundation/CoreFoundation.swift"
};
static const uint8_t f20[] = {
#embed "../../ios/lib/Foundation/Data.swift"
};
static const uint8_t f21[] = {
#embed "../../ios/lib/Foundation/Date.swift"
};
static const uint8_t f22[] = {
#embed "../../ios/lib/Foundation/DateComponentsFormatter.swift"
};
static const uint8_t f23[] = {
#embed "../../ios/lib/Foundation/DateFormatter.swift"
};
static const uint8_t f24[] = {
#embed "../../ios/lib/Foundation/DatePattern.swift"
};
static const uint8_t f25[] = {
#embed "../../ios/lib/Foundation/DateStyle.swift"
};
static const uint8_t f26[] = {
#embed "../../ios/lib/Foundation/Decimal.swift"
};
static const uint8_t f27[] = {
#embed "../../ios/lib/Foundation/ErrorCodes.swift"
};
static const uint8_t f28[] = {
#embed "../../ios/lib/Foundation/Errors.swift"
};
static const uint8_t f29[] = {
#embed "../../ios/lib/Foundation/Export.swift"
};
static const uint8_t f30[] = {
#embed "../../ios/lib/Foundation/FileManager.swift"
};
static const uint8_t f31[] = {
#embed "../../ios/lib/Foundation/Files.swift"
};
static const uint8_t f32[] = {
#embed "../../ios/lib/Foundation/FormatStyle.swift"
};
static const uint8_t f33[] = {
#embed "../../ios/lib/Foundation/Geometry.swift"
};
static const uint8_t f34[] = {
#embed "../../ios/lib/Foundation/JSONCoders.swift"
};
static const uint8_t f35[] = {
#embed "../../ios/lib/Foundation/JSONText.swift"
};
static const uint8_t f36[] = {
#embed "../../ios/lib/Foundation/Locale.swift"
};
static const uint8_t f37[] = {
#embed "../../ios/lib/Foundation/LocaleNames.swift"
};
static const uint8_t f38[] = {
#embed "../../ios/lib/Foundation/LocaleTables.swift"
};
static const uint8_t f39[] = {
#embed "../../ios/lib/Foundation/Markdown.swift"
};
static const uint8_t f40[] = {
#embed "../../ios/lib/Foundation/Math.swift"
};
static const uint8_t f41[] = {
#embed "../../ios/lib/Foundation/Measurement.swift"
};
static const uint8_t f42[] = {
#embed "../../ios/lib/Foundation/NSAttributedString.swift"
};
static const uint8_t f43[] = {
#embed "../../ios/lib/Foundation/NSString.swift"
};
static const uint8_t f44[] = {
#embed "../../ios/lib/Foundation/Notifications.swift"
};
static const uint8_t f45[] = {
#embed "../../ios/lib/Foundation/NumberFormatter.swift"
};
static const uint8_t f46[] = {
#embed "../../ios/lib/Foundation/NumberText.swift"
};
static const uint8_t f47[] = {
#embed "../../ios/lib/Foundation/Objects.swift"
};
static const uint8_t f48[] = {
#embed "../../ios/lib/Foundation/Operation.swift"
};
static const uint8_t f49[] = {
#embed "../../ios/lib/Foundation/Paths.swift"
};
static const uint8_t f50[] = {
#embed "../../ios/lib/Foundation/Process.swift"
};
static const uint8_t f51[] = {
#embed "../../ios/lib/Foundation/Progress.swift"
};
static const uint8_t f52[] = {
#embed "../../ios/lib/Foundation/PropertyList.swift"
};
static const uint8_t f53[] = {
#embed "../../ios/lib/Foundation/PropertyListCoders.swift"
};
static const uint8_t f54[] = {
#embed "../../ios/lib/Foundation/Ranges.swift"
};
static const uint8_t f55[] = {
#embed "../../ios/lib/Foundation/RegularExpression.swift"
};
static const uint8_t f56[] = {
#embed "../../ios/lib/Foundation/Requests.swift"
};
static const uint8_t f57[] = {
#embed "../../ios/lib/Foundation/RunLoop.swift"
};
static const uint8_t f58[] = {
#embed "../../ios/lib/Foundation/Runtime.swift"
};
static const uint8_t f59[] = {
#embed "../../ios/lib/Foundation/Scanner.swift"
};
static const uint8_t f60[] = {
#embed "../../ios/lib/Foundation/Sharing.swift"
};
static const uint8_t f61[] = {
#embed "../../ios/lib/Foundation/StringEncoding.swift"
};
static const uint8_t f62[] = {
#embed "../../ios/lib/Foundation/StringFormat.swift"
};
static const uint8_t f63[] = {
#embed "../../ios/lib/Foundation/StringMore.swift"
};
static const uint8_t f64[] = {
#embed "../../ios/lib/Foundation/StringSearch.swift"
};
static const uint8_t f65[] = {
#embed "../../ios/lib/Foundation/Thread.swift"
};
static const uint8_t f66[] = {
#embed "../../ios/lib/Foundation/TimeZone.swift"
};
static const uint8_t f67[] = {
#embed "../../ios/lib/Foundation/URL.swift"
};
static const uint8_t f68[] = {
#embed "../../ios/lib/Foundation/URLParts.swift"
};
static const uint8_t f69[] = {
#embed "../../ios/lib/Foundation/URLResource.swift"
};
static const uint8_t f70[] = {
#embed "../../ios/lib/Foundation/UUID.swift"
};
static const uint8_t f71[] = {
#embed "../../ios/lib/Foundation/UserDefaults.swift"
};
static const uint8_t f72[] = {
#embed "../../ios/lib/Native/Named.swift"
};
static const uint8_t f73[] = {
#embed "../../ios/lib/Native/Shapes.swift"
};
static const uint8_t f74[] = {
#embed "../../ios/lib/Native/System.swift"
};
static const uint8_t f75[] = {
#embed "../../ios/lib/Native/Unready.swift"
};
static const uint8_t f76[] = {
#embed "../../ios/lib/Native/Waiting.swift"
};
static const uint8_t f77[] = {
#embed "../../ios/lib/OSLog/OSLog.swift"
};
static const uint8_t f78[] = {
#embed "../../ios/lib/Observation/Observation.swift"
};
static const uint8_t f79[] = {
#embed "../../ios/lib/PackageDescription/PackageDescription.swift"
};
static const uint8_t f80[] = {
#embed "../../ios/lib/PackageDescription/Targets.swift"
};
static const uint8_t f81[] = {
#embed "../../ios/lib/Regex/Engine.swift"
};
static const uint8_t f82[] = {
#embed "../../ios/lib/Regex/Parser.swift"
};
static const uint8_t f83[] = {
#embed "../../ios/lib/Regex/Regex.swift"
};
static const uint8_t f84[] = {
#embed "../../ios/lib/Swift/Array.swift"
};
static const uint8_t f85[] = {
#embed "../../ios/lib/Swift/Codable.swift"
};
static const uint8_t f86[] = {
#embed "../../ios/lib/Swift/Collection.swift"
};
static const uint8_t f87[] = {
#embed "../../ios/lib/Swift/Concurrency.swift"
};
static const uint8_t f88[] = {
#embed "../../ios/lib/Swift/Core.swift"
};
static const uint8_t f89[] = {
#embed "../../ios/lib/Swift/Dictionary.swift"
};
static const uint8_t f90[] = {
#embed "../../ios/lib/Swift/Floats.swift"
};
static const uint8_t f91[] = {
#embed "../../ios/lib/Swift/Integers.swift"
};
static const uint8_t f92[] = {
#embed "../../ios/lib/Swift/KeyPath.swift"
};
static const uint8_t f93[] = {
#embed "../../ios/lib/Swift/Numbers.swift"
};
static const uint8_t f94[] = {
#embed "../../ios/lib/Swift/Optional.swift"
};
static const uint8_t f95[] = {
#embed "../../ios/lib/Swift/Output.swift"
};
static const uint8_t f96[] = {
#embed "../../ios/lib/Swift/Pointers.swift"
};
static const uint8_t f97[] = {
#embed "../../ios/lib/Swift/Range.swift"
};
static const uint8_t f98[] = {
#embed "../../ios/lib/Swift/Sequence.swift"
};
static const uint8_t f99[] = {
#embed "../../ios/lib/Swift/String.swift"
};
static const uint8_t f100[] = {
#embed "../../ios/lib/Swift/Wide.swift"
};
static const uint8_t f101[] = {
#embed "../../ios/lib/os/os.swift"
};
static const uint8_t f102[] = {
#embed "../../ios/modules/AVFAudio/AVFAudio.swift"
};
static const uint8_t f103[] = {
#embed "../../ios/modules/AVFoundation/AVFoundation.swift"
};
static const uint8_t f104[] = {
#embed "../../ios/modules/Accessibility/Accessibility.swift"
};
static const uint8_t f105[] = {
#embed "../../ios/modules/AudioToolbox/AudioToolbox.swift"
};
static const uint8_t f106[] = {
#embed "../../ios/modules/CoreGraphics/Color.swift"
};
static const uint8_t f107[] = {
#embed "../../ios/modules/CoreGraphics/Context.swift"
};
static const uint8_t f108[] = {
#embed "../../ios/modules/CoreGraphics/Corners.swift"
};
static const uint8_t f109[] = {
#embed "../../ios/modules/CoreGraphics/DisplayList.swift"
};
static const uint8_t f110[] = {
#embed "../../ios/modules/CoreGraphics/Image.swift"
};
static const uint8_t f111[] = {
#embed "../../ios/modules/CoreGraphics/Painter.swift"
};
static const uint8_t f112[] = {
#embed "../../ios/modules/CoreGraphics/Path.swift"
};
static const uint8_t f113[] = {
#embed "../../ios/modules/CoreGraphics/Regions.swift"
};
static const uint8_t f114[] = {
#embed "../../ios/modules/CoreMedia/CoreMedia.swift"
};
static const uint8_t f115[] = {
#embed "../../ios/modules/CoreText/CoreText.swift"
};
static const uint8_t f116[] = {
#embed "../../ios/modules/CoreText/Cut.swift"
};
static const uint8_t f117[] = {
#embed "../../ios/modules/CoreText/Drawing.swift"
};
static const uint8_t f118[] = {
#embed "../../ios/modules/CoreText/Font.swift"
};
static const uint8_t f119[] = {
#embed "../../ios/modules/CoreText/Letters.swift"
};
static const uint8_t f120[] = {
#embed "../../ios/modules/CoreVideo/CoreVideo.swift"
};
static const uint8_t f121[] = {
#embed "../../ios/modules/CryptoKit/CryptoKit.swift"
};
static const uint8_t f122[] = {
#embed "../../ios/modules/GameController/GameController.swift"
};
static const uint8_t f123[] = {
#embed "../../ios/modules/ImageIO/ImageIO.swift"
};
static const uint8_t f124[] = {
#embed "../../ios/modules/JavaScriptCore/JavaScriptCore.swift"
};
static const uint8_t f125[] = {
#embed "../../ios/modules/NaturalLanguage/NaturalLanguage.swift"
};
static const uint8_t f126[] = {
#embed "../../ios/modules/Network/Connection.swift"
};
static const uint8_t f127[] = {
#embed "../../ios/modules/Network/Network.swift"
};
static const uint8_t f128[] = {
#embed "../../ios/modules/PDFKit/PDFKit.swift"
};
static const uint8_t f129[] = {
#embed "../../ios/modules/PhotosUI/PhotosUI.swift"
};
static const uint8_t f130[] = {
#embed "../../ios/modules/QuartzCore/Animations.swift"
};
static const uint8_t f131[] = {
#embed "../../ios/modules/QuartzCore/Drawing.swift"
};
static const uint8_t f132[] = {
#embed "../../ios/modules/QuartzCore/Layers.swift"
};
static const uint8_t f133[] = {
#embed "../../ios/modules/QuartzCore/Movement.swift"
};
static const uint8_t f134[] = {
#embed "../../ios/modules/QuickLook/QuickLook.swift"
};
static const uint8_t f135[] = {
#embed "../../ios/modules/SafariServices/SafariServices.swift"
};
static const uint8_t f136[] = {
#embed "../../ios/modules/Security/Security.swift"
};
static const uint8_t f137[] = {
#embed "../../ios/modules/SwiftUI/Accessibility.swift"
};
static const uint8_t f138[] = {
#embed "../../ios/modules/SwiftUI/Animation.swift"
};
static const uint8_t f139[] = {
#embed "../../ios/modules/SwiftUI/Bars.swift"
};
static const uint8_t f140[] = {
#embed "../../ios/modules/SwiftUI/Boxes.swift"
};
static const uint8_t f141[] = {
#embed "../../ios/modules/SwiftUI/Bridge.swift"
};
static const uint8_t f142[] = {
#embed "../../ios/modules/SwiftUI/Controls.swift"
};
static const uint8_t f143[] = {
#embed "../../ios/modules/SwiftUI/Doing.swift"
};
static const uint8_t f144[] = {
#embed "../../ios/modules/SwiftUI/Drawing.swift"
};
static const uint8_t f145[] = {
#embed "../../ios/modules/SwiftUI/Gestures.swift"
};
static const uint8_t f146[] = {
#embed "../../ios/modules/SwiftUI/Glass.swift"
};
static const uint8_t f147[] = {
#embed "../../ios/modules/SwiftUI/Graphics.swift"
};
static const uint8_t f148[] = {
#embed "../../ios/modules/SwiftUI/Host.swift"
};
static const uint8_t f149[] = {
#embed "../../ios/modules/SwiftUI/Hosted.swift"
};
static const uint8_t f150[] = {
#embed "../../ios/modules/SwiftUI/Keys.swift"
};
static const uint8_t f151[] = {
#embed "../../ios/modules/SwiftUI/Layout.swift"
};
static const uint8_t f152[] = {
#embed "../../ios/modules/SwiftUI/Lazy.swift"
};
static const uint8_t f153[] = {
#embed "../../ios/modules/SwiftUI/Looks.swift"
};
static const uint8_t f154[] = {
#embed "../../ios/modules/SwiftUI/Menus.swift"
};
static const uint8_t f155[] = {
#embed "../../ios/modules/SwiftUI/Modifiers.swift"
};
static const uint8_t f156[] = {
#embed "../../ios/modules/SwiftUI/Moving.swift"
};
static const uint8_t f157[] = {
#embed "../../ios/modules/SwiftUI/Nodes.swift"
};
static const uint8_t f158[] = {
#embed "../../ios/modules/SwiftUI/Opening.swift"
};
static const uint8_t f159[] = {
#embed "../../ios/modules/SwiftUI/Phases.swift"
};
static const uint8_t f160[] = {
#embed "../../ios/modules/SwiftUI/Presenting.swift"
};
static const uint8_t f161[] = {
#embed "../../ios/modules/SwiftUI/Pressing.swift"
};
static const uint8_t f162[] = {
#embed "../../ios/modules/SwiftUI/Rows.swift"
};
static const uint8_t f163[] = {
#embed "../../ios/modules/SwiftUI/Scrolling.swift"
};
static const uint8_t f164[] = {
#embed "../../ios/modules/SwiftUI/Shapes.swift"
};
static const uint8_t f165[] = {
#embed "../../ios/modules/SwiftUI/Sides.swift"
};
static const uint8_t f166[] = {
#embed "../../ios/modules/SwiftUI/Spacing.swift"
};
static const uint8_t f167[] = {
#embed "../../ios/modules/SwiftUI/Speaking.swift"
};
static const uint8_t f168[] = {
#embed "../../ios/modules/SwiftUI/Springs.swift"
};
static const uint8_t f169[] = {
#embed "../../ios/modules/SwiftUI/State.swift"
};
static const uint8_t f170[] = {
#embed "../../ios/modules/SwiftUI/Tabs.swift"
};
static const uint8_t f171[] = {
#embed "../../ios/modules/SwiftUI/Text.swift"
};
static const uint8_t f172[] = {
#embed "../../ios/modules/SwiftUI/Touching.swift"
};
static const uint8_t f173[] = {
#embed "../../ios/modules/SwiftUI/Tree.swift"
};
static const uint8_t f174[] = {
#embed "../../ios/modules/SwiftUI/Values.swift"
};
static const uint8_t f175[] = {
#embed "../../ios/modules/SwiftUI/Views.swift"
};
static const uint8_t f176[] = {
#embed "../../ios/modules/SwiftUI/Wheels.swift"
};
static const uint8_t f177[] = {
#embed "../../ios/modules/SwiftUI/Words.swift"
};
static const uint8_t f178[] = {
#embed "../../ios/modules/Testing/Testing.swift"
};
static const uint8_t f179[] = {
#embed "../../ios/modules/UIKit/Accessibility.swift"
};
static const uint8_t f180[] = {
#embed "../../ios/modules/UIKit/Animating.swift"
};
static const uint8_t f181[] = {
#embed "../../ios/modules/UIKit/Application.swift"
};
static const uint8_t f182[] = {
#embed "../../ios/modules/UIKit/Bars.swift"
};
static const uint8_t f183[] = {
#embed "../../ios/modules/UIKit/Calendar.swift"
};
static const uint8_t f184[] = {
#embed "../../ios/modules/UIKit/Choosing.swift"
};
static const uint8_t f185[] = {
#embed "../../ios/modules/UIKit/Coasting.swift"
};
static const uint8_t f186[] = {
#embed "../../ios/modules/UIKit/Constraints.swift"
};
static const uint8_t f187[] = {
#embed "../../ios/modules/UIKit/Controllers.swift"
};
static const uint8_t f188[] = {
#embed "../../ios/modules/UIKit/Controls.swift"
};
static const uint8_t f189[] = {
#embed "../../ios/modules/UIKit/Drawing.swift"
};
static const uint8_t f190[] = {
#embed "../../ios/modules/UIKit/Events.swift"
};
static const uint8_t f191[] = {
#embed "../../ios/modules/UIKit/Fingers.swift"
};
static const uint8_t f192[] = {
#embed "../../ios/modules/UIKit/Gestures.swift"
};
static const uint8_t f193[] = {
#embed "../../ios/modules/UIKit/Interactions.swift"
};
static const uint8_t f194[] = {
#embed "../../ios/modules/UIKit/Keyboard.swift"
};
static const uint8_t f195[] = {
#embed "../../ios/modules/UIKit/Lines.swift"
};
static const uint8_t f196[] = {
#embed "../../ios/modules/UIKit/Looks.swift"
};
static const uint8_t f197[] = {
#embed "../../ios/modules/UIKit/Menus.swift"
};
static const uint8_t f198[] = {
#embed "../../ios/modules/UIKit/Scroll.swift"
};
static const uint8_t f199[] = {
#embed "../../ios/modules/UIKit/Sheets.swift"
};
static const uint8_t f200[] = {
#embed "../../ios/modules/UIKit/Status.swift"
};
static const uint8_t f201[] = {
#embed "../../ios/modules/UIKit/SymbolDrawings.swift"
};
static const uint8_t f202[] = {
#embed "../../ios/modules/UIKit/SymbolSizes.swift"
};
static const uint8_t f203[] = {
#embed "../../ios/modules/UIKit/Symbols.swift"
};
static const uint8_t f204[] = {
#embed "../../ios/modules/UIKit/Text.swift"
};
static const uint8_t f205[] = {
#embed "../../ios/modules/UIKit/TextInput.swift"
};
static const uint8_t f206[] = {
#embed "../../ios/modules/UIKit/Values.swift"
};
static const uint8_t f207[] = {
#embed "../../ios/modules/UIKit/View.swift"
};
static const uint8_t f208[] = {
#embed "../../ios/modules/UIKit/Wheels.swift"
};
static const uint8_t f209[] = {
#embed "../../ios/modules/UniformTypeIdentifiers/UTType.swift"
};
static const uint8_t f210[] = {
#embed "../../ios/modules/UserNotifications/UserNotifications.swift"
};
static const uint8_t f211[] = {
#embed "../../ios/modules/VideoToolbox/VideoToolbox.swift"
};
static const uint8_t f212[] = {
#embed "../../ios/modules/WebKit/WebKit.swift"
};
static const uint8_t f213[] = {
#embed "../../ios/modules/WebRTC/WebRTC.swift"
};
static const uint8_t f214[] = {
#embed "../../ios/modules/XCTest/Assertions.swift"
};
static const uint8_t f215[] = {
#embed "../../ios/modules/XCTest/XCTest.swift"
};

static const struct {
  const char *name;
  const uint8_t *text;
  size_t length;
} files[] = {
    {"lib/Combine/Combine.swift", f0, sizeof f0},
    {"lib/Darwin/Apple.swift", f1, sizeof f1},
    {"lib/Darwin/Darwin.swift", f2, sizeof f2},
    {"lib/Darwin/Errors.swift", f3, sizeof f3},
    {"lib/Darwin/Files.swift", f4, sizeof f4},
    {"lib/Darwin/Memory.swift", f5, sizeof f5},
    {"lib/Darwin/Texts.swift", f6, sizeof f6},
    {"lib/Darwin/Threads.swift", f7, sizeof f7},
    {"lib/Darwin/Time.swift", f8, sizeof f8},
    {"lib/Dispatch/Queue.swift", f9, sizeof f9},
    {"lib/Dispatch/Time.swift", f10, sizeof f10},
    {"lib/Foundation/AttributedString.swift", f11, sizeof f11},
    {"lib/Foundation/Bridge.swift", f12, sizeof f12},
    {"lib/Foundation/Bundle.swift", f13, sizeof f13},
    {"lib/Foundation/Calendar.swift", f14, sizeof f14},
    {"lib/Foundation/CalendarSearch.swift", f15, sizeof f15},
    {"lib/Foundation/CharacterSet.swift", f16, sizeof f16},
    {"lib/Foundation/Coder.swift", f17, sizeof f17},
    {"lib/Foundation/Collections.swift", f18, sizeof f18},
    {"lib/Foundation/CoreFoundation.swift", f19, sizeof f19},
    {"lib/Foundation/Data.swift", f20, sizeof f20},
    {"lib/Foundation/Date.swift", f21, sizeof f21},
    {"lib/Foundation/DateComponentsFormatter.swift", f22, sizeof f22},
    {"lib/Foundation/DateFormatter.swift", f23, sizeof f23},
    {"lib/Foundation/DatePattern.swift", f24, sizeof f24},
    {"lib/Foundation/DateStyle.swift", f25, sizeof f25},
    {"lib/Foundation/Decimal.swift", f26, sizeof f26},
    {"lib/Foundation/ErrorCodes.swift", f27, sizeof f27},
    {"lib/Foundation/Errors.swift", f28, sizeof f28},
    {"lib/Foundation/Export.swift", f29, sizeof f29},
    {"lib/Foundation/FileManager.swift", f30, sizeof f30},
    {"lib/Foundation/Files.swift", f31, sizeof f31},
    {"lib/Foundation/FormatStyle.swift", f32, sizeof f32},
    {"lib/Foundation/Geometry.swift", f33, sizeof f33},
    {"lib/Foundation/JSONCoders.swift", f34, sizeof f34},
    {"lib/Foundation/JSONText.swift", f35, sizeof f35},
    {"lib/Foundation/Locale.swift", f36, sizeof f36},
    {"lib/Foundation/LocaleNames.swift", f37, sizeof f37},
    {"lib/Foundation/LocaleTables.swift", f38, sizeof f38},
    {"lib/Foundation/Markdown.swift", f39, sizeof f39},
    {"lib/Foundation/Math.swift", f40, sizeof f40},
    {"lib/Foundation/Measurement.swift", f41, sizeof f41},
    {"lib/Foundation/NSAttributedString.swift", f42, sizeof f42},
    {"lib/Foundation/NSString.swift", f43, sizeof f43},
    {"lib/Foundation/Notifications.swift", f44, sizeof f44},
    {"lib/Foundation/NumberFormatter.swift", f45, sizeof f45},
    {"lib/Foundation/NumberText.swift", f46, sizeof f46},
    {"lib/Foundation/Objects.swift", f47, sizeof f47},
    {"lib/Foundation/Operation.swift", f48, sizeof f48},
    {"lib/Foundation/Paths.swift", f49, sizeof f49},
    {"lib/Foundation/Process.swift", f50, sizeof f50},
    {"lib/Foundation/Progress.swift", f51, sizeof f51},
    {"lib/Foundation/PropertyList.swift", f52, sizeof f52},
    {"lib/Foundation/PropertyListCoders.swift", f53, sizeof f53},
    {"lib/Foundation/Ranges.swift", f54, sizeof f54},
    {"lib/Foundation/RegularExpression.swift", f55, sizeof f55},
    {"lib/Foundation/Requests.swift", f56, sizeof f56},
    {"lib/Foundation/RunLoop.swift", f57, sizeof f57},
    {"lib/Foundation/Runtime.swift", f58, sizeof f58},
    {"lib/Foundation/Scanner.swift", f59, sizeof f59},
    {"lib/Foundation/Sharing.swift", f60, sizeof f60},
    {"lib/Foundation/StringEncoding.swift", f61, sizeof f61},
    {"lib/Foundation/StringFormat.swift", f62, sizeof f62},
    {"lib/Foundation/StringMore.swift", f63, sizeof f63},
    {"lib/Foundation/StringSearch.swift", f64, sizeof f64},
    {"lib/Foundation/Thread.swift", f65, sizeof f65},
    {"lib/Foundation/TimeZone.swift", f66, sizeof f66},
    {"lib/Foundation/URL.swift", f67, sizeof f67},
    {"lib/Foundation/URLParts.swift", f68, sizeof f68},
    {"lib/Foundation/URLResource.swift", f69, sizeof f69},
    {"lib/Foundation/UUID.swift", f70, sizeof f70},
    {"lib/Foundation/UserDefaults.swift", f71, sizeof f71},
    {"lib/Native/Named.swift", f72, sizeof f72},
    {"lib/Native/Shapes.swift", f73, sizeof f73},
    {"lib/Native/System.swift", f74, sizeof f74},
    {"lib/Native/Unready.swift", f75, sizeof f75},
    {"lib/Native/Waiting.swift", f76, sizeof f76},
    {"lib/OSLog/OSLog.swift", f77, sizeof f77},
    {"lib/Observation/Observation.swift", f78, sizeof f78},
    {"lib/PackageDescription/PackageDescription.swift", f79, sizeof f79},
    {"lib/PackageDescription/Targets.swift", f80, sizeof f80},
    {"lib/Regex/Engine.swift", f81, sizeof f81},
    {"lib/Regex/Parser.swift", f82, sizeof f82},
    {"lib/Regex/Regex.swift", f83, sizeof f83},
    {"lib/Swift/Array.swift", f84, sizeof f84},
    {"lib/Swift/Codable.swift", f85, sizeof f85},
    {"lib/Swift/Collection.swift", f86, sizeof f86},
    {"lib/Swift/Concurrency.swift", f87, sizeof f87},
    {"lib/Swift/Core.swift", f88, sizeof f88},
    {"lib/Swift/Dictionary.swift", f89, sizeof f89},
    {"lib/Swift/Floats.swift", f90, sizeof f90},
    {"lib/Swift/Integers.swift", f91, sizeof f91},
    {"lib/Swift/KeyPath.swift", f92, sizeof f92},
    {"lib/Swift/Numbers.swift", f93, sizeof f93},
    {"lib/Swift/Optional.swift", f94, sizeof f94},
    {"lib/Swift/Output.swift", f95, sizeof f95},
    {"lib/Swift/Pointers.swift", f96, sizeof f96},
    {"lib/Swift/Range.swift", f97, sizeof f97},
    {"lib/Swift/Sequence.swift", f98, sizeof f98},
    {"lib/Swift/String.swift", f99, sizeof f99},
    {"lib/Swift/Wide.swift", f100, sizeof f100},
    {"lib/os/os.swift", f101, sizeof f101},
    {"modules/AVFAudio/AVFAudio.swift", f102, sizeof f102},
    {"modules/AVFoundation/AVFoundation.swift", f103, sizeof f103},
    {"modules/Accessibility/Accessibility.swift", f104, sizeof f104},
    {"modules/AudioToolbox/AudioToolbox.swift", f105, sizeof f105},
    {"modules/CoreGraphics/Color.swift", f106, sizeof f106},
    {"modules/CoreGraphics/Context.swift", f107, sizeof f107},
    {"modules/CoreGraphics/Corners.swift", f108, sizeof f108},
    {"modules/CoreGraphics/DisplayList.swift", f109, sizeof f109},
    {"modules/CoreGraphics/Image.swift", f110, sizeof f110},
    {"modules/CoreGraphics/Painter.swift", f111, sizeof f111},
    {"modules/CoreGraphics/Path.swift", f112, sizeof f112},
    {"modules/CoreGraphics/Regions.swift", f113, sizeof f113},
    {"modules/CoreMedia/CoreMedia.swift", f114, sizeof f114},
    {"modules/CoreText/CoreText.swift", f115, sizeof f115},
    {"modules/CoreText/Cut.swift", f116, sizeof f116},
    {"modules/CoreText/Drawing.swift", f117, sizeof f117},
    {"modules/CoreText/Font.swift", f118, sizeof f118},
    {"modules/CoreText/Letters.swift", f119, sizeof f119},
    {"modules/CoreVideo/CoreVideo.swift", f120, sizeof f120},
    {"modules/CryptoKit/CryptoKit.swift", f121, sizeof f121},
    {"modules/GameController/GameController.swift", f122, sizeof f122},
    {"modules/ImageIO/ImageIO.swift", f123, sizeof f123},
    {"modules/JavaScriptCore/JavaScriptCore.swift", f124, sizeof f124},
    {"modules/NaturalLanguage/NaturalLanguage.swift", f125, sizeof f125},
    {"modules/Network/Connection.swift", f126, sizeof f126},
    {"modules/Network/Network.swift", f127, sizeof f127},
    {"modules/PDFKit/PDFKit.swift", f128, sizeof f128},
    {"modules/PhotosUI/PhotosUI.swift", f129, sizeof f129},
    {"modules/QuartzCore/Animations.swift", f130, sizeof f130},
    {"modules/QuartzCore/Drawing.swift", f131, sizeof f131},
    {"modules/QuartzCore/Layers.swift", f132, sizeof f132},
    {"modules/QuartzCore/Movement.swift", f133, sizeof f133},
    {"modules/QuickLook/QuickLook.swift", f134, sizeof f134},
    {"modules/SafariServices/SafariServices.swift", f135, sizeof f135},
    {"modules/Security/Security.swift", f136, sizeof f136},
    {"modules/SwiftUI/Accessibility.swift", f137, sizeof f137},
    {"modules/SwiftUI/Animation.swift", f138, sizeof f138},
    {"modules/SwiftUI/Bars.swift", f139, sizeof f139},
    {"modules/SwiftUI/Boxes.swift", f140, sizeof f140},
    {"modules/SwiftUI/Bridge.swift", f141, sizeof f141},
    {"modules/SwiftUI/Controls.swift", f142, sizeof f142},
    {"modules/SwiftUI/Doing.swift", f143, sizeof f143},
    {"modules/SwiftUI/Drawing.swift", f144, sizeof f144},
    {"modules/SwiftUI/Gestures.swift", f145, sizeof f145},
    {"modules/SwiftUI/Glass.swift", f146, sizeof f146},
    {"modules/SwiftUI/Graphics.swift", f147, sizeof f147},
    {"modules/SwiftUI/Host.swift", f148, sizeof f148},
    {"modules/SwiftUI/Hosted.swift", f149, sizeof f149},
    {"modules/SwiftUI/Keys.swift", f150, sizeof f150},
    {"modules/SwiftUI/Layout.swift", f151, sizeof f151},
    {"modules/SwiftUI/Lazy.swift", f152, sizeof f152},
    {"modules/SwiftUI/Looks.swift", f153, sizeof f153},
    {"modules/SwiftUI/Menus.swift", f154, sizeof f154},
    {"modules/SwiftUI/Modifiers.swift", f155, sizeof f155},
    {"modules/SwiftUI/Moving.swift", f156, sizeof f156},
    {"modules/SwiftUI/Nodes.swift", f157, sizeof f157},
    {"modules/SwiftUI/Opening.swift", f158, sizeof f158},
    {"modules/SwiftUI/Phases.swift", f159, sizeof f159},
    {"modules/SwiftUI/Presenting.swift", f160, sizeof f160},
    {"modules/SwiftUI/Pressing.swift", f161, sizeof f161},
    {"modules/SwiftUI/Rows.swift", f162, sizeof f162},
    {"modules/SwiftUI/Scrolling.swift", f163, sizeof f163},
    {"modules/SwiftUI/Shapes.swift", f164, sizeof f164},
    {"modules/SwiftUI/Sides.swift", f165, sizeof f165},
    {"modules/SwiftUI/Spacing.swift", f166, sizeof f166},
    {"modules/SwiftUI/Speaking.swift", f167, sizeof f167},
    {"modules/SwiftUI/Springs.swift", f168, sizeof f168},
    {"modules/SwiftUI/State.swift", f169, sizeof f169},
    {"modules/SwiftUI/Tabs.swift", f170, sizeof f170},
    {"modules/SwiftUI/Text.swift", f171, sizeof f171},
    {"modules/SwiftUI/Touching.swift", f172, sizeof f172},
    {"modules/SwiftUI/Tree.swift", f173, sizeof f173},
    {"modules/SwiftUI/Values.swift", f174, sizeof f174},
    {"modules/SwiftUI/Views.swift", f175, sizeof f175},
    {"modules/SwiftUI/Wheels.swift", f176, sizeof f176},
    {"modules/SwiftUI/Words.swift", f177, sizeof f177},
    {"modules/Testing/Testing.swift", f178, sizeof f178},
    {"modules/UIKit/Accessibility.swift", f179, sizeof f179},
    {"modules/UIKit/Animating.swift", f180, sizeof f180},
    {"modules/UIKit/Application.swift", f181, sizeof f181},
    {"modules/UIKit/Bars.swift", f182, sizeof f182},
    {"modules/UIKit/Calendar.swift", f183, sizeof f183},
    {"modules/UIKit/Choosing.swift", f184, sizeof f184},
    {"modules/UIKit/Coasting.swift", f185, sizeof f185},
    {"modules/UIKit/Constraints.swift", f186, sizeof f186},
    {"modules/UIKit/Controllers.swift", f187, sizeof f187},
    {"modules/UIKit/Controls.swift", f188, sizeof f188},
    {"modules/UIKit/Drawing.swift", f189, sizeof f189},
    {"modules/UIKit/Events.swift", f190, sizeof f190},
    {"modules/UIKit/Fingers.swift", f191, sizeof f191},
    {"modules/UIKit/Gestures.swift", f192, sizeof f192},
    {"modules/UIKit/Interactions.swift", f193, sizeof f193},
    {"modules/UIKit/Keyboard.swift", f194, sizeof f194},
    {"modules/UIKit/Lines.swift", f195, sizeof f195},
    {"modules/UIKit/Looks.swift", f196, sizeof f196},
    {"modules/UIKit/Menus.swift", f197, sizeof f197},
    {"modules/UIKit/Scroll.swift", f198, sizeof f198},
    {"modules/UIKit/Sheets.swift", f199, sizeof f199},
    {"modules/UIKit/Status.swift", f200, sizeof f200},
    {"modules/UIKit/SymbolDrawings.swift", f201, sizeof f201},
    {"modules/UIKit/SymbolSizes.swift", f202, sizeof f202},
    {"modules/UIKit/Symbols.swift", f203, sizeof f203},
    {"modules/UIKit/Text.swift", f204, sizeof f204},
    {"modules/UIKit/TextInput.swift", f205, sizeof f205},
    {"modules/UIKit/Values.swift", f206, sizeof f206},
    {"modules/UIKit/View.swift", f207, sizeof f207},
    {"modules/UIKit/Wheels.swift", f208, sizeof f208},
    {"modules/UniformTypeIdentifiers/UTType.swift", f209, sizeof f209},
    {"modules/UserNotifications/UserNotifications.swift", f210, sizeof f210},
    {"modules/VideoToolbox/VideoToolbox.swift", f211, sizeof f211},
    {"modules/WebKit/WebKit.swift", f212, sizeof f212},
    {"modules/WebRTC/WebRTC.swift", f213, sizeof f213},
    {"modules/XCTest/Assertions.swift", f214, sizeof f214},
    {"modules/XCTest/XCTest.swift", f215, sizeof f215},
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
