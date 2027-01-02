import CoreGraphics
import Foundation
@_spi(Modules) import QuartzCore

// What the system gives a view of an app's own that is a `UITextInput`: fingers choose words in it as they do in a text view, and the caret, the ground of what is chosen and its two handles are views
// over it, which the app may replace. Made after what Apple's documentation says; how it looks and goes is that of our text views, and what the delegate hears when is a guess until ios-text-custom is answered.

@_foreign public nonisolated enum UITextInteractionMode: Int, Sendable { case editable, nonEditable }
@MainActor @preconcurrency public protocol UITextInteractionDelegate: NSObjectProtocol {
    func interactionShouldBegin(_ interaction: UITextInteraction, at point: CGPoint) -> Bool
    func interactionWillBegin(_ interaction: UITextInteraction)
    func interactionDidEnd(_ interaction: UITextInteraction)
}
extension UITextInteractionDelegate {
    public func interactionShouldBegin(_ interaction: UITextInteraction, at point: CGPoint) -> Bool { true }
    public func interactionWillBegin(_ interaction: UITextInteraction) {}
    public func interactionDidEnd(_ interaction: UITextInteraction) {}
}

@MainActor @preconcurrency open class UITextInteraction: NSObject, UIInteraction {
    public let textInteractionMode: UITextInteractionMode
    open weak var delegate: (any UITextInteractionDelegate)?
    open weak var textInput: (UIResponder & UITextInput)? { didSet { if view != nil { begin() } } }
    open private(set) weak var view: UIView?
    open var gesturesForFailureRequirements: [UIGestureRecognizer] { choosing?.gestures ?? [] }
    private var guest: Guest?, choosing: Choosing?, display: UITextSelectionDisplayInteraction?
    public init(for mode: UITextInteractionMode) { textInteractionMode = mode; super.init() }
    open func willMove(to v: UIView?) { if v == nil { end() } }
    open func didMove(to v: UIView?) { view = v; if v != nil { begin() } }

    /// Whoever has the keyboard, and what is chosen in him, may be another.
    private static let all = NSHashTable<UITextInteraction>.weakObjects()
    static func look() { for i in all.allObjects { i.look() } }
    private func begin() {
        end()
        guard let view, let input = textInput else { return }
        let g = Guest(input, self), d = UITextSelectionDisplayInteraction(textInput: input, delegate: nil)
        (guest, choosing, display) = (g, Choosing(g, on: view), d)
        d.isReadOnly = textInteractionMode == .nonEditable
        d.didMove(to: view)
        Self.all.add(self)
        look()
    }
    private func end() {
        for g in choosing?.gestures ?? [] { g.view?.removeGestureRecognizer(g) }
        display?.willMove(to: nil)
        (guest, choosing, display) = (nil, nil, nil)
        Self.all.remove(self)
    }
    private func look() {
        guard let display, let input = textInput else { return }
        let on = input.isFirstResponder
        if on != display.isActivated { display.isActivated = on; if on { choosing?.comes() } else { choosing?.goes() } }
        display.layoutManagedSubviews()
        choosing?.shows()
    }
}
/// The text of an app's own view, whose places are counted from its beginning.
@MainActor private final class Guest: Choice {
    private weak var input: (UIResponder & UITextInput)?
    private unowned let by: UITextInteraction
    private let gone = UIView()
    init(_ i: UIResponder & UITextInput, _ t: UITextInteraction) { (input, by) = (i, t) }
    var field: UIView { input?.textInputView ?? gone }
    var keeper: UIResponder { input ?? gone }
    var takesCaret: Bool { by.textInteractionMode == .editable }
    var takesChoice: Bool { input != nil }
    var isSecret: Bool { input?.isSecureTextEntry == true }
    var drawsEnds: Bool { true }
    var whole: NSString { (input.flatMap { i in i.textRange(from: i.beginningOfDocument, to: i.endOfDocument).flatMap { i.text(in: $0) } } ?? "") as NSString }
    private func place(_ i: Int) -> UITextPosition? { input.flatMap { $0.position(from: $0.beginningOfDocument, offset: i) } }
    private func range(_ r: NSRange) -> UITextRange? { place(r.location).flatMap { a in place(NSMaxRange(r)).flatMap { input?.textRange(from: a, to: $0) } } }
    private func places(_ r: UITextRange?) -> NSRange? { r.flatMap { r in input.map { i in let a = i.offset(from: i.beginningOfDocument, to: r.start); return NSRange(location: a, length: max(0, i.offset(from: r.start, to: r.end))) } } }
    var chosen: NSRange {
        get { places(input?.selectedTextRange) ?? NSRange(location: 0, length: 0) }
        set { input?.selectedTextRange = range(newValue); UITextInteraction.look() }
    }
    func index(_ p: CGPoint) -> Int { input.flatMap { i in i.closestPosition(to: p).map { i.offset(from: i.beginningOfDocument, to: $0) } } ?? 0 }
    func unit(_ i: Int, _ g: UITextGranularity) -> NSRange? {
        guard let input, let p = place(i) else { return nil }
        let r = [UITextStorageDirection.forward, .backward].lazy.compactMap { input.tokenizer.rangeEnclosingPosition(p, with: g, inDirection: .storage($0)) }.first
        return places(r) ?? NSRange(location: i, length: 0)
    }
    func edge(_ i: Int) -> CGRect { place(i).flatMap { input?.caretRect(for: $0) } ?? .zero }
    func parts(_ r: NSRange) -> [CGRect] { r.length > 0 ? range(r).flatMap { input?.selectionRects(for: $0) }?.map(\.rect).filter { !$0.isEmpty } ?? [] : [] }
    func moves(to r: NSRange) { chosen = r }
    func tells(change: Bool) {}
    func menuComes(_ a: any UIEditMenuInteractionAnimating) { input?.willPresentEditMenu?(animator: a) }
    func menuGoes(_ a: any UIEditMenuInteractionAnimating) { input?.willDismissEditMenu?(animator: a) }
    func menu(_ usual: [UIMenuElement]) -> UIMenu? { input.flatMap { i in range(chosen).flatMap { i.editMenu(for: $0, suggestedActions: usual) } } }
    func begins(at p: CGPoint) -> Bool {
        guard by.delegate?.interactionShouldBegin(by, at: p) ?? true else { return false }
        by.delegate?.interactionWillBegin(by)
        return true
    }
    func ends() { by.delegate?.interactionDidEnd(by) }
}

// MARK: What is seen of a choice

@MainActor @preconcurrency public protocol UITextSelectionHighlightView: UIView { var selectionRects: [UITextSelectionRect] { get set } }
@MainActor @preconcurrency public protocol UITextSelectionHandleView: UIView {
    var direction: NSDirectionalRectEdge { get }
    var isVertical: Bool { get set }
    var customShape: UIBezierPath? { get set }
    /// Where the handle is for a line that is chosen up to this end.
    func preferredFrame(for rect: CGRect) -> CGRect
}
@MainActor @preconcurrency open class UIStandardTextCursorView: UIView, UITextCursorView {
    public override init(frame: CGRect) { super.init(frame: frame); isOpaque = false; isUserInteractionEnabled = false }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open var isBlinking = true { didSet { setNeedsDisplay() } }
    open func resetBlinkAnimation() { Blink.again(self); setNeedsDisplay() }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let r = CGRect(x: bounds.midX, y: 0, width: 0, height: bounds.height)
        if isBlinking { Looks.caret(into: list, in: r, of: self) } else { list.fill(Looks.capsule(CGRect(x: r.minX - 1, y: 0, width: 2, height: r.height)), .color(Looks.caretInk(self))) }
    }
}
@MainActor @preconcurrency open class UIStandardTextSelectionHighlightView: UIView, UITextSelectionHighlightView {
    public override init(frame: CGRect) { super.init(frame: frame); isOpaque = false; isUserInteractionEnabled = false }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open var selectionRects: [UITextSelectionRect] = [] { didSet { setNeedsDisplay() } }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { for r in selectionRects where !r.rect.isEmpty { list.fill(.rect(r.rect), .color(Looks.choice(self))) } }
}
@MainActor @preconcurrency open class UIStandardTextSelectionHandleView: UIView, UITextSelectionHandleView {
    public let direction: NSDirectionalRectEdge
    open var isVertical = false { didSet { setNeedsDisplay() } }
    open var customShape: UIBezierPath? { didSet { setNeedsDisplay() } }
    public init(direction: NSDirectionalRectEdge) { self.direction = direction; super.init(frame: .zero); isOpaque = false; isUserInteractionEnabled = false }
    public required init?(coder: NSCoder) { direction = .leading; super.init(coder: coder) }
    private var isFirst: Bool { direction == .leading || direction == .top }
    open func preferredFrame(for r: CGRect) -> CGRect {
        let more = Looks.handleOff + Looks.handleRound / 2
        return CGRect(x: (isFirst ? r.minX + 1 : r.maxX) - Looks.handleRound / 2, y: isFirst ? r.minY - more : r.minY, width: Looks.handleRound, height: r.height + more)
    }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let ink = Looks.handleInk(self)
        if let customShape { return list.fill(.path(customShape.cgPath), .color(ink)) }
        let more = Looks.handleOff + Looks.handleRound / 2, line = CGRect(x: bounds.midX - 1, y: isFirst ? more : 0, width: 2, height: bounds.height - more)
        Looks.handle(into: list, line, first: isFirst, ink, scale)
    }
}

@MainActor @preconcurrency public protocol UITextSelectionDisplayInteractionDelegate: NSObjectProtocol { func selectionContainerViewBelowText(for interaction: UITextSelectionDisplayInteraction) -> UIView? }
extension UITextSelectionDisplayInteractionDelegate { public func selectionContainerViewBelowText(for interaction: UITextSelectionDisplayInteraction) -> UIView? { nil } }
@MainActor @preconcurrency open class UITextSelectionDisplayInteraction: NSObject, UIInteraction {
    open var isActivated = false { didSet { if isActivated != oldValue { layoutManagedSubviews() } } }
    open private(set) weak var textInput: (any UITextInput)?
    open private(set) weak var delegate: (any UITextSelectionDisplayInteractionDelegate)?
    open private(set) weak var view: UIView?
    open var cursorView: any UITextCursorView = UIStandardTextCursorView() { didSet { oldValue.removeFromSuperview(); layoutManagedSubviews() } }
    open var highlightView: any UITextSelectionHighlightView = UIStandardTextSelectionHighlightView() { didSet { oldValue.removeFromSuperview(); layoutManagedSubviews() } }
    open var handleViews: [any UITextSelectionHandleView] = [UIStandardTextSelectionHandleView(direction: .leading), UIStandardTextSelectionHandleView(direction: .trailing)] { didSet { oldValue.forEach { $0.removeFromSuperview() }; layoutManagedSubviews() } }
    /// Words that are only read have no caret.
    var isReadOnly = false
    private var was: CGRect?
    public init(textInput: any UITextInput, delegate: (any UITextSelectionDisplayInteractionDelegate)?) { (self.textInput, self.delegate) = (textInput, delegate); super.init() }
    open func willMove(to v: UIView?) { if v == nil { for one in [cursorView as UIView, highlightView] + handleViews.map({ $0 as UIView }) { one.removeFromSuperview() } } }
    open func didMove(to v: UIView?) { view = v; layoutManagedSubviews() }
    open func setNeedsSelectionUpdate() { layoutManagedSubviews() }
    open func layoutManagedSubviews() {
        guard view != nil, let input = textInput else { return }
        let over = input.textInputView, under = delegate?.selectionContainerViewBelowText(for: self) ?? over, chosen = isActivated ? input.selectedTextRange : nil
        if highlightView.superview !== under { under.insertSubview(highlightView, at: 0) }
        for v in [cursorView as UIView] + handleViews.map({ $0 as UIView }) where v.superview !== over { over.addSubview(v) }
        let all = chosen.map { $0.isEmpty ? [] : input.selectionRects(for: $0) } ?? [], seen = all.filter { !$0.rect.isEmpty }
        highlightView.frame = under.convert(over.bounds, from: over)
        highlightView.bounds.origin = over.bounds.origin
        highlightView.selectionRects = all
        cursorView.isHidden = isReadOnly || chosen?.isEmpty != true
        if let chosen, !cursorView.isHidden {
            let r = input.caretRect(for: chosen.start)
            if r != was { (was, cursorView.frame) = (r, r); cursorView.resetBlinkAnimation() }
        }
        for h in handleViews {
            let isFirst = h.direction == .leading || h.direction == .top, line = isFirst ? seen.first { $0.containsStart } ?? seen.first : seen.last { $0.containsEnd } ?? seen.last
            h.isHidden = line == nil
            if let line { h.frame = h.preferredFrame(for: line.rect) }
        }
    }
}

/// The glass over a finger that goes through words, for who looks after fingers by himself.
@MainActor @preconcurrency open class UITextLoupeSession: NSObject {
    private let glass = Loupe(), view: UIView
    private init?(_ v: UIView) { guard let w = v.window else { return nil }; view = v; super.init(); w.addSubview(glass); glass.comes() }
    open class func begin(at p: CGPoint, fromSelectionWidgetView: UIView?, in v: UIView) -> UITextLoupeSession? { let s = UITextLoupeSession(v); s?.move(to: p, withCaretRect: .null, trackingCaret: false); return s }
    open func move(to p: CGPoint, withCaretRect r: CGRect, trackingCaret: Bool) { glass.at = view.convert(CGPoint(x: trackingCaret && !r.isNull ? r.midX : p.x, y: r.isNull ? p.y : r.midY), to: nil) }
    open func invalidate() { glass.goes() }
}
