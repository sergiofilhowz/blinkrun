import Observation
import SwiftUI
import XCTest
@testable import App

private struct WordKey: FocusedValueKey { typealias Value = String }
private struct PlaceKey: FocusedValueKey { typealias Value = String }
private struct CountKey: FocusedValueKey { typealias Value = Binding<Int> }
private extension FocusedValues {
    var word: String? { get { self[WordKey.self] } set { self[WordKey.self] = newValue } }
    var place: String? { get { self[PlaceKey.self] } set { self[PlaceKey.self] = newValue } }
    var count: Binding<Int>? { get { self[CountKey.self] } set { self[CountKey.self] = newValue } }
}
private enum Field: Hashable { case one, two, three, page, off, sheet, tab }
@Observable private final class Model {
    @ObservationIgnored var run: ((Field?) -> Void)?
    /// What each reader read last, and what was said. Nobody is asked again for those.
    @ObservationIgnored var read: [String: String] = [:]
    @ObservationIgnored var said: [String] = []
    var words: String? = "x"
    var scene = true
    var three = false
    var sheet = false
    var tab = 0
    var path: [Int] = []
}
private final class Thing: ObservableObject { @Published var n = 1 }
private let thing = Thing()

private struct Reader: View {
    let name: String, model: Model
    @FocusedValue(\.word) private var word
    @FocusedValue(\.place) private var place
    @FocusedBinding(\.count) private var count
    @FocusedObject private var thing: Thing?
    var body: some View {
        let _ = model.read[name] = "\(word ?? "-") \(place ?? "-") \(count.map(String.init) ?? "-") \(thing.map { "\($0.n)" } ?? "-")"
        Text(name).onTapGesture { count? += 1 }
    }
}
private struct Screen: View {
    @Bindable var model: Model
    @FocusState private var at: Field?
    @State private var text = ""
    @State private var count = 5
    var body: some View {
        VStack {
            Reader(name: "top", model: model)
            TextField("one", text: $text).focused($at, equals: .one).focusedValue(\.word, "first").focusedValue(\.word, "second").focusedValue(\.count, $count)
            TextField("two", text: $text).focused($at, equals: .two).focusedValue(\.place, model.words).focusedObject(thing)
            if model.three { TextField("three", text: $text).focused($at, equals: .three) }
            TextField("off", text: $text).disabled(true).focused($at, equals: .off)
            if model.scene { Text("s").focusedSceneValue(\.place, "scene") }
            Text("t").focusedSceneValue(\.place, "later")
            NavigationStack(path: $model.path) {
                Reader(name: "root", model: model)
                    .navigationDestination(for: Int.self) { _ in
                        VStack { Reader(name: "page", model: model); TextField("page", text: $text).focused($at, equals: .page).focusedValue(\.word, "paper") }
                    }
            }
            TabView(selection: $model.tab) {
                Tab("A", systemImage: "star", value: 0) { Text("a") }
                Tab("B", systemImage: "star", value: 1) { VStack { Reader(name: "tab", model: model); TextField("tab", text: $text).focused($at, equals: .tab); Text("u").focusedSceneValue(\.place, "tabs") } }
            }
        }
        .focusedValue(\.word, "around")
        .onAppear { model.run = { at = $0; model.said.append("asked \(name(at))") } }
        .onChange(of: at) { was, now in model.said.append("\(name(was)) to \(name(now))") }
        .sheet(isPresented: $model.sheet) { Inside(model: model) }
    }
    private func name(_ f: Field?) -> String { f.map { "\($0)" } ?? "none" }
}
private struct Inside: View {
    let model: Model
    @FocusState private var on: Bool
    @State private var text = ""
    var body: some View {
        Reader(name: "sheet", model: model)
        TextField("sheet", text: $text).focused($on).onAppear { on = true }.onChange(of: on) { model.said.append("sheet \(on)") }
        Text("s").focusedSceneValue(\.place, "cloth")
    }
}

/// Who has the focus, what a `FocusState` says of it, and what is read by it. All as seen on Apple's.
@MainActor final class FocusTests: XCTestCase {
    private var window: UIWindow!
    private let model = Model()
    override func setUp() async throws {
        window = .ofThePhone()
        window.rootViewController = UIHostingController(rootView: Screen(model: model))
        window.makeKeyAndVisible()
        wait(0.2)
    }
    override func tearDown() async throws { window.rootViewController?.dismiss(animated: false); window.isHidden = true }
    private func wait(_ s: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: s)) }
    private func ask(_ f: Field?) { model.run!(f); wait(0.2) }
    private func said() -> [String] { defer { model.said = [] }; return model.said }
    private var holder: String? {
        func first(_ v: UIView) -> UIView? { if v.isFirstResponder { return v }; for s in v.subviews { if let f = first(s) { return f } }; return nil }
        return first(window).map { ($0 as? UITextField)?.placeholder ?? "\(type(of: $0))" }
    }

    /// Who is nearest to the focus comes first, then what the scene says, and of that what is first in the tree.
    func testWhatIsSaidByWhoHasTheFocus() {
        XCTAssertEqual(model.read["top"], "- scene - -")
        ask(.one)
        XCTAssertEqual(model.read["top"], "first scene 5 -")
        ask(.two)
        XCTAssertEqual(model.read["top"], "around x - 1")
        thing.n += 1
        wait(0.1)
        XCTAssertEqual(model.read["top"], "around x - 2")
        // Nil says nothing.
        model.words = nil
        wait(0.1)
        XCTAssertEqual(model.read["top"], "around scene - 2")
        ask(nil)
        XCTAssertEqual(model.read["top"], "- scene - -")
        // That a view is gone with what it said is heard with the next change.
        model.scene = false
        wait(0.1)
        XCTAssertEqual(model.read["top"], "- scene - -")
        ask(.one)
        XCTAssertEqual(model.read["top"], "first later 5 -")
    }
    /// A page, a tab and a sheet read what is said in them; who is around a stack or tabs reads that too, and nobody reads what a sheet says.
    func testAScreenHasValuesOfItsOwn() {
        ask(.one)
        XCTAssertEqual(model.read["root"], "- - - -")
        ask(nil)
        model.path = [1]
        wait(0.6)
        ask(.page)
        XCTAssertEqual(model.read["page"], "paper - - -")
        XCTAssertEqual(model.read["top"], "paper scene - -")
        model.tab = 1
        ask(.tab)
        XCTAssertEqual(model.read["tab"], "- tabs - -")
        XCTAssertEqual(model.read["top"], "around scene - -")
        model.sheet = true
        wait(0.8)
        XCTAssertEqual(model.read["sheet"], "- cloth - -")
        XCTAssertEqual(model.read["top"], "- scene - -")
    }
    private struct Above: View {
        let over: Int, said: (Bool) -> Void
        @FocusState private var typing: Bool
        @State private var shown = false
        @State private var text = ""
        private var field: some View { TextField("over", text: $text).focused($typing).onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { typing = true } } }
        private struct Held: UIViewControllerRepresentable { let c: UIViewController; func makeUIViewController(context: Context) -> UIViewController { c }; func updateUIViewController(_ c: UIViewController, context: Context) {} }
        var body: some View {
            Group {
                switch over {
                case 0: Color.clear.sheet(isPresented: $shown) { field }
                case 1: Color.clear.fullScreenCover(isPresented: $shown) { field }
                default: Held(c: UIHostingController(rootView: field))
                }
            }
            .onAppear { shown = true }
            .onChange(of: typing) { said($1) }
        }
    }
    /// What lies over a screen knows nothing of the focus that a view under it keeps: nobody gets it, and who takes it there isn't told of. One in a controller of its own does.
    func testWhatLiesOverAScreenKnowsNothingOfItsFocus() {
        func run(_ n: Int) -> (said: [Bool], holds: Bool) {
            var all: [Bool] = []
            window.rootViewController = UIHostingController(rootView: Above(over: n) { all.append($0) })
            wait(1.6)
            func field(_ v: UIView) -> UITextField? { (v as? UITextField) ?? v.subviews.lazy.compactMap(field).first }
            let f = (window.rootViewController?.presentedViewController?.view ?? window.rootViewController?.view).flatMap(field)
            let holds = f?.isFirstResponder ?? true
            if !holds { f?.becomeFirstResponder(); wait(0.2); XCTAssertEqual(f?.isFirstResponder, true) }
            defer { window.rootViewController?.dismiss(animated: false); wait(0.1) }
            return (all, holds)
        }
        for n in 0..<2 { let now = run(n); XCTAssertEqual(now.said, [], "\(n)"); XCTAssertFalse(now.holds, "\(n)") }
        let held = run(2)
        XCTAssertEqual(held.said, [true])
        XCTAssertTrue(held.holds)
    }
    /// What one asks for is said once the focus is there, and who can't have it never gets it.
    func testAFocusStateSaysWhatIs() {
        ask(.one)
        XCTAssertEqual(said(), ["asked none", "none to one"])
        XCTAssertEqual(holder, "one")
        ask(.off)
        XCTAssertEqual(said(), ["asked one"])
        // What is there already is nothing to ask for, and takes nothing back.
        model.run!(.two)
        model.run!(.one)
        wait(0.2)
        XCTAssertEqual(said(), ["asked one", "asked one", "one to two"])
        // It gets it when it comes.
        ask(.three)
        XCTAssertEqual(said(), ["asked two"])
        model.three = true
        wait(0.2)
        XCTAssertEqual(said(), ["two to three"])
        XCTAssertEqual(holder, "three")
        // With the view the focus goes, and doesn't come back with it.
        model.three = false
        wait(0.2)
        XCTAssertEqual(said(), ["three to none"])
        XCTAssertNil(holder)
        model.three = true
        wait(0.2)
        XCTAssertEqual(said(), [])
        XCTAssertNil(holder)
    }
    /// Who had it gets it back after a sheet.
    func testAfterASheetTheFocusIsWhereItWas() {
        ask(.one)
        model.sheet = true
        wait(0.8)
        XCTAssertEqual(holder, "sheet")
        XCTAssertEqual(said(), ["asked none", "none to one", "sheet true", "one to none"])
        model.sheet = false
        wait(0.8)
        XCTAssertEqual(holder, "one")
        XCTAssertEqual(Set(said()), ["sheet false", "none to one"])
    }
    /// As it does on the page that another one covered.
    func testAfterAPageTheFocusIsWhereItWas() {
        model.path = [1]
        wait(0.6)
        ask(.page)
        model.path = [1, 2]
        wait(0.6)
        XCTAssertNil(holder)
        XCTAssertEqual(said(), ["asked none", "none to page", "page to none"])
        model.path = [1]
        wait(0.6)
        XCTAssertEqual(holder, "page")
        XCTAssertEqual(said(), ["none to page"])
    }
    /// Of several that hear of one change, what was said first of a view is done first, what is inside before what is around it, and the last one beside it first.
    func testTheOrderOfActions() {
        final class Said { var all: [String] = [] }
        struct Three: View {
            let said: Said, n: Int
            var body: some View {
                VStack {
                    Text("a").onAppear { said.all.append("a") }
                    Text("b").onAppear { said.all.append("b1") }.onAppear { said.all.append("b2") }.onChange(of: n) { said.all.append("c1") }.onChange(of: n) { said.all.append("c2") }
                }.onAppear { said.all.append("around") }
            }
        }
        struct Comes: View { let said: Said, on: Bool, n: Int; var body: some View { VStack { if on { Three(said: said, n: n) } } } }
        let said = Said(), c = UIHostingController(rootView: Comes(said: said, on: false, n: 0))
        window.rootViewController = c
        wait(0.1)
        c.rootView = Comes(said: said, on: true, n: 0)
        wait(0.1)
        XCTAssertEqual(said.all, ["b1", "b2", "a", "around"])
        said.all = []
        c.rootView = Comes(said: said, on: true, n: 1)
        wait(0.1)
        XCTAssertEqual(said.all, ["c1", "c2"])
    }
}

/// The return key takes the focus from a field, but for one that an app gives it back to as it hears of that.
@MainActor final class ReturnTests: XCTestCase {
    private struct One: View {
        let stays: Bool, told: (String) -> Void
        @State private var text = "a"
        @FocusState private var focused: Bool
        var body: some View {
            TextField("Name", text: $text).focused($focused)
                .onSubmit { told("submit"); if stays { focused = true } }
                .onAppear { focused = true }
        }
    }
    func testAFieldThatIsGivenTheFocusBackKeepsIt() throws {
        for stays in [true, false] {
            var told: [String] = []
            let w = UIWindow.ofThePhone()
            w.rootViewController = UIHostingController(rootView: One(stays: stays) { told.append($0) })
            w.makeKeyAndVisible()
            defer { w.isHidden = true }
            func wait() { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3)) }
            func field(_ v: UIView) -> UITextField? { v as? UITextField ?? v.subviews.lazy.compactMap { field($0) }.first }
            wait()
            let f = try XCTUnwrap(field(w))
            XCTAssertTrue(f.isFirstResponder)
            _ = f.delegate?.textFieldShouldReturn?(f)
            wait()
            XCTAssertEqual(told, ["submit"])
            XCTAssertEqual(f.isFirstResponder, stays)
        }
    }
}
