public struct ProposedViewSize: Equatable, Sendable {
    public var width: CGFloat?, height: CGFloat?
    public init(width: CGFloat?, height: CGFloat?) { (self.width, self.height) = (width, height) }
    public init(_ s: CGSize) { (width, height) = (s.width, s.height) }
    public static let zero = Self(width: 0, height: 0), unspecified = Self(width: nil, height: nil), infinity = Self(width: .infinity, height: .infinity)
    public func replacingUnspecifiedDimensions(by s: CGSize = CGSize(width: 10, height: 10)) -> CGSize { CGSize(width: width ?? s.width, height: height ?? s.height) }
}
public protocol LayoutValueKey { associatedtype Value; static var defaultValue: Value { get } }
/// One of the views that a layout places. The tree will answer for it.
@MainActor public protocol Placed: AnyObject { func size(_ p: ProposedViewSize) -> CGSize; func dimensions(_ p: ProposedViewSize) -> ViewDimensions; func put(_ at: CGPoint, _ anchor: UnitPoint, _ p: ProposedViewSize); func value(_ k: ObjectIdentifier) -> Any?; var priority: Double { get }; var spacing: ViewSpacing { get }; var said: ContainerValues { get } }
public struct LayoutSubview: Equatable {
    let own: any Placed
    public static func == (a: Self, b: Self) -> Bool { a.own === b.own }
    private func ask<T>(_ f: @MainActor (any Placed) -> T) -> T { nonisolated(unsafe) let own = own; return MainActor.assumeIsolated { UnsafeGiven(v: f(own)) }.v }
    public subscript<K: LayoutValueKey>(key: K.Type) -> K.Value { ask { $0.value(ObjectIdentifier(key)) } as? K.Value ?? K.defaultValue }
    public var priority: Double { ask { $0.priority } }
    public var spacing: ViewSpacing { ask { $0.spacing } }
    public var containerValues: ContainerValues { ask { $0.said } }
    public func sizeThatFits(_ p: ProposedViewSize) -> CGSize { ask { $0.size(p) } }
    public func dimensions(in p: ProposedViewSize) -> ViewDimensions { ask { $0.dimensions(p) } }
    public func place(at p: CGPoint, anchor: UnitPoint = .topLeading, proposal: ProposedViewSize) { ask { $0.put(p, anchor, proposal) } }
}
struct UnsafeGiven<T>: @unchecked Sendable { let v: T }
public struct LayoutSubviews: Equatable, RandomAccessCollection { let all: [LayoutSubview]; public var layoutDirection: LayoutDirection; public var startIndex: Int { 0 }; public var endIndex: Int { all.count }; public subscript(i: Int) -> LayoutSubview { all[i] }; public subscript(r: Range<Int>) -> LayoutSubviews { LayoutSubviews(all: Array(all[r]), layoutDirection: layoutDirection) }; public subscript<S: Sequence>(indices: S) -> LayoutSubviews where S.Element == Int { LayoutSubviews(all: indices.map { all[$0] }, layoutDirection: layoutDirection) } }
public struct LayoutProperties: Sendable { public var stackOrientation: Axis?; public init() {} }
public protocol Layout: Animatable {
    typealias Subviews = LayoutSubviews
    associatedtype Cache = Void
    static var layoutProperties: LayoutProperties { get }
    func makeCache(subviews: Subviews) -> Cache
    func updateCache(_ cache: inout Cache, subviews: Subviews)
    func spacing(subviews: Subviews, cache: inout Cache) -> ViewSpacing
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache)
    func explicitAlignment(of guide: HorizontalAlignment, in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGFloat?
    func explicitAlignment(of guide: VerticalAlignment, in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGFloat?
}
extension Layout {
    public static var layoutProperties: LayoutProperties { LayoutProperties() }
    public func updateCache(_ cache: inout Cache, subviews: Subviews) { cache = makeCache(subviews: subviews) }
    public func spacing(subviews: Subviews, cache: inout Cache) -> ViewSpacing { .over(subviews.map(\.spacing)) }
    public func explicitAlignment(of guide: HorizontalAlignment, in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGFloat? { nil }
    public func explicitAlignment(of guide: VerticalAlignment, in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGFloat? { nil }
    public func callAsFunction<V: View>(@ViewBuilder _ content: () -> V) -> some View { LaidOut(layout: self, content: content()) }
}
extension Layout where Cache == Void { public func makeCache(subviews: Subviews) {} }
public struct LaidOut<L: Layout, Content: View>: Basic { let layout: L, content: Content; nonisolated init(layout: L, content: Content) { (self.layout, self.content) = (layout, content) } }
/// The usual stacks as layouts. Their places aren't worked out yet.
public protocol UsualLayout: Layout where Cache == Void {}
extension UsualLayout { public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize { unready("the size of \(Self.self)") }; public func placeSubviews(in: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) { unready("the places of \(Self.self)") as Void } }
public struct HStackLayout: UsualLayout { public var alignment: VerticalAlignment, spacing: CGFloat?; public init(alignment: VerticalAlignment = .center, spacing: CGFloat? = nil) { (self.alignment, self.spacing) = (alignment, spacing) } }
public struct VStackLayout: UsualLayout { public var alignment: HorizontalAlignment, spacing: CGFloat?; public init(alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil) { (self.alignment, self.spacing) = (alignment, spacing) } }
public struct ZStackLayout: UsualLayout { public var alignment: Alignment; public init(alignment: Alignment = .center) { self.alignment = alignment } }
public struct GridLayout: UsualLayout { public var alignment: Alignment, horizontalSpacing: CGFloat?, verticalSpacing: CGFloat?; public init(alignment: Alignment = .center, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil) { (self.alignment, self.horizontalSpacing, self.verticalSpacing) = (alignment, horizontalSpacing, verticalSpacing) } }
public struct AnyLayout: Layout {
    public final class Cache { var own: Any; init(_ o: Any) { own = o } }
    let own: any Layout
    public init<L: Layout>(_ l: L) { own = l }
    private func size<L: Layout>(_ l: L, _ p: ProposedViewSize, _ s: Subviews, _ c: Cache) -> CGSize { var k = c.own as! L.Cache; defer { c.own = k }; return l.sizeThatFits(proposal: p, subviews: s, cache: &k) }
    private func put<L: Layout>(_ l: L, _ r: CGRect, _ p: ProposedViewSize, _ s: Subviews, _ c: Cache) { var k = c.own as! L.Cache; l.placeSubviews(in: r, proposal: p, subviews: s, cache: &k); c.own = k }
    public func makeCache(subviews: Subviews) -> Cache { Cache(own.makeCache(subviews: subviews)) }
    public func sizeThatFits(proposal p: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize { size(own, p, subviews, cache) }
    public func placeSubviews(in r: CGRect, proposal p: ProposedViewSize, subviews: Subviews, cache: inout Cache) { put(own, r, p, subviews, cache) }
}

public struct HStack<Content: View>: Basic { let alignment: VerticalAlignment, spacing: CGFloat?, content: Content; public nonisolated init(alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) { (self.alignment, self.spacing, self.content) = (alignment, spacing, content()) } }
public struct VStack<Content: View>: Basic { let alignment: HorizontalAlignment, spacing: CGFloat?, content: Content; public nonisolated init(alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) { (self.alignment, self.spacing, self.content) = (alignment, spacing, content()) } }
public struct ZStack<Content: View>: Basic { let alignment: Alignment, content: Content; public nonisolated init(alignment: Alignment = .center, @ViewBuilder content: () -> Content) { (self.alignment, self.content) = (alignment, content()) } }
public struct PinnedScrollableViews: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let sectionHeaders = Self(rawValue: 1), sectionFooters = Self(rawValue: 2) }
public struct LazyVStack<Content: View>: Basic { let alignment: HorizontalAlignment, spacing: CGFloat?, pinned: PinnedScrollableViews, content: Content; public nonisolated init(alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = [], @ViewBuilder content: () -> Content) { (self.alignment, self.spacing, pinned, self.content) = (alignment, spacing, pinnedViews, content()) } }
public struct LazyHStack<Content: View>: Basic { let alignment: VerticalAlignment, spacing: CGFloat?, pinned: PinnedScrollableViews, content: Content; public nonisolated init(alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = [], @ViewBuilder content: () -> Content) { (self.alignment, self.spacing, pinned, self.content) = (alignment, spacing, pinnedViews, content()) } }
public struct GridItem: Equatable, Sendable { public enum Size: Equatable, Sendable { case fixed(CGFloat), flexible(minimum: CGFloat = 10, maximum: CGFloat = .infinity), adaptive(minimum: CGFloat, maximum: CGFloat = .infinity) }; public var size: Size, spacing: CGFloat?, alignment: Alignment?; public init(_ size: Size = .flexible(), spacing: CGFloat? = nil, alignment: Alignment? = nil) { (self.size, self.spacing, self.alignment) = (size, spacing, alignment) } }
public struct LazyVGrid<Content: View>: Basic { let columns: [GridItem], alignment: HorizontalAlignment, spacing: CGFloat?, pinned: PinnedScrollableViews, content: Content; public nonisolated init(columns: [GridItem], alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = [], @ViewBuilder content: () -> Content) { (self.columns, self.alignment, self.spacing, pinned, self.content) = (columns, alignment, spacing, pinnedViews, content()) } }
public struct LazyHGrid<Content: View>: Basic { let rows: [GridItem], alignment: VerticalAlignment, spacing: CGFloat?, pinned: PinnedScrollableViews, content: Content; public nonisolated init(rows: [GridItem], alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = [], @ViewBuilder content: () -> Content) { (self.rows, self.alignment, self.spacing, pinned, self.content) = (rows, alignment, spacing, pinnedViews, content()) } }
public struct Grid<Content: View>: Basic { let layout: GridLayout, content: Content; public nonisolated init(alignment: Alignment = .center, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil, @ViewBuilder content: () -> Content) { (layout, self.content) = (GridLayout(alignment: alignment, horizontalSpacing: horizontalSpacing, verticalSpacing: verticalSpacing), content()) } }
public struct GridRow<Content: View>: Basic { let alignment: VerticalAlignment?, content: Content; public nonisolated init(alignment: VerticalAlignment? = nil, @ViewBuilder content: () -> Content) { (self.alignment, self.content) = (alignment, content()) } }
public struct Spacer: Basic { public var minLength: CGFloat?; public nonisolated init(minLength: CGFloat? = nil) { self.minLength = minLength } }
public struct Divider: Basic { public nonisolated init() {} }
public struct ViewThatFits<Content: View>: Basic { let axes: Axis.Set, content: Content; public nonisolated init(in axes: Axis.Set = [.horizontal, .vertical], @ViewBuilder content: () -> Content) { (self.axes, self.content) = (axes, content()) } }

// MARK: Places

public protocol CoordinateSpaceProtocol: Sendable { var coordinateSpace: CoordinateSpace { get } }
public enum CoordinateSpace: Hashable, @unchecked Sendable { case global, local, named(AnyHashable); public var isGlobal: Bool { self == .global }; public var isLocal: Bool { self == .local } }
public struct NamedCoordinateSpace: CoordinateSpaceProtocol, Equatable { let own: CoordinateSpace; public var coordinateSpace: CoordinateSpace { own } }
public struct LocalCoordinateSpace: CoordinateSpaceProtocol { public init() {}; public var coordinateSpace: CoordinateSpace { .local } }
public struct GlobalCoordinateSpace: CoordinateSpaceProtocol { public init() {}; public var coordinateSpace: CoordinateSpace { .global } }
extension CoordinateSpaceProtocol where Self == NamedCoordinateSpace { public static func named(_ n: some Hashable) -> Self { Self(own: .named(AnyHashable(n))) }; public static var scrollView: Self { named("scrollView") }; public static func scrollView(axis: Axis) -> Self { named("scrollView") } }
extension CoordinateSpaceProtocol where Self == LocalCoordinateSpace { public static var local: Self { Self() } }
extension CoordinateSpaceProtocol where Self == GlobalCoordinateSpace { public static var global: Self { Self() } }
public struct RectangleCornerInsets: Hashable, Sendable { public var topLeading: CGSize, topTrailing: CGSize, bottomLeading: CGSize, bottomTrailing: CGSize; public init(topLeading: CGSize = .zero, topTrailing: CGSize = .zero, bottomLeading: CGSize = .zero, bottomTrailing: CGSize = .zero) { (self.topLeading, self.topTrailing, self.bottomLeading, self.bottomTrailing) = (topLeading, topTrailing, bottomLeading, bottomTrailing) } }
public struct GeometryProxy: Sendable {
    public let size: CGSize, safeAreaInsets: EdgeInsets
    let own: Spot
    /// What a window's own buttons take of each corner. A phone has none.
    public var containerCornerInsets: RectangleCornerInsets { RectangleCornerInsets() }
    /// How round its corners are to be to lie in those of the shape around it, if there is one that says how round its own are.
    public var concentricCornerRadii: RectangleCornerRadii? { concentricCornerRadii(in: CGRect(origin: .zero, size: size)) }
    public func concentricCornerRadii(in frame: CGRect) -> RectangleCornerRadii? {
        let own = own
        own.asked = true
        return MainActor.assumeIsolated { own.box.flatMap { b in
            let w = Within(box: b, shift: b.frame.origin, mirrored: b.env.layoutDirection == .rightToLeft ? b.frame.width : nil)
            return w.around(frame)?.shape is any RoundedRectangularShape ? w.corners(frame) : nil
        } }
    }
    public func frame(in s: some CoordinateSpaceProtocol) -> CGRect { frame(in: s.coordinateSpace) }
    @_disfavoredOverload public func frame(in s: CoordinateSpace) -> CGRect { let own = own, size = size; if s != .local { own.asked = true }; return MainActor.assumeIsolated { own.box?.frame(in: s) ?? CGRect(origin: .zero, size: size) } }
    public func bounds(of s: NamedCoordinateSpace) -> CGRect? { let own = own; own.asked = true; return MainActor.assumeIsolated { own.box.flatMap { me in s == .scrollView ? me.scrolledRoom : me.named(s.own).flatMap { me.isBent(below: $0) ? nil : $0.converted(to: me) } } } }
    public subscript<T>(a: Anchor<T>) -> T {
        if a.source.name == "each" { return (a.source.values[0] as! (GeometryProxy, Spot, CGRect) -> T)(self, a.spot, a.at) }
        let own = own
        return MainActor.assumeIsolated {
            // Of a view that was made anew meanwhile: where it last was. Who asks is asked again once the new one is in its place.
            let v = a.source.values, me = own.box
            func part(_ r: CGRect) -> CGRect {
                guard let me else { return r.offsetBy(dx: a.at.minX, dy: a.at.minY) }
                if let b = a.spot.box { return b.converted(r.offsetBy(dx: b.frame.minX, dy: b.frame.minY), to: me) }
                let here = me.frame(in: .global)
                return r.offsetBy(dx: a.at.minX - here.minX, dy: a.at.minY - here.minY)
            }
            func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { part(CGRect(x: x, y: y, width: 0, height: 0)).origin }
            let size = a.spot.box?.frame.size ?? a.at.size
            return UnsafeGiven(v: a.source.name == "bounds" ? part(CGRect(origin: .zero, size: size)) as! T : a.source.name == "rect" ? part(v[0] as! CGRect) as! T : a.source.name == "point" ? point((v[0] as! CGPoint).x, (v[0] as! CGPoint).y) as! T : point((v[0] as! UnitPoint).x * size.width, (v[0] as! UnitPoint).y * size.height) as! T)
        }.v
    }
    public func reservedRegions(kind: ReservedRegion.Kind, options: ReservedRegion.QueryOptions = [], layoutDirectionBehavior: LayoutDirectionBehavior = .mirrors) -> [ReservedRegion] { [] }
}
/// What of a view something else has for itself: the fold of a screen, a camera in it.
public struct ReservedRegion: Identifiable, Hashable, Sendable, CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: String { "ReservedRegion(id: \(id), kind: \(kind), frame: \(frame), margins: \(margins), isActive: \(isActive))" }
    public var debugDescription: String { description }
    public var customMirror: Mirror { Mirror(self, children: ["id": id, "kind": kind, "frame": frame, "margins": margins, "isActive": isActive], displayStyle: .struct) }
    public struct ID: Hashable, Sendable, CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
        let own: Int
        public var description: String { "\(own)" }
        public var debugDescription: String { description }
        public var customMirror: Mirror { Mirror(self, children: []) }
    }
    public struct Kind: Hashable, Sendable, CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
        let own: Int
        public static let occlusion = Self(own: 0), division = Self(own: 1)
        public var description: String { own == 0 ? "occlusion" : "division" }
        public var debugDescription: String { description }
        public var customMirror: Mirror { Mirror(self, children: []) }
    }
    public struct QueryOptions: OptionSet, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let includeInactive = Self(rawValue: 1) }
    public let id: ID, kind: Kind, frame: CGRect, margins: EdgeInsets, isActive: Bool
}
public struct GeometryReader<Content: View>: Basic { public var content: (GeometryProxy) -> Content; public nonisolated init(@ViewBuilder content: @escaping (GeometryProxy) -> Content) { self.content = content } }

// MARK: Scrolling

public struct ScrollView<Content: View>: Basic { public var content: Content, axes: Axis.Set, showsIndicators: Bool; public nonisolated init(_ axes: Axis.Set = .vertical, showsIndicators: Bool = true, @ViewBuilder content: () -> Content) { (self.axes, self.showsIndicators, self.content) = (axes, showsIndicators, content()) } }
/// A name of which nobody knows the type any more: elements of a `ForEach` are looked for by the type of their names and don't answer to it, only what has it by `id(_:)`.
struct Untyped: Hashable { let id: AnyHashable }
public struct ScrollViewProxy { let node: WeakNode; public func scrollTo<ID: Hashable>(_ id: ID, anchor: UnitPoint? = nil) { let node = node, id = (id as? AnyHashable).flatMap { ID.self == AnyHashable.self ? AnyHashable(Untyped(id: $0)) : $0 } ?? AnyHashable(id), a = Moving.now?.animation; Moving.now?.touched = true; if let n = node.node, let h = n.host, let there = n.named(id)?.node, h.isFresh(there), there.ups().contains(where: { $0 is any Lazy && !($0 is any Listing) }), /* with a bar of the app's own it has a size by then */ !there.ups().contains(where: { ($0 as? any Told)?.toldName == "safeAreaBar" }) { return }; node.node?.host?.settled { node.node?.scrollTo(id, anchor, with: a) } } }
public struct ScrollViewReader<Content: View>: Basic { public var content: (ScrollViewProxy) -> Content; public nonisolated init(@ViewBuilder content: @escaping (ScrollViewProxy) -> Content) { self.content = content } }
/// Where a scroll view is: at an element, an edge or a point. A finger that scrolls makes it the user's: then it is at no edge and no point any more,
/// and names the element that is in sight, if its names are of the type it was made for.
public struct ScrollPosition: Equatable, Sendable {
    private enum Spot: Equatable { case point(CGPoint), x(CGFloat), y(CGFloat) }
    /// `turn` counts how often it was sent somewhere: to where it is already is another time too, and whoever watches hears it.
    private var id: UncheckedHashable?, spot: Spot?, side: Edge?, kind: ObjectIdentifier, byUser = false, turn = 0
    private(set) var anchor: UnitPoint?
    struct UncheckedHashable: Equatable, @unchecked Sendable { let v: any Hashable & Sendable; static func == (a: Self, b: Self) -> Bool { AnyHashable(a.v) == AnyHashable(b.v) } }
    var name: AnyHashable? { id.map { AnyHashable($0.v) } }
    public init(idType: (some Hashable & Sendable).Type = Never.self) { kind = ObjectIdentifier(idType) }
    public init<ID: Hashable & Sendable>(id: ID, anchor: UnitPoint? = nil) { (self.id, self.anchor, kind) = (UncheckedHashable(v: id), anchor, ObjectIdentifier(ID.self)) }
    public init(idType: (some Hashable & Sendable).Type = Never.self, edge: Edge) { (side, kind) = (edge, ObjectIdentifier(idType)) }
    public init(idType: (some Hashable & Sendable).Type = Never.self, point: CGPoint) { (spot, kind) = (.point(point), ObjectIdentifier(idType)) }
    public init(idType: (some Hashable & Sendable).Type = Never.self, x: CGFloat, y: CGFloat) { self.init(idType: idType, point: CGPoint(x: x, y: y)) }
    public init(idType: (some Hashable & Sendable).Type = Never.self, x: CGFloat) { (spot, kind) = (.x(x), ObjectIdentifier(idType)) }
    public init(idType: (some Hashable & Sendable).Type = Never.self, y: CGFloat) { (spot, kind) = (.y(y), ObjectIdentifier(idType)) }
    public var viewID: (any Hashable & Sendable)? { id?.v }
    public func viewID<T: Hashable & Sendable>(type: T.Type) -> T? { id?.v as? T }
    public var edge: Edge? { side }
    public var point: CGPoint? { if case .point(let p) = spot { return p }; return nil }
    public var x: CGFloat? { if case .x(let x) = spot { return x }; return nil }
    public var y: CGFloat? { if case .y(let y) = spot { return y }; return nil }
    /// The point to go to, where only one side of it is said from where it is now on the other.
    @_spi(Modules) public func goal(from now: CGPoint) -> CGPoint? { switch spot { case .point(let p): p; case .x(let x): CGPoint(x: x, y: now.y); case .y(let y): CGPoint(x: now.x, y: y); case nil: nil } }
    public var isPositionedByUser: Bool { get { byUser } set { byUser = newValue; if newValue { (spot, side) = (nil, nil) } } }
    private mutating func go(_ i: UncheckedHashable?, _ a: UnitPoint?, _ p: Spot?, _ e: Edge?) { (id, anchor, spot, side, byUser, turn) = (i, a, p, e, false, turn &+ 1) }
    public mutating func scrollTo<ID: Hashable & Sendable>(id: ID, anchor: UnitPoint? = nil) { go(UncheckedHashable(v: id), anchor, nil, nil); kind = ObjectIdentifier(ID.self) }
    public mutating func scrollTo(edge: Edge) { go(nil, nil, nil, edge) }
    public mutating func scrollTo(point: CGPoint) { go(nil, nil, .point(point), nil) }
    public mutating func scrollTo(x: CGFloat, y: CGFloat) { scrollTo(point: CGPoint(x: x, y: y)) }
    public mutating func scrollTo(x: CGFloat) { go(nil, nil, .x(x), nil) }
    public mutating func scrollTo(y: CGFloat) { go(nil, nil, .y(y), nil) }
    /// Whether the names of elements are of no interest to it
    var namesNone: Bool { kind == ObjectIdentifier(Never.self) }
    /// A finger went on to where this element is.
    mutating func went(to top: Any?) {
        isPositionedByUser = true
        guard !namesNone else { return }
        if let v = top as? any Hashable & Sendable, ObjectIdentifier(type(of: v)) == kind { id = UncheckedHashable(v: v) } else { id = nil }
    }
}
public enum ScrollPhase: Hashable, Sendable, CustomDebugStringConvertible { case idle, tracking, interacting, decelerating, animating; public var debugDescription: String { switch self { case .idle: "idle"; case .tracking: "tracking"; case .interacting: "interacting"; case .decelerating: "decelerating"; case .animating: "animating" } }; public var isScrolling: Bool { self != .idle } }
public struct ScrollGeometry: Equatable, Sendable, CustomDebugStringConvertible {
    public var debugDescription: String { "<ScrollGeometry: contentOffset \(contentOffset), contentSize \(contentSize), contentInsets <top: \(contentInsets.top), leading: \(contentInsets.leading), bottom: \(contentInsets.bottom), trailing: \(contentInsets.trailing)>, containerSize \(containerSize), visibleRect \(visibleRect)>" }
    public var contentOffset: CGPoint, contentSize: CGSize, contentInsets: EdgeInsets, containerSize: CGSize
    public init(contentOffset: CGPoint, contentSize: CGSize, contentInsets: EdgeInsets, containerSize: CGSize) { (self.contentOffset, self.contentSize, self.contentInsets, self.containerSize) = (contentOffset, contentSize, contentInsets, containerSize); whole = containerSize }
    /// All that one sees of it. What an app makes up has no more of that than it says there is room.
    var whole: CGSize
    /// With what lies under bars, which `bounds` leaves out at its end though it begins as early.
    public var visibleRect: CGRect { CGRect(origin: contentOffset, size: whole) }
    public var bounds: CGRect { CGRect(origin: contentOffset, size: containerSize) }
}
public struct ScrollPhaseChangeContext { public let geometry: ScrollGeometry; public var velocity: CGVector? }
public struct ScrollTarget: Hashable, Sendable { public var rect: CGRect, anchor: UnitPoint?; public init(rect: CGRect, anchor: UnitPoint? = nil) { (self.rect, self.anchor) = (rect, anchor) }; public func hash(into h: inout Hasher) { h.combine(rect.minX); h.combine(rect.minY); h.combine(anchor) } }
@dynamicMemberLookup public struct ScrollTargetBehaviorContext { public let originalTarget: ScrollTarget, velocity: CGVector, contentSize: CGSize, containerSize: CGSize, axes: Axis.Set; let env: EnvironmentValues; public subscript<T>(dynamicMember p: KeyPath<EnvironmentValues, T>) -> T { env[keyPath: p] } }
public protocol ScrollTargetBehavior {
    typealias TargetContext = ScrollTargetBehaviorContext
    typealias Properties = ScrollTargetBehaviorProperties
    typealias PropertiesContext = ScrollTargetBehaviorPropertiesContext
    func updateTarget(_ t: inout ScrollTarget, context: TargetContext)
    func properties(context: PropertiesContext) -> Properties
}
/// Whether a swipe goes less far than it does elsewhere.
public struct ScrollTargetBehaviorProperties: Equatable, Sendable { public var limitsScrolls = false; public init() {} }
public struct ScrollTargetBehaviorPropertiesContext { public let environment: EnvironmentValues, axes: Axis.Set }
extension ScrollTargetBehavior { public func properties(context: PropertiesContext) -> Properties { Properties() } }
/// Any of them, for an app that now wants one and now another.
public struct AnyScrollTargetBehavior: ScrollTargetBehavior {
    public var base: any ScrollTargetBehavior
    public init(_ base: some ScrollTargetBehavior) { self.base = (base as? Self)?.base ?? base }
    public func updateTarget(_ t: inout ScrollTarget, context: TargetContext) { base.updateTarget(&t, context: context) }
    public func properties(context: PropertiesContext) -> Properties { base.properties(context: context) }
}
public struct PagingScrollTargetBehavior: ScrollTargetBehavior {
    public init() {}
    /// The page that it goes towards, which is at most the next one.
    public func updateTarget(_ t: inout ScrollTarget, context c: TargetContext) {
        func page(_ now: CGFloat, _ to: CGFloat, _ room: CGFloat) -> CGFloat { let n = now / room; return room * max(n.rounded(.down), min((to / room).rounded(), n.rounded(.up))) }
        if c.axes.contains(.horizontal), c.containerSize.width > 0 { t.rect.origin.x = page(c.originalTarget.rect.minX, t.rect.minX, c.containerSize.width) }
        if c.axes.contains(.vertical), c.containerSize.height > 0 { t.rect.origin.y = page(c.originalTarget.rect.minY, t.rect.minY, c.containerSize.height) }
    }
}
public struct ViewAlignedScrollTargetBehavior: ScrollTargetBehavior { public struct LimitBehavior: Sendable { let own: Int; public static let automatic = Self(own: 0), always = Self(own: 1), alwaysByOne = Self(own: 2), alwaysByFew = Self(own: 3), never = Self(own: 4) }; let limit: LimitBehavior; public init(limitBehavior: LimitBehavior = .automatic) { limit = limitBehavior }; public init(limitBehavior: LimitBehavior = .automatic, anchor: UnitPoint?) { limit = limitBehavior }
    public func properties(context: PropertiesContext) -> Properties { var p = Properties(); p.limitsScrolls = true; return p }
    /// The scroll view that asks knows where its targets are.
    @MainActor static var aligns: (() -> [CGPoint])?
    /// To the start of the target that starts nearest to where it would go; if there is a limit, no more targets away than that.
    public func updateTarget(_ t: inout ScrollTarget, context c: TargetContext) {
        let to = t.rect.origin, all = MainActor.assumeIsolated { Self.aligns?() ?? [] }, across = c.axes.contains(.horizontal)
        func far(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(across ? a.x - b.x : 0, c.axes.contains(.vertical) ? a.y - b.y : 0) }
        func nearest(_ p: CGPoint) -> Int? { all.indices.min { far(all[$0], p) < far(all[$1], p) } }
        guard var i = nearest(to) else { return }
        if limit.own == 1 || limit.own == 2 || limit.own == 3, let from = nearest(c.originalTarget.rect.origin) {
            let most = limit.own == 2 ? 1 : max(1, all.filter { across ? $0.x >= 0 && $0.x < c.containerSize.width : $0.y >= 0 && $0.y < c.containerSize.height }.count)
            i = max(from - most, min(i, from + most))
        }
        t.rect.origin = all[i]
    }
}
extension ScrollTargetBehavior where Self == PagingScrollTargetBehavior { public static var paging: Self { Self() } }
extension ScrollTargetBehavior where Self == ViewAlignedScrollTargetBehavior { public static var viewAligned: Self { Self() }; public static func viewAligned(limitBehavior: ViewAlignedScrollTargetBehavior.LimitBehavior) -> Self { Self(limitBehavior: limitBehavior) }; public static func viewAligned(limitBehavior: ViewAlignedScrollTargetBehavior.LimitBehavior = .automatic, anchor: UnitPoint?) -> Self { Self(limitBehavior: limitBehavior, anchor: anchor) } }
public struct ScrollBounceBehavior: Equatable, Sendable { let own: Int; public static let automatic = Self(own: 0), always = Self(own: 1), basedOnSize = Self(own: 2) }
public struct ScrollIndicatorVisibility: Equatable, Sendable { let own: Int; public static let automatic = Self(own: 0), visible = Self(own: 1), hidden = Self(own: 2), never = Self(own: 3) }
public struct ScrollDismissesKeyboardMode: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), immediately = Self(own: 1), interactively = Self(own: 2), never = Self(own: 3) }
public struct ScrollAnchorRole: Hashable, Sendable { let own: Int; public static let initialOffset = Self(own: 0), sizeChanges = Self(own: 1), alignment = Self(own: 2) }
/// How what a view does at the ends of a scroll view goes with the scrolling.
public struct ScrollTransitionConfiguration: Sendable {
    /// How much of a view has to be in sight for it to look like itself.
    public struct Threshold: Sendable {
        indirect enum Own: Sendable { case part(Double), centred, between(Own, Own, Double), inset(Own, Double) }
        let own: Own
        public static let visible = Self(own: .part(1)), hidden = Self(own: .part(0)), centered = Self(own: .centred)
        public static func visible(_ amount: Double) -> Self { Self(own: .part(amount)) }
        public func interpolated(towards other: Self, amount: Double) -> Self { Self(own: .between(own, other.own, amount)) }
        public func inset(by distance: Double) -> Self { Self(own: .inset(own, distance)) }
        /// How far it is in by then, past the edge of a room of that length.
        func depth(_ size: CGFloat, _ room: CGFloat) -> CGFloat {
            func of(_ o: Own) -> CGFloat {
                switch o {
                case .part(let a): return CGFloat(a) * size
                case .centred: return (room + size) / 2
                case .between(let a, let b, let t): let a = of(a); return a + (of(b) - a) * CGFloat(t)
                case .inset(let a, let d): return of(a) + CGFloat(d)
                }
            }
            return of(own)
        }
    }
    enum Way: Sendable { case moved(Animation), along(UnitCurve, Animation?), none }
    var way: Way, from = Threshold.visible
    public static let animated = animated(), interactive = interactive(), identity = Self(way: .none)
    public static func animated(_ a: Animation = .default) -> Self { Self(way: .moved(a), from: .visible(0.5)) }
    public static func interactive(timingCurve: UnitCurve = .easeInOut) -> Self { Self(way: .along(timingCurve, nil)) }
    /// One that goes with the finger comes behind it then.
    public func animation(_ a: Animation) -> Self { var c = self; switch way { case .moved: c.way = .moved(a); case .along(let curve, _): c.way = .along(curve, a); case .none: break }; return c }
    public func threshold(_ t: Threshold) -> Self { var c = self; c.from = t; return c }
}
public enum ScrollTransitionPhase: Sendable { case topLeading, identity, bottomTrailing; public var isIdentity: Bool { self == .identity }; public var value: Double { self == .identity ? 0 : self == .topLeading ? -1 : 1 } }
public struct ContentMarginPlacement: Sendable { let own: Int; public static let automatic = Self(own: 0), scrollContent = Self(own: 1), scrollIndicators = Self(own: 2) }
public struct SafeAreaRegions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let container = Self(rawValue: 1), keyboard = Self(rawValue: 2), all = Self(rawValue: .max) }
public enum ContentMode: Hashable, CaseIterable, Sendable { case fit, fill }
