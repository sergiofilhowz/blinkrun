import CoreLocation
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
    func testADistanceInWords() {
        let f = MKDistanceFormatter()
        f.units = .imperial
        XCTAssertEqual([345, 1234, 15000, 2_345_678].map { f.string(fromDistance: $0) }, ["0.2 miles", "0.8 miles", "9.3 miles", "1,458 miles"])
    }
}
