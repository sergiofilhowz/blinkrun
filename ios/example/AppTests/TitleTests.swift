@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
import SwiftUI
import XCTest
@testable import App

/// Titles that can be touched, lines under them, and what stands in the bar with a search. The places are Apple's.
@MainActor final class TitleTests: XCTestCase {
    private final class Said { var log: [String] = [] }
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone() }
    override func tearDown() async throws { window.isHidden = true; Frame.stands = nil }
    private func show(_ v: some View) {
        window.rootViewController = UIHostingController(rootView: v)
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
    }
    private func find(_ label: String, isField: Bool = false) -> NSObject? {
        func look(_ o: NSObject) -> NSObject? {
            if o.accessibilityLabel == label || isField && o is UITextField, o.accessibilityFrame.width > 0 { return o }
            for one in o.accessibilityElements ?? (o as? UIView)?.subviews ?? [] { if let one = one as? NSObject, let r = look(one) { return r } }
            return nil
        }
        window.layoutIfNeeded()
        return look(window)
    }
    private func tap(_ label: String) throws {
        let r = try XCTUnwrap(find(label), label).accessibilityFrame, f = Finger(CGPoint(x: r.midX, y: r.midY), in: window)
        f.down(); f.up()
        window.layoutIfNeeded()
    }
    private func field() throws -> UITextField { try XCTUnwrap(find("", isField: true) as? UITextField) }

    private struct Papers: View {
        let said: Said, hasMenu: Bool
        var inBar = false
        @State private var title = "Document"
        var body: some View {
            NavigationStack {
                let rows = List(0..<30) { Text("Row \($0)") }.navigationTitle($title).navigationBarTitleDisplayMode(.inline).onChange(of: title) { said.log.append($1) }
                if hasMenu, inBar { rows.toolbar { ToolbarTitleMenu { Button("Copy") { said.log.append("copy") }; RenameButton() }; ToolbarItem(placement: .topBarTrailing) { Button("Add") {} } } }
                else if hasMenu { rows.toolbarTitleMenu { Button("Copy") { said.log.append("copy") }; RenameButton() } } else { rows }
            }
        }
    }
    func testATitleTakesAnotherName() async throws {
        let said = Said()
        show(Papers(said: said, hasMenu: false))
        try tap("Document")
        try await Task.sleep(for: .milliseconds(500))
        try tap("Rename")
        try await Task.sleep(for: .milliseconds(500))
        let f = try field()
        XCTAssertTrue(f.isFirstResponder)
        XCTAssertEqual(f.accessibilityFrame.integral, CGRect(x: 16, y: 67, width: 370, height: 34))
        XCTAssertEqual(f.selectedTextRange.flatMap(f.text(in:)), "Document", "all of it is picked")
        f.insertText("New")
        XCTAssertEqual(said.log, [], "not before it is done")
        _ = f.delegate?.textFieldShouldReturn?(f)
        try await Task.sleep(for: .milliseconds(300))
        XCTAssertEqual(said.log, ["New"])
        XCTAssertNotNil(find("New"))
    }
    func testATitleHasAMenuOfTheAppsOwn() async throws {
        let said = Said()
        show(Papers(said: said, hasMenu: true))
        try tap("Document")
        try await Task.sleep(for: .milliseconds(500))
        try tap("Copy")
        try await Task.sleep(for: .milliseconds(500))
        XCTAssertEqual(said.log, ["copy"])
        try tap("Document")
        try await Task.sleep(for: .milliseconds(500))
        try tap("Rename")
        try await Task.sleep(for: .milliseconds(500))
        XCTAssertTrue(try field().isFirstResponder)
    }
    /// The same menu, said among the buttons of the bar.
    func testAMenuOfTheTitleAmongTheButtons() async throws {
        let said = Said()
        show(Papers(said: said, hasMenu: true, inBar: true))
        XCTAssertNotNil(find("Add"))
        try tap("Document")
        try await Task.sleep(for: .milliseconds(500))
        try tap("Copy")
        try await Task.sleep(for: .milliseconds(500))
        XCTAssertEqual(said.log, ["copy"])
    }
    func testALineUnderTheTitle() throws {
        show(NavigationStack { List(0..<30) { Text("Row \($0)") }.navigationTitle("Title").navigationSubtitle("A subtitle").navigationBarTitleDisplayMode(.inline) })
        let small = try XCTUnwrap(find("A subtitle")).accessibilityFrame, title = try XCTUnwrap(find("Title")).accessibilityFrame
        XCTAssertEqual(small.minY, 85.7, accuracy: 0.5); XCTAssertEqual(title.minY, 67.7, accuracy: 0.5)
        XCTAssertEqual(small.midX, 201, accuracy: 0.5); XCTAssertEqual(title.midX, 201, accuracy: 0.5)
        show(NavigationStack { List(0..<30) { Text("Row \($0)") }.navigationTitle("Title").navigationSubtitle("A subtitle") })
        let under = try XCTUnwrap(find("A subtitle")).accessibilityFrame, large = try XCTUnwrap(find("Title")).accessibilityFrame
        XCTAssertEqual(large.minY, 122.7, accuracy: 0.5); XCTAssertEqual(under.minY, 161, accuracy: 0.5); XCTAssertEqual(under.minX, 16, accuracy: 0.5)
    }
    /// Words that are too long take all that the buttons leave, from the left.
    func testALongTitleBeginsAtTheLeft() throws {
        show(NavigationStack { Text("In it").navigationTitle("A title that is longer than the bar has room for it").navigationSubtitle("And a subtitle that is longer than that by far, too").navigationBarTitleDisplayMode(.inline).toolbar { Button("One") {}; Button("Two") {} } })
        for s in ["A title that is longer than the bar has room for it", "And a subtitle that is longer than that by far, too"] {
            let r = try XCTUnwrap(find(s), s).accessibilityFrame
            XCTAssertEqual(r.minX, 16, accuracy: 0.5); XCTAssertEqual(r.width, 241.3, accuracy: 0.7)
        }
    }
    /// A large title is open over a field that is always there.
    func testALargeTitleOverAFieldThatStays() throws {
        show(NavigationStack { List(0..<30) { Text("Row \($0)") }.navigationTitle("Title").searchable(text: .constant(""), placement: .navigationBarDrawer(displayMode: .always)) })
        XCTAssertEqual(try XCTUnwrap(find("Title")).accessibilityFrame.minY, 119.7, accuracy: 0.5)
        XCTAssertEqual(try XCTUnwrap(find("Row 0")).accessibilityFrame.minY, 222, accuracy: 16)
    }
    /// Who is pushed on an old `NavigationView` and has no title leaves no room for a large one.
    func testAnOldLinkWithoutATitle() async throws {
        struct Old: View { @State private var on = true; var body: some View { NavigationView { NavigationLink(destination: Text("There"), isActive: $on) { Text("Link") }.navigationTitle("Old") }.navigationViewStyle(.stack) } }
        show(Old())
        try await Task.sleep(for: .milliseconds(700))
        XCTAssertEqual(try XCTUnwrap(find("There")).accessibilityFrame.midY, 478, accuracy: 0.7)
    }

    private struct Token: Identifiable { let id: String }
    private struct Finds: View {
        let said: Said, when: SearchScopeActivation
        @State private var words = ""
        @State private var scope = 1
        @State private var tokens = [Token(id: "red")]
        var body: some View {
            NavigationStack {
                let rows = List(0..<30) { Text("Row \($0)") }.navigationTitle("Title").navigationBarTitleDisplayMode(.inline)
                if said.log.first == "tokens" {
                    rows.searchable(text: $words, tokens: $tokens, placement: .navigationBarDrawer(displayMode: .always)) { Text($0.id) }.onChange(of: tokens.count) { said.log.append("\($1)") }
                } else {
                    rows.searchable(text: $words, placement: .navigationBarDrawer(displayMode: .always)).searchScopes($scope, activation: when) { Text("All").tag(1); Text("Mine").tag(2) }.onChange(of: scope) { said.log.append("\($1)") }
                }
            }
        }
    }
    func testScopesComeWithTheFirstLetter() async throws {
        let said = Said()
        show(Finds(said: said, when: .automatic))
        let f = try field()
        XCTAssertTrue(f.becomeFirstResponder())
        try await Task.sleep(for: .milliseconds(500))
        XCTAssertNil(find("Mine"))
        let low = try XCTUnwrap(find("Row 0")).accessibilityFrame.minY
        f.insertText("a")
        try await Task.sleep(for: .milliseconds(500))
        XCTAssertEqual(try XCTUnwrap(find("Mine")).accessibilityFrame, CGRect(x: 201, y: 116, width: 185, height: 36))
        XCTAssertEqual(try XCTUnwrap(find("Row 0")).accessibilityFrame.minY, low + 36, accuracy: 0.5)
        try tap("Mine")
        try await Task.sleep(for: .milliseconds(300))
        XCTAssertEqual(said.log, ["2"])
        // They stay once they are there, also when nothing is written any more.
        f.deleteBackward()
        try await Task.sleep(for: .milliseconds(500))
        XCTAssertNotNil(find("Mine"))
    }
    func testScopesComeWithTheSearch() async throws {
        show(Finds(said: Said(), when: .onSearchPresentation))
        XCTAssertNil(find("Mine"))
        XCTAssertTrue(try field().becomeFirstResponder())
        try await Task.sleep(for: .milliseconds(500))
        XCTAssertNotNil(find("Mine"))
    }
    func testATokenIsPickedBeforeItGoes() async throws {
        let said = Said()
        said.log = ["tokens"]
        show(Finds(said: said, when: .automatic))
        let f = try field()
        XCTAssertTrue(f.becomeFirstResponder())
        try await Task.sleep(for: .milliseconds(500))
        XCTAssertNotNil(find("red"))
        XCTAssertNotNil(find("Clear text"), "a token is enough to have something to clear")
        f.insertText("a"); f.deleteBackward()
        XCTAssertEqual(said.log, ["tokens"])
        f.deleteBackward()
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertEqual(said.log, ["tokens"], "the first one only picks it"); XCTAssertNotNil(find("red"))
        f.deleteBackward()
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertEqual(said.log, ["tokens", "0"]); XCTAssertNil(find("red"))
    }

    private struct Older: View {
        let said: Said
        @State private var tag: Int?
        var body: some View {
            NavigationView {
                List(1..<5) { i in NavigationLink(tag: i, selection: $tag) { VStack { Text("To \(i)"); Button("Off") { tag = nil } } } label: { Text("Row \(i)") } }.navigationTitle("Old")
            }
            .onChange(of: tag) { said.log.append($1.map { "\($0)" } ?? "nil") }
        }
    }
    func testLinksOfAListThatShareAChoice() async throws {
        let said = Said()
        show(Older(said: said))
        try tap("Row 2")
        try await Task.sleep(for: .milliseconds(900))
        XCTAssertEqual(said.log, ["2"]); XCTAssertNotNil(find("To 2"))
        try tap("Off")
        try await Task.sleep(for: .milliseconds(900))
        XCTAssertEqual(said.log, ["2", "nil"]); XCTAssertNotNil(find("Row 3"))
    }
    func testAFieldHasWhatIsLeftBesideItsWords() throws {
        let c = UIHostingController(rootView: HStack(spacing: 0) { Text("A name"); TextField("x", text: .constant("")) })
        XCTAssertEqual(c.sizeThatFits(in: CGSize(width: 300, height: 100)).width, 300)
    }
    /// It stands in the row of the buttons, which are all at the far end then, and gives way to a small one with the first step.
    func testALargeTitleInTheRowOfTheButtons() throws {
        func scroll(in v: UIView) -> UIScrollView? { v as? UIScrollView ?? v.subviews.lazy.compactMap(scroll).first }
        show(NavigationStack { List(0..<30) { Text("Row \($0)") }.navigationTitle("Library").toolbarTitleDisplayMode(.inlineLarge).toolbar { ToolbarItem(placement: .topBarLeading) { Button("Edit") {} }; ToolbarItem(placement: .topBarTrailing) { Button("Add") {} } } })
        func at(_ s: String) throws -> CGRect { try XCTUnwrap(find(s), s).accessibilityFrame }
        XCTAssertEqual(try at("Library").minX, 16, accuracy: 0.5); XCTAssertEqual(try at("Library").minY, 63.7, accuracy: 0.5); XCTAssertEqual(try at("Library").height, 40.7, accuracy: 0.5)
        XCTAssertGreaterThan(try at("Edit").minX, 201); XCTAssertLessThan(try at("Edit").maxX, try at("Add").minX)
        // No more room than a bar with a small title has
        let first = try at("Row 0").midY
        XCTAssertEqual(first, 177, accuracy: 1)
        let list = try XCTUnwrap(scroll(in: window)), rest = list.contentOffset.y
        list.contentOffset.y = rest + 15
        window.layoutIfNeeded()
        XCTAssertEqual(try at("Library").height, 20.3, accuracy: 1)
        list.contentOffset.y = rest
        window.layoutIfNeeded()
        XCTAssertEqual(try at("Library").height, 40.7, accuracy: 0.5)
        show(NavigationStack { List(0..<30) { Text("Row \($0)") }.navigationTitle("Library").navigationSubtitle("All of it").toolbarTitleDisplayMode(.inlineLarge) })
        XCTAssertEqual(try at("Library").height, 26.7, accuracy: 0.5); XCTAssertEqual(try at("All of it").minY, 90.3, accuracy: 0.5); XCTAssertEqual(try at("All of it").minX, 16, accuracy: 0.5)
    }
    func testALargeTitleInTheRowOfUIKitsButtons() throws {
        final class Page: UIViewController {
            let all = UIScrollView()
            override func viewDidLoad() {
                super.viewDidLoad()
                all.frame = view.bounds
                all.contentSize = CGSize(width: 402, height: 3000)
                view.addSubview(all)
                (title, navigationItem.largeTitleDisplayMode) = ("Library", .inline)
                navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Edit", primaryAction: nil)
                navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Add", primaryAction: nil)
            }
        }
        let page = Page(), stack = UINavigationController(rootViewController: page)
        stack.navigationBar.prefersLargeTitles = true
        window.rootViewController = stack
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        XCTAssertEqual(stack.navigationBar.bounds.height, 54, accuracy: 0.5)
        func darkest(_ r: CGRect) -> Int {
            let p = Pixels(window.screen.picture())
            return stride(from: r.minY, to: r.maxY, by: 1 / 3.0).flatMap { y in stride(from: r.minX, to: r.maxX, by: 1 / 3.0).map { Int(p.at($0, y)[1]) } }.min() ?? 255
        }
        let large = CGRect(x: 16, y: 64, width: 90, height: 40), small = CGRect(x: 180, y: 70, width: 42, height: 30)
        Frame.stands = CACurrentMediaTime() + 1
        XCTAssertLessThan(darkest(large), 20); XCTAssertGreaterThan(darkest(small), 230)
        page.all.contentOffset.y += 20
        window.layoutIfNeeded()
        _ = window.screen.picture()
        Frame.stands! += 1
        XCTAssertGreaterThan(darkest(large), 230); XCTAssertLessThan(darkest(small), 20)
    }
    /// It goes on under the bar, and once it is all there the small one takes its place in a time of its own: nobody has to scroll for it.
    func testALargeTitleGivesWay() throws {
        func scroll(in v: UIView) -> UIScrollView? { v as? UIScrollView ?? v.subviews.lazy.compactMap(scroll).first }
        show(NavigationStack { List(0..<60, id: \.self) { Text("Row \($0)") }.navigationTitle("Title") })
        let list = try XCTUnwrap(scroll(in: window)), rest = list.contentOffset.y
        Frame.stands = CACurrentMediaTime()
        /// How dark the letters of both titles are at their darkest, above the page, and where the small one is darkest
        func inks(_ far: CGFloat, after t: Double) -> (large: Int, small: Int) {
            Frame.stands! += t
            list.contentOffset.y = rest + far
            window.layoutIfNeeded()
            let p = Pixels(UIGraphicsImageRenderer(bounds: window.bounds).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) })
            func darkest(_ r: CGRect) -> Int { stride(from: r.minY, to: r.maxY, by: 1 / 3.0).flatMap { y in stride(from: r.minX, to: r.maxX, by: 1 / 3.0).map { Int(p.at($0, y)[1]) } }.min() ?? 255 }
            return (darkest(CGRect(x: 16, y: 64, width: 70, height: 50)), darkest(CGRect(x: 180, y: 64, width: 42, height: 50)))
        }
        _ = inks(0, after: 0)
        let under = inks(40, after: 0.1)
        XCTAssertLessThan(under.large, 10); XCTAssertGreaterThan(under.small, 235)
        XCTAssertGreaterThan(inks(53, after: 0.1).small, 235)
        let soon = inks(53, after: 0.06), later = inks(53, after: 0.14), done = inks(53, after: 1)
        XCTAssertTrue((60...180).contains(soon.large), "\(soon)"); XCTAssertGreaterThan(soon.small, 190)
        XCTAssertGreaterThan(later.large, 235); XCTAssertTrue((40...180).contains(later.small), "\(later)")
        XCTAssertLessThan(done.small, 10)
        // Back again as soon as it is below the edge
        _ = inks(50, after: 0.1)
        let back = inks(50, after: 1)
        XCTAssertLessThan(back.large, 10); XCTAssertGreaterThan(back.small, 235)
    }
}
