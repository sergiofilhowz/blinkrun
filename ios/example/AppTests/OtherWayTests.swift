import SwiftUI
@_spi(Fingers) import UIKit
import XCTest

/// Screens that one reads from the right to the left.
@MainActor final class OtherWayTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws {
        window = .ofThePhone()
        window.traitOverrides.layoutDirection = .rightToLeft
    }
    private func shows(_ c: UIViewController) { window.rootViewController = c; window.isHidden = false; window.layoutIfNeeded() }
    private func under(_ v: UIView) -> [UIView] { v.subviews.flatMap { [$0] + under($0) } }
    private func text(_ s: String) -> UILabel { let l = UILabel(); l.text = s; return l }
    private func at(_ s: String) throws -> CGRect { let l = try XCTUnwrap(under(window).first { ($0 as? UILabel)?.text == s }); return l.convert(l.bounds, to: window) }

    /// What is held by where words begin and end is as far from the right as it would be from the left.
    func testWhatIsHeldByItsBeginning() {
        let c = UIViewController(), v = c.view!
        func box(_ f: (UIView) -> [NSLayoutConstraint]) -> UIView {
            let b = UIView()
            b.translatesAutoresizingMaskIntoConstraints = false
            v.addSubview(b)
            NSLayoutConstraint.activate(f(b) + [b.widthAnchor.constraint(equalToConstant: 60), b.heightAnchor.constraint(equalToConstant: 10), b.topAnchor.constraint(equalTo: v.topAnchor)])
            return b
        }
        let begins = box { [$0.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 30)] }, ends = box { [$0.trailingAnchor.constraint(equalTo: v.trailingAnchor, constant: -20)] }
        let left = box { [$0.leftAnchor.constraint(equalTo: v.leftAnchor, constant: 30)] }
        let least = box {
            let near = $0.leadingAnchor.constraint(equalTo: v.leadingAnchor)
            near.priority = .defaultLow
            return [near, $0.leadingAnchor.constraint(greaterThanOrEqualTo: v.leadingAnchor, constant: 40)]
        }
        shows(c)
        let w = v.bounds.width
        XCTAssertEqual([begins, ends, left, least].map(\.frame.minX), [w - 90, 20, 30, w - 100])
    }
    func testMarginsByWhereWordsBegin() {
        let c = UIViewController(), v = UIView(frame: CGRect(x: 0, y: 200, width: 100, height: 50))
        c.view.addSubview(v)
        shows(c)
        v.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 1, leading: 40, bottom: 2, trailing: 10)
        XCTAssertEqual(v.layoutMargins, UIEdgeInsets(top: 1, left: 10, bottom: 2, right: 40))
    }
    /// A bar has its first buttons and the way back at the right, and so its large title.
    func testABar() throws {
        let c = UIViewController(), own = text("Own"), other = text("Other")
        for l in [own, other] { l.frame.size = CGSize(width: 50, height: 20) }
        (c.navigationItem.leftBarButtonItem, c.navigationItem.rightBarButtonItem) = (UIBarButtonItem(customView: own), UIBarButtonItem(customView: other))
        shows(UINavigationController(rootViewController: c))
        XCTAssertGreaterThan(try at("Own").minX, 300)
        XCTAssertLessThan(try at("Other").maxX, 100)
        window.traitOverrides.layoutDirection = .leftToRight
        window.layoutIfNeeded()
        XCTAssertLessThan(try at("Own").maxX, 100)
        XCTAssertGreaterThan(try at("Other").minX, 300)
    }
    func testAField() {
        let c = UIViewController(), f = UITextField(frame: CGRect(x: 0, y: 100, width: 200, height: 40)), star = UIView(frame: CGRect(x: 0, y: 0, width: 20, height: 20))
        (f.text, f.clearButtonMode, f.leftView, f.leftViewMode) = ("Words", .always, star, .always)
        c.view.addSubview(f)
        shows(c)
        XCTAssertEqual(star.frame.minX, 180)
        XCTAssertLessThan(f.clearButtonRect(forBounds: f.bounds).maxX, 30)
        let room = f.textRect(forBounds: f.bounds)
        XCTAssertLessThanOrEqual(room.maxX, 180)
        XCTAssertGreaterThan(room.minX, f.clearButtonRect(forBounds: f.bounds).maxX)
    }
    /// The glass of SwiftUI's bars is where their buttons are, and the field to search is there if the whole stack is asked for it.
    func testSwiftUIsBars() async throws {
        struct Named: View { let n: String; var body: some View { Button(n) {}.accessibilityIdentifier(n) } }
        let v = NavigationStack {
            List { Text("Row") }.navigationTitle("Title").toolbar {
                ToolbarItem(placement: .topBarLeading) { Named(n: "First") }
                ToolbarItem(placement: .topBarTrailing) { Named(n: "Last") }
            }
        }.searchable(text: .constant(""))
        shows(UIHostingController(rootView: v))
        await arrives()
        window.layoutIfNeeded()
        func spoken(_ o: NSObject) -> [NSObject] { [o] + ((o.accessibilityElements as? [NSObject]) ?? (o as? UIView)?.subviews ?? []).flatMap(spoken) }
        let all = spoken(window)
        func place(_ n: String) throws -> CGRect { try XCTUnwrap(all.first { ($0 as? any UIAccessibilityIdentification)?.accessibilityIdentifier == n }, n).accessibilityFrame }
        XCTAssertGreaterThan(try place("First").minX, 250)
        XCTAssertLessThan(try place("Last").maxX, 150)
        XCTAssertTrue(all.contains { ($0 as? UITextField)?.placeholder == "Search" })
    }
    /// The first page is at the right, and so is what is scrolled to by its beginning.
    func testPagesAndPlacesInARow() async throws {
        final class Kept: ObservableObject { @Published var page = 0; var reader: ScrollViewProxy? }
        struct Pages: View {
            @ObservedObject var kept: Kept
            var body: some View {
                TabView(selection: $kept.page) { ForEach(0..<4) { Text("Page \($0)").tag($0) } }.tabViewStyle(.page).frame(height: 100)
                ScrollViewReader { p in ScrollView(.horizontal) { HStack(spacing: 0) { ForEach(0..<20) { Text("\($0)").frame(width: 100, height: 40).id($0) } } }.onAppear { kept.reader = p } }
            }
        }
        let kept = Kept()
        shows(UIHostingController(rootView: Pages(kept: kept)))
        await arrives()
        window.layoutIfNeeded()
        let all = under(window).compactMap { $0 as? UIScrollView }, wide = window.bounds.width
        let pages = try XCTUnwrap(all.first { $0.contentSize.width == 4 * wide }), row = try XCTUnwrap(all.first { $0.contentSize.width == 2000 })
        XCTAssertEqual(pages.contentOffset.x, 3 * wide)
        XCTAssertEqual(row.contentOffset.x, 2000 - wide)
        // Who moves it with a finger comes to the second.
        pages.contentOffset.x = 2 * wide
        await arrives()
        XCTAssertEqual(kept.page, 1)
        kept.reader?.scrollTo(3, anchor: .leading)
        await arrives()
        XCTAssertEqual(row.contentOffset.x, 2000 - 300 - wide)
        kept.reader?.scrollTo(10, anchor: .trailing)
        await arrives()
        XCTAssertEqual(row.contentOffset.x, 2000 - 1100)
    }
    private func pull(from a: CGPoint, by x: CGFloat) async throws {
        let f = Finger(a, in: window)
        f.down()
        for i in 1...15 { f.move(to: CGPoint(x: a.x + x * CGFloat(i) / 15, y: a.y)); try await Task.sleep(for: .milliseconds(5)) }
        for _ in 1...5 { try await Task.sleep(for: .milliseconds(20)); f.move(to: CGPoint(x: a.x + x, y: a.y)) }
        f.up()
        try await Task.sleep(for: .milliseconds(700))
    }
    /// The upper screen of a stack goes away to the left, drawn there from the right; to the other side it stays.
    func testAFingerDrawsAScreenAwayToTheLeft() async throws {
        let one = UIViewController(), two = UIViewController(), n = UINavigationController(rootViewController: one)
        n.pushViewController(two, animated: false)
        shows(n)
        await arrives()
        try await pull(from: CGPoint(x: 3, y: 400), by: 300)
        XCTAssertEqual(n.viewControllers, [one, two])
        try await pull(from: CGPoint(x: 399, y: 400), by: -300)
        XCTAssertEqual(n.viewControllers, [one])
    }
    /// What a row does at its end is at the left then, and comes as the row is drawn to the right.
    func testWhatARowDoesComesFromTheOtherSide() async throws {
        final class Said { var all: [String] = [] }
        let said = Said()
        shows(UIHostingController(rootView: List { ForEach(0..<3, id: \.self) { i in Text("Row \(i)").swipeActions { Button("Send") { said.all.append("send \(i)") } }.swipeActions(edge: .leading) { Button("Pin") { said.all.append("pin \(i)") } } } }))
        await arrives()
        func look(_ o: NSObject, _ n: String) -> CGRect? {
            if o.accessibilityLabel == n, o.accessibilityFrame.width > 0 { return o.accessibilityFrame }
            return ((o.accessibilityElements ?? []) + ((o as? UIView)?.subviews ?? [])).lazy.compactMap { ($0 as? NSObject).flatMap { look($0, n) } }.first
        }
        let words = try XCTUnwrap(look(window, "Row 0")), next = try XCTUnwrap(look(window, "Row 1"))
        XCTAssertGreaterThan(words.minX, 300)
        try await pull(from: CGPoint(x: 60, y: words.midY), by: 320)
        XCTAssertEqual(said.all, ["send 0"])
        try await pull(from: CGPoint(x: 340, y: next.midY), by: -320)
        XCTAssertEqual(said.all, ["send 0", "pin 1"])
    }
    /// What a field asks for begins where the app's words do, whatever its letters are.
    func testWhatAFieldAsksFor() throws {
        let c = UIViewController(), f = UITextField(frame: CGRect(x: 0, y: 100, width: 200, height: 40))
        f.placeholder = "Words"
        c.view.addSubview(f)
        shows(c)
        func inked() -> ClosedRange<Int>? {
            let i = UIGraphicsImageRenderer(bounds: f.bounds).image { f.layer.render(in: $0.cgContext) }.cgImage!
            var px = [UInt8](repeating: 0, count: i.width * i.height * 4)
            px.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: i.width, height: i.height, bitsPerComponent: 8, bytesPerRow: i.width * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(i, in: CGRect(x: 0, y: 0, width: i.width, height: i.height)) }
            let x = (0..<i.width).filter { x in (0..<i.height).contains { px[($0 * i.width + x) * 4 + 3] > 40 } }.map { $0 * 200 / i.width }
            return x.first.map { $0...x.last! }
        }
        XCTAssertGreaterThan(try XCTUnwrap(inked()).lowerBound, 100)
        f.text = "Words"
        XCTAssertLessThan(try XCTUnwrap(inked()).upperBound, 100)
    }
    /// A number in a circle has a form with the digits of other languages.
    func testDigitsOfSymbols() throws {
        let all = try ["3.circle.fill", "3.circle.fill.ar", "3.circle.fill.hi"].map { try XCTUnwrap(UIImage(systemName: $0)).pngData() }
        XCTAssertEqual(Set(all).count, 3)
    }
}
