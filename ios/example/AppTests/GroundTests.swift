import UIKit
import XCTest

/// Grounds that a configuration says, and their shadows. The numbers are those of Apple's simulator.
@MainActor final class GroundTests: XCTestCase {
    private func grey(_ g: UIBackgroundConfiguration, _ at: [(Double, Double)]) -> [Double] {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 200)), v = UITableViewCell(style: .default, reuseIdentifier: nil)
        w.backgroundColor = .white
        v.frame = CGRect(x: 50, y: 60, width: 150, height: 60)
        v.backgroundConfiguration = g
        w.addSubview(v)
        w.isHidden = false
        w.layoutIfNeeded()
        defer { w.isHidden = true }
        let p = Pixels(UIGraphicsImageRenderer(size: w.bounds.size, format: .init(for: UITraitCollection(displayScale: 1))).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) })
        return at.map { Double(p.at($0.0, $0.1)[0]) }
    }
    func testAShadowIsSeenOnceItHasAnOpacity() {
        var g = UIBackgroundConfiguration.clear()
        XCTAssertEqual(g.shadowProperties.opacity, 0)
        XCTAssertEqual(g.shadowProperties.resolvedColor(), .black)
        let same = g
        XCTAssertEqual(grey(g, [(125, 125), (125, 90)]), [255, 255])
        (g.shadowProperties.opacity, g.shadowProperties.radius, g.shadowProperties.offset) = (0.5, 10, CGSize(width: 0, height: 8))
        XCTAssertNotEqual(g, same)
        // It is around the shape only: a ground without a colour stays clear.
        for (got, want) in zip(grey(g, [(125, 120), (125, 132), (125, 140), (125, 52), (125, 90)]), [158, 213, 241, 247, 255] as [Double]) { XCTAssertEqual(got, want, accuracy: 5) }
    }
}
