@_spi(Modules) import Foundation
import UIKit

// What Apple's maps know of a place: its card, its address in parts, what stands on the map by itself. There are no such places here. An
// app can write all of it, and is told where it asks for one.

/// Which parts of an address are looked for.
public final class MKAddressFilter: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    @_foreign public struct Options: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let country = Self(rawValue: 1), administrativeArea = Self(rawValue: 2), subAdministrativeArea = Self(rawValue: 4), locality = Self(rawValue: 8), subLocality = Self(rawValue: 16), postalCode = Self(rawValue: 32)
    }
    private let only: Options?, without: Options
    private init(_ a: Options?, _ b: Options) { (only, without) = (a, b) }
    public convenience init(including o: Options) { self.init(o, []) }
    public convenience init(excluding o: Options) { self.init(nil, o) }
    public convenience init(includingOptions o: Options) { self.init(o, []) }
    public convenience init(excludingOptions o: Options) { self.init(nil, o) }
    public static let includingAll = MKAddressFilter(nil, []), excludingAll = MKAddressFilter([], [])
    public func includes(_ o: Options) -> Bool { only?.isSuperset(of: o) ?? without.isDisjoint(with: o) }
    public func excludes(_ o: Options) -> Bool { !includes(o) }
    public func copy(with: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { if let only { c.encode(Int(only.rawValue), forKey: "only") }; c.encode(Int(without.rawValue), forKey: "without") }
    public convenience init?(coder c: NSCoder) { self.init(c.containsValue(forKey: "only") ? Options(rawValue: UInt(c.decodeInteger(forKey: "only"))) : nil, Options(rawValue: UInt(c.decodeInteger(forKey: "without")))) }
}
/// The address of a place as far as it is known by its parts: in one line or more, with its country or without.
public final class MKAddressRepresentations: NSObject, @unchecked Sendable {
    @_foreign public enum ContextStyle: Int, Sendable { case automatic, short, full }
    private let of: MKPlacemark, whole: String?
    init?(_ p: MKPlacemark, _ a: MKAddress?) { guard p.locality != nil || p.country != nil else { return nil }; (of, whole) = (p, a?.fullAddress) }
    public var cityName: String? { of.locality }
    public var regionName: String? { of.country }
    public var region: Locale.Region? { of.isoCountryCode.map { Locale.Region($0) } }
    public var cityWithContext: String? { cityWithContext(.automatic) }
    public func cityWithContext(_ s: ContextStyle) -> String? { of.locality.map { c in ([c] + [of.administrativeArea, s == .full ? of.country : nil].compactMap { $0 }).joined(separator: ", ") } }
    public func fullAddress(includingRegion r: Bool, singleLine: Bool) -> String? {
        let street = [of.subThoroughfare, of.thoroughfare].compactMap { $0 }.joined(separator: " "), city = [[of.locality, of.administrativeArea].compactMap { $0 }.joined(separator: ", "), of.postalCode ?? ""].filter { !$0.isEmpty }.joined(separator: " ")
        let all = [street, city, r ? of.country ?? "" : ""].filter { !$0.isEmpty }
        return all.isEmpty ? whole : all.joined(separator: singleLine ? ", " : "\n")
    }
}

/// How a place that the map has by itself is drawn.
public final class MKIconStyle: NSObject, @unchecked Sendable { public let backgroundColor: UIColor, image: UIImage; init(_ b: UIColor, _ i: UIImage) { (backgroundColor, image) = (b, i) } }
/// A place that the map has by itself. None is ever made, as this map has none.
public final class MKMapFeatureAnnotation: NSObject, MKAnnotation, @unchecked Sendable {
    @_foreign public enum FeatureType: Int, Sendable { case pointOfInterest, territory, physicalFeature }
    public let featureType: FeatureType, coordinate: CLLocationCoordinate2D, title: String?, iconStyle: MKIconStyle? = nil, pointOfInterestCategory: MKPointOfInterestCategory? = nil
    init(_ k: FeatureType, _ c: CLLocationCoordinate2D, _ t: String?) { (featureType, coordinate, title) = (k, c, t) }
}
/// One of the app's items on the map.
open class MKMapItemAnnotation: NSObject, MKAnnotation, @unchecked Sendable {
    public let mapItem: MKMapItem
    public init?(mapItem i: MKMapItem) { guard CLLocationCoordinate2DIsValid(i.placemark.coordinate) else { return nil }; mapItem = i }
    open var coordinate: CLLocationCoordinate2D { mapItem.placemark.coordinate }
    open var title: String? { mapItem.name }
    open var subtitle: String? { nil }
}
/// What Apple's servers say of a place by what it is called there.
open class MKMapItemRequest: NSObject, @unchecked Sendable {
    public let mapFeature: MapFeature?, mapFeatureAnnotation: MKMapFeatureAnnotation?, mapItemIdentifier: MKMapItem.Identifier?
    private init(_ f: MapFeature?, _ a: MKMapFeatureAnnotation?, _ i: MKMapItem.Identifier?) { (mapFeature, mapFeatureAnnotation, mapItemIdentifier) = (f, a, i) }
    public convenience init(feature: MapFeature) { self.init(feature, nil, nil) }
    public convenience init(mapFeatureAnnotation a: MKMapFeatureAnnotation) { self.init(nil, a, nil) }
    public convenience init(mapItemIdentifier i: MKMapItem.Identifier) { self.init(nil, nil, i) }
    /// For a place that is described otherwise
    @_spi(Modules) public convenience init(described: Void) { self.init(nil, nil, nil) }
    open var mapItem: MKMapItem { get async throws { unready("a place of Apple's maps: MKMapItemRequest") } }
    open func getMapItem(completionHandler: @escaping @MainActor @Sendable (MKMapItem?, (any Error)?) -> Void) { unready("a place of Apple's maps: MKMapItemRequest") }
    open var isLoading: Bool { false }
    open private(set) var isCancelled = false
    open func cancel() { isCancelled = true }
}

// MARK: The card of a place

@objc @MainActor @preconcurrency public protocol MKMapItemDetailViewControllerDelegate: NSObjectProtocol { func mapItemDetailViewControllerDidFinish(_ detailViewController: MKMapItemDetailViewController) }
/// An app may make it and give it another item; showing it is what can't be done.
@MainActor @preconcurrency open class MKMapItemDetailViewController: UIViewController {
    open weak var delegate: (any MKMapItemDetailViewControllerDelegate)?
    open var mapItem: MKMapItem?
    public init(mapItem i: MKMapItem?, displaysMap: Bool) { mapItem = i; super.init(nibName: nil, bundle: nil) }
    public convenience init(mapItem i: MKMapItem?) { self.init(mapItem: i, displaysMap: true) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open override func loadView() { unready("the card about a place of Apple's maps") }
}
/// What opens once a place is chosen: a card.
public final class MKSelectionAccessory: NSObject, @unchecked Sendable {
    public final class MapItemDetailPresentationStyle: NSObject, @unchecked Sendable {
        @_foreign public enum CalloutStyle: Int, Sendable { case automatic, full, compact }
        public static func automatic(presentationViewController: UIViewController? = nil) -> MapItemDetailPresentationStyle { MapItemDetailPresentationStyle() }
        public static var callout: MapItemDetailPresentationStyle { MapItemDetailPresentationStyle() }
        public static func callout(_ s: CalloutStyle = .automatic) -> MapItemDetailPresentationStyle { MapItemDetailPresentationStyle() }
        public static var openInMaps: MapItemDetailPresentationStyle { MapItemDetailPresentationStyle() }
        public static func sheet(presentedFrom: UIViewController) -> MapItemDetailPresentationStyle { MapItemDetailPresentationStyle() }
    }
    public static func mapItemDetail(_ s: MapItemDetailPresentationStyle) -> MKSelectionAccessory { MKSelectionAccessory() }
}

// MARK: A street

@objc @MainActor @preconcurrency public protocol MKLookAroundViewControllerDelegate: NSObjectProtocol {
    @objc optional func lookAroundViewControllerWillUpdateScene(_ viewController: MKLookAroundViewController)
    @objc optional func lookAroundViewControllerDidUpdateScene(_ viewController: MKLookAroundViewController)
    @objc optional func lookAroundViewControllerWillPresentFullScreen(_ viewController: MKLookAroundViewController)
    @objc optional func lookAroundViewControllerDidPresentFullScreen(_ viewController: MKLookAroundViewController)
    @objc optional func lookAroundViewControllerWillDismissFullScreen(_ viewController: MKLookAroundViewController)
    @objc optional func lookAroundViewControllerDidDismissFullScreen(_ viewController: MKLookAroundViewController)
}
/// Nobody has a scene to show in it, as asking for one is what can't be done. Without one it is an empty view, as Apple's.
@MainActor @preconcurrency open class MKLookAroundViewController: UIViewController {
    open weak var delegate: (any MKLookAroundViewControllerDelegate)?
    open var scene: MKLookAroundScene?, isNavigationEnabled = true, showsRoadLabels = true, pointOfInterestFilter: MKPointOfInterestFilter?, badgePosition = MKLookAroundBadgePosition.topLeading
    public init(scene: MKLookAroundScene) { self.scene = scene; super.init(nibName: nil, bundle: nil) }
    public override init(nibName: String?, bundle: Bundle?) { super.init(nibName: nibName, bundle: bundle) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
}
open class MKLookAroundSnapshotter: NSObject, @unchecked Sendable {
    open class Options: NSObject, @unchecked Sendable { public override init() {}; open var size = CGSize(width: 256, height: 256), pointOfInterestFilter: MKPointOfInterestFilter?, traitCollection = UITraitCollection() }
    open class Snapshot: NSObject, @unchecked Sendable { public let image = UIImage() }
    public init(scene: MKLookAroundScene, options: Options) {}
    open var isLoading: Bool { false }
    open var snapshot: Snapshot { get async throws { unready("pictures of a street: Look Around") } }
    open func getSnapshotWithCompletionHandler(_ f: @escaping @MainActor @Sendable (Snapshot?, (any Error)?) -> Void) { unready("pictures of a street: Look Around") }
    open func cancel() {}
}
