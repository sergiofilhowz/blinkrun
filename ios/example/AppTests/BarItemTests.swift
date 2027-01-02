import CoreLocation
import SwiftUI
import Testing
import UIKit

/// Small things that apps say of their bars, and older names for what there is.
@MainActor struct BarItemTests {
    /// Measured: the hour over it stays black.
    @Test func aBarThatIsBlackLeavesTheHourAsItIs() {
        let n = UINavigationController(rootViewController: UIViewController())
        #expect(n.preferredStatusBarStyle == .default)
        n.navigationBar.barStyle = .black
        #expect(n.navigationBar.barStyle == .black)
        #expect(n.preferredStatusBarStyle == .default)
    }
    @Test func itemsHaveNamesForTests() {
        let b = UIBarButtonItem(title: "Save", style: .plain, target: nil, action: nil), t = UITabBarItem(title: "Home", image: nil, tag: 1)
        (b.accessibilityIdentifier, t.accessibilityIdentifier) = ("save", "home")
        (b.accessibilityLabel, t.accessibilityLabel) = ("Save it", "The first")
        #expect([b.accessibilityIdentifier, t.accessibilityIdentifier, b.accessibilityLabel, t.accessibilityLabel] == ["save", "home", "Save it", "The first"])
    }
    @Test func setsOfCharactersByTheirOlderName() {
        #expect("a b&c".addingPercentEncoding(withAllowedCharacters: NSCharacterSet.urlQueryAllowed) == "a%20b&c")
        #expect("a1".rangeOfCharacter(from: NSCharacterSet.decimalDigits) != nil)
    }
    @Test func beaconsByTheirOlderName() {
        let id = UUID(), r = CLBeaconRegion(proximityUUID: id, major: 3, minor: 4, identifier: "near")
        #expect(r.proximityUUID == id && r.uuid == id && r.major == 3 && r.minor == 4 && r.identifier == "near")
    }
    @Test func aShapeThatIsInsetAwayIsNothing() {
        let none = CGRect(x: 3, y: 4, width: 0, height: 0)
        #expect(Circle().inset(by: 1).path(in: none).isEmpty)
        #expect(RoundedRectangle(cornerRadius: 2).inset(by: 1).path(in: none).isEmpty)
        #expect(Circle().inset(by: 1).path(in: none).strokedPath(StrokeStyle(lineWidth: 2)).isEmpty)
        #expect(Circle().inset(by: 2).path(in: CGRect(x: 0, y: 0, width: 10, height: 20)).boundingRect == CGRect(x: 2, y: 7, width: 6, height: 6))
    }
}
