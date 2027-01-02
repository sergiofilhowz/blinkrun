@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
@_spi(Modules) import SwiftUI
import XCTest
@testable import App

/// What a finger does to the rows of a list: it carries them, and has what is beside and behind them.
@MainActor final class RowTests: XCTestCase {
    private final class Said { var rows = Array(0..<6), log: [String] = [] }
    private struct Rows: View {
        let said: Said
        @State var rows = Array(0..<6)
        @State var mode: EditMode
        var body: some View {
            List {
                Section { Text("Above"); Text("Beside").swipeActions { Button("Send") { said.log.append("send") } } }
                Section {
                    ForEach(rows, id: \.self) { i in Text("Row \(i)").swipeActions(edge: .leading) { Button("Pin") { said.log.append("pin \(i)") }.tint(.orange) } }
                        .onDelete { rows.remove(atOffsets: $0); said.log.append("delete") }
                        .onMove { rows.move(fromOffsets: $0, toOffset: $1); said.log.append("move \($0.first!) \($1)") }
                }
            }
            .environment(\.editMode, $mode)
            .onChange(of: rows, initial: true) { said.rows = rows }
        }
    }
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone() }
    override func tearDown() async throws { window.isHidden = true; Frame.stands = nil }
    private func show(_ mode: EditMode) -> Said {
        let said = Said()
        window.rootViewController = UIHostingController(rootView: Rows(said: said, mode: mode))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        return said
    }
    /// The middle of what is read like that.
    private func place(_ label: String) throws -> CGPoint {
        func look(_ o: NSObject) -> CGRect? {
            if o.accessibilityLabel == label, o.accessibilityFrame.width > 0 { return o.accessibilityFrame }
            for one in (o.accessibilityElements ?? []) + ((o as? UIView)?.subviews ?? []) { if let one = one as? NSObject, let r = look(one) { return r } }
            return nil
        }
        let r = try XCTUnwrap(look(window), label)
        return CGPoint(x: r.midX, y: r.midY)
    }

    /// What is said of a `ForEach`, a `Group` or a `Section` is said of each of its rows; what a row says itself comes first, and is beside it.
    func testSidesOfManyRows() throws {
        struct Many: View {
            let of: Int, said: Said
            private func go(_ n: String) -> some View { Button(n) { said.log.append(n) } }
            private var rows: some View { ForEach(0..<3) { Text("Row \($0)") } }
            var body: some View {
                switch of {
                case 0: List { rows.swipeActions { go("Go") } }
                case 1: List { Group { Text("Row 0"); Text("Row 1"); Text("Row 2") }.swipeActions { go("Go") } }
                case 2: List { Section { rows } header: { Text("Head") }.swipeActions { go("Go") } }
                case 3: List { ForEach(0..<3) { n in Text("Row \(n)").swipeActions { go("Own") } }.swipeActions { go("Go") } }
                default: List { ForEach(0..<3) { n in Text("Row \(n)").swipeActions { go("Own") } }.onDelete { _ in }.swipeActions(edge: .leading) { go("Go") } }
                }
            }
        }
        // Those nearest to the edge, and those beside them
        for (of, all) in [["Go"], ["Go"], ["Go"], ["Own", "Go"], ["Own"]].enumerated() {
            let said = Said()
            window.rootViewController = UIHostingController(rootView: Many(of: of, said: said))
            window.makeKeyAndVisible()
            window.layoutIfNeeded()
            let y = try place("Row 1").y
            for n in all.indices {
                swipe(380, -CGFloat(60 * all.count + 30), y)
                Frame.stands = Frame.time + 2
                let f = Finger(CGPoint(x: 360 - 60 * CGFloat(n), y: y), in: window)
                f.down(); f.up()
                Frame.stands = Frame.time + 2
            }
            XCTAssertEqual(said.log, all, "\(of)")
        }
    }
    /// `nil` is the ground of a row of which nothing is said; what isn't as high as the row lies in the middle of it.
    func testGroundsOfRows() throws {
        struct Grounds: View {
            var body: some View {
                List {
                    Section { ForEach(0..<3) { Text("Row \($0)").listRowBackground($0 == 1 ? Color.red : nil) }.listRowBackground(Color.green); Text("Last") }.listRowBackground(Color.yellow)
                    Text("Thin").listRowBackground(Color.blue.frame(height: 10))
                }
            }
        }
        window.rootViewController = UIHostingController(rootView: Grounds())
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        let p = Pixels(window.screen.picture())
        func at(_ row: String, _ dy: CGFloat = 0) throws -> [UInt8] { let y = try place(row).y; return Array(p.at(300, y + dy).prefix(3)) }
        XCTAssertEqual(try at("Row 0"), [255, 255, 255])
        XCTAssertEqual(try at("Row 2"), [255, 255, 255])
        XCTAssertNotEqual(try at("Row 1"), [255, 255, 255])
        XCTAssertNotEqual(try at("Last"), try at("Row 1"))
        XCTAssertNotEqual(try at("Thin"), try at("Thin", -15))
        XCTAssertEqual(try at("Thin", 15), try at("Thin", -15))
    }
    /// What `listRowInsets` says of a section is said of its header and footer as well, and moves the beginning of the lines, but not their end.
    func testInsetsOfASection() throws {
        struct Insets: View {
            var body: some View {
                List { Section { Text("One"); Text("Two") } header: { Text("Head") } footer: { Text("Foot") }.listRowInsets(EdgeInsets(top: 30, leading: 60, bottom: 2, trailing: 0)); Text("Other") }
            }
        }
        window.rootViewController = UIHostingController(rootView: Insets())
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        let one = try place("One").y, two = try place("Two").y, p = Pixels(window.screen.picture())
        XCTAssertEqual(two - one, 52.33, accuracy: 0.4)
        XCTAssertEqual(one - (try place("Head").y), 52.33, accuracy: 0.4)
        XCTAssertEqual(try place("Foot").y - two, 50, accuracy: 0.5)
        // Under the words, which have 2 points to the end of their row
        func inks(_ x: CGFloat) -> Bool { stride(from: one + 10.8, to: one + 13, by: 1 / 3).contains { p.at(x, $0) != p.at(40, $0) } }
        XCTAssertTrue(inks(80)); XCTAssertTrue(inks(364)); XCTAssertFalse(inks(70)); XCTAssertFalse(inks(369))
    }
    func testARowIsCarriedByItsHandle() throws {
        let said = show(.active), from = try place("Row 1"), to = try place("Row 4"), f = Finger(CGPoint(x: 402 - 43, y: from.y), in: window)
        f.down()
        for i in 1...10 { f.move(to: CGPoint(x: 402 - 43, y: from.y + (to.y - from.y) * CGFloat(i) / 10)) }
        XCTAssertEqual(said.rows, [0, 1, 2, 3, 4, 5], "nothing is told before it is let go")
        f.up()
        XCTAssertEqual(said.log, ["move 1 5"])
        XCTAssertEqual(said.rows, [0, 2, 3, 4, 1, 5])
        XCTAssertEqual(try place("Row 1").y, to.y, accuracy: 0.5)
    }
    /// Near the end of what is seen the list goes by under the row, and more rows come.
    func testAListScrollsUnderARowThatIsCarried() async throws {
        final class Many { var rows = Array(0..<60) }
        struct Long: View {
            let many: Many
            @State var rows = Array(0..<60)
            var body: some View { List { ForEach(rows, id: \.self) { Text("Row \($0)") }.onMove { rows.move(fromOffsets: $0, toOffset: $1); many.rows = rows } }.environment(\.editMode, .constant(.active)) }
        }
        let many = Many()
        window.rootViewController = UIHostingController(rootView: Long(many: many))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        let from = try place("Row 1"), f = Finger(CGPoint(x: 402 - 43, y: from.y), in: window)
        f.down()
        for i in 1...10 { f.move(to: CGPoint(x: 402 - 43, y: from.y + (825 - from.y) * CGFloat(i) / 10)) }
        try await Task.sleep(nanoseconds: 800_000_000)
        f.move(to: CGPoint(x: 402 - 43, y: 500))
        window.layoutIfNeeded()
        let still = try place("Row 20").y
        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertEqual(try place("Row 20").y, still, "away from the end it stands")
        f.up()
        let at = try XCTUnwrap(many.rows.firstIndex(of: 1))
        XCTAssertGreaterThan(at, 14)
        XCTAssertEqual(try place("Row 1").y, 500, accuracy: 27)
        XCTAssertEqual(many.rows.filter { $0 != 1 }, Array(0..<60).filter { $0 != 1 })
    }
    func testARowIsCarriedUpAfterALongPress() async throws {
        let said = show(.inactive), from = try place("Row 3"), to = try place("Row 0"), f = Finger(from, in: window)
        f.down()
        try await Task.sleep(for: .milliseconds(560))
        f.move(to: CGPoint(x: from.x, y: to.y + 20))
        f.move(to: CGPoint(x: from.x, y: to.y - 300))
        f.up()
        XCTAssertEqual(said.log, ["move 3 0"], "no farther than its section")
        XCTAssertEqual(said.rows, [3, 0, 1, 2, 4, 5])
    }
    func testARowThatComesBackIsntMoved() throws {
        let said = show(.active), from = try place("Row 1"), f = Finger(CGPoint(x: 402 - 43, y: from.y), in: window)
        f.down()
        f.move(to: CGPoint(x: 402 - 43, y: from.y + 90))
        f.move(to: CGPoint(x: 402 - 43, y: from.y + 10))
        f.up()
        XCTAssertEqual(said.log, [])
        // One that is taken away from the finger isn't either.
        let g = Finger(CGPoint(x: 402 - 43, y: from.y), in: window)
        g.down()
        g.move(to: CGPoint(x: 402 - 43, y: from.y + 90))
        g.cancel()
        XCTAssertEqual(said.log, [])
    }
    func testTheOthersMakeRoomForARowAndItsPictureFollows() throws {
        _ = show(.active)
        let from = try place("Row 1"), f = Finger(CGPoint(x: 402 - 43, y: from.y), in: window), t = CACurrentMediaTime()
        Frame.stands = t
        f.down()
        f.move(to: CGPoint(x: 402 - 43, y: from.y + 80))
        Frame.stands = t + 2
        let p = Pixels(window.screen.picture())
        // The second row stands where the first stood, and there is nothing under the picture between the third and the fourth.
        XCTAssertEqual(p.at(8, from.y)[0], 242, accuracy: 1)
        XCTAssertLessThan(p.at(200, from.y + 80 + 26 + 2)[0], 240, "its shadow")
        XCTAssertGreaterThan(p.at(12, from.y + 80)[0], 250, "a little wider than the others")
        f.up()
    }
    private func swipe(_ from: CGFloat, _ by: CGFloat, _ y: CGFloat) { let f = Finger(CGPoint(x: from, y: y), in: window); f.down(); for i in 1...20 { f.move(to: CGPoint(x: from + by * CGFloat(i) / 20, y: y)) }; f.up() }
    func testASwipeShowsTheButtonsOfARow() throws {
        let said = show(.inactive), at = try place("Row 2")
        swipe(60, 90, at.y)
        Frame.stands = CACurrentMediaTime() + 2
        let f = Finger(CGPoint(x: 50, y: at.y), in: window)
        f.down(); f.up()
        XCTAssertEqual(said.log, ["pin 2"])
        // It closes by itself, and can be swiped the other way then.
        Frame.stands = Frame.time + 2
        swipe(380, -360, at.y)
        XCTAssertEqual(said.log, ["pin 2", "delete"])
    }
    /// Each view that is said by itself is a row of its own.
    func testRowsOfOneSectionArentOpenedTogether() throws {
        let said = show(.inactive), above = try place("Above"), beside = try place("Beside")
        swipe(380, -90, above.y)
        Frame.stands = CACurrentMediaTime() + 2
        let p = Pixels(window.screen.picture())
        XCTAssertEqual(p.at(300, above.y - 20), p.at(300, beside.y - 20), "nothing to uncover, and nobody else's")
        swipe(380, -90, beside.y)
        Frame.stands = Frame.time + 2
        let f = Finger(CGPoint(x: 350, y: beside.y), in: window)
        f.down(); f.up()
        XCTAssertEqual(said.log, ["send"])
    }
    func testALongSwipeDeletesARow() throws {
        let said = show(.inactive)
        swipe(380, -360, try place("Row 2").y)
        XCTAssertEqual(said.log, ["delete"])
        XCTAssertEqual(said.rows, [0, 1, 3, 4, 5])
    }

    // MARK: Buttons in rows

    private struct Mixed: View {
        let said: Said
        @State var on = false
        @State var one = 1
        private func say(_ s: String) -> () -> Void { { said.log.append(s) } }
        var body: some View {
            List {
                HStack { Button("A", action: say("A")); Spacer(); Button("B", action: say("B")) }
                HStack { Text("Words"); Button("C", role: .destructive, action: say("C")); Button("Apart", action: say("apart")).buttonStyle(.borderless) }
                Button("Plain", action: say("plain")).buttonStyle(.plain)
                Button("Off", action: say("off")).disabled(true)
                HStack { Toggle("Switch", isOn: $on); Button("J", action: say("J")) }
                HStack { Button("F", action: say("F")); Text("Tapped").onTapGesture(perform: say("tapped")) }
                Button("Unheard", action: say("unheard")).allowsHitTesting(false)
                Menu("Menu") { Button("Inside") {} }
                Link("Link", destination: URL(string: "about:blank")!).environment(\.openURL, OpenURLAction { _ in said.log.append("link"); return .handled })
            }
        }
    }
    /// A row is its buttons, all of them that have no style of their own, wherever in it the finger is; what hears a finger itself has it alone.
    func testAFingerAnywhereInARowIsForItsButtons() throws {
        let said = Said()
        window.rootViewController = UIHostingController(rootView: Mixed(said: said))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        func tap(_ row: String, x: CGFloat? = nil) throws -> String {
            said.log = []
            let p = try place(row)
            let f = Finger(CGPoint(x: x ?? p.x, y: p.y), in: window)
            f.down(); f.up()
            return said.log.joined(separator: " ")
        }
        XCTAssertEqual(try tap("A"), "A B")
        XCTAssertEqual(try tap("A", x: 200), "A B")
        XCTAssertEqual(try tap("A", x: 20), "A B", "before where its letters begin")
        XCTAssertEqual(try tap("A", x: 8), "", "outside of the card")
        XCTAssertEqual(try tap("Words"), "C")
        XCTAssertEqual(try tap("Apart"), "apart")
        XCTAssertEqual(try tap("Plain"), "plain")
        XCTAssertEqual(try tap("Plain", x: 250), "")
        XCTAssertEqual(try tap("Off"), "")
        XCTAssertEqual(try tap("J", x: 200), "J")
        XCTAssertEqual(try tap("Tapped"), "tapped")
        XCTAssertEqual(try tap("F", x: 300), "F")
        XCTAssertEqual(try tap("Unheard"), "unheard")
        XCTAssertEqual(try tap("Menu", x: 300), "")
        XCTAssertEqual(try tap("Link", x: 300), "link")
    }

    /// The row is grey then, and the letters are as they were; the line over it goes with the one under it.
    func testARowIsGreyUnderAFinger() throws {
        window.rootViewController = UIHostingController(rootView: Mixed(said: Said()))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        let b = try place("Words"), up = try place("A"), edge = ((up.y + b.y) / 2 * 3).rounded() / 3
        func px(_ x: CGFloat, _ y: CGFloat) -> [UInt8] {
            let c = UIScreen.main.picture().cgImage!, d = c.dataProvider!.data! as Data, at = Int((y * 3).rounded(.down)) * c.bytesPerRow + Int(x * 3) * 4
            return Array(d[at..<at + 3])
        }
        XCTAssertEqual(px(200, b.y), [255, 255, 255])
        XCTAssertNotEqual(px(200, edge - 0.3), [255, 255, 255], "the line")
        let f = Finger(CGPoint(x: 200, y: b.y), in: window)
        f.down()
        XCTAssertEqual(px(200, b.y), [209, 209, 214])
        XCTAssertEqual(px(200, edge - 0.3), [255, 255, 255])
        f.up()
        XCTAssertEqual(px(200, b.y), [255, 255, 255])
    }

    // MARK: What is kept

    private struct Long: View {
        @State var open = false
        var body: some View {
            NavigationStack {
                List {
                    Button(open ? "Close" : "Open") { withAnimation { open.toggle() } }
                    if open { Text("More") }
                    TextField("Name", text: .constant("Ann"))
                    Menu("Menu") { Button("Inside") {} }
                    ForEach(0..<60) { i in Text("Row \(i)").swipeActions { Button("Send") {} } }
                }
                .navigationTitle("Long")
            }
        }
    }
    /// What a view wrote is only used again while it would write the same.
    func testWhatIsKeptIsWhatWouldBeWritten() throws {
        KeptLists.checks = true
        defer { KeptLists.checks = false }
        window.rootViewController = UIHostingController(rootView: Long())
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        KeptLists.wrong = []
        var last = UIScreen.main.list(scale: 3)
        func look() { for _ in 0..<12 { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01)); last = UIScreen.main.list(scale: 3) } }
        func changes(_ what: String, _ body: () throws -> Void) rethrows { let was = last; try body(); look(); XCTAssertFalse(was.isSame(as: last), what) }
        try changes("a row more") { let f = Finger(try place("Open"), in: window); f.down(); f.up() }
        try changes("scrolled") { let f = Finger(CGPoint(x: 200, y: 700), in: window); f.down(); for y in stride(from: 690.0, to: 400, by: -20) { f.move(to: CGPoint(x: 200, y: y)); look() }; f.up() }
        try changes("the side of a row") { let p = try place("Row 4"), f = Finger(CGPoint(x: 300, y: p.y), in: window); f.down(); for x in stride(from: 290.0, to: 150, by: -20) { f.move(to: CGPoint(x: x, y: p.y)); look() }; f.up() }
        changes("dark") { window.overrideUserInterfaceStyle = .dark }
        XCTAssertEqual(KeptLists.wrong, [])
    }
}
