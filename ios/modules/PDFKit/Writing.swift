@_spi(Modules) import CoreGraphics
import UIKit

// A document as a file again: what nobody touched goes over as it was, with all that it leads to.

nonisolated final class PDFWriter {
    private let binder = PDFBinder(), doc: PDFDocument, options: [String: Any]
    var out: PDFOutput { binder.out }
    /// Things that lead to each other, until all of them are known.
    var chain: [Int: [String: PDFThing]] = [:]
    private var numbers: [ObjectIdentifier: Int] = [:]
    init(_ d: PDFDocument, _ o: [String: Any]) { (doc, options) = (d, o) }
    func number(_ p: PDFPage) -> Int? { numbers[ObjectIdentifier(p)] }
    func drawing(_ r: CGRect, _ body: (CGContext) -> Void) -> (text: [UInt8], needs: PDFThing) { binder.drawing(r, body) }
    func number(_ a: PDFAnnotation) -> Int? { numbers[ObjectIdentifier(a)] }

    func data() -> Data {
        out.lock(options)
        let flat = (options["PDFDocumentWriteBurnInAnnotations"] as? NSNumber)?.boolValue == true, root = out.number(), tree = out.number()
        let all = doc.leaves.map { (page: $0.page, dict: $0.dict, file: $0.page == nil ? doc.file : $0.page!.file, id: out.number()) }
        var ids: [ObjectIdentifier: Int] = [:]
        for f in all.compactMap(\.file) + (doc.file.map { [$0] } ?? []) where ids.isEmpty || ids[ObjectIdentifier(f)] == nil { ids[ObjectIdentifier(f)] = 1; for (_, n) in f.leaves { out.keep(n, of: f, as: 0) } }
        for p in all {
            if let f = p.file, let d = p.page == nil ? p.dict : p.page!.first, let n = f.leaves.first(where: { $0.0 === d })?.1 { out.keep(n, of: f, as: p.id) }
            guard let page = p.page else { continue }
            numbers[ObjectIdentifier(page)] = p.id
            // A note opens as a room beside it.
            for a in page.notes ?? [] where a.type == "Text" && a.popup == nil && a.id == nil {
                let b = a.bounds, p = PDFAnnotation(bounds: CGRect(x: b.maxX + 4, y: b.maxY + 4, width: 72, height: 36), forType: .popup, withProperties: nil)
                (p.color, p.modificationDate, p.note, a.popup) = (a.color, a.modificationDate, a, p)
                page.notes!.insert(p, at: page.notes!.firstIndex { $0 === a }! + 1)
            }
            for a in page.notes ?? [] { let n = out.number(); numbers[ObjectIdentifier(a)] = n; if let i = a.id, let f = p.file { out.keep(i, of: f, as: n) } }
        }
        for p in all {
            var d = p.file.map { out.copy(PDFDict(p.dict.all.filter { $0.key != "Parent" && (p.page?.notes == nil || $0.key != "Annots") }), from: $0) } ?? p.dict.all
            d["Parent"] = .ref(tree, 0)
            if let page = p.page {
                // Whoever makes a kind of its own draws more on it than the file has.
                if page.picture != nil || flat || type(of: page) != PDFPage.self {
                    let (text, needs) = binder.drawing(page.bounds(for: .mediaBox)) { c in
                        if type(of: page) != PDFPage.self { let was = page.displaysAnnotations; page.displaysAnnotations = flat; c.concatenate(page.transform(for: .mediaBox).inverted()); page.draw(with: .mediaBox, to: c); page.displaysAnnotations = was }
                        else { page.content(c); if flat { for a in page.annotations where a.shouldDisplay { a.draw(with: .mediaBox, in: c) } } }
                    }
                    (d["Contents"], d["Resources"]) = (out.put([:], text), needs)
                    if flat { d["Annots"] = nil }
                }
                if let notes = page.notes, !flat {
                    d["Annots"] = notes.isEmpty ? nil : .list(PDFList(notes.map { a in let n = number(a)!; out.put(.dict(PDFDict(a.say(self, p.id, p.file))), as: n); return .ref(n, 0) }))
                }
            }
            if d["Resources"] == nil { d["Resources"] = .dict(PDFDict()) }
            out.put(.dict(PDFDict(d)), as: p.id)
        }
        out.put(.dict(PDFDict(["Type": .name("Pages"), "Count": .whole(all.count), "Kids": .list(PDFList(all.map { .ref($0.id, 0) }))])), as: tree)
        var top: [String: PDFThing] = [:]
        if let f = doc.file, let r = f.root { top = out.copy(PDFDict(r.all.filter { $0.key != "Pages" && ($0.key != "Outlines" || !doc.hasOwnOutline) }), from: f) }
        (top["Type"], top["Pages"]) = (.name("Catalog"), .ref(tree, 0))
        if doc.hasOwnOutline, let o = doc.outlineRoot {
            top["Outlines"] = .ref(o.say(self), 0)
            for (n, d) in chain.sorted(by: { $0.key < $1.key }) { out.put(.dict(PDFDict(d)), as: n) }
        }
        fields(all.flatMap { $0.page?.notes ?? [] }, &top)
        out.put(.dict(PDFDict(top)), as: root)
        return binder.end(root: .ref(root, 0), info: out.put(.dict(PDFDict(about()))))
    }
    /// Fields that were added to a page are in the document's list of them too.
    private func fields(_ notes: [PDFAnnotation], _ top: inout [String: PDFThing]) {
        let new = notes.filter { $0.id == nil && $0.type == "Widget" }.compactMap(number)
        guard !new.isEmpty else { return }
        let f = doc.file?.root?.dict("AcroForm")
        var d = f.flatMap { f in doc.file.map { out.copy(f, from: $0) } } ?? ["DA": .words("/Helv 0 Tf 0 g "), "DR": .dict(PDFDict(["Font": .dict(PDFDict(["Helv": .dict(PDFDict(["Type": .name("Font"), "Subtype": .name("Type1"), "BaseFont": .name("Helvetica"), "Encoding": .name("WinAnsiEncoding")]))]))]))]
        d["Fields"] = .list(PDFList((d["Fields"]?.list?.items ?? f?.list("Fields").map { _ in [] } ?? []) + new.map { .ref($0, 0) }))
        top["AcroForm"] = .dict(PDFDict(d))
    }
    private func about() -> [String: PDFThing] {
        var d: [String: PDFThing] = [:]
        for (k, v) in doc.documentAttributes ?? [:] {
            let k = "\(k)"
            switch v { case let t as Date: d[k] = PDFFile.date(t); case let l as [String]: d[k] = .words(l.joined(separator: ", ")); case let s as String: d[k] = .words(s); default: d[k] = .words("\(v)") }
        }
        d["Producer"] = .words(PDFOutput.maker)
        let now = PDFFile.date(Date())
        d["ModDate"] = now
        if d["CreationDate"] == nil { d["CreationDate"] = now }
        return d
    }
}
