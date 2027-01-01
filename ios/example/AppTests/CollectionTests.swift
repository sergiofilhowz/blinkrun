@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
import XCTest
@testable import App

private func said(_ v: CGFloat) -> String { let r = (v * 1000).rounded() / 1000; return r == r.rounded() ? "\(Int(r))" : "\(Double(r))" }
private func said(_ r: CGRect) -> String { [r.minX, r.minY, r.width, r.height].map { said($0) }.joined(separator: " ") }
private func said(_ s: CGSize) -> String { said(s.width) + " " + said(s.height) }
private func path(_ i: Int, _ s: Int = 0) -> IndexPath { IndexPath(item: i, section: s) }

private final class Square: UICollectionViewCell {
    static var made = 0
    let words = UILabel()
    override init(frame: CGRect) { super.init(frame: frame); Self.made += 1; contentView.addSubview(words) }
    required init?(coder: NSCoder) { nil }
}
/// So many items in each section, and what is told of them.
private class Items: NSObject, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    var counts: [Int], log: [String] = [], sizes: ((IndexPath) -> CGSize)?
    init(_ c: [Int]) { counts = c }
    func numberOfSections(in c: UICollectionView) -> Int { counts.count }
    func collectionView(_ c: UICollectionView, numberOfItemsInSection s: Int) -> Int { counts[s] }
    func collectionView(_ c: UICollectionView, cellForItemAt i: IndexPath) -> UICollectionViewCell { let one = c.dequeueReusableCell(withReuseIdentifier: "c", for: i) as! Square; one.words.text = "\(i.section).\(i.item)"; return one }
    func collectionView(_ c: UICollectionView, didSelectItemAt i: IndexPath) { log.append("select \(i.section).\(i.item)") }
    func collectionView(_ c: UICollectionView, didDeselectItemAt i: IndexPath) { log.append("deselect \(i.section).\(i.item)") }
}
private final class Acting: Items { func collectionView(_ c: UICollectionView, performPrimaryActionForItemAt i: IndexPath) { log.append("act \(i.section).\(i.item)") } }
private final class Sized: Items { func collectionView(_ c: UICollectionView, layout: UICollectionViewLayout, sizeForItemAt i: IndexPath) -> CGSize { sizes!(i) } }

/// Collections: where their cells are under each layout, which of them exist, and what changes and fingers do to them. The numbers are
/// those of an iPhone 17 with the same collections.
@MainActor final class CollectionTests: XCTestCase {
    private var window: UIWindow!, kept: [AnyObject] = []
    override func setUp() async throws {
        window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = UIViewController()
        window.makeKeyAndVisible()
        Square.made = 0
    }
    override func tearDown() async throws { window.isHidden = true; kept = []; Frame.stands = nil }
    private func show(_ l: UICollectionViewLayout, _ d: (UICollectionViewDataSource & UICollectionViewDelegate)? = nil) -> UICollectionView {
        let c = UICollectionView(frame: UIScreen.main.bounds, collectionViewLayout: l)
        c.register(Square.self, forCellWithReuseIdentifier: "c")
        (c.dataSource, c.delegate) = (d, d)
        window.rootViewController!.view.addSubview(c)
        c.layoutIfNeeded()
        return c
    }
    private func places(_ c: UICollectionView) -> [String] { c.indexPathsForVisibleItems.sorted().map { said(c.cellForItem(at: $0)!.frame) } }

    // MARK: Layouts
    func testAFlowOfItems() {
        let c = show(UICollectionViewFlowLayout(), Items([8]))
        XCTAssertEqual(places(c), ["0 0 50 50", "70.333 0 50 50", "140.667 0 50 50", "211.333 0 50 50", "281.667 0 50 50", "352 0 50 50", "0 60 50 50", "70.333 60 50 50"])
        XCTAssertEqual(said(c.contentSize), "402 110")
        let d = Sized([12])
        d.sizes = { CGSize(width: [60, 90, 33.3, 120, 75][$0.item % 5], height: [20, 50, 35, 44, 61][$0.item % 5]) }
        XCTAssertEqual(Array(places(show(UICollectionViewFlowLayout(), d)).prefix(6)), ["0 15 60 20", "93 0 90 50", "215.667 7.667 33.3 35", "282 3 120 44", "0 60 75 61", "123 80.667 60 20"])
    }
    func testGroupsInGroups() {
        let whole = NSCollectionLayoutDimension.fractionalWidth(1), high = NSCollectionLayoutDimension.fractionalHeight(1)
        func item(_ w: NSCollectionLayoutDimension, _ h: NSCollectionLayoutDimension) -> NSCollectionLayoutItem { NSCollectionLayoutItem(layoutSize: .init(widthDimension: w, heightDimension: h)) }
        let small = item(whole, .fractionalHeight(0.5)), side = NSCollectionLayoutGroup.vertical(layoutSize: .init(widthDimension: .fractionalWidth(0.3), heightDimension: high), subitems: [small, small])
        let group = NSCollectionLayoutGroup.horizontal(layoutSize: .init(widthDimension: whole, heightDimension: .fractionalHeight(0.25)), subitems: [item(.fractionalWidth(0.7), high), side])
        let c = show(UICollectionViewCompositionalLayout(section: NSCollectionLayoutSection(group: group)), Items([8]))
        XCTAssertEqual(places(c), ["0 0 281.333 218.333", "281.333 0 120.333 109", "281.333 109 120.333 109", "0 218.333 281.333 218.333", "281.333 218.333 120.333 109", "281.333 327.333 120.333 109", "0 436.667 281.333 218.333", "281.333 436.667 120.333 109"])
        XCTAssertEqual(said(c.contentSize), "402 655")
    }
    func testALayoutOfAnApps() {
        final class Stairs: UICollectionViewLayout {
            override var collectionViewContentSize: CGSize { CGSize(width: 402, height: CGFloat(collectionView!.numberOfItems(inSection: 0)) * 100) }
            override func layoutAttributesForItem(at i: IndexPath) -> UICollectionViewLayoutAttributes? { let a = UICollectionViewLayoutAttributes(forCellWith: i); a.frame = CGRect(x: i.item * 10, y: i.item * 100, width: 80, height: 90); a.alpha = 0.5; a.transform = CGAffineTransform(rotationAngle: 0.1); return a }
            override func layoutAttributesForElements(in r: CGRect) -> [UICollectionViewLayoutAttributes]? { (0..<collectionView!.numberOfItems(inSection: 0)).compactMap { layoutAttributesForItem(at: path($0)) }.filter { $0.frame.intersects(r) } }
        }
        let c = show(Stairs(), Items([30])), one = c.cellForItem(at: path(2))!
        XCTAssertEqual([one.center.x, one.center.y, one.alpha, one.transform.b], [60, 245, 0.5, CGFloat(sin(0.1))])
        XCTAssertEqual(c.visibleCells.count, 9)
        c.scrollToItem(at: path(20), at: .top, animated: false)
        c.layoutIfNeeded()
        XCTAssertNotNil(c.cellForItem(at: path(20)))
        XCTAssertNil(c.cellForItem(at: path(2)))
    }
    private func list(_ k: UICollectionLayoutListConfiguration.Appearance, _ names: [[String]], ends: Bool = true, _ set: @escaping (UICollectionViewListCell, String) -> Void = { _, _ in }) -> (UICollectionView, UICollectionViewDiffableDataSource<Int, String>) {
        var conf = UICollectionLayoutListConfiguration(appearance: k)
        if ends { conf.headerMode = .supplementary; conf.footerMode = .supplementary }
        let c = show(UICollectionViewCompositionalLayout.list(using: conf))
        let r = UICollectionView.CellRegistration<UICollectionViewListCell, String> { c, _, n in var t = c.defaultContentConfiguration(); t.text = n; c.contentConfiguration = t; set(c, n) }
        let d = UICollectionViewDiffableDataSource<Int, String>(collectionView: c) { c, i, n in c.dequeueConfiguredReusableCell(using: r, for: i, item: n) }
        func end(_ k: String, _ t: String) -> UICollectionView.SupplementaryRegistration<UICollectionViewListCell> { .init(elementKind: k) { c, _, _ in var one = c.defaultContentConfiguration(); one.text = t; c.contentConfiguration = one } }
        let head = end(UICollectionView.elementKindSectionHeader, "The head"), foot = end(UICollectionView.elementKindSectionFooter, "What is under it")
        d.supplementaryViewProvider = { c, k, i in c.dequeueConfiguredReusableSupplementary(using: k == UICollectionView.elementKindSectionHeader ? head : foot, for: i) }
        var s = NSDiffableDataSourceSnapshot<Int, String>()
        for (i, n) in names.enumerated() { s.appendSections([i]); s.appendItems(n) }
        d.apply(s, animatingDifferences: false)
        c.layoutIfNeeded()
        kept.append(d)
        return (c, d)
    }
    func testListsInEachLook() {
        for (k, size, cells, head) in [
            (UICollectionLayoutListConfiguration.Appearance.plain, "402 444", ["0 62.333 402 52", "0 114.333 402 52", "0 166.333 402 52", "0 310.333 402 52", "0 362.333 402 52"], "0 270 402 40.333"),
            (.grouped, "402 400", ["0 40.333 402 52", "0 92.333 402 52", "0 144.333 402 52", "0 266.333 402 52", "0 318.333 402 52"], "0 226 402 40.333"),
            (.insetGrouped, "402 400", ["16 40.333 370 52", "16 92.333 370 52", "16 144.333 370 52", "16 266.333 370 52", "16 318.333 370 52"], "16 226 370 40.333"),
        ] {
            let (c, _) = list(k, [["a", "b", "c"], ["d", "e"]])
            XCTAssertEqual(places(c), cells)
            XCTAssertEqual(said(c.contentSize), size)
            XCTAssertEqual(said(c.supplementaryView(forElementKind: UICollectionView.elementKindSectionHeader, at: path(0, 1))!.frame), head)
        }
    }

    // MARK: What it costs
    func testAHundredThousandItemsCostAScreen() {
        let whole = NSCollectionLayoutDimension.fractionalWidth(1)
        let three = UICollectionViewCompositionalLayout(section: NSCollectionLayoutSection(group: .horizontal(layoutSize: .init(widthDimension: whole, heightDimension: .absolute(100)), subitems: [NSCollectionLayoutItem(layoutSize: .init(widthDimension: .fractionalWidth(1 / 3), heightDimension: .fractionalHeight(1)))])))
        let flow = UICollectionViewFlowLayout()
        flow.itemSize = CGSize(width: 128, height: 90)
        for l in [three, flow, UICollectionViewCompositionalLayout.list(using: .init(appearance: .plain))] as [UICollectionViewLayout] {
            Square.made = 0
            let c = show(l, Items([100_000]))
            XCTAssertLessThan(Square.made, 40)
            c.scrollToItem(at: path(50_000), at: .top, animated: false)
            c.layoutIfNeeded()
            XCTAssertNotNil(c.cellForItem(at: path(50_000)))
            for _ in 0..<200 { c.contentOffset.y += 300; c.layoutIfNeeded() }
            c.scrollToItem(at: path(99_999), at: .bottom, animated: false)
            c.layoutIfNeeded()
            XCTAssertNotNil(c.cellForItem(at: path(99_999)))
            XCTAssertLessThan(Square.made, 90)
            c.removeFromSuperview()
        }
    }

    // MARK: Changes
    func testItemsAndSectionsComeAndGo() {
        let d = Items([5, 2]), c = show(UICollectionViewFlowLayout(), d), kept = c.cellForItem(at: path(4))
        c.performBatchUpdates({
            d.counts = [3, 4, 1]
            c.deleteItems(at: [path(1)])
            c.moveItem(at: path(0), to: path(0, 1))
            c.insertItems(at: [path(3, 1)])
            c.insertSections([2])
        })
        c.layoutIfNeeded()
        XCTAssertTrue(c.cellForItem(at: path(2)) === kept)
        XCTAssertEqual((c.cellForItem(at: path(0, 1)) as? Square)?.words.text, "0.0")
        XCTAssertEqual(c.indexPathsForVisibleItems.count, 8)
        XCTAssertEqual(c.contentSize.height, 150)
    }
    func testASnapshotAndItsOutline() async {
        let (c, d) = list(.insetGrouped, [["a", "b", "c"]], ends: false) { c, n in if n == "parent" { c.accessories = [.outlineDisclosure()] } }
        func names() -> [String] { c.indexPathsForVisibleItems.sorted().map { d.itemIdentifier(for: $0)! } }
        var s = d.snapshot()
        s.moveItem("a", afterItem: "c")
        s.insertItems(["new"], beforeItem: "b")
        await d.apply(s)
        XCTAssertEqual(names(), ["new", "b", "c", "a"])
        var tree = NSDiffableDataSourceSectionSnapshot<String>()
        tree.append(["parent", "last"])
        tree.append(["one", "two"], to: "parent")
        await d.apply(tree, to: 1)
        c.layoutIfNeeded()
        XCTAssertEqual(names(), ["new", "b", "c", "a", "parent", "last"])
        let p = c.convert(c.cellForItem(at: path(0, 1))!.frame, to: nil)
        touch(CGPoint(x: p.maxX - 28, y: p.midY))
        c.layoutIfNeeded()
        XCTAssertEqual(names(), ["new", "b", "c", "a", "parent", "one", "two", "last"])
        XCTAssertTrue(d.snapshot(for: 1).isExpanded("parent"))
        XCTAssertEqual((c.cellForItem(at: path(1, 1)) as? UICollectionViewListCell)?.indentationLevel, 1)
    }

    // MARK: Fingers
    private func touch(_ p: CGPoint) { let f = Finger(p, in: window); f.down(); f.up() }
    private func middle(_ c: UICollectionView, _ i: IndexPath) -> CGPoint { let r = c.convert(c.cellForItem(at: i)!.frame, to: nil); return CGPoint(x: r.midX, y: r.midY) }
    func testATapChoosesAnItem() {
        let d = Items([5]), c = show(UICollectionViewFlowLayout(), d)
        touch(middle(c, path(0)))
        touch(middle(c, path(3)))
        XCTAssertEqual(d.log, ["select 0.0", "deselect 0.0", "select 0.3"])
        XCTAssertEqual(c.indexPathsForSelectedItems, [path(3)])
        c.allowsMultipleSelection = true
        touch(middle(c, path(1)))
        XCTAssertEqual(c.indexPathsForSelectedItems?.sorted(), [path(1), path(3)])
        touch(middle(c, path(3)))
        XCTAssertEqual(d.log.suffix(2), ["select 0.1", "deselect 0.3"])
        XCTAssertFalse(c.cellForItem(at: path(3))!.isSelected)
    }
    func testAnItemThatDoesSomethingIsChosenAlone() {
        let d = Acting([5]), c = show(UICollectionViewFlowLayout(), d)
        c.allowsMultipleSelection = true
        for i in [0, 3, 3] { touch(middle(c, path(i))) }
        XCTAssertEqual(d.log, ["select 0.0", "act 0.0", "deselect 0.0", "select 0.3", "act 0.3", "deselect 0.3", "select 0.3", "act 0.3"])
    }
    func testASectionGoesAside() {
        let whole = NSCollectionLayoutDimension.fractionalWidth(1), one = NSCollectionLayoutItem(layoutSize: .init(widthDimension: whole, heightDimension: .fractionalHeight(1)))
        let s = NSCollectionLayoutSection(group: .horizontal(layoutSize: .init(widthDimension: .absolute(200), heightDimension: .absolute(100)), subitems: [one]))
        (s.orthogonalScrollingBehavior, s.interGroupSpacing) = (.continuous, 10)
        let c = show(UICollectionViewCompositionalLayout(section: s), Items([40]))
        XCTAssertEqual(c.indexPathsForVisibleItems.sorted(), [path(0), path(1)])
        XCTAssertEqual(said(c.contentSize), "402 100")
        let f = Finger(CGPoint(x: 350, y: 112), in: window)
        f.down()
        for i in 1...10 { f.move(to: CGPoint(x: 350 - i * 30, y: 112)) }
        c.layoutIfNeeded()
        XCTAssertEqual(c.contentOffset.x, 0)
        XCTAssertTrue(c.indexPathsForVisibleItems.contains(path(3)))
        XCTAssertFalse(c.indexPathsForVisibleItems.contains(path(0)))
        f.up()
    }
    func testAGroupInTheMiddleIsThereFromTheStart() {
        let whole = NSCollectionLayoutDimension.fractionalWidth(1), one = NSCollectionLayoutItem(layoutSize: .init(widthDimension: whole, heightDimension: .fractionalHeight(1)))
        let s = NSCollectionLayoutSection(group: .horizontal(layoutSize: .init(widthDimension: .absolute(100), heightDimension: .absolute(100)), subitems: [one]))
        (s.orthogonalScrollingBehavior, s.interGroupSpacing) = (.groupPagingCentered, 10)
        let c = show(UICollectionViewCompositionalLayout(section: s), Items([40]))
        XCTAssertEqual(c.cellForItem(at: path(1)).map { c.convert($0.bounds, from: $0).minX }, 151)
    }
    func testSignsOfARowThatIsEdited() {
        let (c, _) = list(.insetGrouped, [["a", "b"]], ends: false) { c, _ in c.accessories = [.multiselect(), .delete(), .reorder()] }
        c.isEditing = true
        c.allowsMultipleSelectionDuringEditing = true
        c.layoutIfNeeded()
        // What takes it away is first, and what it says begins after both.
        XCTAssertEqual(said((c.cellForItem(at: path(0)) as! UICollectionViewListCell).contentView.frame), "84 0 242 52")
        let r = c.convert(c.cellForItem(at: path(1))!.frame, to: nil)
        touch(CGPoint(x: r.minX + 72, y: r.midY))
        XCTAssertEqual(c.indexPathsForSelectedItems, [path(1)])
    }
    func testAListLeavesRoomAtTheSidesOfTheScreen() {
        window.rootViewController!.additionalSafeAreaInsets = UIEdgeInsets(top: 0, left: 47, bottom: 0, right: 47)
        window.layoutIfNeeded()
        let (plain, _) = list(.plain, [["a", "b"]]), (cards, _) = list(.insetGrouped, [["a", "b"]])
        let (a, b) = (plain.cellForItem(at: path(0)) as! UICollectionViewListCell, cards.cellForItem(at: path(0)) as! UICollectionViewListCell)
        XCTAssertEqual([said(a.frame), said(a.contentView.frame), said(a.separatorLayoutGuide.layoutFrame)], ["0 62.333 402 52", "47 0 308 52", "63 51.667 276 0.333"])
        XCTAssertEqual([said(b.frame), said(b.contentView.frame), said(b.separatorLayoutGuide.layoutFrame)], ["63 40.333 276 52", "0 0 276 52", "20 51.667 236 0.333"])
    }
    func testWhatIsInTheMiddleStaysThereInAnotherLayout() {
        func flow(_ w: CGFloat, _ h: CGFloat) -> UICollectionViewFlowLayout { let l = UICollectionViewFlowLayout(); l.itemSize = CGSize(width: w, height: h); return l }
        let small = flow(100, 60), large = flow(180, 100), c = show(small, Items([200]))
        (c.contentInsetAdjustmentBehavior, c.contentInset) = (.never, UIEdgeInsets(top: 62, left: 0, bottom: 34, right: 0))
        for (y, there, back) in [(0, 541, -62), (1000, 2851, 861), (3000, 7691, 2891)] as [(CGFloat, CGFloat, CGFloat)] {
            c.contentOffset.y = y
            c.layoutIfNeeded()
            c.setCollectionViewLayout(large, animated: false)
            c.layoutIfNeeded()
            XCTAssertEqual(c.contentOffset.y, there)
            c.setCollectionViewLayout(small, animated: false)
            c.layoutIfNeeded()
            XCTAssertEqual(c.contentOffset.y, back)
        }
    }
    func testAnItemIsCarried() {
        let (c, d) = list(.plain, [["a", "b", "c", "d"]], ends: false) { c, _ in c.accessories = [.reorder(displayed: .always)] }
        d.reorderingHandlers.canReorderItem = { _ in true }
        var heard: [String] = []
        d.reorderingHandlers.didReorder = { heard = $0.finalSnapshot.itemIdentifiers }
        let from = middle(c, path(0)), to = middle(c, path(2)), f = Finger(CGPoint(x: 372, y: from.y), in: window)
        f.down()
        for i in 1...10 { f.move(to: CGPoint(x: 372, y: from.y + (to.y - from.y) * CGFloat(i) / 10)) }
        f.up()
        XCTAssertEqual(heard, ["b", "c", "a", "d"])
        XCTAssertEqual(d.snapshot().itemIdentifiers, ["b", "c", "a", "d"])
    }
}
