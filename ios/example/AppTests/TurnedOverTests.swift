import SwiftUI
@_spi(Fingers) @_spi(Modules) import UIKit
import XCTest

/// Collections, tables, controls and pictures on a screen that one reads from the right to the left.
@MainActor final class TurnedOverTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws {
        window = .ofThePhone()
        window.traitOverrides.layoutDirection = .rightToLeft
    }
    private func shows(_ c: UIViewController) { window.rootViewController = c; window.isHidden = false; window.layoutIfNeeded() }
    private func under(_ v: UIView) -> [UIView] { v.subviews.flatMap { [$0] + under($0) } }
    private func seen(_ v: UIView) -> Pixels { Pixels(UIGraphicsImageRenderer(bounds: v.bounds).image { _ in v.drawHierarchy(in: v.bounds, afterScreenUpdates: true) }) }
    /// Where a test of the app would find it
    private func place(_ n: String) throws -> CGRect { try XCTUnwrap(Asked.tree().last { $0.label == n }, n).frame }

    private final class Cells: UICollectionViewController {
        override func viewDidLoad() { super.viewDidLoad(); collectionView.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "c") }
        override func collectionView(_ c: UICollectionView, numberOfItemsInSection s: Int) -> Int { 12 }
        override func collectionView(_ c: UICollectionView, cellForItemAt i: IndexPath) -> UICollectionViewCell { c.dequeueReusableCell(withReuseIdentifier: "c", for: i) }
    }
    private final class Turned: UICollectionViewFlowLayout { override var flipsHorizontallyInOppositeLayoutDirection: Bool { true } }
    private func flow(_ l: UICollectionViewFlowLayout, across: Bool = false) -> UICollectionViewFlowLayout {
        (l.itemSize, l.minimumInteritemSpacing, l.minimumLineSpacing, l.scrollDirection) = (CGSize(width: 100, height: 50), 10, 10, across ? .horizontal : .vertical)
        l.sectionInset = UIEdgeInsets(top: 0, left: 20, bottom: 0, right: 0)
        return l
    }
    /// Rows of a flow are filled from the right; one that says that it can be turned over is so as a whole, with its margins.
    func testAFlow() throws {
        func first(_ l: UICollectionViewLayout) throws -> (cell: CGRect, seen: CGRect) {
            let c = Cells(collectionViewLayout: l)
            shows(c)
            let v = try XCTUnwrap(c.collectionView.cellForItem(at: [0, 0]))
            return (v.frame, v.convert(v.bounds, to: window))
        }
        let w = window.bounds.width, own = try first(flow(UICollectionViewFlowLayout())), turned = try first(flow(Turned()))
        XCTAssertEqual(own.seen.minX, own.cell.minX)
        XCTAssertEqual(own.seen.maxX, w - 20)
        // Its frame is as from left to right, and it is seen in a mirror.
        XCTAssertEqual(turned.cell.minX, 20)
        XCTAssertEqual(turned.seen.maxX, w - 20)
    }
    /// One that goes along begins at the right, and a finger that goes to the right brings more.
    func testAFlowThatGoesAlong() throws {
        let c = Cells(collectionViewLayout: flow(Turned(), across: true))
        shows(c)
        let v = c.collectionView!
        XCTAssertEqual(v.contentOffset.x, 0)
        let cell = try XCTUnwrap(v.cellForItem(at: [0, 0]))
        XCTAssertEqual(cell.convert(cell.bounds, to: window).maxX, window.bounds.width - 20)
        v.contentOffset.x = 30
        XCTAssertEqual(cell.convert(cell.bounds, to: window).maxX, window.bounds.width + 10)
        XCTAssertEqual(v.indexPathForItem(at: v.convert(CGPoint(x: window.bounds.width - 5, y: cell.convert(cell.bounds, to: window).midY), from: window)), [0, 0])
    }
    func testAListOfACollection() throws {
        let c = Cells(collectionViewLayout: UICollectionViewCompositionalLayout { _, _ in
            let i = NSCollectionLayoutItem(layoutSize: .init(widthDimension: .absolute(80), heightDimension: .absolute(40)))
            let g = NSCollectionLayoutGroup.horizontal(layoutSize: .init(widthDimension: .fractionalWidth(1), heightDimension: .absolute(40)), subitems: [i])
            let s = NSCollectionLayoutSection(group: g)
            s.contentInsets.leading = 12
            return s
        })
        shows(c)
        let two = try (0..<2).map { let v = try XCTUnwrap(c.collectionView.cellForItem(at: [0, $0])); return v.convert(v.bounds, to: window).maxX }
        XCTAssertEqual(two, [window.bounds.width - 12, window.bounds.width - 92])
    }

    private final class Rows: UITableViewController {
        override func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 3 }
        override func tableView(_ t: UITableView, indentationLevelForRowAt i: IndexPath) -> Int { i.row == 1 ? 2 : 0 }
        override func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell {
            let c = UITableViewCell()
            var l = c.defaultContentConfiguration()
            l.text = "Row \(i.row)"
            c.contentConfiguration = l
            return c
        }
    }
    /// One that is edited before anybody sees it has its signs, where its rows begin. Measured.
    func testATableThatIsEdited() throws {
        let t = Rows(style: .insetGrouped)
        t.isEditing = true
        t.navigationItem.leftBarButtonItem = t.editButtonItem
        shows(UINavigationController(rootViewController: t))
        XCTAssertTrue(t.tableView.isEditing)
        let signs = try ["Remove Row 0", "Remove Row 1"].map { try place($0).minX }, words = try ["Row 0", "Row 1"].map { try place($0).maxX }
        XCTAssertEqual(signs[0], 341.17, accuracy: 0.01)
        XCTAssertEqual(signs[1], 321.17, accuracy: 0.01)
        XCTAssertEqual(words.map { $0.rounded() }, [326, 306])
        // The button that ends that is a tick.
        XCTAssertEqual(try place("Done").width, 36)
        t.isEditing = false
        window.layoutIfNeeded()
        XCTAssertGreaterThan(try place("Edit").width, 50)
    }

    /// What is in a row makes room for its sign on a spring, and doesn't jump; what comes to its end is there at once.
    func testARowMakesRoomForItsSign() async throws {
        final class Ends: UITableViewController {
            override func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 1 }
            override func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { let c = UITableViewCell(); c.textLabel?.text = "Row"; (c.accessoryType, c.editingAccessoryType) = (.disclosureIndicator, .checkmark); return c }
        }
        let t = Ends(style: .insetGrouped)
        shows(t)
        let c = try XCTUnwrap(t.tableView.cellForRow(at: [0, 0])), own = c.contentView, from = own.frame.minX
        func seen() -> CGFloat { (own.layer.presentation() ?? own.layer).frame.minX }
        CATransaction.flush()
        t.tableView.setEditing(true, animated: true)
        let to = own.frame.minX
        // As it is in the first picture of that
        CATransaction.flush()
        XCTAssertNotEqual(from, to)
        XCTAssertEqual(seen(), from, accuracy: abs(from - to) / 3)
        for v in c.subviews where v !== own && !v.isHidden { XCTAssertEqual((v.layer.presentation() ?? v.layer).frame, v.frame, "\(type(of: v))") }
        try await Task.sleep(for: .milliseconds(600))
        XCTAssertEqual(seen(), to, accuracy: 0.1)
        t.tableView.setEditing(false, animated: false)
        CATransaction.flush()
        XCTAssertEqual(seen(), from, accuracy: 0.1)
    }

    /// Words stand at the right of a label, whatever their letters are, and where they are told to.
    func testWordsOfALabel() throws {
        func inked(_ a: NSTextAlignment) throws -> Int {
            let l = UILabel(frame: CGRect(x: 0, y: 0, width: 200, height: 30)), c = UIViewController()
            (l.text, l.textAlignment, l.backgroundColor) = ("Words", a, .white)
            c.view.addSubview(l)
            shows(c)
            let p = seen(l)
            return try XCTUnwrap((0..<200).first { x in (0..<90).contains { p.at(CGFloat(x), CGFloat($0) / 3)[0] < 128 } })
        }
        XCTAssertGreaterThan(try inked(.natural), 140)
        XCTAssertLessThan(try inked(.left), 10)
    }
    /// The date at the right, and the time beside it at its left.
    func testADateAndATime() throws {
        let d = UIDatePicker(), c = UIViewController()
        d.date = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 11, minute: 41))!
        d.preferredDatePickerStyle = .compact
        d.date = Calendar.current.date(from: DateComponents(year: 2027, month: 1, day: 2, hour: 10, minute: 7))!
        d.frame.origin = CGPoint(x: 100, y: 100)
        d.frame.size = d.intrinsicContentSize
        c.view.addSubview(d)
        shows(c)
        let all = Asked.tree().filter { $0.kind == .button && d.frame.contains($0.frame) && $0.frame.width < d.frame.width - 1 }.map(\.frame).sorted { $0.minX < $1.minX }
        XCTAssertEqual(all.count, 2)
        XCTAssertEqual(all[0].minX, d.frame.minX, accuracy: 0.01)
        XCTAssertEqual(all[1].maxX, d.frame.maxX, accuracy: 0.01)
        // A time is shorter than a date.
        XCTAssertLessThan(all[0].width, all[1].width)
    }
    /// The half of a stepper that takes away is where one begins to read.
    func testAStepper() throws {
        let s = UIStepper(frame: CGRect(x: 100, y: 100, width: 94, height: 32)), c = UIViewController()
        s.value = 1
        c.view.addSubview(s)
        shows(c)
        XCTAssertEqual(try place("Decrement").minX, 147)
        XCTAssertEqual(try place("Increment").minX, 100)
    }

    /// What an app draws itself is turned over where the picture asks for that.
    func testPicturesThatAnAppDraws() throws {
        let red = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 10)).image { x in UIColor.red.setFill(); x.fill(CGRect(x: 0, y: 0, width: 5, height: 10)) }
        final class Draws: UIView { var i: UIImage!; override func draw(_ r: CGRect) { i.draw(at: .zero) } }
        func isRedAtTheLeft(_ i: UIImage) -> Bool {
            let v = Draws(frame: CGRect(x: 0, y: 0, width: 20, height: 10)), c = UIViewController()
            (v.i, v.backgroundColor) = (i, .white)
            c.view.addSubview(v)
            shows(c)
            return seen(v).at(2, 5)[1] < 50
        }
        XCTAssertTrue(isRedAtTheLeft(red))
        XCTAssertFalse(isRedAtTheLeft(red.imageFlippedForRightToLeftLayoutDirection()))
    }
    /// The lines of a list with numbers change sides with them, and the numbers can be read.
    func testNumbersOfASymbol() throws {
        func look(_ d: LayoutDirection) throws -> Pixels { let r = ImageRenderer(content: Image(systemName: "list.number").font(.system(size: 100)).environment(\.layoutDirection, d)); r.scale = 1; return try Pixels(XCTUnwrap(r.uiImage)) }
        let a = try look(.leftToRight), b = try look(.rightToLeft), w = a.width, third = w / 4
        func ink(_ p: Pixels, _ x: Int, _ y: Int) -> Bool { p.bytes[(y * p.width + x) * 4 + 3] > 128 }
        func same(_ xs: Range<Int>, _ other: (Int) -> Int) -> Double { let all = xs.flatMap { x in (0..<a.height).map { ink(a, x, $0) == ink(b, other(x), $0) } }; return Double(all.filter { $0 }.count) / Double(all.count) }
        XCTAssertGreaterThan(same(third..<w) { w - 1 - $0 }, 0.97)
        // As they are, and not as in a mirror.
        func columns(_ p: Pixels, _ xs: Range<Int>) -> [Int] { xs.map { x in (0..<p.height).filter { ink(p, x, $0) }.count }.filter { $0 > 0 } }
        let one = columns(a, 0..<third), two = columns(b, (w - third)..<w)
        XCTAssertEqual(one.count, two.count, accuracy: 1)
        XCTAssertLessThan(zip(one, two).map { abs($0 - $1) }.reduce(0, +), zip(one, two.reversed()).map { abs($0 - $1) }.reduce(0, +))
    }

    /// Measured: where two labels are by constraints that are written as they look.
    func testTheVisualFormat() throws {
        let c = UIViewController(), v = c.view!
        func two(_ f: String, _ o: NSLayoutConstraint.FormatOptions = []) -> [UIView] {
            let all = ["a": UIView(), "b": UIView()]
            for x in all.values { x.translatesAutoresizingMaskIntoConstraints = false; v.addSubview(x) }
            NSLayoutConstraint.activate(NSLayoutConstraint.constraints(withVisualFormat: f, options: o, metrics: ["side": 25], views: all))
            NSLayoutConstraint.activate(NSLayoutConstraint.constraints(withVisualFormat: "V:|-100-[a(20)]", metrics: nil, views: all) + NSLayoutConstraint.constraints(withVisualFormat: "V:|-100-[b(==a)]", metrics: nil, views: all))
            return [all["a"]!, all["b"]!]
        }
        let all = [two("H:|-side-[a(60)]-[b(40)]"), two("|-25-[a(60)]-[b(40)]", .directionLeftToRight), two("H:|-25-[a(60)]-[b(40)]", .directionRightToLeft), two("H:|-[a(60)]-12-[b(==a)]"), two("H:[a(60)]-8-[b(40)]-|"), two("H:|-10-[a(>=60,60@20)]-(>=30,<=30)-[b(<=35,90@20)]")]
        shows(c)
        let w = v.bounds.width
        XCTAssertEqual(all.map { $0.map { $0.frame.minX } }, [[w - 85, w - 133], [25, 93], [w - 85, w - 133], [w - 76, w - 148], [64, 16], [w - 70, w - 135]])
        XCTAssertEqual(all.map { $0.map { $0.frame.width } }, [[60, 40], [60, 40], [60, 40], [60, 60], [60, 40], [60, 35]])
        XCTAssertEqual(all[0].map { $0.frame.minY }, [100, 100])
    }
    func testWhatTheVisualFormatMakes() {
        let v = UIView(), a = UIView(), b = UIView()
        v.addSubview(a); v.addSubview(b)
        let all = NSLayoutConstraint.constraints(withVisualFormat: "V:|[a]-(>=5@700)-[b(<=90)]|", options: [.alignAllLeading, .alignAllTrailing], metrics: nil, views: ["a": a, "b": b])
        func is_(_ of: NSLayoutConstraint.Attribute) -> [NSLayoutConstraint] { all.filter { $0.firstAttribute == of } }
        XCTAssertEqual(all.count, 6)
        XCTAssertEqual(is_(.leading).count + is_(.trailing).count, 2)
        XCTAssertEqual(is_(.height).map(\.constant), [90])
        XCTAssertEqual(is_(.height).map(\.relation), [.lessThanOrEqual])
        XCTAssertEqual(all.first { $0.relation == .greaterThanOrEqual }?.priority, UILayoutPriority(700))
    }

    /// Measured: pieces of a toolbar are 12 points apart, and what an app keeps free besides. Words of a bar at the top are at least 54 wide.
    func testRoomsOfItems() throws {
        func place(_ n: String) throws -> CGRect { try XCTUnwrap(Asked.tree().last { $0.kind == .button && $0.label == n }, n).frame }
        func item(_ n: String) -> UIBarButtonItem { UIBarButtonItem(title: n, style: .plain, target: nil, action: nil) }
        let c = UIViewController(), n = UINavigationController(rootViewController: c), w = UIWindow.ofThePhone()
        c.navigationItem.rightBarButtonItem = item("B1")
        c.toolbarItems = [item("One"), .fixedSpace(20), item("Two"), .flexibleSpace(), UIBarButtonItem(barButtonSystemItem: .stop, target: nil, action: nil)]
        n.isToolbarHidden = false
        w.rootViewController = n
        w.isHidden = false
        w.layoutIfNeeded()
        XCTAssertEqual(try place("B1").width, 54)
        // A test finds them without the 5 points of glass around each.
        XCTAssertEqual(try place("Two").minX - place("One").maxX - 10, 32, accuracy: 0.01)
        XCTAssertEqual(try place("Stop").size, CGSize(width: 38, height: 38))
    }
}
