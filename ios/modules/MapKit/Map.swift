@_spi(Modules) import SwiftUI

// A map in SwiftUI. What it is given goes to an `MKMapView`, which has the camera, the fingers and the ground.

public struct MapCamera: Equatable, Sendable {
    public var centerCoordinate: CLLocationCoordinate2D, distance: Double, heading: Double, pitch: Double
    public init(centerCoordinate c: CLLocationCoordinate2D, distance d: Double, heading h: Double = 0, pitch p: Double = 0) { (centerCoordinate, distance, heading, pitch) = (c, d, h, p) }
    public init(_ c: MKMapCamera) { self.init(centerCoordinate: c.centerCoordinate, distance: c.centerCoordinateDistance, heading: c.heading, pitch: Double(c.pitch)) }
    var own: MKMapCamera { MKMapCamera(lookingAtCenter: centerCoordinate, fromDistance: distance, pitch: CGFloat(pitch), heading: heading) }
    public static func == (a: Self, b: Self) -> Bool { a.centerCoordinate.latitude == b.centerCoordinate.latitude && a.centerCoordinate.longitude == b.centerCoordinate.longitude && a.distance == b.distance && a.heading == b.heading && a.pitch == b.pitch }
}
public struct MapCameraPosition: Equatable, @unchecked Sendable {
    enum Own { case automatic, camera(MapCamera), region(MKCoordinateRegion), rect(MKMapRect), item(MKMapItem), user(heading: Bool) }
    let own: Own
    private var fallback: [MapCameraPosition] = []
    private init(_ o: Own, _ f: MapCameraPosition? = nil, byUser: Bool = false) { (own, positionedByUser) = (o, byUser); if let f { fallback = [f] } }
    public static let automatic = Self(.automatic)
    public static func camera(_ c: MapCamera) -> Self { Self(.camera(c)) }
    public static func region(_ r: MKCoordinateRegion) -> Self { Self(.region(r)) }
    public static func rect(_ r: MKMapRect) -> Self { Self(.rect(r)) }
    public static func item(_ i: MKMapItem, allowsAutomaticPitch: Bool = true) -> Self { Self(.item(i)) }
    public static func userLocation(followsHeading: Bool = false, fallback: MapCameraPosition) -> Self { Self(.user(heading: followsHeading), fallback) }
    /// Where somebody has moved it to by hand: nobody says where that is.
    static let moved = Self(.automatic, byUser: true)
    public private(set) var positionedByUser: Bool
    public var fallbackPosition: MapCameraPosition? { fallback.first }
    public var camera: MapCamera? { if case .camera(let c) = own { c } else { nil } }
    public var region: MKCoordinateRegion? { if case .region(let r) = own { r } else { nil } }
    public var rect: MKMapRect? { if case .rect(let r) = own { r } else { nil } }
    public var item: MKMapItem? { if case .item(let i) = own { i } else { nil } }
    public var followsUserLocation: Bool { if case .user = own { true } else { false } }
    public var followsUserHeading: Bool { if case .user(let h) = own { h } else { false } }
    public var allowsAutomaticPitch: Bool { false }
    public static func == (a: Self, b: Self) -> Bool {
        guard a.positionedByUser == b.positionedByUser, a.fallback == b.fallback else { return false }
        return switch (a.own, b.own) {
        case (.automatic, .automatic): true
        case (.camera(let x), .camera(let y)): x == y
        case (.region(let x), .region(let y)): x.center.latitude == y.center.latitude && x.center.longitude == y.center.longitude && x.span.latitudeDelta == y.span.latitudeDelta && x.span.longitudeDelta == y.span.longitudeDelta
        case (.rect(let x), .rect(let y)): x == y
        case (.item(let x), .item(let y)): x === y
        case (.user(let x), .user(let y)): x == y
        default: false
        }
    }
}
public struct MapCameraBounds: Equatable, Sendable {
    let rect: MKMapRect?, least: Double?, most: Double?
    public init(centerCoordinateBounds r: MKCoordinateRegion, minimumDistance: Double? = nil, maximumDistance: Double? = nil) { (rect, least, most) = (r.rect, minimumDistance, maximumDistance) }
    public init(centerCoordinateBounds r: MKMapRect, minimumDistance: Double? = nil, maximumDistance: Double? = nil) { (rect, least, most) = (r, minimumDistance, maximumDistance) }
    public init(minimumDistance: Double? = nil, maximumDistance: Double? = nil) { (rect, least, most) = (nil, minimumDistance, maximumDistance) }
}
public struct MapInteractionModes: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let pan = Self(rawValue: 1), zoom = Self(rawValue: 2), pitch = Self(rawValue: 4), rotate = Self(rawValue: 8), all: Self = [.pan, .zoom, .pitch, .rotate] }
public struct MapCameraUpdateContext: Sendable { public let camera: MapCamera, rect: MKMapRect, region: MKCoordinateRegion }
public struct MapCameraUpdateFrequency: Hashable, Sendable { let isOften: Bool; public static let continuous = Self(isOften: true), onEnd = Self(isOften: false) }

public struct PointOfInterestCategories: Equatable, Sendable {
    let only: [MKPointOfInterestCategory]?, without: [MKPointOfInterestCategory]
    public static let all = Self(only: nil, without: []), excludingAll = Self(only: [], without: [])
    public static func including(_ c: [MKPointOfInterestCategory]) -> Self { Self(only: c, without: []) }
    public static func including(_ c: MKPointOfInterestCategory...) -> Self { Self(only: c, without: []) }
    public static func excluding(_ c: [MKPointOfInterestCategory]) -> Self { Self(only: nil, without: c) }
    public static func excluding(_ c: MKPointOfInterestCategory...) -> Self { Self(only: nil, without: c) }
}
public struct MapStyle: Sendable {
    public struct Elevation: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), flat = Self(own: 1), realistic = Self(own: 2) }
    public struct StandardEmphasis: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), muted = Self(own: 1) }
    let type: MKMapType
    public static let standard = Self(type: .standard), imagery = Self(type: .satellite), hybrid = Self(type: .hybrid)
    public static func standard(elevation: Elevation = .automatic, emphasis: StandardEmphasis = .automatic, pointsOfInterest: PointOfInterestCategories = .all, showsTraffic: Bool = false) -> Self { Self(type: emphasis == .muted ? .mutedStandard : .standard) }
    public static func imagery(elevation: Elevation = .automatic) -> Self { imagery }
    public static func hybrid(elevation: Elevation = .automatic, pointsOfInterest: PointOfInterestCategories = .all, showsTraffic: Bool = false) -> Self { hybrid }
}

/// The map of a name or of a reader, for who stands outside of it. Where its view begins inside of what SwiftUI gave it is told with it.
@MainActor final class MapRef {
    weak var map: MKMapView?
    var onSet: [() -> Void] = [], inset = CGSize.zero
    nonisolated init() {}
    static var named: [Namespace.ID: MapRef] = [:]
    static func of(_ id: Namespace.ID) -> MapRef { if let r = named[id] { return r }; let r = MapRef(); named[id] = r; return r }
    func set(_ m: MKMapView) { guard map !== m else { return }; map = m; let all = onSet; onSet = []; all.forEach { $0() } }
}
private struct RefKey: EnvironmentKey { static let defaultValue: MapRef? = nil }
private struct StyleKey: EnvironmentKey { static let defaultValue = MapStyle.standard }
private struct ControlsKey: EnvironmentKey { static let defaultValue: (() -> AnyView)? = nil }
private struct ShownKey: EnvironmentKey { static let defaultValue = Visibility.automatic }
extension CLLocationCoordinate2D: @retroactive Animatable { public var animatableData: AnimatablePair<Double, Double> { get { AnimatablePair(latitude, longitude) } set { (latitude, longitude) = (newValue.first, newValue.second) } } }
/// A way that the camera goes once what triggers it has changed
struct MapRide { let trigger: AnyHashable, way: (MapCamera) -> KeyframeTimeline<MapCamera> }
private struct RideKey: EnvironmentKey { static let defaultValue: MapRide? = nil }
private struct HearKey: EnvironmentKey { static let defaultValue: [(often: Bool, tell: (MapCameraUpdateContext) -> Void)] = [] }
extension EnvironmentValues {
    fileprivate var mapRef: MapRef? { get { self[RefKey.self] } set { self[RefKey.self] = newValue } }
    fileprivate var mapLook: MapStyle { get { self[StyleKey.self] } set { self[StyleKey.self] = newValue } }
    fileprivate var mapTools: (() -> AnyView)? { get { self[ControlsKey.self] } set { self[ControlsKey.self] = newValue } }
    fileprivate var mapToolsShown: Visibility { get { self[ShownKey.self] } set { self[ShownKey.self] = newValue } }
    fileprivate var mapRide: MapRide? { get { self[RideKey.self] } set { self[RideKey.self] = newValue } }
    fileprivate var mapEars: [(often: Bool, tell: (MapCameraUpdateContext) -> Void)] { get { self[HearKey.self] } set { self[HearKey.self] = newValue } }
}
extension View {
    public nonisolated func mapStyle(_ s: MapStyle) -> some View { environment(\.mapLook, s) }
    public nonisolated func mapControls(@ViewBuilder _ c: @escaping () -> some View) -> some View { environment(\.mapTools, { AnyView(c()) }) }
    public nonisolated func mapControlVisibility(_ v: Visibility) -> some View { environment(\.mapToolsShown, v) }
    public nonisolated func mapScope(_ id: Namespace.ID) -> some View { self }
    public nonisolated func onMapCameraChange(frequency f: MapCameraUpdateFrequency = .onEnd, _ act: @escaping (MapCameraUpdateContext) -> Void) -> some View { transformEnvironment(\.mapEars) { $0.append((f.isOften, act)) } }
    public nonisolated func onMapCameraChange(frequency f: MapCameraUpdateFrequency = .onEnd, _ act: @escaping () -> Void) -> some View { onMapCameraChange(frequency: f) { (_: MapCameraUpdateContext) in act() } }
    public nonisolated func mapCameraKeyframeAnimator<T: Equatable>(trigger t: T, @KeyframesBuilder<MapCamera> keyframes k: @escaping (MapCamera) -> some Keyframes<MapCamera>) -> some View { environment(\.mapRide, MapRide(trigger: AnyHashable(Same(t)), way: { c in KeyframeTimeline(initialValue: c) { k(c) } })) }
    public nonisolated func lookAroundViewer(isPresented: Binding<Bool>, initialScene: MKLookAroundScene?, allowsNavigation: Bool = true, showsRoadLabels: Bool = true, pointsOfInterest: PointOfInterestCategories = .all, onDismiss: (() -> Void)? = nil) -> some View { onChange(of: isPresented.wrappedValue, initial: true) { _, now in if now { unready("pictures of a street: Look Around") } } }
    public nonisolated func lookAroundViewer(isPresented: Binding<Bool>, scene: Binding<MKLookAroundScene?>, allowsNavigation: Bool = true, showsRoadLabels: Bool = true, pointsOfInterest: PointOfInterestCategories = .all, onDismiss: (() -> Void)? = nil) -> some View { onChange(of: isPresented.wrappedValue, initial: true) { _, now in if now { unready("pictures of a street: Look Around") } } }
    public nonisolated func mapFeatureSelectionDisabled(_ f: @escaping (MapFeature) -> Bool = { _ in true }) -> some View { self }
    public nonisolated func mapFeatureSelectionAccessory(_ s: MapItemDetailSelectionAccessoryStyle? = .automatic) -> some View { self }
    public nonisolated func mapFeatureSelectionContent(@MapContentBuilder content: @escaping (MapFeature) -> some MapContent) -> some View { self }
    public nonisolated func mapItemDetailSheet(isPresented p: Binding<Bool>, item: MKMapItem?, displaysMap: Bool = true) -> some View { card(p.wrappedValue) }
    public nonisolated func mapItemDetailSheet(item: Binding<MKMapItem?>, displaysMap: Bool = true) -> some View { card(item.wrappedValue != nil) }
    public nonisolated func mapItemDetailPopover(isPresented p: Binding<Bool>, item: MKMapItem?, displaysMap: Bool = true, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds)) -> some View { card(p.wrappedValue) }
    public nonisolated func mapItemDetailPopover(isPresented p: Binding<Bool>, item: MKMapItem?, displaysMap: Bool = true, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds), arrowEdge: Edge) -> some View { card(p.wrappedValue) }
    public nonisolated func mapItemDetailPopover(item: Binding<MKMapItem?>, displaysMap: Bool = true, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds)) -> some View { card(item.wrappedValue != nil) }
    public nonisolated func mapItemDetailPopover(item: Binding<MKMapItem?>, displaysMap: Bool = true, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds), arrowEdge: Edge) -> some View { card(item.wrappedValue != nil) }
    fileprivate nonisolated func card(_ shown: Bool) -> some View { onChange(of: shown, initial: true) { _, now in if now { unready("the card about a place of Apple's maps") } } }
}
/// A place that Apple's maps have by themselves: on our ground there is none.
public struct MapFeature: Hashable, Sendable { public enum FeatureKind: Hashable, Sendable { case pointOfInterest, territory, physicalFeature }; public let kind: FeatureKind, title: String?, pointOfInterestCategory: MKPointOfInterestCategory?; public var backgroundColor: Color? { nil }; public var image: Image? { nil }; public var coordinate: CLLocationCoordinate2D { kCLLocationCoordinate2DInvalid } }
public struct MapSelection<Value: Hashable>: Hashable { public let value: Value?, feature: MapFeature?; public init(_ v: Value) { (value, feature) = (v, nil) }; public init(_ f: MapFeature) { (value, feature) = (nil, f) } }
extension MapSelection: Sendable where Value: Sendable {}
/// A choice of the app's own that can also be a place of the map's.
public protocol MapSelectable: Hashable { init(_ feature: MapFeature?); var feature: MapFeature? { get } }
/// A map of ours tells of such a choice as of any other.
public struct MapSelectableContentView<SelectionValue: MapSelectable, Content: MapContent>: View { let own: MapContentView<SelectionValue, Content>; public var body: some View { own } }
extension MapSelection: MapSelectable { public init(_ f: MapFeature?) { (value, feature) = (nil, f) } }

/// What is told of one map, whatever it was written with.
struct MapGiven {
    var position: Binding<MapCameraPosition>?, first = MapCameraPosition.automatic, bounds: MapCameraBounds?, modes = MapInteractionModes.all, scope: Namespace.ID?
    var chosen: (get: () -> AnyHashable?, set: (AnyHashable?) -> Void)?, content: any MapContent = EmptyMapContent()
    /// As before iOS 17: a region that the app and the map write by turns
    var region: Binding<MKCoordinateRegion>?, rect: Binding<MKMapRect>?, user = false, follows: Binding<MapUserTrackingMode>?
}
public struct Map<Content: View>: View { let own: Content; public var body: some View { own } }
public struct MapContentView<SelectedValue, Content>: View {
    let given: MapGiven
    @Environment(\.mapRef) private var ref
    @Environment(\.mapTools) private var tools
    @Environment(\.mapToolsShown) private var shown
    @State private var made = MapRef()
    private var mine: MapRef { ref ?? given.scope.map { MapRef.of($0) } ?? made }
    public var body: some View {
        GeometryReader { g in
            MapFace(given: given, ref: mine, room: g.safeAreaInsets, hides: shown == .hidden || tools != nil).ignoresSafeArea()
                .overlay { if let tools, shown != .hidden { ToolPlaces { tools() }.environment(\.mapRef, mine).environment(\.toolsShown, shown).accessibilityHidden(true) } }
        }
    }
}
private struct MapFace: UIViewRepresentable {
    let given: MapGiven, ref: MapRef, room: EdgeInsets, hides: Bool
    func makeCoordinator() -> MapKeeper { MapKeeper() }
    func makeUIView(context c: Context) -> MKMapView { let m = MKMapView(frame: .zero); m.isOfSwiftUI = true; m.showsCompass = !hides; c.coordinator.holds(m); return m }
    func updateUIView(_ m: MKMapView, context c: Context) {
        ref.inset = CGSize(width: room.leading, height: room.top)
        (m.insetsLayoutMarginsFromSafeArea, m.layoutMargins) = (false, UIEdgeInsets(top: room.top, left: room.leading, bottom: room.bottom, right: room.trailing))
        m.showsCompass = !hides
        c.coordinator.takes(given, m, c.environment, animated: c.transaction.animation != nil && !c.transaction.disablesAnimations)
        ref.set(m)
    }
}
/// What a tool is, for who places them: an app writes them in any order, and each has its place.
private struct ToolKind: LayoutValueKey { static let defaultValue: Int? = nil }
private struct ToolsShownKey: EnvironmentKey { static let defaultValue: Visibility? = nil }
extension EnvironmentValues { fileprivate var toolsShown: Visibility? { get { self[ToolsShownKey.self] } set { self[ToolsShownKey.self] = newValue } } }
/// A column at the trailing edge, and the ruler at the other one
private struct ToolPlaces: Layout {
    func sizeThatFits(proposal p: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { p.replacingUnspecifiedDimensions() }
    func placeSubviews(in r: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = r.minY + 16
        for v in subviews.sorted(by: { ($0[ToolKind.self] ?? 9) < ($1[ToolKind.self] ?? 9) }) {
            let s = v.sizeThatFits(.unspecified)
            if v[ToolKind.self] == 0 { v.place(at: CGPoint(x: r.minX + 16, y: r.minY + 16), proposal: .unspecified); continue }
            v.place(at: CGPoint(x: r.maxX - 16 - s.width, y: y), proposal: .unspecified)
            y += s.height + 10
        }
    }
}
/// Keeps an `MKMapView` as SwiftUI says that the map is, and says back what fingers did.
/// What is only `Equatable` as something that can be kept beside others
private struct Same<T: Equatable>: Hashable { let own: T; init(_ t: T) { own = t }; func hash(into h: inout Hasher) {} }
@MainActor final class MapKeeper: NSObject, MKMapViewDelegate {
    final class Spot: NSObject, MKAnnotation {
        let id: AnyHashable; var part: MapParts.Place
        init(_ p: MapParts.Place) { (id, part) = (p.id, p) }
        var coordinate: CLLocationCoordinate2D { part.at }
        var title: String? { part.look.titles == .hidden ? nil : part.title }
    }
    private weak var map: MKMapView?
    private var given: MapGiven?, env = EnvironmentValues(), spots: [AnyHashable: Spot] = [:], order: [AnyHashable] = [], shapes: [AnyHashable: any MKOverlay] = [:], inked: [ObjectIdentifier: MapParts.Shape] = [:]
    private var last: MapCameraPosition?, lastRegion: MKCoordinateRegion?, lastRect: MKMapRect?, telling = false, usersView: (AnyView, UnitPoint)?, usersTag: AnyHashable?
    func holds(_ m: MKMapView) {
        map = m
        m.delegate = self
        m.onMove = { [weak self] ended in self?.moved(ended) }
        m.onSelect = { [weak self] a in guard let self, !telling else { return }; if a == nil || a is Spot && (a as! Spot).part.look.tag != nil { given?.chosen?.set((a as? Spot)?.part.look.tag) } }
    }
    func takes(_ g: MapGiven, _ m: MKMapView, _ e: EnvironmentValues, animated: Bool) {
        telling = true
        defer { telling = false }
        (given, env) = (g, e)
        m.overrideUserInterfaceStyle = e.colorScheme == .dark ? .dark : .light
        m.mapType = e.mapLook.type
        (m.isScrollEnabled, m.isZoomEnabled, m.isRotateEnabled, m.isPitchEnabled) = (g.modes.contains(.pan), g.modes.contains(.zoom), g.modes.contains(.rotate), g.modes.contains(.pitch))
        let b = g.bounds
        if m.cameraBoundary?.mapRect != b?.rect { m.cameraBoundary = b?.rect.flatMap { MKMapView.CameraBoundary(mapRect: $0) } }
        if (m.cameraZoomRange?.minCenterCoordinateDistance ?? -1) != (b?.least ?? -1) || (m.cameraZoomRange?.maxCenterCoordinateDistance ?? -1) != (b?.most ?? -1) { m.cameraZoomRange = MKMapView.CameraZoomRange(minCenterCoordinateDistance: b?.least ?? -1, maxCenterCoordinateDistance: b?.most ?? -1) }
        let parts = MapParts(g.content, e)
        place(parts, m)
        draw(parts, m)
        look(g, parts, m, animated)
        if let r = e.mapRide { if let t = rode, t != r.trigger { rides(r.way(MapCamera(m.camera))) }; rode = r.trigger }
        if let c = g.chosen {
            let now = c.get(), was = (m.selectedAnnotations.first as? Spot)?.part.look.tag
            if now != was {
                if let now, let s = order.compactMap({ spots[$0] }).first(where: { $0.part.look.tag == now }) { m.selectAnnotation(s, animated: last != nil) } else if let a = m.selectedAnnotations.first { m.deselectAnnotation(a, animated: true) }
            }
        }
    }
    private var rode: AnyHashable?, link: CADisplayLink?, begun: CFTimeInterval = 0, way: KeyframeTimeline<MapCamera>?
    private func rides(_ w: KeyframeTimeline<MapCamera>) { link?.invalidate(); (way, begun) = (w, 0); link = CADisplayLink(target: self, selector: #selector(goesOn)); link?.add(to: .main, forMode: .common) }
    @objc private func goesOn(_ l: CADisplayLink) {
        guard let w = way, let m = map, !m.isHeld else { l.invalidate(); link = nil; way = nil; return }
        if begun == 0 { begun = l.timestamp }
        let t = l.timestamp - begun
        m.setCamera(w.value(time: min(t, w.duration)).own, animated: false)
        if t >= w.duration { l.invalidate(); link = nil; way = nil }
    }
    private func place(_ parts: MapParts, _ m: MKMapView) {
        var old = spots, new: [Spot] = []
        order = []; usersView = nil
        var user = given?.user == true
        for p in parts.places {
            if case .user(let v, let anchor) = p.kind { user = true; (usersView, usersTag) = (v.map { ($0, anchor) }, p.look.tag); continue }
            order.append(p.id)
            if let s = old.removeValue(forKey: p.id) {
                let isSame = switch (s.part.kind, p.kind) { case (.marker, .marker), (.view, .view): true; default: false }
                let went = s.part.at.latitude != p.at.latitude || s.part.at.longitude != p.at.longitude
                s.part = p
                if !isSame { m.removeAnnotation(s); new.append(s) } else if let v = m.view(for: s) { dress(v, s); if went { m.places(v) } }
            } else { let s = Spot(p); spots[p.id] = s; new.append(s) }
        }
        for (id, s) in old { spots[id] = nil; m.removeAnnotation(s) }
        if !new.isEmpty { m.addAnnotations(new) }
        m.crowds()
        if m.showsUserLocation != user, given?.follows == nil || user { m.showsUserLocation = user }
        if case .user? = (given?.position?.wrappedValue ?? given?.first)?.own { m.showsUserLocation = true }
    }
    private func draw(_ parts: MapParts, _ m: MKMapView) {
        // They are as light as what they are drawn from, so all of them are put down anew.
        m.removeOverlays(Array(shapes.values))
        (shapes, inked) = ([:], [:])
        for s in parts.shapes { let o = s.base.overlay; shapes[s.id] = o; inked[ObjectIdentifier(o)] = s; m.addOverlay(o, level: s.look.level) }
    }
    private func look(_ g: MapGiven, _ parts: MapParts, _ m: MKMapView, _ animated: Bool) {
        if let f = g.follows, (m.userTrackingMode != .none) != (f.wrappedValue == .follow) { m.setUserTrackingMode(f.wrappedValue == .follow ? .follow : .none, animated: animated) }
        if let r = g.region {
            let now = r.wrappedValue
            if let l = lastRegion, l.center.latitude == now.center.latitude, l.center.longitude == now.center.longitude, l.span.latitudeDelta == now.span.latitudeDelta, l.span.longitudeDelta == now.span.longitudeDelta { return }
            lastRegion = now
            return m.setRegion(now, animated: animated)
        }
        if let r = g.rect { let now = r.wrappedValue; if lastRect != now { lastRect = now; m.setVisibleMapRect(now, animated: animated) }; return }
        let now = g.position?.wrappedValue ?? last ?? g.first
        guard now != last, !now.positionedByUser else { last = now; return }
        last = now
        go(now, parts, m, animated)
    }
    private func go(_ p: MapCameraPosition, _ parts: MapParts, _ m: MKMapView, _ animated: Bool) {
        switch p.own {
        case .camera(let c): m.setCamera(c.own, animated: animated)
        case .region(let r): m.setRegion(r, animated: animated)
        case .rect(let r): m.setVisibleMapRect(r, animated: animated)
        case .item(let i): m.setRegion(MKCoordinateRegion(center: i.placemark.coordinate, latitudinalMeters: 1000, longitudinalMeters: 1000), animated: animated)
        case .user:
            if CLLocationManager().location == nil, let f = p.fallbackPosition { go(f, parts, m, animated) }
            m.setUserTrackingMode(.follow, animated: animated)
        case .automatic:
            let r = parts.rect
            guard !r.isNull else { return }
            if r.width == 0, r.height == 0 { m.setRegion(MKCoordinateRegion(center: r.origin.coordinate, latitudinalMeters: 1000, longitudinalMeters: 1000), animated: animated) } else { m.setVisibleMapRect(r, edgePadding: UIEdgeInsets(top: 60, left: 32, bottom: 40, right: 32), animated: animated) }
        }
    }
    private func moved(_ ended: Bool) {
        guard let m = map, m.bounds.width > 0 else { return }
        let r = m.region, rect = m.visibleMapRect, c = MapCameraUpdateContext(camera: MapCamera(m.camera), rect: rect, region: r)
        if !telling, m.isHeld { if let p = given?.position, !p.wrappedValue.positionedByUser { last = .moved; p.wrappedValue = .moved }; if let b = given?.region { lastRegion = r; b.wrappedValue = r }; if let b = given?.rect { lastRect = rect; b.wrappedValue = rect } }
        let ears = env.mapEars
        // A change is told after SwiftUI is done with what led to it.
        if !ears.isEmpty { DispatchQueue.main.async { for e in ears where e.often != ended { e.tell(c) } } }
    }
    func mapView(_ m: MKMapView, didChange mode: MKUserTrackingMode, animated: Bool) { if let f = given?.follows, !telling { f.wrappedValue = mode == .none ? .none : .follow } }
    func mapView(_ m: MKMapView, rendererFor o: any MKOverlay) -> MKOverlayRenderer { inked[ObjectIdentifier(o)].map { Inked($0, env) } ?? MKOverlayRenderer(overlay: o) }
    func mapView(_ m: MKMapView, viewFor a: any MKAnnotation) -> MKAnnotationView? {
        if a is MKUserLocation { guard let (v, anchor) = usersView else { return nil }; let h = HostedPlace(annotation: a, reuseIdentifier: nil); h.shows(v, anchor, nil, env); return h }
        guard let s = a as? Spot else { return nil }
        let v: MKAnnotationView = if case .view = s.part.kind { HostedPlace(annotation: s, reuseIdentifier: nil) } else { MKMarkerAnnotationView(annotation: s, reuseIdentifier: nil) }
        dress(v, s)
        return v
    }
    private func dress(_ v: MKAnnotationView, _ s: Spot) {
        v.isEnabled = given?.chosen != nil && s.part.look.tag != nil
        switch s.part.kind {
        case .marker(let image, let letters):
            guard let m = v as? MKMarkerAnnotationView else { return }
            (m.glyphImage, m.glyphText) = (image, letters)
            m.ink = s.part.look.tint
            m.env = env
            m.titleVisibility = s.part.look.titles == .hidden ? .hidden : .visible
            m.annotation = s
        case .view(let view, let anchor): (v as? HostedPlace)?.shows(view, anchor, s.title, env)
        case .user: break
        }
    }
}
/// A view of SwiftUI's that stands on a map, with its name below.
final class HostedPlace: MKAnnotationView {
    private var inner: UIView?, name = MapLabel()
    func shows(_ v: AnyView, _ anchor: UnitPoint, _ title: String?, _ e: EnvironmentValues) {
        let h = _hosts(v, e, in: inner)
        // Who wrote the view says what is heard of it.
        isAccessibilityElement = false
        accessibilityLabel = title
        if h !== inner { inner?.removeFromSuperview(); inner = h; insertSubview(h, at: 0) }
        let s = h.sizeThatFits(CGSize(width: CGFloat.infinity, height: CGFloat.infinity))
        bounds.size = s
        h.frame = bounds
        centerOffset = CGPoint(x: (0.5 - anchor.x) * s.width, y: (0.5 - anchor.y) * s.height)
        if name.superview == nil { name.isUserInteractionEnabled = false; addSubview(name) }
        name.set(title, .systemFont(ofSize: 10, weight: .semibold))
        name.center = CGPoint(x: s.width / 2, y: s.height + 4.67 + name.bounds.height / 2)
    }
}

// MARK: How a map is written

extension Map {
    public init<C: MapContent>(position: Binding<MapCameraPosition>, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, scope: Namespace.ID? = nil, @MapContentBuilder content: () -> C) where Content == MapContentView<Never, C> { own = MapContentView(given: MapGiven(position: position, bounds: bounds, modes: interactionModes, scope: scope, content: content())) }
    public init(position: Binding<MapCameraPosition>, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, scope: Namespace.ID? = nil) where Content == MapContentView<Never, EmptyMapContent> { own = MapContentView(given: MapGiven(position: position, bounds: bounds, modes: interactionModes, scope: scope)) }
    public init<C: MapContent>(initialPosition: MapCameraPosition = .automatic, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, scope: Namespace.ID? = nil, @MapContentBuilder content: () -> C) where Content == MapContentView<Never, C> { own = MapContentView(given: MapGiven(first: initialPosition, bounds: bounds, modes: interactionModes, scope: scope, content: content())) }
    public init(initialPosition: MapCameraPosition = .automatic, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, scope: Namespace.ID? = nil) where Content == MapContentView<Never, EmptyMapContent> { own = MapContentView(given: MapGiven(first: initialPosition, bounds: bounds, modes: interactionModes, scope: scope)) }
    public init<V: Hashable, C: MapContent>(position: Binding<MapCameraPosition>, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, selection: Binding<V?>, scope: Namespace.ID? = nil, @MapContentBuilder content: () -> C) where Content == MapContentView<V, C> { own = MapContentView(given: MapGiven(position: position, bounds: bounds, modes: interactionModes, scope: scope, chosen: choice(selection), content: content())) }
    public init<V: Hashable, C: MapContent>(initialPosition: MapCameraPosition = .automatic, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, selection: Binding<V?>, scope: Namespace.ID? = nil, @MapContentBuilder content: () -> C) where Content == MapContentView<V, C> { own = MapContentView(given: MapGiven(first: initialPosition, bounds: bounds, modes: interactionModes, scope: scope, chosen: choice(selection), content: content())) }
    public init<V: Hashable>(initialPosition: MapCameraPosition = .automatic, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, selection: Binding<V?>, scope: Namespace.ID? = nil) where Content == MapContentView<V, EmptyMapContent> { own = MapContentView(given: MapGiven(first: initialPosition, bounds: bounds, modes: interactionModes, scope: scope, chosen: choice(selection))) }
    public init(initialPosition: MapCameraPosition = .automatic, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, selection: Binding<MapFeature?>, scope: Namespace.ID? = nil) where Content == MapContentView<MapFeature, EmptyMapContent> { own = MapContentView(given: MapGiven(first: initialPosition, bounds: bounds, modes: interactionModes, scope: scope, chosen: choice(selection))) }
    public init<V: Hashable>(position: Binding<MapCameraPosition>, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, selection: Binding<V?>, scope: Namespace.ID? = nil) where Content == MapContentView<V, EmptyMapContent> { own = MapContentView(given: MapGiven(position: position, bounds: bounds, modes: interactionModes, scope: scope, chosen: choice(selection))) }
    public init(position: Binding<MapCameraPosition>, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, selection: Binding<MapFeature?>, scope: Namespace.ID? = nil) where Content == MapContentView<MapFeature, EmptyMapContent> { own = MapContentView(given: MapGiven(position: position, bounds: bounds, modes: interactionModes, scope: scope, chosen: choice(selection))) }
}
/// A tag says what it stands for by itself, or as a `MapSelection` of it.
private protocol AnySelection { static func of(_ v: AnyHashable) -> AnyHashable?; var bare: AnyHashable? { get } }
extension MapSelection: AnySelection { static func of(_ v: AnyHashable) -> AnyHashable? { (v.base as? Value).map { AnyHashable(MapSelection($0)) } }; var bare: AnyHashable? { value.map { AnyHashable($0) } } }
@MainActor private func choice<V: Hashable>(_ b: Binding<V?>) -> (get: () -> AnyHashable?, set: (AnyHashable?) -> Void) {
    ({ b.wrappedValue.flatMap { ($0 as? any AnySelection).map { $0.bare } ?? AnyHashable($0) } }, { new in
        let v = new.flatMap { $0.base as? V ?? (V.self as? any AnySelection.Type)?.of($0)?.base as? V }
        if b.wrappedValue != v { b.wrappedValue = v }
    })
}

public enum MapUserTrackingMode: Hashable, Sendable { case none, follow }
public struct _DefaultMapContent: View { let given: MapGiven; public var body: some View { MapContentView<Never, EmptyMapContent>(given: given) } }
public struct _DefaultAnnotatedMapContent<Items: RandomAccessCollection>: View where Items.Element: Identifiable { let given: MapGiven; public var body: some View { MapContentView<Never, EmptyMapContent>(given: given) } }
extension Map where Content == _DefaultMapContent {
    public init(coordinateRegion: Binding<MKCoordinateRegion>, interactionModes: MapInteractionModes = .all, showsUserLocation: Bool = false, userTrackingMode: Binding<MapUserTrackingMode>? = nil) { own = _DefaultMapContent(given: MapGiven(modes: interactionModes, region: coordinateRegion, user: showsUserLocation, follows: userTrackingMode)) }
    public init(mapRect: Binding<MKMapRect>, interactionModes: MapInteractionModes = .all, showsUserLocation: Bool = false, userTrackingMode: Binding<MapUserTrackingMode>? = nil) { own = _DefaultMapContent(given: MapGiven(modes: interactionModes, rect: mapRect, user: showsUserLocation, follows: userTrackingMode)) }
}
private struct Older<Items: RandomAccessCollection>: MapContent, KnownMapContent where Items.Element: Identifiable {
    typealias Body = Never
    let items: Items, each: (Items.Element) -> any MapAnnotationProtocol
    func add(_ to: MapParts, _ look: MapLook) { for i in items { var l = look; l.path.append(AnyHashable(i.id)); to.walk(each(i)._own, l) } }
}
extension Map {
    public init<Items: RandomAccessCollection, A: MapAnnotationProtocol>(coordinateRegion: Binding<MKCoordinateRegion>, interactionModes: MapInteractionModes = .all, showsUserLocation: Bool = false, userTrackingMode: Binding<MapUserTrackingMode>? = nil, annotationItems: Items, annotationContent: @escaping (Items.Element) -> A) where Content == _DefaultAnnotatedMapContent<Items>, Items.Element: Identifiable { own = _DefaultAnnotatedMapContent(given: MapGiven(modes: interactionModes, content: Older(items: annotationItems, each: annotationContent), region: coordinateRegion, user: showsUserLocation, follows: userTrackingMode)) }
    public init<Items: RandomAccessCollection, A: MapAnnotationProtocol>(mapRect: Binding<MKMapRect>, interactionModes: MapInteractionModes = .all, showsUserLocation: Bool = false, userTrackingMode: Binding<MapUserTrackingMode>? = nil, annotationItems: Items, annotationContent: @escaping (Items.Element) -> A) where Content == _DefaultAnnotatedMapContent<Items>, Items.Element: Identifiable { own = _DefaultAnnotatedMapContent(given: MapGiven(modes: interactionModes, content: Older(items: annotationItems, each: annotationContent), rect: mapRect, user: showsUserLocation, follows: userTrackingMode)) }
}

// MARK: Who reads and who steers it

@MainActor @preconcurrency public struct MapProxy {
    let ref: MapRef
    private func off(_ s: some CoordinateSpaceProtocol) -> (UIView?, CGSize) { "\(s)".lowercased().contains("global") ? (nil, .zero) : (ref.map, ref.inset) }
    public func convert(_ p: CGPoint, from s: some CoordinateSpaceProtocol) -> CLLocationCoordinate2D? { guard let m = ref.map, m.bounds.width > 0 else { return nil }; let (v, d) = off(s); return m.convert(CGPoint(x: p.x + d.width, y: p.y + d.height), toCoordinateFrom: v) }
    public func convert(_ c: CLLocationCoordinate2D, to s: some CoordinateSpaceProtocol) -> CGPoint? { guard let m = ref.map, m.bounds.width > 0 else { return nil }; let (v, d) = off(s), p = m.convert(c, toPointTo: v); return CGPoint(x: p.x - d.width, y: p.y - d.height) }
    public func camera(framing r: MKMapRect) -> MapCamera? { guard let m = ref.map else { return nil }; var s = m.sight; (s.heading, s.pitch) = (0, 0); s.show(r); s.settle(); return MapCamera(centerCoordinate: s.center.coordinate, distance: s.distance) }
    public func camera(framing r: MKCoordinateRegion) -> MapCamera? { camera(framing: r.rect) }
    public func camera(framing i: MKMapItem, allowPitch: Bool = true) -> MapCamera? { MapCamera(centerCoordinate: i.placemark.coordinate, distance: 1000) }
}
public struct MapReader<Content: View>: View {
    private let content: (MapProxy) -> Content
    @State private var ref = MapRef()
    public nonisolated init(@ViewBuilder content: @escaping (MapProxy) -> Content) { self.content = content }
    public var body: some View { content(MapProxy(ref: ref)).environment(\.mapRef, ref) }
}
/// A control of UIKit's for the map that it is inside of or that has its name.
private struct MapTool<V: UIView>: UIViewRepresentable {
    let scope: Namespace.ID?, make: () -> V, set: (V, MKMapView) -> Void
    var tell: (V) -> Void = { _ in }
    func makeUIView(context c: Context) -> V {
        let v = make()
        if let ref = scope.map({ MapRef.of($0) }) ?? c.environment.mapRef { if let m = ref.map { set(v, m) } else { ref.onSet.append { [weak v] in if let v, let m = ref.map { set(v, m) } } } }
        return v
    }
    func updateUIView(_ v: V, context c: Context) { tell(v) }
}
public struct MapCompass: View {
    let scope: Namespace.ID?
    @Environment(\.toolsShown) private var shown
    public nonisolated init(scope: Namespace.ID? = nil) { self.scope = scope }
    public var body: some View { MapTool(scope: scope, make: { MKCompassButton(mapView: nil) }, set: { $0.mapView = $1 }, tell: { ($0.compassVisibility, $0.isOnMap) = (shown == .visible ? .visible : .adaptive, shown != nil) }).frame(width: 44, height: 44).layoutValue(key: ToolKind.self, value: 3) }
}
public struct MapScaleView: View {
    let scope: Namespace.ID?, edge: HorizontalEdge
    @Environment(\.toolsShown) private var shown
    public nonisolated init(anchorEdge: HorizontalEdge = .leading, scope: Namespace.ID? = nil) { (self.scope, edge) = (scope, anchorEdge) }
    @_disfavoredOverload public nonisolated init(alignment a: HorizontalAlignment = .leading, scope: Namespace.ID? = nil) { self.init(anchorEdge: a == .trailing ? .trailing : .leading, scope: scope) }
    public var body: some View { MapTool(scope: scope, make: { MKScaleView(mapView: nil) }, set: { v, m in v.mapView = m; m.ears.append(.init(value: v)); v.mapMoved() }, tell: { ($0.scaleVisibility, $0.legendAlignment) = (shown == .visible ? .visible : .adaptive, edge == .leading ? .leading : .trailing) }).frame(width: 140, height: 20).layoutValue(key: ToolKind.self, value: 0) }
}
public struct MapUserLocationButton: View {
    let scope: Namespace.ID?
    @Environment(\.toolsShown) private var shown
    public nonisolated init(scope: Namespace.ID? = nil) { self.scope = scope }
    public var body: some View { MapTool(scope: scope, make: { MKUserTrackingButton(mapView: nil) }, set: { v, m in v.mapView = m; m.ears.append(.init(value: v)); v.mapMoved() }, tell: { $0.isOnMap = shown != nil }).frame(width: 44, height: 44).layoutValue(key: ToolKind.self, value: 1) }
}
public struct MapPitchToggle: View {
    let scope: Namespace.ID?
    @Environment(\.toolsShown) private var shown
    public nonisolated init(scope: Namespace.ID? = nil) { self.scope = scope }
    public var body: some View { MapTool(scope: scope, make: { PitchButton() }, set: { $0.mapView = $1 }, tell: { $0.isOnMap = shown != nil }).frame(width: 44, height: 44).layoutValue(key: ToolKind.self, value: 2) }
}
public struct MapLocationCompass: View { public nonisolated init() {}; public var body: some View { EmptyView() } }
public struct LookAroundPreview: View {
    public init(initialScene: MKLookAroundScene?, allowsNavigation: Bool = true, showsRoadLabels: Bool = true, pointsOfInterest: PointOfInterestCategories = .all, badgePosition: MKLookAroundBadgePosition = .topLeading) {}
    public init(scene: Binding<MKLookAroundScene?>, allowsNavigation: Bool = true, showsRoadLabels: Bool = true, pointsOfInterest: PointOfInterestCategories = .all, badgePosition: MKLookAroundBadgePosition = .topLeading) {}
    public var body: some View { Color(uiColor: .secondarySystemBackground) }
}
@_foreign public enum MKLookAroundBadgePosition: Int, Sendable { case topLeading, topTrailing, bottomTrailing }
