@_spi(Modules) import SwiftUI

// What a map of SwiftUI's is written with. Each part says what it is, and what is said around it counts where it says nothing.

@MainActor @preconcurrency public protocol MapContent { associatedtype Body: MapContent; @MapContentBuilder @MainActor @preconcurrency var body: Self.Body { get } }
extension Never: MapContent {}
extension MapContent where Body == Never { public var body: Never { unready("the body of \(Self.self)") } }
/// One that the module knows by itself, so it has no body.
@MainActor protocol KnownMapContent: MapContent { func add(_ to: MapParts, _ look: MapLook) }

@resultBuilder public struct MapContentBuilder {
    public static func buildExpression<C: MapContent>(_ c: C) -> C { c }
    public static func buildBlock() -> EmptyMapContent { EmptyMapContent() }
    public static func buildBlock<C: MapContent>(_ c: C) -> C { c }
    public static func buildBlock<each C: MapContent>(_ c: repeat each C) -> TupleMapContent<(repeat each C)> { var all: [any MapContent] = []; repeat all.append(each c); return TupleMapContent(value: (repeat each c), all: all) }
    public static func buildIf<C: MapContent>(_ c: C?) -> C? { c }
    public static func buildEither<A: MapContent, B: MapContent>(first: A) -> _EitherMapContent<A, B> { _EitherMapContent(own: first) }
    public static func buildEither<A: MapContent, B: MapContent>(second: B) -> _EitherMapContent<A, B> { _EitherMapContent(own: second) }
    public static func buildLimitedAvailability<C: MapContent>(_ c: C) -> AnyMapContent { AnyMapContent(c) }
}
public struct EmptyMapContent: MapContent, KnownMapContent { public typealias Body = Never; public nonisolated init() {}; func add(_ to: MapParts, _ look: MapLook) {} }
public struct TupleMapContent<T>: MapContent, KnownMapContent { public typealias Body = Never; public var value: T; let all: [any MapContent]; func add(_ to: MapParts, _ look: MapLook) { for one in all { to.walk(one, look) } } }
public struct _EitherMapContent<A, B> { let own: Any }
extension _EitherMapContent: MapContent, KnownMapContent where A: MapContent, B: MapContent { public typealias Body = Never; func add(_ to: MapParts, _ look: MapLook) { to.walk(own as! any MapContent, look) } }
public struct AnyMapContent: MapContent, KnownMapContent { public typealias Body = Never; let own: any MapContent; public nonisolated init(_ c: some MapContent) { own = c }; func add(_ to: MapParts, _ look: MapLook) { to.walk(own, look) } }
extension Optional: MapContent, KnownMapContent where Wrapped: MapContent { func add(_ to: MapParts, _ look: MapLook) { if let self { to.walk(self, look) } } }
extension Group: MapContent, KnownMapContent where Content: MapContent { func add(_ to: MapParts, _ look: MapLook) { to.walk(content, look) } }
extension Group where Content: MapContent { public nonisolated init(@MapContentBuilder content: () -> Content) { self.init(own: content()) } }
extension ForEach: MapContent, KnownMapContent where Content: MapContent {
    /// A part is known by what its element is called, and has that for its tag.
    func add(_ to: MapParts, _ look: MapLook) { for one in data { var l = look; let id = AnyHashable(self.id(one)); l.path.append(id); if l.tag == nil { l.tag = id }; to.walk(content(one), l) } }
}
@MainActor @preconcurrency public protocol DynamicMapContent: MapContent { associatedtype Data: Collection; var data: Data { get } }
extension ForEach: DynamicMapContent where Content: MapContent {}
extension ForEach where Content: MapContent {
    public nonisolated init(_ data: Data, @MapContentBuilder content: @escaping (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID { self.init(data: data, id: { $0.id }, content: content) }
    public nonisolated init(_ data: Data, id: KeyPath<Data.Element, ID>, @MapContentBuilder content: @escaping (Data.Element) -> Content) { self.init(data: data, id: { $0[keyPath: id] }, content: content) }
}
extension ForEach where Data == Range<Int>, ID == Int, Content: MapContent { public nonisolated init(_ data: Range<Int>, @MapContentBuilder content: @escaping (Int) -> Content) { self.init(data: data, id: { $0 }, content: content) } }

/// What modifiers say of a part. Nothing: nobody said it.
struct MapLook {
    var tag: AnyHashable?, tint: (any ShapeStyle)?, fill: (any ShapeStyle)?, ink: (any ShapeStyle)?, line: StrokeStyle?, level = MKOverlayLevel.aboveRoads
    var titles = Visibility.automatic, subtitles = Visibility.automatic, path: [AnyHashable] = []
}
/// All parts of a map, in order.
@MainActor final class MapParts {
    struct Place {
        enum Kind { case marker(UIImage?, String?), view(AnyView, UnitPoint), user(AnyView?, UnitPoint) }
        let id: AnyHashable, kind: Kind, at: CLLocationCoordinate2D, title: String?, look: MapLook
    }
    struct Shape { let id: AnyHashable, base: MKOverlayPathRenderer, look: MapLook }
    let env: EnvironmentValues
    private(set) var places: [Place] = [], shapes: [Shape] = []
    private var count: [[AnyHashable]: Int] = [:]
    init(_ c: any MapContent, _ e: EnvironmentValues) { env = e; walk(c, MapLook()) }
    func walk(_ c: any MapContent, _ look: MapLook) {
        if let k = c as? any KnownMapContent { return k.add(self, look) }
        func open<C: MapContent>(_ c: C) { walk(c.body, look) }
        open(c)
    }
    /// Who it is from one time to the next: what it is called, and the how manyth of that name.
    private func id(_ l: MapLook) -> AnyHashable { let n = count[l.path, default: 0]; count[l.path] = n + 1; return l.path + [n] }
    func add(_ k: Place.Kind, _ at: CLLocationCoordinate2D, _ title: Text?, _ look: MapLook) { places.append(Place(id: id(look), kind: k, at: at, title: title?._said(env), look: look)) }
    func add(_ r: MKOverlayPathRenderer, _ look: MapLook) { shapes.append(Shape(id: id(look), base: r, look: look)) }
    /// The part of the map that has all of them.
    var rect: MKMapRect {
        var r = MKMapRect.null
        for p in places { if case .user = p.kind { continue }; let m = MKMapPoint(p.at); r = r.union(MKMapRect(x: m.x, y: m.y, width: 0, height: 0)) }
        for s in shapes { r = r.union(s.base.overlay.boundingMapRect) }
        return r
    }
}

public struct ModifiedMapContent<Content: MapContent>: MapContent, KnownMapContent {
    public typealias Body = Never
    let own: Content, change: (inout MapLook) -> Void
    /// What is said nearer to a part counts, so it is asked last.
    func add(_ to: MapParts, _ look: MapLook) { var l = look; change(&l); to.walk(own, l) }
}
extension MapContent {
    private nonisolated func with(_ f: @escaping (inout MapLook) -> Void) -> ModifiedMapContent<Self> { ModifiedMapContent(own: self, change: f) }
    public nonisolated func tag<V: Hashable>(_ v: V) -> some MapContent { with { $0.tag = AnyHashable(v) } }
    public nonisolated func tag<V: Hashable>(_ v: V, includeOptional: Bool) -> some MapContent { with { $0.tag = AnyHashable(v) } }
    public nonisolated func tint<S: ShapeStyle>(_ s: S?) -> some MapContent { with { $0.tint = s } }
    public nonisolated func tint(_ c: Color?) -> some MapContent { with { $0.tint = c } }
    public nonisolated func foregroundStyle<S: ShapeStyle>(_ s: S) -> some MapContent { with { $0.fill = s } }
    public nonisolated func stroke<S: ShapeStyle>(_ s: S, lineWidth: CGFloat = 1) -> some MapContent { with { $0.ink = s; $0.line = StrokeStyle(lineWidth: lineWidth) } }
    public nonisolated func stroke<S: ShapeStyle>(_ s: S, style: StrokeStyle) -> some MapContent { with { $0.ink = s; $0.line = style } }
    public nonisolated func stroke(lineWidth: CGFloat = 1) -> some MapContent { with { $0.line = StrokeStyle(lineWidth: lineWidth) } }
    public nonisolated func stroke(style: StrokeStyle) -> some MapContent { with { $0.line = style } }
    public nonisolated func strokeStyle(style: StrokeStyle) -> some MapContent { with { $0.line = style } }
    public nonisolated func mapOverlayLevel(level: MKOverlayLevel) -> some MapContent { with { $0.level = level } }
    public nonisolated func annotationTitles(_ v: Visibility) -> some MapContent { with { $0.titles = v } }
    public nonisolated func annotationSubtitles(_ v: Visibility) -> some MapContent { with { $0.subtitles = v } }
    /// What opens from a place that Apple's maps know.
    public nonisolated func mapItemDetailSelectionAccessory(_ s: MapItemDetailSelectionAccessoryStyle? = .automatic) -> some MapContent { if s != nil { _noted("no card opens from a chosen place of a map") }; return self }
}
public struct MapItemDetailSelectionAccessoryStyle: Sendable {
    public struct CalloutStyle: Sendable { public static let automatic = Self(), full = Self(), compact = Self() }
    public static let automatic = Self(), callout = Self(), sheet = Self(), caption = Self()
    public static func callout(_ s: CalloutStyle = .automatic) -> Self { callout }
}

// MARK: Places

public struct Marker<Label: View>: MapContent, KnownMapContent {
    public typealias Body = Never
    let label: Label, at: CLLocationCoordinate2D, letters: Text?
    public nonisolated init(coordinate: CLLocationCoordinate2D, @ViewBuilder label: () -> Label) { (at, self.label, letters) = (coordinate, label(), nil) }
    nonisolated init(own: Label, _ c: CLLocationCoordinate2D, _ l: Text? = nil) { (label, at, letters) = (own, c, l) }
    func add(_ to: MapParts, _ look: MapLook) { let l = _label(label); to.add(.marker(l.image?._picture(to.env), letters?._said(to.env)), at, l.title, look) }
}
extension Marker where Label == Text {
    public nonisolated init(_ k: LocalizedStringKey, coordinate c: CLLocationCoordinate2D) { self.init(own: Text(k), c) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, coordinate c: CLLocationCoordinate2D) { self.init(own: Text(s), c) }
    public nonisolated init(_ k: LocalizedStringKey, monogram: Text, coordinate c: CLLocationCoordinate2D) { self.init(own: Text(k), c, monogram) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, monogram: Text, coordinate c: CLLocationCoordinate2D) { self.init(own: Text(s), c, monogram) }
    public init(item: MKMapItem) { self.init(own: Text(verbatim: item.name ?? ""), item.placemark.coordinate) }
    public nonisolated init(_ r: LocalizedStringResource, coordinate c: CLLocationCoordinate2D) { self.init(own: Text(r), c) }
    public nonisolated init(_ r: LocalizedStringResource, monogram: Text, coordinate c: CLLocationCoordinate2D) { self.init(own: Text(r), c, monogram) }
}
extension Marker where Label == SwiftUI.Label<Text, Image> {
    public nonisolated init(_ k: LocalizedStringKey, systemImage: String, coordinate c: CLLocationCoordinate2D) { self.init(own: SwiftUI.Label(k, systemImage: systemImage), c) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, systemImage: String, coordinate c: CLLocationCoordinate2D) { self.init(own: SwiftUI.Label(s, systemImage: systemImage), c) }
    public nonisolated init(_ k: LocalizedStringKey, image: String, coordinate c: CLLocationCoordinate2D) { self.init(own: SwiftUI.Label(k, image: image), c) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, image: String, coordinate c: CLLocationCoordinate2D) { self.init(own: SwiftUI.Label(s, image: image), c) }
    public nonisolated init(_ r: LocalizedStringResource, systemImage: String, coordinate c: CLLocationCoordinate2D) { self.init(own: SwiftUI.Label(r, systemImage: systemImage), c) }
    public nonisolated init(_ r: LocalizedStringResource, image: String, coordinate c: CLLocationCoordinate2D) { self.init(own: SwiftUI.Label(r, image: image), c) }
}
public struct Annotation<Label: View, Content: View>: MapContent, KnownMapContent {
    public typealias Body = Never
    let label: Label, content: Content, at: CLLocationCoordinate2D, anchor: UnitPoint
    public nonisolated init(coordinate: CLLocationCoordinate2D, anchor: UnitPoint = .center, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (at, self.anchor, self.content, self.label) = (coordinate, anchor, content(), label()) }
    /// `accessoryAnchor` is where a card would open from, and no card opens here.
    public nonisolated init(coordinate c: CLLocationCoordinate2D, anchor: UnitPoint = .center, accessoryAnchor: UnitPoint, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { self.init(coordinate: c, anchor: anchor, content: content, label: label) }
    func add(_ to: MapParts, _ look: MapLook) { to.add(.view(AnyView(content), anchor), at, _label(label).title, look) }
}
extension Annotation where Label == Text {
    public nonisolated init(_ k: LocalizedStringKey, coordinate: CLLocationCoordinate2D, anchor: UnitPoint = .center, @ViewBuilder content: () -> Content) { self.init(coordinate: coordinate, anchor: anchor, content: content) { Text(k) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, coordinate: CLLocationCoordinate2D, anchor: UnitPoint = .center, @ViewBuilder content: () -> Content) { self.init(coordinate: coordinate, anchor: anchor, content: content) { Text(s) } }
    public nonisolated init(_ r: LocalizedStringResource, coordinate c: CLLocationCoordinate2D, anchor: UnitPoint = .center, @ViewBuilder content: () -> Content) { self.init(coordinate: c, anchor: anchor, content: content) { Text(r) } }
    public nonisolated init(_ k: LocalizedStringKey, coordinate c: CLLocationCoordinate2D, anchor: UnitPoint = .center, accessoryAnchor: UnitPoint, @ViewBuilder content: () -> Content) { self.init(k, coordinate: c, anchor: anchor, content: content) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, coordinate c: CLLocationCoordinate2D, anchor: UnitPoint = .center, accessoryAnchor: UnitPoint, @ViewBuilder content: () -> Content) { self.init(s, coordinate: c, anchor: anchor, content: content) }
    public nonisolated init(_ r: LocalizedStringResource, coordinate c: CLLocationCoordinate2D, anchor: UnitPoint = .center, accessoryAnchor: UnitPoint, @ViewBuilder content: () -> Content) { self.init(r, coordinate: c, anchor: anchor, content: content) }
    public init(item i: MKMapItem, anchor: UnitPoint = .center, accessoryAnchor: UnitPoint = .center, @ViewBuilder content: () -> Content) { self.init(coordinate: i.placemark.coordinate, anchor: anchor, content: content) { Text(verbatim: i.name ?? "") } }
}
public struct DefaultUserAnnotationContent: View { public typealias Body = Never; public var body: Never { unready("the dot of who holds the phone, by itself") } }
public struct UserLocation { public let location: CLLocation?, heading: CLHeading? }
public struct UserAnnotation<Content: View>: MapContent, KnownMapContent {
    public typealias Body = Never
    let content: ((UserLocation) -> Content)?, anchor: UnitPoint
    public nonisolated init(anchor: UnitPoint = .center, @ViewBuilder content: @escaping (UserLocation) -> Content) { (self.anchor, self.content) = (anchor, content) }
    public nonisolated init(anchor: UnitPoint = .center, @ViewBuilder content: @escaping () -> Content) { (self.anchor, self.content) = (anchor, { _ in content() }) }
    func add(_ to: MapParts, _ look: MapLook) { to.add(.user(content.map { AnyView($0(UserLocation(location: CLLocationManager().location, heading: nil))) }, anchor), kCLLocationCoordinate2DInvalid, nil, look) }
}
extension UserAnnotation where Content == DefaultUserAnnotationContent { public nonisolated init() { (content, anchor) = (nil, .center) } }
/// Nothing is drawn, but where the phone is counts as a part of the map.
extension UserAnnotation where Content == EmptyView { public nonisolated init(anchor: UnitPoint = .center) { self.init(anchor: anchor) { EmptyView() } } }

// MARK: Shapes

public struct MapCircle: MapContent, KnownMapContent {
    public typealias Body = Never
    let own: MKCircle
    public nonisolated init(_ c: MKCircle) { own = c }
    public nonisolated init(center: CLLocationCoordinate2D, radius: CLLocationDistance) { own = MKCircle(center: center, radius: radius) }
    public nonisolated init(mapRect: MKMapRect) { own = MKCircle(mapRect: mapRect) }
    func add(_ to: MapParts, _ look: MapLook) { to.add(MKCircleRenderer(overlay: own), look) }
}
public struct MapPolyline: MapContent, KnownMapContent {
    public typealias Body = Never
    public enum ContourStyle: Sendable { case straight, geodesic }
    let own: MKPolyline
    public nonisolated init(_ l: MKPolyline) { own = l }
    public nonisolated init(_ r: MKRoute) { own = r.polyline }
    public nonisolated init(points: [MKMapPoint], contourStyle: ContourStyle = .straight) { own = contourStyle == .geodesic ? MKGeodesicPolyline(points: points, count: points.count) : MKPolyline(points: points, count: points.count) }
    public nonisolated init(coordinates: [CLLocationCoordinate2D], contourStyle: ContourStyle = .straight) { own = contourStyle == .geodesic ? MKGeodesicPolyline(coordinates: coordinates, count: coordinates.count) : MKPolyline(coordinates: coordinates, count: coordinates.count) }
    func add(_ to: MapParts, _ look: MapLook) { var l = look; l.fill = nil; l.ink = look.ink ?? look.fill; if l.line == nil { l.line = StrokeStyle(lineWidth: 1) }; to.add(MKPolylineRenderer(overlay: own), l) }
}
public struct MapPolygon: MapContent, KnownMapContent {
    public typealias Body = Never
    let own: MKPolygon
    public nonisolated init(_ p: MKPolygon) { own = p }
    public nonisolated init(points: [MKMapPoint]) { own = MKPolygon(points: points, count: points.count) }
    public nonisolated init(coordinates: [CLLocationCoordinate2D]) { own = MKPolygon(coordinates: coordinates, count: coordinates.count) }
    func add(_ to: MapParts, _ look: MapLook) { to.add(MKPolygonRenderer(overlay: own), look) }
}
/// A shape in a style of SwiftUI's
final class Inked: MKOverlayRenderer {
    private var of: MapParts.Shape, env: EnvironmentValues
    init(_ s: MapParts.Shape, _ e: EnvironmentValues) { (of, env) = (s, e); super.init(overlay: s.base.overlay) }
    override func draw(_ r: MKMapRect, zoomScale z: MKZoomScale, in c: CGContext) {
        guard let p = of.base.path else { return }
        let l = of.look
        // What only says how its line is isn't filled.
        if let fill = l.fill ?? (l.line == nil ? ForegroundStyle() : nil) { _inks(p, fill, nil, env, in: c) }
        if var line = l.line {
            (line.lineWidth, line.dash, line.dashPhase) = (line.lineWidth / z, line.dash.map { $0 / z }, line.dashPhase / z)
            _inks(p, l.ink ?? ForegroundStyle(), line, env, in: c)
        }
    }
}

// MARK: Before iOS 17

@MainActor @preconcurrency public protocol MapAnnotationProtocol { var _own: any MapContent { get } }
public struct MapMarker: MapAnnotationProtocol { public let _own: any MapContent; public init(coordinate: CLLocationCoordinate2D, tint: Color? = nil) { _own = Marker(own: EmptyView(), coordinate).tint(tint) } }
public struct MapPin: MapAnnotationProtocol { public let _own: any MapContent; public init(coordinate: CLLocationCoordinate2D, tint: Color? = nil) { _own = Marker(own: EmptyView(), coordinate).tint(tint) } }
public struct MapAnnotation<Content: View>: MapAnnotationProtocol {
    public let _own: any MapContent
    public init(coordinate: CLLocationCoordinate2D, anchorPoint: CGPoint = CGPoint(x: 0.5, y: 0.5), @ViewBuilder content: () -> Content) { _own = Annotation(coordinate: coordinate, anchor: UnitPoint(x: anchorPoint.x, y: anchorPoint.y), content: content) { EmptyView() } }
}
