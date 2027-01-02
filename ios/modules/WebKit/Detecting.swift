import UIKit

// Links that an app wants where a page has text only (`dataDetectorTypes`): what stands in a block is looked through once the page is there, and what is found becomes an `a` of WebKit's making.

extension WKWebView {
    private static let links = WKContentWorld.world(name: "blinkrun's links")
    /// The texts of a document and of the frames in it, each of what stands in one block and isn't a link yet, and how many frames are another site's
    private static let gathers = """
        globalThis.blocks = []
        let strange = 0
        const goes = page => {
          const way = page.createTreeWalker(page, 5, n => n.nodeType == 3 ? 1 : n.matches('a[href], script, style, noscript, textarea, select, button, iframe') ? 2 : 1)
          let parts = [], last, text = ''
          const ends = () => { if (text.trim()) blocks.push({ text, parts }); parts = []; text = '' }
          while (way.nextNode()) {
            const n = way.currentNode
            if (n.nodeType == 1) { if (n.tagName == 'BR') ends(); continue }
            if (!n.parentElement?.checkVisibility()) continue
            let block = n.parentElement
            while (block.parentElement && /^(inline|contents)/.test(page.defaultView.getComputedStyle(block).display)) block = block.parentElement
            if (block != last) ends()
            last = block
            parts.push([n, text.length])
            text += n.data
          }
          ends()
          for (const f of page.querySelectorAll('iframe')) f.contentDocument ? goes(f.contentDocument) : strange++
        }
        goes(document)
        return [strange, ...blocks.map(b => b.text)]
        """
    /// `found`: of which text, from where to where, the address and what kind it is; the last ones first, so that the places of the others stay.
    private static let makes = """
        for (const [i, from, to, href, kind] of found) {
          const parts = blocks[i].parts.filter(([n, at]) => at < to && at + n.data.length > from)
          for (const [n, at] of parts.reverse()) {
            if (!n.isConnected) continue
            const end = Math.min(to - at, n.data.length), start = Math.max(from - at, 0), a = n.ownerDocument.createElement('a')
            if (end < n.data.length) n.splitText(end)
            const word = start ? n.splitText(start) : n
            a.href = href
            a.dir = 'ltr'
            a.setAttribute('x-apple-data-detectors', 'true')
            a.setAttribute('x-apple-data-detectors-type', kind)
            a.setAttribute('x-apple-data-detectors-result', '0')
            word.replaceWith(a)
            a.append(word)
          }
        }
        """

    /// The kinds that nobody finds yet, by the names that an app gives them
    private static let unknown: [(WKDataDetectorTypes, String)] = [(.address, "address"), (.calendarEvent, "calendarEvent"), (.trackingNumber, "trackingNumber"), (.flightNumber, "flightNumber")]
    /// What is a link, a mail address or a telephone number in the page's text becomes a link. Who wants other kinds is told once that they stay text.
    func detects() {
        let t = configuration.dataDetectorTypes
        for (one, name) in Self.unknown where t.contains(one) { _noted("finding a text's `\(name)` in a web page (`dataDetectorTypes`), which stays text") }
        let kinds: UInt64 = (t.contains(.link) ? 32 : 0) | (t.contains(.phoneNumber) ? 2048 : 0)
        guard kinds != 0, let finder = try? NSDataDetector(types: kinds) else { return }
        callAsyncJavaScript(Self.gathers, in: nil, in: Self.links) { [weak self] r in
            guard let self, case .success(let some as [Any]) = r, let strange = some.first as? NSNumber else { return _noted("links of a page's text weren't made, since no script may run there (`dataDetectorTypes`)") }
            if strange.intValue > 0 { _noted("links of a text in a frame of another site (`dataDetectorTypes`), which stays text") }
            let all = some.dropFirst().compactMap { $0 as? String }
            var found: [[Any]] = []
            for (i, s) in all.enumerated() {
                for m in finder.matches(in: s, range: NSRange(location: 0, length: s.utf16.count)).reversed() {
                    let to = m.phoneNumber.map { "tel:" + $0.filter { $0.isNumber || $0 == "+" } } ?? m.url?.absoluteString ?? ""
                    if !to.isEmpty { found.append([i, m.range.location, NSMaxRange(m.range), to, m.phoneNumber == nil ? "link" : "telephone"]) }
                }
            }
            if !found.isEmpty { callAsyncJavaScript(Self.makes, arguments: ["found": found], in: nil, in: Self.links) { _ in } }
        }
    }
}
