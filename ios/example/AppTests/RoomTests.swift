@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
import SwiftUI
import XCTest
@testable import App

/// Who has a finger, and until when.
@MainActor final class RoomTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = UIWindow(frame: UIScreen.main.bounds) }
    override func tearDown() async throws { window.isHidden = true }
    private func show(_ v: some View) { window.rootViewController = UIHostingController(rootView: v); window.makeKeyAndVisible(); window.layoutIfNeeded() }
    private func wait(_ s: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: s)) }

    private func picture() -> Data { UIGraphicsImageRenderer(bounds: window.bounds).pngData { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) } }

    private final class Seen { var pressed: [Bool] = [], fired = 0 }
    private struct Dims: ButtonStyle {
        let seen: Seen
        func makeBody(configuration c: Configuration) -> some View { Dimmed(c: c, seen: seen) }
        struct Dimmed: View {
            let c: ButtonStyleConfiguration, seen: Seen
            var body: some View {
                c.label.overlay(Color.black.opacity(c.isPressed ? 0.5 : 0).allowsHitTesting(false)).animation(.easeOut(duration: 0.1), value: c.isPressed)
                    .onChange(of: c.isPressed) { _, now in seen.pressed.append(now) }
            }
        }
    }
    func testARowLetsGoOnceTheListMoves() {
        let seen = Seen()
        show(ScrollView { VStack(spacing: 0) { ForEach(0..<40) { n in Button { seen.fired += 1 } label: { Text("Row \(n)").frame(maxWidth: .infinity, minHeight: 50).contentShape(.rect) }.buttonStyle(Dims(seen: seen)) } } }.scrollIndicators(.hidden))
        wait(0.1)
        let before = picture()
        let f = Finger(CGPoint(x: 200, y: 500), in: window)
        f.down(); wait(0.05)
        for y in stride(from: 490, through: 300, by: -10) { f.move(to: CGPoint(x: 200, y: y)); wait(0.01) }
        for y in stride(from: 310, through: 510, by: 10) { f.move(to: CGPoint(x: 200, y: y)); wait(0.01) }
        f.up(); wait(1.2)
        XCTAssertEqual(seen.pressed, [true, false])
        XCTAssertEqual(seen.fired, 0)
        XCTAssertEqual(picture(), before, "nothing is left of it")
    }
    func testAMaskTakesNoFinger() {
        let seen = Seen()
        show(VStack(spacing: 0) {
            Button { seen.fired += 1 } label: { Color.yellow.frame(height: 100) }
            Text("Seen through something large").frame(height: 40).mask { Rectangle().frame(width: 1000, height: 1000) }
        })
        let f = Finger(CGPoint(x: 200, y: 420), in: window)
        f.down(); f.up()
        XCTAssertEqual(seen.fired, 1)
    }
    func testThePhoneTurnsDarkUnderAnOpenApp() {
        defer { UIScreen.main.style = .light }
        let own = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        own.backgroundColor = .systemBackground
        show(Color.clear)
        window.addSubview(own)
        XCTAssertEqual(own.layer.backgroundColor?.components?.first, 1)
        UIScreen.main.style = .dark
        XCTAssertEqual(own.layer.backgroundColor?.components?.first, 0)
        XCTAssertEqual(window.rootViewController?.traitCollection.userInterfaceStyle, .dark)
    }
}
