import SwiftUI
import UIKit
import XCTest

private struct Marked: TextAttribute { var name = "" }
/// Keeps what it was given, and draws a box behind what is marked and the letters half a line lower.
private struct Listening: TextRenderer {
    final class Heard { var layout: Text.Layout? }
    let heard: Heard
    var low: CGFloat = 0
    var displayPadding: EdgeInsets { EdgeInsets(top: 0, leading: 0, bottom: low, trailing: 0) }
    func draw(layout: Text.Layout, in ctx: inout GraphicsContext) {
        heard.layout = layout
        for line in layout {
            for run in line {
                if run[Marked.self] != nil { ctx.fill(Path(run.typographicBounds.rect), with: .color(.red)) }
                var c = ctx
                c.translateBy(x: 0, y: low)
                for letter in run { c.draw(letter) }
            }
        }
    }
}

/// What an app is told of the lines of a text, and a text that the app draws by itself.
@MainActor final class LetterTests: XCTestCase {
    private func picture(_ v: some View) throws -> UIImage {
        let r = ImageRenderer(content: v.background(.white).environment(\.colorScheme, .light))
        r.scale = 2
        return try XCTUnwrap(r.uiImage)
    }

    func testAnAppIsToldOfLinesRunsAndLetters() throws {
        let heard = Listening.Heard(), words = Text("One ") + Text("two").customAttribute(Marked(name: "it")).bold() + Text("\nthree")
        let seen = Pixels(try picture(words.font(.system(size: 20)).textRenderer(Listening(heard: heard))))
        let l = try XCTUnwrap(heard.layout), font = UIFont.systemFont(ofSize: 20)
        XCTAssertEqual(l.count, 2)
        XCTAssertFalse(l.isTruncated)
        XCTAssertEqual(l[0].map(\.count), [4, 3])
        XCTAssertEqual(l[0][1][Marked.self]?.name, "it")
        XCTAssertNil(l[0][0][Marked.self])
        let first = l[0][0].typographicBounds, second = l[0][1].typographicBounds, line = l[0].typographicBounds
        XCTAssertGreaterThan(first.width, ("One" as NSString).size(withAttributes: [.font: font]).width + 3)
        XCTAssertEqual(second.origin.x, first.origin.x + first.width, accuracy: 0.01)
        XCTAssertEqual(line.width, first.width + second.width, accuracy: 0.01)
        XCTAssertEqual(l[1].origin.y - l[0].origin.y, font.lineHeight, accuracy: 0.5)
        XCTAssertEqual(l[0][1].characterIndices.count, 3)
        // The box is under the marked word alone.
        XCTAssertLessThan(seen.at(second.rect.maxX - 1, second.rect.minY + 1)[1], 100)
        XCTAssertEqual(seen.at(first.rect.minX + 1, first.rect.minY + 1), [255, 255, 255, 255])
    }

    func testAnAppsLettersGoAsFarAsItSaid() throws {
        func below(_ v: some View) throws -> Int { Pixels(try picture(v.fixedSize().padding(.bottom, 20))).ink(in: CGRect(x: 0, y: 26, width: 40, height: 16)) }
        let words = Text("HHHH").font(.system(size: 20))
        XCTAssertEqual(try below(words), 0)
        XCTAssertGreaterThan(try below(words.textRenderer(Listening(heard: .init(), low: 15))), 100)
    }

    func testAWordCutOffIsTold() throws {
        let heard = Listening.Heard()
        _ = try picture(Text("Several words that don't fit").lineLimit(1).frame(width: 100).textRenderer(Listening(heard: heard)))
        XCTAssertTrue(try XCTUnwrap(heard.layout).isTruncated)
        XCTAssertLessThanOrEqual(try XCTUnwrap(heard.layout)[0].typographicBounds.width, 100)
    }

    /// The same words in another look are another text, also in a part of it.
    func testAPartOfATextChangesItsLook() {
        XCTAssertEqual(Text("a") + Text("b").bold(), Text("a") + Text("b").bold())
        XCTAssertNotEqual(Text("a") + Text("b").bold(), Text("a") + Text("b"))
        var slanted = AttributedString("b")
        slanted.font = .body.italic()
        XCTAssertNotEqual(Text(slanted), Text(AttributedString("b")))
    }

    func testTheViewsAroundATextKnowItsLines() throws {
        final class Box { var lines: [CGRect] = [] }
        let box = Box(), words = Text("One\ntwo").font(.system(size: 20)).padding(10)
        _ = try picture(words.overlayPreferenceValue(Text.LayoutKey.self) { all in
            GeometryReader { g in
                let _ = box.lines = all.flatMap { one in one.layout.map { $0.typographicBounds.rect.offsetBy(dx: g[one.origin].x, dy: g[one.origin].y) } }
                Color.clear
            }
        })
        XCTAssertEqual(box.lines.count, 2)
        XCTAssertEqual(box.lines.first?.minX ?? 0, 10, accuracy: 0.5)
        XCTAssertEqual(box.lines.first?.minY ?? 0, 10, accuracy: 1)
    }
    /// The rows that the last line of some words ends in, in a picture of `scale` px a point. As measured on Apple's.
    private func foot(_ v: some View, _ scale: CGFloat) -> Int {
        let r = ImageRenderer(content: v.foregroundStyle(.black).background(.white))
        r.scale = scale
        let c = r.cgImage!
        var b = [UInt8](repeating: 0, count: c.width * c.height * 4)
        CGContext(data: &b, width: c.width, height: c.height, bitsPerComponent: 8, bytesPerRow: c.width * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            .draw(c, in: CGRect(x: 0, y: 0, width: c.width, height: c.height))
        return (0..<c.height).last { y in (0..<c.width).contains { let i = (y * c.width + $0) * 4; return b[i + 3] == 255 && b[i] < 200 } }! + 1
    }
    func testLettersStandOnThePxOfThePicture() {
        let one = Text("E").font(.system(size: 40))
        for (scale, off, want) in [(1, 0, 38), (1, 0.4, 38), (1, 0.5, 39), (2, 0, 76), (2, 0.4, 77), (2, 0.6, 77), (2, 0.75, 78), (3, 0.25, 115), (3, 0.9, 117)] as [(CGFloat, CGFloat, Int)] {
            XCTAssertEqual(foot(one.padding(.top, off), scale), want, "\(off) further down at \(scale)")
        }
        let two = Text("E\nE").font(.system(size: 40)).lineHeight(.exact(points: 42.4))
        for (scale, want) in [(1, 83), (2, 165), (3, 248)] as [(CGFloat, Int)] { XCTAssertEqual(foot(two, scale), want, "two lines at \(scale)") }
    }
}
