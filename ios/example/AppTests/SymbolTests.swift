import SwiftUI
import UIKit
import XCTest

/// System symbols and an app's own: the room they take is that of an iPhone 17, to the pixel.
@MainActor final class SymbolTests: XCTestCase {
    private func symbol(_ n: String, _ size: CGFloat = 17, _ w: UIImage.SymbolWeight = .regular, _ s: UIImage.SymbolScale = .medium) throws -> UIImage {
        try XCTUnwrap(UIImage(systemName: n, withConfiguration: UIImage.SymbolConfiguration(pointSize: size, weight: w, scale: s)), n)
    }
    /// Width, height, the line that letters stand on, what sticks out above and below a line of letters: in pixels, three to a point.
    private func px(_ i: UIImage) -> [Int] { [i.size.width, i.size.height, i.baselineOffsetFromBottom ?? -99, i.alignmentRectInsets.top, i.alignmentRectInsets.bottom].map { Int(($0 * 3).rounded()) } }
    private func picture(_ v: some View) throws -> Pixels { let r = ImageRenderer(content: v.font(.system(size: 60))); r.scale = 1; return try Pixels(XCTUnwrap(r.uiImage)) }

    func testASymbolTakesTheRoomThatItHasOnAPhone() throws {
        XCTAssertEqual(px(try symbol("star")), [66, 62, 10, 3, -2])
        XCTAssertEqual(px(try symbol("star", 17, .black, .large)), [89, 86, 22, 15, 10])
        XCTAssertEqual(px(try symbol("chevron.right", 17, .ultraLight)), [35, 46, 5, -8, -7])
        XCTAssertEqual(px(try symbol("checkmark.circle.fill", 34, .black, .large)), [161, 161, 44, 20, 19])
        XCTAssertEqual(px(try symbol("person.crop.circle.badge.plus")), [68, 63, 15, -1, 3])
        XCTAssertEqual(px(try symbol("circle", 11)), [39, 39, 8, 0, 0])
        XCTAssertEqual(try ["title", "headline", "caption2"].map { n in
            let s: UIFont.TextStyle = n == "title" ? .title1 : n == "headline" ? .headline : .caption2
            return px(try XCTUnwrap(UIImage(systemName: "star", withConfiguration: UIImage.SymbolConfiguration(textStyle: s))))[..<2].map { $0 }
        }, [[109, 102], [68, 63], [43, 41]])
    }

    func testANameThatIsntThereIsNoPicture() {
        for n in ["no.such.symbol", "", "Circle", "circle ", "gearshape.2.circle"] { XCTAssertNil(UIImage(systemName: n), n) }
        XCTAssertNil(UIImage(named: "star"))
        XCTAssertTrue(UIImage(systemName: "star") === UIImage(systemName: "star"))
        XCTAssertEqual(UIHostingController(rootView: Image(systemName: "no.such.symbol")).sizeThatFits(in: CGSize(width: 100, height: 100)), .zero)
        XCTAssertEqual(UIImage(systemName: "doc")?.size, UIImage(systemName: "document")?.size)
    }

    func testAVariantIsTheNearestNameThereIs() throws {
        func same(_ n: String, _ v: SymbolVariants, _ to: String) throws { XCTAssertEqual(try picture(Image(systemName: n).symbolVariant(v)).bytes, try picture(Image(systemName: to)).bytes, "\(n) is \(to)") }
        try same("bell", .slash.fill, "bell.slash.fill")
        try same("heart", .circle.fill, "heart.circle.fill")
        try same("heart", .square, "heart.square")
        try same("xmark", .fill, "xmark")
        try same("house.fill", .circle, "house.fill")
        try same("person.crop.circle", .slash, "person.crop.circle")
        XCTAssertNotEqual(try picture(Image(systemName: "bell").environment(\.symbolVariants, .fill)).bytes, try picture(Image(systemName: "bell")).bytes)
    }

    /// A tick in a full disc: the tick has the first colour and the disc, furthest back, the third one, or a quarter of the only one.
    func testEachLayerHasItsColour() throws {
        let red = Color(red: 1, green: 0, blue: 0), blue = Color(red: 0, green: 0, blue: 1), green = Color(red: 0, green: 1, blue: 0)
        func disc(_ v: some View) throws -> [UInt8] { let p = try picture(v); return p.at(CGFloat(p.width / 2), 14) }
        func sign(_ v: some View) throws -> [UInt8] { let p = try picture(v); return p.at(CGFloat(p.width / 2), CGFloat(p.height / 2)) }
        let plus = Image(systemName: "plus.circle.fill")
        XCTAssertEqual(try sign(plus.foregroundStyle(red)), [0, 0, 0, 0])
        XCTAssertEqual(try disc(plus.foregroundStyle(red)), [255, 0, 0, 255])
        XCTAssertEqual(try sign(plus.foregroundStyle(red, green, blue)), [255, 0, 0, 255])
        XCTAssertEqual(try disc(plus.foregroundStyle(red, green, blue)), [0, 0, 255, 255])
        let tiers = plus.symbolRenderingMode(.hierarchical).foregroundStyle(red)
        XCTAssertEqual(try sign(tiers), [255, 0, 0, 255])
        XCTAssertEqual(Double(try disc(tiers)[3]), 64, accuracy: 1)
        // A line around it is the second.
        let p = try picture(Image(systemName: "plus.circle").foregroundStyle(red, green, blue)), ink = Set((0..<p.height).map { p.at(CGFloat(p.width / 2), CGFloat($0)) }.filter { $0[3] == 255 })
        XCTAssertEqual(ink, [[255, 0, 0, 255], [0, 255, 0, 255]])
    }

    /// The colours that they have by themselves: a badge's, white for its sign and for one in something full, and the given one for the rest.
    func testASymbolHasColoursOfItsOwn() throws {
        func colours(_ n: String) throws -> Set<[UInt8]> {
            let p = try picture(Image(systemName: n).symbolRenderingMode(.multicolor).foregroundStyle(Color(red: 1, green: 0, blue: 1)))
            let all = Dictionary(grouping: stride(from: 0, to: p.bytes.count, by: 4).filter { p.bytes[$0 + 3] == 255 }.map { Array(p.bytes[$0..<$0 + 3]) }) { $0 }
            return Set(all.filter { $0.value.count > 20 }.keys)
        }
        let given: [UInt8] = [255, 0, 255], white: [UInt8] = [255, 255, 255], red: [UInt8] = [255, 56, 60], green: [UInt8] = [52, 199, 89], yellow: [UInt8] = [255, 204, 0]
        XCTAssertEqual(try colours("folder.badge.plus"), [given, white, green])
        XCTAssertEqual(try colours("trash"), [red])
        XCTAssertEqual(try colours("exclamationmark.triangle.fill"), [white, yellow])
        XCTAssertEqual(try colours("bell.badge"), [given, red])
        XCTAssertEqual(try colours("gearshape"), [given])
    }

    /// What a badge adds at a side is no part of what it is lined up by.
    func testABadgeSticksOutAtItsSide() throws {
        func sides(_ n: String) throws -> [Int] { let e = try symbol(n, 100).alignmentRectInsets; return [e.left, e.right].map { Int(($0 * 3).rounded()) } }
        XCTAssertEqual(try sides("folder.badge.plus"), [0, 44])
        XCTAssertEqual(try sides("person.crop.circle.badge.plus"), [49, 0])
        XCTAssertEqual(try sides("star"), [0, 0])
    }

    func testAValueLightsAsManySteps() throws {
        func strong(_ v: Double) throws -> Int { let p = try picture(Image(systemName: "wifi", variableValue: v)); return stride(from: 3, to: p.bytes.count, by: 4).filter { p.bytes[$0] == 255 }.count }
        let all = try [0, 0.3, 0.6, 1].map(strong)
        XCTAssertEqual(all, all.sorted()); XCTAssertEqual(Set(all).count, 4); XCTAssertEqual(all[0], 0)
    }

    func testWhatHasGoneIsNotSeen() throws {
        XCTAssertTrue(try picture(Image(systemName: "star.fill").symbolEffect(.disappear)).bytes.allSatisfy { $0 == 0 })
        XCTAssertEqual(try picture(Image(systemName: "star.fill").symbolEffect(.disappear, isActive: false)).bytes, try picture(Image(systemName: "star.fill")).bytes)
        XCTAssertEqual(try picture(Image(systemName: "star.fill").symbolEffect(.bounce, value: 1)).bytes, try picture(Image(systemName: "star.fill")).bytes)
        let v = UIImageView(image: try symbol("star.fill", 60)); v.frame.size = v.image!.size
        func ink() -> Int { Pixels(UIGraphicsImageRenderer(size: v.bounds.size).image { v.layer.render(in: $0.cgContext) }).bytes.reduce(0) { $0 + ($1 == 0 ? 0 : 1) } }
        let whole = ink()
        XCTAssertGreaterThan(whole, 0)
        v.addSymbolEffect(.disappear, animated: false); XCTAssertEqual(ink(), 0)
        v.addSymbolEffect(.appear, animated: false); XCTAssertEqual(ink(), whole)
    }

    // MARK: An app's own

    private func own(_ w: UIImage.SymbolWeight = .regular, _ s: UIImage.SymbolScale = .medium, _ size: CGFloat = 17) throws -> UIImage { try XCTUnwrap(UIImage(named: "frame", in: Bundle(for: Self.self), with: UIImage.SymbolConfiguration(pointSize: size, weight: w, scale: s))) }
    /// Three drawings are there, the thinnest, the usual and the boldest small one: all others are between them, or beyond.
    func testAnOwnSymbolHasAllWeightsAndScales() throws {
        XCTAssertTrue(try own().isSymbolImage)
        XCTAssertEqual(px(try own()), [62, 70, 17, 4, 5])
        XCTAssertEqual(px(try own(.ultraLight, .small)), [46, 53, 8, -4, -4])
        XCTAssertEqual(px(try own(.semibold, .large)), [80, 92, 28, 15, 16])
        XCTAssertEqual(px(try own(.medium, .medium, 100)), [361, 416, 103, 27, 31])
    }
    /// A file of the template's second version has the margins of one drawing, which all others take over.
    func testAnOlderFileHasItsMarginsOnce() throws {
        func width(_ w: UIImage.SymbolWeight) throws -> CGFloat { try XCTUnwrap(UIImage(named: "plate", in: Bundle(for: Self.self), with: UIImage.SymbolConfiguration(pointSize: 100, weight: w, scale: .medium))).size.width }
        XCTAssertEqual(try width(.regular), 89, accuracy: 0.5)
        XCTAssertEqual(try width(.ultraLight), 80, accuracy: 0.5)
        XCTAssertEqual(try width(.black), 104, accuracy: 0.5)
    }
    func testAnOwnSymbolHasItsOwnColours() throws {
        let i = Image("frame", bundle: Bundle(for: Self.self)), one = try picture(i.foregroundStyle(.green)), its = try picture(i.symbolRenderingMode(.multicolor))
        func colours(_ p: Pixels) -> Set<[UInt8]> { Set(stride(from: 0, to: p.bytes.count, by: 4).filter { p.bytes[$0 + 3] == 255 }.map { Array(p.bytes[$0..<$0 + 3]) }) }
        XCTAssertEqual(colours(one).count, 1)
        XCTAssertEqual(colours(its), [[255, 56, 60], [0, 136, 255]])
    }
}
