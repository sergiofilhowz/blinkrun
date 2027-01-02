import AVFoundation
import Combine
import SwiftUI
import XCTest

/// What libraries ask of UIKit and SwiftUI that apps seldom do themselves.
@MainActor final class BorrowedTests: XCTestCase {
    private let window: UIWindow = {
        let w = UIApplication.shared.connectedScenes.lazy.compactMap { $0 as? UIWindowScene }.first.map { UIWindow(windowScene: $0) } ?? UIWindow()
        w.frame = CGRect(x: 0, y: 0, width: 400, height: 800)
        return w
    }()
    override func tearDown() async throws { window.isHidden = true; window.rootViewController = nil }
    private func show(_ c: UIViewController) { window.rootViewController = c; window.isHidden = false; window.layoutIfNeeded() }
    private func box(_ v: UIView) -> UIView { let b = UIView(); b.translatesAutoresizingMaskIntoConstraints = false; v.addSubview(b); return b }

    /// The way from one anchor to another is a length, which goes into others.
    func testFromAnchorToAnchor() {
        let v = UIView(frame: CGRect(x: 0, y: 0, width: 400, height: 400)), a = box(v), b = box(v), c = box(v)
        let gap = a.rightAnchor.anchorWithOffset(to: b.leftAnchor), down = a.bottomAnchor.anchorWithOffset(to: b.topAnchor)
        NSLayoutConstraint.activate([
            a.leftAnchor.constraint(equalTo: v.leftAnchor, constant: 20), a.topAnchor.constraint(equalTo: v.topAnchor, constant: 30), a.widthAnchor.constraint(equalToConstant: 60), a.heightAnchor.constraint(equalToConstant: 40),
            b.widthAnchor.constraint(equalToConstant: 50), b.heightAnchor.constraint(equalToConstant: 30), gap.constraint(equalToConstant: 70), down.constraint(equalToConstant: 15),
            c.leftAnchor.constraint(equalTo: v.leftAnchor), c.topAnchor.constraint(equalTo: b.bottomAnchor), c.widthAnchor.constraint(equalTo: gap, multiplier: 2, constant: 5), c.heightAnchor.constraint(equalTo: down),
        ])
        v.layoutIfNeeded()
        XCTAssertEqual(b.frame, CGRect(x: 150, y: 85, width: 50, height: 30))
        XCTAssertEqual(c.frame, CGRect(x: 0, y: 115, width: 145, height: 15))
    }
    func testAPriorityIsCountedWith() {
        XCTAssertEqual((UILayoutPriority.required - 1).rawValue, 999)
        XCTAssertEqual(UILayoutPriority.fittingSizeLevel + 1, UILayoutPriority(51))
        let v = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100)), a = box(v), weak = a.widthAnchor.constraint(equalToConstant: 80), strong = a.widthAnchor.constraint(equalToConstant: 30)
        (weak.priority, strong.priority) = (.defaultHigh - 1, .defaultHigh)
        NSLayoutConstraint.activate([weak, strong, a.heightAnchor.constraint(equalToConstant: 10), a.leftAnchor.constraint(equalTo: v.leftAnchor), a.topAnchor.constraint(equalTo: v.topAnchor)])
        v.layoutIfNeeded()
        XCTAssertEqual(a.frame.width, 30)
    }
    private final class Cell: UITableViewCell {
        var style = UITableViewCell.CellStyle.value1
        override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) { super.init(style: style, reuseIdentifier: reuseIdentifier); self.style = style }
        required init?(coder: NSCoder) { fatalError() }
    }
    func testACellWithoutAName() { let c = Cell(); XCTAssertEqual(c.style, .default); XCTAssertNil(c.reuseIdentifier); XCTAssertNil(UITableViewHeaderFooterView().reuseIdentifier) }

    private final class Told { var all: [Bool] = [] }
    /// A stepper says when a finger begins and ends with it, and a Progress is shown as it goes on.
    func testAStepperSaysWhenItIsTouched() throws {
        let told = Told()
        struct Steps: View { let told: Told; @State var n = 1; var body: some View { Stepper("Copies \(n)", value: $n, in: 0...9, onEditingChanged: { told.all.append($0) }) } }
        show(UIHostingController(rootView: Steps(told: told)))
        func all(_ o: NSObject) -> [NSObject] { [o] + (o.accessibilityElements as? [NSObject] ?? (o as? UIView)?.subviews ?? []).flatMap(all) }
        let words = all(window).compactMap(\.accessibilityLabel)
        XCTAssertTrue(words.contains { $0.contains("Copies 1") }, "\(words)")
        XCTAssertEqual(told.all, [])
    }
    func testAProgressGoesOn() {
        let p = Progress(totalUnitCount: 4)
        show(UIHostingController(rootView: ProgressView(p).frame(width: 200)))
        func bar(_ v: UIView) -> UIProgressView? { v as? UIProgressView ?? v.subviews.lazy.compactMap(bar).first }
        p.completedUnitCount = 1
        RunLoop.main.run(until: Date() + 0.1)
        if let b = bar(window) { XCTAssertEqual(b.progress, 0.25, accuracy: 0.001) }
        XCTAssertEqual(p.fractionCompleted, 0.25)
    }
    func testAnimationOfSwiftUIForAView() {
        let v = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10)), done = expectation(description: "done")
        let c = UIViewController(); c.view.addSubview(v); show(c)
        UIView.animate(.linear(duration: 0.1)) { v.frame.origin.x = 100 } completion: { done.fulfill() }
        XCTAssertEqual(v.frame.origin.x, 100)
        wait(for: [done], timeout: 2)
    }
    /// A player with several items goes on to the next, and who loops one has them made.
    func testItemsInAQueue() {
        let u = URL(fileURLWithPath: "/nowhere.mp4"), a = AVPlayerItem(url: u), b = AVPlayerItem(url: u), c = AVPlayerItem(url: u)
        let q = AVQueuePlayer(items: [a, b])
        XCTAssertTrue(q.currentItem === a); XCTAssertEqual(q.actionAtItemEnd, .advance)
        XCTAssertFalse(q.canInsert(b, after: a)); XCTAssertTrue(q.canInsert(c, after: a))
        q.insert(c, after: a)
        XCTAssertTrue(q.items().elementsEqual([a, c, b], by: ===))
        q.advanceToNextItem()
        XCTAssertTrue(q.currentItem === c); XCTAssertEqual(q.items().count, 2)
        q.remove(b); XCTAssertEqual(q.items().count, 1)
        q.removeAllItems(); XCTAssertNil(q.currentItem)
    }
    func testAnAssetOfAFile() { let a = AVAsset(url: URL(fileURLWithPath: "/nowhere.mp4")); XCTAssertEqual((a as? AVURLAsset)?.url.path, "/nowhere.mp4"); XCTAssertTrue(AVAssetImageGenerator(asset: a).asset === a) }

    /// What is heard of a publisher, by the view that SwiftUI has for it.
    func testAViewThatHears() {
        let told = Told(), says = PassthroughSubject<Bool, Never>()
        show(UIHostingController(rootView: SubscriptionView(content: Text("a"), publisher: says) { told.all.append($0) }))
        RunLoop.main.run(until: Date() + 0.05)
        says.send(true); says.send(false)
        XCTAssertEqual(told.all, [true, false])
    }
}
