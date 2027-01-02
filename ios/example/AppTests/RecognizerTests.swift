@_spi(Fingers) @_spi(Modules) import UIKit
import SwiftUI
import XCTest
@testable import App

/// Recognizers of UIKit's on views of SwiftUI's.
@MainActor final class RecognizerTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone(); window.makeKeyAndVisible() }
    override func tearDown() async throws { window.isHidden = true }
    private func shows(_ v: some View) { window.rootViewController = UIHostingController(rootView: v); window.layoutIfNeeded() }
    private func tap(_ x: CGFloat, _ y: CGFloat) { let f = Finger(CGPoint(x: x, y: y), in: window); f.down(); f.up() }
    private func drag(_ x: CGFloat, _ y: CGFloat, by w: CGFloat, _ h: CGFloat) {
        let f = Finger(CGPoint(x: x, y: y), in: window)
        f.down()
        for k in 1...4 { f.move(to: CGPoint(x: x + w * CGFloat(k) / 4, y: y + h * CGFloat(k) / 4)) }
        f.up()
    }
    final class Log { var all: [String] = [] }

    private struct Tap: UIGestureRecognizerRepresentable {
        let log: Log
        var tag = "tap"
        func makeUIGestureRecognizer(context: Context) -> UITapGestureRecognizer { UITapGestureRecognizer() }
        func handleUIGestureRecognizerAction(_ g: UITapGestureRecognizer, context: Context) { let p = context.converter.localLocation; log.all.append("\(tag) \(Int(p.x)) \(Int(p.y)) \(context.converter.localTranslation == nil)") }
    }
    private struct Pan: UIGestureRecognizerRepresentable {
        let log: Log
        let tag: String
        @Environment(\.isEnabled) private var isOn
        func makeCoordinator(converter: CoordinateSpaceConverter) -> Log { log.all.append("coordinator"); return log }
        func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer { log.all.append("makes"); return UIPanGestureRecognizer() }
        func updateUIGestureRecognizer(_ g: UIPanGestureRecognizer, context: Context) { context.coordinator.all.append("\(tag) \(isOn)") }
        func handleUIGestureRecognizerAction(_ g: UIPanGestureRecognizer, context: Context) {
            guard g.state == .ended, let t = context.converter.localTranslation, let u = context.converter.translation(in: .global) else { return }
            let p = context.converter.localLocation, q = context.converter.location(in: .global)
            log.all.append("ended \(Int(p.x)) \(Int(p.y)), \(Int(q.x)) \(Int(q.y)), \((t.x / u.x).rounded())")
        }
    }
    private struct Tags: View {
        let log: Log
        @State var tag = "one"
        @State var there = true
        var body: some View {
            VStack(spacing: 0) {
                if there { Color.red.frame(width: 200, height: 200).gesture(Pan(log: log, tag: tag)) }
                Button("Two") { tag = "two" }.frame(height: 50)
                Button("Away") { there = false }.frame(height: 50)
            }
            .frame(width: 402, height: 300).ignoresSafeArea().position(x: 201, y: 150)
        }
    }

    /// It hears of the fingers on its view, and not of those beside it or on what is off.
    func testWhichFingersItHearsOf() {
        let log = Log()
        shows(ZStack {
            Color.red.frame(width: 100, height: 100).gesture(Tap(log: log)).position(x: 100, y: 100)
            Color.blue.frame(width: 100, height: 100).gesture(Tap(log: log, tag: "off")).disabled(true).position(x: 300, y: 100)
        }.ignoresSafeArea())
        tap(100, 100); tap(60, 130); tap(200, 100); tap(300, 100)
        XCTAssertEqual(log.all, ["tap 50 50 true", "tap 10 80 true"])
    }
    private struct Places: UIGestureRecognizerRepresentable {
        let log: Log
        func makeUIGestureRecognizer(context: Context) -> UITapGestureRecognizer { UITapGestureRecognizer() }
        func handleUIGestureRecognizerAction(_ g: UITapGestureRecognizer, context: Context) { for p in [context.converter.convert(globalPoint: CGPoint(x: 70, y: 80)), context.converter.convert(globalPoint: CGPoint(x: 70, y: 80), to: .named("all"))] { log.all.append("\(Int(p.x)) \(Int(p.y))") } }
    }
    func testAPlaceOfTheWindowInItsView() {
        let log = Log()
        shows(ZStack { Color.red.frame(width: 100, height: 100).gesture(Places(log: log)).position(x: 100, y: 100) }.coordinateSpace(.named("all")).padding(.leading, 10).ignoresSafeArea())
        tap(100, 100)
        XCTAssertEqual(log.all, ["10 30", "60 80"])
    }
    final class Ear: NSObject { var taps = 0; @objc func hears() { taps += 1 } }
    /// One that waits for a pencil doesn't hear a finger.
    func testKindsOfTouch() {
        let c = UIViewController(), ears = (0..<4).map { _ in Ear() }
        for (i, kinds) in ([[0], [2], [0, 1, 2, 3], []] as [[NSNumber]]).enumerated() {
            let v = UIView(frame: CGRect(x: 0, y: 100 * i + 100, width: 200, height: 100)), g = UITapGestureRecognizer(target: ears[i], action: #selector(Ear.hears))
            g.allowedTouchTypes = kinds
            v.addGestureRecognizer(g)
            c.view.addSubview(v)
        }
        window.rootViewController = c
        window.layoutIfNeeded()
        for i in 0..<4 { tap(100, CGFloat(100 * i + 150)) }
        XCTAssertEqual(ears.map(\.taps), [1, 0, 1, 0])
    }
    /// It is made once, told when its view is another, and gone with it.
    func testItsLife() {
        let log = Log()
        shows(Tags(log: log))
        XCTAssertEqual(log.all, ["coordinator", "makes", "one true"])
        tap(201, 225)
        window.layoutIfNeeded()
        XCTAssertEqual(log.all.dropFirst(3), ["two true"])
        drag(201, 100, by: 40, 0)
        XCTAssertEqual(log.all.last, "ended 140 100, 241 100, 1.0")
        tap(201, 275)
        window.layoutIfNeeded()
        let n = log.all.count
        drag(201, 150, by: 40, 0)
        XCTAssertEqual(log.all.count, n)
    }
    /// In a view that is drawn at half its size a way is twice as long.
    func testWaysInAViewThatIsSmaller() {
        let log = Log()
        shows(Color.red.frame(width: 200, height: 200).gesture(Pan(log: log, tag: "")).scaleEffect(0.5).position(x: 201, y: 300).ignoresSafeArea())
        drag(201, 300, by: 40, 0)
        XCTAssertEqual(log.all.last, "ended 180 100, 241 300, 2.0")
        let n = log.all.count
        drag(120, 300, by: 40, 0)
        XCTAssertEqual(log.all.count, n, "beside it")
    }
}
