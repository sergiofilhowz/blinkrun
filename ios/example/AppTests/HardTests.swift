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
    /// A finger that lifts as its window goes is off the glass all the same: the next one is heard.
    func testAFingerLiftsFromAWindowThatIsHidden() async throws {
        var taps = 0
        for _ in 0..<2 {
            window.isHidden = true
            window = UIWindow(windowScene: UIApplication.shared.connectedScenes.first as! UIWindowScene)
            window.rootViewController = UIHostingController(rootView: Color.gray.contentShape(Rectangle()).onTapGesture { taps += 1 })
            window.makeKeyAndVisible()
            window.layoutIfNeeded()
            let p = CGPoint(x: 200, y: 400)
            try await tap(p, 20)
            try finger(p, true, 20)
            try await Task.sleep(for: .milliseconds(30))
            try finger(p, false, 20)
        }
        XCTAssertGreaterThanOrEqual(taps, 2)
    }

    /// One that lifts far from where it came down, and was heard of nowhere in between, lifts there: that is no tap.
    func testAFingerLiftsSomewhereElse() async throws {
        final class Hears: UIView {
            var ends: [CGPoint] = [], moves = 0, taps = 0
            override func touchesMoved(_ t: Set<UITouch>, with e: UIEvent?) { moves += 1 }
            override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) { ends.append(t.first!.location(in: self)) }
            @objc func tapped() { taps += 1 }
        }
        var presses = 0, taps = 0
        window.rootViewController = UIHostingController(rootView: VStack(spacing: 0) {
            Button { presses += 1 } label: { Color.red.frame(width: 100, height: 60) }
            Color.gray.frame(width: 100, height: 60).onTapGesture { taps += 1 }
        })
        let v = Hears(frame: CGRect(x: 40, y: 100, width: 100, height: 60))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        window.addSubview(v)
        let x = window.bounds.midX, y = (window.safeAreaInsets.top + window.bounds.height - window.safeAreaInsets.bottom) / 2
        for p in [CGPoint(x: 90, y: 130), CGPoint(x: x, y: y - 30), CGPoint(x: x, y: y + 30)] {
            try await tap(p, 20)
            try await Task.sleep(for: .milliseconds(400))
            try finger(p, true, 20)
            try finger(CGPoint(x: p.x < 100 ? p.x - 80 : p.x - 180, y: p.y), false, 20)
            try await Task.sleep(for: .milliseconds(400))
        }
        XCTAssertEqual(v.ends, [CGPoint(x: 50, y: 30), CGPoint(x: -30, y: 30)])
        XCTAssertEqual(v.moves, 0)
        XCTAssertEqual([presses, taps], [1, 1])
        let g = UITapGestureRecognizer(target: v, action: #selector(Hears.tapped))
        v.addGestureRecognizer(g)
        for by in [0.0, -80] {
            try finger(CGPoint(x: 90, y: 130), true, 20)
            try finger(CGPoint(x: 90 + by, y: 130), false, 20)
            try await Task.sleep(for: .milliseconds(400))
        }
        XCTAssertEqual(v.taps, 1)
    }

    /// Whoever puts a scroll view elsewhere under a finger has it go on from there, also as it hears that it scrolled.
    func testAFingerGoesOnFromWhereItWasPut() async throws {
        final class Hears: NSObject, UIScrollViewDelegate {
            var pins = false, once = false
            func scrollViewDidScroll(_ s: UIScrollView) {
                if pins, s.contentOffset.y != 1000 { s.contentOffset.y = 1000 }
                if once, s.contentOffset.y > 1040 { once = false; s.contentOffset.y += 600 }
            }
        }
        let s = UIScrollView(frame: window.bounds), hears = Hears()
        s.contentInsetAdjustmentBehavior = .never
        s.contentSize = CGSize(width: 300, height: 9000)
        s.contentOffset.y = 1000
        s.delegate = hears
        window.addSubview(s)
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        func go(_ y: CGFloat) async throws { Finger.move([(f, CGPoint(x: 200, y: y))]); try await Task.sleep(for: .milliseconds(20)) }
        let f = Finger(CGPoint(x: 200, y: 600), in: window)
        f.down()
        for y in [590.0, 570, 550] { try await go(y) }
        let began = s.contentOffset.y
        XCTAssertEqual(began, 1050, accuracy: 10)
        s.contentOffset.y += 600
        try await go(500)
        XCTAssertEqual(s.contentOffset.y, began + 650)
        s.contentOffset.y = 1000
        hears.pins = true
        for y in [450.0, 400] { try await go(y); XCTAssertEqual(s.contentOffset.y, 1000) }
        hears.pins = false
        try await go(370)
        XCTAssertEqual(s.contentOffset.y, 1030)
        hears.once = true
        try await go(350)
        XCTAssertEqual(s.contentOffset.y, 1650)
        try await go(340)
        XCTAssertEqual(s.contentOffset.y, 1660)
        f.up()
    }

    /// Between two lines that hear of a finger that stays there is a gap which the whole page hears taps in: the finger is as wide as it is.
    func testAFingerBetweenTwoLinesIsOnOneOfThem() async throws {
        var taps = 0, longs = 0
        window.rootViewController = UIHostingController(rootView: VStack(spacing: 12) {
            ForEach(0..<2, id: \.self) { _ in Color.gray.frame(width: 200, height: 60).contentShape(Rectangle()).onTapGesture {}.onLongPressGesture(minimumDuration: 0.3) { longs += 1 } }
        }.frame(width: 300, height: 400).contentShape(Rectangle()).onTapGesture { taps += 1 })
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        let p = CGPoint(x: window.bounds.midX, y: (window.safeAreaInsets.top + window.bounds.height - window.safeAreaInsets.bottom) / 2)
        try finger(p, true, 20)
        try await Task.sleep(for: .seconds(1))
        try finger(p, false, 20)
        try await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(longs, 1)
        XCTAssertEqual(taps, 0)
        try await tap(CGPoint(x: p.x, y: p.y + 160), 20)
        XCTAssertEqual(taps, 1)
    }

    /// So has a recognizer of UIKit's on a view that is lower than the finger is wide.
    func testAFingerBesideALowViewIsItsRecognizers() async throws {
        struct Taps: UIGestureRecognizerRepresentable {
            let told: () -> Void
            func makeUIGestureRecognizer(context: Context) -> UITapGestureRecognizer { UITapGestureRecognizer() }
            func handleUIGestureRecognizerAction(_ g: UITapGestureRecognizer, context: Context) { told() }
        }
        var told = 0
        window.rootViewController = UIHostingController(rootView: Color.gray.frame(width: 200, height: 20).contentShape(Rectangle()).gesture(Taps { told += 1 }))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        let p = CGPoint(x: window.bounds.midX, y: (window.safeAreaInsets.top + window.bounds.height - window.safeAreaInsets.bottom) / 2)
        try await tap(CGPoint(x: p.x, y: p.y + 14), 20)
        XCTAssertEqual(told, 1)
        try await tap(CGPoint(x: p.x, y: p.y + 60), 20)
        XCTAssertEqual(told, 1)
    }

    private var middle: CGPoint { CGPoint(x: window.bounds.midX, y: (window.safeAreaInsets.top + window.bounds.height - window.safeAreaInsets.bottom) / 2) }
    private func holds(_ p: CGPoint, _ seconds: Double, _ meanwhile: () -> Void = {}) async throws {
        try finger(p, true, 20)
        try await Task.sleep(for: .seconds(seconds))
        meanwhile()
        try finger(p, false, 20)
        try await Task.sleep(for: .milliseconds(50))
    }
    /// What is around a scroll view hears of a finger on that: a tap at once, and one that stays as soon as it has gone.
    func testWhatScrollsLeavesTapsToWhatIsAroundIt() async throws {
        for wide in [100.0, 900] {
            var told: [String] = []
            window.rootViewController = UIHostingController(rootView: VStack(spacing: 0) {
                ScrollView(.horizontal) { Color.gray.frame(width: wide, height: 60) }.frame(width: 300, height: 60).contentShape(Rectangle()).onTapGesture(coordinateSpace: .local) { told.append("tap \(Int($0.x))") }
                ScrollView(.horizontal) { Color.gray.frame(width: wide, height: 60) }.frame(width: 300, height: 60).contentShape(Rectangle()).onLongPressGesture { told.append("long") }
                ScrollView(.horizontal) { Button { told.append("button") } label: { Color.gray.frame(width: 300, height: 60) } }.frame(width: 300, height: 60).contentShape(Rectangle()).onTapGesture { told.append("around") }
            })
            window.makeKeyAndVisible()
            window.layoutIfNeeded()
            let p = middle
            try await tap(CGPoint(x: p.x + 40, y: p.y - 60), 20)
            XCTAssertEqual(told, ["tap 190"])
            try await holds(CGPoint(x: p.x, y: p.y - 60), 1)
            XCTAssertEqual(told, ["tap 190"])
            try await holds(p, 1) { XCTAssertEqual(told, ["tap 190"]) }
            XCTAssertEqual(told, ["tap 190", "long"])
            try await tap(CGPoint(x: p.x, y: p.y + 60), 20)
            XCTAssertEqual(told, ["tap 190", "long", "button"])
        }
    }
    /// The window's own recognizers hear of a finger that nobody in SwiftUI has; a button keeps it to itself.
    func testAButtonKeepsAFingerFromTheWindowsRecognizers() async throws {
        @MainActor final class Ears: NSObject {
            var told: [String] = []
            @objc func tap() { told.append("window tap") }
            @objc func long(_ g: UIGestureRecognizer) { if g.state == .began { told.append("window long") } }
        }
        let ears = Ears(), long = UILongPressGestureRecognizer(target: ears, action: #selector(Ears.long))
        long.minimumPressDuration = 0.45
        window.addGestureRecognizer(long)
        window.addGestureRecognizer(UITapGestureRecognizer(target: ears, action: #selector(Ears.tap)))
        window.rootViewController = UIHostingController(rootView: VStack(spacing: 0) {
            Color.gray.frame(width: 300, height: 60)
            Button { ears.told.append("button") } label: { Color.gray.frame(width: 300, height: 60) }
            Color.gray.frame(width: 300, height: 60).onTapGesture { ears.told.append("tap") }
        })
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        let p = middle
        func said(_ dy: Double, _ seconds: Double) async throws -> [String] {
            ears.told = []
            try await holds(CGPoint(x: p.x, y: p.y + dy), seconds)
            return ears.told
        }
        var got = [[String]]()
        for dy in [-60.0, 0, 60] { for s in [0.05, 1.5] { got.append(try await said(dy, s)) } }
        XCTAssertEqual(got, [["window tap"], ["window long"], ["button"], ["button"], ["tap"], ["window long"]])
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
