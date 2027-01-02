import XCTest

/// What a test finds around the things of an app: the views of the system's own, which nobody sees. Compared with the simulator's.
final class AroundTests: XCTestCase {
    private let app = XCUIApplication()
    override func setUp() { continueAfterFailure = false; app.launchArguments = ["-screen", "tree"]; app.launch() }

    /// A line for each element: its kind, where it is and what it is called. Of `Other`s that are one in the other and as large as each other there is
    /// one line, with how many they are.
    private func bones(_ e: XCUIElement) -> String {
        var out: [(depth: Int, words: String, many: Int)] = []
        let all = e.debugDescription.split(separator: "\n")
        for line in all.drop(while: { !$0.contains("Element subtree") }).dropFirst().prefix(while: { !$0.hasPrefix("Path to") }) {
            let depth = line.prefix { $0 == " " }.count / 2, body = line.drop { $0 == " " || $0 == "→" }
            let kind = body.prefix { $0 != "," && $0 != "(" }.trimmingCharacters(in: .whitespaces)
            func word(_ name: String) -> String { body.range(of: name + ": '").map { " " + body[$0.upperBound...].prefix { $0 != "'" } } ?? "" }
            let at = body.range(of: "{{").map { body[$0.upperBound...].prefix { $0 != "," || true }.components(separatedBy: "}}")[0] } ?? ""
            let numbers = at.split { !"0123456789.-".contains($0) }.compactMap { Double($0) }.map { String(Int($0.rounded())) }.joined(separator: " ")
            let words = "\(kind) \(numbers)" + word("identifier") + word("label")
            if let last = out.last, last.words == words, last.depth + last.many == depth, kind == "Other" { out[out.count - 1].many += 1 } else { out.append((depth, words, 1)) }
        }
        return out.map { String(repeating: " ", count: $0.depth) + $0.words + ($0.many > 1 ? " x\($0.many)" : "") }.joined(separator: "\n")
    }
    func testRowsAndBars() {
        print(bones(app))
    }
    func testWhatComesOver() {
        app.tabBars.buttons["heart"].tap()
        for name in ["Sheet", "Balloon", "Ask", "Menu"] {
            app.buttons[name].tap()
            sleep(1)
            print("=== \(name)"); print(bones(app))
            switch name {
            case "Sheet": app.swipeDown(velocity: .fast)
            case "Balloon": app.otherElements["PopoverDismissRegion"].tap()
            case "Ask": app.alerts.buttons["Yes"].tap()
            default: app.buttons["In it"].tap()
            }
            sleep(1)
        }
    }
}
