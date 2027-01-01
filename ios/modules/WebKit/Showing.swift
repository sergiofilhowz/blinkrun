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
    override func adjustedContentInsetDidChange() { super.adjustedContentInsetDidChange(); web?.measures() }
    /// What the app itself has said of the room around the page is left alone.
    var isSet = false
    override var contentInsetAdjustmentBehavior: ContentInsetAdjustmentBehavior { didSet { isSet = true; web?.measures() } }
}

/// The page itself, as large as its content is in px of CSS; the scroll view makes it larger.
final class WKContentView: UIView, UIKeyInput {
    unowned let web: WKWebView
    private var tiles: [UInt32: CALayer] = [:]
    /// The element that has the keys, if it takes letters
    var field: Field?
    init(_ w: WKWebView) { web = w; super.init(frame: .zero); isMultipleTouchEnabled = true; layer.anchorPoint = .zero }
    required init?(coder: NSCoder) { unready() }

    /// New pieces and those that are no more; what both sides call them is their number with the painter.
    func takes(_ r: inout Reader) -> UIColor {
        let scale = r.real(), base = UIColor(red: r.real() / 255, green: r.real() / 255, blue: r.real() / 255, alpha: r.real() / 255)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for _ in 0 ..< r.word() { tiles.removeValue(forKey: r.word())?.removeFromSuperlayer() }
        for _ in 0 ..< r.word() {
            let id = r.word(), left = Double(r.word()), top = Double(r.word()), width = Int(r.word()), height = Int(r.word()), l = CALayer()
            l.contents = CGImage(painted: id, width: width, height: height)
            l.frame = CGRect(x: left / scale, y: top / scale, width: Double(width) / scale, height: Double(height) / scale)
            layer.addSublayer(l)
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

    // MARK: Fingers

    private func tells(_ kind: UInt8, _ event: UIEvent?, _ touches: Set<UITouch>) {
        let all = (event?.allTouches ?? touches).filter { $0.view === self && (kind != 1 || $0.phase != .ended && $0.phase != .cancelled) }
        web.tells(.touches) { n in
            n.byte(kind)
            n.word(UInt32(all.count))
            for p in all.sorted(by: { $0.timestamp < $1.timestamp }).map({ $0.location(in: self) }) { n.real(p.x); n.real(p.y) }
        }
    }
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { tells(0, event, touches) }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { tells(1, event, touches) }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { tells(2, event, touches) }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { tells(3, event, touches) }

    // MARK: Letters

    struct Field { var kind = "", mode = "", enter = "", capitals = "", corrects = true, hasText = false, rect = CGRect.zero }
    override var canBecomeFirstResponder: Bool { field != nil }
    override func resignFirstResponder() -> Bool {
        guard super.resignFirstResponder() else { return false }
        if field != nil { field = nil; web.tells(.focuses) { _ in } }
        return true
    }
    var hasText: Bool { field?.hasText ?? false }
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
        func step(_ symbol: String, _ key: String) -> UIBarButtonItem { UIBarButtonItem(image: UIImage(systemName: symbol), primaryAction: UIAction { [weak self] _ in self?.web.presses(key) }) }
        b.items = [step("chevron.up", "Shift+Tab"), step("chevron.down", "Tab"), .flexibleSpace(), UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in _ = self?.resignFirstResponder() })]
        return b
    }()
    override var inputAccessoryView: UIView? { field == nil ? nil : bar }

    /// Another element has the focus. A page that takes it by itself gets no keys: it was no finger that wanted them.
    func focuses(_ r: inout Reader) {
        let byFinger = r.flag()
        guard r.flag() else { field = nil; if isFirstResponder { _ = super.resignFirstResponder() }; return }
        var f = Field()
        (f.kind, f.mode, f.enter, f.capitals, f.corrects, f.hasText) = (r.text(), r.text(), r.text(), r.text(), r.flag(), r.flag())
        f.rect = CGRect(x: r.real(), y: r.real(), width: r.real(), height: r.real())
        let same = field?.kind == f.kind && field?.mode == f.mode
        field = f
        if isFirstResponder { if !same { reloadInputViews() } } else if byFinger || web.keyboardComesByItself { becomeFirstResponder() }
    }
}
