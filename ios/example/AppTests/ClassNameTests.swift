import UIKit
import XCTest

final class NamedByModule: NSObject {}
@objc(ShortName) final class NamedByHand: NSObject {}

/// Classes by the names that Objective-C has for them.
final class ClassNameTests: XCTestCase {
    func testAClassOfTheTests() {
        XCTAssertTrue(NSClassFromString("AppTests.NamedByModule") === NamedByModule.self)
        XCTAssertNil(NSClassFromString("NamedByModule"))
        XCTAssertNil(NSClassFromString("AppTests.NoSuchClass"))
    }
    func testOneWithANameOfItsOwn() {
        XCTAssertTrue(NSClassFromString("ShortName") === NamedByHand.self)
        XCTAssertNil(NSClassFromString("NamedByHand"))
    }
    func testThoseOfUIKitGoByTheirOwnName() {
        XCTAssertTrue(NSClassFromString("UIView") === UIView.self)
        XCTAssertTrue(NSClassFromString("NSObject") === NSObject.self)
    }
    func testABundleFindsThemToo() { XCTAssertTrue(Bundle(for: Self.self).classNamed("AppTests.NamedByModule") === NamedByModule.self) }
    func testWhatIsFoundCanBeMade() throws {
        let kind = try XCTUnwrap(NSClassFromString("ShortName") as? NSObject.Type)
        XCTAssertTrue(kind.init() is NamedByHand)
    }
}
