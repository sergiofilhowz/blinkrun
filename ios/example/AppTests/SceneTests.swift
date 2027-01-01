import UIKit
import XCTest

final class DelegateWithAWindow: UIResponder, UIApplicationDelegate { var window: UIWindow? }
final class DelegateWithout: UIResponder, UIApplicationDelegate {}
final class SceneDelegateWithAWindow: UIResponder, UIWindowSceneDelegate { var window: UIWindow? }
final class SceneDelegateWithout: UIResponder, UIWindowSceneDelegate {}

/// The window of a delegate, which may have none.
final class SceneTests: XCTestCase {
    func testTheWindowOfAnAppsDelegate() {
        let own = DelegateWithAWindow(), w = UIWindow()
        let d: (any UIApplicationDelegate)? = own
        XCTAssertNil(d?.window ?? nil)
        own.window = w
        XCTAssertTrue((d?.window ?? nil) === w)
        w.rootViewController = UIViewController()
        XCTAssertNotNil(d?.window??.rootViewController)
        let none: any UIApplicationDelegate = DelegateWithout()
        if case .some = none.window { XCTFail("it has none") }
        XCTAssertNil(UIApplication.shared.delegate?.window ?? nil)
    }
    func testTheWindowOfAScenesDelegate() {
        let own = SceneDelegateWithAWindow(), w = UIWindow()
        own.window = w
        let d: any UIWindowSceneDelegate = own, none: any UIWindowSceneDelegate = SceneDelegateWithout()
        XCTAssertTrue((d.window ?? nil) === w)
        XCTAssertNil(none.window ?? nil)
        let all = UIApplication.shared.connectedScenes.compactMap { ($0.delegate as? any UIWindowSceneDelegate)?.window ?? nil }
        XCTAssertTrue(all.allSatisfy { $0.windowScene != nil })
    }
}
