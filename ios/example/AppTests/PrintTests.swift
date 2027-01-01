import PDFKit
import UIKit
import XCTest

/// What goes on paper, which apps make their PDFs with too.
@MainActor final class PrintTests: XCTestCase {
    private final class Framed: UIPrintPageRenderer {
        var said: [String] = []
        override func drawHeaderForPage(at i: Int, in r: CGRect) { said.append("head \(i) \(r.minX) \(r.minY) \(r.width) \(r.height)"); ("Page \(i + 1)" as NSString).draw(at: r.origin, withAttributes: [.font: UIFont.systemFont(ofSize: 10)]) }
        override func drawFooterForPage(at i: Int, in r: CGRect) { said.append("foot \(i) \(r.minY)") }
    }
    private func sets(_ r: UIPrintPageRenderer, _ paper: CGRect, edge: CGFloat) {
        r.setValue(paper, forKey: "paperRect")
        r.setValue(NSValue(cgRect: paper.insetBy(dx: edge, dy: edge)), forKey: "printableRect")
    }
    func testWordsGoOnOverThePages() throws {
        let r = Framed(), f = UISimpleTextPrintFormatter(text: (1...100).map { "Line \($0)" }.joined(separator: "\n")), paper = CGRect(x: 0, y: 0, width: 300, height: 400)
        f.font = .systemFont(ofSize: 12)
        XCTAssertEqual(r.numberOfPages, 0)
        r.addPrintFormatter(f, startingAtPageAt: 0)
        sets(r, paper, edge: 20)
        (r.headerHeight, r.footerHeight) = (30, 20)
        XCTAssertEqual(f.rect(forPageAt: 0), CGRect(x: 20, y: 50, width: 260, height: 310))
        // Lines of 14.32 points: 21 of them on a page
        XCTAssertEqual(r.numberOfPages, 5)
        let d = NSMutableData()
        UIGraphicsBeginPDFContextToData(d, paper, nil)
        for i in 0..<r.numberOfPages { UIGraphicsBeginPDFPage(); r.drawPage(at: i, in: UIGraphicsGetPDFContextBounds()) }
        UIGraphicsEndPDFContext()
        XCTAssertEqual(r.said.prefix(2), ["head 0 20.0 20.0 260.0 30.0", "foot 0 360.0"])
        let doc = try XCTUnwrap(PDFDocument(data: d as Data))
        XCTAssertEqual(doc.pageCount, 5)
        let words = (0..<5).map { doc.page(at: $0)?.string ?? "" }
        XCTAssertTrue(words[0].contains("Page 1") && words[0].contains("Line 21") && !words[0].contains("Line 22"), words[0])
        XCTAssertTrue(words[4].contains("Line 100"), words[4])
    }
    func testSpaceAndAnotherStart() {
        let r = UIPrintPageRenderer(), f = UISimpleTextPrintFormatter(text: "One line")
        r.addPrintFormatter(f, startingAtPageAt: 2)
        sets(r, CGRect(x: 0, y: 0, width: 300, height: 400), edge: 0)
        (f.perPageContentInsets, f.contentInsets) = (UIEdgeInsets(top: 10, left: 20, bottom: 30, right: 40), UIEdgeInsets(top: 50, left: 0, bottom: 0, right: 0))
        XCTAssertEqual(r.numberOfPages, 3)
        XCTAssertEqual(f.rect(forPageAt: 2), CGRect(x: 20, y: 60, width: 240, height: 310))
        XCTAssertEqual(f.rect(forPageAt: 3), CGRect(x: 20, y: 10, width: 240, height: 360))
        XCTAssertNil(r.printFormattersForPage(at: 1))
        f.removeFromPrintPageRenderer()
        XCTAssertNil(r.printFormatters)
    }
    func testAViewIsCutWhereAPageEnds() {
        let v = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 1000)), r = UIPrintPageRenderer(), f = v.viewPrintFormatter()
        r.addPrintFormatter(f, startingAtPageAt: 0)
        sets(r, CGRect(x: 0, y: 0, width: 300, height: 400), edge: 0)
        XCTAssertEqual(f.pageCount, 3)
    }
    func testNothingIsPrintedWithoutAPrinter() async throws {
        let w = UIWindow.ofThePhone(), c = UIPrintInteractionController.shared
        w.rootViewController = UIViewController()
        w.makeKeyAndVisible()
        XCTAssertTrue(UIPrintInteractionController.isPrintingAvailable)
        XCTAssertFalse(c.present(animated: false))
        c.printFormatter = UISimpleTextPrintFormatter(text: "Some words")
        var said: [Bool] = []
        XCTAssertTrue(c.present(animated: false) { _, done, _ in said.append(done) })
        try? await Task.sleep(for: .milliseconds(300))
        let n = try XCTUnwrap(w.rootViewController?.presentedViewController as? UINavigationController)
        XCTAssertEqual(n.topViewController?.navigationItem.rightBarButtonItem?.isEnabled, false)
        c.dismiss(animated: false)
        try? await Task.sleep(for: .milliseconds(700))
        XCTAssertEqual(said, [false])
        w.isHidden = true
    }
}
