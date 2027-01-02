@_spi(Modules) import CoreGraphics
import UIKit

// Letters that are selected, on one page or on many.

open nonisolated class PDFSelection: NSObject, NSCopying, @unchecked Sendable {
    private weak var document: PDFDocument?
    private var has: [(page: PDFPage, ranges: [NSRange])] = []
    public var color: UIColor?
    public init(document d: PDFDocument) { document = d }
    init(_ d: PDFDocument?, _ p: PDFPage, _ r: NSRange) { document = d; super.init(); take(p, r) }
    open func copy(with: NSZone? = nil) -> Any { let s = PDFSelection(document, has); s.color = color; return s }
    private init(_ d: PDFDocument?, _ h: [(page: PDFPage, ranges: [NSRange])]) { (document, has) = (d, h) }

    var isEmpty: Bool { has.isEmpty }
    func ranges(on p: PDFPage) -> [NSRange] { has.first { $0.page === p }?.ranges ?? [] }
    /// One more, which grows together with those it touches.
    func take(_ p: PDFPage, _ r: NSRange) {
        guard r.length > 0 else { return }
        let r = p.words.whole(r)
        guard let k = has.firstIndex(where: { $0.page === p }) else {
            let i = document?.index(for: p) ?? 0, at = has.firstIndex { (document?.index(for: $0.page) ?? 0) > i } ?? has.count
            return has.insert((p, [r]), at: at)
        }
        var all: [NSRange] = []
        for q in (has[k].ranges + [r]).sorted(by: { $0.location < $1.location }) { if let l = all.last, NSMaxRange(l) >= q.location { all[all.count - 1] = NSUnionRange(l, q) } else { all.append(q) } }
        has[k].ranges = all
    }
    public var pages: [PDFPage] { has.map(\.page) }
    /// What lies apart isn't parted in it, but for the ends of lines that are in it.
    open var string: String? { let s = has.map { h in h.ranges.map { h.page.words.text.substring(with: $0) }.joined() }.joined(separator: "\n"); return s.hasSuffix("\n") ? String(s.dropLast()) : s }
    open var attributedString: NSAttributedString? {
        guard !has.isEmpty else { return nil }
        let all = NSMutableAttributedString()
        for (i, h) in has.enumerated() { if i > 0 { all.append(NSAttributedString(string: "\n")) }; for r in h.ranges { if let s = h.page.attributedString { all.append(s.attributedSubstring(from: r)) } } }
        if all.string.hasSuffix("\n") { all.deleteCharacters(in: NSRange(location: all.length - 1, length: 1)) }
        return all
    }
    open func bounds(for p: PDFPage) -> CGRect { ranges(on: p).reduce(CGRect.null) { $0.union(p.words.bounds($1)) } }
    open func numberOfTextRanges(on p: PDFPage) -> Int { ranges(on: p).count }
    open func range(at i: Int, on p: PDFPage) -> NSRange { let r = ranges(on: p); return r.indices.contains(i) ? r[i] : NSRange(location: NSNotFound, length: 0) }
    open func selectionsByLine() -> [PDFSelection] { has.flatMap { h in h.ranges.flatMap { h.page.words.parts($0) }.map { PDFSelection(document, h.page, $0) } } }
    open func add(_ s: PDFSelection) { for h in s.has { for r in h.ranges { take(h.page, r) } } }
    open func add(_ s: [PDFSelection]) { s.forEach { add($0) } }
    open func extend(atEnd n: Int) {
        guard n != 0, let k = has.indices.last else { return }
        var r = has[k].ranges.removeLast()
        r.length = max(0, min(has[k].page.numberOfCharacters, NSMaxRange(r) + n) - r.location)
        if r.length > 0 { has[k].ranges.append(r) } else if has[k].ranges.isEmpty { has.remove(at: k) }
    }
    open func extend(atStart n: Int) {
        guard n != 0, !has.isEmpty else { return }
        var r = has[0].ranges.removeFirst()
        let end = NSMaxRange(r), at = min(end, max(0, r.location - n))
        r = NSRange(location: at, length: end - at)
        if r.length > 0 { has[0].ranges.insert(r, at: 0) } else if has[0].ranges.isEmpty { has.remove(at: 0) }
    }
    open func extendForLineBoundaries() { for h in has { for r in h.ranges { for l in h.page.words.lines where NSIntersectionRange(l, r).length > 0 { take(h.page, l) } } } }
    open func draw(for p: PDFPage, active: Bool) { draw(for: p, with: .cropBox, active: active) }
    /// Under the letters, in the context that is drawn into now.
    open func draw(for p: PDFPage, with box: PDFDisplayBox, active: Bool) {
        guard let c = UIGraphicsGetCurrentContext() else { return }
        c.saveGState()
        p.transform(c, for: box)
        draw(for: p, into: c, usual: active ? PDFSelection.active : UIColor(white: 0.5, alpha: 0.3))
        c.restoreGState()
    }
    static let active = UIColor(red: 0, green: 0.48, blue: 1, alpha: 0.2)
    func draw(for p: PDFPage, into c: CGContext, usual: UIColor) {
        c.setFillColor((color ?? usual).cgColor)
        for r in ranges(on: p) { for l in p.words.parts(r) { c.fill(p.words.bounds(l)) } }
    }
    open override var description: String { "<PDFSelection: 0x\(String(UInt(bitPattern: ObjectIdentifier(self).hashValue), radix: 16))> '\(string ?? "")'" }
}
