import SwiftUI
import XCTest

/// Where a gradient begins and ends that fills letters or a symbol.
@MainActor final class LetterInkTests: XCTestCase {
    private func picture(_ v: some View, _ w: CGFloat, _ h: CGFloat) -> UIImage { let r = ImageRenderer(content: v.frame(width: w, height: h, alignment: .topLeading).background(.white)); r.scale = 3; return r.uiImage! }
    private let hard = Gradient(stops: [.init(color: .red, location: 0.5), .init(color: .blue, location: 0.5)])
    /// How high the last red is above the first line that isn't.
    private func edge(_ i: UIImage, _ x: CGFloat, _ h: CGFloat) -> CGFloat {
        let p = Pixels(i), all = stride(from: CGFloat(0), to: h, by: 1 / 3).filter { y in let c = p.at(x, y + 0.1); return c[0] > 200 && c[2] < 110 }
        return (all.last ?? -1) + 1 / 3
    }
    func testAGradientSpansWhatLettersCover() {
        // The middle of it is that of a capital letter, and not that of the line with its room above and below.
        let font = UIFont.systemFont(ofSize: 60, weight: .black), i = picture(Text("HI").font(.system(size: 60, weight: .black)).foregroundStyle(LinearGradient(gradient: hard, startPoint: .top, endPoint: .bottom)), 90, 80)
        XCTAssertEqual(edge(i, 8, 80), font.ascender - font.capHeight / 2, accuracy: 1)
        // Of two lines that is between them: the first is all red.
        let two = picture(Text("HI\nHI").font(.system(size: 30, weight: .black)).foregroundStyle(LinearGradient(gradient: hard, startPoint: .top, endPoint: .bottom)), 90, 80), small = UIFont.systemFont(ofSize: 30, weight: .black)
        XCTAssertEqual(edge(two, 5, 80), small.ascender, accuracy: 1)
    }
    func testAGradientSpansWhatASymbolFills() {
        let i = picture(Image(systemName: "square.fill").font(.system(size: 60)).foregroundStyle(LinearGradient(colors: [.red, .blue], startPoint: .leading, endPoint: .trailing)), 80, 80), p = Pixels(i)
        let row = stride(from: CGFloat(0), to: 80, by: 1 / 3).map { p.at($0 + 0.1, 35) }, inked = row.filter { $0[1] < 150 }
        XCTAssertGreaterThan(inked.first![0], 240)
        XCTAssertLessThan(inked.last![0], 30)
    }
    /// Letters in another colour don't count for how far a gradient goes.
    func testAGradientSpansItsOwnLetters() {
        let words = Text("HI ").foregroundStyle(.green) + Text("HI").foregroundStyle(LinearGradient(gradient: hard, startPoint: .leading, endPoint: .trailing)), p = Pixels(picture(words.font(.system(size: 30, weight: .black)), 140, 40))
        let row = stride(from: CGFloat(0), to: 140, by: 1 / 3).map { (x: $0, c: p.at($0 + 0.1, 20)) }, red = row.filter { $0.c[0] > 200 && $0.c[1] < 110 }, blue = row.filter { $0.c[2] > 200 && $0.c[1] < 160 && $0.c[0] < 60 }
        XCTAssertFalse(red.isEmpty)
        XCTAssertFalse(blue.isEmpty)
        XCTAssertLessThan(red.last!.x, blue.first!.x)
    }
    /// A symbol in a canvas is as large as what of it is painted, and stands on its own line.
    func testASymbolInACanvas() {
        var size = CGSize.zero, line: CGFloat = 0
        _ = picture(Canvas { c, _ in let i = c.resolve(Image(systemName: "star.fill")); (size, line) = (i.size, i.baseline) }, 60, 60)
        XCTAssertEqual(size.width, 18.667, accuracy: 0.34)
        XCTAssertEqual(size.height, 18, accuracy: 0.34)
        XCTAssertGreaterThan(line, 12)
        XCTAssertLessThan(line, size.height)
    }
    /// In a canvas a gradient of the words' own is its first colour, and one that they are given spans all their room.
    func testGradientsInACanvas() {
        let across = LinearGradient(gradient: hard, startPoint: .leading, endPoint: .trailing)
        let flat = Pixels(picture(Canvas { c, _ in c.draw(Text("HIHI").font(.system(size: 30, weight: .black)).foregroundStyle(across), at: .zero, anchor: .topLeading) }, 100, 40))
        XCTAssertFalse(stride(from: CGFloat(0), to: 100, by: 1 / 3).contains { let c = flat.at($0 + 0.1, 20); return c[2] > 200 && c[0] < 60 })
        let given = Pixels(picture(Canvas { c, _ in var t = c.resolve(Text("HIHI").font(.system(size: 30, weight: .black))); t.shading = .style(across); c.draw(t, at: .zero, anchor: .topLeading) }, 100, 40))
        XCTAssertTrue(stride(from: CGFloat(0), to: 100, by: 1 / 3).contains { let c = given.at($0 + 0.1, 20); return c[2] > 200 && c[0] < 60 })
    }
    /// A line under letters is as thick as their weight wants, and goes on under smaller ones as it is under the largest.
    func testLinesUnderWords() {
        func rows(_ t: NSAttributedString, _ x: CGFloat) -> [CGFloat] {
            let f = UIGraphicsImageRendererFormat(); (f.scale, f.opaque) = (3, true)
            let p = Pixels(UIGraphicsImageRenderer(size: CGSize(width: 200, height: 60), format: f).image { c in UIColor.white.setFill(); c.fill(CGRect(x: 0, y: 0, width: 200, height: 60)); t.draw(at: CGPoint(x: 4, y: 4)) })
            // Below the letters, which stand on one line.
            let foot = 4 + UIFont.systemFont(ofSize: 40).ascender + 0.5
            return stride(from: CGFloat(0), to: 60, by: 1 / 3).filter { $0 > foot && p.at(x, $0 + 0.1)[0] < 100 }
        }
        func words(_ size: CGFloat, _ w: UIFont.Weight) -> NSAttributedString { NSAttributedString(string: "HHH", attributes: [.font: UIFont.systemFont(ofSize: size, weight: w), .underlineStyle: 1]) }
        let thin = rows(words(40, .ultraLight), 20).count, thick = rows(words(40, .black), 20).count
        XCTAssertGreaterThan(thin, 0)
        XCTAssertGreaterThan(thick, thin)
        let both = NSMutableAttributedString(attributedString: words(12, .regular))
        both.append(words(40, .regular))
        XCTAssertEqual(rows(both, 8), rows(both, 50))
    }
}
