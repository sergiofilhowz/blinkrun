@_spi(Modules) import Foundation
@_spi(Modules) import UIKit

@objc @MainActor @preconcurrency public protocol MKMapViewDelegate: NSObjectProtocol {
    @objc optional func mapView(_ mapView: MKMapView, regionWillChangeAnimated animated: Bool)
    @objc optional func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool)
    @objc optional func mapViewDidChangeVisibleRegion(_ mapView: MKMapView)
    @objc optional func mapViewWillStartLoadingMap(_ mapView: MKMapView)
    @objc optional func mapViewDidFinishLoadingMap(_ mapView: MKMapView)
    @objc optional func mapViewDidFailLoadingMap(_ mapView: MKMapView, withError error: any Error)
    @objc optional func mapViewWillStartRenderingMap(_ mapView: MKMapView)
    @objc optional func mapViewDidFinishRenderingMap(_ mapView: MKMapView, fullyRendered: Bool)
    @objc optional func mapView(_ mapView: MKMapView, viewFor annotation: any MKAnnotation) -> MKAnnotationView?
    @objc optional func mapView(_ mapView: MKMapView, didAdd views: [MKAnnotationView])
    @objc optional func mapView(_ mapView: MKMapView, annotationView view: MKAnnotationView, calloutAccessoryControlTapped control: UIControl)
    @objc optional func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView)
    @objc optional func mapView(_ mapView: MKMapView, didDeselect view: MKAnnotationView)
    @objc optional func mapView(_ mapView: MKMapView, didSelect annotation: any MKAnnotation)
    /// The card for a place of Apple's maps or for a `MKMapItemAnnotation`.
    @objc optional func mapView(_ mapView: MKMapView, selectionAccessoryFor annotation: any MKAnnotation) -> MKSelectionAccessory?
    @objc optional func mapView(_ mapView: MKMapView, didDeselect annotation: any MKAnnotation)
    @objc optional func mapViewWillStartLocatingUser(_ mapView: MKMapView)
    @objc optional func mapViewDidStopLocatingUser(_ mapView: MKMapView)
    @objc optional func mapView(_ mapView: MKMapView, didUpdate userLocation: MKUserLocation)
    @objc optional func mapView(_ mapView: MKMapView, didFailToLocateUserWithError error: any Error)
    @objc optional func mapView(_ mapView: MKMapView, annotationView view: MKAnnotationView, didChange newState: MKAnnotationView.DragState, fromOldState oldState: MKAnnotationView.DragState)
    @objc optional func mapView(_ mapView: MKMapView, didChange mode: MKUserTrackingMode, animated: Bool)
    @objc optional func mapView(_ mapView: MKMapView, rendererFor overlay: any MKOverlay) -> MKOverlayRenderer
    @objc optional func mapView(_ mapView: MKMapView, didAdd renderers: [MKOverlayRenderer])
    @objc optional func mapView(_ mapView: MKMapView, clusterAnnotationForMemberAnnotations memberAnnotations: [any MKAnnotation]) -> MKClusterAnnotation
}

/// The ground: there is no map data here, so it is land and nothing else, with the app's shapes on it.
final class Ground: UIView {
    weak var map: MKMapView?
    static func land(_ t: MKMapType) -> UIColor {
        switch t {
        case .satellite, .hybrid, .satelliteFlyover, .hybridFlyover: UIColor(red: 0.18, green: 0.24, blue: 0.2, alpha: 1)
        default: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.17, green: 0.18, blue: 0.2, alpha: 1) : UIColor(red: 0.976, green: 0.965, blue: 0.937, alpha: 1) }
        }
    }
    override func draw(_ r: CGRect) {
        guard let map, let c = UIGraphicsGetCurrentContext() else { return }
        let sight = map.sight, seen = map.visibleMapRect
        for o in map.laid.joined() {
            guard let d = map.renderers[ObjectIdentifier(o)], d.alpha > 0 else { continue }
            let box = o.boundingMapRect, zoom = CGFloat(sight.scale)
            // A line is as wide as it is beyond the box of its points.
            let edge = 40 / sight.scale
            guard !box.isNull, seen.insetBy(dx: -edge, dy: -edge).intersects(MKMapRect(x: box.minX, y: box.minY, width: max(1, box.width), height: max(1, box.height))) || box.width >= MKMapSize.world.width || seen.spans180thMeridian, d.canDraw(seen, zoomScale: zoom) else { continue }
            c.saveGState()
            c.concatenate(sight.laid(bounds.size, from: box.origin))
            if d.alpha < 1 || d.blendMode != .normal { c.setAlpha(d.alpha); c.setBlendMode(d.blendMode); c.beginTransparencyLayer(auxiliaryInfo: nil) }
            d.draw(seen, zoomScale: zoom, in: c)
            if d.alpha < 1 || d.blendMode != .normal { c.endTransparencyLayer() }
            c.restoreGState()
        }
    }
}

@MainActor @preconcurrency open class MKMapView: UIView, UIGestureRecognizerDelegate {
    public override init(frame: CGRect) { super.init(frame: frame); begins(); if !frame.isEmpty { sized(frame.size) } }
    public required init?(coder: NSCoder) { super.init(coder: coder); begins() }
    open weak var delegate: (any MKMapViewDelegate)?
    let ground = Ground(), stand = UIView(), legal = LegalLabel()
    private(set) var compass: MKCompassButton?, ruler: MKScaleView?
    private var follower: MKUserTrackingButton?, leaner: PitchButton?

    private func begins() {
        _noted("MapKit has no map data here: the ground is plain, and only what the app puts on it is drawn")
        clipsToBounds = true
        layoutMargins = .zero
        ground.map = self
        ground.backgroundColor = Ground.land(.standard)
        (ground.isUserInteractionEnabled, stand.clipsToBounds) = (false, false)
        for v in [ground, stand, legal] as [UIView] { addSubview(v) }
        let pan = UIPanGestureRecognizer(target: self, action: #selector(panned(_:))), pinch = UIPinchGestureRecognizer(target: self, action: #selector(pinched(_:))), turn = UIRotationGestureRecognizer(target: self, action: #selector(turned(_:)))
        let tap = UITapGestureRecognizer(target: self, action: #selector(tapped(_:))), twice = UITapGestureRecognizer(target: self, action: #selector(twiceTapped(_:))), out = UITapGestureRecognizer(target: self, action: #selector(tappedByTwo(_:))), hold = UILongPressGestureRecognizer(target: self, action: #selector(held(_:)))
        (twice.numberOfTapsRequired, out.numberOfTouchesRequired) = (2, 2)
        for g in [pan, pinch, turn, tap, twice, out, hold] as [UIGestureRecognizer] { g.delegate = self; addGestureRecognizer(g) }
    }

    // MARK: What is seen

    var sight = Sight() { didSet { if sight != oldValue { moved(oldValue) } } }
    /// What the app asked for before there was any room for it.
    private var wanted: ((inout Sight) -> Void)?
    private var isPlaced: Bool { sight.size.width > 0 && sight.size.height > 0 }
    /// Turned by a hand, by the app, or on its way: who listens hears of the first and of the last.
    private var flight: Flight?
    private func moved(_ was: Sight) {
        ground.layer.transform = sight.lean
        if sight.pitch != was.pitch || sight.size != was.size { laysGround() }
        if laid.contains(where: { !$0.isEmpty }) { ground.setNeedsDisplay() }
        for v in views.values { places(v) }
        ears.forEach { $0.value?.mapMoved() }
        callout?.stands(in: bounds)
        setNeedsLayout()
        delegate?.mapViewDidChangeVisibleRegion?(self)
        onMove?(false)
    }
    /// Who else wants to know that it moved: SwiftUI's map, compasses and rulers.
    var onMove: ((_ ended: Bool) -> Void)?
    struct Ear { weak var value: (any MapFollower)? }
    var ears: [Ear] = []
    private func laysGround() {
        // What leans back shows more of the ground than the view has room for.
        let k: CGFloat = sight.pitch > 0 ? 4 : 1, size = CGSize(width: bounds.width * k, height: bounds.height * k)
        ground.bounds = CGRect(origin: .zero, size: size)
        ground.center = CGPoint(x: bounds.midX, y: bounds.midY)
    }
    /// Another sight, at once or over some time; what is asked for before the view has a size waits for it.
    func go(_ animated: Bool, _ change: @escaping (inout Sight) -> Void) {
        guard isPlaced else {
            let before = wanted
            wanted = { before?(&$0); change(&$0) }
            return
        }
        var to = flight?.to ?? sight
        change(&to)
        to.settle(cameraZoomRange, cameraBoundary?.mapRect)
        flight?.ends(false)
        delegate?.mapView?(self, regionWillChangeAnimated: animated)
        guard animated, window != nil, UIView.areAnimationsEnabled else {
            sight = to
            if !annotations.isEmpty { counts() }
            delegate?.mapView?(self, regionDidChangeAnimated: animated)
            settles()
            return
        }
        flight = Flight(self, from: sight, to: to) { [weak self] in guard let self else { return }; flight = nil; delegate?.mapView?(self, regionDidChangeAnimated: true); settles() }
    }
    private func settles() { crowds(); onMove?(true); isZoomedByHand = false; renders(loads: true) }

    override open func layoutSubviews() {
        super.layoutSubviews()
        if bounds.size != sight.size { sized(bounds.size) }
        stand.frame = bounds
        let m = layoutMargins
        edged(m)
        legal.frame = CGRect(x: m.left + LegalLabel.place.minX, y: bounds.height - m.bottom - LegalLabel.place.minY, width: LegalLabel.place.width, height: LegalLabel.place.height)
        if showsCompass, sight.heading != 0, compass == nil { let c = MKCompassButton(mapView: self); compass = c; addSubview(c) } else if !showsCompass { compass?.removeFromSuperview(); compass = nil }
        if showsUserTrackingButton != (follower != nil) { if let f = follower { f.removeFromSuperview(); follower = nil } else { let f = MKUserTrackingButton(mapView: self); f.isOnMap = true; follower = f; addSubview(f) } }
        if (pitchButtonVisibility == .visible) != (leaner != nil) { if let l = leaner { l.removeFromSuperview(); leaner = nil } else { let l = PitchButton(frame: CGRect(x: 0, y: 0, width: 44, height: 44)); l.mapView = self; l.isOnMap = true; leaner = l; addSubview(l) } }
        // In the order that SwiftUI's stand in
        var y = max(m.top, 8)
        for b in [follower, leaner, compass] as [UIView?] { if let b { b.frame.origin = CGPoint(x: bounds.width - max(m.right, 8) - b.bounds.width, y: y); y += b.bounds.height + 10 } }
        if showsScale { if ruler == nil { let r = MKScaleView(mapView: self); ruler = r; addSubview(r) }; ruler!.frame.origin = CGPoint(x: max(m.left, 8), y: max(m.top, 8)) } else { ruler?.removeFromSuperview(); ruler = nil }
    }
    private func sized(_ size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        let first = !isPlaced, before = sight.rect
        var now = sight
        now.size = size
        // What nobody asked for lies in the middle of the whole view.
        if first { now.edges = .zero; now.show(Self.first); now.edges = layoutMargins; now.center = MKMapPoint(x: now.center.x + Double(now.open.midX - size.width / 2) / now.scale, y: now.center.y + Double(now.open.midY - size.height / 2) / now.scale) } else if let shown { now.show(shown) } else { now.show(before); now.center = sight.center }
        if first, let wanted { wanted(&now); self.wanted = nil }
        now.settle(cameraZoomRange, cameraBoundary?.mapRect)
        if first { delegate?.mapView?(self, regionWillChangeAnimated: false) }
        sight = now
        if first { delegate?.mapView?(self, regionDidChangeAnimated: false); loads(); settles() }
        crowds()
    }
    /// More or less of it is under something else: a bar, the clock.
    private func edged(_ m: UIEdgeInsets) {
        guard isPlaced, sight.edges != m else { return }
        var now = sight
        now.edges = m
        if let shown { now.show(shown); now.settle(cameraZoomRange, cameraBoundary?.mapRect) }
        sight = now
        crowds()
    }
    override open func layoutMarginsDidChange() { super.layoutMarginsDidChange(); edged(layoutMargins); setNeedsLayout() }
    override open func didMoveToWindow() { super.didMoveToWindow(); loads() }
    /// What a map shows that nobody told where to look: the country of the phone. Brazil is measured, the United States are as people tell of them; of others the whole world is shown.
    static var first: MKMapRect {
        let all = ["BR": (-14.36688, -54.492188, 39.2, 40.605469), "US": (37.13284, -95.78558, 24.9, 61.276015)]
        return all[Locale.current.region?.identifier ?? ""].map { MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: $0.0, longitude: $0.1), span: MKCoordinateSpan(latitudeDelta: $0.2, longitudeDelta: $0.3)).rect } ?? .world
    }
    /// The rectangle that was asked for, which it goes on to show as its size changes.
    private var shown: MKMapRect?
    private var isLoaded = false, toRender: Bool?
    private func loads() {
        guard !isLoaded, isPlaced, window != nil else { return }
        isLoaded = true
        delegate?.mapViewWillStartLoadingMap?(self)
        delegate?.mapViewWillStartRenderingMap?(self)
        DispatchQueue.main.async { [weak self] in guard let self else { return }; delegate?.mapViewDidFinishLoadingMap?(self); delegate?.mapViewDidFinishRenderingMap?(self, fullyRendered: true) }
    }
    /// There is nothing to load and nothing takes time, but who waits to hear that it is done hears it: once for all that changes in one turn.
    private func renders(loads: Bool) {
        guard isLoaded, delegate != nil else { return }
        defer { toRender = toRender == true || loads }
        guard toRender == nil else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self, let loads = toRender else { return }
            toRender = nil
            delegate?.mapViewWillStartRenderingMap?(self)
            if loads { delegate?.mapViewWillStartLoadingMap?(self); delegate?.mapViewDidFinishLoadingMap?(self) }
            delegate?.mapViewDidFinishRenderingMap?(self, fullyRendered: true)
        }
    }

    open var region: MKCoordinateRegion { get { var r = MKCoordinateRegion(visibleMapRect); if isPlaced, sight.pitch > 0 { r.center = centerCoordinate }; return r } set { setRegion(newValue, animated: false) } }
    open func setRegion(_ r: MKCoordinateRegion, animated: Bool) {
        precondition(CLLocationCoordinate2DIsValid(r.center) && r.span.latitudeDelta >= 0 && r.span.longitudeDelta >= 0, "Invalid Region <center:\(r.center.latitude), \(r.center.longitude) span:\(r.span.latitudeDelta), \(r.span.longitudeDelta)>")
        frees(); shown = r.rect
        go(animated) { $0.heading = 0; $0.pitch = 0; $0.show(r.rect); $0.center = MKMapPoint(r.center) }
    }
    open var centerCoordinate: CLLocationCoordinate2D { get { sight.center.coordinate } set { setCenter(newValue, animated: false) } }
    open func setCenter(_ c: CLLocationCoordinate2D, animated: Bool) { frees(); shown = nil; go(animated) { s in let far = s.distance; s.center = MKMapPoint(c); s.distance = far } }
    open func regionThatFits(_ r: MKCoordinateRegion) -> MKCoordinateRegion { guard isPlaced else { return r }; var s = sight; (s.heading, s.pitch) = (0, 0); s.show(r.rect); s.center = MKMapPoint(r.center); s.settle(cameraZoomRange, cameraBoundary?.mapRect); return MKCoordinateRegion(s.rect) }
    open var visibleMapRect: MKMapRect { get { isPlaced ? sight.rect : shown ?? Self.first } set { setVisibleMapRect(newValue, animated: false) } }
    open func setVisibleMapRect(_ r: MKMapRect, animated: Bool) { setVisibleMapRect(r, edgePadding: .zero, animated: animated) }
    open func setVisibleMapRect(_ r: MKMapRect, edgePadding e: UIEdgeInsets, animated: Bool) { frees(); shown = e == .zero ? r : nil; go(animated) { $0.heading = 0; $0.pitch = 0; $0.show(r, edges: e) } }
    open func mapRectThatFits(_ r: MKMapRect) -> MKMapRect { mapRectThatFits(r, edgePadding: .zero) }
    open func mapRectThatFits(_ r: MKMapRect, edgePadding e: UIEdgeInsets) -> MKMapRect { guard isPlaced else { return r }; var s = sight; (s.heading, s.pitch) = (0, 0); s.show(r, edges: e); s.settle(cameraZoomRange, cameraBoundary?.mapRect); return s.rect }
    open var camera: MKMapCamera { get { MKMapCamera(lookingAtCenter: sight.center.coordinate, fromDistance: sight.distance, pitch: CGFloat(sight.pitch), heading: sight.heading) } set { setCamera(newValue, animated: false) } }
    open func setCamera(_ c: MKMapCamera, animated: Bool) { frees(); shown = nil; go(animated) { $0.center = MKMapPoint(c.centerCoordinate); $0.heading = c.heading; $0.pitch = Double(c.pitch); $0.distance = c.centerCoordinateDistance } }
    open var cameraZoomRange: CameraZoomRange! { didSet { go(false) { _ in } } }
    open func setCameraZoomRange(_ r: CameraZoomRange?, animated: Bool) { cameraZoomRange = r }
    open var cameraBoundary: CameraBoundary? { didSet { go(false) { _ in } } }
    open func setCameraBoundary(_ b: CameraBoundary?, animated: Bool) { cameraBoundary = b }

    open func convert(_ c: CLLocationCoordinate2D, toPointTo v: UIView?) -> CGPoint { if !isPlaced { layoutIfNeeded() }; return convert(sight.point(MKMapPoint(c)), to: v) }
    open func convert(_ p: CGPoint, toCoordinateFrom v: UIView?) -> CLLocationCoordinate2D { if !isPlaced { layoutIfNeeded() }; return sight.mapPoint(convert(p, from: v)).coordinate }
    open func convert(_ r: MKCoordinateRegion, toRectTo v: UIView?) -> CGRect {
        let m = r.rect, all = [m.origin, MKMapPoint(x: m.maxX, y: m.minY), MKMapPoint(x: m.minX, y: m.maxY), MKMapPoint(x: m.maxX, y: m.maxY)].map { sight.point($0) }, x = all.map(\.x), y = all.map(\.y)
        return convert(CGRect(x: x.min()!, y: y.min()!, width: x.max()! - x.min()!, height: y.max()! - y.min()!), to: v)
    }
    open func convert(_ r: CGRect, toRegionFrom v: UIView?) -> MKCoordinateRegion {
        let b = convert(r, from: v), all = [b.origin, CGPoint(x: b.maxX, y: b.minY), CGPoint(x: b.minX, y: b.maxY), CGPoint(x: b.maxX, y: b.maxY)].map { sight.mapPoint($0) }, x = all.map(\.x), y = all.map(\.y)
        return MKCoordinateRegion(MKMapRect(x: x.min()!, y: y.min()!, width: x.max()! - x.min()!, height: y.max()! - y.min()!))
    }

    // MARK: How it looks

    open var mapType = MKMapType.standard { didSet { ground.backgroundColor = Ground.land(mapType) } }
    open var preferredConfiguration: MKMapConfiguration = MKStandardMapConfiguration() { didSet { mapType = preferredConfiguration is MKImageryMapConfiguration ? .satellite : preferredConfiguration is MKHybridMapConfiguration ? .hybrid : (preferredConfiguration as? MKStandardMapConfiguration)?.emphasisStyle == .muted ? .mutedStandard : .standard } }
    open var isZoomEnabled = true, isScrollEnabled = true, isRotateEnabled = true, isPitchEnabled = true
    open var showsCompass = true { didSet { setNeedsLayout() } }
    open var showsScale = false { didSet { setNeedsLayout() } }
    open var pitchButtonVisibility = MKFeatureVisibility.adaptive { didSet { setNeedsLayout() } }
    open var showsUserTrackingButton = false { didSet { setNeedsLayout() } }
    open var pointOfInterestFilter: MKPointOfInterestFilter?, showsPointsOfInterest = true, showsBuildings = true, showsTraffic = false, selectableMapFeatures = MKMapFeatureOptions(rawValue: 0)

    // MARK: Places

    open private(set) var annotations: [any MKAnnotation] = []
    private(set) var views: [ObjectIdentifier: MKAnnotationView] = [:]
    private var clusters: [MKClusterAnnotation] = [], watched: [ObjectIdentifier: NSKeyValueObservation] = [:]
    open func addAnnotation(_ a: any MKAnnotation) { addAnnotations([a]) }
    open func addAnnotations(_ all: [any MKAnnotation]) {
        for a in all where !annotations.contains(where: { $0 === a }) {
            annotations.append(a)
            if let p = a as? MKPointAnnotation { watched[ObjectIdentifier(p)] = p.observe(\.coordinate) { [weak self] p, _ in MainActor.assumeIsolated { if let self, let v = self.views[ObjectIdentifier(p)] { self.places(v); self.crowds() } } } }
        }
        crowds()
    }
    open func removeAnnotation(_ a: any MKAnnotation) { removeAnnotations([a]) }
    open func removeAnnotations(_ all: [any MKAnnotation]) {
        for a in all {
            if selectedAnnotations.contains(where: { $0 === a }) { deselectAnnotation(a, animated: false) }
            annotations.removeAll { $0 === a }
            watched[ObjectIdentifier(a)] = nil
            drops(a)
        }
        crowds()
    }
    open func annotations(in r: MKMapRect) -> Set<AnyHashable> { Set(annotations.filter { r.contains(MKMapPoint($0.coordinate)) }.compactMap { $0 as? NSObject }) }
    open func view(for a: any MKAnnotation) -> MKAnnotationView? { views[ObjectIdentifier(a)] }
    private func drops(_ a: any MKAnnotation) {
        guard let v = views.removeValue(forKey: ObjectIdentifier(a)) else { return }
        if callout?.of === v { closes() }
        v.removeFromSuperview()
        v.map = nil
        if let id = v.reuseIdentifier { spare[id, default: []].append(v) }
    }
    private var spare: [String: [MKAnnotationView]] = [:], kinds: [String: MKAnnotationView.Type] = [:]
    open func register(_ c: AnyClass?, forAnnotationViewWithReuseIdentifier id: String) { kinds[id] = c as? MKAnnotationView.Type }
    open func dequeueReusableAnnotationView(withIdentifier id: String) -> MKAnnotationView? {
        guard let v = spare[id]?.popLast() else { return kinds[id].map { $0.init(annotation: nil, reuseIdentifier: id) } }
        v.prepareForReuse()
        return v
    }
    open func dequeueReusableAnnotationView(withIdentifier id: String, for a: any MKAnnotation) -> MKAnnotationView {
        if spare[id]?.isEmpty == false, let v = dequeueReusableAnnotationView(withIdentifier: id) { v.annotation = a; return v }
        guard let kind = kinds[id] ?? (id == MKMapViewDefaultAnnotationViewReuseIdentifier || id == MKMapViewDefaultClusterAnnotationViewReuseIdentifier ? MKMarkerAnnotationView.self : nil) else { fatalError("unable to dequeue an annotation view with identifier \(id) - must register a class for the identifier") }
        return kind.init(annotation: a, reuseIdentifier: id)
    }
    private func makes(_ a: any MKAnnotation) -> MKAnnotationView {
        if let v = delegate?.mapView?(self, viewFor: a) { v.annotation = a; return v }
        if a is MKUserLocation { return MKUserLocationView(annotation: a, reuseIdentifier: nil) }
        let v = dequeueReusableAnnotationView(withIdentifier: a is MKClusterAnnotation ? MKMapViewDefaultClusterAnnotationViewReuseIdentifier : MKMapViewDefaultAnnotationViewReuseIdentifier, for: a)
        return v
    }
    /// Where a view stands now: its middle is over its place, moved by what it says.
    func places(_ v: MKAnnotationView) {
        guard isPlaced, v.superview != nil, v.dragState != .dragging, let a = v.annotation else { return }
        let p = sight.point(MKMapPoint(a.coordinate)), k = window?.screen.scale ?? 3, half = CGSize(width: v.bounds.width / 2, height: v.bounds.height / 2)
        // Its corner is where a pixel begins that it is in.
        func whole(_ n: CGFloat) -> CGFloat { (n * k + 0.001).rounded(.down) / k }
        v.center = CGPoint(x: whole(p.x + v.centerOffset.x - half.width) + half.width, y: whole(p.y + v.centerOffset.y - half.height) + half.height)
        // What is nearer to who looks is in front of what is farther away.
        v.layer.zPosition = CGFloat((v.isSelected ? v.selectedZPriority : v.zPriority).rawValue) + max(0, min(1, p.y / max(1, bounds.height))) * 0.9
    }
    private var isCounted = false
    /// Who is there, who stands for others and who is hidden: once for everything that changes in one turn.
    func crowds() {
        guard !isCounted, isPlaced else { return }
        isCounted = true
        DispatchQueue.main.async { [weak self] in guard let self else { return }; isCounted = false; counts() }
    }
    private func counts() {
        let near = bounds.insetBy(dx: -60, dy: -100)
        var new: [MKAnnotationView] = []
        func view(_ a: any MKAnnotation) -> MKAnnotationView {
            if let v = views[ObjectIdentifier(a)] { return v }
            let v = makes(a)
            v.map = self
            views[ObjectIdentifier(a)] = v
            stand.addSubview(v)
            let isChosen = selectedAnnotations.contains { $0 === a }
            if isChosen { v.setSelected(true, animated: false) }
            v.layoutIfNeeded()
            places(v)
            v.comes()
            if isChosen, v.canShowCallout, (a.title ?? nil)?.isEmpty == false { opens(v, false) }
            v.prepareForDisplay()
            new.append(v)
            return v
        }
        var all: [MKAnnotationView] = []
        for a in annotations {
            let c = a.coordinate
            // What isn't seen has no view.
            if CLLocationCoordinate2DIsValid(c), near.contains(sight.point(MKMapPoint(c))) { all.append(view(a)) } else if views[ObjectIdentifier(a)]?.isSelected != true { drops(a) }
        }
        // Those that say the same name and would lie on each other become one.
        var groups: [[MKAnnotationView]] = []
        for v in all where v.clusteringIdentifier != nil && !v.isSelected {
            if let i = groups.firstIndex(where: { g in g[0].clusteringIdentifier == v.clusteringIdentifier && g.contains { meet($0, v) } }) { groups[i].append(v) } else { groups.append([v]) }
        }
        groups.removeAll { $0.count < 2 }
        var left = clusters
        clusters = groups.map { g in
            let members = g.map { $0.annotation! }
            if let i = left.firstIndex(where: { c in c.memberAnnotations.count == members.count && zip(c.memberAnnotations, members).allSatisfy { $0 === $1 } }) { return left.remove(at: i) }
            return delegate?.mapView?(self, clusterAnnotationForMemberAnnotations: members) ?? MKClusterAnnotation(memberAnnotations: members)
        }
        left.forEach(drops)
        var gone = Set<ObjectIdentifier>()
        for (c, g) in zip(clusters, groups) { let v = view(c); all.append(v); for m in g { gone.insert(ObjectIdentifier(m)); m.cluster = v } }
        // The rest finds room by how much each one matters.
        var kept: [MKAnnotationView] = []
        for v in all.enumerated().sorted(by: { a, b in let (p, q) = (rank(a.element), rank(b.element)); return p != q ? p > q : a.offset < b.offset }).map(\.element) {
            if gone.contains(ObjectIdentifier(v)) { v.crowded = true; continue }
            v.cluster = nil
            v.crowded = v.displayPriority != .required && !v.isSelected && kept.contains { meet($0, v) }
            if !v.crowded { kept.append(v) }
        }
        if !new.isEmpty { delegate?.mapView?(self, didAdd: new); renders(loads: false) }
        callout?.stands(in: bounds)
    }
    private func rank(_ v: MKAnnotationView) -> Float { v.isSelected ? 2000 : v.displayPriority.rawValue }
    private func meet(_ a: MKAnnotationView, _ b: MKAnnotationView) -> Bool {
        if a.collisionMode == .none || b.collisionMode == .none { return false }
        let (p, q) = (a.room, b.room)
        if a.collisionMode == .circle, b.collisionMode == .circle { return hypot(p.midX - q.midX, p.midY - q.midY) < (max(p.width, p.height) + max(q.width, q.height)) / 2 }
        return p.intersects(q)
    }

    open var annotationVisibleRect: CGRect { bounds }
    open var selectedAnnotations: [any MKAnnotation] = []
    open func selectAnnotation(_ a: any MKAnnotation, animated: Bool) {
        guard !selectedAnnotations.contains(where: { $0 === a }) else { return }
        for other in selectedAnnotations { deselectAnnotation(other, animated: animated) }
        selectedAnnotations = [a]
        guard let v = views[ObjectIdentifier(a)] else { return }
        v.setSelected(true, animated: animated)
        v.crowded = false
        places(v)
        if v.canShowCallout, (a.title ?? nil)?.isEmpty == false { opens(v, animated) }
        delegate?.mapView?(self, didSelect: v)
        delegate?.mapView?(self, didSelect: a)
        onSelect?(a)
        if (delegate?.mapView?(self, selectionAccessoryFor: a) ?? nil) != nil { unready("the card about a place of Apple's maps: MKSelectionAccessory") }
        crowds()
    }
    open func deselectAnnotation(_ a: (any MKAnnotation)?, animated: Bool) {
        guard let a, let i = selectedAnnotations.firstIndex(where: { $0 === a }) else { return }
        selectedAnnotations.remove(at: i)
        let v = views[ObjectIdentifier(a)]
        if callout?.of === v { closes() }
        v?.setSelected(false, animated: animated)
        if let v { places(v); delegate?.mapView?(self, didDeselect: v) }
        delegate?.mapView?(self, didDeselect: a)
        onSelect?(nil)
        crowds()
    }
    var onSelect: (((any MKAnnotation)?) -> Void)?
    private(set) var callout: Callout?
    private func opens(_ v: MKAnnotationView, _ animated: Bool) {
        closes()
        let c = Callout(v)
        callout = c
        c.layer.zPosition = 5000
        stand.addSubview(c)
        c.stands(in: bounds)
        if animated { c.alpha = 0; UIView.animate(withDuration: 0.2) { c.alpha = 1 } }
    }
    private func closes() { callout?.removeFromSuperview(); callout = nil }
    func chosen(by v: MKAnnotationView) { if v.isEnabled, let a = v.annotation { selectAnnotation(a, animated: true) } }
    open func showAnnotations(_ all: [any MKAnnotation], animated: Bool) {
        addAnnotations(all)
        var r = MKMapRect.null
        // Who stands there already is a point; who is new has a hundred metres around it.
        for a in all { let p = MKMapPoint(a.coordinate), d = views[ObjectIdentifier(a)] == nil || all.count == 1 ? 100 * MKMapPointsPerMeterAtLatitude(a.coordinate.latitude) : 0; r = r.union(MKMapRect(x: p.x - d, y: p.y - d, width: 2 * d, height: 2 * d)) }
        guard !r.isNull else { return }
        frees(); shown = nil
        // There is room above for what stands there, and a tenth of what is left of the view on each side.
        go(animated) { s in
            let x = s.size.width / 10, y = max(0, s.size.height - 50) / 10
            (s.heading, s.pitch) = (0, 0)
            s.show(r, edges: UIEdgeInsets(top: 50 + y, left: x, bottom: y, right: x))
        }
    }

    // MARK: Shapes on the ground

    private(set) var laid: [[any MKOverlay]] = [[], []]
    private(set) var renderers: [ObjectIdentifier: MKOverlayRenderer] = [:]
    open var overlays: [any MKOverlay] { laid[0] + laid[1] }
    open func overlays(in l: MKOverlayLevel) -> [any MKOverlay] { laid[l.rawValue] }
    open func addOverlay(_ o: any MKOverlay) { addOverlay(o, level: .aboveLabels) }
    open func addOverlay(_ o: any MKOverlay, level: MKOverlayLevel) { insertOverlay(o, at: laid[level.rawValue].count, level: level) }
    open func addOverlays(_ all: [any MKOverlay]) { all.forEach { addOverlay($0) } }
    open func addOverlays(_ all: [any MKOverlay], level: MKOverlayLevel) { all.forEach { addOverlay($0, level: level) } }
    open func insertOverlay(_ o: any MKOverlay, at i: Int) { insertOverlay(o, at: i, level: .aboveLabels) }
    open func insertOverlay(_ o: any MKOverlay, at i: Int, level: MKOverlayLevel) {
        for l in laid.indices { laid[l].removeAll { $0 === o } }
        laid[level.rawValue].insert(o, at: min(i, laid[level.rawValue].count))
        if renderers[ObjectIdentifier(o)] == nil {
            let r = delegate?.mapView?(self, rendererFor: o) ?? MKOverlayRenderer(overlay: o)
            r.ground = ground
            renderers[ObjectIdentifier(o)] = r
            delegate?.mapView?(self, didAdd: [r])
        }
        ground.setNeedsDisplay()
    }
    open func insertOverlay(_ o: any MKOverlay, above other: any MKOverlay) { for (l, all) in laid.enumerated() { if let i = all.firstIndex(where: { $0 === other }) { return insertOverlay(o, at: i + 1, level: MKOverlayLevel(rawValue: l)!) } } }
    open func insertOverlay(_ o: any MKOverlay, below other: any MKOverlay) { for (l, all) in laid.enumerated() { if let i = all.firstIndex(where: { $0 === other }) { return insertOverlay(o, at: i, level: MKOverlayLevel(rawValue: l)!) } } }
    open func exchangeOverlay(_ a: any MKOverlay, with b: any MKOverlay) {
        func spot(_ o: any MKOverlay) -> (Int, Int)? { for (l, all) in laid.enumerated() { if let i = all.firstIndex(where: { $0 === o }) { return (l, i) } }; return nil }
        guard let p = spot(a), let q = spot(b) else { return }
        laid[p.0][p.1] = b; laid[q.0][q.1] = a
        ground.setNeedsDisplay()
    }
    open func exchangeOverlay(at i: Int, withOverlayAt k: Int) { guard laid[MKOverlayLevel.aboveLabels.rawValue].indices.contains(i), laid[MKOverlayLevel.aboveLabels.rawValue].indices.contains(k) else { return }; laid[MKOverlayLevel.aboveLabels.rawValue].swapAt(i, k); ground.setNeedsDisplay() }
    open func removeOverlay(_ o: any MKOverlay) { for l in laid.indices { laid[l].removeAll { $0 === o } }; renderers[ObjectIdentifier(o)] = nil; ground.setNeedsDisplay() }
    open func removeOverlays(_ all: [any MKOverlay]) { all.forEach(removeOverlay) }
    open func renderer(for o: any MKOverlay) -> MKOverlayRenderer? { renderers[ObjectIdentifier(o)] }

    // MARK: Who holds it

    private var finder: Finder?
    public let userLocation = MKUserLocation()
    open var showsUserLocation = false {
        didSet {
            guard showsUserLocation != oldValue else { return }
            if showsUserLocation { finder = Finder(self); delegate?.mapViewWillStartLocatingUser?(self) } else { finder = nil; removeAnnotation(userLocation); userLocation.location = nil; delegate?.mapViewDidStopLocatingUser?(self) }
        }
    }
    open var isUserLocationVisible: Bool { userLocation.location.map { bounds.contains(sight.point(MKMapPoint($0.coordinate))) } ?? false }
    open var userTrackingMode: MKUserTrackingMode { get { follows } set { setUserTrackingMode(newValue, animated: true) } }
    private var follows = MKUserTrackingMode.none
    open func setUserTrackingMode(_ m: MKUserTrackingMode, animated: Bool) {
        guard m != follows else { return }
        follows = m
        if m != .none { showsUserLocation = true; if let l = userLocation.location { centres(l, animated) } }
        delegate?.mapView?(self, didChange: m, animated: animated)
        ears.forEach { $0.value?.mapMoved() }
    }
    /// Somebody looks somewhere else now.
    private func frees() { if follows != .none { setUserTrackingMode(.none, animated: false) } }
    private func centres(_ l: CLLocation, _ animated: Bool) { go(animated) { s in s.center = MKMapPoint(l.coordinate); if s.distance > 20_000 { s.distance = 3_000 } } }
    fileprivate func found(_ l: CLLocation) {
        userLocation.location = l
        if annotations.contains(where: { $0 === userLocation }) { if let v = views[ObjectIdentifier(userLocation)] { places(v) } else { crowds() } } else { addAnnotation(userLocation) }
        if follows != .none { centres(l, true) }
        delegate?.mapView?(self, didUpdate: userLocation)
    }
    private final class Finder: NSObject, CLLocationManagerDelegate {
        weak var map: MKMapView?
        let manager = CLLocationManager()
        init(_ m: MKMapView) { map = m; super.init(); manager.delegate = self; manager.startUpdatingLocation() }
        func locationManager(_ m: CLLocationManager, didUpdateLocations all: [CLLocation]) { if let l = all.last { MainActor.assumeIsolated { map?.found(l) } } }
        func locationManager(_ m: CLLocationManager, didFailWithError e: any Error) { MainActor.assumeIsolated { if let map { map.delegate?.mapView?(map, didFailToLocateUserWithError: e) } } }
    }

    // MARK: Fingers

    /// Whether a finger moves it, or threw it.
    var isHeld: Bool { hands > 0 || flight?.isThrown == true || isZoomedByHand }
    private var isZoomedByHand = false
    /// How many gestures hold the ground now: who listens hears of the first and the last.
    private var hands = 0
    private func takes() { flight?.ends(true); hands += 1; frees(); shown = nil; if hands == 1 { delegate?.mapView?(self, regionWillChangeAnimated: false) } }
    private func leaves() { hands = max(0, hands - 1); if hands == 0, flight == nil { delegate?.mapView?(self, regionDidChangeAnimated: false); settles() } }
    /// What is under a finger stays under it.
    private func keep(_ p: CGPoint, _ change: (inout Sight) -> Void) {
        var s = sight
        let under = s.mapPoint(p)
        change(&s)
        s.settle(cameraZoomRange)
        let now = s.mapPoint(p)
        s.center = MKMapPoint(x: s.center.x + under.x - now.x, y: s.center.y + under.y - now.y)
        s.settle(cameraZoomRange, cameraBoundary?.mapRect)
        sight = s
    }
    private func shift(_ d: CGPoint) {
        var s = sight
        let m = CGPoint(x: s.open.midX, y: s.open.midY), a = s.mapPoint(m), b = s.mapPoint(CGPoint(x: m.x + d.x, y: m.y + d.y))
        s.center = MKMapPoint(x: s.center.x + a.x - b.x, y: s.center.y + a.y - b.y)
        s.settle(cameraZoomRange, cameraBoundary?.mapRect)
        sight = s
    }
    @objc private func panned(_ g: UIPanGestureRecognizer) {
        switch g.state {
        case .began: takes(); fallthrough
        case .changed: shift(g.translation(in: self)); g.setTranslation(.zero, in: self)
        case .ended:
            let v = g.velocity(in: self)
            if hypot(v.x, v.y) > 60 {
                flight = Flight(self, speed: v, step: { [weak self] in self?.shift($0) }) { [weak self] in guard let self else { return }; flight = nil; if hands == 0 { delegate?.mapView?(self, regionDidChangeAnimated: false); settles() } }
            }
            leaves()
        case .cancelled, .failed: leaves()
        default: break
        }
    }
    @objc private func pinched(_ g: UIPinchGestureRecognizer) {
        switch g.state {
        case .began: takes(); fallthrough
        case .changed: let k = Double(g.scale); g.scale = 1; keep(g.location(in: self)) { $0.scale *= k }
        case .ended, .cancelled, .failed: leaves()
        default: break
        }
    }
    @objc private func turned(_ g: UIRotationGestureRecognizer) {
        switch g.state {
        case .began: takes(); fallthrough
        case .changed: let d = Double(g.rotation) * 180 / .pi; g.rotation = 0; keep(g.location(in: self)) { $0.heading -= d }
        case .ended, .cancelled, .failed:
            // Almost to the north is to the north.
            if abs(sight.heading - 360) < 5 || sight.heading < 5 { sight.heading = 0 }
            leaves()
        default: break
        }
    }
    private func zooms(_ k: Double, _ p: CGPoint) {
        frees(); shown = nil
        isZoomedByHand = true
        go(true) { s in
            let under = s.mapPoint(p)
            s.scale *= k
            s.settle(self.cameraZoomRange)
            let now = s.mapPoint(p)
            s.center = MKMapPoint(x: s.center.x + under.x - now.x, y: s.center.y + under.y - now.y)
        }
    }
    @objc private func twiceTapped(_ g: UITapGestureRecognizer) { if isZoomEnabled { zooms(2, g.location(in: self)) } }
    @objc private func tappedByTwo(_ g: UITapGestureRecognizer) { if isZoomEnabled { zooms(0.5, CGPoint(x: sight.open.midX, y: sight.open.midY)) } }
    /// Who a finger means: what is in front, with as much room around it as a finger needs.
    private func at(_ p: CGPoint) -> MKAnnotationView? {
        let all = views.values.filter { !$0.crowded && $0.isEnabled }.sorted { $0.layer.zPosition > $1.layer.zPosition }
        func room(_ v: MKAnnotationView) -> CGRect { let f = v.frame, w = max(0, 44 - f.width) / 2, h = max(0, 44 - f.height) / 2; return f.insetBy(dx: -w, dy: -h) }
        return all.first { $0.frame.contains(p) } ?? all.filter { room($0).contains(p) }.min { hypot($0.center.x - p.x, $0.center.y - p.y) < hypot($1.center.x - p.x, $1.center.y - p.y) }
    }
    @objc private func tapped(_ g: UITapGestureRecognizer) {
        let p = g.location(in: self)
        if let v = at(p), let a = v.annotation { return v.isSelected ? () : selectAnnotation(a, animated: true) }
        for a in selectedAnnotations { deselectAnnotation(a, animated: true) }
    }
    private var carried: (view: MKAnnotationView, off: CGPoint)?
    @objc private func held(_ g: UILongPressGestureRecognizer) {
        let p = g.location(in: self)
        func says(_ v: MKAnnotationView, _ s: MKAnnotationView.DragState) { let was = v.dragState; v.setDragState(s, animated: true); delegate?.mapView?(self, annotationView: v, didChange: s, fromOldState: was) }
        switch g.state {
        case .began:
            guard let v = at(p), v.isDraggable else { return }
            carried = (v, CGPoint(x: v.center.x - p.x, y: v.center.y - p.y))
            closes()
            says(v, .starting)
            if v.dragState == .starting { says(v, .dragging) }
        case .changed: if let c = carried { c.view.center = CGPoint(x: p.x + c.off.x, y: p.y + c.off.y) }
        case .ended, .cancelled:
            guard let (v, _) = carried else { return }
            carried = nil
            if let a = v.annotation as? MKPointAnnotation, g.state == .ended { let to = sight.mapPoint(CGPoint(x: v.center.x - v.centerOffset.x, y: v.center.y - v.centerOffset.y)).coordinate; a.coordinate = to }
            says(v, g.state == .ended ? .ending : .canceling)
            if v.dragState != .none { says(v, .none) }
            places(v)
        default: break
        }
    }
    override open func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard g.view === self else { return super.gestureRecognizerShouldBegin(g) }
        switch g {
        case is UIPanGestureRecognizer: return isScrollEnabled
        case is UIPinchGestureRecognizer: return isZoomEnabled
        case is UIRotationGestureRecognizer: return isRotateEnabled
        case is UILongPressGestureRecognizer: return at(g.location(in: self))?.isDraggable == true
        default: return true
        }
    }
    open func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith o: UIGestureRecognizer) -> Bool { g.view === self && o.view === self && !(g is UITapGestureRecognizer) && !(o is UITapGestureRecognizer) && !(g is UILongPressGestureRecognizer) && !(o is UILongPressGestureRecognizer) }
    /// What has a control of its own keeps its touches.
    open func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive t: UITouch) -> Bool {
        var v = t.view
        while let now = v, now !== self { if now is UIControl || now is Callout { return false }; v = now.superview }
        return true
    }

    // MARK: What is told of it

    /// A test is told of the part of it that nothing stands over.
    var isOfSwiftUI = false

    /// What is seen, as a test reads it. No value of Apple's is longer than 512 letters, and what comes after them isn't known.
    private var said: String {
        func six(_ d: Double) -> String { let n = (d * 1e6).rounded() / 1e6; return n == n.rounded() && abs(n) < 1e15 ? "\(Int(n))" : "\(n)" }
        func place(_ c: CLLocationCoordinate2D) -> String { "{\"lat\":\(six(c.latitude)),\"lon\":\(six(c.longitude))}" }
        func at(_ x: CGFloat, _ y: CGFloat) -> String { place(sight.mapPoint(CGPoint(x: x, y: y)).coordinate) }
        let far = Int(camera.centerCoordinateDistance), wide = 268_435_456 * sight.scale * Double(window?.screen.scale ?? 3), m = visibleMapRect, a = MKMapPoint(x: m.minX, y: m.maxY).coordinate, b = MKMapPoint(x: m.maxX, y: m.minY).coordinate, r = region.span, o = sight.open
        let box = "{\"east\":\(six(a.longitude + r.longitudeDelta)),\"latSpan\":\(six(r.latitudeDelta)),\"lonSpan\":\(six(r.longitudeDelta)),\"north\":\(six(b.latitude)),\"south\":\(six(a.latitude)),\"west\":\(six(a.longitude))}"
        return String(("{\"camera\":{\"altitude\":\(Int(camera.altitude)),\"distance\":\(far),\"pitch\":\(Int(sight.pitch)),\"yaw\":\(Int(sight.heading)),\"zoom\":\(Int(log2(wide / 256) - 0.1))},\"center\":\(place(centerCoordinate)),"
            + "\"corners\":[\(at(o.minX, o.maxY)),\(at(o.maxX, o.maxY)),\(at(o.maxX, o.minY)),\(at(o.minX, o.minY))],\"emphasis\":\"Explore\",\"fullRegion\":\(box),\"labels\":true,\"overlay\":\"None\",\"region\":\(box)}").prefix(512))
    }
    @_spi(Modules) override open var part: AskedPart? {
        let here = convert(bounds, to: nil), all = (annotations + clusters).compactMap { views[ObjectIdentifier($0)] }.filter { !$0.crowded }, marks = all.filter { !($0 is HostedPlace) }, near = all.filter { $0.frame.intersects(bounds) }, words = marks.compactMap { ($0 as? MKMarkerAnnotationView)?.word(in: self) }
        // Who stands on it is there twice: of itself, and in what holds them all.
        let whole = MapPiece(self, AskedPart(.map, [], frame: here)), held = MapPiece(self, AskedPart(.other, near, byPlace: true, frame: here))
        (whole.accessibilityValue, held.accessibilityIdentifier) = (said, "AnnotationContainer")
        let tools = ["Compass", "Tracking", "ModeButton3D"].compactMap { n in ears.lazy.compactMap { $0.value as? MapToolView }.first { $0.toolName == n && $0.isOnMap }?.toolPart }
        return AskedPart(.other, marks + words + tools + [MapPiece(self, AskedPart(.other, [whole, held], frame: here))] + [callout, compass, ruler, legal].compactMap { $0 }, frame: isOfSwiftUI ? convert(sight.open, to: nil) : here)
    }
}
@_foreign public struct MKMapFeatureOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let pointsOfInterest = Self(rawValue: 1), territories = Self(rawValue: 2), physicalFeatures = Self(rawValue: 4) }
@MainActor protocol MapFollower: AnyObject { func mapMoved() }
/// A button that SwiftUI puts on the map: for a test it is the map's.
@MainActor protocol MapToolView: MapFollower { var toolName: String { get }; var toolPart: NSObject? { get }; var isOnMap: Bool { get set } }

/// A part of a map that only a test finds.
final class MapPiece: UIAccessibilityElement {
    private let own: AskedPart
    @_spi(Modules) override var part: AskedPart? { own }
    init(_ of: UIView, _ p: AskedPart) { own = p; super.init(accessibilityContainer: of) }
}

/// From one sight to another, or on as a finger threw it.
@MainActor final class Flight {
    let to: Sight
    private let from: Sight, map: MKMapView, whole: Double, done: () -> Void, throwStep: ((CGPoint) -> Void)?
    var isThrown: Bool { throwStep != nil }
    private var link: CADisplayLink?, start: CFTimeInterval?, last: CFTimeInterval = 0, speed = CGPoint.zero
    init(_ m: MKMapView, from: Sight, to: Sight, _ done: @escaping () -> Void) { (map, self.from, self.to, whole, self.done, throwStep) = (m, from, to, 0.5, done, nil); runs() }
    init(_ m: MKMapView, speed v: CGPoint, step: @escaping (CGPoint) -> Void, _ done: @escaping () -> Void) { (map, from, to, whole, self.done, throwStep, speed) = (m, m.sight, m.sight, 0, done, step, v); runs() }
    private func runs() { let l = CADisplayLink(target: self, selector: #selector(tick(_:))); l.add(to: .main, forMode: .common); link = l }
    func ends(_ tells: Bool) { link?.invalidate(); link = nil; if tells { done() } }
    @objc private func tick(_ l: CADisplayLink) {
        guard let start else { start = l.timestamp; last = l.timestamp; return }
        let now = l.timestamp
        if let throwStep {
            // It slows down as a list does that stops soon: unmeasured.
            let d = now - last, k = pow(0.994, d * 1000)
            last = now
            throwStep(CGPoint(x: speed.x * d, y: speed.y * d))
            speed = CGPoint(x: speed.x * k, y: speed.y * k)
            if hypot(speed.x, speed.y) < 10 { ends(true) }
            return
        }
        let t = min(1, (now - start) / whole), e = t < 0.5 ? 2 * t * t : 1 - 2 * (1 - t) * (1 - t)
        map.sight = t == 1 ? to : from.toward(to, e)
        if t == 1 { ends(true) }
    }
}
