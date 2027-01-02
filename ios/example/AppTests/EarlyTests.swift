import XCTest
@_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore

/// What an app does before anything of it has been seen.
@MainActor final class EarlyTests: XCTestCase {
    private final class Many: NSObject, UITableViewDataSource, UICollectionViewDataSource {
        let n: Int
        init(_ n: Int) { self.n = n }
        func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { n }
        func tableView(_ t: UITableView, cellForRowAt p: IndexPath) -> UITableViewCell { UITableViewCell() }
        func collectionView(_ c: UICollectionView, numberOfItemsInSection s: Int) -> Int { n }
        func collectionView(_ c: UICollectionView, cellForItemAt p: IndexPath) -> UICollectionViewCell { c.dequeueReusableCell(withReuseIdentifier: "c", for: p) }
    }
    private func shown(_ c: UIViewController, _ list: UIScrollView) -> CGFloat {
        let w = UIWindow.ofThePhone()
        w.rootViewController = UINavigationController(rootViewController: c)
        list.contentOffset.y = 310
        w.isHidden = false
        w.layoutIfNeeded()
        return list.contentOffset.y
    }
    /// A list that was scrolled before it was laid out stays there; one with little in it begins at its top.
    func testAListScrolledBeforeItIsSeen() {
        for (n, y) in [(80, 310), (2, -116)] as [(Int, CGFloat)] {
            let many = Many(n), t = UITableViewController(style: .plain), c = UICollectionViewController(collectionViewLayout: UICollectionViewFlowLayout())
            t.tableView.dataSource = many
            XCTAssertEqual(shown(t, t.tableView), y)
            c.collectionView.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "c")
            (c.collectionView.dataSource, c.collectionView.alwaysBounceVertical) = (many, true)
            XCTAssertEqual(shown(c, c.collectionView), y)
        }
    }
    /// What is smaller than its room and stands at an end of it is past the end of the other: the bars beside it are shorter by that.
    func testBarsBesideWhatIsSmallerThanItsRoom() {
        let w = UIWindow.ofThePhone(), v = UIScrollView(frame: CGRect(x: 20, y: 100, width: 200, height: 140))
        w.rootViewController = UIViewController(); w.rootViewController!.view.addSubview(v); w.isHidden = false
        v.addSubview(UIView(frame: CGRect(x: 0, y: 0, width: 60, height: 40))); v.contentSize = CGSize(width: 60, height: 40)
        for (p, long) in [(CGPoint(x: 0, y: 0), [34, 54]), (CGPoint(x: 1, y: 1), [134, 194])] as [(CGPoint, [CGFloat])] {
            v.contentAlignmentPoint = p
            w.layoutIfNeeded()
            let all = Asked.tree(), bars = all.indices.filter { all[$0].label.contains("scroll bar") }.prefix(2).map { all[$0 + 1].frame }
            XCTAssertEqual(bars.map { max($0.width, $0.height) }, long)
        }
    }

    // MARK: What moves, and who sees it

    private func film() -> (UIWindow, CALayer) {
        let w = UIWindow.ofThePhone(), l = CALayer()
        w.rootViewController = UIViewController()
        l.frame = CGRect(x: 20, y: 100, width: 40, height: 40)
        w.rootViewController!.view.layer.addSublayer(l)
        w.isHidden = false
        return (w, l)
    }
    private func move(_ long: Double = 0.2) -> CABasicAnimation { let a = CABasicAnimation(keyPath: "position.x"); (a.fromValue, a.toValue, a.duration) = (40, 240, long); return a }
    private final class Ear: NSObject, CAAnimationDelegate {
        var said: [String] = []
        func animationDidStart(_ a: CAAnimation) { said.append("starts") }
        func animationDidStop(_ a: CAAnimation, finished f: Bool) { said.append("stops \(f)") }
    }
    /// A presentation is that of a picture: there is none before the first, and the last one is kept by what has left.
    func testAPresentationIsThatOfAPicture() async throws {
        let (w, l) = film()
        XCTAssertNil(l.presentation())
        await until { l.presentation() != nil }
        XCTAssertEqual(l.presentation()?.position.x, 40)
        l.add(move(), forKey: "x")
        XCTAssertEqual(l.presentation()?.position.x, 40)
        l.removeFromSuperlayer()
        XCTAssertNotNil(l.presentation())
        w.isHidden = true
    }
    /// One that is taken away before it was seen has begun and hasn't ended; that is told with the next picture, and not at once.
    func testWhatIsTakenAwayIsToldLater() async throws {
        let (w, l) = film(), ear = Ear(), a = move()
        await until { l.presentation() != nil }
        a.delegate = ear
        l.add(a, forKey: "x")
        l.removeAnimation(forKey: "x")
        XCTAssertEqual(ear.said, [])
        await until { ear.said.count == 2 }
        XCTAssertEqual(ear.said, ["starts", "stops false"])
        w.isHidden = true
    }
    /// A window that is hidden goes on moving what is in it.
    func testItGoesOnInAHiddenWindow() async throws {
        let (w, l) = film(), ear = Ear(), a = move()
        await until { l.presentation() != nil }
        a.delegate = ear
        l.add(a, forKey: "x")
        await until { ear.said == ["starts"] }
        w.isHidden = true
        await until { ear.said.count == 2 }
        XCTAssertEqual(ear.said, ["starts", "stops true"])
    }
    /// What stays when it is over is told of once when its layer leaves, and keeps its name.
    func testWhatStaysIsToldOnceAsItLeaves() async throws {
        let (w, l) = film(), ear = Ear(), a = move(5)
        await until { l.presentation() != nil }
        (a.delegate, a.isRemovedOnCompletion, a.fillMode) = (ear, false, .forwards)
        l.add(a, forKey: "x")
        await until { ear.said == ["starts"] }
        l.removeFromSuperlayer()
        await until { ear.said.count == 2 }
        XCTAssertEqual(ear.said, ["starts", "stops false"])
        XCTAssertEqual(l.animationKeys(), ["x"])
        w.isHidden = true
    }
    /// An animator that is held when its views leave is at its end.
    func testAHeldAnimatorEndsWithItsViews() async throws {
        let (w, _) = film(), v = UIView(frame: CGRect(x: 0, y: 200, width: 40, height: 40)), a = UIViewPropertyAnimator(duration: 5, curve: .linear) { v.alpha = 0 }
        var ends: [UIViewAnimatingPosition] = []
        v.alpha = 1
        w.rootViewController!.view.addSubview(v)
        await until { v.layer.presentation() != nil }
        a.addAnimations { v.alpha = 0.2 }
        a.addCompletion { ends.append($0) }
        a.startAnimation()
        a.pauseAnimation()
        try await Task.sleep(for: .milliseconds(50))
        v.removeFromSuperview()
        await until { !ends.isEmpty }
        XCTAssertEqual(ends, [.end])
        w.isHidden = true
    }
}
