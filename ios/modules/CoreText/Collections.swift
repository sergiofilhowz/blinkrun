import CoreGraphics
import Foundation

// The fonts that there are, as a collection and by who registered them.

nonisolated(unsafe) public let kCTFontCopyrightNameKey = "CTFontCopyrightName" as CFString, kCTFontUniqueNameKey = "CTFontUniqueName" as CFString
nonisolated(unsafe) public let kCTFontVersionNameKey = "CTFontVersionName" as CFString, kCTFontTrademarkNameKey = "CTFontTrademarkName" as CFString
nonisolated(unsafe) public let kCTFontManufacturerNameKey = "CTFontManufacturerName" as CFString
nonisolated(unsafe) public let kCTFontDesignerNameKey = "CTFontDesignerName" as CFString, kCTFontDescriptionNameKey = "CTFontDescriptionName" as CFString
nonisolated(unsafe) public let kCTFontVendorURLNameKey = "CTFontVendorURLName" as CFString
nonisolated(unsafe) public let kCTFontDesignerURLNameKey = "CTFontDesignerURLName" as CFString
nonisolated(unsafe) public let kCTFontLicenseNameKey = "CTFontLicenseNameName" as CFString, kCTFontLicenseURLNameKey = "CTFontLicenseURLName" as CFString
nonisolated(unsafe) public let kCTFontSampleTextNameKey = "CTFontSampleTextName" as CFString
nonisolated(unsafe) public let kCTFontPostScriptCIDNameKey = "CTFontPostScriptCIDName" as CFString
nonisolated(unsafe) public let kCTFontFeatureTypeNameKey = "CTFeatureTypeName" as CFString
nonisolated(unsafe) public let kCTFontFeatureTypeExclusiveKey = "CTFeatureTypeExclusive" as CFString
nonisolated(unsafe) public let kCTFontFeatureTypeSelectorsKey = "CTFeatureTypeSelectors" as CFString
nonisolated(unsafe) public let kCTFontFeatureSelectorNameKey = "CTFeatureSelectorName" as CFString
nonisolated(unsafe) public let kCTFontFeatureSelectorDefaultKey = "CTFeatureSelectorDefault" as CFString
nonisolated(unsafe) public let kCTFontFeatureSelectorSettingKey = "CTFeatureSelectorSetting" as CFString
nonisolated(unsafe) public let kCTFontFeatureSampleTextKey = "CTFeatureSampleText" as CFString
nonisolated(unsafe) public let kCTFontFeatureTooltipTextKey = "CTFeatureTooltipText" as CFString
nonisolated(unsafe) public let kCTFontCollectionRemoveDuplicatesOption = "NSCTFontCollectionRemoveDuplicatesOption" as CFString
nonisolated(unsafe) public let kCTFontURLAttribute = "NSCTFontFileURLAttribute" as CFString
nonisolated(unsafe) public let kCTFontCharacterSetAttribute = "NSCTFontCharacterSetAttribute" as CFString
nonisolated(unsafe) public let kCTFontLanguagesAttribute = "NSCTFontLanguagesAttribute" as CFString
nonisolated(unsafe) public let kCTFontBaselineAdjustAttribute = "NSCTFontBaselineAdjustAttribute" as CFString
nonisolated(unsafe) public let kCTFontMacintoshEncodingsAttribute = "NSCTFontMacintoshEncodingsAttribute" as CFString
nonisolated(unsafe) public let kCTFontFeaturesAttribute = "NSCTFontFeaturesAttribute" as CFString
nonisolated(unsafe) public let kCTFontFixedAdvanceAttribute = "NSCTFontFixedAdvanceAttribute" as CFString
nonisolated(unsafe) public let kCTFontOrientationAttribute = "NSCTFontOrientationAttribute" as CFString
nonisolated(unsafe) public let kCTFontFormatAttribute = "NSCTFontFormatAttribute" as CFString
nonisolated(unsafe) public let kCTFontRegistrationScopeAttribute = "NSCTFontRegistrationScopeAttribute" as CFString
nonisolated(unsafe) public let kCTFontPriorityAttribute = "NSCTFontPriorityAttribute" as CFString
nonisolated(unsafe) public let kCTFontEnabledAttribute = "NSCTFontEnabledAttribute" as CFString
nonisolated(unsafe) public let kCTFontDownloadableAttribute = "NSCTFontDownloadableAttribute" as CFString
nonisolated(unsafe) public let kCTFontDownloadedAttribute = "NSCTFontDownloadedAttribute" as CFString
nonisolated(unsafe) public let kCTTabColumnTerminatorsAttributeName = "NSTabColumnTerminatorsAttributeName" as CFString
nonisolated(unsafe) public let kCTTypesetterOptionForcedEmbeddingLevel = "CTTypesetterOptionForcedEmbeddingLevel" as CFString
nonisolated(unsafe) public let kCTTypesetterOptionAllowUnboundedLayout = "CTTypesetterOptionAllowUnboundedLayout" as CFString
nonisolated(unsafe) public let kCTVerticalFormsAttributeName = "CTVerticalForms" as CFString, kCTGlyphInfoAttributeName = "NSGlyphInfo" as CFString
nonisolated(unsafe) public let kCTAdaptiveImageProviderAttributeName = "CTAdaptiveImageProvider" as CFString
nonisolated(unsafe) public let kCTBaselineClassAttributeName = "CTBaselineClass" as CFString
nonisolated(unsafe) public let kCTBaselineClassHanging = "CTBaselineClassHanging" as CFString
nonisolated(unsafe) public let kCTBaselineClassIdeographicCentered = "CTBaselineClassIdeographicCentered" as CFString
nonisolated(unsafe) public let kCTBaselineClassIdeographicHigh = "CTBaselineClassIdeographicHigh" as CFString
nonisolated(unsafe) public let kCTBaselineClassIdeographicLow = "CTBaselineClassIdeographicLow" as CFString
nonisolated(unsafe) public let kCTBaselineClassMath = "CTBaselineClassMath" as CFString, kCTBaselineClassRoman = "CTBaselineClassRoman" as CFString
nonisolated(unsafe) public let kCTBaselineInfoAttributeName = "CTBaselineInfo" as CFString
nonisolated(unsafe) public let kCTBaselineOriginalFont = "CTBaselineOriginalFont" as CFString
nonisolated(unsafe) public let kCTBaselineReferenceFont = "CTBaselineReferenceFont" as CFString
nonisolated(unsafe) public let kCTBaselineReferenceInfoAttributeName = "CTBaselineReferenceInfo" as CFString
nonisolated(unsafe) public let kCTFontDescriptorMatchingCurrentAssetSize = "CTFontDescriptorMatchingCurrentAssetSize" as CFString
nonisolated(unsafe) public let kCTFontDescriptorMatchingDescriptors = "CTFontDescriptorMatchingDescriptors" as CFString
nonisolated(unsafe) public let kCTFontDescriptorMatchingError = "CTFontDescriptorMatchingError" as CFString
nonisolated(unsafe) public let kCTFontDescriptorMatchingPercentage = "CTFontDescriptorMatchingPercentage" as CFString
nonisolated(unsafe) public let kCTFontDescriptorMatchingResult = "CTFontDescriptorMatchingResult" as CFString
nonisolated(unsafe) public let kCTFontDescriptorMatchingSourceDescriptor = "CTFontDescriptorMatchingSourceDescriptor" as CFString
nonisolated(unsafe) public let kCTFontDescriptorMatchingTotalAssetSize = "CTFontDescriptorMatchingTotalAssetSize" as CFString
nonisolated(unsafe) public let kCTFontDescriptorMatchingTotalDownloadedSize = "CTFontDescriptorMatchingTotalDownloadedSize" as CFString
nonisolated(unsafe) public let kCTFontManagerErrorDomain = "com.apple.CoreText.CTFontManagerErrorDomain" as CFString
nonisolated(unsafe) public let kCTFontManagerErrorFontAssetNameKey = "CTFontManagerErrorFontAssetNameKey" as CFString
nonisolated(unsafe) public let kCTFontManagerErrorFontDescriptorsKey = "CTFontManagerErrorFontDescriptors" as CFString
nonisolated(unsafe) public let kCTFontManagerErrorFontURLsKey = "CTFontManagerErrorFontURLs" as CFString
nonisolated(unsafe) public let kCTFontManagerRegisteredFontsChangedNotification = "CTFontManagerFontChangedNotification" as CFString
nonisolated(unsafe) public let kCTFontOpticalSizeAttribute = "NSCTFontOpticalSizeAttribute" as CFString
nonisolated(unsafe) public let kCTFontRegistrationUserInfoAttribute = "CTFontRegistrationUserInfoAttribute" as CFString
nonisolated(unsafe) public let kCTFontVariationAxesAttribute = "NSCTFontVariationAxesAttribute" as CFString
nonisolated(unsafe) public let kCTHorizontalInVerticalFormsAttributeName = "CTHorizontalInVerticalForms" as CFString
nonisolated(unsafe) public let kCTRubyAnnotationAttributeName = "CTRubyAnnotation" as CFString
nonisolated(unsafe) public let kCTRubyAnnotationScaleToFitAttributeName = "CTRubyAnnotationScaleToFit" as CFString
nonisolated(unsafe) public let kCTRubyAnnotationSizeFactorAttributeName = "CTRubyAnnotationSizeFactor" as CFString
nonisolated(unsafe) public let kCTFontDescriptorLanguageAttribute = "CTFontDescriptorLanguageAttribute" as CFString

public typealias CTFontPriority = UInt32
@_foreign public struct CTFontStylisticClass: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let classOldStyleSerifs = Self(rawValue: 0x1000_0000), classTransitionalSerifs = Self(rawValue: 0x2000_0000), classModernSerifs = Self(rawValue: 0x3000_0000), classClarendonSerifs = Self(rawValue: 0x4000_0000)
    public static let classSlabSerifs = Self(rawValue: 0x5000_0000), classFreeformSerifs = Self(rawValue: 0x7000_0000), classSansSerif = Self(rawValue: 0x8000_0000), classOrnamentals = Self(rawValue: 0x9000_0000)
    public static let classScripts = Self(rawValue: 0xA000_0000), classSymbolic = Self(rawValue: 0xC000_0000)
}

// MARK: Collections

@_foreign public struct CTFontCollectionCopyOptions: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let unique = Self(rawValue: 1), standardSort = Self(rawValue: 2)
}
public class CTFontCollection: _CTKind, @unchecked Sendable {
    public var _cfType: CFTypeID { 263 }
    /// What was asked for; nil are all that there are.
    let asked: [CTFontDescriptor]?, once: Bool
    required init(_ a: [CTFontDescriptor]?, _ options: CFDictionary?) { (asked, once) = (a, Self.isOnce(options)) }
    static func isOnce(_ o: CFDictionary?) -> Bool { (o as NSDictionary?)?[kCTFontCollectionRemoveDuplicatesOption] as? Bool == true }
    func found(once now: Bool) -> [CTFontDescriptor] {
        let all = asked.map { $0.flatMap(\.found) } ?? (CTFontManagerCopyAvailablePostScriptNames() as! [String]).map { CTFontDescriptor([kCTFontNameAttribute: $0]) }
        guard once || now else { return all }
        var seen: Set<String> = []
        return all.filter { seen.insert($0.name ?? "").inserted }
    }
}
public final class CTMutableFontCollection: CTFontCollection, @unchecked Sendable {}
public typealias CTFontCollectionSortDescriptorsCallback = @convention(c) (CTFontDescriptor, CTFontDescriptor, UnsafeMutableRawPointer) -> CFComparisonResult
private func list(_ a: CFArray?) -> [CTFontDescriptor]? { a.map { ($0 as NSArray).compactMap { $0 as? CTFontDescriptor } } }
private func array(_ all: [CTFontDescriptor]) -> CFArray? { all.isEmpty ? nil : all as NSArray as CFArray }
public func CTFontCollectionCreateFromAvailableFonts(_ options: CFDictionary?) -> CTFontCollection { CTFontCollection(nil, options) }
public func CTFontCollectionCreateWithFontDescriptors(_ d: CFArray?, _ options: CFDictionary?) -> CTFontCollection { CTFontCollection(list(d) ?? [], options) }
public func CTFontCollectionCreateCopyWithFontDescriptors(_ c: CTFontCollection, _ d: CFArray?, _ options: CFDictionary?) -> CTFontCollection { CTFontCollection((c.asked ?? c.found(once: false)) + (list(d) ?? []), options) }
public func CTFontCollectionCreateMatchingFontDescriptors(_ c: CTFontCollection) -> CFArray? { array(c.found(once: false)) }
public func CTFontCollectionCreateMatchingFontDescriptorsWithOptions(_ c: CTFontCollection, _ options: CFDictionary?) -> CFArray? { array(c.found(once: CTFontCollection.isOnce(options))) }
public func CTFontCollectionCreateMatchingFontDescriptorsSortedWithCallback(_ c: CTFontCollection, _ sort: CTFontCollectionSortDescriptorsCallback?, _ ref: UnsafeMutableRawPointer?) -> CFArray? {
    guard let sort else { return CTFontCollectionCreateMatchingFontDescriptors(c) }
    // Who gives nothing is given something that it doesn't look at.
    return array(c.found(once: false).sorted { sort($0, $1, ref ?? UnsafeMutableRawPointer(bitPattern: 8)!) == .compareLessThan })
}
public func CTFontCollectionCopyFontAttribute(_ c: CTFontCollection, _ name: CFString, _ options: CTFontCollectionCopyOptions) -> CFArray {
    c.values(options) { CTFontDescriptorCopyAttribute($0, name) ?? kCFNull } as NSArray as CFArray
}
public func CTFontCollectionCopyFontAttributes(_ c: CTFontCollection, _ names: CFSet, _ options: CTFontCollectionCopyOptions) -> CFArray {
    c.values(options) { d in
        let out = NSMutableDictionary()
        for n in names as NSSet { if let v = CTFontDescriptorCopyAttribute(d, n as! CFString) { out[n] = v } }
        return out
    } as NSArray as CFArray
}
extension CTFontCollection {
    fileprivate func values(_ o: CTFontCollectionCopyOptions, _ value: (CTFontDescriptor) -> AnyObject) -> [AnyObject] {
        var all = found(once: false)
        if o.contains(.standardSort) { all.sort { ($0.named.family, $0.named.full) < ($1.named.family, $1.named.full) } }
        let out = all.map(value)
        return o.contains(.unique) ? NSOrderedSet(array: out).array.map { $0 as AnyObject } : out
    }
}
extension CTFontDescriptor {
    /// What the font is called that it means
    var named: (postScript: String, family: String, full: String, style: String) { CTFont(self, size: 12).names }
}

// MARK: Who registers fonts

extension CTFontManagerError {
    /// Fonts that it is about are in it, by where they are or by what they are.
    func told(_ key: CFString? = nil, _ about: [Any] = []) -> CFError { NSError(domain: kCTFontManagerErrorDomain as String, code: rawValue, userInfo: key.map { [$0 as String: about] } ?? [:]) as CFError }
}
public typealias CTFontDescriptorProgressHandler = (CTFontDescriptorMatchingState, CFDictionary) -> Bool
@_foreign public enum CTFontDescriptorMatchingState: UInt32, Sendable { case didBegin, didFinish, willBeginQuerying, stalled, willBeginDownloading, downloading, didFinishDownloading, didMatch, didFailWithError }
@_foreign public enum CTFontManagerAutoActivationSetting: UInt32, Sendable { case `default`, disabled, enabled }
/// Fonts that are there need no download, and those of Apple's that aren't are on its servers.
public func CTFontDescriptorMatchFontDescriptorsWithProgressHandler(_ d: CFArray, _ mandatory: CFSet?, _ tell: @escaping CTFontDescriptorProgressHandler) -> Bool {
    let all = list(d) ?? []
    guard all.allSatisfy({ !$0.found.isEmpty }) else { unready("a font that is downloaded (CTFontDescriptorMatchFontDescriptorsWithProgressHandler)") }
    DispatchQueue.global().async {
        for s in [CTFontDescriptorMatchingState.didBegin] + all.map({ _ in .didMatch }) + [.didFinish] {
            guard tell(s, [kCTFontDescriptorMatchingDescriptors: all, kCTFontDescriptorMatchingResult: all.flatMap { $0.found.prefix(1) }] as NSDictionary as CFDictionary) else { return }
        }
    }
    return true
}
public func CTFontManagerCreateFontDescriptorFromData(_ d: CFData) -> CTFontDescriptor? { FontFile(d as Data).map { FontShelf.hold($0); return CTFontDescriptor([kCTFontNameAttribute: $0.postScript]) } }
public func CTFontManagerCreateFontDescriptorsFromData(_ d: CFData) -> CFArray { FontFile.all(in: d as Data).map { FontShelf.hold($0); return CTFontDescriptor([kCTFontNameAttribute: $0.postScript]) } as NSArray as CFArray }
public func CTFontManagerCreateFontDescriptorsFromURL(_ u: CFURL) -> CFArray? {
    guard let d = try? Data(contentsOf: u as URL), case let all = CTFontManagerCreateFontDescriptorsFromData(d as CFData) as! [CTFontDescriptor], !all.isEmpty else { return nil }
    return all.map { $0.adding([kCTFontURLAttribute: u as URL]) } as NSArray as CFArray
}
public func CTFontManagerCopyRegisteredFontDescriptors(_ scope: CTFontManagerScope, _ enabled: Bool) -> CFArray { (scope == .process ? FontShelf.registered(enabled) : []).map { CTFontDescriptor([kCTFontNameAttribute: $0.1.postScript, kCTFontURLAttribute: $0.0]) } as NSArray as CFArray }
public typealias CTFontManagerRegistrationHandler = (CFArray, Bool) -> Bool
/// Tells of each that failed, and then that it is done.
private func each<T>(_ all: [T], _ tell: CTFontManagerRegistrationHandler?, _ one: @escaping (T) -> CFError?) {
    nonisolated(unsafe) let (all, tell, one) = (all, tell, one)
    DispatchQueue.global().async {
        for a in all { if let e = one(a), tell?([e] as NSArray as CFArray, false) == false { return } }
        _ = tell?([] as NSArray as CFArray, true)
    }
}
/// Fonts for other apps are for who has the right to give them, and somebody has to agree.
private func mayNot(_ s: CTFontManagerScope) -> CTFontManagerError? { s == .process ? nil : s == .persistent ? .missingEntitlement : .unsupportedScope }
public func CTFontManagerRegisterFontURLs(_ u: CFArray, _ scope: CTFontManagerScope, _ enabled: Bool, _ tell: CTFontManagerRegistrationHandler?) {
    each((u as NSArray).compactMap { $0 as? URL }, tell) { u in (mayNot(scope) ?? FontShelf.add(u, enabled: enabled)).map { $0.told(kCTFontManagerErrorFontURLsKey, [u]) } }
}
public func CTFontManagerUnregisterFontURLs(_ u: CFArray, _ scope: CTFontManagerScope, _ tell: CTFontManagerRegistrationHandler?) {
    each((u as NSArray).compactMap { $0 as? URL }, tell) { u in FontShelf.remove(u) ? nil : CTFontManagerError.notRegistered.told(kCTFontManagerErrorFontURLsKey, [u]) }
}
public func CTFontManagerRegisterFontDescriptors(_ d: CFArray, _ scope: CTFontManagerScope, _ enabled: Bool, _ tell: CTFontManagerRegistrationHandler?) {
    each(list(d) ?? [], tell) { d in
        guard let u = d.attributes[kCTFontURLAttribute] as? URL else { return CTFontManagerError.insufficientInfo.told(kCTFontManagerErrorFontDescriptorsKey, [d]) }
        return (mayNot(scope) ?? FontShelf.add(u, enabled: enabled)).map { $0.told(kCTFontManagerErrorFontDescriptorsKey, [d]) }
    }
}
public func CTFontManagerUnregisterFontDescriptors(_ d: CFArray, _ scope: CTFontManagerScope, _ tell: CTFontManagerRegistrationHandler?) {
    each(list(d) ?? [], tell) { d in
        guard let u = d.attributes[kCTFontURLAttribute] as? URL ?? d.file.flatMap(FontShelf.place), FontShelf.remove(u) else { return CTFontManagerError.notRegistered.told(kCTFontManagerErrorFontDescriptorsKey, [d]) }
        return nil
    }
}
/// Fonts in the app's asset catalog that are downloaded with it.
public func CTFontManagerRegisterFontsWithAssetNames(_ names: CFArray, _ bundle: CFBundle?, _ scope: CTFontManagerScope, _ enabled: Bool, _ tell: CTFontManagerRegistrationHandler?) {
    each(names as! [String], tell) { n in CTFontManagerError.assetNotFound.told(kCTFontManagerErrorFontAssetNameKey, [n]) }
}
/// Nobody gives this phone other fonts: what isn't here stays away.
public func CTFontManagerRequestFonts(_ d: CFArray, _ done: @escaping (CFArray) -> Void) {
    let left = (list(d) ?? []).filter(\.found.isEmpty)
    DispatchQueue.main.async { done(left as NSArray as CFArray) }
}
