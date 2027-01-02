import SwiftUI
import UniformTypeIdentifiers
import XCTest

/// SwiftUI's ways into the system's screen for files, and the place where an app keeps small things.
@MainActor final class FilingTests: XCTestCase {
    private struct Words: FileDocument {
        static var readableContentTypes: [UTType] { [.plainText] }
        var text: String
        init(_ t: String) { text = t }
        init(configuration c: ReadConfiguration) throws { text = String(decoding: c.file.regularFileContents ?? Data(), as: UTF8.self) }
        func fileWrapper(configuration c: WriteConfiguration) throws -> FileWrapper {
            if text.isEmpty { throw CocoaError(.fileWriteUnknown) }
            return FileWrapper(regularFileWithContents: Data(text.utf8))
        }
    }
    private final class Pages: ReferenceFileDocument {
        static var readableContentTypes: [UTType] { [.plainText] }
        var text = "an object", said: [String] = []
        init() {}
        init(configuration c: ReadConfiguration) throws { text = String(decoding: c.file.regularFileContents ?? Data(), as: UTF8.self) }
        func snapshot(contentType t: UTType) throws -> String { said.append("snapshot \(t)"); return text }
        func fileWrapper(snapshot: String, configuration c: WriteConfiguration) throws -> FileWrapper { said.append("write \(c.contentType)"); return FileWrapper(regularFileWithContents: Data(snapshot.utf8)) }
    }
    @MainActor private final class Model: ObservableObject { @Published var out = false; var said: [String] = [] }
    private struct Screen<V: View>: View {
        @ObservedObject var m: Model
        let of: (Text, Binding<Bool>) -> V
        var body: some View { of(Text("Files"), $m.out) }
    }
    private var window: UIWindow!
    private let m = Model(), shelf = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Files")
    override func setUp() async throws {
        try? FileManager.default.removeItem(at: shelf)
        try FileManager.default.createDirectory(at: shelf, withIntermediateDirectories: true)
        window = .ofThePhone()
    }
    override func tearDown() async throws { window.isHidden = true; window = nil; try? FileManager.default.removeItem(at: shelf) }
    private func rest() async { try? await Task.sleep(for: .milliseconds(700)) }
    /// Opens the screen for files over a view, and ends it by the button at the right, or at the left.
    private func ends<V: View>(saves: Bool = true, _ of: @escaping (Text, Binding<Bool>) -> V) async throws {
        window.rootViewController = UIHostingController(rootView: Screen(m: m, of: of))
        window.makeKeyAndVisible()
        m.out = true
        await rest()
        let c = try XCTUnwrap(window.rootViewController?.presentedViewController), n = try XCTUnwrap(c.children.first as? UINavigationController), i = try XCTUnwrap(n.topViewController?.navigationItem)
        (saves ? i.rightBarButtonItem : i.leftBarButtonItem)?.primaryAction?.performWithSender(nil, target: nil)
        await rest()
        XCTAssertFalse(m.out)
        XCTAssertNil(window.rootViewController?.presentedViewController)
    }
    private func told(_ r: Result<URL, any Error>) { m.said.append((try? r.get().lastPathComponent) ?? "failed") }
    private func told(_ r: Result<[URL], any Error>) { m.said.append((try? r.get().map(\.lastPathComponent).joined(separator: ", ")) ?? "failed") }
    private func text(_ name: String) -> String? { try? String(contentsOf: shelf.appendingPathComponent(name), encoding: .utf8) }

    func testADocumentGoesOut() async throws {
        try await ends { v, on in v.fileExporter(isPresented: on, document: Words("bee"), contentType: .plainText, defaultFilename: "b", onCompletion: self.told) }
        XCTAssertEqual(m.said, ["b.txt"])
        XCTAssertEqual(text("b.txt"), "bee")
    }
    func testAnObjectGoesOut() async throws {
        let d = Pages()
        try await ends { v, on in v.fileExporter(isPresented: on, document: d, defaultFilename: "o.txt", onCompletion: self.told) }
        XCTAssertEqual(m.said, ["o.txt"])
        XCTAssertEqual(d.said, ["snapshot public.plain-text", "write public.plain-text"])
        XCTAssertEqual(text("o.txt"), "an object")
    }
    func testWhatCanBeCarriedGoesOut() async throws {
        try await ends { v, on in v.fileExporter(isPresented: on, item: "words", contentTypes: [.plainText], defaultFilename: "w", onCompletion: self.told) }
        XCTAssertEqual(m.said.count, 1)
        XCTAssertEqual(text(m.said.first ?? ""), "words")
    }
    func testItIsLeft() async throws {
        try await ends(saves: false) { v, on in v.fileExporter(isPresented: on, document: Words("bee"), contentTypes: [.plainText], onCompletion: self.told, onCancellation: { self.m.said.append("cancelled") }) }
        XCTAssertEqual(m.said, ["cancelled"])
    }
    /// What can't be written opens nothing, and says why.
    func testItCantBeWritten() async throws {
        window.rootViewController = UIHostingController(rootView: Screen(m: m) { v, on in v.fileExporter(isPresented: on, document: Words(""), contentType: .plainText, onCompletion: self.told) })
        window.makeKeyAndVisible()
        m.out = true
        await rest()
        XCTAssertEqual(m.said, ["failed"])
        XCTAssertFalse(m.out)
        XCTAssertNil(window.rootViewController?.presentedViewController)
    }
    func testAFileGoesElsewhere() async throws {
        let from = FileManager.default.temporaryDirectory.appendingPathComponent("moved.txt")
        try Data("here".utf8).write(to: from)
        try await ends { v, on in v.fileMover(isPresented: on, file: from, onCompletion: self.told) }
        XCTAssertEqual(m.said, ["moved.txt"])
        XCTAssertEqual(text("moved.txt"), "here")
        XCTAssertFalse(FileManager.default.fileExists(atPath: from.path))
    }

    // MARK: Small things that are kept

    private struct Kept: View {
        @AppStorage("how many") var n = 1
        @AppStorage("how many", store: UserDefaults(suiteName: "filing.other")) var other = 2
        let say: (String) -> Void
        var body: some View { let _ = say("\(n) \(other)"); Text("\(n)").onAppear { n += 10; other += 10 } }
    }
    private struct Keeps: View {
        @ObservedObject var m: Model
        let say: (String) -> Void
        var body: some View { Kept(say: say).defaultAppStorage(UserDefaults(suiteName: m.out ? "filing.two" : "filing.one")!) }
    }
    /// The one that the views around name is meant, if a view doesn't name its own; and the view goes with it when it's another.
    func testWhereSmallThingsAreKept() async throws {
        let all = ["filing.one", "filing.two", "filing.other"].map { UserDefaults(suiteName: $0)! }
        for (i, n) in ["filing.one", "filing.two", "filing.other"].enumerated() { all[i].removePersistentDomain(forName: n) }
        all[1].set(5, forKey: "how many")
        var said: [String] = []
        window.rootViewController = UIHostingController(rootView: Keeps(m: m) { if said.last != $0 { said.append($0) } })
        window.makeKeyAndVisible()
        await rest()
        XCTAssertEqual(all.map { $0.integer(forKey: "how many") }, [11, 5, 12])
        m.out = true
        await rest()
        all[1].set(6, forKey: "how many")
        await rest()
        XCTAssertEqual(said, ["1 2", "11 12", "5 12", "6 12"])
        XCTAssertNil(UserDefaults.standard.object(forKey: "how many"))
    }
}
