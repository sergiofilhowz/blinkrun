@_spi(Fingers) import UIKit
import Network
import SwiftUI
import Testing
import WebKit
import XCTest

/// Fingers and keys as the hardware sends them, which is what some tests make: by functions that are looked up in two libraries of Apple's own.
@MainActor final class HardTests: XCTestCase {
    private typealias Hand = @convention(c) (CFAllocator?, UInt64, UInt32, UInt32, UInt32, UInt32, UInt32, Double, Double, Double, Double, Double, UInt8, UInt8, UInt32) -> Unmanaged<AnyObject>?
    private typealias One = @convention(c) (CFAllocator?, UInt64, UInt32, UInt32, UInt32, Double, Double, Double, Double, Double, Double, Double, Double, Double, Double, UInt8, UInt8, UInt32) -> Unmanaged<AnyObject>?
    private typealias Key = @convention(c) (CFAllocator?, UInt64, UInt32, UInt32, UInt8, UInt32) -> Unmanaged<AnyObject>?
    private typealias Append = @convention(c) (AnyObject, AnyObject, UInt32) -> Void
    private typealias Says = @convention(c) (AnyObject, UInt32, UInt8, UInt8, CFString?, Double, Float) -> Void
    private var window: UIWindow!

    override func setUp() async throws { window = UIWindow(windowScene: UIApplication.shared.connectedScenes.first as! UIWindowScene) }
    override func tearDown() async throws { window.isHidden = true; window = nil }

    private func find<F>(_ name: String, _ of: F.Type) throws -> F {
        let paths = ["/System/Library/Frameworks/IOKit.framework/IOKit", "/System/Library/PrivateFrameworks/BackBoardServices.framework/BackBoardServices"]
        return unsafeBitCast(try XCTUnwrap(paths.lazy.compactMap { dlopen($0, RTLD_NOW).flatMap { dlsym($0, name) } }.first), to: F.self)
    }
    private func send(_ e: AnyObject) { _ = UIApplication.shared.perform(NSSelectorFromString("_enqueueHIDEvent:"), with: e) }
    private func finger(_ p: CGPoint, _ down: Bool, _ radius: Double) throws {
        let now = mach_absolute_time(), on: UInt8 = down ? 1 : 0
        let hand = try XCTUnwrap(find("IOHIDEventCreateDigitizerEvent", Hand.self)(nil, now, 3, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, on, 0)).takeRetainedValue()
        let one = try XCTUnwrap(find("IOHIDEventCreateDigitizerFingerEventWithQuality", One.self)(nil, now, 1, 2, 3, p.x, p.y, 0, 0, 0, radius, radius, 1, 1, 1, on, on, 0)).takeRetainedValue()
        try find("IOHIDEventAppendEvent", Append.self)(hand, one, 0)
        let id = try XCTUnwrap(window.value(forKey: "_contextId") as? NSNumber).uint32Value
        try find("BKSHIDEventSetDigitizerInfo", Says.self)(hand, id, 0, 0, nil, 0, 0)
        send(hand)
    }
    private func tap(_ p: CGPoint, _ radius: Double) async throws {
        try finger(p, true, radius)
        try await Task.sleep(for: .milliseconds(20))
        try finger(p, false, radius)
        try await Task.sleep(for: .milliseconds(20))
    }

    /// A button has what comes down as far from it as half of how wide the finger is.
    func testAWideFingerBesideAButton() async throws {
        var told = 0
        let host = UIHostingController(rootView: ZStack { Color.yellow; Button { told += 1 } label: { Color.red.frame(width: 100, height: 40) } })
        host.safeAreaRegions = []
        window.rootViewController = host
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        let middle = CGPoint(x: window.bounds.midX, y: window.bounds.midY)
        for (off, radius, times) in [(0.0, 20.0, 1), (28, 20, 1), (32, 20, 0), (32, 40, 1), (42, 40, 0)] {
            told = 0
            try await tap(CGPoint(x: middle.x, y: middle.y + off), radius)
            XCTAssertEqual(told, times, "\(off) from the middle, \(radius) wide")
        }
    }

    private func words(_ text: String) -> UITextView {
        let v = UITextView(frame: CGRect(x: 0, y: 100, width: 300, height: 300))
        v.font = .systemFont(ofSize: 17)
        v.autocapitalizationType = .none
        v.text = text
        window.rootViewController = UIViewController()
        window.rootViewController!.view.addSubview(v)
        window.makeKeyAndVisible()
        XCTAssertTrue(v.becomeFirstResponder())
        return v
    }

    func testALetterFromTheKeyboardItself() async throws {
        let v = words("")
        for down in [UInt8(1), 0] { send(try XCTUnwrap(find("IOHIDEventCreateKeyboardEvent", Key.self)(nil, mach_absolute_time(), 7, 4, down, 0)).takeRetainedValue()) }
        try await Task.sleep(for: .milliseconds(20))
        XCTAssertEqual(v.text, "a")
    }

    /// Where the arrows take what is chosen, by the letter, the word, the line and all of it
    func testArrows() {
        let v = words("one two\nthree four")
        func goes(_ k: UIKeyboardHIDUsage, _ held: UIKeyModifierFlags = []) -> [Int] { window.type(k, holding: held); return [v.selectedRange.location, v.selectedRange.length] }
        v.selectedRange = NSRange(location: 5, length: 0)
        XCTAssertEqual(goes(.keyboardLeftArrow), [4, 0])
        XCTAssertEqual(goes(.keyboardRightArrow, .alternate), [7, 0])
        XCTAssertEqual(goes(.keyboardLeftArrow, [.shift, .alternate]), [4, 3])
        XCTAssertEqual(goes(.keyboardLeftArrow, .shift), [3, 4])
        XCTAssertEqual(goes(.keyboardRightArrow), [7, 0])
        XCTAssertEqual(goes(.keyboardLeftArrow, .command), [0, 0])
        XCTAssertEqual(goes(.keyboardDownArrow, .command), [18, 0])
        XCTAssertEqual(goes(.keyboardUpArrow, [.shift, .command]), [0, 18])
    }

    func testWhatIsTakenOut() {
        for (at, key, held, left) in [(7, UIKeyboardHIDUsage.keyboardDeleteOrBackspace, UIKeyModifierFlags(), "one tw"), (7, .keyboardDeleteOrBackspace, .alternate, "one "), (7, .keyboardDeleteOrBackspace, .command, ""), (0, .keyboardDeleteForward, [], "ne two"), (0, .keyboardDeleteForward, .alternate, " two")] {
            let v = words("one two")
            v.selectedRange = NSRange(location: at, length: 0)
            window.type(key, holding: held)
            XCTAssertEqual(v.text, left)
        }
    }

    /// The end of a line that the next one goes on from is at its right, not at the left of that.
    func testTheEndOfALineThatGoesOn() throws {
        let v = words(String(repeating: "word ", count: 30))
        v.layoutIfNeeded()
        v.selectedRange = NSRange(location: 2, length: 0)
        window.type(.keyboardRightArrow, holding: .command)
        let at = try XCTUnwrap(v.selectedTextRange).start
        XCTAssertGreaterThan(v.caretRect(for: at).minX, 150)
        XCTAssertLessThan(v.caretRect(for: at).minY, 20)
    }
}

/// Pages that go through somebody
@MainActor struct ThroughTests {
    /// Takes the line to another for itself, and has nothing to say on it.
    final class Between: @unchecked Sendable {
        let l: NWListener
        private(set) var asked: [String] = []
        init() throws { let p = NWParameters.tcp; p.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any); l = try NWListener(using: p) }
        func opens() async -> NWEndpoint.Port {
            l.newConnectionHandler = { [weak self] c in c.start(queue: .main); self?.hears(c) }
            return await withCheckedContinuation { done in
                var once = false
                l.stateUpdateHandler = { [l] s in if case .ready = s, !once { once = true; done.resume(returning: l.port!) } }
                l.start(queue: .main)
            }
        }
        private func hears(_ c: NWConnection) {
            c.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] d, _, _, _ in
                guard let self, let d else { return }
                asked.append(String(decoding: d, as: UTF8.self).split(separator: "\r\n").first.map(String.init) ?? "")
                c.send(content: Data("HTTP/1.1 502 No\r\n\r\n".utf8), completion: .contentProcessed { _ in c.cancel() })
            }
        }
    }
    @Test func aPageThroughAProxy() async throws {
        let between = try Between(), port = await between.opens(), c = WKWebViewConfiguration(), names = WebTests.Names()
        c.websiteDataStore = .nonPersistent()
        c.websiteDataStore.proxyConfigurations = [ProxyConfiguration(httpCONNECTProxy: .hostPort(host: "127.0.0.1", port: port))]
        let w = WKWebView(frame: CGRect(x: 0, y: 0, width: 300, height: 300), configuration: c)
        w.navigationDelegate = names
        w.load(URLRequest(url: URL(string: "https://somewhere.example/a")!))
        for _ in 0 ..< 400 where names.heard.isEmpty { try? await Task.sleep(for: .milliseconds(5)) }
        #expect(between.asked.first == "CONNECT somewhere.example:443 HTTP/1.1")
        #expect(names.heard.first?.hasPrefix("fails") == true)
    }
}
