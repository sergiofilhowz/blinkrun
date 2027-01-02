@_spi(Modules) import CoreGraphics
@_spi(Modules) import UIKit
import QuartzCore

// What of a page is on the screen: the app's own scroll view, and in it the page's picture in pieces, which lie where they belong in the page. A piece
// that hasn't changed stays, so that scrolling only moves what is there.

final class WKScrollView: UIScrollView {
    weak var web: WKWebView?
    override var zoomed: UIView? { web?.content }
    override var contentOffset: CGPoint { didSet { if contentOffset != oldValue { web?.looksElsewhere() } } }
    override var part: AskedPart? { AskedPart(.webView) }
    override func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { super.gestureRecognizerShouldBegin(g) && (web?.content.fingers.lets(g, in: self, 0) ?? true) }
    override func adjustedContentInsetDidChange() { super.adjustedContentInsetDidChange(); web?.setNeedsLayout() }
    /// What the app itself has said of the room around the page is left alone.
    var isSet = false
    override var contentInsetAdjustmentBehavior: ContentInsetAdjustmentBehavior { didSet { isSet = true; web?.measures() } }
    func adjusts(_ b: ContentInsetAdjustmentBehavior) { let was = isSet; contentInsetAdjustmentBehavior = b; isSet = was }
}

/// A part of the page that scrolls by itself. The page's picture has what is in it, this has the bars and the ways of the fingers.
final class WKPartView: UIScrollView {
    unowned let web: WKWebView
    let number: UInt32
    private var low = CGPoint.zero, at = CGPoint.zero, goes = (x: false, y: false), isTold = false
    init(_ w: WKWebView, _ n: UInt32) {
        (web, number) = (w, n)
        super.init(frame: .zero)
        contentInsetAdjustmentBehavior = .never
        scrollsToTop = false
    }
    required init?(coder: NSCoder) { unready() }
    override var contentOffset: CGPoint { didSet { if contentOffset != oldValue, !isTold { web.tells(.scrollsPart) { n in n.word(number); n.long(goes.x ? contentOffset.x + low.x : at.x); n.long(goes.y ? contentOffset.y + low.y : at.y) } } } }
    override func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { super.gestureRecognizerShouldBegin(g) && web.content.fingers.lets(g, in: self, number) }
    /// Where it is in the page, and how far it has gone by then
    func takes(_ marks: UInt8, _ r: inout Reader) -> (CGRect, CGPoint) {
        let box = r.rect()
        (at, low) = (r.point(), r.point())
        let high = r.point()
        goes = (marks & 1 != 0, marks & 2 != 0)
        let size = CGSize(width: box.width + (goes.x ? high.x - low.x : 0), height: box.height + (goes.y ? high.y - low.y : 0)), offset = CGPoint(x: goes.x ? at.x - low.x : 0, y: goes.y ? at.y - low.y : 0)
        isTold = true
        if size != contentSize { contentSize = size }
        if marks & 4 != 0, offset != contentOffset { contentOffset = offset }
        isTold = false
        return (box, offset)
    }
}

/// Tells the page of all fingers on it for as long as they are there, whatever else comes of them.
final class PageFingers: UIGestureRecognizer {
    init() { super.init(target: nil, action: nil); cancelsTouchesInView = false; delaysTouchesEnded = false }
    override func canPrevent(_ other: UIGestureRecognizer) -> Bool { false }
    override func canBePrevented(by other: UIGestureRecognizer) -> Bool { false }
    private var all: [UITouch] = [], isQuiet = false
    private var web: WKWebView? { (view as? WKContentView)?.web }
    private func tells(_ kind: UInt8) {
        guard let web else { return }
        web.tells(.touches) { n in
            n.byte(kind)
            n.word(UInt32(all.count))
            for p in all.map({ $0.location(in: view) }) { n.long(p.x); n.long(p.y) }
        }
    }
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        if all.isEmpty {
            (said, isQuiet) = ([:], web?.isCoasting ?? false)
            (view as? WKContentView)?.holds.begins(touches.first?.location(in: nil) ?? .zero)
        }
        all += touches.sorted { $0.timestamp < $1.timestamp }
        web?.givesPasteboard()
        tells(0)
    }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) { tells(1) }
    /// The finger that stops a page on its way means nothing in it.
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) { leave(touches, isQuiet ? 3 : 2) }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) { leave(touches, 3) }
    /// As if somebody had tapped there
    func taps(_ p: CGPoint) { for kind in [0, 2] as [UInt8] { web?.tells(.touches) { n in n.byte(kind); n.word(1); n.long(p.x); n.long(p.y) } } }
    /// Something of the app's has them from here on.
    func drops() { if !all.isEmpty { tells(3); all = [] } }
    private func leave(_ touches: Set<UITouch>, _ kind: UInt8) {
        guard !all.isEmpty else { return }
        tells(kind)
        all.removeAll { touches.contains($0) }
        if kind == 2, all.isEmpty, let t = touches.first { (view as? WKContentView)?.holds.left(t) }
    }

    // MARK: Whose they are

    private struct Said { var may = true, isOpen = true, parts: Set<UInt32> = [] }
    private var said: [Bool: Said] = [:]
    /// Whether a scroll view of the page may begin with them: `touch-action` and who listens to them have a word in it. 0: that around the page.
    func lets(_ g: UIGestureRecognizer, in s: UIScrollView, _ number: UInt32) -> Bool {
        let isPair = g === s.pinchGestureRecognizer
        guard isPair || g === s.panGestureRecognizer, !all.isEmpty, let web else { return true }
        let now: Said
        if let known = said[isPair] { now = known } else {
            tells(1)
            let by = (g as? UIPanGestureRecognizer)?.whole ?? .zero, n = Pages.number()
            var o = Note(.pans, web.id)
            o.zoom = web.pageZoom
            o.word(n); o.flag(isPair); o.long(-by.x); o.long(-by.y)
            // One that stands still keeps nobody from going on.
            if var r = Pages.ask(o, n, within: 0.5) { now = Said(may: r.flag(), isOpen: r.flag(), parts: Set((0 ..< r.word()).map { _ in r.word() })) } else { now = Said(parts: [number]) }
            said[isPair] = now
        }
        return now.may && (number == 0 ? now.isOpen : now.parts.contains(number))
    }
}

/// The page itself, as large as its content is in px of CSS; the scroll view makes it larger.
final class WKContentView: UIView, WrittenElsewhere {
    unowned let web: WKWebView
    private var tiles: [UInt32: CALayer] = [:]
    /// Under the bars of what scrolls in the page
    private let picture = CALayer()
    /// The element that has the keys, if it takes letters
    var field: Field?
    init(_ w: WKWebView) { web = w; super.init(frame: .zero); isMultipleTouchEnabled = true; layer.anchorPoint = .zero; layer.addSublayer(picture); addGestureRecognizer(fingers); _ = holds }
    required init?(coder: NSCoder) { unready() }

    /// New pieces and those that are no more; what both sides call them is their number with the painter.
    func takes(_ r: inout Reader) -> UIColor {
        let scale = r.real() / r.zoom, base = UIColor(red: r.real() / 255, green: r.real() / 255, blue: r.real() / 255, alpha: r.real() / 255)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for _ in 0 ..< r.word() { tiles.removeValue(forKey: r.word())?.removeFromSuperlayer() }
        for _ in 0 ..< r.word() {
            let id = r.word(), left = Double(r.word()), top = Double(r.word()), width = Int(r.word()), height = Int(r.word()), l = CALayer()
            l.contents = CGImage(painted: id, width: width, height: height)
            l.frame = CGRect(x: left / scale, y: top / scale, width: Double(width) / scale, height: Double(height) / scale)
            picture.addSublayer(l)
            tiles[id] = l
        }
        CATransaction.commit()
        return base
    }

    /// What was heard last stays for as long as the page stands still.
    private var heard: [PagePiece] = []
    override var accessibilityElements: [Any]? {
        get { if let all = web.recites() { heard = all }; return heard } set {}
    }
    override var part: AskedPart? { AskedPart(.webView) }

    let fingers = PageFingers()
    private(set) lazy var holds = PageHolds(self)
    override func canPerformAction(_ a: Selector, withSender s: Any?) -> Bool { UIResponder.edits.contains(a.name) ? web.canPerformAction(a, withSender: s) : super.canPerformAction(a, withSender: s) }
    override func copy(_ sender: Any?) { web.copy(sender) }
    override func select(_ sender: Any?) { web.select(sender) }
    override func cut(_ sender: Any?) { web.cut(sender) }
    override func paste(_ sender: Any?) { web.paste(sender) }
    override func selectAll(_ sender: Any?) { web.selectAll(sender) }
    /// The parts that scroll by themselves
    private(set) var parts: [UInt32: WKPartView] = [:]
    func takesParts(_ r: inout Reader) {
        var all: [UInt32: WKPartView] = [:], places: [UInt32: (CGRect, CGPoint)] = [:], around: [(WKPartView, UInt32)] = []
        for _ in 0 ..< r.word() {
            let id = r.word(), outer = r.word(), marks = r.byte(), p = parts.removeValue(forKey: id) ?? WKPartView(web, id)
            all[id] = p
            around.append((p, outer))
            places[id] = p.takes(marks, &r)
        }
        for p in parts.values { p.removeFromSuperview() }
        parts = all
        for (p, outer) in around {
            guard var place = places[p.number]?.0 else { continue }
            if let (box, at) = places[outer] { place = place.offsetBy(dx: at.x - box.minX, dy: at.y - box.minY) }
            let here: UIView = all[outer] ?? self
            if p.superview !== here { here.addSubview(p) }
            if p.frame != place { p.frame = place }
        }
    }

    // MARK: Letters

    struct Field { var kind = "", mode = "", enter = "", capitals = "", corrects = true }
    override var canBecomeFirstResponder: Bool { field != nil }
    override func resignFirstResponder() -> Bool {
        guard super.resignFirstResponder() else { return false }
        if field != nil { field = nil; web.tells(.focuses) { _ in } }
        holds.closes()
        holds.shows()
        return true
    }
    var hasText: Bool { holds.now.hasText }
    var before: String { holds.now.before }
    /// Letters of a US keyboard are keys to a page as well; others, and words that are guessed, are only put in.
    func insertText(_ text: String) { if text == "\n" { web.presses("Enter") } else if text.utf8.count == 1, text.first!.asciiValue! > 31 { web.presses(text == " " ? "Space" : text) } else { web.tells(.types) { $0.text(text) } } }
    func deleteBackward() { web.presses("Backspace") }
    var isSecureTextEntry: Bool { get { field?.kind == "password" } set {} }
    var autocorrectionType: UITextAutocorrectionType { get { field?.corrects == false ? .no : .default } set {} }
    var autocapitalizationType: UITextAutocapitalizationType {
        get { switch field?.capitals { case "none", "off": .none; case "words": .words; case "characters": .allCharacters; default: ["email", "url", "password"].contains(field?.kind) ? .none : .sentences } } set {}
    }
    var keyboardType: UIKeyboardType {
        get {
            switch field?.mode {
            case "numeric": .numberPad
            case "decimal": .decimalPad
            case "tel": .phonePad
            case "email": .emailAddress
            case "url": .URL
            case "search": .webSearch
            default: switch field?.kind { case "email": .emailAddress; case "tel": .phonePad; case "url": .URL; case "number": .numbersAndPunctuation; default: .default }
            }
        } set {}
    }
    var returnKeyType: UIReturnKeyType {
        get { switch field?.enter { case "go": .go; case "done": .done; case "next": .next; case "search": .search; case "send": .send; default: field?.kind == "search" ? .search : field?.kind == "textarea" ? .default : .go } } set {}
    }
    /// The phone's own bar over the keys of a page: to the field before, to the next one, and away.
    private lazy var bar: UIToolbar = {
        let b = UIToolbar(frame: CGRect(x: 0, y: 0, width: web.bounds.width, height: 44))
        func step(_ symbol: String, _ name: String, _ key: String) -> UIBarButtonItem {
            let i = UIBarButtonItem(image: UIImage(systemName: symbol), primaryAction: UIAction { [weak self] _ in self?.web.presses(key) })
            i.accessibilityLabel = name
            return i
        }
        b.items = [step("chevron.up", "Previous", "Shift+Tab"), step("chevron.down", "Next", "Tab"), .flexibleSpace(), UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in _ = self?.resignFirstResponder() })]
        return b
    }()
    override var inputAccessoryView: UIView? { field == nil ? nil : bar }

    /// Another element has the focus. A page that takes it by itself gets no keys: it was no finger that wanted them.
    func focuses(_ r: inout Reader) {
        let byFinger = r.flag()
        guard r.flag() else { field = nil; if isFirstResponder { _ = super.resignFirstResponder() }; return holds.shows() }
        defer { holds.shows() }
        var f = Field()
        (f.kind, f.mode, f.enter, f.capitals, f.corrects) = (r.text(), r.text(), r.text(), r.text(), r.flag())
        let same = field?.kind == f.kind && field?.mode == f.mode
        field = f
        let font = CGFloat(r.real()), place = r.flag() ? (r.rect(), r.rect()) : nil
        if isFirstResponder { if !same { reloadInputViews() } } else if byFinger || web.keyboardComesByItself { becomeFirstResponder() }
        if isFirstResponder, let place { web.goes(toField: place.0, caret: place.1, font) }
    }
}
