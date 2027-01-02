import PDFKit
import SwiftUI
import Testing
import UIKit

// Files of PDF: what an app draws into one, what it reads from it, and what PDFKit makes of it.

@MainActor struct PaperTests {
    private static let about: [String: Any] = [kCGPDFContextTitle as String: "A bill", kCGPDFContextAuthor as String: "Somebody"]
    /// Two pages: a heading, a few lines, a shape with a link on it, and a small page after that.
    private func bill() -> Data {
        let f = UIGraphicsPDFRendererFormat()
        f.documentInfo = Self.about
        return UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 300, height: 400), format: f).pdfData { c in
            c.beginPage()
            ("Bill 2027" as NSString).draw(at: CGPoint(x: 20, y: 20), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 24)])
            ("Apples and pears\nBananas" as NSString).draw(in: CGRect(x: 20, y: 60, width: 260, height: 80), withAttributes: [.font: UIFont.systemFont(ofSize: 14)])
            UIColor.red.setFill()
            c.fill(CGRect(x: 20, y: 200, width: 100, height: 50))
            c.setURL(URL(string: "https://example.com/pay")!, for: CGRect(x: 20, y: 200, width: 100, height: 50))
            c.beginPage(withBounds: CGRect(x: 0, y: 0, width: 100, height: 120), pageInfo: [:])
            ("Second" as NSString).draw(at: CGPoint(x: 10, y: 10), withAttributes: nil)
        }
    }
    private func dots(_ i: UIImage, _ x: Int, _ y: Int) -> [UInt8] {
        var b = [UInt8](repeating: 0, count: 4)
        let c = CGContext(data: &b, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let g = i.cgImage!, k = Int(i.scale)
        c.draw(g, in: CGRect(x: -x * k, y: y * k + k - g.height, width: g.width, height: g.height))
        return b
    }

    @Test func pagesThatAnAppDrawsAreRead() throws {
        let d = try #require(PDFDocument(data: bill()))
        #expect(d.pageCount == 2)
        #expect(d.documentAttributes?[PDFDocumentAttribute.titleAttribute] as? String == "A bill")
        let p = d.page(at: 0)!, q = d.page(at: 1)!
        #expect(p.bounds(for: .mediaBox) == CGRect(x: 0, y: 0, width: 300, height: 400))
        #expect(q.bounds(for: .mediaBox).size == CGSize(width: 100, height: 120))
        let words = p.string!.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
        #expect(words == ["Bill 2027", "Apples and pears", "Bananas"])
        #expect(q.string!.contains("Second"))
        let link = try #require(p.annotations.first)
        #expect(link.type == "Link" && link.url?.absoluteString == "https://example.com/pay")
        #expect(link.bounds == CGRect(x: 20, y: 200, width: 100, height: 50))
    }
    @Test func pagesAreDrawnAsPictures() throws {
        let d = try #require(PDFDocument(data: bill())), i = d.page(at: 0)!.thumbnail(of: CGSize(width: 300, height: 400), for: .mediaBox)
        #expect(i.size == CGSize(width: 300, height: 400))
        #expect(dots(i, 70, 225)[0] > 200 && dots(i, 70, 225)[1] < 80)
        #expect(dots(i, 200, 225) == [255, 255, 255, 255])
        // The same through Core Graphics
        let c = try #require(CGPDFDocument(CGDataProvider(data: bill() as CFData)!)), p = try #require(c.page(at: 1))
        #expect(c.numberOfPages == 2 && p.getBoxRect(.mediaBox).width == 300)
        let r = UIGraphicsImageRenderer(size: CGSize(width: 300, height: 400)).image { x in
            UIColor.white.setFill(); x.fill(CGRect(x: 0, y: 0, width: 300, height: 400))
            x.cgContext.translateBy(x: 0, y: 400); x.cgContext.scaleBy(x: 1, y: -1); x.cgContext.drawPDFPage(p)
        }
        #expect(dots(r, 70, 225)[0] > 200 && dots(r, 200, 225) == [255, 255, 255, 255])
    }
    @Test func fieldsSayHowTheyLook() throws {
        let look = PDFAppearanceCharacteristics()
        (look.backgroundColor, look.caption, look.rotation) = (.red, "Go", 90)
        let all = look.appearanceCharacteristicsKeyValues
        #expect(all["/CA"] as? String == "Go")
        #expect(all["/R"] as? Int == 90)
        #expect((look.copy() as? PDFAppearanceCharacteristics)?.caption == "Go")
        #expect(PDFAnnotation.lineStyle(fromName: PDFAnnotation.name(for: .diamond)) == .diamond)
        let a = PDFAnnotation(bounds: CGRect(x: 0, y: 0, width: 50, height: 20), forType: .widget, withProperties: nil)
        a.widgetFieldType = .button
        a.setValue(look, forAnnotationKey: .widgetAppearanceDictionary)
        #expect(a.caption == "Go")
    }

    @Test func wordsAreFound() throws {
        let d = try #require(PDFDocument(data: bill())), p = d.page(at: 0)!
        #expect(d.findString("AND", withOptions: .caseInsensitive).count == 1 && d.findString("AND", withOptions: []).isEmpty)
        let s = try #require(d.findString("pears", withOptions: []).first), b = s.bounds(for: p)
        #expect(s.string == "pears" && s.pages == [p])
        #expect(b.minX > 80 && b.maxX < 140 && b.minY > 300 && b.maxY < 345, "\(b)")
        #expect(p.selectionForWord(at: CGPoint(x: b.midX, y: b.midY))?.string == "pears")
        #expect(p.selectionForLine(at: CGPoint(x: b.midX, y: b.midY))?.string?.trimmingCharacters(in: .whitespacesAndNewlines) == "Apples and pears")
        #expect(p.selection(for: NSRange(location: 0, length: 4))?.string == "Bill")
    }
    @Test func whatIsChangedIsWritten() throws {
        let d = try #require(PDFDocument(data: bill())), p = d.page(at: 0)!
        let a = PDFAnnotation(bounds: CGRect(x: 20, y: 300, width: 100, height: 30), forType: .highlight, withProperties: nil)
        a.color = .yellow
        a.contents = "Look"
        p.addAnnotation(a)
        d.exchangePage(at: 0, withPageAt: 1)
        d.insert(PDFPage(), at: 2)
        d.documentAttributes = [PDFDocumentAttribute.titleAttribute: "Changed"]
        let top = PDFOutline(), one = PDFOutline()
        one.label = "The bill"
        one.destination = PDFDestination(page: p, at: CGPoint(x: 0, y: 400))
        top.insertChild(one, at: 0)
        d.outlineRoot = top
        let e = try #require(PDFDocument(data: try #require(d.dataRepresentation())))
        #expect(e.pageCount == 3)
        #expect(e.page(at: 2)!.bounds(for: .mediaBox) == CGRect(x: 0, y: 0, width: 612, height: 792))
        #expect(e.documentAttributes?[PDFDocumentAttribute.titleAttribute] as? String == "Changed")
        let q = e.page(at: 1)!
        #expect(q.string!.contains("Bananas") && e.page(at: 0)!.string!.contains("Second"))
        #expect(Set(q.annotations.compactMap(\.type)) == ["Link", "Highlight"])
        let h = try #require(q.annotations.first { $0.type == "Highlight" })
        #expect(h.contents == "Look" && h.bounds == a.bounds && h.hasAppearanceStream)
        let o = try #require(e.outlineRoot?.child(at: 0))
        #expect(o.label == "The bill" && o.destination?.page === q)
    }
    @Test func aViewShowsItsPages() throws {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 300)), v = PDFView(frame: w.bounds), c = UIViewController()
        w.rootViewController = c
        c.view.addSubview(v)
        w.isHidden = false
        v.autoScales = true
        v.document = PDFDocument(data: bill())
        v.layoutIfNeeded()
        let d = v.document!
        #expect(v.currentPage === d.page(at: 0) && v.canGoToNextPage && !v.canGoToPreviousPage)
        #expect(abs(v.scaleFactor - v.scaleFactorForSizeToFit) < 0.001 && v.scaleFactor > 0.8 && v.scaleFactor <= 1)
        v.goToNextPage(nil)
        #expect(v.currentPage === d.page(at: 1) && !v.canGoToNextPage)
        v.go(to: d.page(at: 0)!)
        let p = CGPoint(x: 50, y: 100), q = v.convert(v.convert(p, from: d.page(at: 0)!), to: d.page(at: 0)!)
        #expect(abs(p.x - q.x) < 0.01 && abs(p.y - q.y) < 0.01)
    }
    @Test func aViewOfSwiftUIBecomesAPage() throws {
        let r = ImageRenderer(content: Text("Written by a view").font(.system(size: 20)).padding(10).background(.yellow)), to = NSMutableData()
        r.render { size, draw in
            var box = CGRect(origin: .zero, size: size)
            let c = CGContext(consumer: CGDataConsumer(data: to)!, mediaBox: &box, nil)!
            c.beginPDFPage(nil)
            draw(c)
            c.endPDFPage()
            c.closePDF()
        }
        let d = try #require(PDFDocument(data: to as Data)), p = try #require(d.page(at: 0))
        #expect(p.string?.trimmingCharacters(in: .whitespacesAndNewlines) == "Written by a view")
        #expect(dots(p.thumbnail(of: p.bounds(for: .mediaBox).size, for: .mediaBox), 3, 3)[2] < 80)
    }

    @Test func aFileMayHaveTwoPasswords() throws {
        let d = NSMutableData()
        var box = CGRect(x: 0, y: 0, width: 120, height: 90)
        let c = try #require(CGContext(consumer: CGDataConsumer(data: d)!, mediaBox: &box, [kCGPDFContextUserPassword: "user", kCGPDFContextOwnerPassword: "owner", kCGPDFContextTitle: "Secret"] as CFDictionary))
        c.beginPDFPage(nil)
        UIGraphicsPushContext(c)
        ("Hidden" as NSString).draw(at: CGPoint(x: 10, y: 10), withAttributes: nil)
        UIGraphicsPopContext()
        c.endPDFPage()
        c.closePDF()
        let p = try #require(PDFDocument(data: d as Data))
        #expect(p.isLocked)
        #expect(p.isEncrypted)
        #expect(p.pageCount == 1)
        #expect(!p.unlock(withPassword: "neither"))
        #expect(p.unlock(withPassword: "user"))
        #expect(!p.isLocked)
        #expect(p.permissionsStatus == .user)
        #expect(p.allowsCopying)
        #expect(p.documentAttributes?["Title"] as? String == "Secret")
        #expect(p.page(at: 0)?.bounds(for: .mediaBox) == box)
        let q = try #require(PDFDocument(data: d as Data))
        #expect(q.unlock(withPassword: "owner"))
        #expect(q.permissionsStatus == .owner)
    }

    /// A file by hand: one page of 100 by 100, and what else it has.
    private func file(_ says: String, _ has: String, more: [String] = []) -> Data {
        var out = "%PDF-1.7\n", at: [Int] = []
        let all = ["<</Type/Catalog/Pages 2 0 R>>", "<</Type/Pages/Count 1/Kids[3 0 R]>>", "<</Type/Page/Parent 2 0 R/MediaBox[0 0 100 100]/Contents 4 0 R/Resources<<\(has)>>>>", "<</Length \(says.utf8.count)>>\nstream\n\(says)\nendstream"] + more
        for (i, o) in all.enumerated() { at.append(out.utf8.count); out += "\(i + 1) 0 obj\n\(o)\nendobj\n" }
        let end = out.utf8.count
        out += "xref\n0 \(all.count + 1)\n0000000000 65535 f \n" + at.map { String(repeating: "0", count: 10 - String($0).count) + "\($0) 00000 n \n" }.joined()
        return Data((out + "trailer\n<</Size \(all.count + 1)/Root 1 0 R>>\nstartxref\n\(end)\n%%EOF").utf8)
    }
    private func shown(_ d: Data) throws -> UIImage {
        let page = try #require(CGPDFDocument(CGDataProvider(data: d as CFData)!)?.page(at: 1)), f = UIGraphicsImageRendererFormat()
        f.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 100, height: 100), format: f).image { c in
            UIColor.white.setFill(); c.fill(CGRect(x: 0, y: 0, width: 100, height: 100))
            c.cgContext.translateBy(x: 0, y: 100); c.cgContext.scaleBy(x: 1, y: -1); c.cgContext.drawPDFPage(page)
        }
    }
    /// Patterns and masks lie as the page does, whose y goes up; a page is mixed with itself before it lies on what is there.
    @Test func whatIsPaintedThroughLiesAsThePage() throws {
        let slope = "/Pattern<</P<</PatternType 2/Shading<</ShadingType 2/ColorSpace/DeviceRGB/Coords[0 0 0 100]/Function<</FunctionType 2/Domain[0 1]/C0[1 0 0]/C1[0 0 1]/N 1>>>>>>>>"
        let a = try shown(file("/Pattern cs /P scn 0 0 100 100 re f", slope)), low = dots(a, 50, 95), high = dots(a, 50, 5)
        #expect(low[0] > 200 && low[2] < 60 && high[0] < 60 && high[2] > 200, "\(low) \(high)")
        let hole = "<</Type/XObject/Subtype/Form/BBox[0 0 100 100]/Group<</S/Transparency/CS/DeviceGray>>/Resources<<>>/Length 18>>\nstream\n1 g 0 0 50 50 re f\nendstream"
        let b = try shown(file("/G gs 0 0 1 rg 0 0 100 100 re f", "/ExtGState<</G<</SMask<</S/Luminosity/G 5 0 R>>>>>>", more: [hole]))
        #expect(Array(dots(b, 25, 75)) == [0, 0, 255, 255] && Array(dots(b, 25, 25)) == [255, 255, 255, 255] && Array(dots(b, 75, 75)) == [255, 255, 255, 255])
        let c = try shown(file("/M gs 1 1 0 rg 0 0 60 100 re f 0 1 1 rg 40 0 60 100 re f", "/ExtGState<</M<</BM/Screen>>>>"))
        #expect(Array(dots(c, 10, 50)) == [255, 255, 0, 255] && Array(dots(c, 50, 50)) == [255, 255, 255, 255] && Array(dots(c, 90, 50)) == [0, 255, 255, 255])
    }
    /// A page is read in the order in which it is written, and a line that is selected to its end has that end.
    @Test func aPageIsReadAsItIsWritten() throws {
        let d = try #require(PDFDocument(data: file("BT /F 10 Tf 10 80 Td (left one) Tj 0 -12 Td (left two) Tj ET BT /F 10 Tf 55 80 Td (right) Tj ET", "/Font<</F<</Type/Font/Subtype/Type1/BaseFont/Helvetica/Encoding/WinAnsiEncoding>>>>"))), p = d.page(at: 0)!
        #expect(p.string == "left one\nleft two\nright")
        let one = try #require(d.findString("one", withOptions: []).first), b = one.bounds(for: p)
        #expect(one.string == "one" && one.range(at: 0, on: p) == NSRange(location: 5, length: 4))
        #expect(abs(b.minY - 77.7) < 0.01 && abs(b.height - 10) < 0.01, "\(b)")
        #expect(d.findString("one left", withOptions: []).isEmpty)
        // Letters are counted without the ends of lines.
        #expect(p.characterIndex(at: CGPoint(x: 11, y: 70)) == 8 && abs(p.characterBounds(at: 8).minX - 10.6) < 0.5)
        #expect(p.selection(for: CGRect(x: 0, y: 0, width: 5, height: 5))?.string == "")
        #expect(p.selectionForWord(at: CGPoint(x: 95, y: 82))?.string == "right")
    }
    @Test func annotationsHaveWhatTheirKindNeeds() throws {
        let page = PDFPage(), d = PDFDocument()
        #expect(page.string == nil)
        d.insert(page, at: 0)
        #expect(d.string == "")
        func add(_ t: PDFAnnotationSubtype) -> [String] {
            let a = PDFAnnotation(bounds: CGRect(x: 100, y: 500, width: 200, height: 40), forType: t, withProperties: nil)
            a.color = .blue
            page.addAnnotation(a)
            return a.annotationKeyValues.keys.map { "\($0)" }.sorted()
        }
        #expect(add(.highlight) == ["/C", "/F", "/M", "/P", "/QuadPoints", "/Rect", "/Subtype", "/T"])
        #expect(add(.circle) == ["/Border", "/C", "/F", "/M", "/P", "/Rect", "/Subtype", "/T"])
        #expect(add(.text) == ["/C", "/F", "/M", "/P", "/Rect", "/Subtype", "/T"])
        // Once it is in a file a note is an icon, with a room beside it.
        let all = try #require(PDFDocument(data: try #require(d.dataRepresentation()))?.page(at: 0)).annotations
        #expect(all.map(\.type) == ["Highlight", "Circle", "Text", "Popup"])
        #expect(all.map(\.bounds).suffix(2) == [CGRect(x: 100, y: 516, width: 24, height: 24), CGRect(x: 304, y: 544, width: 72, height: 36)])
    }

    @Test func linksAndShadowsLieAsUIKitHasThem() throws {
        let p = try #require(PDFDocument(data: UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 100, height: 100)).pdfData { c in
            c.beginPage()
            // A link is counted from the bottom, whatever the context does.
            c.setURL(URL(string: "https://example.com/")!, for: CGRect(x: 10, y: 20, width: 30, height: 10))
            c.cgContext.setShadow(offset: CGSize(width: 0, height: 12), blur: 0, color: UIColor.red.cgColor)
            UIColor.green.setFill()
            c.fill(CGRect(x: 40, y: 40, width: 20, height: 20))
        })?.page(at: 0))
        #expect(p.annotations.map(\.bounds) == [CGRect(x: 10, y: 20, width: 30, height: 10)])
        let i = p.thumbnail(of: CGSize(width: 100, height: 100), for: .mediaBox)
        #expect(i.scale == 1)
        #expect(dots(i, 50, 50) == [0, 255, 0, 255])
        #expect(dots(i, 50, 66) == [255, 0, 0, 255])
        #expect(dots(i, 50, 33) == [255, 255, 255, 255])
    }
}
