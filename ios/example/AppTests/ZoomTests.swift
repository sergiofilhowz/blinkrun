import SwiftUI
import UIKit
import XCTest
@testable import App

/// A screen that grows out of what led to it.
@MainActor final class ZoomTests: XCTestCase {
    private var window: UIWindow!
    override func tearDown() { window?.isHidden = true; window = nil }
    private func wait(_ s: Double) { RunLoop.main.run(until: Date() + s) }
    private func colour(at p: CGPoint) -> [Int] {
        let f = UIGraphicsImageRendererFormat()
        f.scale = 1
        let i = UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1), format: f).image { _ in window.drawHierarchy(in: CGRect(x: -p.x, y: -p.y, width: window.bounds.width, height: window.bounds.height), afterScreenUpdates: false) }
        var b = [UInt8](repeating: 0, count: 4)
        CGContext(data: &b, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(i.cgImage!, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return b.map { Int($0) }
    }
    final class Model: ObservableObject { @Published var path: [Int] = []; @Published var isOn = false }
    private struct Pushed: View {
        @ObservedObject var model: Model
        @Namespace var space
        var body: some View {
            NavigationStack(path: $model.path) {
                VStack { Color.blue.frame(width: 100, height: 80).matchedTransitionSource(id: 1, in: space) { $0.clipShape(.rect(cornerRadius: 12)) }; Spacer() }
                    .navigationDestination(for: Int.self) { _ in Color.orange.ignoresSafeArea().navigationTransition(.zoom(sourceID: 1, in: space)) }
            }
        }
    }
    private struct Covered: View {
        @ObservedObject var model: Model
        let isSheet: Bool
        @Namespace var space
        var body: some View {
            VStack { Color.blue.frame(width: 100, height: 80).matchedTransitionSource(id: "a", in: space); Spacer() }
                .sheet(isPresented: isSheet ? $model.isOn : .constant(false)) { Color.orange.navigationTransition(.zoom(sourceID: "a", in: space)) }
                .fullScreenCover(isPresented: isSheet ? .constant(false) : $model.isOn) { Color.orange.ignoresSafeArea().navigationTransition(.zoom(sourceID: "a", in: space)) }
        }
    }
    private func show<V: View>(_ v: V) {
        window = UIWindow.ofThePhone(CGRect(x: 0, y: 0, width: 393, height: 852))
        window.rootViewController = UIHostingController(rootView: v)
        window.makeKeyAndVisible()
        wait(0.3)
    }
    private func isOrange(_ c: [Int]) -> Bool { c[0] > 200 && c[1] > 100 && c[1] < 190 && c[2] < 110 }

    func testAPushedScreenIsThereAndGoesBack() {
        let model = Model()
        show(Pushed(model: model))
        XCTAssertFalse(isOrange(colour(at: CGPoint(x: 196, y: 600))))
        model.path = [1]
        wait(1.5)
        XCTAssertTrue(isOrange(colour(at: CGPoint(x: 196, y: 600))))
        XCTAssertTrue(isOrange(colour(at: CGPoint(x: 20, y: 820))))
        model.path = []
        wait(1.5)
        XCTAssertFalse(isOrange(colour(at: CGPoint(x: 196, y: 600))))
    }
    func testACoverAndASheetAreThereAndGoBack() {
        for sheet in [false, true] {
            let model = Model()
            show(Covered(model: model, isSheet: sheet))
            model.isOn = true
            wait(1.5)
            XCTAssertTrue(isOrange(colour(at: CGPoint(x: 196, y: 600))), "sheet \(sheet)")
            model.isOn = false
            wait(1.5)
            XCTAssertFalse(isOrange(colour(at: CGPoint(x: 196, y: 600))), "sheet \(sheet)")
            XCTAssertNil(window.rootViewController?.presentedViewController)
            window.isHidden = true
        }
    }
    private struct Heard: View {
        @ObservedObject var model: Model
        let say: (String) -> Void
        var body: some View {
            Color.clear.sheet(isPresented: $model.isOn) {
                Text("in it").onAppear { say("appears") }.task { say("task") }.onChange(of: 0, initial: true) { say("first value") }
            }
        }
    }
    /// Who asks a sheet whether it grows out of something doesn't have it begin before it is there. Measured.
    func testWhatASheetHearsFirst() {
        let model = Model()
        var heard: [String] = []
        show(Heard(model: model) { heard.append($0) })
        model.isOn = true
        wait(1)
        XCTAssertEqual(heard, ["appears", "task", "first value"])
    }
    func testAMaskMovesWithItsView() {
        window = UIWindow.ofThePhone(CGRect(x: 0, y: 0, width: 100, height: 100))
        window.rootViewController = UIViewController()
        window.makeKeyAndVisible()
        let v = UIView(frame: window.bounds), m = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 10))
        (v.backgroundColor, m.backgroundColor) = (.red, .black)
        window.addSubview(v)
        v.mask = m
        wait(0.1)
        UIView.animate(withDuration: 5, delay: 0, options: .curveLinear) { m.frame.size.height = 100 }
        XCTAssertNotNil(m.layer.animationKeys())
        wait(0.3)
        XCTAssertLessThan(m.layer.presentation()?.bounds.height ?? 100, 60)
    }
    func testWhatASourceSaysOfItselfChangesNothingAtRest() {
        struct Two: View { @Namespace var space; var body: some View { HStack(spacing: 0) { Color.red.frame(width: 30, height: 30).matchedTransitionSource(id: 1, in: space) { $0.background(.green).shadow(radius: 4) }; Color.red.frame(width: 30, height: 30) } } }
        XCTAssertEqual(UIHostingController(rootView: Two()).sizeThatFits(in: CGSize(width: 300, height: 300)), CGSize(width: 60, height: 30))
    }
}
