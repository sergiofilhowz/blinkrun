import UIKit
import XCTest

// What Boards.storyboard and the xibs beside it are made of

final class BoardBox: UIView {
    @IBInspectable var word = ""
    @IBInspectable var part: CGFloat = 0
    @IBInspectable var yes = false
    @IBInspectable var room = CGSize.zero
    @IBInspectable var tone: UIColor?
    var woke = 0
    override func awakeFromNib() { super.awakeFromNib(); woke += 1 }
}
final class BoardFirst: UIViewController {
    @IBOutlet weak var words: UILabel!
    @IBOutlet var box: BoardBox?
    @IBOutlet weak var gap: NSLayoutConstraint!
    @IBOutlet var tap: UITapGestureRecognizer!
    @IBOutlet private(set) var go: UIButton!
    @IBOutlet var both: [UIView]!
    var did: [String] = [], allows = true, kept: [UIStoryboardSegue] = []
    override func awakeFromNib() { super.awakeFromNib(); did.append("awake \(isViewLoaded) \(tap != nil)") }
    override func viewDidLoad() { super.viewDidLoad(); did.append("loaded \(words.text ?? "nil") \(children.count)") }
    @IBAction func went(_ sender: Any) { did.append("went \(type(of: sender))") }
    @IBAction func wentWith(_ sender: UIButton, event: UIEvent) { did.append("went with") }
    @IBAction func wentAlone() { did.append("went alone") }
    override func shouldPerformSegue(withIdentifier i: String, sender: Any?) -> Bool { did.append("should \(i)"); return allows }
    override func prepare(for s: UIStoryboardSegue, sender: Any?) {
        did.append("prepare \(s.identifier ?? "nil") \(type(of: s.destination)) \(s.destination.isViewLoaded) \(s.source === self)")
        (s.destination as? BoardSecond)?.given = "given"
    }
    @IBSegueAction func make(_ coder: NSCoder, sender: Any?, segueIdentifier: String?) -> BoardSecond? { did.append("make \(sender ?? "nobody") \(segueIdentifier ?? "nil")"); return BoardSecond(coder, "made") }
    @IBAction func back(_ s: UIStoryboardSegue) { did.append("back \(s.identifier ?? "nil") \(type(of: s.source))") }
}
final class BoardSecond: UIViewController {
    var given = ""
    required init?(coder: NSCoder) { super.init(coder: coder) }
    init?(_ coder: NSCoder, _ g: String) { given = g; super.init(coder: coder) }
}
final class BoardWay: UIStoryboardSegue {
    static var performed: [String] = []
    override func perform() { Self.performed.append("\(identifier ?? "nil") \(type(of: source)) \(type(of: destination))") }
}
final class BoardCell: UITableViewCell { @IBOutlet var words: UILabel! }
final class BoardTable: UITableViewController {
    var sender: Any?
    override func tableView(_ t: UITableView, numberOfRowsInSection: Int) -> Int { 3 }
    override func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell {
        let c = t.dequeueReusableCell(withIdentifier: i.row == 2 ? "Nib" : "Cell", for: i) as! BoardCell
        c.words.text = (c.words.text ?? "") + " \(i.row)"
        return c
    }
    override func prepare(for s: UIStoryboardSegue, sender: Any?) { self.sender = sender }
}
final class BoardOwner: NSObject {
    @IBOutlet var card: BoardBox!
    var taps = 0
    @IBAction func tapped(_ g: UITapGestureRecognizer) { taps += 1 }
}
final class BoardNamed: UIViewController { @IBOutlet var words: UILabel! }
final class BoardTabbed: UIViewController { @IBOutlet weak var words: UILabel!; var found: String?; override func viewDidLoad() { super.viewDidLoad(); found = words?.text ?? "nothing" } }

/// Storyboards and xibs: what comes out of them, when, and how it is tied
@MainActor final class BoardTests: XCTestCase {
    private var window: UIWindow!
    private let bundle = Bundle(for: BoardTests.self)
    private lazy var board = UIStoryboard(name: "Boards", bundle: bundle)
    override func tearDown() { window?.isHidden = true; window = nil; super.tearDown() }
    private func show(_ c: UIViewController) { window = .ofThePhone(); window.rootViewController = c; window.makeKeyAndVisible(); window.layoutIfNeeded(); turn() }
    private func turn(_ s: Double = 0.05) { RunLoop.main.run(until: Date(timeIntervalSinceNow: s)) }
    private func first() -> BoardFirst { board.instantiateViewController(withIdentifier: "first") as! BoardFirst }

    /// The first tab is a controller with outlets of its own, and no navigation around it.
    func testTabsFindTheirOutlets() throws {
        let tabs = try XCTUnwrap(board.instantiateViewController(withIdentifier: "tabs") as? UITabBarController), all = try XCTUnwrap(tabs.viewControllers as? [BoardTabbed])
        XCTAssertEqual(all.map { $0.tabBarItem.title }, ["One", "Two"])
        XCTAssertEqual(tabs.selectedIndex, 0)
        show(tabs)
        XCTAssertEqual(all[0].found, "One")
        XCTAssertNil(all[1].found)
    }
    func testTheFirstController() throws {
        let nav = try XCTUnwrap(board.instantiateInitialViewController() as? UINavigationController), one = try XCTUnwrap(nav.topViewController as? BoardFirst)
        XCTAssert(nav.storyboard === board && one.storyboard === board)
        XCTAssertEqual(one.navigationItem.title, "First")
        XCTAssertFalse(one.isViewLoaded)
        XCTAssertNil(one.words)
        XCTAssertEqual(one.did, ["awake false true"])
        XCTAssert(one.navigationItem.rightBarButtonItem?.target === one)
        XCTAssertEqual(one.navigationItem.rightBarButtonItem?.action, #selector(BoardFirst.went(_:)))
        XCTAssert(first() !== first())
        XCTAssertNil(UIViewController().storyboard)
    }
    func testWhatTheFileTiesIsTiedWhenTheViewLoads() {
        let c = first()
        c.loadViewIfNeeded()
        XCTAssertEqual(c.did, ["awake false true", "should inside", "prepare inside UIViewController false true", "loaded Words 1"])
        XCTAssertEqual(c.both.map(ObjectIdentifier.init), [c.view.subviews[2], c.box!].map(ObjectIdentifier.init))
        XCTAssertEqual(c.gap.constant, 20)
        XCTAssertEqual(c.box!.woke, 1)
    }
    func testAttributesThatTheFileGives() {
        let c = first()
        c.loadViewIfNeeded()
        let b = c.box!
        XCTAssertEqual(b.word, "by the file")
        XCTAssertEqual(b.part, 2.5)
        XCTAssert(b.yes)
        XCTAssertEqual(b.room, CGSize(width: 3, height: 4))
        XCTAssertEqual(b.layer.cornerRadius, 9)
        XCTAssertEqual(b.tone, UIColor(red: 1, green: 0, blue: 0, alpha: 1))
        XCTAssertEqual(b.backgroundColor, .systemTeal)
    }
    func testTiesOfTheFilePlaceItsViews() {
        let c = first()
        show(c)
        func same(_ a: CGRect, _ b: CGRect, line: UInt = #line) { for (x, y) in zip([a.minX, a.minY, a.width, a.height], [b.minX, b.minY, b.width, b.height]) { XCTAssertEqual(x, y, accuracy: 0.001, line: line) } }
        same(CGRect(origin: c.words.frame.origin, size: .zero), CGRect(x: 20, y: 82, width: 0, height: 0))
        let b = c.box!.frame, half = c.both[0].frame
        // The one of 70 points is there for Interface Builder alone.
        same(b, CGRect(x: 16, y: c.words.frame.maxY + 20, width: 370, height: 100))
        same(half, CGRect(x: 16, y: b.maxY + 10, width: 185, height: 50))
        // A view of an older kind goes by its mask: it was 100 wide in one of 353.
        same(c.box!.subviews[0].frame, CGRect(x: 0, y: 0, width: 117, height: 20))
        let inner = c.children[0].view!
        same(inner.superview!.frame, CGRect(x: 20, y: half.maxY + 10, width: 200, height: 100))
        same(inner.frame, CGRect(x: 0, y: 0, width: 200, height: 100))
    }
    func testAButtonTellsAllOfThem() {
        let c = first()
        show(UINavigationController(rootViewController: c))
        XCTAssertEqual(Set(c.go.actions(forTarget: c, forControlEvent: .touchUpInside) ?? []), ["went:", "wentWith:event:"])
        XCTAssertEqual(c.go.title(for: .normal), "Go")
        c.did = []
        c.allows = false
        c.go.sendActions(for: .touchUpInside)
        XCTAssertEqual(Set(c.did), ["went UIButton", "went with", "went alone", "should byButton"])
        XCTAssertEqual(c.navigationController?.viewControllers.count, 1)
        c.allows = true
        c.go.sendActions(for: .touchUpInside)
        XCTAssertEqual(c.navigationController?.viewControllers.count, 2)
    }
    func testASegueShows() throws {
        let c = first(), nav = UINavigationController(rootViewController: c)
        show(nav)
        c.did = []
        c.allows = false
        c.performSegue(withIdentifier: "show", sender: 1)
        // Who performs it by hand isn't asked.
        XCTAssertEqual(c.did, ["prepare show BoardSecond false true"])
        let two = try XCTUnwrap(nav.topViewController as? BoardSecond)
        XCTAssertEqual(two.given, "given")
        XCTAssert(two.storyboard === board)
    }
    func testASegueOfItsOwn() {
        let c = first()
        show(c)
        BoardWay.performed = []
        c.performSegue(withIdentifier: "custom", sender: nil)
        XCTAssertEqual(BoardWay.performed, ["custom BoardFirst BoardSecond"])
        XCTAssertNil(c.presentedViewController)
    }
    func testASegueWhoseControllerTheAppMakes() {
        let c = first(), nav = UINavigationController(rootViewController: c)
        show(nav)
        c.did = []
        c.performSegue(withIdentifier: "made", sender: "me")
        XCTAssertEqual(c.did, ["make me made", "prepare made BoardSecond false true"])
        XCTAssertEqual((nav.topViewController as? BoardSecond)?.given, "given")
    }
    func testThereAndBack() throws {
        let c = first()
        show(c)
        c.performSegue(withIdentifier: "modal", sender: nil)
        turn(0.3)
        let two = try XCTUnwrap(c.presentedViewController as? BoardSecond)
        XCTAssertEqual(two.modalPresentationStyle, .fullScreen)
        c.did = []
        two.performSegue(withIdentifier: "back", sender: nil)
        XCTAssertEqual(c.did, ["back back BoardSecond"])
        turn(1)
        XCTAssertNil(c.presentedViewController)
    }
    func testAControllerThatTheAppMakes() {
        let c = board.instantiateViewController(identifier: "second") { BoardSecond($0, "by hand") }
        XCTAssertEqual(c.given, "by hand")
        XCTAssert(c.storyboard === board)
        XCTAssertEqual((board.instantiateViewController(identifier: "second") as BoardSecond).given, "")
    }
    func testAXib() throws {
        let o = BoardOwner(), all = try XCTUnwrap(bundle.loadNibNamed("BoardCard", owner: o))
        XCTAssertEqual(all.map { "\(type(of: $0))" }, ["BoardBox", "UITapGestureRecognizer"])
        XCTAssert(o.card === all[0] as? BoardBox)
        XCTAssertEqual(o.card.woke, 1)
        XCTAssertEqual(o.card.frame, CGRect(x: 0, y: 0, width: 300, height: 200))
        XCTAssertEqual(o.card.gestureRecognizers?.count, 1)
        o.card.layoutIfNeeded()
        XCTAssertEqual(o.card.subviews[0].frame.width, 260)
        XCTAssertEqual(UINib(nibName: "BoardCard", bundle: bundle).instantiate(withOwner: o).count, 2)
    }
    func testAControllerWhoseXibHasItsName() {
        let c = BoardNamed(nibName: nil, bundle: bundle)
        XCTAssertNil(c.words)
        show(c)
        XCTAssertEqual(c.words.text, "Of its name")
        XCTAssertEqual(c.words.frame.origin, CGPoint(x: 20, y: 82))
        XCTAssertEqual(c.view.backgroundColor, .systemGray6)
    }
    func testCellsOfTheFileAndOfAXib() throws {
        let t = board.instantiateViewController(withIdentifier: "table") as! BoardTable
        t.tableView.register(UINib(nibName: "BoardRow", bundle: bundle), forCellReuseIdentifier: "Nib")
        let nav = UINavigationController(rootViewController: t)
        show(nav)
        let cells = t.tableView.visibleCells.map { $0 as! BoardCell }
        XCTAssertEqual(cells.map { $0.words.text }, ["Proto 0", "Proto 1", "Xib 2"])
        XCTAssertEqual(cells.map(\.reuseIdentifier), ["Cell", "Cell", "Nib"])
        XCTAssert(t.tableView.dataSource === t && t.tableView.delegate === t)
        t.performSegue(withIdentifier: "row", sender: cells[1])
        XCTAssert(t.sender as? UITableViewCell === cells[1])
        XCTAssert(nav.topViewController is BoardSecond)
    }
    func testATableThatTheFileFills() {
        let t = board.instantiateViewController(withIdentifier: "still") as! UITableViewController
        show(t)
        let table = t.tableView!
        XCTAssertEqual(table.numberOfSections, 2)
        XCTAssertEqual((0..<2).map(table.numberOfRows), [2, 1])
        XCTAssertEqual(table.visibleCells.map { $0.textLabel?.text }, ["One", "Two", "Three"])
        XCTAssertEqual(table.cellForRow(at: IndexPath(row: 1, section: 0))?.detailTextLabel?.text, "More")
        XCTAssertEqual(table.cellForRow(at: IndexPath(row: 1, section: 0))?.accessoryType, .disclosureIndicator)
        XCTAssertEqual(table.dataSource?.tableView?(table, titleForHeaderInSection: 0), "Top")
        XCTAssertEqual(table.dataSource?.tableView?(table, titleForFooterInSection: 0), "Below")
    }
    /// What a file says and doesn't say, as Apple's takes it.
    func testWhatAFileLeavesOut() throws {
        let v = UINib(nibName: "BoardOdds", bundle: bundle).instantiate(withOwner: nil)[0] as! UIView
        func at<V: UIView>(_ n: Int) -> V { v.viewWithTag(n) as! V }
        let box: UIView = at(1), button: UIButton = at(2), label: UILabel = at(3), picture: UIImageView = at(4)
        for one in [box, button, label, picture] {
            XCTAssertEqual(one.autoresizingMask, [.flexibleRightMargin, .flexibleBottomMargin])
            XCTAssertTrue(one.translatesAutoresizingMaskIntoConstraints, "a place of its own is enough")
        }
        v.frame.size = CGSize(width: 400, height: 500); v.layoutIfNeeded()
        XCTAssertEqual(box.frame, CGRect(x: 10, y: 20, width: 40, height: 30))
        var (r, g, b, a) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0))
        box.backgroundColor?.getRed(&r, green: &g, blue: &b, alpha: &a)
        for (one, apple) in [(r, 1.01), (g, 0.58), (b, 0.31)] { XCTAssertEqual(one, apple, accuracy: 0.006) }
        XCTAssertEqual([button.titleLabel?.font.pointSize, label.font.pointSize], [17, 18])
        XCTAssertFalse(label.isHighlighted)
        XCTAssertEqual([picture.accessibilityIdentifier, picture.accessibilityLabel], ["star", "favorite"])
        XCTAssertFalse(picture.isOpaque)
        // One of UIKit's that only the file names, and a value of it by its path
        let odd: UIView = at(5)
        XCTAssertTrue(NSStringFromClass(type(of: odd)).hasSuffix("AttributionView"))
        XCTAssertEqual(odd.layer.cornerRadius, 4)
    }
    func testWhatAButtonSaysOfItself() {
        XCTAssertEqual(UIButton(type: .custom).titleColor(for: .normal), .white)
        let b = UIButton(type: .system); b.tintColor = .systemGreen
        XCTAssertEqual(b.titleColor(for: .highlighted), .systemGreen)
        for k in [UIButton.ButtonType.detailDisclosure, .infoLight, .infoDark, .contactAdd] { let b = UIButton(type: k); XCTAssertNil(b.titleLabel); XCTAssertNil(b.imageView); XCTAssertNotNil(b.image(for: .normal)) }
    }
    func testWhatIsAPlaceForOtherScreens() {
        XCTAssertEqual([UIViewController(), UINavigationController(), UITabBarController()].map(\.definesPresentationContext), [false, true, true])
        let t = UITabBarItem(tabBarSystemItem: .search, tag: 0)
        XCTAssertNotNil(t.image)
        let bar = UINavigationBar(); bar.items = [UINavigationItem(title: "Here")]
        XCTAssertEqual([bar.accessibilityIdentifier, UIToolbar().accessibilityIdentifier], ["Here", "Toolbar"])
    }
    /// What the file has for a phone that lies on its side comes when it is turned, and goes again; what the app changed stays.
    func testWhatTheFileHasForAnotherSizeClass() throws {
        let v = try XCTUnwrap(UINib(nibName: "BoardTurns", bundle: bundle).instantiate(withOwner: nil).first as? UIView), c = UIViewController()
        let a = try XCTUnwrap(v.subviews.first as? UILabel), b = try XCTUnwrap(v.subviews.last as? UILabel)
        show(c)
        v.frame = CGRect(x: 0, y: 100, width: 300, height: 200)
        c.view.addSubview(v)
        func turn(_ s: UIUserInterfaceSizeClass) { c.traitOverrides.verticalSizeClass = s; c.updateTraitsIfNeeded(); v.updateTraitsIfNeeded(); v.layoutIfNeeded() }
        turn(.regular)
        XCTAssertEqual([a.frame.minY, a.font.pointSize, b.frame.minY - a.frame.maxY].map { ($0 * 100).rounded() }, [1000, 1700, 800])
        (a.text, b.text, a.alpha) = ("Mine", "Too", 0.5)
        turn(.compact)
        XCTAssertEqual([a.frame.minY, a.font.pointSize, a.alpha].map { ($0 * 100).rounded() }, [4000, 3000, 50])
        XCTAssertEqual(v.subviews, [a])
        turn(.regular)
        XCTAssertEqual([a.frame.minY, a.font.pointSize, b.frame.minY - a.frame.maxY].map { ($0 * 100).rounded() }, [1000, 1700, 800])
        XCTAssertEqual(v.subviews, [a, b])
        XCTAssertEqual([a.text, b.text], ["Mine", "Too"])
    }
    /// A label that got wider, as when the phone is turned, sets its words anew and doesn't stretch them.
    func testAWiderLabelIsDrawnAnew() {
        func label(_ w: CGFloat) -> UILabel { let l = UILabel(frame: CGRect(x: 0, y: 0, width: w, height: 30)); l.text = "THESE"; return l }
        func seen(_ l: UILabel) -> Data { UIGraphicsImageRenderer(bounds: l.bounds).pngData { l.layer.render(in: $0.cgContext) } }
        let grown = label(100)
        let small = seen(grown)
        grown.frame.size.width = 250
        XCTAssertEqual(seen(grown), seen(label(250)))
        XCTAssertNotEqual(seen(grown), small)
    }
    /// One that grows on the way is drawn for where it ends.
    func testALabelThatGrowsIsDrawnForItsEnd() async throws {
        func label(_ w: CGFloat) -> UILabel { let l = UILabel(frame: CGRect(x: 0, y: 200, width: w, height: 30)); l.text = "THESE"; return l }
        func seen(_ l: UILabel) -> Data { UIGraphicsImageRenderer(bounds: l.bounds).pngData { l.layer.render(in: $0.cgContext) } }
        let c = UIViewController(), l = label(100)
        show(c)
        c.view.addSubview(l)
        for _ in 0..<3 { try await Task.sleep(nanoseconds: 30_000_000) }
        func grow() { UIView.animate(withDuration: 0.2) { l.frame.size.width = 250 } }
        grow()
        for _ in 0..<10 { try await Task.sleep(nanoseconds: 40_000_000); _ = UIGraphicsImageRenderer(bounds: c.view.bounds).image { _ in c.view.drawHierarchy(in: c.view.bounds, afterScreenUpdates: false) } }
        XCTAssertEqual(seen(l), seen(label(250)))
    }
    func testAWindowOfNoSizeIsAsLargeAsTheScreen() { XCTAssertEqual(UIWindow().frame, UIScreen.main.bounds) }
    func testATapTakesTheBarsAway() {
        let nav = UINavigationController(rootViewController: UIViewController())
        nav.hidesBarsOnTap = true
        show(nav)
        XCTAssertTrue(nav.barHideOnTapGestureRecognizer.isEnabled)
        XCTAssertEqual(nav.view.gestureRecognizers?.contains(nav.barHideOnTapGestureRecognizer), true)
        nav.hidesBarsOnTap = false
        // It stays where it was, and does nothing.
        XCTAssertTrue(nav.barHideOnTapGestureRecognizer.isEnabled)
        XCTAssertEqual(nav.view.gestureRecognizers?.contains(nav.barHideOnTapGestureRecognizer), true)
    }
    /// Things as a layout places them: a control of segments has a line more than it is lined up by, and a field with a border is higher.
    func testWhatALayoutMakesOfControls() {
        let c = UIViewController(), all = UISegmentedControl(items: ["One", "Two"]), line = UITextField(), bezel = UITextField(), bare = UITextField(), bar = UIProgressView(progressViewStyle: .bar), last = UIView()
        (line.borderStyle, bezel.borderStyle) = (.line, .bezel)
        let views = [all, line, bezel, bare, bar, last]
        for v in views { v.translatesAutoresizingMaskIntoConstraints = false; c.view.addSubview(v); (v as? UITextField)?.font = .systemFont(ofSize: 14); (v as? UITextField)?.text = "Words" }
        var ties = [all.topAnchor.constraint(equalTo: c.view.topAnchor, constant: 100), last.heightAnchor.constraint(equalToConstant: 5)]
        for (a, b) in zip(views, views.dropFirst()) { ties.append(b.topAnchor.constraint(equalTo: a.bottomAnchor)) }
        ties += views.flatMap { [$0.leadingAnchor.constraint(equalTo: c.view.leadingAnchor), $0.widthAnchor.constraint(equalToConstant: 200)] }
        NSLayoutConstraint.activate(ties)
        show(c)
        c.view.layoutIfNeeded()
        func n(_ v: CGFloat) -> Int { Int((v * 100).rounded()) }
        XCTAssertEqual(all.intrinsicContentSize.height, 31)
        XCTAssertEqual(views.map { n($0.frame.minY) }, [10000, 13100, 15767, 18633, 20500, 20667])
        XCTAssertEqual(views.map { n($0.frame.height) }, [3200, 2667, 2867, 1867, 267, 500])
    }
    /// What an app adds to the view of a controller stays where it is while the collection in it scrolls.
    func testACollectionIsInTheViewOfItsController() {
        let c = UICollectionViewController(collectionViewLayout: UICollectionViewFlowLayout())
        XCTAssertTrue(c.collectionView.superview === c.view)
        let own = UICollectionView(frame: CGRect(x: 0, y: 0, width: 100, height: 100), collectionViewLayout: UICollectionViewFlowLayout()), was = c.collectionView
        c.collectionView = own
        XCTAssertTrue(c.collectionView === own && own.superview === c.view)
        XCTAssertNil(was?.superview)
    }
    /// A view of an app's own in a bar is as large as it wants to be, and not as it was made.
    func testAViewInABarHasItsOwnSize() {
        let c = UIViewController(), b = UIButton(type: .system), v = UIView(frame: CGRect(x: 0, y: 0, width: 50, height: 20)), nav = UINavigationController(rootViewController: c)
        b.setTitle("Own", for: .normal)
        b.frame.size = CGSize(width: 90, height: 40)
        c.navigationItem.rightBarButtonItem = UIBarButtonItem(customView: b)
        c.navigationItem.leftBarButtonItem = UIBarButtonItem(customView: v)
        show(nav)
        nav.view.layoutIfNeeded()
        XCTAssertEqual(b.bounds.size, b.intrinsicContentSize)
        XCTAssertEqual(v.bounds.size, CGSize(width: 50, height: 20))
    }
    /// Constraints tell a view of its bounds and its centre, and not of its frame.
    func testAViewHearsWhereConstraintsPutIt() {
        final class Heard: UIView {
            var log: [String] = []
            override var bounds: CGRect { didSet { log.append("bounds \(bounds.width) \(bounds.height)") } }
            override var center: CGPoint { didSet { log.append("center \(center.x) \(center.y)") } }
            override var frame: CGRect { didSet { log.append("frame") } }
        }
        let c = UIViewController(), v = Heard()
        v.translatesAutoresizingMaskIntoConstraints = false
        show(c)
        c.view.addSubview(v)
        v.log = []
        NSLayoutConstraint.activate([v.leadingAnchor.constraint(equalTo: c.view.leadingAnchor, constant: 10), v.topAnchor.constraint(equalTo: c.view.topAnchor, constant: 20), v.widthAnchor.constraint(equalToConstant: 30), v.heightAnchor.constraint(equalToConstant: 40)])
        c.view.layoutIfNeeded()
        XCTAssertEqual(Set(v.log), ["bounds 30.0 40.0", "center 25.0 40.0"])
    }
}
