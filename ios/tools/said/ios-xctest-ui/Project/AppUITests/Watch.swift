import XCTest

func say(_ s: String) { print("§ \(s)") }
func plain(_ s: String) -> String { s.replacingOccurrences(of: "0x[0-9a-f]+", with: "0x…", options: .regularExpression).replacingOccurrences(of: "pid: [0-9]+", with: "pid: …", options: .regularExpression) }
/// Named by an Info.plist of its own
final class Watcher: NSObject, XCTestObservation {
    override init() { super.init(); say("watcher: made"); XCTestObservationCenter.shared.addTestObserver(self) }
    func testBundleWillStart(_ b: Bundle) { say("watcher: bundle \(b.bundleURL.lastPathComponent)") }
    func testCaseWillStart(_ c: XCTestCase) { say("watcher: starts \(c.name)") }
    func testCase(_ c: XCTestCase, didRecord i: XCTIssue) { say("watcher: issue \(c.name) type \(i.type.rawValue) '\(plain(i.compactDescription))' detail \(i.detailedDescription == nil ? "nil" : "some") attachments \(i.attachments.map { "\($0.name ?? "nil") \($0.uniformTypeIdentifier)" })") }
}
class Base: XCTestCase {
    var app: XCUIApplication!
    override func setUp() { app = XCUIApplication() }
    func open(_ screen: String = "home") { app.launchArguments = ["-screen", screen]; app.launch() }
    func timed(_ what: String, _ f: () -> Void) { let from = Date(); f(); say(String(format: "%@ took %.1f", what, Date().timeIntervalSince(from))) }
}
