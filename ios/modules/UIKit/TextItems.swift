import Foundation
@_spi(Modules) import QuartzCore

// What can be tapped in a text: links, pictures, and words that the app has marked. Measured with a link that no other app opens; what the menu of a web page has
// in it is a guess.

@_foreign public nonisolated enum UITextItemInteraction: Int, Sendable { case invokeDefaultAction, presentActions, preview }
@MainActor @preconcurrency public final class UITextItem: NSObject {
    public enum Content { case link(URL), textAttachment(NSTextAttachment), tag(String) }
    @MainActor @preconcurrency public final class MenuConfiguration: NSObject {
        /// The system's own, which is a page for a link, or a view of the app's.
        public enum Preview { case `default`, view(UIView) }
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
        return nil
    }
    /// Marks what was found, and not marked by the app, as Apple's does.
    private static let found = NSAttributedString.Key("DDResultAttributeName")
    private var hasFinds: Bool { var some = false; textStorage.enumerateAttribute(Self.found, in: NSRange(location: 0, length: textStorage.length)) { v, _, stop in if v != nil { some = true; stop.pointee = true } }; return some }
    /// Links, numbers, addresses, dates and flights that nobody has marked become links of the text where it is only read, a moment after it is there.
    func looksForData() {
        guard !isFinding, !dataDetectorTypes.isEmpty || finds != nil else { return }
        isFinding = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) { [weak self] in guard let self else { return }; marksData(); isFinding = false }
    }
    private func marksData() {
        let text = textStorage.string, types: UIDataDetectorTypes = isEditable || !isSelectable ? [] : dataDetectorTypes, whole = NSRange(location: 0, length: textStorage.length)
        var all: [(range: NSRange, url: URL, what: NSTextCheckingResult)] = []
        if let finds, finds.text == text, finds.types == types { all = finds.all } else if !types.isEmpty, whole.length > 0 { all = Self.data(in: text, types) }
        finds = types.isEmpty ? nil : (text, types, all)
        // What the app says itself stays.
        var mine: [NSRange] = [], own: [NSRange] = []
        textStorage.enumerateAttributes(in: whole) { a, r, _ in if a[Self.found] != nil { mine.append(r) } else if a[.link] != nil { own.append(r) } }
        all.removeAll { one in own.contains { NSIntersectionRange($0, one.range).length > 0 } }
        guard mine != all.map(\.range) else { return }
        textStorage.beginEditing()
        for r in mine { textStorage.removeAttribute(.link, range: r); textStorage.removeAttribute(Self.found, range: r) }
        for one in all { textStorage.addAttributes([.link: one.url, Self.found: one.what], range: one.range) }
        textStorage.endEditing()
    }
    private static func data(in text: String, _ types: UIDataDetectorTypes) -> [(range: NSRange, url: URL, what: NSTextCheckingResult)] {
        let s = text as NSString, whole = NSRange(location: 0, length: s.length), kinds: [(UIDataDetectorTypes, NSTextCheckingResult.CheckingType)] = [(.link, .link), (.phoneNumber, .phoneNumber), (.address, .address), (.calendarEvent, .date), (.flightNumber, .transitInformation)]
        var all: [(range: NSRange, url: URL, what: NSTextCheckingResult)] = []
        func add(_ r: NSRange, _ u: URL?, _ w: NSTextCheckingResult) { if !all.contains(where: { NSIntersectionRange($0.range, r).length > 0 }), let u = u ?? URL(string: "x-apple-data-detectors://embedded-result/\(r.location)") { all.append((r, u, w)) } }
        let asked = kinds.reduce(0) { types.contains($1.0) ? $0 | $1.1.rawValue : $0 }
        if asked != 0, let d = try? NSDataDetector(types: asked) {
            for one in d.matches(in: text, range: whole) {
                let words = s.substring(with: one.range)
                // A page without a word of how to get it is got safely.
                if let u = one.url { add(one.range, u.scheme == "http" && !words.lowercased().hasPrefix("http") ? URL(string: "https" + u.absoluteString.dropFirst(4)) : u, one) }
                else if one.phoneNumber != nil { add(one.range, words.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed).flatMap { URL(string: "tel:" + $0) }, one) }
                else { add(one.range, nil, one) }
            }
        }
        // The numbers of UPS, which begin alike
        if types.contains(.shipmentTrackingNumber), let e = try? NSRegularExpression(pattern: #"\b1Z[0-9A-Z]{16}\b"#) { for one in e.matches(in: text, range: whole) { add(one.range, nil, one) } }
        if types.contains(.money) || types.contains(.physicalValue) {
            for r in Sums.find(in: text, money: types.contains(.money), measures: types.contains(.physicalValue)) { add(r.range, nil, r) }
        }
        return all.sorted { $0.range.location < $1.range.location }
    }
    /// The links of a part of the text
    func linked(in r: NSRange) -> [NSRange] {
        var all: [NSRange] = []
        textStorage.enumerateAttribute(.link, in: r) { v, one, _ in if v != nil { all.append(one) } }
        return all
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
    /// A finger that stays there opens a menu. What was chosen before is chosen again when that is gone, if the text has the focus, which it doesn't get by this.
    func opens(_ i: UITextItem, tapped: Bool = false) {
        if !tapped { _ = primary(i) }
        guard older(i, .presentActions) else { return }
        // The system's finders know what some links are, and have menus of their own for them where a finger is held.
        let scheme: String? = if case .link(let u) = i.content { u.scheme?.lowercased() } else { nil }, isFound = scheme != nil && textStorage.attribute(Self.found, at: i.range.location, effectiveRange: nil) != nil
        let isPage = scheme == "http" || scheme == "https", isKnown = !tapped && (isFound || isPage || scheme == "tel")
        // That of a page has nothing lifted over it: measured where the phone has no way to the page, which is over it otherwise.
        let tapped = tapped || isPage
        let to = told, usual = UIMenu(title: isKnown ? scheme == "x-apple-data-detectors" ? words(i) : "" : scheme == nil ? "" : address(i), identifier: isKnown ? nil : UIMenu.Identifier("UITextItemDefaultMenuIdentifier"), children: isKnown ? known(i, isFound: isFound) : actions(i)), had = selectedRange
        guard let c = to.map({ $0.textView(self, menuConfigurationFor: i, defaultMenu: usual) }) ?? .init(menu: usual), !c.menu.children.isEmpty else { return }
        choosing.isQuiet = true
        selectedRange = i.range
        let moves = MenuMoves(nil), rows = rows(i.range), r = rows.reduce(CGRect.null) { $0.union($1) }
        to?.textView(self, textItemMenuWillDisplayFor: i, animator: moves)
        moves.go()
        let gone = { [weak self] in
            guard let self else { return }
            let moves = MenuMoves(nil)
            if !tapped, isFirstResponder { selectedRange = had }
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
            if case .view(let v)? = c.preview {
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
    private func words(_ i: UITextItem) -> String { (textStorage.string as NSString).substring(with: i.range) }
    private func address(_ i: UITextItem) -> String { if case .link(let u) = i.content { u.absoluteString } else { "" } }
    private func one(_ title: String, _ symbol: String, by app: String? = nil, dd: (String, String)? = nil, _ f: @escaping () -> Void) -> UIMenuElement {
        /// `dd`: what Apple's calls it, and how a test finds it
        let a = UIAction(title: title, subtitle: app, image: UIImage(systemName: symbol), identifier: dd.map { UIAction.Identifier("com.apple.datadetectors.\($0.0).\(UUID().uuidString)") }) { _ in f() }
        a.accessibilityIdentifier = dd.map { "dd-" + $0.1 }
        return a
    }
    private func shares(dd: (String, String)? = nil) -> UIMenuElement { one("Share…", "square.and.arrow.up", dd: dd) { unready("sharing a link of a text") as Void } }
    private func reads(_ symbol: String, dd: (String, String)? = nil) -> UIMenuElement { one("Add to Reading List", symbol, dd: dd) { unready("the reading list of a text's link") as Void } }
    private func actions(_ i: UITextItem) -> [UIMenuElement] {
        switch i.content {
        case .link(let u):
            let isPage = ["http", "https"].contains(u.scheme?.lowercased() ?? "")
            return [one("Open", "safari") { Self.open(u) }] + (isPage ? [reads("book")] : []) + [one("Copy", "link") { UIPasteboard.general.url = u }, shares()]
        case .textAttachment(let a):
            return [
                one("Copy Image", "doc.on.doc") { UIPasteboard.general.image = a.image ?? a.contents.flatMap { UIImage(data: $0) } },
                one("Save to Camera Roll", "square.and.arrow.down") { if let p = a.image ?? a.contents.flatMap({ UIImage(data: $0) }) { UIImageWriteToSavedPhotosAlbum(p, nil, nil, nil) } },
            ]
        case .tag: return []
        }
    }
    /// What is in the menu of a link that the system's finders know
    private func known(_ i: UITextItem, isFound: Bool) -> [UIMenuElement] {
        guard case .link(let u) = i.content else { return [] }
        let scheme = u.scheme?.lowercased(), number = scheme == "tel" ? String(u.absoluteString.dropFirst(4)) : "", words = isFound || scheme != "tel" ? words(i) : number, shares = shares(dd: ("DDShareAction", "share"))
        func group(_ all: UIMenuElement...) -> UIMenu { UIMenu(identifier: (all.first as? UIAction).map { UIMenu.Identifier($0.identifier.rawValue) }, options: .displayInline, children: all) }
        func copy(_ title: String) -> UIMenuElement { one(title, "doc.on.doc", dd: ("DDCopyAction", "copy")) { UIPasteboard.general.string = words } }
        func person() -> UIMenuElement { one("Add to Contacts", "person.crop.circle.badge.plus", dd: ("DDAddToAddressBookAction", "add-to-contacts")) { unready("a person for the address book out of a text") as Void } }
        func message(_ to: String) -> UIMenuElement { one("Message", "message", by: "Messages", dd: ("DDTextMessageAction", "text-message")) { if let u = URL(string: "sms:" + to) { Self.open(u) } } }
        switch scheme {
        case "http", "https": return [one("Open Link", "safari", dd: ("DDOpenURLAction", "open-url")) { Self.open(u) }, reads("eyeglasses", dd: ("DDAddToReadingListAction", "add-to-reading-list")), one("Copy Link", "link", dd: ("DDCopyAction", "copy")) { UIPasteboard.general.url = u }, shares]
        case "mailto": return [MenuName(words), group(one("Email", "envelope", dd: ("DDSendMailAction", "send-mail")) { Self.open(u) }, message(words)), person(), copy("Copy Email")]
        case "tel": return [MenuName(words), group(one("Call", "phone", by: "Phone", dd: ("DDCallKitAudioAction", "call")) { Self.open(u) }, message(number)), person(), copy(isFound ? "Copy" : "Copy Phone Number")]
        default:
            guard (textStorage.attribute(Self.found, at: i.range.location, effectiveRange: nil) as? NSTextCheckingResult)?.resultType == .address else {
                unready("what the menu of a date, a flight or a parcel in a text has") as Void
                return [copy("Copy")]
            }
            func maps(_ k: String) { if let to = words.addingPercentEncoding(withAllowedCharacters: .alphanumerics), let u = URL(string: "http://maps.apple.com/?\(k)=\(to)") { Self.open(u) } }
            return [one("Get Directions", "arrow.triangle.turn.up.right.diamond", dd: ("DDDirectionsAction", "directions")) { maps("daddr") }, one("Open in Maps", "map", dd: ("DDOpenMapsAction", "open-maps")) { maps("q") }, person(), copy("Copy Address"), shares]
        }
    }
}
