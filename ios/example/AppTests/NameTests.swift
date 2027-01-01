import AVFoundation
import UIKit
import XCTest

/// What the types of the system say of themselves, as Apple's simulator prints them.
@MainActor final class NameTests: XCTestCase {
    func testTypesOfCGoByTheirNamesThere() {
        XCTAssertEqual("\(UIControl.State([.selected, .disabled]))", "UIControlState(rawValue: 6)")
        XCTAssertEqual("\(UIFont.Weight.bold)", "UIFontWeight(rawValue: 0.4000000059604645)")
        XCTAssertEqual("\(UIFont.TextStyle.body)", "UIFontTextStyle(_rawValue: UICTFontTextStyleBody)")
        XCTAssertEqual("\(UIView.ContentMode.scaleAspectFit)", "UIViewContentMode(rawValue: 1)")
        XCTAssertEqual("\(NSLayoutConstraint.Axis.vertical) \(NSLayoutConstraint.Attribute.top)", "UILayoutConstraintAxis(rawValue: 1) NSLayoutAttribute(rawValue: 3)")
        XCTAssertEqual("\(UIEdgeInsets(top: 1, left: 2, bottom: 3, right: 4.5))", "UIEdgeInsets(top: 1.0, left: 2.0, bottom: 3.0, right: 4.5)")
        XCTAssertEqual("\(AVMediaType.video) \(AVPlayer.Status.unknown)", "AVMediaType(_rawValue: vide) AVPlayerStatus(rawValue: 0)")
        // Where only `Any` is known of an enum it says its type alone.
        XCTAssertEqual("\(NSTextAlignment.center as Any) \([NSTextAlignment.center]) \(Optional(NSTextAlignment.center) as Any)", "NSTextAlignment [__C.NSTextAlignment] Optional(__C.NSTextAlignment)")
        XCTAssertEqual(String(reflecting: NSTextAlignment.center), "__C.NSTextAlignment(rawValue: 1)")
        XCTAssertEqual("\([UIControl.State.normal])", "[__C.UIControlState(rawValue: 0)]")
        XCTAssertEqual("\(CAFrameRateRange(minimum: 1, maximum: 2))", "CAFrameRateRange(minimum: 1.0, maximum: 2.0, __preferred: 0.0)")
    }

    func testAPicturesLayoutSaysItsParts() {
        XCTAssertEqual("\(CGImageAlphaInfo.premultipliedFirst)", "premultipliedFirst")
        XCTAssertEqual("\(CGBitmapInfo(rawValue: 0x2002))", "CGBitmapInfo(alpha: .premultipliedFirst, component: .integer, byteOrder: .order32Little, pixelFormat: .packed)")
        XCTAssertEqual("\(CGBitmapInfo(rawValue: 0x208))", "CGBitmapInfo(alpha: .init(rawValue: 8), component: .init(rawValue: 512), byteOrder: .orderDefault, pixelFormat: .packed)")
    }

    func testAColourSaysWhatItWasMadeOf() {
        XCTAssertEqual(UIColor(red: 1 / 3, green: 0.1, blue: 2, alpha: 1).description, "UIExtendedSRGBColorSpace 0.333333 0.1 2 1")
        XCTAssertEqual(UIColor.darkGray.description, "UIExtendedGrayColorSpace 0.333333 1")
        XCTAssertEqual(UIColor.red.withAlphaComponent(0.25).description, "UIExtendedSRGBColorSpace 1 0 0 0.25")
        XCTAssertEqual(UIColor.systemBlue.resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark)).description, "kCGColorSpaceModelRGB 0 0.568627 1 1")
        XCTAssertTrue(UIColor.systemBlue.description.hasPrefix("<UIDynamicCatalogSystemColor: 0x") && UIColor.systemBlue.description.hasSuffix("; name = systemBlueColor>"))
        XCTAssertTrue(UIColor.separator.description.hasSuffix("; name = separatorColor>") && UIColor.separator.description.hasPrefix("<UIDynamicSystemColor: 0x"))
    }
}
