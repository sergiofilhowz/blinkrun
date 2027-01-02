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
    /// A picture is the one of the look that it was asked for; a view takes the one of its own look, unless somebody changed it.
    @MainActor func testAViewShowsThePictureOfItsOwnLook() {
        let light = UITraitCollection(userInterfaceStyle: .light), dark = UITraitCollection(userInterfaceStyle: .dark), all = UIImageAsset(), box = CGRect(x: 0, y: 0, width: 4, height: 4)
        func plain(_ c: UIColor) -> UIImage { UIGraphicsImageRenderer(size: box.size).image { c.setFill(); $0.fill(box) } }
        func looks(_ i: UIImage) -> [Bool] {
            [light, dark].map { t in
                let v = UIImageView(image: i); v.frame = box; v.overrideUserInterfaceStyle = t.userInterfaceStyle; v.updateTraitsIfNeeded()
                let c = Pixels(UIGraphicsImageRenderer(size: box.size).image { v.layer.render(in: $0.cgContext) }).at(2, 2)
                return c[2] > c[0]
            }
        }
        all.register(plain(.red), with: light); all.register(plain(.blue), with: dark)
        let blue = all.image(with: dark)
        XCTAssertEqual(looks(blue), [false, true]); XCTAssertEqual(blue.traitCollection.userInterfaceStyle, .dark); XCTAssertTrue(blue.imageAsset === all)
        XCTAssertEqual(looks(blue.withRenderingMode(.alwaysOriginal)), [true, true])
        light.performAsCurrent { let c = Pixels(UIGraphicsImageRenderer(size: box.size).image { _ in blue.draw(in: box) }).at(2, 2); XCTAssertTrue(c[2] > c[0]) }
    }
    /// The words of a button are there as soon as they are said, wherever the button is.
    @MainActor func testTheWordsOfAButtonBeforeItIsLaidOut() {
        let old = UIButton(type: .system), new = UIButton(configuration: .filled())
        old.setTitle("Go", for: .normal); XCTAssertEqual(old.titleLabel?.text, "Go"); XCTAssertEqual(old.titleLabel?.frame, CGRect(x: 0, y: -9, width: 0, height: 18))
        new.configuration?.title = "Go"; XCTAssertEqual(new.titleLabel?.text, "Go"); XCTAssertEqual(new.titleLabel?.frame, .zero)
        new.configuration?.title = "Stay"; XCTAssertEqual(new.titleLabel?.text, "Stay")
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
    /// Who changes a picture has one without its name, and one that stretches or moves is of another kind.
    func testWhatAChangedPictureIsWrittenAs() throws {
        let i = try picture("ring"), stretched = "\(i.resizableImage(withCapInsets: UIEdgeInsets(top: 1, left: 1, bottom: 1, right: 1)))"
        XCTAssertTrue(i.withRenderingMode(.automatic) === i)
        XCTAssertTrue("\(i.withRenderingMode(.alwaysTemplate))".hasSuffix(" anonymous {24, 24} renderingMode=alwaysTemplate>"))
        XCTAssertTrue(stretched.hasPrefix("<_UIResizableImage:0x") && stretched.hasSuffix(" anonymous {24, 24} renderingMode=automatic(original)>"), stretched)
        XCTAssertTrue("\(UIImage.animatedImage(with: [i, i], duration: 1)!)".hasPrefix("<_UIAnimatedImage:0x"))
        XCTAssertTrue("\(i.withAlignmentRectInsets(UIEdgeInsets(top: 1, left: 1, bottom: 1, right: 1)))".contains(" {24, 24} alignmentRectInsets={1, 1, 1, 1} "))
        XCTAssertTrue("\(try picture("loose"))".contains(" named(loose) "))
    }
    /// The pixels of a symbol are those of its lines, without what is free around them, and so is the size of one that stretches.
    func testTheLinesOfASymbol() throws {
        let i = try XCTUnwrap(UIImage(systemName: "star")), c = try XCTUnwrap(i.cgImage)
        XCTAssertEqual(i.size.width, 22, accuracy: 0.01); XCTAssertEqual(c.width, 56); XCTAssertEqual(c.height, 54)
        let s = sizes(Image(systemName: "star").resizable(), [.unspecified])[0]
        XCTAssertEqual(s.width, 18.667, accuracy: 0.01); XCTAssertEqual(s.height, 18, accuracy: 0.01)
    }
    /// The first line has the middle of its capital letters where that of the picture is; a symbol stands on the line that the words stand on.
    @MainActor func testWhereTheWordsOfALabelAre() {
        final class Kept { var title = CGRect.zero, icon = CGRect.zero }
        func place<V: View>(_ icon: V) -> Kept {
            let kept = Kept()
            func told<C: View>(_ v: C, _ f: @escaping (CGRect) -> Void) -> some View { v.background(GeometryReader { g in Color.clear.onAppear { f(g.frame(in: .named("label"))) } }) }
            let host = UIHostingController(rootView: Label { told(Text("One\nTwo")) { kept.title = $0 } } icon: { told(icon) { kept.icon = $0 } }.fixedSize().coordinateSpace(.named("label")))
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 300))
            window.rootViewController = host; window.isHidden = false; window.layoutIfNeeded()
            for _ in 0..<20 where kept.title == .zero || kept.icon == .zero { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02)) }
            window.isHidden = true
            return kept
        }
        let small = place(Color.red.frame(width: 10, height: 10)), large = place(Color.red.frame(width: 60, height: 60)), star = place(Image(systemName: "star"))
        XCTAssertEqual(small.icon.minY - small.title.minY, 5.344, accuracy: 0.02); XCTAssertEqual(large.title.minY - large.icon.minY, 19.656, accuracy: 0.02); XCTAssertEqual(star.title.minY - star.icon.minY, 0.989, accuracy: 0.02)
    }
    /// A button with words alone has some room around them, but none when it has a ground.
    @MainActor func testAButtonOverAPicture() throws {
        let b = UIButton(type: .custom)
        b.setTitle("Go", for: .normal)
        XCTAssertEqual(b.intrinsicContentSize, CGSize(width: 30, height: 34))
        b.setBackgroundImage(try picture("ring"), for: .normal)
        XCTAssertEqual(b.intrinsicContentSize, CGSize(width: 24, height: 24))
    }
    func testAColourForEachLook() throws {
        let c = try XCTUnwrap(UIColor(named: "Brick", in: own, compatibleWith: nil))
        func parts(_ s: UIUserInterfaceStyle) -> [Int] { (c.resolvedColor(with: UITraitCollection(userInterfaceStyle: s)).cgColor.components ?? []).map { Int(($0 * 255).rounded()) } }
        XCTAssertEqual(parts(.light), [192, 64, 32, 255]); XCTAssertEqual(parts(.dark), [255, 128, 64, 255])
    }
    /// The colours of a drawing of 60 points at places in it
    private func inks(_ n: String) throws -> (Int, Int) -> [Int] {
        let c = try XCTUnwrap(picture(n).cgImage), w = c.width, k = w / 60
        let ctx = try XCTUnwrap(CGContext(data: nil, width: w, height: w, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        ctx.draw(c, in: CGRect(x: 0, y: 0, width: w, height: w))
        let bytes = Array(UnsafeBufferPointer(start: try XCTUnwrap(ctx.data).assumingMemoryBound(to: UInt8.self), count: w * w * 4))
        return { x, y in (0..<4).map { Int(bytes[(y * k * w + x * k) * 4 + $0]) } }
    }
    private func same(_ is_: [Int], _ want: [Int], _ by: Int = 3, line: UInt = #line) { XCTAssertTrue(zip(is_, want).allSatisfy { abs($0 - $1) <= by }, "\(is_) is not \(want)", line: line) }
    /// What Xcode makes of a drawing isn't all that a browser would: names of tags win over classes and what a tag says itself over both, filters don't count, a mask in red is half a mask, and one in black none.
    func testWhatADrawingMaySay() throws {
        let px = try inks("rules")
        same(px(5, 5), [255, 0, 0, 255]); same(px(17, 5), [0, 255, 0, 255]); same(px(25, 1), [255, 0, 0, 255]); same(px(23, 5), [0, 0, 0, 0])
        same(px(41, 5), [0, 0, 0, 130]); same(px(53, 5), [0, 0, 0, 0])
        same(px(1, 16), [0, 128, 0, 255]); same(px(3, 16), [0, 0, 0, 0]); same(px(9, 16), [0, 128, 0, 255])
        same(px(14, 16), [250, 37, 7, 255], 5); same(px(24, 16), [145, 33, 150, 255], 4)
        same(px(41, 17), [0, 0, 0, 0]); same(px(53, 14), [255, 0, 0, 255]); same(px(53, 19), [0, 0, 0, 0])
        // Words are one line in one colour.
        let seen = (0..<30).flatMap { x in (20..<52).map { px(x, $0) } }.filter { $0[3] == 255 }
        XCTAssertGreaterThan(seen.count, 20); XCTAssertTrue(seen.allSatisfy { $0[0] == 0 && $0[2] == 255 })
    }
    /// What is hidden is drawn, what is wrong isn't heard, and `use` changes what it shows.
    func testWhatADrawingSaysInOtherWays() throws {
        let px = try inks("ways"), red = [255, 0, 0, 255], green = [0, 128, 0, 255], blue = [0, 0, 255, 255], black = [0, 0, 0, 255], none = [0, 0, 0, 0]
        same(px(5, 5), red); same(px(17, 5), green); same(px(29, 5), red); same(px(41, 5), green); same(px(53, 5), black)
        same(px(5, 17), blue)
        for (x, first) in [(12, false), (24, true)] { let a = px(x, 17), b = px(x + 9, 17); XCTAssertEqual(a[0] > 200 && a[2] < 60, first, "\(a)"); XCTAssertEqual(b[0] > 200 && b[2] < 60, !first, "\(b)") }
        same(px(38, 14), blue); same(px(43, 19), none)
        same(px(50, 20), black); same(px(55, 15), none)
        same(px(3, 32), none); same(px(17, 29), red); same(px(27, 29), none)
        same(px(36, 24), red); same(px(41, 29), red); same(px(41, 26), none)
        for p in [px(53, 29), px(5, 41)] { XCTAssertTrue(p[0] < 20 && p[2] > 240, "\(p)") }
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
