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
    func testTheMapShowsTheRegionAndWhatIsInIt() {
        let map = MKMapView(frame: CGRect(x: 0, y: 0, width: 400, height: 400))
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
}
