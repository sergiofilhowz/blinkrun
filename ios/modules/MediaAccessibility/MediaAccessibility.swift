@_exported import CoreGraphics
@_exported import CoreText
@_exported import Foundation

// How the person wants captions to look, and whether a film may flash. These are what a phone has until somebody changes them.

public let kMACaptionAppearanceSettingsChangedNotification = "MACaptionAppearanceSettingsChangedNotification" as CFString, kMAAudibleMediaSettingsChangedNotification = "MAAudibleMediaSettingsChangedNotification" as CFString
public let MAMediaCharacteristicDescribesMusicAndSoundForAccessibility = "public.accessibility.describes-music-and-sound" as CFString, MAMediaCharacteristicTranscribesSpokenDialogForAccessibility = "public.accessibility.transcribes-spoken-dialog" as CFString
@_foreign public enum MACaptionAppearanceDomain: CFIndex, Sendable { case `default`, user }
@_foreign public enum MACaptionAppearanceDisplayType: CFIndex, Sendable { case forcedOnly, automatic, alwaysOn }
@_foreign public enum MACaptionAppearanceBehavior: CFIndex, Sendable { case useValue, useContentIfAvailable }
@_foreign public enum MACaptionAppearanceFontStyle: CFIndex, Sendable { case `default`, monospacedWithSerif, proportionalWithSerif, monospacedWithoutSerif, proportionalWithoutSerif, casual, cursive, smallCapital }
@_foreign public enum MACaptionAppearanceTextEdgeStyle: CFIndex, Sendable { case undefined, none, raised, depressed, uniform, dropShadow }
public typealias Behavior = UnsafeMutablePointer<MACaptionAppearanceBehavior>
nonisolated(unsafe) private var shown = MACaptionAppearanceDisplayType.automatic, languages: [MACaptionAppearanceDomain: [String]] = [:]
private func grey(_ w: CGFloat) -> CGColor { CGColor(srgbRed: w, green: w, blue: w, alpha: 1) }
public func MACaptionAppearanceGetDisplayType(_ d: MACaptionAppearanceDomain) -> MACaptionAppearanceDisplayType { shown }
public func MACaptionAppearanceSetDisplayType(_ d: MACaptionAppearanceDomain, _ t: MACaptionAppearanceDisplayType) { if d == .user { shown = t } }
public func MACaptionAppearanceAddSelectedLanguage(_ d: MACaptionAppearanceDomain, _ l: CFString) -> Bool { let s = l as String; languages[d, default: []].removeAll { $0 == s }; languages[d, default: []].insert(s, at: 0); return true }
public func MACaptionAppearanceCopySelectedLanguages(_ d: MACaptionAppearanceDomain) -> Unmanaged<CFArray> { .passRetained((languages[d] ?? []) as CFArray) }
public func MACaptionAppearanceCopyPreferredCaptioningMediaCharacteristics(_ d: MACaptionAppearanceDomain) -> Unmanaged<CFArray> { .passRetained([] as CFArray) }
public func MACaptionAppearanceCopyForegroundColor(_ d: MACaptionAppearanceDomain, _ b: Behavior?) -> Unmanaged<CGColor> { b?.pointee = .useContentIfAvailable; return .passRetained(grey(1)) }
public func MACaptionAppearanceCopyBackgroundColor(_ d: MACaptionAppearanceDomain, _ b: Behavior?) -> Unmanaged<CGColor> { b?.pointee = .useContentIfAvailable; return .passRetained(grey(0)) }
public func MACaptionAppearanceCopyWindowColor(_ d: MACaptionAppearanceDomain, _ b: Behavior?) -> Unmanaged<CGColor> { b?.pointee = .useContentIfAvailable; return .passRetained(grey(0)) }
public func MACaptionAppearanceGetForegroundOpacity(_ d: MACaptionAppearanceDomain, _ b: Behavior?) -> CGFloat { b?.pointee = .useContentIfAvailable; return 1 }
public func MACaptionAppearanceGetBackgroundOpacity(_ d: MACaptionAppearanceDomain, _ b: Behavior?) -> CGFloat { b?.pointee = .useContentIfAvailable; return 0.5 }
public func MACaptionAppearanceGetWindowOpacity(_ d: MACaptionAppearanceDomain, _ b: Behavior?) -> CGFloat { b?.pointee = .useContentIfAvailable; return 0 }
public func MACaptionAppearanceGetWindowRoundedCornerRadius(_ d: MACaptionAppearanceDomain, _ b: Behavior?) -> CGFloat { b?.pointee = .useContentIfAvailable; return 0 }
public func MACaptionAppearanceGetRelativeCharacterSize(_ d: MACaptionAppearanceDomain, _ b: Behavior?) -> CGFloat { b?.pointee = .useContentIfAvailable; return 1 }
public func MACaptionAppearanceGetTextEdgeStyle(_ d: MACaptionAppearanceDomain, _ b: Behavior?) -> MACaptionAppearanceTextEdgeStyle { b?.pointee = .useContentIfAvailable; return .none }
public func MACaptionAppearanceCopyFontDescriptorForStyle(_ d: MACaptionAppearanceDomain, _ b: Behavior?, _ s: MACaptionAppearanceFontStyle) -> Unmanaged<CTFontDescriptor> { b?.pointee = .useContentIfAvailable; return .passRetained(CTFontDescriptorCreateWithNameAndSize("Helvetica" as CFString, 0)) }
public func MACaptionAppearanceDidDisplayCaptions(_ a: CFArray) {}
public func MADimFlashingLightsEnabled() -> Bool { false }
public func MAAudibleMediaPrefCopyPreferDescriptiveVideo() -> CFBoolean? { nil }
public func MAAudibleMediaCopyPreferredCharacteristics() -> Unmanaged<CFArray> { .passRetained([] as CFArray) }
