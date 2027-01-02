import CoreGraphics

// The traits that few ask for

@_foreign public nonisolated enum UIForceTouchCapability: Int, Sendable { case unknown, unavailable, available }
@_foreign public nonisolated enum UIUserInterfaceActiveAppearance: Int, Sendable { case unspecified = -1, inactive, active }
@_foreign public nonisolated enum UISceneCaptureState: Int, Sendable { case unspecified = -1, inactive, active }
@_foreign public nonisolated enum UINSToolbarItemPresentationSize: Int, Sendable { case unspecified = -1, regular, small, large = 3 }

public nonisolated enum UITraitDisplayGamut: UITraitDefinition { public static let defaultValue = UIDisplayGamut.unspecified }
public nonisolated enum UITraitForceTouchCapability: UITraitDefinition { public static let defaultValue = UIForceTouchCapability.unknown }
public nonisolated enum UITraitActiveAppearance: UITraitDefinition { public static let defaultValue = UIUserInterfaceActiveAppearance.unspecified }
public nonisolated enum UITraitSceneCaptureState: UITraitDefinition { public static let defaultValue = UISceneCaptureState.unspecified }
public nonisolated enum UITraitToolbarItemPresentationSize: UITraitDefinition { public static let defaultValue = UINSToolbarItemPresentationSize.unspecified }
public nonisolated enum UITraitTypesettingLanguage: UITraitDefinition { public static let defaultValue: Locale.Language? = nil }
/// Where words with no side of their own stand: by the first letter of their paragraph, or as the phone is read.
public nonisolated struct UITraitResolvesNaturalAlignmentWithBaseWritingDirection: UITraitDefinition { public static let defaultValue = true }
public nonisolated enum UITraitImageDynamicRange: UITraitDefinition { public static let defaultValue = UIImage.DynamicRange.unspecified }
/// How much brighter than white something may shine
@_foreign public nonisolated enum UIHDRHeadroomUsageLimit: Int, Sendable { case unspecified = -1, active, inactive }
/// Beside which edge a phone that folds has its bar
@_foreign public nonisolated enum UIVerticalBarEdge: Int, Sendable { case unspecified, leading, trailing }
public typealias UITrait = any UITraitDefinition.Type
public nonisolated enum UITraitHDRHeadroomUsageLimit: UITraitDefinition { public static let defaultValue = UIHDRHeadroomUsageLimit.unspecified }
public nonisolated enum UITraitSplitViewControllerLayoutEnvironment: UITraitDefinition { public static let defaultValue = UISplitViewController.LayoutEnvironment.none }
public nonisolated enum UITraitNavigationTitleAlignment: UITraitDefinition { public static let defaultValue = UINavigationItem.TitleAlignment.automatic }
public nonisolated enum UITraitSystemPrefersReducedResourceUsage: UITraitDefinition { public static let defaultValue = false }

extension UIMutableTraits {
    public var systemPrefersReducedResourceUsage: Bool { get { self[UITraitSystemPrefersReducedResourceUsage.self] } set { self[UITraitSystemPrefersReducedResourceUsage.self] = newValue } }
    public var hdrHeadroomUsageLimit: UIHDRHeadroomUsageLimit { get { self[UITraitHDRHeadroomUsageLimit.self] } set { self[UITraitHDRHeadroomUsageLimit.self] = newValue } }
    public var headroomUsageLimit: UIHDRHeadroomUsageLimit { get { hdrHeadroomUsageLimit } set { hdrHeadroomUsageLimit = newValue } }
    public var resolvesNaturalAlignmentWithBaseWritingDirection: Bool { get { self[UITraitResolvesNaturalAlignmentWithBaseWritingDirection.self] } set { self[UITraitResolvesNaturalAlignmentWithBaseWritingDirection.self] = newValue } }
    public var splitViewControllerLayoutEnvironment: UISplitViewController.LayoutEnvironment { get { self[UITraitSplitViewControllerLayoutEnvironment.self] } set { self[UITraitSplitViewControllerLayoutEnvironment.self] = newValue } }
    public var navigationTitleAlignment: UINavigationItem.TitleAlignment { get { self[UITraitNavigationTitleAlignment.self] } set { self[UITraitNavigationTitleAlignment.self] = newValue } }
    public var displayGamut: UIDisplayGamut { get { self[UITraitDisplayGamut.self] } set { self[UITraitDisplayGamut.self] = newValue } }
    public var forceTouchCapability: UIForceTouchCapability { get { self[UITraitForceTouchCapability.self] } set { self[UITraitForceTouchCapability.self] = newValue } }
    public var activeAppearance: UIUserInterfaceActiveAppearance { get { self[UITraitActiveAppearance.self] } set { self[UITraitActiveAppearance.self] = newValue } }
    public var sceneCaptureState: UISceneCaptureState { get { self[UITraitSceneCaptureState.self] } set { self[UITraitSceneCaptureState.self] = newValue } }
    public var toolbarItemPresentationSize: UINSToolbarItemPresentationSize { get { self[UITraitToolbarItemPresentationSize.self] } set { self[UITraitToolbarItemPresentationSize.self] = newValue } }
    public var typesettingLanguage: Locale.Language? { get { self[UITraitTypesettingLanguage.self] } set { self[UITraitTypesettingLanguage.self] = newValue } }
    public var imageDynamicRange: UIImage.DynamicRange { get { self[UITraitImageDynamicRange.self] } set { self[UITraitImageDynamicRange.self] = newValue } }
    public var userInterfaceIdiom: UIUserInterfaceIdiom { get { self[UITraitUserInterfaceIdiom.self] } set { self[UITraitUserInterfaceIdiom.self] = newValue } }
    public var layoutDirection: UITraitEnvironmentLayoutDirection { get { self[UITraitLayoutDirection.self] } set { self[UITraitLayoutDirection.self] = newValue } }
    public var accessibilityContrast: UIAccessibilityContrast { get { self[UITraitAccessibilityContrast.self] } set { self[UITraitAccessibilityContrast.self] = newValue } }
    public var legibilityWeight: UILegibilityWeight { get { self[UITraitLegibilityWeight.self] } set { self[UITraitLegibilityWeight.self] = newValue } }
}
extension UITraitCollection {
    public var displayGamut: UIDisplayGamut { self[UITraitDisplayGamut.self] }
    public var forceTouchCapability: UIForceTouchCapability { self[UITraitForceTouchCapability.self] }
    public var activeAppearance: UIUserInterfaceActiveAppearance { self[UITraitActiveAppearance.self] }
    public var sceneCaptureState: UISceneCaptureState { self[UITraitSceneCaptureState.self] }
    public var toolbarItemPresentationSize: UINSToolbarItemPresentationSize { self[UITraitToolbarItemPresentationSize.self] }
    public var typesettingLanguage: Locale.Language? { self[UITraitTypesettingLanguage.self] }
    public var resolvesNaturalAlignmentWithBaseWritingDirection: Bool { self[UITraitResolvesNaturalAlignmentWithBaseWritingDirection.self] }
    public var imageDynamicRange: UIImage.DynamicRange { self[UITraitImageDynamicRange.self] }

    public var hdrHeadroomUsageLimit: UIHDRHeadroomUsageLimit { self[UITraitHDRHeadroomUsageLimit.self] }
    public var splitViewControllerLayoutEnvironment: UISplitViewController.LayoutEnvironment { self[UITraitSplitViewControllerLayoutEnvironment.self] }
    public var navigationTitleAlignment: UINavigationItem.TitleAlignment { self[UITraitNavigationTitleAlignment.self] }
    public var systemPrefersReducedResourceUsage: Bool { self[UITraitSystemPrefersReducedResourceUsage.self] }
    /// No phone that stays as it is has such a bar.
    public var verticalBarEdge: UIVerticalBarEdge { .unspecified }
    public static var systemTraitsAffectingVerticalBarEdge: [UITrait] { [UITraitHorizontalSizeClass.self, UITraitVerticalSizeClass.self] }
    public typealias TraitMutations = (inout any UIMutableTraits) -> Void

    public convenience init<T: UITraitDefinition>(_ t: T.Type, value v: T.Value) { self.init { $0[t] = v } }
    public convenience init(toolbarItemPresentationSize v: UINSToolbarItemPresentationSize) { self.init { $0.toolbarItemPresentationSize = v } }
    public convenience init(hdrHeadroomUsageLimit v: UIHDRHeadroomUsageLimit) { self.init { $0.hdrHeadroomUsageLimit = v } }
    public convenience init(imageDynamicRange v: UIImage.DynamicRange) { self.init { $0.imageDynamicRange = v } }
    public convenience init(listEnvironment v: UIListEnvironment) { self.init { $0.listEnvironment = v } }
    public convenience init(resolvesNaturalAlignmentWithBaseWritingDirection v: Bool) { self.init { $0.resolvesNaturalAlignmentWithBaseWritingDirection = v } }
    public convenience init(sceneCaptureState v: UISceneCaptureState) { self.init { $0.sceneCaptureState = v } }
    public convenience init(tabAccessoryEnvironment v: UITabAccessory.Environment) { self.init { $0.tabAccessoryEnvironment = v } }
    public convenience init(typesettingLanguage v: Locale.Language?) { self.init { $0.typesettingLanguage = v } }
    public convenience init(systemPrefersReducedResourceUsage v: Bool) { self.init { $0[UITraitSystemPrefersReducedResourceUsage.self] = v } }
    public convenience init(userInterfaceIdiom v: UIUserInterfaceIdiom) { self.init(UITraitUserInterfaceIdiom.self, v) }
    public convenience init(verticalSizeClass v: UIUserInterfaceSizeClass) { self.init(UITraitVerticalSizeClass.self, v) }
    public convenience init(layoutDirection v: UITraitEnvironmentLayoutDirection) { self.init(UITraitLayoutDirection.self, v) }
    public convenience init(accessibilityContrast v: UIAccessibilityContrast) { self.init(UITraitAccessibilityContrast.self, v) }
    public convenience init(userInterfaceLevel v: UIUserInterfaceLevel) { self.init(UITraitUserInterfaceLevel.self, v) }
    public convenience init(legibilityWeight v: UILegibilityWeight) { self.init(UITraitLegibilityWeight.self, v) }
    public convenience init(displayGamut v: UIDisplayGamut) { self.init(UITraitDisplayGamut.self, v) }
    public convenience init(forceTouchCapability v: UIForceTouchCapability) { self.init(UITraitForceTouchCapability.self, v) }
    public convenience init(activeAppearance v: UIUserInterfaceActiveAppearance) { self.init(UITraitActiveAppearance.self, v) }
    public static var systemTraitsAffectingImageLookup: [any UITraitDefinition.Type] { [UITraitUserInterfaceIdiom.self, UITraitDisplayScale.self, UITraitDisplayGamut.self, UITraitLayoutDirection.self, UITraitUserInterfaceStyle.self, UITraitAccessibilityContrast.self, UITraitUserInterfaceLevel.self, UITraitLegibilityWeight.self, UITraitHorizontalSizeClass.self, UITraitVerticalSizeClass.self] }
}

/// A trait that goes into an archive, by a name and a number or a word
nonisolated struct KeptTrait: @unchecked Sendable {
    let take: (NSCoder, inout [ObjectIdentifier: Any]) -> Void, write: (NSCoder, [ObjectIdentifier: Any]) -> Void
    init<T: UITraitDefinition>(_ t: T.Type, _ n: String) where T.Value: RawRepresentable {
        take = { c, all in if c.containsValue(forKey: n), let v = c.decodeObject(of: [NSNumber.self, NSString.self], forKey: n) as? T.Value.RawValue, let v = T.Value(rawValue: v) { all[ObjectIdentifier(t)] = v } }
        write = { c, all in if let v = all[ObjectIdentifier(t)] as? T.Value { c.encode(v.rawValue, forKey: n) } }
    }
}
extension UITraitCollection {
    nonisolated static let kept = [
        KeptTrait(UITraitUserInterfaceStyle.self, "style"), KeptTrait(UITraitPreferredContentSizeCategory.self, "words"), KeptTrait(UITraitLayoutDirection.self, "way"), KeptTrait(UITraitUserInterfaceLevel.self, "level"),
        KeptTrait(UITraitHorizontalSizeClass.self, "wide"), KeptTrait(UITraitVerticalSizeClass.self, "high"), KeptTrait(UITraitUserInterfaceIdiom.self, "idiom"), KeptTrait(UITraitAccessibilityContrast.self, "contrast"),
        KeptTrait(UITraitLegibilityWeight.self, "weight"), KeptTrait(UITraitDisplayGamut.self, "gamut"), KeptTrait(UITraitForceTouchCapability.self, "force"), KeptTrait(UITraitActiveAppearance.self, "active"),
    ]
}

/// Who hears of the traits of something that is no view and no controller: a scene, or how one is presented
@MainActor final class TraitHearers {
    private var watches: [TraitWatch] = [], last: UITraitCollection
    init(_ now: UITraitCollection) { last = now }
    func add(_ w: TraitWatch) { watches.append(w) }
    func remove(_ r: any UITraitChangeRegistration) { watches.removeAll { $0 === r } }
    /// Tells them, if `now` is another than it was when they were told last.
    func tell(_ who: any UITraitEnvironment, _ now: UITraitCollection) {
        let was = last
        last = now
        guard was !== now, !was.isEqual(now) else { return }
        now.performAsCurrent {
            who.traitCollectionDidChange(was)
            for one in watches where one.traits.contains(where: { now.says($0, otherThan: was) }) { one.told(who, was) }
        }
    }
}
