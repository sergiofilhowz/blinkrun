import SwiftUI
import UIKit
import XCTest

/// What a view hears of its size, of what scrolls and of what is in sight as its screen comes. All of it is as Apple's says it, in its order; there it was asked of a phone with 62 points to keep clear of above and 34 below.
@MainActor final class HeardTests: XCTestCase {
    private final class Heard { var all: [String] = []; func say(_ s: String) { all.append(s) } }
    private func n(_ v: CGFloat) -> String { String(format: "%g", Double((v * 100).rounded() / 100)) }
    private func s(_ v: CGSize) -> String { n(v.width) + "x" + n(v.height) }
    private func g(_ v: ScrollGeometry) -> String { "\(n(v.contentOffset.y)) in \(n(v.contentInsets.top)) \(n(v.contentInsets.bottom)) of \(s(v.contentSize)) room \(s(v.containerSize))" }
    private func heard(_ v: some View, _ h: Heard) -> [String] {
        let w = UIWindow(frame: UIScreen.main.bounds)
        w.rootViewController = UIHostingController(rootView: v)
        w.makeKeyAndVisible()
        RunLoop.main.run(until: Date() + 0.2)
        let all = h.all
        w.isHidden = true
        return all
    }
    private var edges: UIEdgeInsets { let w = UIWindow(frame: UIScreen.main.bounds); w.rootViewController = UIViewController(); w.isHidden = false; w.layoutIfNeeded(); defer { w.isHidden = true }; return w.rootViewController!.view.safeAreaInsets }
    private func stack(_ v: some View, _ how: NavigationBarItem.TitleDisplayMode) -> some View { NavigationStack { v.navigationTitle("T").navigationBarTitleDisplayMode(how) } }

    func testASizeInAStack() {
        let h = Heard(), e = edges, high = 874 - e.top - e.bottom
        XCTAssertEqual(heard(stack(Color.red.onGeometryChange(for: CGSize.self, of: { $0.size }) { h.say(self.s($0)) }.onAppear { h.say("came") }, .inline), h), ["0x0", "came", "402x\(n(high - 106))", "402x\(n(high - 54))"])
        let alone = Heard()
        XCTAssertEqual(heard(Color.red.onGeometryChange(for: CGSize.self, of: { $0.size }) { alone.say(self.s($0)) }.onAppear { alone.say("came") }, alone), ["402x\(n(high))", "came"])
    }
    /// Who is around hears of its size first, and of what stands beside each other the last.
    func testSizesAreToldFromOutsideToInside() {
        let h = Heard()
        func told(_ s: String) -> some View { Color.clear.onGeometryChange(for: CGSize.self, of: { $0.size }) { _ in h.say(s) } }
        XCTAssertEqual(heard(VStack { ForEach(0..<2) { i in Text("\(i)").background(told("\(i)")) }; Text("c").background(told("c")) }.background(told("all")), h), ["all", "c", "1", "0"])
    }
    func testWhatIsInSight() {
        func rows(_ h: Heard) -> some View { ScrollView { VStack(spacing: 0) { ForEach(0..<10) { i in Color.red.frame(height: 100).onScrollVisibilityChange { h.say("\(i)\($0 ? "+" : "-")") } } } }.onAppear { h.say("came") } }
        let h = Heard(), in_ = Heard()
        XCTAssertEqual(heard(rows(h), h), ["came", "9-", "8-", "7+", "6+", "5+", "4+", "3+", "2+", "1+", "0+"])
        XCTAssertEqual(heard(stack(rows(in_), .large), in_), ["came"] + (0..<10).reversed().map { "\($0)-" } + (0..<7).reversed().map { "\($0)+" })
    }
    func testAList() {
        let h = Heard(), e = edges, at = "\(n(-e.top - 106)) in \(n(e.top + 106)) \(n(e.bottom))"
        let list = List(0..<40, id: \.self) { Text("Row \($0)") }.onScrollGeometryChange(for: String.self, of: { self.g($0) }) { h.say($1) }.onAppear { h.say("came") }
        XCTAssertEqual(heard(stack(list, .large), h), ["0 in 0 0 of 0x0 room 0x0", "came", at + " of 0x0 room 402x874", at + " of 402x2100 room 402x874"])
    }
    func testWhatBeginsAtItsEnd() {
        let h = Heard(), e = edges, high = 874 - e.top - e.bottom
        let all = ScrollView { Color.red.frame(height: 2000) }.defaultScrollAnchor(.bottom).onScrollGeometryChange(for: String.self, of: { self.g($0) }) { h.say($1) }.onAppear { h.say("came") }
        XCTAssertEqual(heard(all, h), ["\(n(2000 - high)) in 0 0 of 402x2000 room 402x\(n(high))", "came", "\(n(1126 + e.bottom)) in \(n(e.top)) \(n(e.bottom)) of 402x2000 room 402x\(n(high))"])
    }
    func testWhatScrollsToTheSide() {
        let h = Heard()
        let all = ScrollView(.horizontal) { Color.red.frame(width: 2000, height: 100) }.onScrollGeometryChange(for: String.self, of: { self.g($0) }) { h.say($1) }.onAppear { h.say("came") }
        XCTAssertEqual(heard(stack(all, .inline), h), ["0 in 0 0 of 2000x100 room 0x100", "came", "0 in 0 0 of 2000x100 room 402x100"])
    }
}
