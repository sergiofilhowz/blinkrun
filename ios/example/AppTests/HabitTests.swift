@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
import SwiftUI
import XCTest
@testable import App

/// What whole apps do that one view alone doesn't show: the keys go when a list is scrolled, a sheet makes room for them, a tab that is
/// chosen again goes back. The places are those of twelve small apps on an iPhone 17.
@MainActor final class HabitTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone() }
    override func tearDown() async throws { Menus.close(); Asked.isOn = false; window.isHidden = true }
    private func show(_ v: some View) {
        window.rootViewController = UIHostingController(rootView: v)
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
    }
    private func views<V: UIView>(_ of: V.Type = V.self) -> [V] { func look(_ v: UIView) -> [V] { (v as? V).map { [$0] } ?? [] + v.subviews.flatMap(look) }; return look(window) }
    private func finger(_ x: CGFloat, _ y: CGFloat, to: CGPoint? = nil) {
        let f = Finger(CGPoint(x: x, y: y), in: window)
        f.down()
        if let to { for i in 1...10 { f.move(to: CGPoint(x: x + (to.x - x) * CGFloat(i) / 10, y: y + (to.y - y) * CGFloat(i) / 10)) } }
        f.up()
    }
    /// What a test that looks at the app finds: what it is called, where it is, and its identifier
    private func asked(_ label: String) -> [(isWords: Bool, frame: CGRect, name: String)] {
        window.layoutIfNeeded()
        Asked.isOn = true
        defer { Asked.isOn = false }
        return Asked.tree().filter { $0.label == label }.map { ($0.kind == .staticText, $0.frame, $0.name) }
    }
    private func wait(_ ms: Int = 600) async { try? await Task.sleep(for: .milliseconds(ms)) }

    // MARK: Keys
    private struct Lines: View {
        let how: ScrollDismissesKeyboardMode?
        @State private var words = ""
        private var list: some View { List { TextField("Field", text: $words); ForEach(0..<40, id: \.self) { Text("Row \($0)") } } }
        var body: some View { if let how { list.scrollDismissesKeyboard(how) } else { list } }
    }
    func testAListThatIsScrolledSendsTheKeysAway() async throws {
        for (how, stays) in [(nil, false), (.immediately, false), (.never, true)] as [(ScrollDismissesKeyboardMode?, Bool)] {
            show(Lines(how: how))
            let f = try XCTUnwrap(views(UITextField.self).first)
            XCTAssertTrue(f.becomeFirstResponder())
            await wait()
            finger(200, 450, to: CGPoint(x: 200, y: 400))
            await wait()
            XCTAssertEqual(f.isFirstResponder, stays, "\(String(describing: how))")
            f.resignFirstResponder()
            await wait()
        }
    }
    private struct Field: View { @State var words = ""; var body: some View { TextField("Message", text: $words, axis: .vertical).padding() } }
    /// Nothing of a field that grows is seen outside of it, and its caret is there, as high as its letters, before there are any.
    func testTheCaretOfAnEmptyFieldThatGrows() async throws {
        show(Field())
        let t = try XCTUnwrap(views(UITextView.self).first)
        XCTAssertTrue(t.clipsToBounds)
        XCTAssertEqual(t.caretRect(for: t.beginningOfDocument), CGRect(x: 0, y: -1, width: 2, height: 22))
        let u = UITextView(frame: CGRect(x: 0, y: 0, width: 200, height: 60))
        u.font = .systemFont(ofSize: 17)
        XCTAssertEqual(u.caretRect(for: u.beginningOfDocument), CGRect(x: 4, y: 7, width: 2, height: 22), "as with a letter in it")
        u.textAlignment = .center
        XCTAssertEqual(u.caretRect(for: u.beginningOfDocument).minX, 99)
    }

    // MARK: Sheets and tabs
    private struct Sheet: View {
        @State private var words = ""
        var body: some View { Color.clear.sheet(isPresented: .constant(true)) { TextField("Field", text: $words).frame(maxHeight: .infinity, alignment: .top).padding().presentationDetents([.medium, .large]) } }
    }
    func testASheetGrowsForTheKeys() async throws {
        show(Sheet())
        await wait(900)
        let f = try XCTUnwrap(views(UITextField.self).first), low = f.convert(CGPoint.zero, to: nil).y
        XCTAssertGreaterThan(low, 400)
        XCTAssertTrue(f.becomeFirstResponder())
        await wait(900)
        XCTAssertLessThan(f.convert(CGPoint.zero, to: nil).y, 120, "it has its largest height")
        f.resignFirstResponder()
        await wait(900)
        XCTAssertEqual(f.convert(CGPoint.zero, to: nil).y, low, accuracy: 0.5)
    }
    private struct Tabs: View {
        var body: some View {
            TabView {
                Tab("Home", systemImage: "house") { NavigationStack { List(0..<40) { i in NavigationLink("Row \(i)") { Text("There") } }.navigationTitle("Home") } }
                Tab("Plain", systemImage: "star") { ScrollView { VStack { ForEach(0..<60, id: \.self) { Text("Line \($0)") } } } }
            }
        }
    }
    func testATabThatIsChosenAgainGoesBack() async throws {
        show(Tabs())
        await wait()
        let home = try XCTUnwrap(asked("Home").first { $0.frame.minY > 700 }).frame, plain = try XCTUnwrap(asked("Plain").first { $0.frame.minY > 700 }).frame
        finger(200, 260)
        await wait(900)
        XCTAssertFalse(asked("There").isEmpty)
        finger(home.midX, home.midY)
        await wait(900)
        XCTAssertTrue(asked("There").isEmpty, "to the first of its screens")
        finger(plain.midX, plain.midY)
        await wait()
        let s = try XCTUnwrap(views(UIScrollView.self).first { $0.contentSize.height > 1000 && $0.window != nil && $0.contentOffset.y <= 0 })
        let top = s.contentOffset.y
        s.contentOffset.y = 300
        finger(plain.midX, plain.midY)
        await wait(1500)
        XCTAssertEqual(s.contentOffset.y, top, accuracy: 0.5, "and to the top")
    }

    // MARK: Bars
    private struct Buttons: View {
        var body: some View {
            NavigationStack {
                List { Text("Row") }.navigationTitle("Title").navigationBarTitleDisplayMode(.inline).toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Save") {} }
                    ToolbarItem(placement: .confirmationAction) { Button("Save") {} }
                }
            }
        }
    }
    /// What confirms has bolder words than what only does something.
    func testWhatConfirmsIsBolder() async throws {
        show(Buttons())
        // Each has twelve points at both sides of its words.
        let all = asked("Save").map(\.frame).sorted { $0.minX < $1.minX }.map(\.width)
        XCTAssertEqual(all.count, 2)
        XCTAssertEqual(all[0] - 24, 37.667, accuracy: 0.01)
        XCTAssertEqual(all[1] - 24, 38.333, accuracy: 0.01)
    }
    private struct Search: View {
        @State private var words = ""
        var body: some View { NavigationStack { List(0..<40) { i in NavigationLink("Row \(i)") { Text("There") } }.navigationTitle("Title").searchable(text: $words, placement: .navigationBarDrawer(displayMode: .always), prompt: "A town") } }
    }
    /// Its prompt is seen on the glass of a bar too, and who comes back finds the search as it was, but without the keys.
    func testASearchThatOneComesBackTo() async throws {
        show(Search())
        let f = try XCTUnwrap(views(UITextField.self).first)
        XCTAssertEqual(f.attributedPlaceholder?.string, "A town")
        let at = f.convert(CGPoint(x: 100, y: 11), to: nil)
        finger(at.x, at.y)
        await wait(900)
        XCTAssertTrue(f.isFirstResponder)
        XCTAssertEqual(f.attributedPlaceholder?.string, "A town")
        finger(100, 180)
        await wait(900)
        XCTAssertFalse(asked("There").isEmpty)
        finger(38, 84)
        await wait(900)
        XCTAssertTrue(asked("There").isEmpty)
        let now = try XCTUnwrap(views(UITextField.self).first)
        XCTAssertFalse(now.isFirstResponder)
        XCTAssertLessThan(now.convert(CGPoint.zero, to: nil).y, 90, "it is still open")
    }

    // MARK: Rows
    private struct Rows: View {
        @State var edits: EditMode
        @State private var all = ["One", "Two", "Three"]
        var body: some View {
            List { ForEach(all, id: \.self) { Text($0) }.onDelete { all.remove(atOffsets: $0) }.onMove { all.move(fromOffsets: $0, toOffset: $1) }; LabeledContent { Text("2021") } label: { Label("Since", systemImage: "star") } }.environment(\.editMode, $edits)
        }
    }
    func testRowsThatAreEdited() async throws {
        show(Rows(edits: .active))
        await wait()
        let grip = try XCTUnwrap(asked("Reorder One").first ?? asked("Reorder").first).frame
        XCTAssertEqual(grip.width, 27, accuracy: 0.1)
        XCTAssertEqual(grip.midX, 354, accuracy: 0.1)
        XCTAssertEqual(asked("Since").filter { $0.isWords }.count, 1)
    }
    func testADeleteAtTheSideHasNoIdentifier() async throws {
        show(Rows(edits: .inactive))
        await wait()
        let r = try XCTUnwrap(asked("One").first).frame
        finger(300, r.midY, to: CGPoint(x: 180, y: r.midY))
        await wait()
        let all = asked("Delete")
        XCTAssertFalse(all.isEmpty)
        XCTAssertEqual(all.map(\.name).filter { !$0.isEmpty }, [])
    }

    // MARK: What lies under a bar, and under a menu
    private struct Long: View { var body: some View { NavigationStack { ScrollView { VStack { ForEach(0..<60, id: \.self) { Text("Line \($0)") } } }.navigationTitle("Title") } } }
    /// A large title that has gone takes no room any more.
    func testWhatALargeTitleCovers() async throws {
        show(Long())
        let s = try XCTUnwrap(views(UIScrollView.self).first)
        XCTAssertEqual(s.coveredInset.top, 168)
        s.contentOffset.y = 300
        window.layoutIfNeeded()
        XCTAssertEqual(s.coveredInset.top, 116)
        s.scrollRectToVisible(CGRect(x: 0, y: 420, width: 10, height: 10), animated: false)
        XCTAssertEqual(s.contentOffset.y, 300, "that is seen already")
    }
    private struct Ends: View {
        @State private var count = 14
        var body: some View {
            ScrollViewReader { r in
                ScrollView { LazyVStack(spacing: 8) { ForEach(0..<count, id: \.self) { Text("Line \($0)").frame(height: 50.1) } } }.defaultScrollAnchor(.bottom)
                    .onChange(of: count) { r.scrollTo(count - 1, anchor: .bottom) }
                Button("More") { count += 1 }
            }
        }
    }
    /// Who holds on to the end is there, and not at the last row, which ends a little sooner.
    func testTheEndOfALazyStack() async throws {
        show(Ends())
        await wait()
        let s = try XCTUnwrap(views(UIScrollView.self).first), more = try XCTUnwrap(asked("More").first).frame
        func end() -> CGFloat { s.contentSize.height - s.bounds.height + s.adjustedContentInset.bottom }
        XCTAssertEqual(s.contentOffset.y, end(), accuracy: 0.01)
        finger(more.midX, more.midY)
        await wait()
        XCTAssertEqual(s.contentOffset.y, end(), accuracy: 0.01)
    }
}
