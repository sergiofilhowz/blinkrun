@_spi(Modules) import QuartzCore
@_spi(Modules) import UIKit

// What a finger that stays does on a page: a link and a picture have a menu, of words the one under it is chosen, and a field shows what can be
// done with its words. What is there the page knows (`holding.kova`); the menus, the handles and the glass are the phone's. Apple hasn't been
// asked yet what its menus have and what the page hears meanwhile (ios-web-holds).

/// What the page has under a finger
struct UnderFinger {
    let hasWords: Bool, isField: Bool, frame: UInt32, link: URL?, picture: URL?, boxes: [CGRect]
    init(_ r: inout Reader) {
        let marks = r.byte()
        (hasWords, isField, frame) = (marks & 4 != 0, marks & 8 != 0, r.word())
        (link, picture) = (URL(string: r.text()), URL(string: r.text()))
        boxes = (0 ..< r.word()).map { _ in r.rect() }
    }
    var hasMenu: Bool { link != nil || picture != nil }
    var box: CGRect { boxes.reduce(.null) { $0.union($1) } }
}

@MainActor final class PageHolds: NSObject, UIContextMenuInteractionDelegate {
    private unowned let page: WKContentView
    private var web: WKWebView { page.web }
    private lazy var menu = UIContextMenuInteraction(delegate: self)
    init(_ p: WKContentView) {
        page = p
        super.init()
        menu.takes = { [weak self] in self?.held($0) }
        p.addInteraction(menu)
    }

    private enum Does { case nothing, chooses, places, comes }
    private var does = Does.nothing
    private func held(_ g: UIGestureRecognizer) {
        let p = g.location(in: page)
        switch g.state {
        case .began:
            (does, tap) = (.nothing, nil)
            let n = Pages.number()
            var o = Note(.holds, web.id)
            o.zoom = web.pageZoom
            o.word(n); o.long(p.x); o.long(p.y)
            guard var r = Pages.ask(o, n, within: 0.5) else { return }
            r.zoom = web.pageZoom
            let it = UnderFinger(&r)
            frame = it.frame
            if it.isField {
                // One that hasn't the keys yet gets them by the tap that this becomes as the finger leaves.
                does = writes(at: p) ? .places : .comes
                if does == .places { closes(); picks(.caret, p); look(at: p) }
            } else if it.hasMenu { opens(it) } else if it.hasWords, web.choosesWords {
                does = .chooses
                closes()
                picks(.word, p)
                look(at: p)
            }
        case .changed:
            guard does == .chooses || does == .places else { return }
            picks(does == .places ? .caret : .onToWord, p)
            look(at: p)
        default:
            look(at: nil)
            if g.state == .ended {
                switch does {
                case .places: picks(.caret, p, thenOffers: true)
                case .chooses: picks(.onToWord, p, thenOffers: true)
                case .comes: wants = CACurrentMediaTime() + 1
                case .nothing: break
                }
            }
            does = .nothing
        }
    }

    // MARK: A link, a picture

    private var lifted: (it: UnderFinger, info: WKContextMenuElementInfo)?
    private func opens(_ it: UnderFinger) {
        let info = WKContextMenuElementInfo(it.link)
        // The page's finger ends here.
        page.fingers.drops()
        lifted = (it, info)
        let usual = offers(it)
        func goes(_ c: UIContextMenuConfiguration?) {
            guard lifted?.info === info, page.window != nil else { return }
            menu.open(c ?? UIContextMenuConfiguration { UIMenu(title: it.link?.absoluteString ?? "", children: $0) }, usual)
        }
        if let d = web.uiDelegate { d.webView(web, contextMenuConfigurationForElement: info, completionHandler: goes) } else { goes(nil) }
    }
    private func offers(_ it: UnderFinger) -> [UIMenuElement] {
        func act(_ title: String, _ symbol: String, _ name: String, _ f: @escaping () -> Void) -> UIAction { UIAction(title: title, image: UIImage(systemName: symbol), identifier: .init("WKElementActionType" + name)) { _ in f() } }
        let web = web, page = page, at = CGPoint(x: it.boxes.first?.midX ?? 0, y: it.boxes.first?.midY ?? 0)
        var all: [UIMenuElement] = []
        if let url = it.link {
            all.append(act("Open", "safari", "Open") { page.fingers.taps(at) })
            if ["http", "https"].contains(url.scheme?.lowercased()) { all.append(act("Add to Reading List", "eyeglasses", "AddToReadingList") { unready("the reading list of a web page's menu") as Void }) }
            all.append(act("Copy", "doc.on.doc", "Copy") { UIPasteboard.general.items = [["public.url": url, "public.utf8-plain-text": url.absoluteString]] })
            all.append(act("Share…", "square.and.arrow.up", "Share") { web.shares([url], from: it.box) })
        } else {
            all.append(act("Share…", "square.and.arrow.up", "Share") { web.takes(pictureAt: at, it.frame) { web.shares([$0], from: it.box) } })
            if _Permissions.status("photos-add") != .denied { all.append(act("Save to Photos", "square.and.arrow.down", "SaveImage") { web.takes(pictureAt: at, it.frame) { UIImageWriteToSavedPhotosAlbum($0, nil, nil, nil) } }) }
            all.append(act("Copy", "doc.on.doc", "Copy") { web.takes(pictureAt: at, it.frame) { UIPasteboard.general.items = [["public.png": $0, "public.url": it.picture!]] } })
        }
        return all
    }
    func contextMenuInteraction(_ i: UIContextMenuInteraction, configurationForMenuAtLocation: CGPoint) -> UIContextMenuConfiguration? { nil }
    func contextMenuInteraction(_ i: UIContextMenuInteraction, previewForHighlightingMenuWithConfiguration: UIContextMenuConfiguration) -> UITargetedPreview? {
        guard let it = lifted?.it, !it.boxes.isEmpty else { return nil }
        let v = PagePart(page)
        v.frame = it.box
        page.addSubview(v)
        part = v
        let p = UIPreviewParameters(textLineRects: it.picture == nil ? it.boxes.map { NSValue(cgRect: $0.offsetBy(dx: -it.box.minX, dy: -it.box.minY)) } : [])
        if it.picture != nil { p.visiblePath = UIBezierPath(rect: v.bounds) }
        p.backgroundColor = web.underPageBackgroundColor
        return UITargetedPreview(view: v, parameters: p)
    }
    private var part: PagePart?
    func contextMenuInteraction(_ i: UIContextMenuInteraction, willDisplayMenuFor: UIContextMenuConfiguration, animator: (any UIContextMenuInteractionAnimating)?) {
        if let lifted { web.uiDelegate?.webView(web, contextMenuWillPresentForElement: lifted.info) }
    }
    func contextMenuInteraction(_ i: UIContextMenuInteraction, willPerformPreviewActionForMenuWith: UIContextMenuConfiguration, animator: any UIContextMenuInteractionCommitAnimating) {
        if let lifted { web.uiDelegate?.webView(web, contextMenuForElement: lifted.info, willCommitWithAnimator: animator) }
    }
    func contextMenuInteraction(_ i: UIContextMenuInteraction, willEndFor: UIContextMenuConfiguration, animator: (any UIContextMenuInteractionAnimating)?) {
        part?.removeFromSuperview()
        part = nil
        guard let was = lifted else { return }
        lifted = nil
        web.uiDelegate?.webView(web, contextMenuDidEndForElement: was.info)
    }

    // MARK: Words

    enum Pick: UInt8 { case word, onToWord, start, end, all, nothing, caret, tap }
    private var frame: UInt32 = 0
    /// What the page has said last: what is chosen, and its lines in the page; and of what is written into the caret and the words before that.
    struct Chosen {
        var words = "", before = "", isWritten = false, hasText = false, lines: [CGRect] = [], caret = CGRect.null, field = CGRect.null, ink: UIColor?
        var box: CGRect { lines.isEmpty ? caret : lines.reduce(.null) { $0.union($1) } }
    }
    private(set) var now = Chosen()
    private var ends: PageEnds?, caret: PageCaret?, loupe: Loupe?, isOpen = false, shut: CFTimeInterval = 0
    /// Until when what comes next opens the menu
    private var wants: CFTimeInterval = 0
    func picks(_ how: Pick, _ p: CGPoint = .zero, thenOffers: Bool = false) {
        web.tells(.picks) { n in n.byte(how.rawValue); n.word(frame); n.long(p.x); n.long(p.y) }
        if thenOffers { wants = CACurrentMediaTime() + 1 }
    }
    func chose(_ r: inout Reader) {
        let was = now
        now = Chosen()
        (frame, now.words, now.before) = (r.word(), r.text(), r.text())
        let marks = r.byte()
        (now.isWritten, now.hasText) = (marks & 1 != 0, marks & 2 != 0)
        if marks & 8 != 0 { now.ink = UIColor(red: r.real(), green: r.real(), blue: r.real(), alpha: r.real()) }
        if marks & 4 != 0 { now.caret = r.rect() }
        if now.isWritten { now.field = r.rect() }
        now.lines = (0 ..< r.word()).map { _ in r.rect() }
        shows()
        if now.before != was.before || now.hasText != was.hasText { Keyboard.looks() }
        // By where it is, not by what was written: nothing stands before it in any empty line. A finger may scroll it away.
        if was.caret != now.caret, was.field.minY == now.field.minY, page.isFirstResponder, !web.isMoving { web.keepsSeen(now.caret) }
        if CACurrentMediaTime() < wants, !now.box.isNull { wants = 0; offers() } else if was.box != now.box { closes() }
    }
    /// The caret and the handles are there while somebody has the use of them.
    func shows() {
        let writes = page.isFirstResponder && page.field != nil
        if writes, !now.caret.isNull {
            let c = caret ?? PageCaret()
            if caret == nil { caret = c; page.addSubview(c) }
            c.tintColor = now.ink
            c.frame = CGRect(x: now.caret.minX - 1, y: now.caret.minY, width: 2, height: now.caret.height)
        } else { caret?.removeFromSuperview(); caret = nil }
        guard !now.lines.isEmpty, writes || !now.isWritten, let w = page.window else { ends?.removeFromSuperview(); ends = nil; return }
        if let ends { return ends.setNeedsDisplay() }
        let e = PageEnds(self, page)
        ends = e
        e.frame = w.bounds
        w.addSubview(e)
    }
    /// The glass stands over the line that the finger is in.
    func look(at p: CGPoint?) {
        let all = now.lines.isEmpty ? [now.caret] : now.lines
        guard let p, let w = page.window, let l = all.min(by: { abs($0.midY - p.y) < abs($1.midY - p.y) }), !l.isNull, abs(l.midY - p.y) < 31 else { loupe?.goes(); loupe = nil; return }
        let g = loupe ?? Loupe()
        if loupe == nil { loupe = g; w.addSubview(g); g.comes() }
        g.at = page.convert(CGPoint(x: p.x, y: l.midY), to: w)
    }

    // MARK: The menu of words

    /// Where the finger came down, until it is more than a tap
    private var tap: CGPoint?
    func begins(_ p: CGPoint) { tap = p }
    func left(_ t: UITouch) {
        let to = t.location(in: nil), p = t.location(in: page)
        if let tap, hypot(to.x - tap.x, to.y - tap.y) < 10, writes(at: p) { tapped(p, t.tapCount) }
    }
    /// A tap has been the page's already, which puts the caret at a letter; of a field that had the keys it goes to an end of the word. Another one where the caret is opens the menu, or closes it, and two choose a word of a field.
    private func tapped(_ p: CGPoint, _ count: Int) {
        if count == 2 { return picks(.word, p, thenOffers: true) }
        if count == 1, !now.box.isNull { picks(.tap, p) }
        let was = now.caret, isShut = CACurrentMediaTime() - shut < 0.6
        guard !was.isNull, count == 1, !isOpen, !isShut else { return }
        // By then the page has said where it is now.
        Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { if let self, self.now.caret == was, self.page.isFirstResponder { self.offers() } }
        }
    }
    private func writes(at p: CGPoint) -> Bool { page.isFirstResponder && page.field != nil && now.field.contains(p) }
    func closes() { wants = 0; if isOpen { isOpen = false; Menus.close() } }
    func offers() {
        closes()
        func can(_ title: String, _ symbol: String, _ name: String) -> UIMenuElement? {
            let s = Selector(name)
            return web.canPerformAction(s, withSender: nil) ? UIAction(title: title, image: UIImage(systemName: symbol)) { [weak web] _ in
                switch name { case "cut:": web?.cut(nil); case "copy:": web?.copy(nil); case "paste:": web?.paste(nil); case "select:": web?.select(nil); default: web?.selectAll(nil) }
            } : nil
        }
        let some = !now.lines.isEmpty, seen = now.box.intersection(page.convert(web.bounds, from: web))
        var groups = [[can("Cut", "scissors", "cut:"), can("Copy", "doc.on.doc", "copy:"), now.isWritten ? can("Paste", "doc.on.clipboard", "paste:") : nil, now.isWritten ? can("Select", "character.cursor.ibeam", "select:") : nil, now.isWritten ? can("Select All", "character.textbox", "selectAll:") : nil].compactMap { $0 }]
        if now.isWritten { groups.append([UIMenu(title: "AutoFill", image: UIImage(systemName: "rectangle.and.pencil.and.ellipsis"), children: [Menus.later("AutoFill", "rectangle.and.pencil.and.ellipsis", "filling in by the system")])]) }
        if some, !page.isSecureTextEntry { groups += Menus.aboutWords }
        guard !seen.isNull, page.window != nil else { return }
        isOpen = true
        Menus.words(UIMenu(children: Menus.inline(groups)), at: seen, of: page, by: page) { [weak self] in self?.isOpen = false; self?.shut = CACurrentMediaTime() }
    }
    func edits(_ what: String) {
        web.givesPasteboard()
        web.tells(.edits) { $0.text(what) }
    }
}

/// A part of the page's picture by itself, which a menu lifts
private final class PagePart: UIView {
    private unowned let page: WKContentView
    init(_ p: WKContentView) { page = p; super.init(frame: .zero); isOpaque = false; isUserInteractionEnabled = false }
    required init?(coder: NSCoder) { unready() }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        list.save()
        list.clip(.rect(bounds))
        list.transform(CGAffineTransform(translationX: -frame.minX, y: -frame.minY))
        layer.away = true
        page.layer.writeOwn(into: list, scale: scale)
        layer.away = false
        list.restore()
    }
}

private final class PageCaret: UIView {
    init() { super.init(frame: .zero); isOpaque = false; isUserInteractionEnabled = false; isAccessibilityElement = false }
    required init?(coder: NSCoder) { unready() }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { Looks.caret(into: list, in: bounds.offsetBy(dx: 1, dy: 0), of: self) }
}

/// The handles at both ends of what is chosen, over all that is in the window
private final class PageEnds: UIView {
    private unowned let own: PageHolds, page: WKContentView
    init(_ o: PageHolds, _ p: WKContentView) { (own, page) = (o, p); super.init(frame: .zero); isOpaque = false; autoresizingMask = [.flexibleWidth, .flexibleHeight] }
    required init?(coder: NSCoder) { unready() }
    private var both: [CGRect?] {
        let room = convert(page.web.bounds, from: page.web).insetBy(dx: -2, dy: -2)
        func line(_ r: CGRect?, _ x: (CGRect) -> CGFloat) -> CGRect? { guard let r = r.map({ convert($0, from: page) }) else { return nil }; let l = CGRect(x: x(r), y: r.minY, width: 2, height: r.height); return room.contains(CGPoint(x: l.midX, y: l.midY)) ? l : nil }
        return [line(own.now.lines.first) { $0.minX }, line(own.now.lines.last) { $0.maxX - 1 }]
    }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { let b = both; Looks.handles(into: list, b[0], b[1], of: page, scale) }
    /// Which end a finger has, how far it is from the line there, and whether it has moved
    private var grip: (end: Int, by: CGPoint, moves: Bool)?
    private func near(_ p: CGPoint) -> (end: Int, by: CGPoint, moves: Bool)? {
        let b = both, far = [0, 1].map { i in b[i].map { hypot($0.midX - p.x, (i == 0 ? $0.minY - Looks.handleOff : $0.maxY + Looks.handleOff) - p.y) } ?? .infinity }, i = far[0] < far[1] ? 0 : 1
        return far[i] <= 22 ? (i, CGPoint(x: b[i]!.midX - p.x, y: b[i]!.midY - p.y), false) : nil
    }
    override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? { near(p) == nil ? nil : self }
    override func touchesBegan(_ t: Set<UITouch>, with event: UIEvent?) { if let p = t.first?.location(in: self) { grip = near(p) } }
    override func touchesMoved(_ t: Set<UITouch>, with event: UIEvent?) {
        guard let p = t.first?.location(in: self), let g = grip else { return }
        if !g.moves { grip!.moves = true; own.closes() }
        let at = page.convert(CGPoint(x: p.x + g.by.x, y: p.y + g.by.y), from: self)
        own.picks(g.end == 0 ? .start : .end, at)
        own.look(at: at)
    }
    private func lets(_ opens: Bool) { let moved = grip?.moves == true; grip = nil; own.look(at: nil); if opens, moved { own.offers() } }
    override func touchesEnded(_ t: Set<UITouch>, with event: UIEvent?) { lets(true) }
    override func touchesCancelled(_ t: Set<UITouch>, with event: UIEvent?) { lets(false) }
}

// MARK: The pasteboard, and what a menu does

extension WKWebView {
    /// What was copied elsewhere since the page has heard of it last
    func givesPasteboard() {
        let b = UIPasteboard.general
        guard isOpen, b.changeCount != pasted else { return }
        pasted = b.changeCount
        var all: [(String, [UInt8])] = []
        if let s = b.string { all.append(("text/plain", Array(s.utf8))) }
        if let h = b.data(forPasteboardType: "public.html") { all.append(("text/html", Array(h))) }
        if b.hasImages, let p = b.image?.pngData() { all.append(("image/png", Array(p))) }
        tells(.hasCopied) { n in n.word(UInt32(all.count)); for (k, d) in all { n.text(k); n.data(d) } }
    }
    /// A page has copied something, by a script or as somebody wanted it.
    func takesCopied(_ r: inout Reader) {
        let names = ["text/plain": "public.utf8-plain-text", "text/html": "public.html", "image/png": "public.png"], all = (0 ..< r.word()).map { _ in let k = r.text(); return (names[k] ?? k, r.data()) }
        UIPasteboard.general.items = all.isEmpty ? [] : [Dictionary(all.map { ($0.0, $0.0 == "public.utf8-plain-text" ? String(decoding: $0.1, as: UTF8.self) as Any : Data($0.1)) }) { $1 }]
        pasted = UIPasteboard.general.changeCount
    }
    func shares(_ all: [Any], from r: CGRect) {
        guard var c = window?.rootViewController else { return }
        while let over = c.presentedViewController { c = over }
        let s = UIActivityViewController(activityItems: all, applicationActivities: nil)
        s.popoverPresentationController?.sourceView = content
        s.popoverPresentationController?.sourceRect = r
        c.present(s, animated: true)
    }
}
