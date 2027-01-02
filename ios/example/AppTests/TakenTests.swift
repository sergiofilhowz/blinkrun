@_spi(Fingers) import UIKit
import XCTest

/// A finger that takes a sheet away: who is told of it, and when.
@MainActor final class TakenTests: XCTestCase {
    private final class Page: UIViewController {
        var told: [String] = []
        override func viewWillDisappear(_ a: Bool) {
            super.viewWillDisappear(a)
            told.append("goes \(isBeingDismissed) \(transitionCoordinator?.isInteractive ?? false)")
            transitionCoordinator?.animate(alongsideTransition: { _ in self.view.alpha = 0.5 }) { self.told.append("over \($0.isCancelled)") }
            transitionCoordinator?.notifyWhenInteractionChanges { self.told.append("lets go \($0.isCancelled)") }
        }
        override func viewWillAppear(_ a: Bool) { super.viewWillAppear(a); told.append("comes") }
        override func viewDidAppear(_ a: Bool) { super.viewDidAppear(a); told.append("there") }
        override func viewDidDisappear(_ a: Bool) { super.viewDidDisappear(a); told.append("away") }
    }
    private final class Hears: NSObject, UISheetPresentationControllerDelegate {
        let page: Page, may: Bool
        init(_ p: Page, _ m: Bool) { (page, may) = (p, m) }
        func presentationControllerShouldDismiss(_ c: UIPresentationController) -> Bool { page.told.append("may it"); return may }
        func presentationControllerWillDismiss(_ c: UIPresentationController) { page.told.append("will") }
        func presentationControllerDidDismiss(_ c: UIPresentationController) { page.told.append("did") }
        func presentationControllerDidAttemptToDismiss(_ c: UIPresentationController) { page.told.append("tried") }
        func sheetPresentationControllerDidChangeSelectedDetentIdentifier(_ s: UISheetPresentationController) { page.told.append("height") }
    }
    private func pulls(by far: CGFloat, may: Bool = true, locked: Bool = false, _ body: (Page) async -> Void) async {
        let w = UIWindow.ofThePhone(), root = UIViewController(), page = Page(), h = Hears(page, may)
        w.rootViewController = root; w.makeKeyAndVisible(); w.layoutIfNeeded()
        page.view.backgroundColor = .white; page.isModalInPresentation = locked; page.presentationController!.delegate = h
        root.present(page, animated: false); await until { page.told.contains("there") }; w.layoutIfNeeded()
        page.told = []
        let f = Finger(CGPoint(x: 200, y: 200), in: w)
        f.down(at: 0)
        for i in 1...20 { f.move(to: CGPoint(x: 200, y: 200 + far * CGFloat(i) / 20), at: Double(i) / 30) }
        f.move(to: CGPoint(x: 200, y: 200 + far), at: 1); f.move(to: CGPoint(x: 200, y: 200 + far), at: 1.1)
        f.up(at: 1.2)
        await body(page)
        if page.presentingViewController != nil { root.dismiss(animated: false) }
        w.isHidden = true
    }
    func testItGoes() async {
        await pulls(by: 560) { p in
            XCTAssertEqual(p.told, ["may it", "will", "goes true true", "may it", "lets go false"])
            await until { p.told.contains("over false") }
            XCTAssertEqual(p.told.suffix(3), ["away", "did", "over false"]); XCTAssertNil(p.presentingViewController); XCTAssertEqual(p.view.alpha, 0.5)
        }
    }
    func testItStays() async {
        await pulls(by: 70) { p in
            XCTAssertEqual(p.told, ["may it", "will", "goes true true", "height", "lets go true"])
            await until { p.told.contains("over true") }
            XCTAssertEqual(p.told.suffix(3), ["comes", "there", "over true"]); XCTAssertNotNil(p.presentingViewController); XCTAssertFalse(p.isBeingDismissed); XCTAssertEqual(p.view.alpha, 1)
        }
    }
    func testItMayNot() async {
        await pulls(by: 560, may: false) { XCTAssertEqual($0.told, ["may it", "height", "tried"]) }
        await pulls(by: 560, locked: true) { XCTAssertEqual($0.told, ["height", "tried"]) }
        await pulls(by: 70, locked: true) { XCTAssertEqual($0.told, []) }
    }
}
