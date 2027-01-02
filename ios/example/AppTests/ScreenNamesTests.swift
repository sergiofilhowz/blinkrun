@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
import XCTest

/// What few screens and menus say: that it is asked for when it is needed, and that it has the effect that it is meant to have.
@MainActor final class ScreenNamesTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone(); window.rootViewController = UIViewController(); window.makeKeyAndVisible() }
    override func tearDown() async throws { window.endEditing(true); window.isHidden = true }
    private func find(_ label: String, in v: UIView) -> UIView? {
        if v.accessibilityLabel == label, !v.isHidden { return v }
        for one in v.subviews.reversed() { if let r = find(label, in: one) { return r } }
        return nil
    }
    private func touch(_ p: CGPoint, taps: Int = 1) { let f = Finger(p, in: window, taps: taps); f.down(); f.up() }
    private func press(_ label: String) throws { let v = try XCTUnwrap(find(label, in: window), label), r = v.convert(v.bounds, to: window); touch(CGPoint(x: r.midX, y: r.midY)) }

    // MARK: Menus

    private final class Page: UITextView {
        var did: [String] = []
        override func buildMenu(with b: any UIMenuBuilder) {
            super.buildMenu(with: b)
            guard b.system == .context else { return }
            b.insertElements([UIAction(title: "Shout") { [unowned self] _ in did.append("shouted") }], atStartOfMenu: .standardEdit)
            b.insertSibling(UIMenu(title: "", options: .displayInline, children: [UICommand(title: "Whisper", action: #selector(whisper), propertyList: "low"), UICommand(title: "Nobody's", action: #selector(Lone.nobody))]), afterMenu: .standardEdit)
            b.remove(command: #selector(copy(_:)))
        }
        override func validate(_ c: UICommand) { super.validate(c); if c.action == #selector(whisper) { did.append("asked of \(c.propertyList ?? "")") } }
        @objc func whisper(_ s: Any?) { did.append("whispered \((s as? UICommand)?.propertyList ?? "")") }
    }
    private final class Lone: NSObject { @objc func nobody() {} }
    /// The view with the focus has a say in the menu of its text, and a command is there only if somebody does it.
    func testAViewBuildsTheMenuOfItsText() throws {
        let t = Page(frame: CGRect(x: 16, y: 80, width: 370, height: 130))
        (t.text, t.font) = ("The quick brown fox", .systemFont(ofSize: 17))
        window.rootViewController!.view.addSubview(t)
        window.layoutIfNeeded()
        touch(CGPoint(x: 75, y: 98)); touch(CGPoint(x: 75, y: 98), taps: 2)
        XCTAssertNotNil(find("Cut", in: window))
        XCTAssertNil(find("Copy", in: window))
        try press("Shout")
        XCTAssertEqual(t.did, ["asked of low", "shouted"])
        touch(CGPoint(x: 75, y: 98)); touch(CGPoint(x: 75, y: 98), taps: 2)
        for _ in 0..<4 where find("Whisper", in: window) == nil { try press("Forward") }
        XCTAssertNil(find("Nobody's", in: window))
        try press("Whisper")
        XCTAssertEqual(t.did.last, "whispered low")
    }
    func testElementsOfMenusByTheirLongNames() {
        let a = UIAction(title: "One", subtitle: "small", image: nil, selectedImage: nil, identifier: .paste, discoverabilityTitle: "said", attributes: .destructive, state: .on) { _ in }
        XCTAssertEqual([a.title, a.subtitle, a.discoverabilityTitle, a.identifier.rawValue], ["One", "small", "said", UIAction.Identifier.paste.rawValue])
        let k = UIKeyCommand(title: "Save", image: nil, action: #selector(UIResponderStandardEditActions.copy(_:)), input: "s", modifierFlags: .command, propertyList: 3, alternates: [UICommandAlternate(title: "Save As", action: #selector(UIResponderStandardEditActions.cut(_:)), modifierFlags: .alternate)])
        XCTAssertEqual([k.input, k.title, k.alternates.first?.title], ["s", "Save", "Save As"])
        XCTAssertEqual(k.modifierFlags, .command)
        XCTAssertEqual(k.propertyList as? Int, 3)
        let m = UIMenu(title: "All", subtitle: "two", children: [a, k])
        XCTAssertEqual(m.replacingChildren([a]).subtitle, "two")
    }
    private final class Host: UIViewController {
        override func provider(for e: UIDeferredMenuElement) -> UIDeferredMenuElement.Provider? { .init { $0([UIAction(title: "from the screen") { _ in }]) } }
    }
    /// An element that is filled by whoever has the focus
    func testAnElementThatTheFocusFills() async throws {
        let c = Host(), b = UIButton(frame: CGRect(x: 100, y: 300, width: 100, height: 44))
        window.rootViewController = c
        b.setTitle("open", for: .normal)
        (b.menu, b.showsMenuAsPrimaryAction) = (UIMenu(children: [UIDeferredMenuElement.usingFocus(identifier: .init("x"))]), true)
        c.view.addSubview(b)
        window.layoutIfNeeded()
        touch(CGPoint(x: 150, y: 322))
        await until { find("from the screen", in: window) != nil }
        XCTAssertNotNil(find("from the screen", in: window))
    }

    // MARK: Who does what an action says

    private final class Below: UIViewController {
        var takes = true, did = 0
        override var performsActionsWhilePresentingModally: Bool { takes }
        @objc func refreshAll() { did += 1 }
    }
    func testAScreenUnderAnotherMayLeaveActionsAlone() async {
        let b = Below(), over = UIViewController(), f = UITextField(frame: CGRect(x: 20, y: 100, width: 200, height: 40))
        window.rootViewController = b
        over.modalPresentationStyle = .fullScreen
        over.view.addSubview(f)
        b.present(over, animated: false)
        await until { over.viewIfLoaded?.window != nil }
        f.becomeFirstResponder()
        XCTAssert(f.target(forAction: #selector(Below.refreshAll), withSender: nil) as AnyObject? === b)
        b.takes = false
        XCTAssertNil(f.target(forAction: #selector(Below.refreshAll), withSender: nil))
        b.dismiss(animated: false)
    }

    // MARK: Screens

    private final class Lazy: UIViewController {
        @ViewLoading var title2: UILabel
        override func viewDidLoad() { super.viewDidLoad(); title2 = UILabel(); title2.text = "there" }
    }
    func testAPropertyThatWantsTheViewLoadsIt() {
        let c = Lazy()
        XCTAssertFalse(c.isViewLoaded)
        XCTAssertEqual(c.title2.text, "there")
        XCTAssertTrue(c.isViewLoaded)
    }
    private final class Edges: UIViewController { var n = 0; override func viewLayoutMarginsDidChange() { super.viewLayoutMarginsDidChange(); n += 1 } }
    func testAScreenHearsOfTheMarginsOfItsView() {
        let c = Edges()
        window.rootViewController = c
        window.layoutIfNeeded()
        let was = c.n
        c.view.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 30, leading: 30, bottom: 30, trailing: 30)
        window.layoutIfNeeded()
        XCTAssertGreaterThan(c.n, was)
    }
    /// What is smaller than where it is scrolled stands where it was said, until it is larger.
    func testWhereWhatIsSmallStands() {
        let s = UIScrollView(frame: CGRect(x: 0, y: 100, width: 300, height: 200))
        s.contentInsetAdjustmentBehavior = .never
        window.rootViewController!.view.addSubview(s)
        s.contentSize = CGSize(width: 100, height: 50)
        s.contentAlignmentPoint = CGPoint(x: 0.5, y: 1)
        window.layoutIfNeeded()
        XCTAssertEqual(s.contentOffset, CGPoint(x: -100, y: -150))
        s.contentSize = CGSize(width: 300, height: 400)
        window.layoutIfNeeded()
        XCTAssertGreaterThanOrEqual(s.contentOffset.y, 0)
    }
    func testWhatWaitsForALayoutMovesAlong() {
        let v = UIView(frame: CGRect(x: 0, y: 100, width: 100, height: 100)), in2 = UIView()
        in2.translatesAutoresizingMaskIntoConstraints = false
        v.addSubview(in2)
        let w = in2.widthAnchor.constraint(equalToConstant: 20)
        NSLayoutConstraint.activate([w, in2.heightAnchor.constraint(equalToConstant: 20), in2.leftAnchor.constraint(equalTo: v.leftAnchor), in2.topAnchor.constraint(equalTo: v.topAnchor)])
        window.rootViewController!.view.addSubview(v)
        window.layoutIfNeeded()
        UIView.animate(withDuration: 1, delay: 0, options: .flushUpdates) { w.constant = 80 }
        XCTAssertEqual(in2.frame.width, 80)
        XCTAssertNotNil(in2.layer.animationKeys())
    }
    /// A bar's button says where it is while its bar is seen.
    func testWhereAButtonOfABarIs() {
        let c = UIViewController(), i = UIBarButtonItem(title: "Edit", primaryAction: UIAction { _ in })
        c.navigationItem.rightBarButtonItem = i
        window.rootViewController = UINavigationController(rootViewController: c)
        window.layoutIfNeeded()
        let r = i.frame(in: window)
        XCTAssertEqual(r.map { $0.midX > window.bounds.midX && $0.minY > 50 && $0.maxY < 120 }, true, "\(r as Any)")
        XCTAssertNil(UIBarButtonItem(title: "x").frame(in: window))
    }

    // MARK: Traits and sheets

    func testTheDirectionOfWords() {
        XCTAssertEqual(UITraitCollection().layoutDirection, .unspecified)
        XCTAssertEqual(window.traitCollection.layoutDirection, .leftToRight)
        XCTAssertEqual(UITraitCollection(layoutDirection: .rightToLeft).layoutDirection, .rightToLeft)
    }
    /// A height of a sheet may go by what the place is like that it comes up in.
    func testAHeightThatGoesByTheTraits() async {
        let c = UIViewController()
        var said: UIUserInterfaceStyle?, most: CGFloat = 0
        window.overrideUserInterfaceStyle = .dark
        c.sheetPresentationController?.detents = [.custom { said = $0.containerTraitCollection.userInterfaceStyle; most = $0.maximumDetentValue; return 300 }]
        window.rootViewController!.present(c, animated: false)
        await until { c.viewIfLoaded?.window != nil && said != nil }
        XCTAssertEqual(said, .dark)
        XCTAssertGreaterThan(most, 600)
        c.dismiss(animated: false)
    }
    /// Measured: what stands in a corner of the screen keeps as far from its edge as the corner's round goes in there.
    func testWhatIsKeptFreeInRoundCorners() {
        let v = UIView()
        window.rootViewController!.view.addSubview(v)
        func sides(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> [CGFloat] {
            v.frame = CGRect(x: x, y: y, width: w, height: h)
            window.layoutIfNeeded()
            return [UIView.LayoutRegion.AdaptivityAxis.horizontal, .vertical].map { v.edgeInsets(for: .safeArea(cornerAdaptation: $0)) }.flatMap { [$0.right, $0.bottom].map { ($0 * 1000).rounded() / 1000 } }
        }
        XCTAssertEqual(sides(387, 0, 15, 874), [2.333, 34, 0, 34])
        XCTAssertEqual(sides(282, 0, 120, 874), [17.667, 34, 0, 34])
        XCTAssertEqual(sides(0, 0, 402, 844), [18, 4, 0, 9.333])
        XCTAssertEqual(sides(0, 0, 402, 824), [18, 0, 0, 3.667])
        XCTAssertEqual(sides(325, 0, 15, 874), [0, 34, 0, 34])
        v.frame = CGRect(x: 0, y: 0, width: 402, height: 844)
        let g = v.layoutGuide(for: .safeArea(cornerAdaptation: .vertical))
        window.layoutIfNeeded()
        XCTAssertEqual(g.layoutFrame.maxY, 844 - 28.0 / 3, accuracy: 0.01)
    }
}
