import QuartzCore
@_spi(Fingers) @_spi(Modules) import UIKit
import XCTest
@testable import App

/// A layer that is drawn in parts: which are asked for, how sharp, and where.
@MainActor final class TileTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone(); window.backgroundColor = .white; window.rootViewController = UIViewController(); window.makeKeyAndVisible() }
    override func tearDown() async throws { window.isHidden = true }
    private final class Tiles: UIView {
        override class var layerClass: AnyClass { CATiledLayer.self }
        nonisolated(unsafe) var all: [String] = [], onMain = false
        override nonisolated func draw(_ r: CGRect) {
            let k = UIGraphicsGetCurrentContext()!.ctm.a
            all.append("\(Int(r.minX)) \(Int(r.minY)) \(Int(r.width)) \(Int(r.height)) @\(k)"); if Thread.isMainThread { onMain = true }
            (r.minX < 50 ? UIColor.red : .blue).setFill(); UIRectFill(r)
        }
    }
    private func make(levels: Int = 3, bias: Int = 1) -> (UIScrollView, Tiles) {
        let s = UIScrollView(frame: CGRect(x: 0, y: 100, width: 200, height: 300)), t = Tiles(frame: CGRect(x: 0, y: 0, width: 800, height: 900)), l = t.layer as! CATiledLayer
        (l.tileSize, l.levelsOfDetail, l.levelsOfDetailBias) = (CGSize(width: 300, height: 450), levels, bias)
        s.contentSize = t.bounds.size; s.addSubview(t); window.rootViewController!.view.addSubview(s)
        return (s, t)
    }
    /// Only what can be seen is drawn, once, and not on the main thread; what comes into sight is drawn then.
    func testWhatIsSeenIsDrawn() async throws {
        let (s, t) = make()
        await until { t.all.count >= 4 }; try await Task.sleep(nanoseconds: 400_000_000)
        XCTAssertEqual(t.all.sorted(), ["0 0 100 150 @3.0", "0 150 100 150 @3.0", "100 0 100 150 @3.0", "100 150 100 150 @3.0"]); XCTAssertFalse(t.onMain)
        let p = Pixels(UIGraphicsImageRenderer(bounds: window.bounds).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) })
        XCTAssertEqual([p.at(50, 200), p.at(150, 200)], [[255, 0, 0, 255], [0, 0, 255, 255]])
        t.all = []; s.contentOffset = CGPoint(x: 100, y: 0)
        await until { t.all.count >= 2 }; XCTAssertEqual(t.all.sorted(), ["200 0 100 150 @3.0", "200 150 100 150 @3.0"])
    }
    /// Smaller it is drawn in parts of more of it, half as sharp; only as far as there are levels.
    func testHowSharpItIs() async throws {
        let (_, t) = make(); await until { t.all.count >= 4 }
        t.all = []; t.transform = CGAffineTransform(scaleX: 0.5, y: 0.5); await until { !t.all.isEmpty }; try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertTrue(t.all.allSatisfy { $0.hasSuffix(" 200 300 @1.5") }, "\(t.all)")
        t.all = []; t.transform = CGAffineTransform(scaleX: 0.25, y: 0.25); try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertTrue(t.all.allSatisfy { $0.hasSuffix(" 200 300 @1.5") }, "\(t.all)")
    }
    func testAPartIsDrawnAnew() async throws {
        let (_, t) = make(); await until { t.all.count >= 4 }; try await Task.sleep(nanoseconds: 50_000_000)
        t.all = []; t.setNeedsDisplay(CGRect(x: 10, y: 10, width: 20, height: 20)); await until { !t.all.isEmpty }; try await Task.sleep(nanoseconds: 50_000_000)
        XCTAssertEqual(t.all, ["0 0 100 150 @3.0"])
        t.all = []; t.setNeedsDisplay(); await until { t.all.count >= 4 }; XCTAssertEqual(t.all.count, 4)
    }
}
