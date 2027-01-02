import RoomPlan
import Charts
import Spatial
import XCTest

@MainActor final class SpaceTests: XCTestCase {
    func testPlacesAndWays() {
        let a = Point3D(x: 1, y: 2, z: 3), b = Point3D(x: 1, y: 2, z: 7)
        XCTAssertEqual(a.distance(to: b), 4)
        XCTAssertEqual(b - a, Vector3D(x: 0, y: 0, z: 4))
        XCTAssertEqual(Vector3D(x: 3, y: 4, z: 0).length, 5)
        XCTAssertEqual(Vector3D(x: 1, y: 0, z: 0).cross(Vector3D(x: 0, y: 1, z: 0)), Vector3D(x: 0, y: 0, z: 1))
        XCTAssertEqual(Vector3D(x: 1, y: 0, z: 0).angle(to: Vector3D(x: 0, y: 2, z: 0)).degrees, 90, accuracy: 1e-9)
    }
    func testBoxes() {
        let r = Rect3D(origin: Point3D(x: 0, y: 0, z: 0), size: Size3D(width: 2, height: 2, depth: 2)), q = Rect3D(center: Point3D(x: 2, y: 2, z: 2), size: Size3D(width: 2, height: 2, depth: 2))
        XCTAssertEqual(r.intersection(q), Rect3D(x: 1, y: 1, z: 1, width: 1, height: 1, depth: 1))
        XCTAssertEqual(r.union(q).size, Size3D(width: 3, height: 3, depth: 3))
        XCTAssertTrue(r.contains(point: Point3D(x: 1, y: 1, z: 1)))
        XCTAssertTrue(Ray3D(origin: Point3D(x: 1, y: 1, z: 9), direction: Vector3D(x: 0, y: 0, z: -1)).intersects(r))
        XCTAssertFalse(Ray3D(origin: Point3D(x: 1, y: 1, z: 9), direction: Vector3D(x: 0, y: 0, z: 1)).intersects(r))
    }
    func testTurns() {
        let quarter = Rotation3D(angle: .degrees(90), axis: .z), p = Point3D(x: 1, y: 0, z: 0)
        XCTAssertTrue(p.rotated(by: quarter).isApproximatelyEqual(to: Point3D(x: 0, y: 1, z: 0)))
        XCTAssertEqual((quarter * quarter).angle.degrees, 180, accuracy: 1e-6)
        let pose = Pose3D(position: Point3D(x: 1, y: 2, z: 3), rotation: quarter)
        XCTAssertTrue((pose * pose.inverse).isApproximatelyEqual(to: .identity))
        XCTAssertTrue(p.applying(pose).isApproximatelyEqual(to: Point3D(x: 1, y: 3, z: 3)))
        XCTAssertTrue(p.applying(pose).unapplying(pose).isApproximatelyEqual(to: p))
        let t = AffineTransform3D(scale: Size3D(width: 2, height: 2, depth: 2), rotation: quarter, translation: Vector3D(x: 5, y: 0, z: 0))
        XCTAssertTrue(p.applying(t).isApproximatelyEqual(to: Point3D(x: 5, y: 2, z: 0)))
        XCTAssertEqual(t.scale.width, 2, accuracy: 1e-9)
        XCTAssertEqual(t.inverse.map { p.applying(t).applying($0).isApproximatelyEqual(to: p) }, true)
    }
    func testASimulatorMeasuresNoRoom() { XCTAssertFalse(RoomCaptureSession.isSupported) }
    func testFromWhereAChartWithDepthIsSeen() {
        var p = Chart3DPose(azimuth: .degrees(30), inclination: .degrees(10))
        p.azimuth = Angle2D(degrees: 45)
        XCTAssertEqual(p.azimuth.degrees, 45, accuracy: 1e-9)
        XCTAssertEqual(p, Chart3DPose(azimuth: .degrees(45), inclination: .degrees(10)))
        XCTAssertNotEqual(Chart3DPose.front, .back)
    }
}
