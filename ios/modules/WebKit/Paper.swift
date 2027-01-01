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
                ctx.setTextDrawingMode(.invisible)
                for w in words {
                    let n = w.prefix(4).map { ($0 as? Double ?? 0) * pageZoom }, text = w[4] as? String ?? ""
                    guard sheet.contains(CGPoint(x: n[0], y: n[1] + n[3] / 2)) else { continue }
                    let font = UIFont.systemFont(ofSize: max(1, n[3] * 0.8)), wide = (text as NSString).size(withAttributes: [.font: font]).width
                    ctx.saveGState()
                    ctx.translateBy(x: n[0], y: n[1])
                    ctx.scaleBy(x: wide > 0 ? n[2] / wide : 1, y: 1)
                    (text as NSString).draw(at: .zero, withAttributes: [.font: font])
                    ctx.restoreGState()
                }
            }
        }
    }
}
