import UIKit

// A page as a PDF: its picture, with the words laid over it without ink, so that they are found and copied. WebKit writes letters and lines instead.

extension WKWebView {
    /// What a PDF may be high at most: 200 inches
    private static let highest: CGFloat = 14400
    /// Each piece of text that stands in one line: where it is in the page, and what it says
    private static let lines = """
        const out = [], range = document.createRange(), walk = node => {
          if (node.nodeType != 3) { for (const child of (node.shadowRoot ?? node).childNodes) walk(child); return }
          if (!node.parentElement?.checkVisibility({ visibilityProperty: true })) return
          let line
          for (const word of node.data.matchAll(/\\S+/g)) {
            range.setStart(node, word.index)
            range.setEnd(node, word.index + word[0].length)
            const box = range.getBoundingClientRect()
            if (!box.width) continue
            if (line && Math.abs(line[1] - box.y) < 1) { line[4] += ' ' + word[0]; line[2] = box.right - line[0] } else out.push(line = [box.x, box.y, box.width, box.height, word[0]])
          }
        }
        if (document.body) walk(document.body)
        for (const line of out) { line[0] += scrollX; line[1] += scrollY }
        return out
        """
    func paper(_ c: WKPDFConfiguration) async throws -> Data {
        let words = try await callAsyncJavaScript(Self.lines, contentWorld: .world(name: "blinkrun's paper")) as? [[Any]] ?? []
        measures()
        let whole = c.rect ?? CGRect(origin: .zero, size: content.bounds.size)
        guard whole.width >= 1, whole.height >= 1 else { throw WKError(.unknown, "An unknown error occurred") }
        // Two dots for each point, and no picture that is too large to keep
        var pictures: [(CGRect, CGImage)] = []
        for y in stride(from: whole.minY, to: whole.maxY, by: 1200) {
            let part = CGRect(x: whole.minX, y: y, width: whole.width, height: min(1200, whole.maxY - y))
            pictures.append((part, await withCheckedContinuation { k in snaps(part, 2, opaque: !c.allowTransparentBackground) { k.resume(returning: $0) } }))
        }
        return UIGraphicsPDFRenderer(bounds: whole).pdfData { to in
            for top in stride(from: whole.minY, to: whole.maxY, by: Self.highest) {
                let sheet = CGRect(x: whole.minX, y: top, width: whole.width, height: min(Self.highest, whole.maxY - top)), ctx = to.cgContext
                to.beginPage(withBounds: sheet, pageInfo: [:])
                for (part, picture) in pictures where part.intersects(sheet) { UIImage(cgImage: picture).draw(in: part) }
                for w in words {
                    let n = w.prefix(4).map { ($0 as? Double ?? 0) * pageZoom }, box = CGRect(x: n[0], y: n[1], width: n[2], height: n[3])
                    if sheet.contains(CGPoint(x: box.minX, y: box.midY)) { ctx.lays(w[4] as? String ?? "", box) }
                }
            }
        }
    }
}

extension CGContext {
    /// Words without ink
    fileprivate func lays(_ text: String, _ box: CGRect) {
        let font = UIFont.systemFont(ofSize: max(1, box.height * 0.8)), wide = (text as NSString).size(withAttributes: [.font: font]).width
        saveGState()
        translateBy(x: box.minX, y: box.minY)
        scaleBy(x: wide > 0 ? box.width / wide : 1, y: 1)
        (text as NSString).draw(at: .zero, withAttributes: [.font: font, .foregroundColor: UIColor.clear])
        restoreGState()
    }
}

/// A page on sheets of paper. It is laid out for them whenever somebody asks how many there are or draws one, and is as it was afterwards.
final class PageOnPaper: UIViewPrintFormatter {
    private struct Sheets {
        let room: CGSize, first: Int
        /// Px of the page for each point, where each sheet begins in them and the last one ends
        let scale: CGFloat, cuts: [CGFloat], words: [(box: CGRect, text: String)], pictures: [CGImage]
    }
    /// The last ones that were asked for, for as long as nobody can have changed the page
    private var last: Sheets?
    /// All sheets have the room that the smallest has: the space over the first line is there once.
    private var room: CGSize { let a = rectForPage(at: startPage), b = rectForPage(at: startPage + 1); return CGSize(width: min(a.width, b.width), height: min(a.height, b.height)) }
    private func sheets(with i: Int? = nil) -> Sheets? {
        let room = room
        guard room.width >= 1, room.height >= 1, let web = view as? WKWebView else { return nil }
        if let last, last.room == room, i == nil || last.pictures.indices.contains(i! - last.first) { return last }
        guard var r = web.onPaper(room, from: i ?? 0, i == nil ? 0 : 4) else { return nil }
        let scale = r.real(), cuts = (0 ..< r.word()).map { _ in CGFloat(r.real()) }, words = (0 ..< r.word()).map { _ in (r.rect(), r.text()) }
        last = Sheets(room: room, first: i ?? 0, scale: scale, cuts: cuts, words: words, pictures: (0 ..< r.word()).map { _ in CGImage(painted: r.word(), width: Int(r.word()), height: Int(r.word())) })
        DispatchQueue.main.async { [weak self] in self?.last = nil }
        return last
    }
    override var pageCount: Int { sheets().map { $0.cuts.count - 1 } ?? 0 }
    override func draw(in r: CGRect, forPageAt i: Int) {
        let n = i - startPage
        guard n >= 0, let s = sheets(with: n), s.pictures.indices.contains(n - s.first), let c = UIGraphicsGetCurrentContext() else { return }
        let from = s.cuts[n], to = s.cuts[n + 1]
        UIImage(cgImage: s.pictures[n - s.first]).draw(in: CGRect(x: r.minX, y: r.minY, width: s.room.width, height: (to - from) / s.scale))
        for w in s.words where w.box.midY >= from && w.box.midY < to { c.lays(w.text, CGRect(x: r.minX + w.box.minX / s.scale, y: r.minY + (w.box.minY - from) / s.scale, width: w.box.width / s.scale, height: w.box.height / s.scale)) }
    }
}
extension WKWebView {
    fileprivate func onPaper(_ room: CGSize, from i: Int, _ count: Int) -> Reader? {
        opens()
        measures()
        let number = Pages.number()
        var n = Note(.prints, id)
        n.word(number)
        n.real(room.width)
        n.real(room.height)
        n.flag(configuration.preferences.shouldPrintBackgrounds)
        n.word(UInt32(i))
        n.word(UInt32(count))
        n.real(2)
        return Pages.ask(n, number, within: 20)
    }
}
