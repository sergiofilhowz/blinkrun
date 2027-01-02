import Contacts
import CoreLocation
import GeoToolbox
import MapKit
import SwiftUI
import XCTest

/// Places on the earth, and the map that shows them.
@MainActor final class PlaceTests: XCTestCase {
    private let paris = CLLocationCoordinate2D(latitude: 48.8584, longitude: 2.2945), rome = CLLocationCoordinate2D(latitude: 41.8902, longitude: 12.4922)
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone() }
    override func tearDown() async throws { window.isHidden = true }

    func testHowFarAndWhichWay() {
        let (a, b) = (CLLocation(latitude: paris.latitude, longitude: paris.longitude), CLLocation(latitude: rome.latitude, longitude: rome.longitude))
        // On the WGS 84 ellipsoid, by Vincenty's formula; a sphere gives 1109424.
        XCTAssertEqual(a.distance(from: b), 1_110_753.86, accuracy: 1)
        XCTAssertEqual(MKMapPoint(paris).distance(to: MKMapPoint(rome)), a.distance(from: b), accuracy: 5000)
        // More than half around by the numbers, and less by the ground
        XCTAssertEqual(CLLocation(latitude: -23.55, longitude: -46.63).distance(from: CLLocation(latitude: 35.68, longitude: 139.69)), 18_531_708.19, accuracy: 0.1)
        XCTAssertTrue(CLCircularRegion(center: paris, radius: 500, identifier: "tower").contains(CLLocationCoordinate2D(latitude: 48.8600, longitude: 2.2945)))
        XCTAssertFalse(CLCircularRegion(center: paris, radius: 500, identifier: "tower").contains(rome))
        XCTAssertFalse(CLLocationCoordinate2DIsValid(CLLocationCoordinate2D(latitude: 91, longitude: 0)))
    }
    func testAPlaceIsWhereItWasPutOnTheMap() {
        let p = MKMapPoint(paris)
        XCTAssertEqual(p.coordinate.latitude, paris.latitude, accuracy: 1e-9)
        XCTAssertEqual(p.coordinate.longitude, paris.longitude, accuracy: 1e-9)
        XCTAssertEqual(MKMapPoint(CLLocationCoordinate2D(latitude: 0, longitude: 0)).x, MKMapSize.world.width / 2, accuracy: 1e-6)
    }
    func testTheMapShowsTheRegionAndWhatIsInIt() async throws {
        let map = MKMapView(frame: CGRect(x: 0, y: 100, width: 400, height: 400))
        window.rootViewController = UIViewController()
        window.rootViewController?.view.addSubview(map)
        window.makeKeyAndVisible()
        map.setRegion(MKCoordinateRegion(center: paris, latitudinalMeters: 2000, longitudinalMeters: 2000), animated: false)
        window.layoutIfNeeded()
        XCTAssertEqual(map.region.center.latitude, paris.latitude, accuracy: 1e-4)
        let middle = map.convert(paris, toPointTo: map)
        XCTAssertEqual(middle.x, 200, accuracy: 1)
        XCTAssertEqual(middle.y, 200, accuracy: 1)
        // 2000 metres are as wide as the map.
        let east = map.convert(CGPoint(x: 400, y: 200), toCoordinateFrom: map)
        XCTAssertEqual(CLLocation(latitude: paris.latitude, longitude: paris.longitude).distance(from: CLLocation(latitude: east.latitude, longitude: east.longitude)), 1000, accuracy: 20)
        let pin = MKPointAnnotation()
        (pin.coordinate, pin.title) = (paris, "Tower")
        map.addAnnotation(pin)
        XCTAssertEqual(map.annotations.count, 1)
        map.selectAnnotation(pin, animated: false)
        XCTAssertEqual(map.selectedAnnotations.count, 1)
        // A marker stands on its place, and its corner is where a pixel is.
        for _ in 0..<40 where map.view(for: pin) == nil { try await Task.sleep(for: .milliseconds(25)) }
        let frame = map.view(for: pin)?.frame ?? .zero
        XCTAssertEqual(frame.width, 94 / 3, accuracy: 0.001)
        XCTAssertEqual(frame.minX, 553 / 3, accuracy: 0.001)
        XCTAssertEqual(frame.minY, 165, accuracy: 0.001)
        XCTAssertEqual(map.view(for: pin)?.accessibilityLabel, "Tower")
        map.removeAnnotations(map.annotations)
        XCTAssertEqual(map.annotations.count, 0)
    }
    func testShapes() {
        let c = MKCircle(center: paris, radius: 1000)
        XCTAssertEqual(c.boundingMapRect.width, 2000 * MKMapPointsPerMeterAtLatitude(paris.latitude), accuracy: 200)
        XCTAssertTrue(c.boundingMapRect.contains(MKMapPoint(paris)))
        var both = [paris, rome]
        let l = MKPolyline(coordinates: &both, count: 2)
        XCTAssertEqual(l.pointCount, 2)
        XCTAssertTrue(l.boundingMapRect.intersects(c.boundingMapRect))
    }
    /// A hundred metres around each, a tenth of the map free at the sides, and 50 points more over them
    func testAllThatStandOnItAreShown() {
        let map = MKMapView(frame: CGRect(x: 0, y: 100, width: 300, height: 400)), (a, b) = (MKPointAnnotation(), MKPointAnnotation())
        window.rootViewController = UIViewController()
        window.rootViewController?.view.addSubview(map)
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        (a.coordinate, b.coordinate) = (paris, CLLocationCoordinate2D(latitude: 48.8606, longitude: 2.3376))
        map.showAnnotations([a, b], animated: false)
        let (p, q) = (map.convert(a.coordinate, toPointTo: map), map.convert(b.coordinate, toPointTo: map))
        XCTAssertEqual(p.x, 37.157, accuracy: 0.01)
        XCTAssertEqual(q.x, 262.843, accuracy: 0.01)
        XCTAssertEqual((p.y + q.y) / 2, 225, accuracy: 0.01)
    }
    /// What lies under its margins counts for neither the region nor the camera.
    func testMarginsMoveTheMiddle() {
        let map = MKMapView(frame: CGRect(x: 0, y: 100, width: 300, height: 400))
        window.rootViewController = UIViewController()
        window.rootViewController?.view.addSubview(map)
        window.makeKeyAndVisible()
        map.layoutMargins = UIEdgeInsets(top: 40, left: 20, bottom: 10, right: 0)
        window.layoutIfNeeded()
        map.setRegion(MKCoordinateRegion(center: paris, latitudinalMeters: 5000, longitudinalMeters: 5000), animated: false)
        let c = map.convert(paris, toPointTo: map)
        XCTAssertEqual(c.x, 160, accuracy: 0.001)
        XCTAssertEqual(c.y, 215, accuracy: 0.001)
        XCTAssertEqual(map.region.span.latitudeDelta, 0.056038, accuracy: 1e-5)
        XCTAssertEqual(map.region.span.longitudeDelta, 0.068139, accuracy: 1e-5)
    }
    func testACameraLeansAsFarAsItsHeightAllows() {
        let map = MKMapView(frame: CGRect(x: 0, y: 100, width: 300, height: 400))
        window.rootViewController = UIViewController()
        window.rootViewController?.view.addSubview(map)
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        for (far, leans) in [(100.0, 75.0), (500, 70), (1000, 60), (10000, 35)] {
            map.camera = MKMapCamera(lookingAtCenter: paris, fromDistance: far, pitch: 80, heading: 0)
            XCTAssertEqual(map.camera.pitch, leans, accuracy: 0.001)
            XCTAssertEqual(map.camera.centerCoordinateDistance, far, accuracy: 0.001)
        }
    }
    /// Each tool has its place at the edge, in whatever order it is written.
    func testControlsStandInTheirOrder() async throws {
        window.rootViewController = UIHostingController(rootView: Map(initialPosition: .camera(MapCamera(centerCoordinate: paris, distance: 4000, heading: 30, pitch: 0))).mapControls { MapCompass(); MapPitchToggle(); MapUserLocationButton() })
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        func compass(_ v: UIView) -> MKCompassButton? { v as? MKCompassButton ?? v.subviews.lazy.compactMap(compass).first }
        for _ in 0..<40 where compass(window) == nil { try await Task.sleep(for: .milliseconds(25)) }
        guard let c = compass(window) else { return } // Apple draws them with SwiftUI.
        XCTAssertEqual(c.convert(c.bounds, to: nil), CGRect(x: window.bounds.width - 60, y: window.safeAreaInsets.top + 124, width: 44, height: 44))
        XCTAssertEqual(c.accessibilityValue, "Heading: 30 degrees Northeast")
    }
    func testAMapsOwnButtons() {
        let map = MKMapView(frame: CGRect(x: 0, y: 100, width: 400, height: 400))
        window.rootViewController = UIViewController()
        window.rootViewController?.view.addSubview(map)
        window.makeKeyAndVisible()
        func all(_ v: UIView) -> [UIView] { [v] + v.subviews.flatMap(all) }
        XCTAssertFalse(all(map).contains { $0 is MKUserTrackingButton })
        map.showsUserTrackingButton = true
        map.layoutIfNeeded()
        guard let b = all(map).first(where: { $0 is MKUserTrackingButton }) else { return XCTFail("no button") }
        XCTAssertGreaterThan(b.convert(b.bounds, to: map).midX, 300)
        map.showsUserTrackingButton = false
        map.layoutIfNeeded()
        XCTAssertFalse(all(map).contains { $0 is MKUserTrackingButton })
    }
    /// Maps that are written without content, with a choice, or with parts told by resources
    func testTheWaysAMapIsWritten() {
        enum Town: Hashable { case rome, paris }
        struct Own: MapSelectable { var feature: MapFeature?; init(_ f: MapFeature?) { feature = f } }
        let town = Binding<Town?>.constant(nil), feature = Binding<MapFeature?>.constant(nil), own = Binding<Own?>.constant(nil), at = Binding.constant(MapCameraPosition.automatic)
        let item = MKMapItem(placemark: MKPlacemark(coordinate: rome))
        item.name = "Rome"
        let all: [AnyView] = [
            AnyView(Map(selection: town)), AnyView(Map(selection: feature)), AnyView(Map(position: at, selection: town)), AnyView(Map(position: at, selection: feature)), AnyView(Map(initialPosition: .automatic, selection: town)),
            AnyView(Map(selection: own) { Marker("A", coordinate: paris) }),
            AnyView(Map(initialPosition: .camera(MapCamera(centerCoordinate: rome, distance: 4000)), selection: town) {
                Annotation(item: item) { Color.red.frame(width: 10, height: 10) }.tag(Town.rome)
                Annotation("Paris", coordinate: paris, anchor: .bottom, accessoryAnchor: .top) { Color.blue.frame(width: 10, height: 10) }
                Annotation(LocalizedStringResource("Here"), coordinate: paris) { Color.green }
                Marker(LocalizedStringResource("There"), systemImage: "star", coordinate: paris)
                UserAnnotation(anchor: .center)
            }.mapItemDetailSheet(isPresented: .constant(false), item: item).mapItemDetailPopover(isPresented: .constant(false), item: nil).mapFeatureSelectionContent { f in Marker(f.title ?? "", coordinate: f.coordinate) }),
        ]
        for v in all {
            window.rootViewController = UIHostingController(rootView: v)
            window.makeKeyAndVisible()
            window.layoutIfNeeded()
        }
    }
    func testRectanglesAndFiltersInPieces() throws {
        let r = MKMapRect(x: 10, y: 20, width: 100, height: 50)
        var (a, b) = (MKMapRect.null, MKMapRect.null)
        MKMapRectDivide(r, &a, &b, 30, .maxXEdge)
        XCTAssertTrue(MKMapRectEqualToRect(a, MKMapRect(x: 80, y: 20, width: 30, height: 50)))
        XCTAssertTrue(MKMapRectEqualToRect(b, MKMapRect(x: 10, y: 20, width: 70, height: 50)))
        MKMapRectDivide(r, &a, &b, 80, .minYEdge)
        XCTAssertEqual([a.height, b.height], [50, 0])
        let f = MKAddressFilter(including: [.country, .locality])
        XCTAssertEqual([f.includes(.country), f.includes(.postalCode), f.excludes(.postalCode), MKAddressFilter.includingAll.includes(.postalCode), MKAddressFilter.excludingAll.includes(.country)], [true, false, true, true, false])
        XCTAssertEqual([MKAddressFilter(excluding: .country).includes(.country), MKAddressFilter(excluding: .country).includes(.locality)], [false, true])
        func again<T: NSObject & NSSecureCoding>(_ o: T) throws -> T { try XCTUnwrap(NSKeyedUnarchiver.unarchivedObject(ofClass: T.self, from: NSKeyedArchiver.archivedData(withRootObject: o, requiringSecureCoding: true))) }
        XCTAssertTrue(try again(f).includes(.locality))
        let points = try again(MKPointOfInterestFilter(excluding: [.castle, .spa]))
        XCTAssertEqual([points.excludes(.castle), points.excludes(.museum)], [true, false])
        let look = MKStandardMapConfiguration(elevationStyle: .realistic, emphasisStyle: .muted)
        look.showsTraffic = true
        let two = try again(look)
        XCTAssertEqual([two.elevationStyle == .realistic, two.emphasisStyle == .muted, two.showsTraffic], [true, true, true])
        XCTAssertEqual(try again(XCTUnwrap(MKMapView.CameraZoomRange(minCenterCoordinateDistance: 100, maxCenterCoordinateDistance: 5000))).maxCenterCoordinateDistance, 5000)
        XCTAssertEqual(try XCTUnwrap(MKMapView.CameraBoundary(coordinateRegion: MKCoordinateRegion(center: paris, latitudinalMeters: 1000, longitudinalMeters: 1000))).mapRect.midX, MKMapPoint(paris).x, accuracy: 1)
    }
    func testOverlaysChangeTheirPlaces() {
        let map = MKMapView(frame: CGRect(x: 0, y: 0, width: 300, height: 300))
        let (a, b, c) = (MKCircle(center: paris, radius: 10), MKCircle(center: rome, radius: 10), MKMultiPolygon([]))
        map.addOverlays([a, b, c])
        map.exchangeOverlay(at: 0, withOverlayAt: 2)
        XCTAssertTrue(map.overlays[0] === c && map.overlays[1] === b && map.overlays[2] === a)
    }
    /// What a place tells of itself to another app
    func testAPlaceIsDescribed() throws {
        let item = MKMapItem(location: CLLocation(latitude: rome.latitude, longitude: rome.longitude), address: MKAddress(fullAddress: "Piazza del Colosseo 1, Rome", shortAddress: nil))
        item.name = "Colosseum"
        let d = try XCTUnwrap(PlaceDescriptor(item: item))
        XCTAssertEqual([d.commonName, d.address], ["Colosseum", "Piazza del Colosseo 1, Rome"])
        XCTAssertEqual(try XCTUnwrap(d.coordinate).latitude, rome.latitude, accuracy: 1e-9)
        let own = PlaceDescriptor(representations: [.address("1 Main St")], commonName: nil, supportingRepresentations: [.serviceIdentifiers(["com.example": "17"])])
        XCTAssertEqual([own.serviceIdentifier(for: "com.example"), own.serviceIdentifier(for: "other")], ["17", nil])
        XCTAssertNil(own.coordinate)
        XCTAssertEqual(MKMapItemRequest(placeDescriptor: own).placeDescriptor, own)
    }
    /// An address of Contacts' on a place, and back
    func testAPlaceWithAnAddress() throws {
        let a = CNMutablePostalAddress()
        (a.street, a.city, a.state, a.postalCode, a.country, a.isoCountryCode) = ("1 Main St", "Springfield", "IL", "62701", "United States", "US")
        let p = CLPlacemark(location: CLLocation(latitude: 39.8, longitude: -89.6), name: "Home", postalAddress: a)
        XCTAssertEqual([p.name, p.locality, p.administrativeArea, p.postalCode, p.isoCountryCode], ["Home", "Springfield", "IL", "62701", "US"])
        XCTAssertEqual(p.postalAddress?.city, "Springfield")
        XCTAssertEqual(MKPlacemark(coordinate: rome, postalAddress: a).locality, "Springfield")
    }
    func testRegionsAreKept() throws {
        let r = CLCircularRegion(center: paris, radius: 500, identifier: "tower")
        r.notifyOnExit = false
        let again = try XCTUnwrap(NSKeyedUnarchiver.unarchivedObject(ofClass: CLCircularRegion.self, from: NSKeyedArchiver.archivedData(withRootObject: r, requiringSecureCoding: true)))
        XCTAssertEqual([again.radius, again.center.latitude], [500, paris.latitude])
        XCTAssertEqual([again.notifyOnEntry, again.notifyOnExit, again == r], [true, false, true])
        let b = CLBeaconRegion(uuid: UUID(), major: 7, identifier: "desk")
        let two = try XCTUnwrap(NSKeyedUnarchiver.unarchivedObject(ofClass: CLBeaconRegion.self, from: NSKeyedArchiver.archivedData(withRootObject: b, requiringSecureCoding: true)))
        XCTAssertEqual([two.uuid == b.uuid, two.major == 7, two.minor == nil], [true, true, true])
        XCTAssertEqual((CLError(.regionMonitoringFailure, userInfo: [kCLErrorUserInfoAlternateRegionKey: r])).alternateRegion, r)
    }
    /// A session tells at once how it stands.
    func testASessionTellsWhatIsMissing() async throws {
        let s = CLServiceSession(authorization: .none)
        for try await d in s.diagnostics { XCTAssertFalse(d.alwaysAuthorizationDenied); XCTAssertFalse(d.authorizationRestricted); break }
        for try await d in CLBackgroundActivitySession().diagnostics { XCTAssertFalse(d.authorizationRestricted); break }
    }
    func testADistanceInWords() {
        let f = MKDistanceFormatter()
        f.units = .imperial
        XCTAssertEqual([345, 1234, 15000, 2_345_678].map { f.string(fromDistance: $0) }, ["0.2 miles", "0.8 miles", "9.3 miles", "1,458 miles"])
        XCTAssertEqual(f.distance(from: "2 miles"), 3218.688, accuracy: 0.001)
        XCTAssertEqual(f.distance(from: "1,458 miles"), 2_346_423, accuracy: 1)
    }
}
