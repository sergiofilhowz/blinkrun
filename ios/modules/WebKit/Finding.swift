@_spi(Modules) import UIKit

// Words that the phone's own bar finds in a page: the page says where all of them stand, and here they are marked over its picture.

@MainActor final class PageFinds: NSObject, UITextSearching, UIFindInteractionDelegate {
    typealias DocumentIdentifier = AnyHashable?
    private final class Spot: UITextPosition { let number: Int; init(_ n: Int) { number = n } }
    /// One of them, by its number
    private final class Found: UITextRange {
        let number: Int
        init(_ n: Int) { number = n }
        override var start: UITextPosition { Spot(number) }
        override var end: UITextPosition { Spot(number + 1) }
        override var isEmpty: Bool { false }
    }
    private unowned let web: WKWebView
    private var search: UInt32 = 0, next = 0, boxes: [[CGRect]] = [], styles: [Int: UITextSearchFoundTextStyle] = [:], gives: UITextSearchAggregator<AnyHashable?>?
    private let cover = FoundCover()
    init(_ w: WKWebView) { web = w; super.init() }

    func findInteraction(_ i: UIFindInteraction, sessionFor v: UIView) -> UIFindSession? { UITextSearchingFindSession(searchableObject: self) }
    func findInteraction(_ i: UIFindInteraction, didEnd s: UIFindSession) { seeks("", 0) }
    /// Another page is there: what was found was in the one before.
    func ends() {
        web.findInteraction?.dismissFindNavigator()
        guard let g = gives else { return }
        seeks("", 0)
        g.invalidate()
    }

    private func seeks(_ q: String, _ marks: UInt8) {
        search += 1
        (gives, boxes, styles) = (nil, [], [:])
        draws()
        web.tells(.seeks) { n in n.word(search); n.text(q); n.byte(marks) }
    }
    func performTextSearch(queryString q: String, options o: UITextSearchOptions, resultAggregator a: UITextSearchAggregator<AnyHashable?>) {
        seeks(q, (o.stringCompareOptions.contains(.caseInsensitive) ? 0 : 1) | (o.wordMatchMethod == .startsWith ? 2 : o.wordMatchMethod == .fullWord ? 4 : 0))
        gives = a
    }
    /// Where they stand, the first time for this search or after the page has changed
    func hears(_ r: inout Reader) {
        let number = r.word(), first = Int(r.word())
        var all: [[CGRect]] = []
        for _ in 0 ..< r.word() {
            var one: [CGRect] = []
            for _ in 0 ..< r.word() { one.append(CGRect(x: r.long(), y: r.long(), width: r.long(), height: r.long())) }
            all.append(one)
        }
        let shown = Int(r.word()), isNew = boxes.isEmpty && styles.isEmpty
        guard number == search, let gives else { return }
        (boxes, next) = (all, first)
        if isNew {
            for i in all.indices { gives.foundRange(Found(i), searchString: "", document: nil) }
            gives.finishedSearching()
        }
        draws()
        if shown > 0 { clears(shown - 1) }
    }
    /// Where the bar and the keys are it can't be read.
    private func clears(_ i: Int) {
        guard i < boxes.count, let box = boxes[i].first else { return }
        let s = web.scroll, k = s.zoomScale, i = s.adjustedContentInset, r = CGRect(x: box.minX * k, y: box.minY * k, width: box.width * k, height: box.height * k)
        let seen = s.bounds.inset(by: i)
        guard r.maxY > seen.maxY || r.minY < seen.minY, seen.height > r.height else { return }
        s.setContentOffset(CGPoint(x: s.contentOffset.x, y: max(-i.top, min(r.midY - seen.height / 2 - i.top, s.contentSize.height + i.bottom - s.bounds.height))), animated: false)
    }

    /// What is chosen in the page, as far as it matters to whoever goes from there
    var selectedTextRange: UITextRange? { Found(next) }
    func compare(_ a: UITextRange, toRange b: UITextRange, document: AnyHashable??) -> ComparisonResult {
        guard let a = a as? Found, let b = b as? Found else { return .orderedSame }
        return a.number < b.number ? .orderedAscending : a.number > b.number ? .orderedDescending : .orderedSame
    }
    func decorate(foundTextRange r: UITextRange, document: AnyHashable??, usingStyle s: UITextSearchFoundTextStyle) {
        guard let r = r as? Found else { return }
        styles[r.number] = s == .normal ? nil : s
        draws()
    }
    func clearAllDecoratedFoundText() { styles = [:]; draws() }
    func scrollRangeToVisible(_ r: UITextRange, inDocument: AnyHashable??) { if let r = r as? Found { web.tells(.showsFound) { $0.word(UInt32(r.number)) } } }

    private func draws() {
        guard !styles.isEmpty else { return cover.removeFromSuperview() }
        let page = web.content
        if cover.superview !== page { page.addSubview(cover) }
        cover.frame = page.bounds
        cover.shows(boxes, styles)
    }
}

/// All of the page is darker but for what was found; the one that one is at is yellow. What it looks like isn't measured yet.
final class FoundCover: UIView {
    private let shade = CAShapeLayer(), mark = CAShapeLayer()
    init() {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        (shade.fillRule, shade.fillColor) = (.evenOdd, UIColor.black.withAlphaComponent(0.25).cgColor)
        (mark.fillColor, mark.compositingFilter) = (UIColor.systemYellow.cgColor, "multiplyBlendMode")
        layer.addSublayer(shade)
        layer.addSublayer(mark)
    }
    required init?(coder: NSCoder) { unready() }
    func shows(_ boxes: [[CGRect]], _ styles: [Int: UITextSearchFoundTextStyle]) {
        let all = CGMutablePath(), one = CGMutablePath()
        all.addRect(bounds)
        for (i, s) in styles where i < boxes.count {
            for b in boxes[i] {
                let r = b.insetBy(dx: -2, dy: -1)
                all.addRoundedRect(in: r, cornerWidth: 3, cornerHeight: 3)
                if s == .highlighted { one.addRoundedRect(in: r, cornerWidth: 3, cornerHeight: 3) }
            }
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        (shade.path, mark.path) = (all, one)
        CATransaction.commit()
    }
}
