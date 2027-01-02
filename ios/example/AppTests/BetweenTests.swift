import UIKit
import XCTest

/// A collection whose layout a finger turns into another. The numbers are those of Apple's simulator.
@MainActor final class BetweenTests: XCTestCase {
    private final class Items: NSObject, UICollectionViewDataSource {
        var count = 60
        func collectionView(_ c: UICollectionView, numberOfItemsInSection: Int) -> Int { count }
        func collectionView(_ c: UICollectionView, cellForItemAt i: IndexPath) -> UICollectionViewCell { c.dequeueReusableCell(withReuseIdentifier: "c", for: i) }
    }
    private let source = Items()
    private var window: UIWindow!
    private func flow(_ w: CGFloat, _ h: CGFloat, _ gap: CGFloat) -> UICollectionViewFlowLayout { let l = UICollectionViewFlowLayout(); l.itemSize = CGSize(width: w, height: h); (l.minimumLineSpacing, l.minimumInteritemSpacing) = (gap, gap); return l }
    private func collection(_ n: Int = 60) -> UICollectionView {
        source.count = n
        let c = UICollectionView(frame: CGRect(x: 0, y: 100, width: 400, height: 500), collectionViewLayout: flow(60, 60, 10))
        c.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "c")
        c.dataSource = source
        window = UIWindow(windowScene: UIApplication.shared.connectedScenes.first as! UIWindowScene)
        window.rootViewController = UIViewController()
        window.makeKeyAndVisible()
        window.rootViewController!.view.addSubview(c)
        c.layoutIfNeeded()
        return c
    }
    override func tearDown() async throws { window?.isHidden = true }
    private func seen(_ c: UICollectionView) -> [String] { c.indexPathsForVisibleItems.sorted().map { i in let f = c.cellForItem(at: i)!.frame; return "\(i.item): " + [f.minX, f.minY, f.width, f.height].map { String(format: "%.2f", Double($0)) }.joined(separator: " ") } }

    func testEachIsAsFarAsTheFingerSays() {
        let c = collection(), old = c.collectionViewLayout, t = c.startInteractiveTransition(to: flow(180, 120, 20))
        XCTAssertTrue(c.collectionViewLayout === t && t.currentLayout === old)
        c.layoutIfNeeded()
        XCTAssertEqual([c.contentSize.height, c.contentOffset.y], [4180, 0])
        t.transitionProgress = 0.25
        c.layoutIfNeeded()
        // Item 17 was in the middle, and is there again at the end.
        XCTAssertEqual(c.contentOffset.y, 232.67, accuracy: 0.01)
        XCTAssertEqual(seen(c).count, 20)
        XCTAssertEqual(Array(seen(c).prefix(5)), ["8: 191.33 192.50 90.00 75.00", "9: 310.00 192.50 90.00 75.00", "10: 0.00 280.00 90.00 75.00", "11: 118.83 280.00 90.00 75.00", "12: 127.50 315.00 90.00 75.00"])
        t.transitionProgress = 0.9
        c.layoutIfNeeded()
        XCTAssertEqual(c.indexPathsForVisibleItems.map(\.item).sorted(), Array(12...21))
        t.transitionProgress = 1.2
        c.layoutIfNeeded()
        XCTAssertEqual(c.contentOffset.y, 930)
        XCTAssertEqual(seen(c).first, "12: 0.00 840.00 180.00 120.00")
    }
    func testLetGoItEndsByItselfOrGoesBack() async throws {
        for goes in [true, false] {
            let c = collection(), old = c.collectionViewLayout, new = flow(180, 120, 20)
            var said: [Bool] = []
            let t = c.startInteractiveTransition(to: new) { said = [$0, $1] }
            t.transitionProgress = 0.5
            c.layoutIfNeeded()
            if goes { c.finishInteractiveTransition() } else { c.cancelInteractiveTransition() }
            XCTAssertTrue(c.collectionViewLayout === t)
            for _ in 0..<100 where said.isEmpty { try await Task.sleep(for: .milliseconds(20)) }
            XCTAssertEqual(said, [true, goes])
            XCTAssertTrue(c.collectionViewLayout === (goes ? new : old))
            XCTAssertEqual([c.contentSize.height, c.contentOffset.y], goes ? [4180, 930] : [830, 0])
            window.isHidden = true
        }
    }
    func testAmongManyOnlyThoseSeenAreMade() {
        let c = collection(100_000)
        c.contentOffset.y = 500_000
        c.layoutIfNeeded()
        let t = c.startInteractiveTransition(to: flow(180, 120, 20))
        for p in [0.2, 0.5, 0.8] as [CGFloat] {
            t.transitionProgress = p
            c.layoutIfNeeded()
            let all = c.indexPathsForVisibleItems.map(\.item).sorted()
            XCTAssertGreaterThan(all.count, 8)
            XCTAssertLessThan(all.count, 40)
            XCTAssertEqual(all.last! - all.first! + 1, all.count)
        }
    }
}
