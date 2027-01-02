import UIKit
import XCTest

/// Controls dressed in pictures of an app's own, as they look and how much room they ask for. The numbers are Apple's.
@MainActor final class DressedTests: XCTestCase {
    /// Red at the left and green at the right, with a black line around.
    private func two(_ w: CGFloat, _ h: CGFloat, caps: CGFloat? = nil) -> UIImage {
        let i = UIGraphicsImageRenderer(size: CGSize(width: w, height: h)).image { c in
            UIColor.black.setFill(); c.fill(CGRect(x: 0, y: 0, width: w, height: h))
            UIColor.red.setFill(); c.fill(CGRect(x: 1, y: 1, width: w / 2 - 1, height: h - 2))
            UIColor.green.setFill(); c.fill(CGRect(x: w / 2, y: 1, width: w / 2 - 1, height: h - 2))
        }
        return caps.map { i.resizableImage(withCapInsets: UIEdgeInsets(top: $0, left: $0, bottom: $0, right: $0), resizingMode: .stretch) } ?? i
    }
    private func seen(_ v: UIView) -> Pixels {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 100))
        w.backgroundColor = .white
        w.addSubview(v)
        w.isHidden = false
        w.layoutIfNeeded()
        return Pixels(UIGraphicsImageRenderer(size: w.bounds.size).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) })
    }
    private func isRed(_ c: [UInt8]) -> Bool { c[0] > 200 && c[1] < 60 && c[2] < 60 }
    private func isGreen(_ c: [UInt8]) -> Bool { c[1] > 200 && c[0] < 60 && c[2] < 60 }
    private func isBlack(_ c: [UInt8]) -> Bool { c[0] < 40 && c[1] < 40 && c[2] < 40 }

    func testSegmentsShowTheirPicturesAndLeaveGapsForDividers() {
        let s = UISegmentedControl(items: ["", "", ""])
        s.selectedSegmentIndex = 1
        let usual = s.sizeThatFits(.zero)
        s.setBackgroundImage(two(20, 24, caps: 4), for: .normal, barMetrics: .default)
        XCTAssertEqual(s.sizeThatFits(.zero).height, 24)
        XCTAssertEqual(s.intrinsicContentSize.height, 24)
        s.setDividerImage(two(6, 20), forLeftSegmentState: .normal, rightSegmentState: .normal, barMetrics: .default)
        XCTAssertEqual(s.sizeThatFits(.zero).width, usual.width + 12)
        s.frame = CGRect(x: 0, y: 0, width: 300, height: 24)
        let p = seen(s)
        // 96 each, with 6 between; the line around is only at both ends of the whole.
        XCTAssert(isBlack(p.at(0, 12)) && isRed(p.at(20, 12)) && isGreen(p.at(90, 12)) && isGreen(p.at(95, 12)))
        XCTAssertEqual(p.at(99, 12).prefix(3).map(Int.init), [255, 255, 255])
        XCTAssert(isRed(p.at(103, 12)) && isGreen(p.at(197, 12)) && isRed(p.at(205, 12)) && isBlack(p.at(299, 12)))
    }
    func testAProgressBarIsAsHighAsItWasUnderItsPictures() {
        let b = UIProgressView(progressViewStyle: .default)
        (b.progress, b.trackImage, b.progressImage, b.frame) = (0.5, two(20, 20, caps: 4), two(20, 20), CGRect(x: 0, y: 20, width: 200, height: 4))
        XCTAssertEqual(b.intrinsicContentSize.height, 4)
        let p = seen(b)
        XCTAssert(isRed(p.at(20, 22)) && isGreen(p.at(80, 22)) && isGreen(p.at(150, 22)) && isBlack(p.at(199, 22)))
        b.progressTintColor = .blue
        XCTAssertNil(b.progressImage)
    }
    func testASliderWithATrackOfPicturesHasARoundThumb() {
        let s = UISlider(frame: CGRect(x: 0, y: 30, width: 300, height: 40))
        s.value = 0.5
        XCTAssertEqual(s.sizeThatFits(.zero).height, 34)
        s.setMinimumTrackImage(two(20, 20), for: .normal)
        XCTAssertEqual(s.trackRect(forBounds: s.bounds), CGRect(x: 3, y: 18, width: 294, height: 4))
        XCTAssertEqual(s.sizeThatFits(.zero).height, 33)
        let p = seen(s)
        XCTAssert(isRed(p.at(100, 50)))
        XCTAssertEqual(p.at(150, 39).prefix(3).map(Int.init), [255, 255, 255])
        XCTAssertFalse(isRed(p.at(170, 50)) || isGreen(p.at(170, 50)))
        s.setMaximumTrackImage(two(10, 16), for: .normal)
        XCTAssertEqual(s.trackRect(forBounds: s.bounds).height, 20)
    }
    func testDotsOfPagesMayBePicturesAndSayHowFarOneIs() {
        let c = UIPageControl()
        (c.numberOfPages, c.currentPage) = (5, 1)
        let usual = c.intrinsicContentSize
        XCTAssertEqual(usual.width, 5 * (usual.height - 8) + 20, accuracy: 0.01)
        c.progress = UIPageControlProgress()
        XCTAssertEqual(c.intrinsicContentSize.width, usual.width + usual.height - 8, accuracy: 0.01)
        c.progress = nil
        c.preferredIndicatorImage = two(20, 20)
        XCTAssertEqual(c.intrinsicContentSize, CGSize(width: 160, height: 36))
        (c.pageIndicatorTintColor, c.currentPageIndicatorTintColor, c.frame) = (.red, .green, CGRect(x: 0, y: 0, width: 160, height: 36))
        let p = seen(c)
        XCTAssert(isRed(p.at(24, 18)) && isGreen(p.at(52, 18)) && isRed(p.at(80, 18)))
    }
    func testAStepperKeepsPicturesAndDoesNotShowThem() {
        let a = UIStepper(), b = UIStepper(), i = two(16, 16)
        b.setIncrementImage(i, for: .normal)
        b.setBackgroundImage(i, for: .normal)
        XCTAssert(b.incrementImage(for: .normal) === i)
        XCTAssertEqual(a.intrinsicContentSize, b.intrinsicContentSize)
        XCTAssertEqual(seen(a).at(70, 16), seen(b).at(70, 16))
    }
    /// A background's picture lies as its mode says, its view stands behind the words, and its effect is made of what is below.
    func testWhatABackgroundIsMadeOf() {
        func button(_ f: (inout UIBackgroundConfiguration) -> Void) -> UIButton {
            var c = UIButton.Configuration.plain()
            f(&c.background)
            let b = UIButton(configuration: c)
            b.frame = CGRect(x: 0, y: 0, width: 200, height: 100)
            return b
        }
        let middle = seen(button { $0.image = two(20, 20); $0.imageContentMode = .center; $0.cornerRadius = 0 })
        XCTAssert(isRed(middle.at(95, 50)) && isGreen(middle.at(105, 50)))
        XCTAssertEqual(middle.at(60, 50).prefix(3).map(Int.init), [255, 255, 255])
        let own = UIView()
        own.backgroundColor = UIColor(red: 1, green: 0, blue: 0, alpha: 1)
        let b = button { $0.customView = own; $0.backgroundInsets = NSDirectionalEdgeInsets(top: 10, leading: 30, bottom: 10, trailing: 0) }, p = seen(b)
        XCTAssert(isRed(p.at(40, 50)) && !isRed(p.at(20, 50)) && !isRed(p.at(100, 5)))
        b.configuration?.background.customView = nil
        b.layoutIfNeeded()
        XCTAssertNil(own.window)
        let c = UICollectionViewListCell(frame: CGRect(x: 0, y: 0, width: 200, height: 100)), ground = UIView(frame: c.frame)
        ground.backgroundColor = UIColor(red: 1, green: 0, blue: 0, alpha: 1)
        var g = UIBackgroundConfiguration.clear()
        g.visualEffect = UIBlurEffect(style: .systemThinMaterialLight)
        g.backgroundInsets.leading = 50
        c.backgroundConfiguration = g
        ground.addSubview(c)
        let q = seen(ground)
        XCTAssert(isRed(q.at(20, 50)))
        XCTAssertGreaterThan(q.at(120, 50)[1], 100)
    }
    /// The lines of a table in a colour of the app's, or made of what is below them
    func testATablesLinesAreAsItSays() {
        final class Rows: NSObject, UITableViewDataSource {
            func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 2 }
            func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { UITableViewCell(style: .default, reuseIdentifier: nil) }
        }
        let rows = Rows(), t = UITableView(frame: CGRect(x: 0, y: 0, width: 300, height: 100))
        (t.dataSource, t.rowHeight, t.separatorInset) = (rows, 40, .zero)
        t.separatorColor = UIColor(red: 1, green: 0, blue: 0, alpha: 1)
        XCTAssert(isRed(seen(t).at(150, 39.8)))
        t.separatorColor = UIColor(red: 0, green: 1, blue: 0, alpha: 1)
        XCTAssert(isGreen(seen(t).at(150, 39.8)))
        t.separatorEffect = UIBlurEffect(style: .systemMaterialDark)
        XCTAssertLessThan(seen(t).at(150, 39.8)[1], 200)
    }
}
