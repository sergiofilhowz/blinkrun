@_spi(Fingers) @_spi(Modules) import UIKit
import SwiftUI
import XCTest
import LinkPresentation
@testable import App

/// What delegates hear that few apps write but some do: of popovers that stay or take another way, of drags, and of insets.
@MainActor final class DelegateTests: XCTestCase {
    private var window: UIWindow!, root: UIViewController!, source: UIButton!
    override func setUp() async throws {
        (window, root) = (.ofThePhone(), UIViewController())
        source = UIButton(configuration: .filled())
        source.frame = CGRect(x: 150, y: 400, width: 100, height: 40)
        window.rootViewController = root
        window.makeKeyAndVisible()
        root.view.addSubview(source)
        window.layoutIfNeeded()
    }
    override func tearDown() async throws { window.isHidden = true }
    private func wait(_ t: TimeInterval) { RunLoop.main.run(until: Date(timeIntervalSinceNow: t)) }

    private final class Says: NSObject, UIPopoverPresentationControllerDelegate {
        let style: UIModalPresentationStyle, other: ((UIViewController) -> UIViewController)?
        var said: [String] = []
        init(_ s: UIModalPresentationStyle, _ o: ((UIViewController) -> UIViewController)? = nil) { (style, other) = (s, o) }
        func adaptivePresentationStyle(for c: UIPresentationController, traitCollection: UITraitCollection) -> UIModalPresentationStyle { style }
        func presentationController(_ c: UIPresentationController, viewControllerForAdaptivePresentationStyle s: UIModalPresentationStyle) -> UIViewController? { said.append("other for \(s.rawValue)"); return other?(c.presentedViewController) }
        func presentationController(_ c: UIPresentationController, willPresentWithAdaptiveStyle s: UIModalPresentationStyle, transitionCoordinator: (any UIViewControllerTransitionCoordinator)?) { said.append("as \(s.rawValue)") }
        func prepareForPopoverPresentation(_ p: UIPopoverPresentationController) { said.append("prepares") }
    }
    private func present(_ d: Says, _ set: (UIPopoverPresentationController) -> Void = { _ in }) -> UIViewController {
        let c = UIViewController()
        (c.modalPresentationStyle, c.preferredContentSize) = (.popover, CGSize(width: 120, height: 90))
        (c.popoverPresentationController!.sourceView, c.popoverPresentationController!.delegate) = (source, d)
        set(c.popoverPresentationController!)
        root.present(c, animated: false)
        wait(0.05)
        return c
    }
    private func place(_ v: UIView) -> CGRect { v.convert(v.bounds, to: nil) }

    func testAPopoverThatStaysOneIsPrepared() {
        let d = Says(.none), c = present(d)
        XCTAssertEqual(d.said, ["as -1", "prepares"])
        XCTAssertEqual(place(c.view).size, CGSize(width: 120, height: 90))
    }
    func testAPopoverMayCoverTheScreen() {
        let d = Says(.overFullScreen), c = present(d)
        XCTAssertEqual(place(c.view), window.bounds)
        XCTAssertEqual(d.said.last, "as 5")
    }
    /// The usual one: in a stack of its own, for the buttons of a bar.
    func testAnotherControllerMayComeInItsPlace() {
        let d = Says(.fullScreen) { UINavigationController(rootViewController: $0) }, c = present(d)
        XCTAssertEqual(d.said.first, "other for 0")
        XCTAssertTrue(root.presentedViewController is UINavigationController)
        XCTAssertTrue(root.presentedViewController === c.navigationController)
        XCTAssertTrue(c.presentingViewController === root)
        c.dismiss(animated: false)
        wait(0.05)
        XCTAssertNil(root.presentedViewController)
    }
    func testAnArrowPointsOnlyWhereItMay() {
        for (way, holds) in [(.up, { $0.minY >= 440 }), (.down, { $0.maxY <= 400 }), (.left, { $0.minX >= 250 }), (.right, { $0.maxX <= 150 })] as [(UIPopoverArrowDirection, (CGRect) -> Bool)] {
            let c = present(Says(.none)) { $0.permittedArrowDirections = way }, r = place(c.view)
            XCTAssertTrue(holds(r), "\(way.rawValue) \(r)")
            XCTAssertEqual(c.popoverPresentationController!.arrowDirection, way)
            c.dismiss(animated: false)
            wait(0.05)
        }
    }

    /// Where Apple's has them on the same phone: the side where there is room, where the middle is, and where its own middle is nearer.
    func testWhereABalloonGoes() {
        func says(_ w: CGFloat, _ h: CGFloat, _ x: CGFloat, _ y: CGFloat, _ from: CGSize = CGSize(width: 42, height: 20), _ ways: UIPopoverArrowDirection = .any) -> String {
            let c = present(Says(.none)) { p in p.presentedViewController.preferredContentSize = CGSize(width: w, height: h); (p.sourceView, p.sourceRect, p.permittedArrowDirections) = (root.view, CGRect(origin: CGPoint(x: x, y: y), size: from), ways) }
            let p = c.popoverPresentationController!, r = place(c.view), f = p.frameOfPresentedViewInContainerView
            defer { c.dismiss(animated: false); wait(0.03) }
            XCTAssertEqual(f.width - r.width + f.height - r.height, p.arrowDirection == [] ? 0 : 13, accuracy: 0.01)
            return "\(p.arrowDirection.rawValue): \([r.minX, r.minY, r.width, r.height].map { Int($0.rounded()) })"
        }
        XCTAssertEqual(says(126, 68, 10, 80), "4: [65, 62, 126, 68]")
        XCTAssertEqual(says(126, 68, 180, 80), "1: [138, 113, 126, 68]")
        XCTAssertEqual(says(126, 68, 180, 430), "2: [138, 349, 126, 68]")
        XCTAssertEqual(says(100, 103, 180, 430), "4: [235, 388, 100, 103]")
        XCTAssertEqual(says(100, 103, 340, 80), "1: [292, 113, 100, 103]")
        XCTAssertEqual(says(68, 68, 180, 131), "4: [235, 107, 68, 68]")
        XCTAssertEqual(says(320, 200, 340, 430), "8: [10, 340, 320, 200]")
        XCTAssertEqual(says(90, 400, 340, 700), "8: [237, 440, 90, 400]")
        XCTAssertEqual(says(126, 68, 180, 131, CGSize(width: 42, height: 20), .down), "2: [138, 62, 126, 56]")
        XCTAssertEqual(says(320, 200, 180, 800, CGSize(width: 42, height: 20), [.up, .left]), "4: [214, 640, 178, 200]")
        XCTAssertEqual(says(126, 68, 0, 62, CGSize(width: 402, height: 778)), "0: [10, 62, 126, 68]")
    }
    /// SwiftUI's has its arrow where it is told, however little room there is, and comes from a part of the view or a point of it.
    func testWhereSwiftUIsBalloonGoes() {
        func says(_ y: CGFloat, _ anchor: PopoverAttachmentAnchor, _ edge: Edge?) -> String {
            let v = Color.red.frame(width: 42, height: 20).popover(isPresented: .constant(true), attachmentAnchor: anchor, arrowEdge: edge) { Color.green.frame(width: 126, height: 68).presentationCompactAdaptation(.popover) }.position(x: 201, y: y).ignoresSafeArea()
            window.rootViewController = UIHostingController(rootView: v)
            wait(0.6)
            guard let c = window.rootViewController?.presentedViewController else { return "none" }
            let r = place(c.view)
            defer { c.dismiss(animated: false); wait(0.03) }
            return "\(c.popoverPresentationController!.arrowDirection.rawValue): \([r.minX, r.minY, r.height].map { Int($0.rounded()) })"
        }
        XCTAssertEqual(says(440, .rect(.bounds), nil), "2: [138, 349, 68]")
        XCTAssertEqual(says(440, .rect(.bounds), .top), "1: [138, 463, 68]")
        XCTAssertEqual(says(141, .rect(.bounds), .bottom), "2: [138, 62, 56]")
        XCTAssertEqual(says(440, .rect(.bounds), .trailing), "8: [41, 406, 68]")
        XCTAssertEqual(says(440, .point(.topLeading), nil), "2: [117, 349, 68]")
        XCTAssertEqual(says(440, .rect(.rect(CGRect(x: 0, y: 0, width: 10, height: 10))), nil), "2: [122, 349, 68]")
    }
    /// A question that says nothing is no higher than its answers.
    func testAQuestionWithoutWords() {
        let c = UIAlertController(title: nil, message: nil, preferredStyle: .alert)
        for t in ["Good", "Other"] { c.addAction(UIAlertAction(title: t, style: .default)) }
        root.present(c, animated: false)
        wait(0.05)
        XCTAssertEqual(place(c.view), CGRect(x: 41, y: 411, width: 320, height: 80))
    }

    private final class Ends: NSObject, UIDragInteractionDelegate, UIDropInteractionDelegate {
        var said: [String] = []
        func dragInteraction(_ i: UIDragInteraction, itemsForBeginning: any UIDragSession) -> [UIDragItem] { [UIDragItem(itemProvider: NSItemProvider(object: "a" as NSString))] }
        func dragInteraction(_ i: UIDragInteraction, willAnimateLiftWith a: any UIDragAnimating, session: any UIDragSession) { said.append("lifts"); a.addCompletion { _ in self.said.append("lifted") } }
        func dragInteraction(_ i: UIDragInteraction, sessionWillBegin: any UIDragSession) { said.append("begins") }
        func dragInteraction(_ i: UIDragInteraction, sessionAllowsMoveOperation: any UIDragSession) -> Bool { false }
        func dragInteraction(_ i: UIDragInteraction, sessionIsRestrictedToDraggingApplication: any UIDragSession) -> Bool { true }
        func dragInteraction(_ i: UIDragInteraction, session: any UIDragSession, didEndWith o: UIDropOperation) { said.append("ended \(o.rawValue)") }
        func dragInteraction(_ i: UIDragInteraction, sessionDidTransferItems: any UIDragSession) { said.append("given") }
        func dragInteraction(_ i: UIDragInteraction, item: UIDragItem, willAnimateCancelWith a: any UIDragAnimating) { said.append("goes back"); a.addCompletion { _ in self.said.append("is back") } }
        func dropInteraction(_ i: UIDropInteraction, sessionDidUpdate: any UIDropSession) -> UIDropProposal { UIDropProposal(operation: .copy) }
        func dropInteraction(_ i: UIDropInteraction, performDrop s: any UIDropSession) { said.append("drops move \(s.allowsMoveOperation) only here \(s.isRestrictedToDraggingApplication)") }
        func dropInteraction(_ i: UIDropInteraction, previewForDropping: UIDragItem, withDefault d: UITargetedDragPreview) -> UITargetedDragPreview? { said.append("lands at \(Int(d.target.center.x)),\(Int(d.target.center.y))"); return d }
        func dropInteraction(_ i: UIDropInteraction, item: UIDragItem, willAnimateDropWith a: any UIDragAnimating) { a.addAnimations { self.said.append("moves along") } }
    }
    func testADragTellsOfAllItsSteps() {
        let d = Ends(), from = UIView(frame: CGRect(x: 0, y: 100, width: 200, height: 80)), to = UIView(frame: CGRect(x: 0, y: 600, width: 400, height: 100))
        root.view.addSubview(from); root.view.addSubview(to)
        from.addInteraction(UIDragInteraction(delegate: d)); to.addInteraction(UIDropInteraction(delegate: d))
        func carry(_ p: CGPoint) {
            let f = Finger(CGPoint(x: 100, y: 140), in: window)
            f.down(); wait(1.2)
            for i in 1...8 { f.move(to: CGPoint(x: 100 + (p.x - 100) * CGFloat(i) / 8, y: 140 + (p.y - 140) * CGFloat(i) / 8)); wait(0.01) }
            f.up(); wait(0.7)
        }
        carry(CGPoint(x: 150, y: 650))
        XCTAssertEqual(d.said, ["lifts", "begins", "lifted", "drops move false only here true", "lands at 150,650", "moves along", "ended 2", "given"])
        d.said = []
        carry(CGPoint(x: 150, y: 400))
        XCTAssertEqual(d.said, ["lifts", "begins", "lifted", "goes back", "is back", "ended 0"])
    }

    func testAScrollViewTellsOfItsInsets() {
        final class Told: NSObject, UIScrollViewDelegate { var tops: [CGFloat] = []; func scrollViewDidChangeAdjustedContentInset(_ s: UIScrollView) { tops.append(s.adjustedContentInset.top) } }
        let t = Told(), s = UIScrollView(frame: CGRect(x: 0, y: 300, width: 100, height: 100))
        root.view.addSubview(s); window.layoutIfNeeded()
        s.delegate = t
        s.contentInset.top = 30
        s.contentInset.top = 30
        XCTAssertEqual(t.tops, [30])
    }

    /// The head of the sheet that shares says what the app says of what it shares.
    func testTheHeadOfAShareSheetIsIntroduced() {
        final class Source: NSObject, UIActivityItemSource {
            func activityViewControllerPlaceholderItem(_ c: UIActivityViewController) -> Any { "words" }
            func activityViewController(_ c: UIActivityViewController, itemForActivityType: UIActivity.ActivityType?) -> Any? { "words" }
            func activityViewControllerLinkMetadata(_ c: UIActivityViewController) -> LPLinkMetadata? { let m = LPLinkMetadata(); (m.title, m.originalURL) = ("My trip", URL(string: "https://example.com/a")); return m }
        }
        let c = UIActivityViewController(activityItems: [Source()], applicationActivities: nil)
        root.present(c, animated: false); wait(0.05)
        let said = Asked.tree().map(\.label)
        XCTAssertTrue(said.contains("My trip"), "\(said)"); XCTAssertTrue(said.contains("example.com"))
    }
}
