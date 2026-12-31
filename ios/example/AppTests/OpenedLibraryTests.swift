import UIKit
import XCTest

/// Tests of apps have a function of Apple's own turn on what a screen reader reads.
@MainActor final class OpenedLibraryTests: XCTestCase {
    func testWhatAScreenReaderReadsCanBeTurnedOn() throws {
        typealias Get = @convention(c) () -> Int32
        typealias Put = @convention(c) (Int32) -> Void
        let root = ProcessInfo.processInfo.environment["IPHONE_SIMULATOR_ROOT"] ?? ""
        let lib = try XCTUnwrap(dlopen(root + "/usr/lib/libAccessibility.dylib", RTLD_NOW))
        let get = try XCTUnwrap(dlsym(lib, "_AXSAutomationEnabled")), put = try XCTUnwrap(dlsym(lib, "_AXSSetAutomationEnabled"))
        unsafeBitCast(put, to: Put.self)(1)
        XCTAssertEqual(unsafeBitCast(get, to: Get.self)(), 1)
        XCTAssertNil(dlopen("/usr/lib/libOfNobody.dylib", RTLD_NOW))
        XCTAssertNotNil(dlopen(nil, RTLD_NOW))
    }
}
