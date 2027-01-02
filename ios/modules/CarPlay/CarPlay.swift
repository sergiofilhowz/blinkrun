@_exported import Foundation
@_exported import MapKit
@_exported import UIKit

// What an app shows on a car's screen: pages of fixed kinds, which the car draws. There is no car here, so nobody opens the scene for it; pages can be made, filled and tested.

@_foreign public enum CPBarButtonStyle: Int, Sendable { case none, rounded }
open class CPBarButton: NSObject, @unchecked Sendable {
    open var isEnabled = true, buttonStyle = CPBarButtonStyle.none, image: UIImage?, title: String?
    let handler: ((CPBarButton) -> Void)?
    public init(image i: UIImage, handler f: ((CPBarButton) -> Void)? = nil) { (image, handler) = (i, f) }
    public init(title t: String, handler f: ((CPBarButton) -> Void)? = nil) { (title, handler) = (t, f) }
}
public protocol CPBarButtonProviding: NSObjectProtocol { var leadingNavigationBarButtons: [CPBarButton] { get set }; var trailingNavigationBarButtons: [CPBarButton] { get set }; var backButton: CPBarButton? { get set } }
open class CPTemplate: NSObject, NSSecureCoding, @unchecked Sendable {
    open var userInfo: Any?, tabTitle: String?, tabImage: UIImage?, tabSystemItem = UITabBarItem.SystemItem.more, showsTabBadge = false
    override init() {}
    public static var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { c.encode(tabTitle, forKey: "tabTitle") }
    public required init?(coder c: NSCoder) { tabTitle = c.decodeObject(forKey: "tabTitle") as? String }
}
@_foreign public enum CPAlertActionStyle: UInt, Sendable { case `default`, cancel, destructive }
public typealias CPAlertActionHandler = (CPAlertAction) -> Void
open class CPAlertAction: NSObject, @unchecked Sendable {
    public typealias Style = CPAlertActionStyle
    public let title: String, style: CPAlertActionStyle, handler: CPAlertActionHandler, color: UIColor?
    public init(title t: String, style s: CPAlertActionStyle, handler f: @escaping CPAlertActionHandler) { (title, style, handler, color) = (t, s, f, nil) }
    public init(title t: String, color c: UIColor, handler f: @escaping CPAlertActionHandler) { (title, style, handler, color) = (t, .default, f, c) }
}
open class CPAlertTemplate: CPTemplate, @unchecked Sendable { public let titleVariants: [String], actions: [CPAlertAction]; open class var maximumActionCount: Int { 2 }; public init(titleVariants t: [String], actions a: [CPAlertAction]) { (titleVariants, actions) = (t, a); super.init() }; public required init?(coder c: NSCoder) { return nil } }
open class CPActionSheetTemplate: CPTemplate, @unchecked Sendable { public let title: String?, message: String?, actions: [CPAlertAction]; public init(title t: String?, message m: String?, actions a: [CPAlertAction]) { (title, message, actions) = (t, m, a); super.init() }; public required init?(coder c: NSCoder) { return nil } }

// MARK: Lists

@MainActor public protocol CPListTemplateItem: NSObjectProtocol { var text: String? { get }; var userInfo: Any? { get set }; var isEnabled: Bool { get set } }
@MainActor public protocol CPSelectableListItem: CPListTemplateItem { var handler: ((any CPSelectableListItem, @escaping () -> Void) -> Void)? { get set } }
@_foreign public enum CPListItemAccessoryType: Int, Sendable { case none, disclosureIndicator, cloud }
@_foreign public enum CPListItemPlayingIndicatorLocation: Int, Sendable { case leading, trailing }
public let CPMaximumListItemImageSize = CGSize(width: 44, height: 44), CPMaximumListSectionImageSize = CGSize(width: 30, height: 30), CPMaximumNumberOfGridImages = 8, CPMaximumListImageRowItemImageSize = CGSize(width: 76, height: 76), CPMaximumMessageItemImageSize = CGSize(width: 44, height: 44), CPButtonMaximumImageSize = CGSize(width: 50, height: 50), CPGridButtonMaximumImageSize = CGSize(width: 76, height: 76), CPMapButtonMaximumImageSize = CGSize(width: 44, height: 44), CPNowPlayingButtonMaximumImageSize = CGSize(width: 35, height: 35)
open class CPListItem: NSObject, CPSelectableListItem {
    public private(set) var text: String?, detailText: String?, image: UIImage?, accessoryImage: UIImage?
    open var accessoryType = CPListItemAccessoryType.none, userInfo: Any?, isEnabled = true, isExplicitContent = false, isPlaying = false, playbackProgress: CGFloat = 0, playingIndicatorLocation = CPListItemPlayingIndicatorLocation.trailing, handler: ((any CPSelectableListItem, @escaping () -> Void) -> Void)?
    open class var maximumImageSize: CGSize { CPMaximumListItemImageSize }
    public init(text t: String?, detailText d: String?) { (text, detailText) = (t, d) }
    public init(text t: String?, detailText d: String?, image i: UIImage?) { (text, detailText, image) = (t, d, i) }
    public init(text t: String?, detailText d: String?, image i: UIImage?, accessoryImage a: UIImage?, accessoryType k: CPListItemAccessoryType) { (text, detailText, image, accessoryImage, accessoryType) = (t, d, i, a, k) }
    public init(text t: String?, detailText d: String?, image i: UIImage?, showsDisclosureIndicator s: Bool) { (text, detailText, image, accessoryType) = (t, d, i, s ? .disclosureIndicator : .none) }
    open var showsDisclosureIndicator: Bool { accessoryType == .disclosureIndicator }
    open func setText(_ t: String) { text = t }
    open func setDetailText(_ t: String?) { detailText = t }
    open func setImage(_ i: UIImage?) { image = i }
    open func setAccessoryImage(_ i: UIImage?) { accessoryImage = i }
}
open class CPListImageRowItem: NSObject, CPSelectableListItem {
    open var text: String?, userInfo: Any?, isEnabled = true, handler: ((any CPSelectableListItem, @escaping () -> Void) -> Void)?, listImageRowHandler: ((CPListImageRowItem, Int, @escaping () -> Void) -> Void)?, imageTitles: [String] = []
    public private(set) var gridImages: [UIImage]
    open class var maximumImageSize: CGSize { CPMaximumListImageRowItemImageSize }
    public init(text t: String?, images i: [UIImage]) { (text, gridImages) = (t, i) }
    public init(text t: String?, images i: [UIImage], imageTitles n: [String]) { (text, gridImages, imageTitles) = (t, i, n) }
    open func update(_ i: [UIImage]) { gridImages = i }
}
open class CPListSection: NSObject {
    public let items: [any CPListTemplateItem], header: String?, sectionIndexTitle: String?, headerSubtitle: String?
    open var headerImage: UIImage?
    public init(items i: [any CPListTemplateItem], header h: String?, sectionIndexTitle s: String?) { (items, header, sectionIndexTitle, headerSubtitle) = (i, h, s, nil) }
    public init(items i: [any CPListTemplateItem]) { (items, header, sectionIndexTitle, headerSubtitle) = (i, nil, nil, nil) }
    public init(items i: [any CPListTemplateItem], header h: String, headerSubtitle u: String?, headerImage m: UIImage?, headerButton: Any?, sectionIndexTitle s: String?) { (items, header, sectionIndexTitle, headerSubtitle, headerImage) = (i, h, s, u, m) }
    open func index(of i: any CPListTemplateItem) -> Int { items.firstIndex { $0 === i } ?? NSNotFound }
    open func item(at i: Int) -> any CPListTemplateItem { items[i] }
}
@MainActor public protocol CPListTemplateDelegate: NSObjectProtocol { func listTemplate(_ t: CPListTemplate, didSelect: CPListItem, completionHandler: @escaping () -> Void) }
open class CPListTemplate: CPTemplate, CPBarButtonProviding, @unchecked Sendable {
    open weak var delegate: (any CPListTemplateDelegate)?
    public let title: String?
    public private(set) var sections: [CPListSection]
    open var emptyViewTitleVariants: [String] = [], emptyViewSubtitleVariants: [String] = [], leadingNavigationBarButtons: [CPBarButton] = [], trailingNavigationBarButtons: [CPBarButton] = [], backButton: CPBarButton?
    open class var maximumItemCount: Int { 500 }
    open class var maximumSectionCount: Int { 500 }
    public init(title t: String?, sections s: [CPListSection]) { (title, sections) = (t, s); super.init() }
    public required init?(coder c: NSCoder) { return nil }
    open var sectionCount: Int { sections.count }
    @MainActor open var itemCount: Int { sections.reduce(0) { $0 + $1.items.count } }
    open func updateSections(_ s: [CPListSection]) { sections = s }
}

// MARK: Other pages

open class CPGridButton: NSObject, @unchecked Sendable { public let titleVariants: [String], image: UIImage, handler: ((CPGridButton) -> Void)?; open var isEnabled = true; public init(titleVariants t: [String], image i: UIImage, handler f: ((CPGridButton) -> Void)? = nil) { (titleVariants, image, handler) = (t, i, f) } }
public let CPGridTemplateMaximumItems = 8
open class CPGridTemplate: CPTemplate, CPBarButtonProviding, @unchecked Sendable {
    public private(set) var title: String?, gridButtons: [CPGridButton]
    open var leadingNavigationBarButtons: [CPBarButton] = [], trailingNavigationBarButtons: [CPBarButton] = [], backButton: CPBarButton?
    public init(title t: String?, gridButtons g: [CPGridButton]) { (title, gridButtons) = (t, g); super.init() }
    public required init?(coder c: NSCoder) { return nil }
    open func updateGridButtons(_ g: [CPGridButton]) { gridButtons = g }
    open func updateTitle(_ t: String) { title = t }
}
open class CPInformationItem: NSObject, @unchecked Sendable { public let title: String?, detail: String?; public init(title t: String?, detail d: String?) { (title, detail) = (t, d) } }
@_foreign public enum CPTextButtonStyle: Int, Sendable { case normal, cancel, confirm }
open class CPTextButton: NSObject, @unchecked Sendable { open var title: String; public let textStyle: CPTextButtonStyle, handler: ((CPTextButton) -> Void)?; public init(title t: String, textStyle s: CPTextButtonStyle, handler f: ((CPTextButton) -> Void)? = nil) { (title, textStyle, handler) = (t, s, f) } }
@_foreign public enum CPInformationTemplateLayout: Int, Sendable { case leading, twoColumn }
open class CPInformationTemplate: CPTemplate, CPBarButtonProviding, @unchecked Sendable {
    open var title: String, items: [CPInformationItem], actions: [CPTextButton], leadingNavigationBarButtons: [CPBarButton] = [], trailingNavigationBarButtons: [CPBarButton] = [], backButton: CPBarButton?
    public let layout: CPInformationTemplateLayout
    public init(title t: String, layout l: CPInformationTemplateLayout, items i: [CPInformationItem], actions a: [CPTextButton]) { (title, layout, items, actions) = (t, l, i, a); super.init() }
    public required init?(coder c: NSCoder) { return nil }
}
@MainActor public protocol CPTabBarTemplateDelegate: NSObjectProtocol { func tabBarTemplate(_ t: CPTabBarTemplate, didSelect: CPTemplate) }
open class CPTabBarTemplate: CPTemplate, @unchecked Sendable {
    open weak var delegate: (any CPTabBarTemplateDelegate)?
    public private(set) var templates: [CPTemplate], selectedTemplate: CPTemplate?
    open class var maximumTabCount: Int { 5 }
    public init(templates t: [CPTemplate]) { (templates, selectedTemplate) = (t, t.first); super.init() }
    public required init?(coder c: NSCoder) { return nil }
    open func updateTemplates(_ t: [CPTemplate]) { templates = t; if !t.contains(where: { $0 === selectedTemplate }) { selectedTemplate = t.first } }
    open func select(_ t: CPTemplate) { selectedTemplate = t }
    open func selectTemplate(at i: Int) { selectedTemplate = templates[i] }
}
open class CPNowPlayingButton: NSObject, @unchecked Sendable { open var isEnabled = true, isSelected = false; let handler: ((CPNowPlayingButton) -> Void)?; public init(handler f: ((CPNowPlayingButton) -> Void)? = nil) { handler = f } }
open class CPNowPlayingShuffleButton: CPNowPlayingButton, @unchecked Sendable {}
open class CPNowPlayingRepeatButton: CPNowPlayingButton, @unchecked Sendable {}
open class CPNowPlayingAddToLibraryButton: CPNowPlayingButton, @unchecked Sendable {}
open class CPNowPlayingMoreButton: CPNowPlayingButton, @unchecked Sendable {}
open class CPNowPlayingPlaybackRateButton: CPNowPlayingButton, @unchecked Sendable {}
open class CPNowPlayingImageButton: CPNowPlayingButton, @unchecked Sendable { public let image: UIImage?; public init(image i: UIImage, handler f: ((CPNowPlayingButton) -> Void)? = nil) { image = i; super.init(handler: f) } }
public protocol CPNowPlayingTemplateObserver: NSObjectProtocol { func nowPlayingTemplateUpNextButtonTapped(_ t: CPNowPlayingTemplate); func nowPlayingTemplateAlbumArtistButtonTapped(_ t: CPNowPlayingTemplate) }
extension CPNowPlayingTemplateObserver { public func nowPlayingTemplateUpNextButtonTapped(_ t: CPNowPlayingTemplate) {}; public func nowPlayingTemplateAlbumArtistButtonTapped(_ t: CPNowPlayingTemplate) {} }
open class CPNowPlayingTemplate: CPTemplate, @unchecked Sendable {
    public static let shared = CPNowPlayingTemplate()
    public private(set) var nowPlayingButtons: [CPNowPlayingButton] = []
    private var all: [any CPNowPlayingTemplateObserver] = []
    open var isUpNextButtonEnabled = false, isAlbumArtistButtonEnabled = false, upNextTitle = ""
    open func add(_ o: any CPNowPlayingTemplateObserver) { all.append(o) }
    open func remove(_ o: any CPNowPlayingTemplateObserver) { all.removeAll { $0 === o } }
    open func updateNowPlayingButtons(_ b: [CPNowPlayingButton]) { nowPlayingButtons = b }
}
public protocol CPSearchTemplateDelegate: NSObjectProtocol { func searchTemplate(_ t: CPSearchTemplate, updatedSearchText: String, completionHandler: @escaping ([CPListItem]) -> Void); func searchTemplate(_ t: CPSearchTemplate, selectedResult: CPListItem, completionHandler: @escaping () -> Void); func searchTemplateSearchButtonPressed(_ t: CPSearchTemplate) }
extension CPSearchTemplateDelegate { public func searchTemplateSearchButtonPressed(_ t: CPSearchTemplate) {} }
open class CPSearchTemplate: CPTemplate, @unchecked Sendable { open weak var delegate: (any CPSearchTemplateDelegate)?; public override init() { super.init() }; public required init?(coder c: NSCoder) { return nil } }
open class CPVoiceControlState: NSObject, @unchecked Sendable { public let identifier: String, titleVariants: [String]?, image: UIImage?, repeats: Bool; public init(identifier i: String, titleVariants t: [String]?, image m: UIImage?, repeats r: Bool) { (identifier, titleVariants, image, repeats) = (i, t, m, r) } }
open class CPVoiceControlTemplate: CPTemplate, @unchecked Sendable { public let voiceControlStates: [CPVoiceControlState]; public private(set) var activeStateIdentifier: String?; public init(voiceControlStates s: [CPVoiceControlState]) { voiceControlStates = s; activeStateIdentifier = s.first?.identifier; super.init() }; public required init?(coder c: NSCoder) { return nil }; open func activateVoiceControlState(withIdentifier i: String) { activeStateIdentifier = i } }
open class CPPointOfInterest: NSObject, @unchecked Sendable { open var location: MKMapItem, title: String, subtitle: String?, summary: String?, detailTitle: String?, detailSubtitle: String?, detailSummary: String?, pinImage: UIImage?, primaryButton: CPTextButton?, secondaryButton: CPTextButton?, userInfo: Any?; public init(location l: MKMapItem, title t: String, subtitle s: String?, summary m: String?, detailTitle dt: String?, detailSubtitle ds: String?, detailSummary dm: String?, pinImage p: UIImage?) { (location, title, subtitle, summary, detailTitle, detailSubtitle, detailSummary, pinImage) = (l, t, s, m, dt, ds, dm, p) } }
public protocol CPPointOfInterestTemplateDelegate: NSObjectProtocol { func pointOfInterestTemplate(_ t: CPPointOfInterestTemplate, didChangeMapRegion: MKCoordinateRegion); func pointOfInterestTemplate(_ t: CPPointOfInterestTemplate, didSelectPointOfInterest: CPPointOfInterest) }
extension CPPointOfInterestTemplateDelegate { public func pointOfInterestTemplate(_ t: CPPointOfInterestTemplate, didSelectPointOfInterest: CPPointOfInterest) {} }
open class CPPointOfInterestTemplate: CPTemplate, CPBarButtonProviding, @unchecked Sendable {
    open var title: String, leadingNavigationBarButtons: [CPBarButton] = [], trailingNavigationBarButtons: [CPBarButton] = [], backButton: CPBarButton?
    public private(set) var pointsOfInterest: [CPPointOfInterest], selectedIndex: Int
    open weak var pointOfInterestDelegate: (any CPPointOfInterestTemplateDelegate)?
    public init(title t: String, pointsOfInterest p: [CPPointOfInterest], selectedIndex i: Int) { (title, pointsOfInterest, selectedIndex) = (t, p, i); super.init() }
    public required init?(coder c: NSCoder) { return nil }
    open func setPointsOfInterest(_ p: [CPPointOfInterest], selectedIndex i: Int) { (pointsOfInterest, selectedIndex) = (p, i) }
}
open class CPMapButton: NSObject, @unchecked Sendable { open var image: UIImage?, focusedImage: UIImage?, isEnabled = true, isHidden = false; let handler: ((CPMapButton) -> Void)?; public init(handler f: ((CPMapButton) -> Void)? = nil) { handler = f } }
public protocol CPMapTemplateDelegate: NSObjectProtocol { func mapTemplateDidShowPanningInterface(_ t: CPMapTemplate); func mapTemplateDidDismissPanningInterface(_ t: CPMapTemplate); func mapTemplate(_ t: CPMapTemplate, startedTrip: CPTrip, using: CPRouteChoice); func mapTemplateDidCancelNavigation(_ t: CPMapTemplate) }
extension CPMapTemplateDelegate { public func mapTemplateDidShowPanningInterface(_ t: CPMapTemplate) {}; public func mapTemplateDidDismissPanningInterface(_ t: CPMapTemplate) {}; public func mapTemplate(_ t: CPMapTemplate, startedTrip: CPTrip, using: CPRouteChoice) {}; public func mapTemplateDidCancelNavigation(_ t: CPMapTemplate) {} }
open class CPRouteChoice: NSObject, @unchecked Sendable { public let summaryVariants: [String], additionalInformationVariants: [String]?, selectionSummaryVariants: [String]?; open var userInfo: Any?; public init(summaryVariants s: [String], additionalInformationVariants a: [String], selectionSummaryVariants e: [String]) { (summaryVariants, additionalInformationVariants, selectionSummaryVariants) = (s, a, e) } }
open class CPTrip: NSObject, @unchecked Sendable { public let origin: MKMapItem, destination: MKMapItem, routeChoices: [CPRouteChoice]; open var userInfo: Any?; public init(origin o: MKMapItem, destination d: MKMapItem, routeChoices r: [CPRouteChoice]) { (origin, destination, routeChoices) = (o, d, r) } }
open class CPTravelEstimates: NSObject, @unchecked Sendable { public let distanceRemaining: Measurement<UnitLength>, timeRemaining: TimeInterval; public init(distanceRemaining d: Measurement<UnitLength>, timeRemaining t: TimeInterval) { (distanceRemaining, timeRemaining) = (d, t) } }
open class CPManeuver: NSObject, @unchecked Sendable { public override init() {}; open var symbolImage: UIImage?, junctionImage: UIImage?, instructionVariants: [String] = [], initialTravelEstimates: CPTravelEstimates?, userInfo: Any? }
open class CPNavigationSession: NSObject, @unchecked Sendable { public let trip: CPTrip; open var upcomingManeuvers: [CPManeuver] = []; init(_ t: CPTrip) { trip = t }; open func finishTrip() {}; open func cancelTrip() {}; open func updateEstimates(_ e: CPTravelEstimates, for m: CPManeuver) {} }
open class CPMapTemplate: CPTemplate, CPBarButtonProviding, @unchecked Sendable {
    public override init() { super.init() }
    public required init?(coder c: NSCoder) { return nil }
    open var guidanceBackgroundColor: UIColor! = .black, mapButtons: [CPMapButton] = [], automaticallyHidesNavigationBar = true, hidesButtonsWithNavigationBar = false, leadingNavigationBarButtons: [CPBarButton] = [], trailingNavigationBarButtons: [CPBarButton] = [], backButton: CPBarButton?
    open weak var mapDelegate: (any CPMapTemplateDelegate)?
    open private(set) var isPanningInterfaceVisible = false
    open func showPanningInterface(animated a: Bool) { isPanningInterfaceVisible = true; mapDelegate?.mapTemplateDidShowPanningInterface(self) }
    open func dismissPanningInterface(animated a: Bool) { isPanningInterfaceVisible = false; mapDelegate?.mapTemplateDidDismissPanningInterface(self) }
    open func showTripPreviews(_ t: [CPTrip], textConfiguration: Any? = nil) {}
    open func hideTripPreviews() {}
    open func startNavigationSession(for t: CPTrip) -> CPNavigationSession { CPNavigationSession(t) }
    open func updateEstimates(_ e: CPTravelEstimates, for t: CPTrip) {}
}

// MARK: The scene

@MainActor public protocol CPInterfaceControllerDelegate: NSObjectProtocol { func templateWillAppear(_ t: CPTemplate, animated: Bool); func templateDidAppear(_ t: CPTemplate, animated: Bool); func templateWillDisappear(_ t: CPTemplate, animated: Bool); func templateDidDisappear(_ t: CPTemplate, animated: Bool) }
extension CPInterfaceControllerDelegate { public func templateWillAppear(_ t: CPTemplate, animated: Bool) {}; public func templateDidAppear(_ t: CPTemplate, animated: Bool) {}; public func templateWillDisappear(_ t: CPTemplate, animated: Bool) {}; public func templateDidDisappear(_ t: CPTemplate, animated: Bool) {} }
@MainActor open class CPInterfaceController: NSObject {
    override init() {}
    open weak var delegate: (any CPInterfaceControllerDelegate)?
    open var prefersDarkUserInterfaceStyle = false
    public private(set) var templates: [CPTemplate] = [], presentedTemplate: CPTemplate?
    open var rootTemplate: CPTemplate { templates.first ?? CPTemplate() }
    open var topTemplate: CPTemplate? { templates.last }
    open var carTraitCollection: UITraitCollection { UITraitCollection(userInterfaceIdiom: .carPlay) }
    private func go(to all: [CPTemplate], _ a: Bool, _ f: ((Bool, (any Error)?) -> Void)?) { let (old, new) = (templates.last, all.last); if let old, old !== new { delegate?.templateWillDisappear(old, animated: a) }; if let new, old !== new { delegate?.templateWillAppear(new, animated: a) }; templates = all; if let old, old !== new { delegate?.templateDidDisappear(old, animated: a) }; if let new, old !== new { delegate?.templateDidAppear(new, animated: a) }; f?(true, nil) }
    open func setRootTemplate(_ t: CPTemplate, animated a: Bool, completion f: ((Bool, (any Error)?) -> Void)? = nil) { go(to: [t], a, f) }
    open func pushTemplate(_ t: CPTemplate, animated a: Bool, completion f: ((Bool, (any Error)?) -> Void)? = nil) { go(to: templates + [t], a, f) }
    open func popTemplate(animated a: Bool, completion f: ((Bool, (any Error)?) -> Void)? = nil) { go(to: templates.count > 1 ? Array(templates.dropLast()) : templates, a, f) }
    open func popToRootTemplate(animated a: Bool, completion f: ((Bool, (any Error)?) -> Void)? = nil) { go(to: Array(templates.prefix(1)), a, f) }
    open func pop(to t: CPTemplate, animated a: Bool, completion f: ((Bool, (any Error)?) -> Void)? = nil) { go(to: templates.firstIndex { $0 === t }.map { Array(templates[...$0]) } ?? templates, a, f) }
    open func presentTemplate(_ t: CPTemplate, animated a: Bool, completion f: ((Bool, (any Error)?) -> Void)? = nil) { presentedTemplate = t; f?(true, nil) }
    open func dismissTemplate(animated a: Bool, completion f: ((Bool, (any Error)?) -> Void)? = nil) { presentedTemplate = nil; f?(true, nil) }
}
open class CPWindow: UIWindow { public let mapButtonSafeAreaLayoutGuide = UILayoutGuide(); open weak var templateApplicationScene: CPTemplateApplicationScene? }
@MainActor public protocol CPTemplateApplicationSceneDelegate: UISceneDelegate { func templateApplicationScene(_ s: CPTemplateApplicationScene, didConnect: CPInterfaceController); func templateApplicationScene(_ s: CPTemplateApplicationScene, didConnect: CPInterfaceController, to: CPWindow); func templateApplicationScene(_ s: CPTemplateApplicationScene, didDisconnectInterfaceController: CPInterfaceController); func templateApplicationScene(_ s: CPTemplateApplicationScene, didDisconnect: CPInterfaceController, from: CPWindow); func templateApplicationScene(_ s: CPTemplateApplicationScene, didSelect: CPNavigationAlert) }
extension CPTemplateApplicationSceneDelegate { public func templateApplicationScene(_ s: CPTemplateApplicationScene, didConnect: CPInterfaceController) {}; public func templateApplicationScene(_ s: CPTemplateApplicationScene, didConnect: CPInterfaceController, to: CPWindow) {}; public func templateApplicationScene(_ s: CPTemplateApplicationScene, didDisconnectInterfaceController: CPInterfaceController) {}; public func templateApplicationScene(_ s: CPTemplateApplicationScene, didDisconnect: CPInterfaceController, from: CPWindow) {}; public func templateApplicationScene(_ s: CPTemplateApplicationScene, didSelect: CPNavigationAlert) {} }
open class CPNavigationAlert: NSObject, @unchecked Sendable { public let titleVariants: [String], subtitleVariants: [String], duration: TimeInterval, primaryAction: CPAlertAction, secondaryAction: CPAlertAction?; public init(titleVariants t: [String], subtitleVariants s: [String]?, image: UIImage?, primaryAction p: CPAlertAction, secondaryAction e: CPAlertAction?, duration d: TimeInterval) { (titleVariants, subtitleVariants, duration, primaryAction, secondaryAction) = (t, s ?? [], d, p, e) } }
open class CPTemplateApplicationScene: UIScene { open var interfaceController: CPInterfaceController { unready("the scene of a car's screen") }; open var carWindow: CPWindow { unready("the scene of a car's screen") } }
extension UISceneSession.Role { public static let carTemplateApplication = Self(rawValue: "CPTemplateApplicationSceneSessionRoleApplication") }
open class CPSessionConfiguration: NSObject, @unchecked Sendable {
    @_foreign("CPLimitableUserInterface") public struct LimitableUserInterface: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let keyboard = Self(rawValue: 1), lists = Self(rawValue: 2) }
    @_foreign("CPContentStyle") public struct ContentStyle: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let light = Self(rawValue: 1), dark = Self(rawValue: 2) }
    open weak var delegate: (any CPSessionConfigurationDelegate)?
    open var limitedUserInterfaces: LimitableUserInterface { [] }
    open var contentStyle: ContentStyle { .light }
    public init(delegate d: any CPSessionConfigurationDelegate) { delegate = d }
}
public protocol CPSessionConfigurationDelegate: NSObjectProtocol { func sessionConfiguration(_ c: CPSessionConfiguration, limitedUserInterfacesChanged: CPSessionConfiguration.LimitableUserInterface); func sessionConfiguration(_ c: CPSessionConfiguration, contentStyleChanged: CPSessionConfiguration.ContentStyle) }
extension CPSessionConfigurationDelegate { public func sessionConfiguration(_ c: CPSessionConfiguration, limitedUserInterfacesChanged: CPSessionConfiguration.LimitableUserInterface) {}; public func sessionConfiguration(_ c: CPSessionConfiguration, contentStyleChanged: CPSessionConfiguration.ContentStyle) {} }
