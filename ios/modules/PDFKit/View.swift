import CoreGraphics
import QuartzCore
import UIKit

// A view for a document: its pages below each other, beside each other or one at a time. Only those that can be seen have a view of their own.

@_foreign public enum PDFDisplayMode: Int, Sendable { case singlePage, singlePageContinuous, twoUp, twoUpContinuous }
@_foreign public enum PDFDisplayDirection: Int, Sendable { case vertical, horizontal }
@_foreign public enum PDFInterpolationQuality: Int, Sendable { case none, low, high }
@_foreign public struct PDFAreaOfInterest: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let pageArea = Self(rawValue: 1), textArea = Self(rawValue: 2), annotationArea = Self(rawValue: 4), linkArea = Self(rawValue: 8), controlArea = Self(rawValue: 16), textFieldArea = Self(rawValue: 32), iconArea = Self(rawValue: 64), popupArea = Self(rawValue: 128), imageArea = Self(rawValue: 256), anyArea = Self(rawValue: Int.max)
}
extension NSNotification.Name {
    public nonisolated static let PDFViewPageChanged = NSNotification.Name("PDFViewChangedPage"), PDFViewScaleChanged = NSNotification.Name("PDFViewChangedScale"), PDFViewSelectionChanged = NSNotification.Name("PDFViewChangedSelection"), PDFViewDocumentChanged = NSNotification.Name("PDFViewChangedDocument")
    public nonisolated static let PDFViewChangedHistory = NSNotification.Name("PDFViewChangedHistory"), PDFViewDisplayModeChanged = NSNotification.Name("PDFViewDisplayModeChanged"), PDFViewDisplayBoxChanged = NSNotification.Name("PDFViewDisplayBoxChanged"), PDFViewVisiblePagesChanged = NSNotification.Name("PDFViewVisiblePagesChanged")
    public nonisolated static let PDFViewAnnotationHit = NSNotification.Name("PDFViewAnnotationHit"), PDFViewAnnotationWillHit = NSNotification.Name("PDFViewAnnotationWillHit"), PDFViewCopyPermission = NSNotification.Name("PDFViewCopyPermission"), PDFViewPrintPermission = NSNotification.Name("PDFViewPrintPermission")
}
@MainActor @preconcurrency public protocol PDFViewDelegate: NSObjectProtocol {
    func pdfViewWillClick(onLink v: PDFView, with u: URL)
    func pdfViewParentViewController() -> UIViewController
    func pdfViewPerformFind(_ v: PDFView)
    func pdfViewPerformGo(toPage v: PDFView)
    func pdfViewOpenPDF(_ v: PDFView, forRemoteGoToAction a: PDFActionRemoteGoTo)
}
extension PDFViewDelegate {
    public func pdfViewWillClick(onLink v: PDFView, with u: URL) { UIApplication.shared.open(u) }
    public func pdfViewParentViewController() -> UIViewController { UIViewController() }
    public func pdfViewPerformFind(_ v: PDFView) {}
    public func pdfViewPerformGo(toPage v: PDFView) {}
    public func pdfViewOpenPDF(_ v: PDFView, forRemoteGoToAction a: PDFActionRemoteGoTo) {}
}
@MainActor @preconcurrency public protocol PDFPageOverlayViewProvider: NSObjectProtocol {
    func pdfView(_ v: PDFView, overlayViewFor p: PDFPage) -> UIView?
    func pdfView(_ v: PDFView, willDisplayOverlayView o: UIView, for p: PDFPage)
    func pdfView(_ v: PDFView, willEndDisplayingOverlayView o: UIView, for p: PDFPage)
}
extension PDFPageOverlayViewProvider {
    public func pdfView(_ v: PDFView, willDisplayOverlayView o: UIView, for p: PDFPage) {}
    public func pdfView(_ v: PDFView, willEndDisplayingOverlayView o: UIView, for p: PDFPage) {}
}

private final class PDFScrollView: UIScrollView {}
private final class PDFDocumentView: UIView {}
/// A page on white, with what is selected on it.
private final class PDFPageView: UIView {
    let page: PDFPage
    weak var home: PDFView?
    var over: UIView?
    init(_ p: PDFPage, _ h: PDFView) { (page, home) = (p, h); super.init(frame: .zero); backgroundColor = .white; isOpaque = true }
    required init?(coder: NSCoder) { nil }
    override func draw(_ r: CGRect) {
        guard let home, let c = UIGraphicsGetCurrentContext() else { return }
        let s = page.size(home.displayBox)
        guard s.width > 0, s.height > 0 else { return }
        c.saveGState()
        c.translateBy(x: 0, y: bounds.height)
        c.scaleBy(x: bounds.width / s.width, y: -bounds.height / s.height)
        home.draw(page, to: c)
        c.concatenate(page.transform(for: home.displayBox))
        for x in (home.highlightedSelections ?? []) + (home.currentSelection.map { [$0] } ?? []) { c.setBlendMode(.multiply); x.draw(for: page, into: c, usual: x === home.currentSelection ? PDFSelection.active : UIColor(red: 1, green: 0.9, blue: 0.2, alpha: 0.6)) }
        home.drawPagePost(page, to: c)
        c.restoreGState()
    }
    override func layoutSubviews() { super.layoutSubviews(); over?.frame = bounds }
}

@MainActor @preconcurrency open class PDFView: UIView, UIScrollViewDelegate, UIGestureRecognizerDelegate, UIEditMenuInteractionDelegate, UITextFieldDelegate {
    private let scroll = PDFScrollView(), content = PDFDocumentView()
    private var frames: [CGRect] = [], shown: [Int: PDFPageView] = [:], laid = CGSize.zero, watches: [any NSObjectProtocol] = []
    public weak var delegate: (any PDFViewDelegate)?
    public weak var pageOverlayViewProvider: (any PDFPageOverlayViewProvider)?
    public override init(frame: CGRect) { super.init(frame: frame); begin() }
    public required init?(coder c: NSCoder) { super.init(coder: c); begin() }
    private func begin() {
        backgroundColor = .secondarySystemBackground
        clipsToBounds = true
        scroll.delegate = self
        scroll.addSubview(content)
        addSubview(scroll)
        (scroll.minimumZoomScale, scroll.maximumZoomScale) = (minScaleFactor, maxScaleFactor)
        addGestureRecognizer(tap)
        addGestureRecognizer(press)
        addInteraction(menu)
        let n = NotificationCenter.default
        watches = [n.addObserver(forName: PDFDocument.pagesChanged, object: nil, queue: nil) { [weak self] m in MainActor.assumeIsolated { if let self, m.object as AnyObject? === self.document { self.again() } } },
                   n.addObserver(forName: PDFPage.looksNew, object: nil, queue: nil) { [weak self] m in MainActor.assumeIsolated { if let self, let p = m.object as? PDFPage { self.annotationsChanged(on: p) } } },
                   n.addObserver(forName: .PDFDocumentDidUnlock, object: nil, queue: nil) { [weak self] m in MainActor.assumeIsolated { if let self, m.object as AnyObject? === self.document { self.again() } } }]
    }
    deinit { for w in watches { NotificationCenter.default.removeObserver(w) } }
    private func tell(_ n: NSNotification.Name, _ about: [AnyHashable: Any]? = nil) { NotificationCenter.default.post(name: n, object: self, userInfo: about) }

    // MARK: What it shows, and how

    open var document: PDFDocument? {
        didSet {
            guard document !== oldValue else { return }
            (currentSelection, highlightedSelections, back, ahead) = (nil, nil, [], [])
            last = document?.page(at: 0)
            again()
            tell(.PDFViewDocumentChanged)
            tell(.PDFViewPageChanged)
        }
    }
    open var displayMode = PDFDisplayMode.singlePageContinuous { didSet { if displayMode != oldValue { again(); tell(.PDFViewDisplayModeChanged) } } }
    open var displayDirection = PDFDisplayDirection.vertical { didSet { if displayDirection != oldValue { again() } } }
    open var displaysPageBreaks = true { didSet { again() } }
    open var pageBreakMargins = UIEdgeInsets(top: 4.75, left: 4, bottom: 4.75, right: 4) { didSet { again() } }
    open var displayBox = PDFDisplayBox.cropBox { didSet { if displayBox != oldValue { again(); tell(.PDFViewDisplayBoxChanged) } } }
    open var displaysAsBook = false { didSet { again() } }
    open var displaysRTL = false { didSet { again() } }
    open var pageShadowsEnabled = true { didSet { again() } }
    open var interpolationQuality = PDFInterpolationQuality.high, enableDataDetectors = false, isInMarkupMode = false, acceptsDraggedFiles = false
    open var isFindInteractionEnabled = false { didSet { if isFindInteractionEnabled { unready("the bar for finding words in a PDFView") } } }
    public private(set) var isUsingPageViewController = false
    /// A page at a time, turned by a finger.
    open func usePageViewController(_ on: Bool, withViewOptions: [AnyHashable: Any]? = nil) { guard on != isUsingPageViewController else { return }; isUsingPageViewController = on; scroll.isPagingEnabled = on; again() }
    private var pairs: Bool { displayMode == .twoUp || displayMode == .twoUpContinuous }
    private var goesOn: Bool { isUsingPageViewController || displayMode == .singlePageContinuous || displayMode == .twoUpContinuous }
    /// Pages that are seen together, in the order that they come.
    private var rows: [[Int]] {
        let n = document?.pageCount ?? 0
        guard pairs else { return (0..<n).map { [$0] } }
        let first = displaysAsBook ? [[0]].filter { _ in n > 0 } : []
        return first + stride(from: first.count, to: n, by: 2).map { Array($0..<min($0 + 2, n)) }
    }

    // MARK: Where each page is

    open var documentView: UIView? { document == nil ? nil : content }
    private func again() { laid = .zero; frames = []; setNeedsLayout() }
    open func layoutDocumentView() { again(); layoutIfNeeded() }
    open override func layoutSubviews() {
        super.layoutSubviews()
        if scroll.frame != bounds { scroll.frame = bounds }
        guard bounds.size != laid, bounds.width > 0, bounds.height > 0 else { return show() }
        let page = currentPage
        laid = bounds.size
        lay()
        if autoScales { scale(scaleFactorForSizeToFit, told: true) }
        if isUsingPageViewController { lay(); center() }
        show()
        if let p = page, document?.index(for: p) != 0 { move(to: p, animated: false) }
    }
    private func room(_ row: [Int]) -> CGSize {
        let s = row.compactMap { document?.page(at: $0)?.size(displayBox) }, m = displaysPageBreaks ? pageBreakMargins : .zero
        return CGSize(width: s.reduce(0) { $0 + $1.width + m.left + m.right }, height: (s.map(\.height).max() ?? 0) + m.top + m.bottom)
    }
    private func lay() {
        let all = rows, m = displaysPageBreaks ? pageBreakMargins : .zero, across = displayDirection == .horizontal && goesOn
        frames = [CGRect](repeating: .zero, count: document?.pageCount ?? 0)
        var at: CGFloat = 0, rooms = all.map(room)
        // One page alone has the whole view for itself.
        let k = scroll.zoomScale
        if isUsingPageViewController { rooms = rooms.map { _ in CGSize(width: bounds.width / k, height: bounds.height / k) } }
        let only = goesOn ? nil : all.firstIndex { $0.contains(document.map { d in last.map { d.index(for: $0) } ?? 0 } ?? 0) }
        let wide = rooms.map(\.width).max() ?? 0, high = rooms.map(\.height).max() ?? 0
        var size = CGSize.zero
        for (i, row) in all.enumerated() where only == nil || only == i {
            let r = rooms[i], full = row.reduce(0) { $0 + (document!.page(at: $1)!.size(displayBox).width + m.left + m.right) }
            var x = across ? at + (r.width - full) / 2 : ((only == nil ? wide : r.width) - full) / 2
            let y = across ? 0 : at, tall = across ? high : r.height
            for p in displaysRTL ? row.reversed() : row {
                let s = document!.page(at: p)!.size(displayBox)
                frames[p] = CGRect(x: x + m.left, y: y + (isUsingPageViewController || across ? (tall - s.height) / 2 : m.top), width: s.width, height: s.height)
                x += s.width + m.left + m.right
            }
            at += across ? r.width : r.height
            size = across ? CGSize(width: at, height: high) : CGSize(width: only == nil ? wide : r.width, height: at)
        }
        content.bounds = CGRect(origin: .zero, size: size)
        content.frame = CGRect(x: 0, y: 0, width: (size.width * k).rounded(.up), height: (size.height * k).rounded(.up))
        scroll.contentSize = content.frame.size
        center()
        for v in shown.values { end(v) }
        shown = [:]
    }
    private func end(_ v: PDFPageView) { if let o = v.over { pageOverlayViewProvider?.pdfView(self, willEndDisplayingOverlayView: o, for: v.page) }; v.removeFromSuperview() }
    /// What is smaller than the view lies in its middle.
    private func center() {
        let f = content.frame.size, x = max(0, (bounds.width - f.width) / 2), y = max(0, (bounds.height - f.height) / 2)
        if content.frame.origin != CGPoint(x: x, y: y) { content.frame.origin = CGPoint(x: x, y: y) }
    }
    private var seen: CGRect { scroll.convert(CGRect(origin: scroll.contentOffset, size: bounds.size), to: content) }
    private func show() {
        guard let document, !frames.isEmpty else { for v in shown.values { end(v) }; shown = [:]; return }
        let r = seen, now = frames.indices.filter { !frames[$0].isEmpty && frames[$0].intersects(r) }
        guard Set(now) != Set(shown.keys) else { return told() }
        for (i, v) in shown where !now.contains(i) { end(v); shown[i] = nil }
        for i in now where shown[i] == nil {
            guard let p = document.page(at: i) else { continue }
            let v = PDFPageView(p, self)
            v.frame = frames[i]
            if pageShadowsEnabled, displaysPageBreaks { (v.layer.shadowColor, v.layer.shadowOpacity, v.layer.shadowRadius, v.layer.shadowOffset) = (UIColor.black.cgColor, 0.3, 3, CGSize(width: 0, height: 1)) }
            content.addSubview(v)
            shown[i] = v
            if let o = pageOverlayViewProvider?.pdfView(self, overlayViewFor: p) { v.over = o; o.frame = v.bounds; pageOverlayViewProvider?.pdfView(self, willDisplayOverlayView: o, for: p); v.addSubview(o) }
        }
        tell(.PDFViewVisiblePagesChanged)
        told()
    }
    open var visiblePages: [PDFPage] { layoutIfNeeded(); return shown.keys.sorted().compactMap { document?.page(at: $0) } }
    open func rowSize(for p: PDFPage) -> CGSize { guard let i = document?.index(for: p), let r = rows.first(where: { $0.contains(i) }) else { return .zero }; let s = room(r); return CGSize(width: s.width * scaleFactor, height: s.height * scaleFactor) }
    open func annotationsChanged(on p: PDFPage) { for v in shown.values where v.page === p { v.setNeedsDisplay() } }
    /// For who draws pages in another way, or more on them.
    open func draw(_ p: PDFPage, to c: CGContext) { p.draw(with: displayBox, to: c) }
    open func drawPagePost(_ p: PDFPage, to c: CGContext) {}

    // MARK: How large

    private var factor: CGFloat = 1
    open var scaleFactor: CGFloat { get { factor } set { autoScales = false; scale(newValue, told: true) } }
    open var minScaleFactor: CGFloat = 0.1 { didSet { scroll.minimumZoomScale = minScaleFactor; if factor < minScaleFactor { scale(minScaleFactor, told: true) } } }
    open var maxScaleFactor: CGFloat = 20 { didSet { scroll.maximumZoomScale = maxScaleFactor; if factor > maxScaleFactor { scale(maxScaleFactor, told: true) } } }
    open var autoScales = false { didSet { if autoScales, !oldValue { setNeedsLayout(); if laid != .zero { scale(scaleFactorForSizeToFit, told: true) } } } }
    /// The widest row fills the view; a page that stands alone is seen as a whole.
    open var scaleFactorForSizeToFit: CGFloat {
        let all = rows.map(room)
        guard !all.isEmpty, bounds.width > 0, bounds.height > 0 else { return 1 }
        let w = bounds.width / max(1, all.map(\.width).max()!), h = bounds.height / max(1, all.map(\.height).max()!)
        return isUsingPageViewController || !goesOn ? min(w, h) : displayDirection == .horizontal ? h : w
    }
    private func scale(_ k: CGFloat, told: Bool) {
        let k = max(minScaleFactor, min(k, maxScaleFactor)), was = factor
        factor = k
        if scroll.zoomScale != k { scroll.zoomScale = k }
        center()
        if told, was != k { tell(.PDFViewScaleChanged) }
        show()
    }
    open var canZoomIn: Bool { factor < maxScaleFactor }
    open var canZoomOut: Bool { factor > minScaleFactor }
    @objc open func zoomIn(_ sender: Any?) { if canZoomIn { scaleFactor = factor * 2.squareRoot() } }
    @objc open func zoomOut(_ sender: Any?) { if canZoomOut { scaleFactor = factor / 2.squareRoot() } }
    public func viewForZooming(in v: UIScrollView) -> UIView? { isUsingPageViewController ? nil : content }
    public func scrollViewDidZoom(_ v: UIScrollView) { if v.isZooming { autoScales = false }; let was = factor; factor = v.zoomScale; center(); if was != factor { tell(.PDFViewScaleChanged) }; show() }
    public func scrollViewDidScroll(_ v: UIScrollView) { if laid != .zero { show() } }

    // MARK: Which page

    private var last: PDFPage?
    /// The one that has most of the view.
    private func told() {
        guard goesOn, let document else { return }
        let r = seen, most = shown.keys.sorted().max { let (a, b) = (frames[$0].intersection(r), frames[$1].intersection(r)); return a.width * a.height < b.width * b.height }
        if let most, let p = document.page(at: most), p !== last { last = p; tell(.PDFViewPageChanged) }
    }
    open var currentPage: PDFPage? { last }
    private func move(to p: PDFPage, at q: CGPoint? = nil, animated: Bool) {
        guard let i = document?.index(for: p), i != NSNotFound else { return }
        layoutIfNeeded()
        if !goesOn {
            guard last !== p else { return }
            last = p
            again()
            layoutIfNeeded()
            tell(.PDFViewPageChanged)
            return
        }
        guard frames.indices.contains(i), laid != .zero else { last = p; return }
        let m = displaysPageBreaks ? pageBreakMargins : .zero
        var at = content.convert(CGPoint(x: frames[i].minX - m.left, y: frames[i].minY - m.top), to: scroll)
        if isUsingPageViewController { let k = displayDirection == .horizontal ? bounds.width : bounds.height, n = CGFloat(rows.firstIndex { $0.contains(i) } ?? 0); at = displayDirection == .horizontal ? CGPoint(x: n * k, y: 0) : CGPoint(x: 0, y: n * k) }
        else if let q {
            let t = p.transform(for: displayBox), b = p.bounds(for: displayBox), s = p.size(displayBox), none = kPDFDestinationUnspecifiedValue
            let z = CGPoint(x: q.x == none ? b.minX : q.x, y: q.y == none ? b.maxY : q.y).applying(t), w = content.convert(CGPoint(x: frames[i].minX + z.x, y: frames[i].minY + s.height - z.y), to: scroll)
            at = CGPoint(x: q.x == none ? scroll.contentOffset.x : w.x, y: q.y == none ? at.y : w.y)
        }
        let most = CGPoint(x: max(0, scroll.contentSize.width - bounds.width), y: max(0, scroll.contentSize.height - bounds.height))
        scroll.setContentOffset(CGPoint(x: max(0, min(at.x, most.x)), y: max(0, min(at.y, most.y))), animated: animated)
        show()
        if last !== p { last = p; tell(.PDFViewPageChanged) }
    }
    private var back: [PDFDestination] = [], ahead: [PDFDestination] = []
    private func remember() { if let d = currentDestination { back.append(d); ahead = []; tell(.PDFViewChangedHistory) } }
    open func go(to p: PDFPage) { remember(); move(to: p, animated: false) }
    open func go(to d: PDFDestination) { guard let p = d.page else { return }; remember(); if d.zoom != kPDFDestinationUnspecifiedValue, d.zoom > 0 { scaleFactor = d.zoom }; move(to: p, at: d.point, animated: false) }
    open func go(to s: PDFSelection) { guard let p = s.pages.first else { return }; go(to: s.bounds(for: p), on: p) }
    open func go(to r: CGRect, on p: PDFPage) { remember(); move(to: p, at: CGPoint(x: r.minX, y: r.maxY), animated: false) }
    private func step(_ by: Int) -> PDFPage? {
        guard let document, let last else { return nil }
        let i = document.index(for: last), all = rows
        guard let r = all.firstIndex(where: { $0.contains(i) }), all.indices.contains(r + by) else { return nil }
        return document.page(at: all[r + by][0])
    }
    open var canGoToFirstPage: Bool { document.map { d in last.map { d.index(for: $0) > 0 } ?? false } ?? false }
    open var canGoToLastPage: Bool { document.map { d in last.map { d.index(for: $0) < d.pageCount - 1 } ?? false } ?? false }
    open var canGoToNextPage: Bool { step(1) != nil }
    open var canGoToPreviousPage: Bool { step(-1) != nil }
    @objc open func goToFirstPage(_ sender: Any?) { if let p = document?.page(at: 0) { go(to: p) } }
    @objc open func goToLastPage(_ sender: Any?) { if let d = document, let p = d.page(at: d.pageCount - 1) { go(to: p) } }
    @objc open func goToNextPage(_ sender: Any?) { if let p = step(1) { go(to: p) } }
    @objc open func goToPreviousPage(_ sender: Any?) { if let p = step(-1) { go(to: p) } }
    open var canGoBack: Bool { !back.isEmpty }
    open var canGoForward: Bool { !ahead.isEmpty }
    @objc open func goBack(_ sender: Any?) { guard let d = back.popLast(), let p = d.page else { return }; if let now = currentDestination { ahead.append(now) }; move(to: p, at: d.point, animated: false); tell(.PDFViewChangedHistory) }
    @objc open func goForward(_ sender: Any?) { guard let d = ahead.popLast(), let p = d.page else { return }; if let now = currentDestination { back.append(now) }; move(to: p, at: d.point, animated: false); tell(.PDFViewChangedHistory) }
    /// The upper left corner of what is seen.
    open var currentDestination: PDFDestination? { guard let last else { return nil }; return PDFDestination(page: last, at: convert(CGPoint(x: 0, y: 0), to: last)) }

    // MARK: From the view to a page, and back

    open func page(for p: CGPoint, nearest: Bool) -> PDFPage? {
        layoutIfNeeded()
        let q = convert(p, to: content)
        if let i = frames.indices.first(where: { frames[$0].contains(q) }) { return document?.page(at: i) }
        guard nearest else { return nil }
        func far(_ f: CGRect) -> CGFloat { hypot(max(f.minX - q.x, 0, q.x - f.maxX), max(f.minY - q.y, 0, q.y - f.maxY)) }
        return frames.indices.filter { !frames[$0].isEmpty }.min { far(frames[$0]) < far(frames[$1]) }.flatMap { document?.page(at: $0) }
    }
    private func way(_ p: PDFPage) -> (CGRect, CGAffineTransform)? {
        layoutIfNeeded()
        guard let i = document?.index(for: p), frames.indices.contains(i) else { return nil }
        // From the page to where it lies among the others, its y going down.
        return (frames[i], p.transform(for: displayBox).concatenating(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: frames[i].minX, ty: frames[i].maxY)))
    }
    open func convert(_ q: CGPoint, to p: PDFPage) -> CGPoint { way(p).map { convert(q, to: content).applying($0.1.inverted()) } ?? q }
    open func convert(_ r: CGRect, to p: PDFPage) -> CGRect { way(p).map { convert(r, to: content).applying($0.1.inverted()) } ?? r }
    open func convert(_ q: CGPoint, from p: PDFPage) -> CGPoint { way(p).map { convert(q.applying($0.1), from: content) } ?? q }
    open func convert(_ r: CGRect, from p: PDFPage) -> CGRect { way(p).map { convert(r.applying($0.1), from: content) } ?? r }
    open var findInteraction: UIFindInteraction { unready("the bar for finding words in a PDFView") }
    open func areaOfInterest(forMouse e: UIEvent) -> PDFAreaOfInterest { e.allTouches?.first.map { areaOfInterest(for: $0.location(in: self)) } ?? [] }
    open func areaOfInterest(for q: CGPoint) -> PDFAreaOfInterest {
        guard let p = page(for: q, nearest: false) else { return [] }
        let z = convert(q, to: p)
        var all: PDFAreaOfInterest = [.pageArea]
        if p.characterIndex(at: z) != NSNotFound { all.insert(.textArea) }
        if let a = p.annotation(at: z) { all.insert(.annotationArea); if a.type == "Link" { all.insert(.linkArea) }; if a.type == "Widget" { all.insert(a.widgetFieldType == .text ? .textFieldArea : .controlArea) }; if a.type == "Text" { all.insert(.iconArea) }; if a.type == "Popup" { all.insert(.popupArea) } }
        return all
    }

    // MARK: What is selected

    public private(set) var currentSelection: PDFSelection?
    open var highlightedSelections: [PDFSelection]? { didSet { for v in shown.values { v.setNeedsDisplay() } } }
    open func setCurrentSelection(_ s: PDFSelection?, animate: Bool) { guard s !== currentSelection else { return }; currentSelection = s; for v in shown.values { v.setNeedsDisplay() }; tell(.PDFViewSelectionChanged) }
    open func clearSelection() { setCurrentSelection(nil, animate: false) }
    open override func selectAll(_ sender: Any?) { setCurrentSelection(document?.selectionForEntireDocument, animate: false) }
    @objc open func scrollSelectionToVisible(_ sender: Any?) { if let s = currentSelection { go(to: s) } }
    open override func copy(_ sender: Any?) {
        guard document?.allowsCopying != false else { return tell(.PDFViewCopyPermission) }
        if let s = currentSelection?.string { UIPasteboard.general.string = s }
    }

    // MARK: Fingers

    private lazy var tap: UITapGestureRecognizer = { let t = UITapGestureRecognizer(target: self, action: #selector(tapped)); t.cancelsTouchesInView = false; return t }()
    private lazy var press = UILongPressGestureRecognizer(target: self, action: #selector(pressed))
    private lazy var menu = UIEditMenuInteraction(delegate: self)
    private var from: (PDFPage, CGPoint)?
    @objc private func tapped(_ g: UITapGestureRecognizer) {
        let q = g.location(in: self)
        if currentSelection != nil { clearSelection() }
        guard let p = page(for: q, nearest: false), let a = p.annotation(at: convert(q, to: p)) else { return }
        tell(.PDFViewAnnotationHit, ["PDFAnnotationHit": a])
        if a.type == "Widget" { field(a, p) } else if let x = a.action { perform(x) }
    }
    open func perform(_ a: PDFAction) {
        switch a {
        case let a as PDFActionURL: if let u = a.url { if let delegate { delegate.pdfViewWillClick(onLink: self, with: u) } else { UIApplication.shared.open(u) } }
        case let a as PDFActionGoTo: go(to: a.destination)
        case let a as PDFActionRemoteGoTo: delegate?.pdfViewOpenPDF(self, forRemoteGoToAction: a)
        case let a as PDFActionNamed:
            switch a.name { case .nextPage: goToNextPage(nil); case .previousPage: goToPreviousPage(nil); case .firstPage: goToFirstPage(nil); case .lastPage: goToLastPage(nil); case .goBack: goBack(nil); case .goForward: goForward(nil); case .zoomIn: zoomIn(nil); case .zoomOut: zoomOut(nil); case .find: delegate?.pdfViewPerformFind(self); case .goToPage: delegate?.pdfViewPerformGo(toPage: self); default: break }
        case let a as PDFActionResetForm:
            for p in (0..<(document?.pageCount ?? 0)).compactMap({ document!.page(at: $0) }) { for f in p.annotations where f.type == "Widget" { let named = a.fields.map { $0.contains(f.fieldName ?? "") } ?? a.fieldsIncludedAreCleared; if named == a.fieldsIncludedAreCleared { if f.widgetFieldType == .button { f.buttonWidgetState = .offState } else { f.widgetStringValue = f.widgetDefaultStringValue } } } }
        default: break
        }
    }
    @objc private func pressed(_ g: UILongPressGestureRecognizer) {
        let q = g.location(in: self)
        switch g.state {
        case .began:
            guard let p = page(for: q, nearest: false), let w = p.selectionForWord(at: convert(q, to: p)) else { return }
            from = (p, convert(q, to: p))
            setCurrentSelection(w, animate: true)
        case .changed: if let from, let p = page(for: q, nearest: true), let s = document?.selection(from: from.0, at: from.1, to: p, at: convert(q, to: p)) { setCurrentSelection(s, animate: false) }
        case .ended: if from != nil { from = nil; _ = becomeFirstResponder(); menu.presentEditMenu(with: UIEditMenuConfiguration(identifier: nil, sourcePoint: q)) }
        default: from = nil
        }
    }
    open override var canBecomeFirstResponder: Bool { true }
    public func editMenuInteraction(_ i: UIEditMenuInteraction, menuFor c: UIEditMenuConfiguration, suggestedActions: [UIMenuElement]) -> UIMenu? {
        guard currentSelection != nil else { return nil }
        return UIMenu(children: [UIAction(title: "Copy") { [weak self] _ in self?.copy(nil) }, UIAction(title: "Select All") { [weak self] _ in self?.selectAll(nil) }])
    }
    public func editMenuInteraction(_ i: UIEditMenuInteraction, targetRectFor c: UIEditMenuConfiguration) -> CGRect { guard let s = currentSelection, let p = s.pages.first else { return .null }; return convert(s.bounds(for: p), from: p) }

    // MARK: Fields of a form

    private var writes: (UITextField, PDFAnnotation)?
    private func field(_ a: PDFAnnotation, _ p: PDFPage) {
        guard !a.isReadOnly else { return }
        switch a.widgetFieldType {
        case .button where a.widgetControlType == .pushButtonControl: if let x = a.action { perform(x) }
        case .button:
            if a.buttonWidgetState == .onState { if a.widgetControlType == .checkBoxControl || a.allowsToggleToOff { a.buttonWidgetState = .offState } } else { a.buttonWidgetState = .onState }
            annotationsChanged(on: p)
        case .text:
            guard !a.isMultiline else { unready("writing more than one line into a field of a PDF") }
            let f = UITextField(frame: convert(a.bounds, from: p))
            (f.text, f.font, f.textColor, f.backgroundColor, f.isSecureTextEntry, f.textAlignment, f.delegate) = (a.widgetStringValue, (a.font ?? .systemFont(ofSize: 12)).withSize(max(4, (a.font?.pointSize ?? 0) == 0 ? min(12, a.bounds.height * 0.7) : a.font!.pointSize) * scaleFactor), a.fontColor ?? .black, .white, a.isPasswordField, a.alignment, self)
            addSubview(f)
            writes = (f, a)
            f.becomeFirstResponder()
        case .choice:
            choose(a.choices ?? []) { i in a.widgetStringValue = (a.values ?? [])[i]; self.annotationsChanged(on: p) }
        default: break
        }
    }
    private func choose(_ all: [String], _ done: @escaping (Int) -> Void) {
        let s = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)
        for (i, t) in all.enumerated() { s.addAction(UIAlertAction(title: t, style: .default) { _ in done(i) }) }
        s.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        sequence(first: self as UIResponder, next: \.next).lazy.compactMap { $0 as? UIViewController }.first { _ in true }?.present(s, animated: true)
    }
    public func textFieldShouldReturn(_ f: UITextField) -> Bool { f.resignFirstResponder(); return true }
    public func textField(_ f: UITextField, shouldChangeCharactersIn r: NSRange, replacementString s: String) -> Bool { guard let n = writes?.1.maximumLength, n > 0 else { return true }; return (f.text ?? "").utf16.count - r.length + s.utf16.count <= n }
    public func textFieldDidEndEditing(_ f: UITextField) { guard let w = writes, w.0 === f else { return }; writes = nil; w.1.widgetStringValue = f.text; f.removeFromSuperview() }
}

@_foreign public enum PDFThumbnailLayoutMode: Int, Sendable { case vertical, horizontal }
public nonisolated let PDFThumbnailViewDocumentEditedNotification = NSNotification.Name("PDFThumbnailViewDocumentEdited")
/// Small pictures of the pages in a row; a finger on one goes there.
@MainActor @preconcurrency open class PDFThumbnailView: UIView {
    open weak var pdfView: PDFView? { didSet { watch(); setNeedsLayout() } }
    open var thumbnailSize = CGSize(width: 40, height: 40) { didSet { clear() } }
    open var layoutMode = PDFThumbnailLayoutMode.vertical { didSet { clear() } }
    open var contentInset = UIEdgeInsets.zero { didSet { clear() } }
    open var selectedPages: [PDFPage]? { pdfView?.currentPage.map { [$0] } }
    private let scroll = UIScrollView()
    private var all: [UIImageView] = [], watches: [any NSObjectProtocol] = []
    public override init(frame: CGRect) { super.init(frame: frame); begin() }
    public required init?(coder c: NSCoder) { super.init(coder: c); begin() }
    private func begin() { addSubview(scroll); addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped))) }
    deinit { for w in watches { NotificationCenter.default.removeObserver(w) } }
    private func watch() {
        for w in watches { NotificationCenter.default.removeObserver(w) }
        watches = [NSNotification.Name.PDFViewPageChanged, .PDFViewDocumentChanged].map { n in NotificationCenter.default.addObserver(forName: n, object: pdfView, queue: nil) { [weak self] _ in MainActor.assumeIsolated { if n == .PDFViewDocumentChanged { self?.clear() } else { self?.mark() } } } }
        clear()
    }
    private func clear() { all.forEach { $0.removeFromSuperview() }; all = []; setNeedsLayout() }
    open override func layoutSubviews() {
        super.layoutSubviews()
        scroll.frame = bounds
        guard let d = pdfView?.document else { return }
        let gap: CGFloat = 4, down = layoutMode == .vertical
        if all.count != d.pageCount { clear(); all = (0..<d.pageCount).map { let v = UIImageView(image: d.page(at: $0)!.thumbnail(of: thumbnailSize, for: pdfView!.displayBox)); scroll.addSubview(v); return v } }
        var at = down ? contentInset.top : contentInset.left
        for v in all { let s = v.image!.size; v.frame = down ? CGRect(x: (bounds.width - s.width) / 2, y: at, width: s.width, height: s.height) : CGRect(x: at, y: (bounds.height - s.height) / 2, width: s.width, height: s.height); at += (down ? s.height : s.width) + gap }
        let end = at - gap + (down ? contentInset.bottom : contentInset.right)
        scroll.contentSize = down ? CGSize(width: bounds.width, height: end) : CGSize(width: end, height: bounds.height)
        mark()
    }
    private func mark() { guard let v = pdfView, let d = v.document, let p = v.currentPage else { return }; let i = d.index(for: p); for (k, t) in all.enumerated() { (t.layer.borderWidth, t.layer.borderColor) = (k == i ? 2 : 0, UIColor.tintColor.cgColor) } }
    @objc private func tapped(_ g: UITapGestureRecognizer) { let q = g.location(in: scroll); if let i = all.firstIndex(where: { $0.frame.contains(q) }), let p = pdfView?.document?.page(at: i) { pdfView?.go(to: p) } }
}
