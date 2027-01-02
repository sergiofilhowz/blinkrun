@_spi(Fingers) @_spi(Modules) import UIKit
import SwiftUI
import XCTest

/// Names that an app seldom has, each doing what Apple's documentation says of it
@MainActor final class FewNamesTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone(); window.rootViewController = UIViewController(); window.backgroundColor = .white; window.makeKeyAndVisible() }
    override func tearDown() async throws { window.endEditing(true); window.isHidden = true }
    private func colour(_ v: UIView, _ x: CGFloat, _ y: CGFloat) -> [UInt8] { Pixels(UIGraphicsImageRenderer(bounds: v.bounds).image { v.layer.render(in: $0.cgContext) }).at(x, y) }

    // MARK: Tabs and columns

    private final class Hears: NSObject, UITabBarControllerDelegate, UISplitViewControllerDelegate {
        var heard: [String] = []
        func tabBarController(_ t: UITabBarController, didSelectTab tab: UITab, previousTab: UITab?) { heard.append("\(previousTab?.title ?? "-") to \(tab.title)") }
        func splitViewController(_ s: UISplitViewController, willShow c: UISplitViewController.Column) { heard.append("will show \(c.rawValue)") }
        func splitViewController(_ s: UISplitViewController, didShow c: UISplitViewController.Column) { heard.append("did show \(c.rawValue)") }
        func splitViewController(_ s: UISplitViewController, didHide c: UISplitViewController.Column) { heard.append("did hide \(c.rawValue)") }
    }
    /// A tab for searching that begins at once, and goes back to where somebody came from
    func testASearchTabBeginsAtOnce() async throws {
        let c = UITabBarController(), seeker = UISearchController(searchResultsController: nil), h = Hears()
        let plain = UITab(title: "One", image: UIImage(systemName: "star"), identifier: "one") { _ in UIViewController() }
        let find = UISearchTab { _ in let v = UIViewController(); v.navigationItem.searchController = seeker; return UINavigationController(rootViewController: v) }
        plain.selectedImage = UIImage(systemName: "star.fill")
        find.automaticallyActivatesSearch = true
        c.delegate = h
        window.rootViewController = c
        c.performBatchUpdates { c.tabs = [plain, find] }
        window.layoutIfNeeded()
        XCTAssertEqual(c.selectedTab, plain)
        XCTAssertEqual(c.tabBar.items?.first?.selectedImage, UIImage(systemName: "star.fill"))
        XCTAssertNil(plain.managingTabGroup)
        XCTAssertEqual(c.contentLayoutGuide.layoutFrame, CGRect(x: 0, y: 62, width: 402, height: 729))
        c.selectedTab = find
        await until { seeker.isActive }
        XCTAssertTrue(seeker.isActive)
        XCTAssertTrue(seeker.searchBar.searchTextField.isFirstResponder)
        seeker.isActive = false
        await until { c.selectedTab === plain }
        XCTAssertEqual(c.selectedTab, plain)
    }
    /// Of a column it is said that it comes, and then that it has come.
    func testAColumnHasCome() async throws {
        let s = UISplitViewController(style: .doubleColumn), h = Hears()
        s.setViewController(UIViewController(), for: .primary)
        s.setViewController(UIViewController(), for: .secondary)
        s.delegate = h
        window.rootViewController = s
        window.layoutIfNeeded()
        await arrives()
        h.heard = []
        s.viewController(for: .primary)!.navigationController!.popViewController(animated: true)
        await until { h.heard.contains("did show 0") }
        XCTAssertEqual(h.heard.filter { $0.contains("show 0") }, ["will show 0", "did show 0"])
    }

    // MARK: Controls

    func testWhatIsInASegmentIsMoved() throws {
        let c = UISegmentedControl(items: ["Aa", "Bb", "Cc"])
        c.frame = CGRect(x: 0, y: 0, width: 300, height: 32)
        window.rootViewController!.view.addSubview(c)
        window.layoutIfNeeded()
        func places() -> [CGFloat] { var out: [CGFloat] = []; func go(_ v: UIView) { if let l = v as? UILabel, l.text?.isEmpty == false { out.append(l.convert(l.bounds, to: c).midX) }; v.subviews.forEach(go) }; go(c); return out.sorted() }
        let was = places()
        XCTAssertEqual(was.count, 3)
        c.setContentPositionAdjustment(UIOffset(horizontal: 6, vertical: 0), forSegmentType: .any, barMetrics: .default)
        c.setContentPositionAdjustment(UIOffset(horizontal: -9, vertical: 0), forSegmentType: .right, barMetrics: .default)
        window.layoutIfNeeded()
        for (a, (b, by)) in zip(places(), zip(was, [6, 6, -9] as [CGFloat])) { XCTAssertEqual(a, b + by, accuracy: 0.34) }
        XCTAssertEqual(c.contentPositionAdjustment(forSegmentType: .right, barMetrics: .default), UIOffset(horizontal: -9, vertical: 0))
    }
    /// Pictures of several widths have the same room, each in its middle, so that the words after them begin in one line.
    func testAPictureHasItsRoomKept() {
        func words(_ name: CGFloat, room: CGFloat) -> (words: CGFloat, picture: CGFloat) {
            var c = UIButton.Configuration.plain()
            (c.title, c.image, c.imageReservation) = ("Word", UIGraphicsImageRenderer(size: CGSize(width: name, height: 10)).image { _ in }, room)
            let b = UIButton(configuration: c)
            b.sizeToFit()
            b.layoutIfNeeded()
            return (b.titleLabel!.frame.minX, b.imageView!.frame.midX)
        }
        XCTAssertEqual(words(10, room: 0).words, 22)
        XCTAssertEqual(words(10, room: 30).words, 42)
        XCTAssertEqual(words(20, room: 30).words, 42)
        XCTAssertEqual(words(40, room: 30).words, 52)
        XCTAssertEqual(words(10, room: 30).picture, words(20, room: 30).picture)
    }
    func testAButtonOfTheSystem() {
        final class Ear: NSObject { var n = 0; @objc func tapped() { n += 1 } }
        let e = Ear(), b = UIButton.systemButton(with: UIImage(systemName: "star")!, target: e, action: #selector(Ear.tapped))
        b.sendActions(for: .touchUpInside)
        XCTAssertEqual(e.n, 1)
        XCTAssertEqual(b.buttonType, .system)
        XCTAssertNotNil(b.image(for: .normal))
        XCTAssertEqual(UIButton(frame: CGRect(x: 1, y: 2, width: 30, height: 40), primaryAction: UIAction(title: "Go") { _ in }).frame, CGRect(x: 1, y: 2, width: 30, height: 40))
    }

    // MARK: Shapes and grounds

    func testShapesInARoom() {
        let room = UIShape.ResolutionContext(room: CGRect(x: 10, y: 20, width: 100, height: 60))
        XCTAssertEqual(UIShape.capsule.resolve(in: room).path.bounds, CGRect(x: 10, y: 20, width: 100, height: 60))
        XCTAssertFalse(UIShape.capsule.resolve(in: room).path.contains(CGPoint(x: 12, y: 22)))
        XCTAssertEqual(UIShape.circle.resolve(in: room).boundingRect, CGRect(x: 30, y: 20, width: 60, height: 60))
        XCTAssertEqual(UIShape.rect.inset(by: 5).resolve(in: room).boundingRect, CGRect(x: 15, y: 25, width: 90, height: 50))
        XCTAssertTrue(UIShape.rect(cornerRadius: 20, maskedCorners: .topLeft).resolve(in: room).path.contains(CGPoint(x: 109, y: 79)))
        XCTAssertFalse(UIShape.rect(cornerRadius: 20, maskedCorners: .topLeft).resolve(in: room).path.contains(CGPoint(x: 11, y: 21)))
        XCTAssertEqual(UIShape.fixedRect(CGRect(x: 0, y: 0, width: 5, height: 5)).resolve(in: room).boundingRect, CGRect(x: 0, y: 0, width: 5, height: 5))
        XCTAssertEqual(UIShape.rect(cornerRadius: 3), UIShape.rect(cornerRadius: 3))
        XCTAssertNotEqual(UIShape.capsule, UIShape.circle)
        struct Half: UIShapeProvider { func resolve(in c: Context) -> Resolved { UIShape.rect.inset(by: UIEdgeInsets(top: 0, left: 0, bottom: 0, right: c.contentShape.boundingRect.width / 2)).resolve(in: c) } }
        XCTAssertEqual(UIShape(Half()).resolve(in: room).boundingRect, CGRect(x: 10, y: 20, width: 50, height: 60))
        XCTAssertEqual(UIShape(Half()), UIShape(Half()))
    }
    func testAColourAsAnEffect() {
        let v = UIVisualEffectView(effect: UIColorEffect(color: .red))
        v.frame = CGRect(x: 0, y: 0, width: 20, height: 20)
        window.rootViewController!.view.addSubview(v)
        window.layoutIfNeeded()
        XCTAssertEqual(colour(v, 10, 10), [255, 0, 0, 255])
    }
    /// The largest room of a shape in the middle of what the phone leaves free
    func testARoomOfAShape() {
        let g = window.safeAreaAspectFitLayoutGuide
        g.aspectRatio = 2
        window.layoutIfNeeded()
        XCTAssertEqual(g.layoutFrame.width, 402, accuracy: 0.01)
        XCTAssertEqual(g.layoutFrame.height, 201, accuracy: 0.01)
        XCTAssertEqual(g.layoutFrame.midY, window.safeAreaLayoutGuide.layoutFrame.midY, accuracy: 0.01)
    }
    func testRegions() {
        let a = UIRegion(size: CGSize(width: 10, height: 10)), b = UIRegion(radius: 3)
        XCTAssertTrue(a.byDifference(from: b).contains(CGPoint(x: 4, y: 4)))
        XCTAssertFalse(a.byDifference(from: b).contains(.zero))
        XCTAssertTrue(a.byIntersection(with: b).contains(.zero))
        XCTAssertTrue(a.byUnion(with: UIRegion(radius: 9)).contains(CGPoint(x: 8, y: 0)))
    }

    // MARK: Out of an archive, and what words have

    private func back<T: NSObject & NSSecureCoding>(_ o: T) throws -> T { try XCTUnwrap(NSKeyedUnarchiver.unarchivedObject(ofClass: T.self, from: NSKeyedArchiver.archivedData(withRootObject: o, requiringSecureCoding: true))) }
    func testPicturesOutOfAnArchive() throws {
        let i = try back(UIGraphicsImageRenderer(size: CGSize(width: 4, height: 2)).image { UIColor.green.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 4, height: 2)) }.withRenderingMode(.alwaysTemplate))
        XCTAssertEqual(i.size, CGSize(width: 4, height: 2))
        XCTAssertEqual(i.renderingMode, .alwaysTemplate)
        let s = UIImage(systemName: "star", withConfiguration: UIImage.SymbolConfiguration(pointSize: 30, weight: .bold))!
        XCTAssertEqual(try back(s).size, s.size)
    }
    func testWhatIsFoundOnTheClipboard() async throws {
        let p = UIPasteboard.withUniqueName()
        p.string = "Write to someone@example.com or see https://example.com/a"
        let v = try await p.detectedValues(for: [\.links, \.emailAddresses, \.phoneNumbers])
        XCTAssertEqual(v.links.map(\.url.absoluteString), ["https://example.com/a"])
        XCTAssertEqual(v.emailAddresses.map(\.emailAddress), ["someone@example.com"])
        XCTAssertEqual(v.patterns, [\.links, \.emailAddresses])
        p.string = "42"
        let n = try await p.detectedPatterns(for: [\.number, \.probableWebURL])
        XCTAssertEqual(n, [\.number])
    }
    func testHowWordsLook() {
        let s = NSMutableAttributedString(string: "one", attributes: [.font: UIFont.systemFont(ofSize: 12), .foregroundColor: UIColor.red])
        let p = NSMutableParagraphStyle()
        p.alignment = .center
        s.append(NSAttributedString(string: "two", attributes: [.font: UIFont.boldSystemFont(ofSize: 15), .foregroundColor: UIColor.red, .underlineStyle: 1, .paragraphStyle: p]))
        let d = UITextFormattingViewController.FormattingDescriptor(string: s, range: NSRange(location: 0, length: 6))
        XCTAssertEqual(d.fonts.map(\.pointSize), [12, 15])
        XCTAssertEqual(d.textColors, [.red])
        XCTAssertTrue(d.underlinePresent)
        XCTAssertFalse(d.strikethroughPresent)
        XCTAssertEqual(d.textAlignments, [.center])
    }

    // MARK: Documents

    private final class Words: UIDocument {
        var text = ""
        override func contents(forType: String) throws -> Any { Data(text.utf8) }
        override func load(fromContents c: Any, ofType: String?) throws { text = String(decoding: c as? Data ?? Data(), as: UTF8.self) }
    }
    private final class Editor: UIDocumentViewController {
        var heard: [String] = []
        override func documentDidOpen() { heard.append("open: \((document as! Words).text)") }
        override func navigationItemDidUpdate() { heard.append("bar") }
    }
    private func folder() throws -> URL { let u = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString); try FileManager.default.createDirectory(at: u, withIntermediateDirectories: true); return u }
    /// The screen of a document opens it, says so, has its name over it, and its two buttons are as there is something to undo.
    func testTheScreenOfADocument() async throws {
        let u = try folder().appendingPathComponent("Letter.txt")
        try Data("Dear".utf8).write(to: u)
        let d = Words(fileURL: u), c = Editor(document: d)
        window.rootViewController = UINavigationController(rootViewController: c)
        window.layoutIfNeeded()
        await until { c.heard.contains("open: Dear") }
        XCTAssertEqual(c.heard.filter { $0 != "bar" }, ["open: Dear"])
        XCTAssertEqual(c.navigationItem.title, "Letter")
        XCTAssertEqual(c.undoRedoItemGroup.barButtonItems.map(\.isEnabled), [false, false])
        d.undoManager.registerUndo(withTarget: d) { $0.text = "Dear" }
        d.text = "Dearest"
        await until { c.undoRedoItemGroup.barButtonItems[0].isEnabled }
        XCTAssertFalse(c.undoRedoItemGroup.isHidden)
        XCTAssertTrue(c.undoRedoItemGroup.barButtonItems[0].isEnabled)
        let again = await c.openDocument()
        XCTAssertTrue(again)
        window.rootViewController = UIViewController()
    }
    func testFilesOfABrowser() async throws {
        let a = try folder(), b = try folder(), c = UIDocumentBrowserViewController(forOpening: [.plainText])
        for (f, n) in [(a, "One.txt"), (b, "One.txt")] { try Data(n.utf8).write(to: f.appendingPathComponent(n)) }
        let to = try await c.importDocument(at: a.appendingPathComponent("One.txt"), nextToDocumentAt: b.appendingPathComponent("One.txt"), mode: .copy)
        XCTAssertEqual(to.lastPathComponent, "One 2.txt")
        let new = try await c.renameDocument(at: to, proposedName: "Two")
        XCTAssertEqual(new.lastPathComponent, "Two.txt")
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: b.path).sorted(), ["One.txt", "Two.txt"])
    }
    func testSnapshotsAndValues() {
        var a = NSDiffableDataSourceSectionSnapshot<Int>()
        a.append([1, 2])
        var b = NSDiffableDataSourceSectionSnapshot(a)
        b.append([3])
        XCTAssertEqual([a.items, b.items], [[1, 2], [1, 2, 3]])
        XCTAssertEqual(NSDirectionalEdgeInsets(EdgeInsets(top: 1, leading: 2, bottom: 3, trailing: 4)), NSDirectionalEdgeInsets(top: 1, leading: 2, bottom: 3, trailing: 4))
        XCTAssertEqual(UIUserInterfaceStyle(.dark), .dark)
        XCTAssertEqual(LayoutDirection(UITraitEnvironmentLayoutDirection.unspecified), nil)
        XCTAssertEqual(UIFont.Weight.bold.symbolWeight(), .bold)
        XCTAssertEqual(UIColor.red.withProminence(.secondary).prominence, .secondary)
    }
}
