import Foundation
@_spi(Modules) import QuartzCore

// What can be tapped in a text that is only read: links, pictures, and words that the app has marked.
// A guess from Apple's documentation until it is measured: what is in a link's menu and how it looks, the order in which a
// delegate with the older methods and the newer ones is asked, and that nothing of it is there in a text that is written in.

@_foreign public nonisolated enum UITextItemInteraction: Int, Sendable { case invokeDefaultAction, presentActions, preview }
@MainActor @preconcurrency public final class UITextItem: NSObject {
    public enum Content { case link(URL), textAttachment(NSTextAttachment), tag(String) }
    @MainActor @preconcurrency public final class Preview: NSObject {
        let view: UIView?
        public init(view: UIView) { self.view = view; super.init() }
        private override init() { view = nil; super.init() }
        /// That of the system: a page for a link.
        public static let `default` = Preview()
    }
    @MainActor @preconcurrency public final class MenuConfiguration: NSObject {
        let preview: Preview?, menu: UIMenu
        public init(menu: UIMenu) { (preview, self.menu) = (.default, menu); super.init() }
        public init(preview: Preview?, menu: UIMenu) { (self.preview, self.menu) = (preview, menu); super.init() }
    }
    public let content: Content, range: NSRange
    init(_ c: Content, _ r: NSRange) { (content, range) = (c, r); super.init() }
}

extension UITextView {
    private func content(_ k: NSAttributedString.Key, _ v: Any) -> UITextItem.Content? {
        switch k {
        case .link: (v as? URL ?? (v as? String).flatMap { URL(string: $0) }).map { .link($0) }
        case .attachment: (v as? NSTextAttachment).map { .textAttachment($0) }
        default: (v as? String).map { .tag($0) }
        }
    }
    /// What lies under a finger, where the text is only read.
    func item(at p: CGPoint) -> UITextItem? {
        guard isSelectable, !isEditable, textStorage.length > 0 else { return nil }
        let q = CGPoint(x: p.x - textContainerInset.left, y: p.y - textContainerInset.top + laying.head), i = laying.characterIndex(for: q, in: textContainer, fractionOfDistanceBetweenInsertionPoints: nil), whole = NSRange(location: 0, length: textStorage.length)
        guard i < whole.length else { return nil }
        for k in [NSAttributedString.Key.link, .textItemTag, .attachment] {
            var r = NSRange()
            guard let v = textStorage.attribute(k, at: i, longestEffectiveRange: &r, in: whole), let c = content(k, v), parts(r).contains(where: { $0.insetBy(dx: -4, dy: 0).contains(p) }) else { continue }
            return UITextItem(c, r)
        }
        return nil
    }
    private func older(_ i: UITextItem, _ how: UITextItemInteraction) -> Bool {
        switch i.content {
        case .link(let u): lets({ $0.textView(self, shouldInteractWith: u, in: i.range, interaction: how) })
        case .textAttachment(let a): lets({ $0.textView(self, shouldInteractWith: a, in: i.range, interaction: how) })
        case .tag: true
        }
    }
    private func lets(_ f: (any UITextViewDelegate) -> Bool) -> Bool { (delegate as? any UITextViewDelegate).map(f) ?? true }
    /// A tap does what the app says, and else opens a link.
    func takes(_ i: UITextItem) {
        let usual = UIAction { _ in if case .link(let u) = i.content { UIApplication.shared.open(u) } }
        let to = delegate as? any UITextViewDelegate, own = to.map { $0.textView(self, primaryActionFor: i, defaultAction: usual) } ?? usual
        guard let own, own !== usual || older(i, .invokeDefaultAction) else { return }
        own.performWithSender(self, target: nil)
    }
    /// A finger that stays there opens a menu.
    func opens(_ i: UITextItem) {
        guard older(i, .presentActions) else { return }
        var all: [UIMenuElement] = []
        if case .link(let u) = i.content {
            all = [
                UIAction(title: "Open Link", image: UIImage(systemName: "safari")) { _ in UIApplication.shared.open(u) },
                UIAction(title: "Copy Link", image: UIImage(systemName: "doc.on.doc")) { _ in UIPasteboard.general.url = u },
                UIAction(title: "Share…", image: UIImage(systemName: "square.and.arrow.up")) { _ in unready("sharing a link of a text") as Void },
            ]
        }
        let to = delegate as? any UITextViewDelegate, usual = UIMenu(children: all)
        guard let c = to.map({ $0.textView(self, menuConfigurationFor: i, defaultMenu: usual) }) ?? .init(menu: usual), !c.menu.children.isEmpty else { return }
        let r = parts(i.range).reduce(CGRect.null) { $0.union($1) }.intersection(bounds), moves = MenuMoves(nil)
        to?.textView(self, textItemMenuWillDisplayFor: i, animator: moves)
        moves.go()
        Menus.open(c.menu, at: r, of: self, by: self) { [weak self] in
            guard let self else { return }
            let moves = MenuMoves(nil)
            (self.delegate as? any UITextViewDelegate)?.textView(self, textItemMenuWillEndFor: i, animator: moves)
            moves.go()
        }
    }
}
