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
}
