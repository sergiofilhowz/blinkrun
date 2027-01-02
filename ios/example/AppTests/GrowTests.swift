import UIKit
import XCTest

/// What grows with the size of the text besides the words: rows, the room around them, controls. The numbers are those of Apple's simulator (iOS 27.2).
@MainActor final class GrowTests: XCTestCase {
    private final class Rows: NSObject, UITableViewDataSource {
        let all: [() -> UITableViewCell]
        init(_ a: [() -> UITableViewCell]) { all = a }
        func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { all.count }
        func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { all[i.row]() }
        func tableView(_ t: UITableView, titleForHeaderInSection s: Int) -> String? { "A header" }
    }
    private func old(_ s: UITableViewCell.CellStyle, _ words: String = "Words") -> UITableViewCell { let c = UITableViewCell(style: s, reuseIdentifier: nil); c.textLabel?.text = words; c.detailTextLabel?.text = "More"; return c }
    private func new(_ g: UIListContentConfiguration, _ picture: UIImage? = nil) -> UITableViewCell { var g = g; (g.text, g.secondaryText, g.image) = ("Words", "More", picture); let c = UITableViewCell(); c.contentConfiguration = g; return c }
    private func table(_ size: UIContentSizeCategory, _ all: [() -> UITableViewCell]) -> (UITableView, Rows) {
        let w = UIWindow.ofThePhone(), t = UITableView(frame: CGRect(x: 0, y: 0, width: 402, height: 3000), style: .insetGrouped), s = Rows(all)
        t.contentInsetAdjustmentBehavior = .never
        t.dataSource = s
        t.traitOverrides.preferredContentSizeCategory = size
        w.addSubview(t)
        t.layoutIfNeeded()
        return (t, s)
    }
    private func heights(_ size: UIContentSizeCategory, _ all: [() -> UITableViewCell]) -> [CGFloat] { let (t, s) = table(size, all); return withExtendedLifetime(s) { all.indices.map { (t.rectForRow(at: IndexPath(row: $0, section: 0)).height * 3).rounded() / 3 } } }

    func testRows() {
        let all = [{ self.old(.default) }, { self.old(.subtitle) }, { self.old(.value2) }, { self.new(.cell()) }, { self.new(.valueCell()) }]
        for (size, high) in [(UIContentSizeCategory.extraSmall, [49, 52, 49, 199 / 3.0, 50]), (.large, [52, 62, 52, 220 / 3.0, 53]), (.extraExtraExtraLarge, [59, 83, 59, 88, 60]), (.accessibilityExtraLarge, [96, 140, 80, 126, 131])] as [(UIContentSizeCategory, [CGFloat])] {
            for (a, b) in zip(heights(size, all), high) { XCTAssertEqual(a, b, accuracy: 0.01, "\(size.rawValue)") }
        }
    }
    /// A header that the table makes goes with the phone and not with the table.
    func testHeader() {
        let (t, s) = table(.accessibilityLarge, [{ self.old(.default) }])
        XCTAssertEqual(t.rectForHeader(inSection: 0).height, 166 / 3.0, accuracy: 0.01)
        XCTAssertEqual(t.headerView(forSection: 0)?.textLabel?.font.pointSize, 17)
        _ = s
    }
    /// Large words have a picture in their first line.
    func testPictureInLine() {
        let square = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 40)).image { $0.fill(CGRect(x: 0, y: 0, width: 40, height: 40)) }
        func parts(_ size: UIContentSizeCategory) -> (CGRect, CGRect) {
            let (t, s) = table(size, [{ self.new(.cell(), square) }]), v = t.cellForRow(at: IndexPath(row: 0, section: 0))!.contentView.superview!
            func all(_ v: UIView) -> [UIView] { v.subviews.flatMap { [$0] + all($0) } }
            _ = s
            let one = all(v)
            return (one.first { ($0 as? UIImageView)?.image != nil }!.frame, one.first { ($0 as? UILabel)?.text == "Words" }!.frame)
        }
        let (a, b) = parts(.large), (c, d) = parts(.accessibilityMedium)
        XCTAssertEqual(a.size, CGSize(width: 40, height: 40))
        XCTAssertEqual(b.minX, 76, accuracy: 0.01)
        XCTAssertEqual(c.size, CGSize(width: 22, height: 22))
        XCTAssertEqual(d.minX, 20, accuracy: 0.01)
        XCTAssertEqual(d.width, 347 / 3.0, accuracy: 0.4)
        XCTAssertEqual(c.midY, d.midY, accuracy: 0.5)
    }
    /// What stands at the ends of a cell in a list grows with the words, and with very large ones each takes what it needs.
    func testSignsOfAList() {
        func ends(_ size: UIContentSizeCategory, _ a: [UICellAccessory]) -> (CGRect, [CGRect]) {
            let w = UIWindow.ofThePhone(), c = UICollectionView(frame: w.bounds, collectionViewLayout: UICollectionViewCompositionalLayout.list(using: .init(appearance: .insetGrouped)))
            let r = UICollectionView.CellRegistration<UICollectionViewListCell, String> { c, _, n in var g = UIListContentConfiguration.cell(); g.text = n; c.contentConfiguration = g; c.accessories = a }
            let d = UICollectionViewDiffableDataSource<Int, String>(collectionView: c) { c, i, n in c.dequeueConfiguredReusableCell(using: r, for: i, item: n) }
            var s = NSDiffableDataSourceSnapshot<Int, String>(); s.appendSections([0]); s.appendItems(["Words"])
            c.traitOverrides.preferredContentSizeCategory = size
            w.addSubview(c)
            d.applySnapshotUsingReloadData(s)
            c.layoutIfNeeded()
            let cell = c.cellForItem(at: IndexPath(item: 0, section: 0))!
            cell.layoutIfNeeded()
            return (cell.contentView.frame, cell.subviews.filter { "\(type(of: $0))" == "CellSign" }.map(\.frame))
        }
        for (size, from, to, sign) in [(UIContentSizeCategory.extraSmall, 122 / 3.0, 338, CGSize(width: 64 / 3.0, height: 64 / 3.0)), (.large, 44, 336, CGSize(width: 77 / 3.0, height: 77 / 3.0)), (.extraExtraExtraLarge, 155 / 3.0, 991 / 3.0, CGSize(width: 104 / 3.0, height: 104 / 3.0)), (.accessibilityExtraLarge, 57, 949 / 3.0, CGSize(width: 37, height: 37))] as [(UIContentSizeCategory, CGFloat, CGFloat, CGSize)] {
            let (room, all) = ends(size, [.delete(displayed: .always), .disclosureIndicator()])
            XCTAssertEqual(room.minX, from, accuracy: 0.01, size.rawValue)
            XCTAssertEqual(room.maxX, to, accuracy: 0.01, size.rawValue)
            XCTAssertEqual(all.max { $0.width < $1.width }!.width, sign.width, accuracy: 0.01, size.rawValue)
        }
    }
    func testControls() {
        func size(_ v: UIView, _ c: UIContentSizeCategory) -> CGSize { v.traitOverrides.preferredContentSizeCategory = c; v.updateTraitsIfNeeded(); let s = v.intrinsicContentSize; return CGSize(width: (s.width * 3).rounded() / 3, height: (s.height * 3).rounded() / 3) }
        var g = UIButton.Configuration.filled()
        g.title = "Title"
        let b = UIButton(configuration: g), p = UIPageControl(), s = UISearchBar()
        p.numberOfPages = 4
        XCTAssertEqual(size(b, .large), CGSize(width: 57, height: 103 / 3.0))
        XCTAssertEqual(size(b, .accessibilityExtraExtraExtraLarge), CGSize(width: 140, height: 232 / 3.0))
        XCTAssertEqual(size(b, .extraSmall), CGSize(width: 157 / 3.0, height: 31))
        XCTAssertEqual(size(p, .large), CGSize(width: 272 / 3.0, height: 77 / 3.0))
        XCTAssertEqual(size(p, .extraExtraLarge), CGSize(width: 100, height: 28))
        XCTAssertEqual(size(s, .extraSmall).height, 58)
        XCTAssertEqual(size(s, .accessibilityLarge).height, 100)
    }
    /// What a slider says is part of as much as may be used.
    func testSlider() {
        let s = UISlider()
        s.value = 0.3
        s.trackConfiguration = UISlider.TrackConfiguration(enabledRange: 0.2...0.6, numberOfTicks: 3)
        XCTAssertEqual(s.accessibilityValue, "50%")
        XCTAssertEqual(s.intrinsicContentSize.height, 34)
    }
}
