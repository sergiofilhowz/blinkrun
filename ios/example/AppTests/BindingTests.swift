import SwiftUI
import UIKit
import XCTest

/// Who is given a binding into something that is observed hears of it when what is there changes.
@MainActor final class BindingTests: XCTestCase {
    private struct Point { var x = 1, y = 1 }
    private final class Kept: ObservableObject { @Published var n = 1; @Published var p = Point(); @Published var all = [1, 2] }
    private final class Log { var all: [String] = []; func add(_ s: String) { all.append(s) }; func taken() -> [String] { defer { all = [] }; return all.sorted() } }
    private struct Child: View { let name: String, log: Log; @Binding var n: Int; var body: some View { log.add("\(name) \(n)"); return Text("\(n)") } }
    private struct Mid: View { let name: String, log: Log, n: Binding<Int>; var body: some View { Child(name: name, log: log, n: n) } }
    private struct Shown: UIViewRepresentable {
        let log: Log, n: Binding<Int>
        func makeUIView(context: Context) -> UILabel { UILabel() }
        func updateUIView(_ v: UILabel, context: Context) { log.add("kit \(n.wrappedValue)") }
    }
    private struct All: View {
        @ObservedObject var kept: Kept
        let log: Log
        var body: some View {
            VStack {
                Child(name: "n", log: log, n: $kept.n); Mid(name: "deep", log: log, n: $kept.n); Shown(log: log, n: $kept.n)
                Child(name: "x", log: log, n: $kept.p.x); Child(name: "y", log: log, n: $kept.p.y)
                ForEach($kept.all, id: \.self) { $v in Child(name: "each", log: log, n: $v) }
                Child(name: "second", log: log, n: $kept.all[1])
            }
        }
    }
    private var window: UIWindow!
    private func turn() { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05)); window.layoutIfNeeded() }

    func testWhatIsBoundChanges() {
        let kept = Kept(), log = Log()
        window = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        window.rootViewController = UIHostingController(rootView: All(kept: kept, log: log)); window.isHidden = false; window.layoutIfNeeded()
        XCTAssertEqual(log.taken(), ["deep 1", "each 1", "each 2", "kit 1", "n 1", "second 2", "x 1", "y 1"])
        kept.n = 2; turn()
        XCTAssertEqual(log.taken(), ["deep 2", "kit 2", "n 2"])
        kept.p.x = 3; turn()
        XCTAssertEqual(log.taken().filter { !$0.hasPrefix("kit") }, ["x 3"])
        kept.all[1] = 5; turn()
        XCTAssertEqual(log.taken().filter { !$0.hasPrefix("kit") }, ["each 5", "second 5"])
    }
}
