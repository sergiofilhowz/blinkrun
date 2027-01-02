import Foundation
@_spi(Modules) import QuartzCore

// What can be tapped in a text: links, pictures, and words that the app has marked. Measured with a link that no other app opens; what the menu of a web page has
// in it is a guess.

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
        public init(preview: Preview? = .default, menu: UIMenu) { (self.preview, self.menu) = (preview, menu); super.init() }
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
    /// What lies under a finger
    func item(at p: CGPoint) -> UITextItem? {
        guard isSelectable, textStorage.length > 0 else { return nil }
        let q = CGPoint(x: p.x - textContainerInset.left, y: p.y - textContainerInset.top + laying.head), i = laying.characterIndex(for: q, in: textContainer, fractionOfDistanceBetweenInsertionPoints: nil), whole = NSRange(location: 0, length: textStorage.length)
        guard i < whole.length else { return nil }
        for k in [NSAttributedString.Key.link, .textItemTag, .attachment] {
            var r = NSRange()
            guard let v = textStorage.attribute(k, at: i, longestEffectiveRange: &r, in: whole), let c = content(k, v), parts(r).contains(where: { $0.insetBy(dx: -4, dy: 0).contains(p) }) else { continue }
            return UITextItem(c, r)
        }
        return detected.first { NSLocationInRange(i, $0.range) && parts($0.range).contains { $0.insetBy(dx: -4, dy: 0).contains(p) } }.map { UITextItem(.link($0.url), $0.range) }
    }
    struct Detected { let range: NSRange, url: URL }
    /// Links, numbers, addresses, dates and flights that nobody has marked, where the text is only read. They aren't in the text itself.
    var detected: [Detected] {
        guard !dataDetectorTypes.isEmpty, !isEditable, isSelectable, textStorage.length > 0 else { return [] }
        let text = textStorage.string, types = dataDetectorTypes
        if let finds, finds.text == text, finds.types == types { return finds.all }
        let whole = NSRange(location: 0, length: textStorage.length), kinds: [(UIDataDetectorTypes, NSTextCheckingResult.CheckingType)] = [(.link, .link), (.phoneNumber, .phoneNumber), (.address, .address), (.calendarEvent, .date), (.flightNumber, .transitInformation)]
        for (one, name, looks) in [(.shipmentTrackingNumber, "parcels' numbers", #"\b1Z[0-9A-Z]{16}\b"#), (.money, "sums of money", #"[$€£¥]\s?\d|\d\s?[€£¥]"#), (.physicalValue, "measures", #"\d\s?(km|cm|mm|kg|mph|lbs?|miles?|feet|ft|°[CF])\b"#)] as [(UIDataDetectorTypes, String, String)] where types.contains(one) && text.range(of: looks, options: .regularExpression) != nil {
            unready("finding \(name) in a text view by itself: dataDetectorTypes") as Void
        }
        var all: [Detected] = []
        if let d = try? NSDataDetector(types: kinds.reduce(0) { types.contains($1.0) ? $0 | $1.1.rawValue : $0 }) {
            for (i, one) in d.matches(in: text, range: whole).enumerated() {
                var own = false
                textStorage.enumerateAttribute(.link, in: one.range) { v, _, _ in own = own || v != nil }
                guard !own, let u = one.url ?? one.phoneNumber.flatMap({ URL(string: "tel:" + $0.filter { $0.isNumber || "+*#,;".contains($0) }) }) ?? URL(string: "x-apple-data-detectors://\(i)") else { continue }
                all.append(Detected(range: one.range, url: u))
            }
        }
        finds = (text, types, all)
        return all
    }
    /// The links of a part of the text, the app's and those that were found.
    func linked(in r: NSRange) -> [NSRange] {
        var all: [NSRange] = []
        textStorage.enumerateAttribute(.link, in: r) { v, one, _ in if v != nil { all.append(one) } }
        return (all + detected.map(\.range).filter { NSIntersectionRange($0, r).length > 0 }).sorted { $0.location < $1.location }
    }
    private func older(_ i: UITextItem, _ how: UITextItemInteraction) -> Bool {
        switch i.content {
        case .link(let u): lets({ $0.textView(self, shouldInteractWith: u, in: i.range, interaction: how) })
        case .textAttachment(let a): lets({ $0.textView(self, shouldInteractWith: a, in: i.range, interaction: how) })
        case .tag: true
        }
    }
    private func lets(_ f: (any UITextViewDelegate) -> Bool) -> Bool { told.map(f) ?? true }
    private func primary(_ i: UITextItem) -> (own: UIAction?, usual: UIAction) {
        let usual = UIAction(identifier: UIAction.Identifier("UITextInteractableItemDefaultAction")) { _ in if case .link(let u) = i.content { Self.open(u) } }
        return (told.map { $0.textView(self, primaryActionFor: i, defaultAction: usual) } ?? usual, usual)
    }
    /// A tap does what the app says, and else opens a link. Where the app has nothing for it, a link shows its menu.
    func takes(_ i: UITextItem) {
        let (own, usual) = primary(i)
        guard let own else { if case .link = i.content { opens(i, tapped: true) }; return }
        guard own !== usual || older(i, .invokeDefaultAction) else { return }
        own.performWithSender(self, target: nil)
    }
    private static func open(_ u: URL) {
        if u.scheme == "x-apple-data-detectors" { unready("what a date, an address or a flight that a text view found opens") as Void }
        UIApplication.shared.open(u)
    }
    /// A finger that stays there opens a menu. What was chosen before is chosen again when that is gone.
    func opens(_ i: UITextItem, tapped: Bool = false) {
        if !tapped { _ = primary(i) }
        guard older(i, .presentActions) else { return }
        let to = told, usual = UIMenu(title: title(i), identifier: UIMenu.Identifier("UITextItemDefaultMenuIdentifier"), children: actions(i)), had = selectedRange
        guard let c = to.map({ $0.textView(self, menuConfigurationFor: i, defaultMenu: usual) }) ?? .init(menu: usual), !c.menu.children.isEmpty else { return }
        choosing.isQuiet = true
        if !tapped { becomeFirstResponder() }
        selectedRange = i.range
        let moves = MenuMoves(nil), rows = rows(i.range), r = rows.reduce(CGRect.null) { $0.union($1) }
        to?.textView(self, textItemMenuWillDisplayFor: i, animator: moves)
        moves.go()
        let gone = { [weak self] in
            guard let self else { return }
            let moves = MenuMoves(nil)
            if !tapped { selectedRange = had }
            choosing.isQuiet = false
            told?.textView(self, textItemMenuWillEndFor: i, animator: moves)
            moves.go()
        }
        if tapped {
            // The words keep a ground over them for as long as the menu is there.
            let over = CAShapeLayer(), p = CGMutablePath()
            for one in Self.grounds(rows.map { ($0.minY, $0.height, $0.minX - 4.3, $0.maxX + 4.3) }, isLast: false) { p.addPath(one) }
            (over.path, over.fillColor) = (p, UIColor.systemFill.resolvedColor(with: traitCollection).cgColor)
            layer.addSublayer(over)
            Menus.open(c.menu, at: r, of: self, by: i, under: true) { over.removeFromSuperlayer(); gone() }
        } else {
            // The words alone are lifted, or what the app has for them.
            if let v = c.preview?.view {
                let mid = v.superview == nil ? UIPreviewTarget(container: self, center: CGPoint(x: r.midX, y: r.midY)) : UIPreviewTarget(container: v.superview!, center: v.center)
                if v.bounds.isEmpty { v.frame.size = v.sizeThatFits(r.size) }
                return Menus.open(c.menu, of: UITargetedPreview(view: v, parameters: UIPreviewParameters(), target: mid), by: self, shown: nil, gone: gone)
            }
            let size = CGSize(width: r.width.rounded(.up) + 28, height: r.height.rounded(.up) + 20), plate = CGRect(x: r.midX - size.width / 2, y: r.midY - size.height / 2, width: size.width, height: size.height), image = UIView(frame: r)
            Menus.open(c.menu, at: plate, of: self, by: self, lift: { [weak self] list, scale in self?.letters(i.range, into: list, scale: scale) }, looks: Menus.Lifted(ground: backgroundColor.flatMap { $0.cgColor.alpha > 0 ? $0 : nil } ?? .systemBackground) { _ in },
                lifted: { [weak self] in [AskedPiece(self ?? image, .image, "", r)] }, gone: gone)
        }
    }
    /// The places of some letters, line by line, as high as the lines are
    func rows(_ r: NSRange) -> [CGRect] { laying.segments(r, toTheEdge: false).filter { $0.rect.width > 0 }.map { $0.rect.offsetBy(dx: textContainerInset.left, dy: textContainerInset.top - laying.head) } }
    private func title(_ i: UITextItem) -> String { if case .link(let u) = i.content { u.absoluteString } else { "" } }
    private func actions(_ i: UITextItem) -> [UIMenuElement] {
        func one(_ title: String, _ symbol: String, _ f: @escaping () -> Void) -> UIMenuElement { UIAction(title: title, image: UIImage(systemName: symbol)) { _ in f() } }
        switch i.content {
        case .link(let u):
            let isPage = u.scheme?.hasPrefix("http") == true
            return [
                one(isPage ? "Open Link" : "Open", "safari") { Self.open(u) }, one(isPage ? "Copy Link" : "Copy", "link") { UIPasteboard.general.url = u },
                one("Share…", "square.and.arrow.up") { unready("sharing a link of a text") as Void },
            ]
        case .textAttachment(let a):
            return [
                one("Copy Image", "doc.on.doc") { UIPasteboard.general.image = a.image ?? a.contents.flatMap { UIImage(data: $0) } },
                one("Save to Camera Roll", "square.and.arrow.down") { if let p = a.image ?? a.contents.flatMap({ UIImage(data: $0) }) { UIImageWriteToSavedPhotosAlbum(p, nil, nil, nil) } },
            ]
        case .tag: return []
        }
    }
}
