@_spi(Modules) import QuartzCore
import UIKit
import XCTest

/// Screens that come and go as the app itself wants it
@MainActor final class PassTests: XCTestCase {
    private final class Page: UIViewController {
        let name: String, tell: (String) -> Void
        init(_ n: String, _ t: @escaping (String) -> Void) { (name, tell) = (n, t); super.init(nibName: nil, bundle: nil) }
        required init?(coder: NSCoder) { nil }
        override func viewWillAppear(_ a: Bool) { super.viewWillAppear(a); tell("\(name) will") }
        override func viewIsAppearing(_ a: Bool) { super.viewIsAppearing(a); tell("\(name) is") }
        override func viewDidAppear(_ a: Bool) { super.viewDidAppear(a); tell("\(name) did") }
        override func viewWillDisappear(_ a: Bool) { super.viewWillDisappear(a); tell("\(name) goes") }
        override func viewDidDisappear(_ a: Bool) { super.viewDidDisappear(a); tell("\(name) gone") }
    }
    private final class Card: UIPresentationController {
        var tell: (String) -> Void = { _ in }
        let dim = UIView()
        override var frameOfPresentedViewInContainerView: CGRect { let b = containerView!.bounds; return CGRect(x: 0, y: b.height - 300, width: b.width, height: 300) }
        override func presentationTransitionWillBegin() {
            tell("card begins")
            dim.frame = containerView!.bounds
            dim.alpha = 0
            containerView!.insertSubview(dim, at: 0)
            presentedViewController.transitionCoordinator!.animate(alongsideTransition: { _ in self.dim.alpha = 1 })
        }
        override func presentationTransitionDidEnd(_ ok: Bool) { tell("card ends \(ok)") }
        override func dismissalTransitionWillBegin() { tell("card leaves"); presentedViewController.transitionCoordinator!.animate(alongsideTransition: { _ in self.dim.alpha = 0 }) }
        override func dismissalTransitionDidEnd(_ ok: Bool) { tell("card left \(ok)") }
    }
    private final class Mover: NSObject, UIViewControllerTransitioningDelegate, UIViewControllerAnimatedTransitioning {
        var tell: (String) -> Void = { _ in }, moves = true, card = true, hand: UIPercentDrivenInteractiveTransition?
        func presentationController(forPresented c: UIViewController, presenting: UIViewController?, source: UIViewController) -> UIPresentationController? { guard card else { return nil }; let p = Card(presentedViewController: c, presenting: presenting); p.tell = tell; return p }
        func animationController(forPresented c: UIViewController, presenting: UIViewController, source: UIViewController) -> (any UIViewControllerAnimatedTransitioning)? { moves ? self : nil }
        func animationController(forDismissed c: UIViewController) -> (any UIViewControllerAnimatedTransitioning)? { moves ? self : nil }
        func interactionControllerForDismissal(using a: any UIViewControllerAnimatedTransitioning) -> (any UIViewControllerInteractiveTransitioning)? { hand }
        func transitionDuration(using c: (any UIViewControllerContextTransitioning)?) -> TimeInterval { 0.1 }
        func animateTransition(using c: any UIViewControllerContextTransitioning) {
            tell("moves")
            let to = c.viewController(forKey: .to)!
            if let v = c.view(forKey: .to) { v.frame = c.finalFrame(for: to); v.alpha = 0; c.containerView.addSubview(v); UIView.animate(withDuration: 0.1) { v.alpha = 1 } completion: { _ in c.completeTransition(!c.transitionWasCancelled) } }
            else { let v = c.view(forKey: .from)!; UIView.animate(withDuration: 0.1, delay: 0, options: .curveLinear) { v.center.y += 300 } completion: { _ in if c.transitionWasCancelled { v.center.y -= 300 }; c.completeTransition(!c.transitionWasCancelled) } }
        }
        func animationEnded(_ done: Bool) { tell("ended \(done)") }
    }
    private var window: UIWindow!, said: [String] = [], under: Page!, page: Page!, mover: Mover!
    override func setUp() async throws {
        window = .ofThePhone()
        said = []
        under = Page("under") { [unowned self] in said.append($0) }
        page = Page("page") { [unowned self] in said.append($0) }
        mover = Mover()
        mover.tell = { [unowned self] in said.append($0) }
        window.rootViewController = under
        window.makeKeyAndVisible()
        await arrives()
        said = []
        page.modalPresentationStyle = .custom
        page.transitioningDelegate = mover
    }
    override func tearDown() async throws { window.isHidden = true }
    private func wait(_ s: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: s)) }

    func testTheAppMovesItAndSaysWhereItStands() {
        under.present(page, animated: true)
        wait(0.3)
        XCTAssertEqual(said, ["card begins", "page will", "moves", "page is", "card ends true", "page did", "ended true"])
        XCTAssertEqual(page.view.frame, CGRect(x: 0, y: 574, width: 402, height: 300))
        XCTAssertTrue(under.view.window != nil)
        said = []
        page.dismiss(animated: true)
        wait(0.3)
        XCTAssertEqual(said, ["card leaves", "page goes", "moves", "card left true", "page gone", "ended true"])
        XCTAssertNil(under.presentedViewController)
        XCTAssertNil(page.view.superview)
    }
    func testTheSystemMovesItWhereTheAppSays() {
        mover.moves = false
        under.present(page, animated: true)
        wait(0.1)
        XCTAssertNotNil(page.transitionCoordinator)
        XCTAssertGreaterThan(page.view.layer.presentation()!.position.y, 724)
        wait(0.8)
        XCTAssertEqual(page.view.frame, CGRect(x: 0, y: 574, width: 402, height: 300))
        XCTAssertNil(page.transitionCoordinator)
    }
    func testAHandMayLetItComeBack() {
        under.present(page, animated: true)
        wait(0.3)
        said = []
        let hand = UIPercentDrivenInteractiveTransition()
        mover.hand = hand
        page.dismiss(animated: true)
        wait(0.05)
        hand.update(0.5)
        XCTAssertEqual(page.view.layer.presentation()!.position.y, 724 + 150, accuracy: 0.5)
        wait(0.2)
        XCTAssertEqual(page.view.layer.presentation()!.position.y, 724 + 150, accuracy: 0.5)
        hand.cancel()
        wait(0.2)
        XCTAssertEqual(page.view.frame, CGRect(x: 0, y: 574, width: 402, height: 300))
        XCTAssertTrue(under.presentedViewController === page)
        XCTAssertEqual(said, ["card leaves", "page goes", "moves", "card left false", "page will", "page is", "page did", "ended false"])
        page.dismiss(animated: true)
        wait(0.05)
        hand.update(0.5)
        hand.finish()
        wait(0.2)
        XCTAssertNil(under.presentedViewController)
    }

    private func rest(_ s: Double) async { try? await Task.sleep(for: .seconds(s)) }
    /// One screen after another in a stack, as its delegate moves them
    private final class Guide: NSObject, UINavigationControllerDelegate {
        let mover: Mover, tell: (String) -> Void
        init(_ m: Mover, _ f: @escaping (String) -> Void) { (mover, tell) = (m, f) }
        func navigationController(_ n: UINavigationController, animationControllerFor o: UINavigationController.Operation, from: UIViewController, to: UIViewController) -> (any UIViewControllerAnimatedTransitioning)? { tell("who moves \(o.rawValue)"); return mover }
        func navigationController(_ n: UINavigationController, interactionControllerFor a: any UIViewControllerAnimatedTransitioning) -> (any UIViewControllerInteractiveTransitioning)? { mover.hand }
        func navigationController(_ n: UINavigationController, willShow c: UIViewController, animated: Bool) { tell("will show \(n.viewControllers.count)") }
        func navigationController(_ n: UINavigationController, didShow c: UIViewController, animated: Bool) { tell("did show \(n.viewControllers.count)") }
    }
    func testAStackMovesAsItsDelegateSays() async {
        let n = UINavigationController(rootViewController: under), g = Guide(mover) { [unowned self] in said.append($0) }
        window.rootViewController = n
        await arrives()
        n.delegate = g
        said = []
        n.pushViewController(page, animated: true)
        XCTAssertEqual(said, ["who moves 1"], "it is asked at once")
        await rest(0.3)
        XCTAssertEqual(said, ["who moves 1", "under goes", "page will", "will show 2", "moves", "page is", "under gone", "page did", "did show 2", "ended true"])
        XCTAssertNil(under.view.superview)
        // A hand lets the upper one come back.
        let hand = UIPercentDrivenInteractiveTransition()
        mover.hand = hand
        n.popViewController(animated: true)
        await arrives()
        hand.update(0.5)
        XCTAssertEqual(n.transitionCoordinator?.percentComplete, 0.5)
        said = []
        hand.cancel()
        await rest(0.4)
        XCTAssertEqual(said, ["under goes", "under gone", "page will", "page is", "page did", "will show 2", "did show 2", "ended false"])
        XCTAssertTrue(n.topViewController === page && page.view.window != nil && page.parent === n)
        mover.hand = nil
        n.popViewController(animated: true)
        await rest(0.3)
        XCTAssertTrue(page.parent == nil && page.view.window == nil && under.view.window != nil)
    }
    /// What goes along with a system's own motion can be said as soon as that is asked for.
    func testSomethingGoesAlong() async {
        let n = UINavigationController(rootViewController: under)
        window.rootViewController = n
        await arrives()
        n.pushViewController(page, animated: true)
        var all: [String] = []
        XCTAssertNotNil(n.transitionCoordinator)
        _ = n.transitionCoordinator?.animate(alongsideTransition: { _ in all.append("along") }, completion: { _ in all.append("over") })
        await rest(0.6)
        XCTAssertEqual(all, ["along", "over"])
        XCTAssertNil(n.transitionCoordinator)
        let sheet = UIViewController()
        page.present(sheet, animated: true)
        _ = sheet.transitionCoordinator?.animate(alongsideTransition: { [self] c in page.view.alpha = 0.5; all.append("along \(c.presentationStyle.rawValue)") }, completion: { _ in all.append("over") })
        await rest(0.1)
        XCTAssertLessThan(page.view.layer.presentation()!.opacity, 1)
        XCTAssertGreaterThan(page.view.layer.presentation()!.opacity, 0.5)
        await rest(0.6)
        XCTAssertEqual(all, ["along", "over", "along 2", "over"])
    }
    /// What a push takes along moves by the same spring, and who is there then can still ask for the one that took it along. Measured at Apple's.
    func testWhatAPushTakesAlong() async {
        final class One: UIViewController {
            let mark = UIView(frame: CGRect(x: 0, y: 100, width: 10, height: 10))
            var said: [String] = []
            override func viewDidLoad() { super.viewDidLoad(); view.addSubview(mark) }
            override func viewWillAppear(_ a: Bool) {
                super.viewWillAppear(a)
                transitionCoordinator?.animate { [self] in mark.frame.origin.y = 200; said.append("along \($0.isInterruptible)") } completion: { [self] in said.append("over \($0.isInterruptible) \($0.percentComplete)") }
            }
            override func viewDidAppear(_ a: Bool) { super.viewDidAppear(a); said.append("there \(transitionCoordinator.map { "\($0.isInterruptible)" } ?? "nil")") }
        }
        let n = UINavigationController(rootViewController: UIViewController()), b = One(), w = UIWindow.ofThePhone()
        w.rootViewController = n
        w.makeKeyAndVisible()
        w.layoutIfNeeded()
        n.pushViewController(b, animated: true)
        try? await Task.sleep(for: .milliseconds(20))
        XCTAssertEqual((b.mark.layer.animation(forKey: "position") as? CASpringAnimation)?.duration ?? 0, 0.45, accuracy: 0.001)
        try? await Task.sleep(for: .milliseconds(700))
        XCTAssertEqual(b.said, ["along false", "there true", "over true 0.0"])
        XCTAssertNil(n.transitionCoordinator)
        w.isHidden = true
    }
}
