import SwiftUI
import XCTest

/// The pictures and colours of an asset catalogue, here one of the tests' own.
final class AssetTests: XCTestCase {
    private var own: Bundle { Bundle(for: Self.self) }
    private func picture(_ n: String) throws -> UIImage { try XCTUnwrap(UIImage(named: n, in: own, compatibleWith: nil), n) }
    private func sizes(_ i: Image, _ all: [ProposedViewSize]) -> [CGSize] {
        final class Kept { var sizes: [CGSize] = [] }
        struct Probe: Layout {
            let all: [ProposedViewSize], kept: Kept
            func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { kept.sizes = all.map { subviews[0].sizeThatFits($0) }; return .zero }
            func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {}
        }
        let kept = Kept()
        _ = UIHostingController(rootView: Probe(all: all, kept: kept) { i }).sizeThatFits(in: CGSize(width: 100, height: 100))
        return kept.sizes
    }

    /// Of the middle that stretches a catalogue keeps as much as it was told to, and the picture is smaller by the rest.
    func testASlicedPictureIsCut() throws {
        let i = try picture("sliced"), a = try picture("across")
        XCTAssertEqual(i.size, CGSize(width: 21, height: 21)); XCTAssertEqual(i.cgImage?.width, 63)
        XCTAssertEqual(i.capInsets, UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)); XCTAssertEqual(i.resizingMode, .stretch)
        XCTAssertEqual(a.size, CGSize(width: 21, height: 24)); XCTAssertEqual(a.capInsets, UIEdgeInsets(top: 0, left: 10, bottom: 0, right: 10))
    }
    /// It takes the room that it is given, though no less than its edges need.
    func testASlicedPictureStretches() {
        XCTAssertEqual(sizes(Image("sliced", bundle: own), [.unspecified, .init(width: 80, height: 50), .init(width: 10, height: 10)]), [CGSize(width: 21, height: 21), CGSize(width: 80, height: 50), CGSize(width: 20, height: 20)])
        XCTAssertEqual(sizes(Image("ring", bundle: own), [.unspecified, .init(width: 80, height: 50)]), [CGSize(width: 24, height: 24), CGSize(width: 24, height: 24)])
    }
    func testWhoAsksForANameGetsTheSamePicture() throws {
        XCTAssertTrue(try picture("ring") === picture("ring")); XCTAssertNil(UIImage(named: "none", in: own, compatibleWith: nil))
        XCTAssertEqual(UIColor(named: "Brick", in: own, compatibleWith: nil), UIColor(resource: ColorResource(name: "Brick", bundle: own)))
        XCTAssertNotEqual(UIColor(named: "Brick", in: own, compatibleWith: nil), UIColor(red: 192 / 255, green: 64 / 255, blue: 32 / 255, alpha: 1))
    }
    /// A file that lies in the bundle is one of UIKit's pictures and none of SwiftUI's.
    func testAPictureBesideTheCatalogue() throws {
        XCTAssertEqual(try picture("loose").size, CGSize(width: 20, height: 20)); XCTAssertEqual(try picture("loose.png").size, CGSize(width: 20, height: 20))
        XCTAssertEqual(sizes(Image("loose", bundle: own), [.unspecified]), [.zero])
    }
    func testWhatTheyAreWrittenAs() throws {
        XCTAssertEqual("\(Color("Brick"))", #"NamedColor(name: "Brick", bundle: nil)"#)
        let t = "\(try picture("ring"))"
        XCTAssertTrue(t.hasPrefix("<UIImage:0x") && t.hasSuffix(": ring) {24, 24} renderingMode=automatic(original)>"), t)
        XCTAssertTrue("\(ImageResource(name: "ring", bundle: own))".hasPrefix(#"ImageResource(reference: DeveloperToolsSupport.ResourceReference.named(DeveloperToolsSupport.NamedResource(name: "ring", bundle: NSBundle <"#))
    }
    func testAColourForEachLook() throws {
        let c = try XCTUnwrap(UIColor(named: "Brick", in: own, compatibleWith: nil))
        func parts(_ s: UIUserInterfaceStyle) -> [Int] { (c.resolvedColor(with: UITraitCollection(userInterfaceStyle: s)).cgColor.components ?? []).map { Int(($0 * 255).rounded()) } }
        XCTAssertEqual(parts(.light), [192, 64, 32, 255]); XCTAssertEqual(parts(.dark), [255, 128, 64, 255])
    }
    /// A drawing that isn't kept as one is made of pixels when the app is built: larger, its edges are soft.
    func testADrawingIsSoftWhenItIsLarger() throws {
        let f = UIGraphicsImageRendererFormat(); f.scale = 1
        func edge(_ n: String) throws -> Int {
            let p = try picture(n), i = UIGraphicsImageRenderer(size: CGSize(width: 240, height: 24), format: f).image { _ in p.draw(in: CGRect(x: 0, y: 0, width: 240, height: 24)) }
            let c = try XCTUnwrap(i.cgImage), ctx = try XCTUnwrap(CGContext(data: nil, width: 240, height: 24, bitsPerComponent: 8, bytesPerRow: 960, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            ctx.draw(c, in: CGRect(x: 0, y: 0, width: 240, height: 24))
            let bytes = try XCTUnwrap(ctx.data).assumingMemoryBound(to: UInt8.self)
            return (0..<240).filter { (20..<236).contains(Int(bytes[12 * 960 + $0 * 4 + 3])) }.count
        }
        XCTAssertEqual(try edge("sharp"), 0); XCTAssertGreaterThan(try edge("half"), 1)
    }
}
