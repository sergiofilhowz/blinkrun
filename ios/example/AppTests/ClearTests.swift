import UIKit
import XCTest

/// What is kept clear at the edges of a screen, as it falls on views, on what scrolls, and on rows. The numbers are those of Apple's simulator.
@MainActor final class ClearTests: XCTestCase {
    private var window: UIWindow!
    private var page: UIView { window.rootViewController!.view }
    override func setUp() async throws {
        window = UIWindow(windowScene: UIApplication.shared.connectedScenes.first as! UIWindowScene)
        window.rootViewController = UIViewController()
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
    }
    override func tearDown() async throws { window.isHidden = true }
    private final class Rows: NSObject, UITableViewDataSource {
        func tableView(_ t: UITableView, numberOfRowsInSection: Int) -> Int { 30 }
        func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell {
            let c = t.dequeueReusableCell(withIdentifier: "c") ?? UITableViewCell(style: .default, reuseIdentifier: "c")
            if i.row % 3 == 2 { c.contentConfiguration = nil; c.textLabel?.text = "Old" } else { var g = UIListContentConfiguration.cell(); g.text = "New"; if i.row % 3 == 1 { g.secondaryText = "More"; g.directionalLayoutMargins.top = 30 }; c.contentConfiguration = g }
            return c
        }
    }
    private let source = Rows()
    private func table(_ b: UIScrollView.ContentInsetAdjustmentBehavior, _ s: UITableView.Style = .plain) -> UITableView {
        let t = UITableView(frame: page.bounds, style: s)
        (t.contentInsetAdjustmentBehavior, t.dataSource) = (b, source)
        page.addSubview(t)
        t.layoutIfNeeded()
        return t
    }
    private func row(_ t: UITableView, _ n: Int) -> [CGFloat] { let c = t.cellForRow(at: IndexPath(row: n, section: 0))!; return [c.frame.minY - t.contentOffset.y, c.frame.height, c.safeAreaInsets.top, c.safeAreaInsets.bottom].map { ($0 * 100).rounded() / 100 } }

    func testNoMoreFallsOnAViewThanOnWhoItIsIn() {
        let inner = UIView(frame: CGRect(x: 0, y: -40, width: 100, height: 60)), none = UIView(frame: CGRect(x: 0, y: 200, width: 100, height: 100)), low = UIView(frame: CGRect(x: 0, y: -150, width: 100, height: 50))
        for v in [inner, none] { page.addSubview(v) }
        none.addSubview(low)
        XCTAssertEqual(inner.safeAreaInsets.top, 62)
        XCTAssertEqual(low.safeAreaInsets, .zero)
    }
    func testWhatScrollsHasMadeRoomForWhatIsInIt() {
        let s = UIScrollView(frame: page.bounds), v = UIView(frame: CGRect(x: 0, y: 0, width: 402, height: 100))
        s.contentSize = CGSize(width: 402, height: 2000)
        s.addSubview(v)
        page.addSubview(s)
        s.layoutIfNeeded()
        XCTAssertEqual(v.safeAreaInsets, .zero)
        s.contentInsetAdjustmentBehavior = .never
        s.contentOffset.y = 0
        s.layoutIfNeeded()
        XCTAssertEqual(v.safeAreaInsets.top, 62)
    }
    func testTheWordsOfAListKeepClear() {
        for (y, high, top) in [(0.0, 112.33, 77.0), (30, 82.33, 47), (50, 62.33, 27), (100, 52, 15)] {
            var g = UIListContentConfiguration.cell()
            g.text = "Words"
            let v = UIListContentView(configuration: g)
            page.addSubview(v)
            v.frame = CGRect(x: 20, y: y, width: 200, height: 100)
            v.layoutIfNeeded()
            XCTAssertEqual(v.sizeThatFits(CGSize(width: 200, height: 0)).height, high, accuracy: 0.01)
            XCTAssertEqual(v.layoutMargins.top, top)
            v.removeFromSuperview()
        }
    }
    func testRowsUnderTheEdgesAreHigher() {
        let t = table(.never)
        XCTAssertEqual(row(t, 0), [0, 113.33, 62, 0])
        XCTAssertEqual(row(t, 2), [201.67, 52, 0, 0])
        XCTAssertEqual(row(t, 12), [833.67, 85.33, 0, 34])
        t.contentOffset.y = 75
        t.layoutIfNeeded()
        // Measured again as it gets there, and where it begins stays; the one below was measured before that one pushed it.
        XCTAssertEqual(row(t, 1), [38.33, 112, 23.67, 0])
        XCTAssertEqual(row(t, 12), [782.33, 55.33, 0, 0])
        t.contentOffset.y = 160
        t.layoutIfNeeded()
        XCTAssertEqual(row(t, 1), [-46.67, 150.33, 62, 0])
        XCTAssertEqual(t.contentOffset.y, 160)
        // All is asked again, and nothing jumps.
        t.reloadData()
        t.layoutIfNeeded()
        XCTAssertEqual(row(t, 2)[0], 103.67)
    }
    func testRowsOfATableThatMakesRoomAreNot() {
        let t = table(.automatic)
        XCTAssertEqual(row(t, 0), [62, 53, 0, 0])
        t.contentOffset.y = 40
        t.layoutIfNeeded()
        XCTAssertEqual(row(t, 1), [13, 88.33, 0, 0])
    }
    func testARowOnACardKeepsWhatItHadAtFirst() {
        let t = table(.never, .insetGrouped)
        XCTAssertEqual(row(t, 0), [35, 78.33, 27, 0])
        t.contentOffset.y = 75
        t.layoutIfNeeded()
        XCTAssertEqual(row(t, 0), [-40, 78.33, 27, 0])
    }
}
