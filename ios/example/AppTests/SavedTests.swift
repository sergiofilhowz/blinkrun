@_spi(Fingers) @_spi(Modules) import UIKit
import Foundation
@_spi(Modules) import SwiftUI
import XCTest

/// What an app says of rows by what they stand for, and ways that it keeps
@MainActor final class SavedTests: XCTestCase {
    struct Place: Codable, Hashable { var name: String; enum Kind: String, Codable, Hashable { case near, far } }
    struct Bare: Hashable { var n = 1 }

    func testAPathComesBackAsItWas() throws {
        var path = NavigationPath()
        path.append(42); path.append("two"); path.append(Place(name: "Lisbon")); path.append(Place.Kind.far)
        let data = try JSONEncoder().encode(try XCTUnwrap(path.codable))
        let back = NavigationPath(try JSONDecoder().decode(NavigationPath.CodableRepresentation.self, from: data))
        XCTAssertEqual(back, path)
        XCTAssertEqual(back.count, 4)
        path.append(Bare())
        XCTAssertNil(path.codable)
        XCTAssertThrowsError(try JSONDecoder().decode(NavigationPath.CodableRepresentation.self, from: Data(#"["3App7NothingV","{}"]"#.utf8)))
    }

    struct Rows: View {
        let said: (String) -> Void
        @State var chosen: Set<Int> = []
        @State var mode = EditMode.inactive
        var body: some View {
            List(0..<5, id: \.self, selection: $chosen) { n in Text("Row \(n)") }
                .contextMenu(forSelectionType: Int.self) { all in
                    if all.isEmpty { Button("New") { said("new") } } else if all != [3] { Button("Open \(all.count)") { said("menu \(all.sorted())") } }
                } primaryAction: { said("tap \($0.sorted())"); if $0 == [4] { mode = .active } }
                .environment(\.editMode, $mode)
        }
    }
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone(); window.isHidden = false }
    override func tearDown() async throws { window.isHidden = true; window = nil }
    private func show(_ v: some View) { window.rootViewController = UIHostingController(rootView: v); window.layoutIfNeeded() }
    private func at(_ s: String) -> CGPoint? { Asked.tree().last { $0.label == s && $0.frame.width > 0 }.map { CGPoint(x: $0.frame.midX, y: $0.frame.midY) } }
    private func tap(_ p: CGPoint?) throws { let f = Finger(try XCTUnwrap(p), in: window); f.down(); f.up() }
    /// Opens a menu there and chooses the one named in it.
    private func choose(_ name: String, at p: CGPoint?) async throws {
        let f = Finger(try XCTUnwrap(p), in: window)
        f.down()
        await until { at(name) != nil }
        f.up()
        await arrives()
        try tap(at(name))
        await until { at(name) == nil }
    }
    func testRowsHaveAMenuByWhatTheyStandFor() async throws {
        var said: [String] = []
        show(Rows { said.append($0) })
        await until { at("Row 1") != nil }
        try tap(at("Row 1"))
        XCTAssertEqual(said, ["tap [1]"])
        try await choose("Open 1", at: at("Row 2"))
        try await choose("New", at: CGPoint(x: 200, y: 700))
        XCTAssertEqual(said, ["tap [1]", "menu [2]", "new"])
        // Nothing to choose: no menu comes, and it isn't a tap either.
        let f = Finger(try XCTUnwrap(at("Row 3")), in: window)
        f.down()
        try await Task.sleep(for: .seconds(0.8))
        f.up()
        await arrives()
        XCTAssertNil(at("Open 1"))
        XCTAssertEqual(said.count, 3)
        // While the list is edited a tap chooses, and a menu is for all that are chosen.
        try tap(at("Row 4"))
        await arrives()
        XCTAssertEqual(said.last, "tap [4]")
        for n in 0..<3 { try tap(at("Row \(n)")); await arrives() }
        try await choose("Open 3", at: at("Row 1"))
        XCTAssertEqual(said.last, "menu [0, 1, 2]")
        try await choose("Open 1", at: at("Row 4"))
        XCTAssertEqual(said.last, "menu [4]")
    }

    func testARowSaysThatItsSideIsOpen() async throws {
        var said: [String] = []
        show(List { ForEach(0..<2, id: \.self) { n in Text("Row \(n)").swipeActions { Button("Send") { said.append("send") } } onPresentationChanged: { said.append("\(n) \($0)") } } })
        await until { at("Row 1") != nil }
        func swipe(_ name: String) async throws {
            let p = try XCTUnwrap(at(name)), f = Finger(CGPoint(x: 300, y: p.y), in: window)
            f.down()
            for x in stride(from: CGFloat(290), through: 180, by: -10) { f.move(to: CGPoint(x: x, y: p.y)) }
            f.up()
            await until { at("Send") != nil }
        }
        try await swipe("Row 0")
        XCTAssertEqual(said, ["0 true"])
        try tap(at("Row 1"))
        await arrives()
        XCTAssertEqual(said, ["0 true", "0 false"])
    }

    /// Numbers that the shapes and styles are laid down with
    func testWhereShapesAndStylesLie() async throws {
        let r = CGRect(x: 0, y: 0, width: 100, height: 60)
        XCTAssertEqual(Rectangle().size(width: 20, height: 10, anchor: .center).path(in: r).boundingRect, CGRect(x: 40, y: 25, width: 20, height: 10))
        XCTAssertEqual(Rectangle().size(CGSize(width: 20, height: 10), anchor: .bottomTrailing).path(in: r).boundingRect, CGRect(x: 80, y: 50, width: 20, height: 10))
        XCTAssertEqual(Rectangle().size(CGSize(width: 20, height: 10)).path(in: r).boundingRect, CGRect(x: 0, y: 0, width: 20, height: 10))
        XCTAssertEqual(ButtonBorderShape.capsule.path(in: r), Capsule().path(in: r))
        XCTAssertEqual(ButtonBorderShape.roundedRectangle(radius: 9).inset(by: 2).path(in: r), RoundedRectangle(cornerRadius: 9).inset(by: 2).path(in: r))
        XCTAssertTrue(ProjectionTransform(CGAffineTransform(translationX: 1, y: 2)).isAffine)
    }

    private final class Seen { var right: String?, phases: [String] = [], parts: [String] = [] }
    func testATimerGetsEmpty() async throws {
        // Long enough that a busy machine is still at the same hundredth.
        let now = Date.now
        show(VStack {
            ProgressView(timerInterval: now.addingTimeInterval(-3000)...now.addingTimeInterval(9000)).accessibilityIdentifier("down")
            ProgressView(timerInterval: now.addingTimeInterval(-9000)...now.addingTimeInterval(3000), countsDown: false) { Text("Up") }
            ProgressView(timerInterval: now.addingTimeInterval(-90)...now.addingTimeInterval(-30)) { Text("Over") } currentValueLabel: { Text("done") }
        })
        await arrives()
        var bars: [String] = []
        func look(_ o: Any) {
            guard let o = o as? NSObject else { return }
            if let v = o.accessibilityValue, v.hasSuffix("%") { bars.append(v) }
            if let inner = o.accessibilityElements { inner.forEach(look) } else { (o as? UIView)?.subviews.forEach(look) }
        }
        look(window!)
        XCTAssertEqual(bars, ["75%", "75%", "0%"])
        XCTAssertNotNil(at("Over, done"))
    }

    func testAPictureIsAskedForWithTheAppsOwnSession() async throws {
        final class Answers: URLProtocol {
            nonisolated(unsafe) static var heard: String?
            override class func canInit(with r: URLRequest) -> Bool { true }
            override class func canonicalRequest(for r: URLRequest) -> URLRequest { r }
            override func startLoading() {
                Self.heard = request.value(forHTTPHeaderField: "X-Who")
                let red = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 2)).pngData { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 4, height: 2)) }
                client?.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, cacheStoragePolicy: .notAllowed)
                client?.urlProtocol(self, didLoad: red)
                client?.urlProtocolDidFinishLoading(self)
            }
            override func stopLoading() {}
        }
        let c = URLSessionConfiguration.ephemeral
        c.protocolClasses = [Answers.self]
        var ask = URLRequest(url: URL(string: "https://blinkrun.test/a.png")!)
        ask.setValue("me", forHTTPHeaderField: "X-Who")
        show(AsyncImage(request: ask) { $0.accessibilityLabel("Red") } placeholder: { Text("Wait") }.asyncImageURLSession(URLSession(configuration: c)))
        await until { at("Red") != nil }
        XCTAssertNotNil(at("Red"))
        XCTAssertEqual(Answers.heard, "me")
    }

    /// Where one reads from the right, what is made for the other way is seen in a mirror, all of it.
    func testWhatIsTurnedOver() async throws {
        final class Kept { var taps: [String] = [] }
        let kept = Kept()
        show(HStack(spacing: 0) { Color.red.onTapGesture { kept.taps.append("red") }; Color.blue.onTapGesture { kept.taps.append("blue") } }.frame(width: 200, height: 100)
            .environment(\.layoutDirection, .leftToRight).layoutDirectionBehavior(.mirrors(in: .rightToLeft)).environment(\.layoutDirection, .rightToLeft))
        await arrives()
        try tap(CGPoint(x: 120, y: 437 + 14))
        XCTAssertEqual(kept.taps.count, 1)
    }

    private struct Paged: View {
        let pictures: Bool, n: Int
        @State var at = 0
        var body: some View {
            TabView(selection: $at) { ForEach(0..<n, id: \.self) { i in Text("Page \(i) of \(at)").tabItem { if pictures { Label("Name \(i)", systemImage: "star") } }.tag(i) } }
                .tabViewStyle(.page).indexViewStyle(.page(backgroundDisplayMode: .always))
        }
    }
    /// The places are Apple's (ios-stage-1-dots).
    func testTheDotsUnderPagesHearAFinger() async throws {
        func dots() -> UIPageControl? { func find(_ v: UIView) -> UIPageControl? { v as? UIPageControl ?? v.subviews.lazy.compactMap(find).first }; return find(window) }
        func there() -> CGRect { Asked.tree().last { $0.kind == .pageIndicator }?.frame ?? .null }
        show(Paged(pictures: false, n: 4))
        await until { dots()?.numberOfPages == 4 }
        await arrives()
        XCTAssertEqual(there().minY, 802.333, accuracy: 0.01)
        XCTAssertEqual(there().height, 30.667, accuracy: 0.01)
        try tap(CGPoint(x: 300, y: 815))
        await until { at("Page 1 of 1") != nil }
        XCTAssertEqual(dots()?.currentPage, 1)
        // On the dot that is on, which is the second of four
        try tap(CGPoint(x: 189, y: 815))
        await arrives()
        XCTAssertEqual(dots()?.currentPage, 1)
        try tap(CGPoint(x: 180, y: 815))
        await until { at("Page 0 of 0") != nil }
        XCTAssertEqual(dots()?.currentPage, 0)
        // What they would have in a row of tabs stands for them.
        show(Paged(pictures: true, n: 3))
        await until { dots()?.numberOfPages == 3 }
        await arrives()
        XCTAssertEqual(there().minY, 799, accuracy: 0.01)
        XCTAssertEqual(dots()?.accessibilityValue, "Name 0")
        show(Paged(pictures: false, n: 1))
        await until { dots()?.numberOfPages == 1 }
        XCTAssertEqual(dots()?.accessibilityValue ?? "page 1 of 1", "page 1 of 1")
        XCTAssertFalse(there().isNull)
    }

    /// By Apple's answer (ios-stage-1-pagerooms): under an edge that the app goes on to, a page keeps clear of the hour and of the line at the bottom, and the dots don't.
    func testPagesKeepClearOfWhatIsNotSafe() async throws {
        @MainActor final class Heard { var all: [String: (at: CGRect, safe: EdgeInsets)] = [:] }
        let heard = Heard()
        func says(_ n: String, _ v: some View) -> some View { v.onGeometryChange(for: CGRect.self) { g in MainActor.assumeIsolated { heard.all[n] = (g.frame(in: .global), g.safeAreaInsets) }; return g.frame(in: .global) } action: { _ in } }
        let pages = says("tabs", TabView { ForEach(0..<3) { i in says("page \(i)", Color.red) } }.tabViewStyle(.page))
        show(pages)
        await until { heard.all["page 0"] != nil }
        let i = window.safeAreaInsets, all = window.bounds.size
        XCTAssertEqual(heard.all["tabs"]?.safe, EdgeInsets(top: i.top, leading: 0, bottom: i.bottom, trailing: 0))
        XCTAssertEqual(heard.all["page 0"]?.safe, EdgeInsets())
        // Nobody asks those that weren't in sight yet.
        XCTAssertNil(heard.all["page 1"])
        heard.all = [:]
        show(pages.ignoresSafeArea())
        await until { heard.all["page 0"]?.at.height == all.height - i.top - i.bottom }
        XCTAssertEqual(heard.all["tabs"]?.at.size, all)
        XCTAssertEqual(heard.all["page 0"]?.at, CGRect(x: 0, y: i.top, width: all.width, height: all.height - i.top - i.bottom))
        XCTAssertEqual(heard.all["page 0"]?.safe, EdgeInsets(top: i.top, leading: 0, bottom: i.bottom, trailing: 0))
        await arrives()
        XCTAssertEqual(Asked.tree().last { $0.kind == .pageIndicator }?.frame.minY ?? 0, 848.333, accuracy: 0.01)
    }

    func testWhatIsSmallIsInTheMiddleOfItsPage() async throws {
        show(VStack { Color.clear.frame(height: 150); TabView { Text("one"); Text("two") }.tabViewStyle(.page).frame(height: 100); Spacer() })
        await until { Asked.tree().contains { $0.label == "one" } }
        let words = try XCTUnwrap(Asked.tree().first { $0.label == "one" }).frame
        XCTAssertEqual(words.midY, window.safeAreaInsets.top + 150 + 8 + 50, accuracy: 0.34)
    }
    /// Apple's: what one is sent to is all it says, and to be sent to the same place once more is a change too.
    func testWhereAScrollViewIsSentTo() {
        var p = ScrollPosition(idType: Int.self)
        p.scrollTo(y: 333)
        XCTAssertEqual(p.y, 333)
        XCTAssertNil(p.x)
        XCTAssertNil(p.point)
        p.scrollTo(x: 5)
        XCTAssertEqual(p.x, 5)
        XCTAssertNil(p.y)
        p.scrollTo(x: 0, y: 99)
        XCTAssertEqual(p.point, CGPoint(x: 0, y: 99))
        XCTAssertNil(p.y)
        p.scrollTo(id: 22, anchor: .center)
        let was = p
        p.scrollTo(id: 22, anchor: .center)
        XCTAssertNotEqual(p, was)
        XCTAssertEqual(ScrollPosition(y: 4), ScrollPosition(y: 4))
    }

    private struct Token: Identifiable { let id: Int; var text: String }
    func testTokensAreChangedInTheirView() async throws {
        final class Kept { var all: [String] = [] }
        struct Searches: View {
            let kept: Kept
            @State var tokens = [Token(id: 1, text: "one")]
            @State var words = ""
            var body: some View {
                NavigationStack { List { Text("Row") }.searchable(text: $words, editableTokens: $tokens, prompt: "Find") { $t in Text(t.text).onAppear { t.text = "two" } } }
                    .onChange(of: tokens.map(\.text), initial: true) { kept.all.append(tokens[0].text) }
            }
        }
        let kept = Kept()
        show(Searches(kept: kept))
        await until { kept.all.last == "two" }
        XCTAssertEqual(kept.all.first, "one")
    }
}
