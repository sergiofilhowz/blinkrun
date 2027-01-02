import CoreGraphics

// What an app says of a compositional layout: items in groups, groups in sections, and what stands around them. How that becomes
// places is in `Compositional.swift`.

@MainActor @preconcurrency public final class NSCollectionLayoutDimension: NSObject, NSCopying {
    enum Way { case wide, high, fixed, guess, even }
    let way: Way
    public let dimension: CGFloat
    private init(_ w: Way, _ d: CGFloat) { (way, dimension) = (w, d) }
    public class func fractionalWidth(_ f: CGFloat) -> Self { Self(.wide, f) }
    public class func fractionalHeight(_ f: CGFloat) -> Self { Self(.high, f) }
    public class func absolute(_ v: CGFloat) -> Self { Self(.fixed, v) }
    public class func estimated(_ v: CGFloat) -> Self { Self(.guess, v) }
    public class func uniformAcrossSiblings(estimate v: CGFloat) -> Self { Self(.even, v) }
    public var isFractionalWidth: Bool { way == .wide }
    public var isFractionalHeight: Bool { way == .high }
    public var isAbsolute: Bool { way == .fixed }
    public var isEstimated: Bool { way == .guess }
    public var isUniformAcrossSiblings: Bool { way == .even }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    var isGuess: Bool { way == .guess || way == .even }
    /// Whole px, and never more than there is
    func length(in s: CGSize) -> CGFloat { switch way { case .wide: (s.width * dimension * 3).rounded(.down) / 3; case .high: (s.height * dimension * 3).rounded(.down) / 3; default: dimension } }
    public override func isEqual(_ o: Any?) -> Bool { (o as? NSCollectionLayoutDimension).map { $0.way == way && $0.dimension == dimension } ?? false }
}
@MainActor @preconcurrency public final class NSCollectionLayoutSize: NSObject, NSCopying {
    public let widthDimension: NSCollectionLayoutDimension, heightDimension: NSCollectionLayoutDimension
    public init(widthDimension w: NSCollectionLayoutDimension, heightDimension h: NSCollectionLayoutDimension) { (widthDimension, heightDimension) = (w, h) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    func size(in s: CGSize) -> CGSize { CGSize(width: widthDimension.length(in: s), height: heightDimension.length(in: s)) }
    public override func isEqual(_ o: Any?) -> Bool { (o as? NSCollectionLayoutSize).map { $0.widthDimension.isEqual(widthDimension) && $0.heightDimension.isEqual(heightDimension) } ?? false }
}
@MainActor @preconcurrency public final class NSCollectionLayoutSpacing: NSObject, NSCopying {
    public let spacing: CGFloat, isFlexible: Bool
    private init(_ s: CGFloat, _ f: Bool) { (spacing, isFlexible) = (s, f) }
    public class func flexible(_ s: CGFloat) -> Self { Self(s, true) }
    public class func fixed(_ s: CGFloat) -> Self { Self(s, false) }
    public var isFixed: Bool { !isFlexible }
    public func copy(with zone: NSZone? = nil) -> Any { self }
}
@MainActor @preconcurrency public final class NSCollectionLayoutEdgeSpacing: NSObject, NSCopying {
    public let leading: NSCollectionLayoutSpacing?, top: NSCollectionLayoutSpacing?, trailing: NSCollectionLayoutSpacing?, bottom: NSCollectionLayoutSpacing?
    public init(leading l: NSCollectionLayoutSpacing?, top t: NSCollectionLayoutSpacing?, trailing r: NSCollectionLayoutSpacing?, bottom b: NSCollectionLayoutSpacing?) { (leading, top, trailing, bottom) = (l, t, r, b) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
}
@MainActor @preconcurrency public final class NSCollectionLayoutAnchor: NSObject, NSCopying {
    public let edges: NSDirectionalRectEdge, offset: CGPoint, isFractionalOffset: Bool
    public var isAbsoluteOffset: Bool { !isFractionalOffset }
    public init(edges e: NSDirectionalRectEdge) { (edges, offset, isFractionalOffset) = (e, .zero, false) }
    public init(edges e: NSDirectionalRectEdge, absoluteOffset o: CGPoint) { (edges, offset, isFractionalOffset) = (e, o, false) }
    public init(edges e: NSDirectionalRectEdge, fractionalOffset o: CGPoint) { (edges, offset, isFractionalOffset) = (e, o, true) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    /// The point of a thing that this is, without the offset
    func point(_ r: CGRect) -> CGPoint { CGPoint(x: edges.contains(.leading) ? r.minX : edges.contains(.trailing) ? r.maxX : r.midX, y: edges.contains(.top) ? r.minY : edges.contains(.bottom) ? r.maxY : r.midY) }
    func moved(_ s: CGSize) -> CGPoint { isFractionalOffset ? CGPoint(x: offset.x * s.width, y: offset.y * s.height) : offset }
}

// MARK: Items

@MainActor @preconcurrency open class NSCollectionLayoutItem: NSObject, NSCopying {
    public let layoutSize: NSCollectionLayoutSize
    public internal(set) var supplementaryItems: [NSCollectionLayoutSupplementaryItem]
    open var contentInsets = NSDirectionalEdgeInsets.zero, edgeSpacing: NSCollectionLayoutEdgeSpacing?
    public init(layoutSize s: NSCollectionLayoutSize, supplementaryItems e: [NSCollectionLayoutSupplementaryItem] = []) { (layoutSize, supplementaryItems) = (s, e) }
    open func copy(with zone: NSZone? = nil) -> Any { let i = NSCollectionLayoutItem(layoutSize: layoutSize, supplementaryItems: supplementaryItems); (i.contentInsets, i.edgeSpacing) = (contentInsets, edgeSpacing); return i }
    /// How many cells there are in it
    var count: Int { 1 }
}
@MainActor @preconcurrency open class NSCollectionLayoutSupplementaryItem: NSCollectionLayoutItem {
    public let elementKind: String, containerAnchor: NSCollectionLayoutAnchor, itemAnchor: NSCollectionLayoutAnchor?
    open var zIndex = 1
    public init(layoutSize s: NSCollectionLayoutSize, elementKind k: String, containerAnchor c: NSCollectionLayoutAnchor, itemAnchor i: NSCollectionLayoutAnchor? = nil) { (elementKind, containerAnchor, itemAnchor) = (k, c, i); super.init(layoutSize: s) }
    open override func copy(with zone: NSZone? = nil) -> Any { let i = NSCollectionLayoutSupplementaryItem(layoutSize: layoutSize, elementKind: elementKind, containerAnchor: containerAnchor, itemAnchor: itemAnchor); (i.contentInsets, i.edgeSpacing, i.zIndex) = (contentInsets, edgeSpacing, zIndex); return i }
}
@_foreign public nonisolated enum NSRectAlignment: Int, Sendable { case none, top, topLeading, leading, bottomLeading, bottom, bottomTrailing, trailing, topTrailing }
@MainActor @preconcurrency open class NSCollectionLayoutBoundarySupplementaryItem: NSCollectionLayoutSupplementaryItem {
    public let alignment: NSRectAlignment, offset: CGPoint
    open var extendsBoundary = true, pinToVisibleBounds = false
    public init(layoutSize s: NSCollectionLayoutSize, elementKind k: String, alignment a: NSRectAlignment, absoluteOffset o: CGPoint = .zero) { (alignment, offset) = (a, o); super.init(layoutSize: s, elementKind: k, containerAnchor: NSCollectionLayoutAnchor(edges: [])) }
    open override func copy(with zone: NSZone? = nil) -> Any { let i = NSCollectionLayoutBoundarySupplementaryItem(layoutSize: layoutSize, elementKind: elementKind, alignment: alignment, absoluteOffset: offset); (i.contentInsets, i.edgeSpacing, i.zIndex, i.extendsBoundary, i.pinToVisibleBounds) = (contentInsets, edgeSpacing, zIndex, extendsBoundary, pinToVisibleBounds); return i }
    /// Before the cells, or after them: nil at a side
    var isHead: Bool? { switch alignment { case .top, .topLeading, .topTrailing: true; case .bottom, .bottomLeading, .bottomTrailing: false; default: nil } }
}
@MainActor @preconcurrency open class NSCollectionLayoutDecorationItem: NSCollectionLayoutItem {
    public let elementKind: String
    open var zIndex = 0
    private init(_ k: String) { elementKind = k; super.init(layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .fractionalHeight(1))) }
    public class func background(elementKind k: String) -> Self { NSCollectionLayoutDecorationItem(k) as! Self }
    open override func copy(with zone: NSZone? = nil) -> Any { let i = NSCollectionLayoutDecorationItem(elementKind); (i.contentInsets, i.zIndex) = (contentInsets, zIndex); return i }
}
@MainActor @preconcurrency public final class NSCollectionLayoutGroupCustomItem: NSObject, NSCopying {
    public let frame: CGRect, zIndex: Int
    public init(frame f: CGRect, zIndex z: Int = 0) { (frame, zIndex) = (f, z) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
}
public typealias NSCollectionLayoutGroupCustomItemProvider = (any NSCollectionLayoutEnvironment) -> [NSCollectionLayoutGroupCustomItem]
@MainActor @preconcurrency open class NSCollectionLayoutGroup: NSCollectionLayoutItem {
    /// How its items stand: as many as there is room for, or so many; `evenly`: each has the same part of the room, whatever it says.
    enum Way { case fills, times(Int), evenly(Int), own(NSCollectionLayoutGroupCustomItemProvider) }
    public private(set) var subitems: [NSCollectionLayoutItem]
    let isAcross: Bool, way: Way
    open var interItemSpacing: NSCollectionLayoutSpacing?
    open override var supplementaryItems: [NSCollectionLayoutSupplementaryItem] { get { extras } set { extras = newValue } }
    private var extras: [NSCollectionLayoutSupplementaryItem] = []
    init(_ s: NSCollectionLayoutSize, _ all: [NSCollectionLayoutItem], across: Bool, _ w: Way) { (subitems, isAcross, way) = (all, across, w); super.init(layoutSize: s) }
    public class func horizontal(layoutSize s: NSCollectionLayoutSize, subitems: [NSCollectionLayoutItem]) -> Self { NSCollectionLayoutGroup(s, subitems, across: true, .fills) as! Self }
    public class func vertical(layoutSize s: NSCollectionLayoutSize, subitems: [NSCollectionLayoutItem]) -> Self { NSCollectionLayoutGroup(s, subitems, across: false, .fills) as! Self }
    public class func horizontal(layoutSize s: NSCollectionLayoutSize, repeatingSubitem i: NSCollectionLayoutItem, count: Int) -> Self { NSCollectionLayoutGroup(s, [i], across: true, .times(count)) as! Self }
    public class func vertical(layoutSize s: NSCollectionLayoutSize, repeatingSubitem i: NSCollectionLayoutItem, count: Int) -> Self { NSCollectionLayoutGroup(s, [i], across: false, .times(count)) as! Self }
    public class func horizontal(layoutSize s: NSCollectionLayoutSize, subitem i: NSCollectionLayoutItem, count: Int) -> Self { NSCollectionLayoutGroup(s, [i], across: true, .evenly(count)) as! Self }
    public class func vertical(layoutSize s: NSCollectionLayoutSize, subitem i: NSCollectionLayoutItem, count: Int) -> Self { NSCollectionLayoutGroup(s, [i], across: false, .evenly(count)) as! Self }
    public class func custom(layoutSize s: NSCollectionLayoutSize, itemProvider p: @escaping NSCollectionLayoutGroupCustomItemProvider) -> Self { NSCollectionLayoutGroup(s, [], across: true, .own(p)) as! Self }
    open override func copy(with zone: NSZone? = nil) -> Any { let g = NSCollectionLayoutGroup(layoutSize, subitems, across: isAcross, way); (g.contentInsets, g.edgeSpacing, g.interItemSpacing, g.extras) = (contentInsets, edgeSpacing, interItemSpacing, extras); return g }
    open func visualDescription() -> String { "NSCollectionLayoutGroup of \(subitems.count) items, \(isAcross ? "horizontal" : "vertical")" }
}

// MARK: Sections

@_foreign public nonisolated enum UICollectionLayoutSectionOrthogonalScrollingBehavior: Int, Sendable { case none, continuous, continuousGroupLeadingBoundary, paging, groupPaging, groupPagingCentered }
@_foreign public nonisolated enum UIContentInsetsReference: Int, Sendable { case automatic, none, safeArea, layoutMargins, readableContent }
@MainActor @preconcurrency public final class UICollectionLayoutSectionOrthogonalScrollingProperties: NSObject {
    @_foreign public nonisolated struct DecelerationRate: RawRepresentable, Hashable, Sendable { public let rawValue: CGFloat; public init(rawValue: CGFloat) { self.rawValue = rawValue }; public static let automatic = Self(rawValue: -1), normal = Self(rawValue: 0.998), fast = Self(rawValue: 0.99) }
    @_foreign public nonisolated enum Bounce: Int, Sendable { case automatic, always, never }
    public var decelerationRate = DecelerationRate.automatic, bounce = Bounce.automatic
    public override func isEqual(_ o: Any?) -> Bool { (o as? UICollectionLayoutSectionOrthogonalScrollingProperties).map { $0.decelerationRate == decelerationRate && $0.bounce == bounce } ?? false }
    public override var hash: Int { bounce.rawValue }
}
public typealias NSCollectionLayoutSectionVisibleItemsInvalidationHandler = ([any NSCollectionLayoutVisibleItem], CGPoint, any NSCollectionLayoutEnvironment) -> Void
@MainActor @preconcurrency open class NSCollectionLayoutSection: NSObject, NSCopying {
    let group: NSCollectionLayoutGroup
    open var contentInsets = NSDirectionalEdgeInsets.zero, interGroupSpacing: CGFloat = 0, contentInsetsReference = UIContentInsetsReference.automatic, supplementaryContentInsetsReference = UIContentInsetsReference.automatic
    open var orthogonalScrollingBehavior = UICollectionLayoutSectionOrthogonalScrollingBehavior.none, boundarySupplementaryItems: [NSCollectionLayoutBoundarySupplementaryItem] = [], supplementariesFollowContentInsets = true
    public let orthogonalScrollingProperties = UICollectionLayoutSectionOrthogonalScrollingProperties()
    open var visibleItemsInvalidationHandler: NSCollectionLayoutSectionVisibleItemsInvalidationHandler?, decorationItems: [NSCollectionLayoutDecorationItem] = []
    /// A list's: what its rows have
    var list: ListLook?
    public init(group g: NSCollectionLayoutGroup) { group = g }
    open func copy(with zone: NSZone? = nil) -> Any {
        let s = NSCollectionLayoutSection(group: group)
        (s.contentInsets, s.interGroupSpacing, s.contentInsetsReference, s.supplementaryContentInsetsReference, s.orthogonalScrollingBehavior) = (contentInsets, interGroupSpacing, contentInsetsReference, supplementaryContentInsetsReference, orthogonalScrollingBehavior)
        (s.boundarySupplementaryItems, s.supplementariesFollowContentInsets, s.visibleItemsInvalidationHandler, s.decorationItems, s.list) = (boundarySupplementaryItems, supplementariesFollowContentInsets, visibleItemsInvalidationHandler, decorationItems, list)
        return s
    }
}

// MARK: Where it is laid out

@MainActor @preconcurrency public protocol NSCollectionLayoutContainer: NSObjectProtocol { var contentSize: CGSize { get }; var effectiveContentSize: CGSize { get }; var contentInsets: NSDirectionalEdgeInsets { get }; var effectiveContentInsets: NSDirectionalEdgeInsets { get } }
@MainActor @preconcurrency public protocol NSCollectionLayoutEnvironment: NSObjectProtocol { var container: any NSCollectionLayoutContainer { get }; var traitCollection: UITraitCollection { get } }
@MainActor @preconcurrency public protocol NSCollectionLayoutVisibleItem: UIDynamicItem {
    var alpha: CGFloat { get set }
    var zIndex: Int { get set }
    var isHidden: Bool { get set }
    var center: CGPoint { get set }
    var transform3D: CATransform3D { get set }
    var name: String { get }
    var indexPath: IndexPath { get }
    var frame: CGRect { get }
    var representedElementCategory: UICollectionView.ElementCategory { get }
    var representedElementKind: String? { get }
}
/// Of a section, or of a group that an app fills by itself.
final class Around: NSObject, NSCollectionLayoutEnvironment, NSCollectionLayoutContainer {
    let contentSize: CGSize, contentInsets: NSDirectionalEdgeInsets, traitCollection: UITraitCollection
    /// Which section it is, of how many
    let section: Int, of: Int, isUnderLarge: Bool
    init(_ s: CGSize, _ i: NSDirectionalEdgeInsets = .zero, _ t: UITraitCollection, section n: Int = 0, of all: Int = 1, under: Bool = false) { (contentSize, contentInsets, traitCollection, section, of, isUnderLarge) = (s, i, t, n, all, under) }
    var container: any NSCollectionLayoutContainer { self }
    var effectiveContentSize: CGSize { CGSize(width: contentSize.width - contentInsets.leading - contentInsets.trailing, height: contentSize.height - contentInsets.top - contentInsets.bottom) }
    var effectiveContentInsets: NSDirectionalEdgeInsets { contentInsets }
}
