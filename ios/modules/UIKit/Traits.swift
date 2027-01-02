import CoreGraphics

// The traits that few ask for

@_foreign public nonisolated enum UIForceTouchCapability: Int, Sendable { case unknown, unavailable, available }
@_foreign public nonisolated enum UIUserInterfaceActiveAppearance: Int, Sendable { case unspecified = -1, inactive, active }
@_foreign public nonisolated enum UISceneCaptureState: Int, Sendable { case unspecified = -1, inactive, active }
@_foreign public nonisolated enum UINSToolbarItemPresentationSize: Int, Sendable { case unspecified = -1, regular, small, large }

public nonisolated enum UITraitDisplayGamut: UITraitDefinition { public static let defaultValue = UIDisplayGamut.unspecified }
public nonisolated enum UITraitForceTouchCapability: UITraitDefinition { public static let defaultValue = UIForceTouchCapability.unknown }
public nonisolated enum UITraitActiveAppearance: UITraitDefinition { public static let defaultValue = UIUserInterfaceActiveAppearance.unspecified }
public nonisolated enum UITraitSceneCaptureState: UITraitDefinition { public static let defaultValue = UISceneCaptureState.unspecified }
public nonisolated enum UITraitToolbarItemPresentationSize: UITraitDefinition { public static let defaultValue = UINSToolbarItemPresentationSize.unspecified }
public nonisolated enum UITraitTypesettingLanguage: UITraitDefinition { public static let defaultValue: Locale.Language? = nil }
public nonisolated enum UITraitImageDynamicRange: UITraitDefinition { public static let defaultValue = UIImage.DynamicRange.unspecified }

extension UIMutableTraits {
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
    public var imageDynamicRange: UIImage.DynamicRange { self[UITraitImageDynamicRange.self] }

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
