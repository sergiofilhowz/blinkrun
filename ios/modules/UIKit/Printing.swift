import CoreGraphics
@_spi(Modules) import Foundation

// Printing: what puts words and views on pages, which an app also uses to make a PDF of them, and the screen that chooses a printer.
// There is no printer on this phone, as there is none at Apple's simulator, so nothing is ever printed from that screen.

@MainActor @preconcurrency open class UIPrintInfo: NSObject, NSCopying, NSCoding {
    @_foreign public nonisolated enum OutputType: Int, Sendable { case general, photo, grayscale, photoGrayscale }
    @_foreign public nonisolated enum Orientation: Int, Sendable { case portrait, landscape }
    @_foreign public nonisolated enum Duplex: Int, Sendable { case none, longEdge, shortEdge }
    public override convenience init() { self.init(dictionary: nil) }
    public required convenience init?(coder: NSCoder) { self.init(dictionary: coder.decodeObject(forKey: "UIPrintInfo") as? [AnyHashable: Any]) }
    open func encode(with c: NSCoder) { c.encode(dictionaryRepresentation, forKey: "UIPrintInfo") }
    open var printerID: String?, jobName = "", outputType = OutputType.general, orientation = Orientation.portrait, duplex = Duplex.none
    public class func printInfo() -> UIPrintInfo { UIPrintInfo(dictionary: nil) }
    public init(dictionary d: [AnyHashable: Any]?) {
        super.init()
        guard let d else { return }
        func number(_ k: String) -> Int { d[k] as? Int ?? 0 }
        (printerID, jobName) = (d["UIPrintInfoPrinterID"] as? String, d["UIPrintInfoJobName"] as? String ?? "")
        (outputType, orientation, duplex) = (OutputType(rawValue: number("UIPrintInfoOutputType")) ?? .general, Orientation(rawValue: number("UIPrintInfoOrientation")) ?? .portrait, Duplex(rawValue: number("UIPrintInfoDuplex")) ?? .none)
    }
    open var dictionaryRepresentation: [AnyHashable: Any] {
        var d: [AnyHashable: Any] = ["UIPrintInfoJobName": jobName, "UIPrintInfoOutputType": outputType.rawValue, "UIPrintInfoOrientation": orientation.rawValue, "UIPrintInfoDuplex": duplex.rawValue]
        d["UIPrintInfoPrinterID"] = printerID
        return d
    }
    open func copy(with zone: NSZone? = nil) -> Any { UIPrintInfo(dictionary: dictionaryRepresentation) }
}

/// A sheet of paper, and the part of it that a printer reaches
@MainActor @preconcurrency open class UIPrintPaper: NSObject {
    public let paperSize: CGSize, printableRect: CGRect
    init(_ s: CGSize, edge: CGFloat = 18) { (paperSize, printableRect) = (s, CGRect(origin: .zero, size: s).insetBy(dx: edge, dy: edge)) }
    /// What is used where nobody chose: Letter where that is usual, and A4 elsewhere
    static var usual: UIPrintPaper { UIPrintPaper(["US", "CA", "MX", "CL", "CO", "VE", "PH"].contains(Locale.current.region?.identifier ?? "US") ? CGSize(width: 612, height: 792) : CGSize(width: 595.28, height: 841.89)) }
    /// The smallest one that it fits on, whichever way round; or else the largest
    public class func bestPaper(forPageSize s: CGSize, withPapersFrom all: [UIPrintPaper]) -> UIPrintPaper {
        func holds(_ p: UIPrintPaper) -> Bool { let (a, b) = (p.paperSize, s); return min(a.width, a.height) >= min(b.width, b.height) - 0.5 && max(a.width, a.height) >= max(b.width, b.height) - 0.5 }
        let sorted = all.sorted { $0.paperSize.width * $0.paperSize.height < $1.paperSize.width * $1.paperSize.height }
        return sorted.first(where: holds) ?? sorted.last ?? .usual
    }
}

/// Puts something on as many pages as it needs.
@MainActor @preconcurrency open class UIPrintFormatter: NSObject, NSCopying {
    public fileprivate(set) weak var printPageRenderer: UIPrintPageRenderer?
    open var maximumContentHeight: CGFloat = 0, maximumContentWidth: CGFloat = 0, contentInsets = UIEdgeInsets.zero, perPageContentInsets = UIEdgeInsets.zero, startPage = 0
    public override init() { super.init() }
    open func removeFromPrintPageRenderer() { printPageRenderer?.leaves(self) }
    open var pageCount: Int { 0 }
    /// All of it is drawn there here.
    open var requiresMainThread: Bool { true }
    /// Where its content is on a page of the whole work. The space above the first and below the last is there once, the other on each page.
    open func rectForPage(at i: Int) -> CGRect {
        guard let r = printPageRenderer?.middle else { return .zero }
        var b = r.inset(by: perPageContentInsets)
        b = CGRect(x: b.minX + contentInsets.left, y: b.minY, width: max(0, b.width - contentInsets.left - contentInsets.right), height: max(0, b.height))
        if i == startPage { let t = min(b.height, contentInsets.top); b = CGRect(x: b.minX, y: b.minY + t, width: b.width, height: b.height - t) }
        if maximumContentWidth > 0 { b.size.width = min(b.width, maximumContentWidth) }
        if maximumContentHeight > 0 { b.size.height = min(b.height, maximumContentHeight) }
        return b
    }
    open func draw(in r: CGRect, forPageAt i: Int) {}
    open func copy(with zone: NSZone? = nil) -> Any { let f = blank(); (f.maximumContentHeight, f.maximumContentWidth, f.contentInsets, f.perPageContentInsets, f.startPage) = (maximumContentHeight, maximumContentWidth, contentInsets, perPageContentInsets, startPage); return f }
    fileprivate func blank() -> UIPrintFormatter { UIPrintFormatter() }
    /// The room that each page has, and how wide all are. Without a page there is nothing to fill.
    fileprivate var room: (first: CGFloat, next: CGFloat, width: CGFloat)? { let a = rectForPage(at: startPage), b = rectForPage(at: startPage + 1); return a.width > 0 && b.height > 0 ? (a.height, b.height, a.width) : nil }
}
/// Words
@MainActor @preconcurrency open class UISimpleTextPrintFormatter: UIPrintFormatter {
    open var text: String? { didSet { told = nil } }
    open var attributedText: NSAttributedString? { didSet { told = nil } }
    open var font: UIFont? { didSet { told = nil } }
    open var color: UIColor? { didSet { told = nil } }
    open var textAlignment = NSTextAlignment.natural { didSet { told = nil } }
    public init(text: String) { self.text = text; super.init() }
    public init(attributedText: NSAttributedString) { self.attributedText = attributedText; super.init() }
    private var told: (width: CGFloat, first: CGFloat, next: CGFloat, parts: [NSRange])?
    private var all: NSAttributedString {
        if let attributedText { return attributedText }
        let p = NSMutableParagraphStyle()
        p.alignment = textAlignment
        return NSAttributedString(string: text ?? "", attributes: [.font: font ?? .systemFont(ofSize: 12), .foregroundColor: color ?? .black, .paragraphStyle: p])
    }
    /// Whole lines, as many as a page has room for
    private var parts: [NSRange] {
        guard let room else { return [] }
        if let told, told.width == room.width, told.first == room.first, told.next == room.next { return told.parts }
        let s = all, l = s.lines(width: room.width)
        var out: [NSRange] = [], from = 0, top: CGFloat = 0
        for one in l.lines where one.range.lowerBound > from || out.isEmpty {
            let high = out.isEmpty ? room.first : room.next
            if one.top + one.height - top > high + 0.01, one.range.lowerBound > from { out.append(NSRange(location: from, length: one.range.lowerBound - from)); (from, top) = (one.range.lowerBound, one.top) }
        }
        if s.length > from || out.isEmpty { out.append(NSRange(location: from, length: s.length - from)) }
        told = (room.width, room.first, room.next, out)
        return out
    }
    open override var pageCount: Int { (all.length == 0 ? [] : parts).count }
    open override func draw(in r: CGRect, forPageAt i: Int) {
        let p = parts, n = i - startPage
        guard p.indices.contains(n) else { return }
        all.attributedSubstring(from: p[n]).draw(in: r)
    }
    fileprivate override func blank() -> UIPrintFormatter { let f = attributedText.map { UISimpleTextPrintFormatter(attributedText: $0) } ?? UISimpleTextPrintFormatter(text: text ?? ""); (f.font, f.color, f.textAlignment) = (font, color, textAlignment); return f }
}
/// HTML. Nothing in UIKit here reads it.
@MainActor @preconcurrency open class UIMarkupTextPrintFormatter: UIPrintFormatter {
    open var markupText: String?
    public init(markupText: String) { self.markupText = markupText; super.init() }
    open override var pageCount: Int { unready("HTML on paper") }
    open override func draw(in r: CGRect, forPageAt i: Int) { unready("HTML on paper") }
    fileprivate override func blank() -> UIPrintFormatter { UIMarkupTextPrintFormatter(markupText: markupText ?? "") }
}
/// A view as it is, cut where a page ends. The words of a text view go on as words do.
@MainActor @preconcurrency open class UIViewPrintFormatter: UIPrintFormatter {
    public let view: UIView
    @_spi(Modules) public init(_ v: UIView) { view = v; super.init() }
    private lazy var words: UISimpleTextPrintFormatter? = (view as? UITextView).map { UISimpleTextPrintFormatter(attributedText: $0.attributedText) }
    private func worded() -> UISimpleTextPrintFormatter? { guard let w = words else { return nil }; (w.printPageRenderer, w.startPage, w.contentInsets, w.perPageContentInsets, w.maximumContentWidth, w.maximumContentHeight) = (printPageRenderer, startPage, contentInsets, perPageContentInsets, maximumContentWidth, maximumContentHeight); return w }
    private var size: CGSize { (view as? UIScrollView)?.contentSize ?? view.bounds.size }
    /// One that is wider than the page is made smaller.
    private var scale: CGFloat { guard let room, size.width > room.width else { return 1 }; return room.width / size.width }
    open override var pageCount: Int {
        if let w = worded() { return w.pageCount }
        guard let room, size.height > 0 else { return 0 }
        let high = size.height * scale
        return high <= room.first ? 1 : 1 + Int(((high - room.first) / room.next - 0.001).rounded(.up))
    }
    open override func draw(in r: CGRect, forPageAt i: Int) {
        if let w = worded() { return w.draw(in: r, forPageAt: i) }
        guard let room, let c = UIGraphicsGetCurrentContext() else { return }
        let n = i - startPage, k = scale, top = n == 0 ? 0 : room.first + CGFloat(n - 1) * room.next
        c.saveGState()
        c.clip(to: r)
        c.translateBy(x: r.minX, y: r.minY - top)
        c.scaleBy(x: k, y: k)
        let was = (view as? UIScrollView)?.contentOffset
        c.translateBy(x: -(was?.x ?? 0), y: -(was?.y ?? 0))
        view.draw(CGRect(origin: was ?? .zero, size: size), for: self)
        c.restoreGState()
    }
    fileprivate override func blank() -> UIPrintFormatter { view.viewPrintFormatter() }
}

/// Draws the pages: its own, and what formatters fill of them.
@MainActor @preconcurrency open class UIPrintPageRenderer: NSObject {
    open var headerHeight: CGFloat = 0, footerHeight: CGFloat = 0
    open private(set) var paperRect = CGRect.zero
    open private(set) var printableRect = CGRect.zero
    private var all: [UIPrintFormatter] = []
    public override init() { super.init() }
    open var printFormatters: [UIPrintFormatter]? { get { all.isEmpty ? nil : all } set { all = newValue ?? []; for f in all { f.printPageRenderer = self } } }
    open func printFormattersForPage(at i: Int) -> [UIPrintFormatter]? { let some = all.filter { $0.startPage <= i && i < $0.startPage + $0.pageCount }; return some.isEmpty ? nil : some }
    open func addPrintFormatter(_ f: UIPrintFormatter, startingAtPageAt i: Int) { (f.startPage, f.printPageRenderer) = (i, self); all.removeAll { $0 === f }; all.append(f) }
    fileprivate func leaves(_ f: UIPrintFormatter) { all.removeAll { $0 === f }; f.printPageRenderer = nil }
    /// What the head and the foot of a page leave
    fileprivate var middle: CGRect { let r = printableRect; return CGRect(x: r.minX, y: r.minY + headerHeight, width: r.width, height: max(0, r.height - headerHeight - footerHeight)) }
    /// Nobody can say what paper there is but who prints; apps that make a PDF say it by its name.
    open override func setValue(_ v: Any?, forKey k: String) {
        let r = v as? CGRect ?? (v as? NSValue)?.cgRectValue
        switch k {
        case "paperRect": paperRect = r ?? .zero
        case "printableRect": printableRect = r ?? .zero
        default: super.setValue(v, forKey: k)
        }
    }
    func takes(_ p: UIPrintPaper) { (paperRect, printableRect) = (CGRect(origin: .zero, size: p.paperSize), p.printableRect) }
    open var numberOfPages: Int { all.map { $0.startPage + $0.pageCount }.max() ?? 0 }
    open func prepare(forDrawingPages r: NSRange) {}
    open func drawPage(at i: Int, in r: CGRect) {
        let p = printableRect
        if headerHeight > 0 { drawHeaderForPage(at: i, in: CGRect(x: p.minX, y: p.minY, width: p.width, height: headerHeight)) }
        drawContentForPage(at: i, in: middle)
        for f in printFormattersForPage(at: i) ?? [] { drawPrintFormatter(f, forPageAt: i) }
        if footerHeight > 0 { drawFooterForPage(at: i, in: CGRect(x: p.minX, y: p.maxY - footerHeight, width: p.width, height: footerHeight)) }
    }
    open func drawPrintFormatter(_ f: UIPrintFormatter, forPageAt i: Int) { f.draw(in: f.rectForPage(at: i), forPageAt: i) }
    open func drawHeaderForPage(at i: Int, in r: CGRect) {}
    open func drawContentForPage(at i: Int, in r: CGRect) {}
    open func drawFooterForPage(at i: Int, in r: CGRect) {}
    open func currentRenderingQuality(forRequested q: Int) -> Int { q }
}

@MainActor @preconcurrency open class UIPrinter: NSObject {
    public let url: URL
    public init(url u: URL) { url = u; super.init() }
    open var displayName: String { "" }
    open var displayLocation: String? { nil }
    open var makeAndModel: String? { nil }
    open var supportsColor: Bool { false }
    open var supportsDuplex: Bool { false }
    @_foreign("UIPrinterJobTypes") public nonisolated struct JobTypes: OptionSet, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let unknown = JobTypes([]), document = Self(rawValue: 1), envelope = Self(rawValue: 2), label = Self(rawValue: 4), photo = Self(rawValue: 8), receipt = Self(rawValue: 16), roll = Self(rawValue: 32), largeFormat = Self(rawValue: 64), postcard = Self(rawValue: 128)
    }
    /// When a printer of rolls cuts
    @_foreign("UIPrinterCutterBehavior") public nonisolated enum CutterBehavior: Int, Sendable { case noCut, printerDefault, cutAfterEachPage, cutAfterEachCopy, cutAfterEachJob }
    open var supportedJobTypes: JobTypes { .unknown }
    public convenience init(URL u: URL) { self.init(url: u) }
    open func contactPrinter(_ done: ((Bool) -> Void)? = nil) { DispatchQueue.main.async { done?(false) } }
}
@MainActor @preconcurrency public protocol UIPrintInteractionControllerDelegate: NSObjectProtocol {
    func printInteractionControllerParentViewController(_ c: UIPrintInteractionController) -> UIViewController?
    func printInteractionController(_ c: UIPrintInteractionController, choosePaper all: [UIPrintPaper]) -> UIPrintPaper
    func printInteractionControllerWillPresentPrinterOptions(_ c: UIPrintInteractionController)
    func printInteractionControllerDidPresentPrinterOptions(_ c: UIPrintInteractionController)
    func printInteractionControllerWillDismissPrinterOptions(_ c: UIPrintInteractionController)
    func printInteractionControllerDidDismissPrinterOptions(_ c: UIPrintInteractionController)
    func printInteractionControllerWillStartJob(_ c: UIPrintInteractionController)
    func printInteractionControllerDidFinishJob(_ c: UIPrintInteractionController)
    func printInteractionController(_ c: UIPrintInteractionController, cutLengthFor: UIPrintPaper) -> CGFloat
    func printInteractionController(_ c: UIPrintInteractionController, chooseCutterBehavior all: [Any]) -> UIPrinter.CutterBehavior
}
extension UIPrintInteractionControllerDelegate {
    public func printInteractionControllerParentViewController(_ c: UIPrintInteractionController) -> UIViewController? { nil }
    public func printInteractionController(_ c: UIPrintInteractionController, choosePaper all: [UIPrintPaper]) -> UIPrintPaper { all.first ?? .usual }
    public func printInteractionControllerWillPresentPrinterOptions(_ c: UIPrintInteractionController) {}
    public func printInteractionControllerDidPresentPrinterOptions(_ c: UIPrintInteractionController) {}
    public func printInteractionControllerWillDismissPrinterOptions(_ c: UIPrintInteractionController) {}
    public func printInteractionControllerDidDismissPrinterOptions(_ c: UIPrintInteractionController) {}
    public func printInteractionControllerWillStartJob(_ c: UIPrintInteractionController) {}
    public func printInteractionControllerDidFinishJob(_ c: UIPrintInteractionController) {}
    public func printInteractionController(_ c: UIPrintInteractionController, cutLengthFor p: UIPrintPaper) -> CGFloat { p.paperSize.height }
    public func printInteractionController(_ c: UIPrintInteractionController, chooseCutterBehavior all: [Any]) -> UIPrinter.CutterBehavior { .printerDefault }
}
@MainActor @preconcurrency open class UIPrintInteractionController: NSObject {
    public typealias CompletionHandler = (UIPrintInteractionController, Bool, (any Error)?) -> Void
    public static let shared = UIPrintInteractionController()
    public class var isPrintingAvailable: Bool { true }
    public class var printableUTIs: Set<String> { ["com.adobe.pdf", "public.jpeg", "public.png", "public.tiff", "public.heic", "com.compuserve.gif", "com.microsoft.bmp"] }
    public class func canPrint(_ d: Data) -> Bool { d.starts(with: Data("%PDF".utf8)) || UIImage(data: d) != nil }
    public class func canPrint(_ u: URL) -> Bool { (try? Data(contentsOf: u)).map(canPrint) ?? false }
    open var printInfo: UIPrintInfo?, showsNumberOfCopies = true, showsPageRange = true, showsPaperSelectionForLoadedPapers = false, showsPaperOrientation = true
    open weak var delegate: (any UIPrintInteractionControllerDelegate)?
    open private(set) var printPaper: UIPrintPaper?
    /// One of these says what is printed; the last one that is set does.
    open var printPageRenderer: UIPrintPageRenderer? { didSet { if printPageRenderer != nil { (printFormatter, printingItem, printingItems) = (nil, nil, nil) } } }
    open var printFormatter: UIPrintFormatter? { didSet { if printFormatter != nil { (printPageRenderer, printingItem, printingItems) = (nil, nil, nil) } } }
    open var printingItem: Any? { didSet { if printingItem != nil { (printPageRenderer, printFormatter, printingItems) = (nil, nil, nil) } } }
    open var printingItems: [Any]? { didSet { if printingItems != nil { (printPageRenderer, printFormatter, printingItem) = (nil, nil, nil) } } }

    /// The pages that there are to see
    fileprivate func sheets(lying: Bool? = nil) -> [UIImage] {
        let lying = lying ?? (printInfo?.orientation == .landscape)
        func drawn(_ r: UIPrintPageRenderer) -> [UIImage] {
            let all = [UIPrintPaper.usual, UIPrintPaper(CGSize(width: 595.28, height: 841.89)), UIPrintPaper(CGSize(width: 612, height: 792))], p = delegate?.printInteractionController(self, choosePaper: all) ?? all[0]
            printPaper = p
            // What the app has said of the paper itself holds.
            if r.paperRect == .zero || r.paperRect == gave { r.takes(lying ? UIPrintPaper(CGSize(width: p.paperSize.height, height: p.paperSize.width)) : p); gave = r.paperRect }
            let n = min(r.numberOfPages, 20), b = r.paperRect
            guard n > 0, b.width > 0 else { return [] }
            r.prepare(forDrawingPages: NSRange(location: 0, length: n))
            return (0..<n).map { i in UIGraphicsImageRenderer(size: b.size).image { c in UIColor.white.setFill(); c.fill(b); r.drawPage(at: i, in: b) } }
        }
        func pictures(_ one: Any) -> [UIImage] {
            if let i = one as? UIImage { return [i] }
            guard let d = one as? Data ?? (one as? URL).flatMap({ try? Data(contentsOf: $0) }) else { return [] }
            guard let p = CGDataProvider(data: d as CFData).flatMap({ CGPDFDocument($0) }) else { return UIImage(data: d).map { [$0] } ?? [] }
            return (1...max(1, min(20, p.numberOfPages))).compactMap { p.page(at: $0) }.map { page in
                let b = page.getBoxRect(.cropBox)
                return UIGraphicsImageRenderer(size: b.size).image { c in UIColor.white.setFill(); c.fill(CGRect(origin: .zero, size: b.size)); c.cgContext.translateBy(x: -b.minX, y: b.maxY); c.cgContext.scaleBy(x: 1, y: -1); c.cgContext.drawPDFPage(page) }
            }
        }
        if let printPageRenderer { return drawn(printPageRenderer) }
        if let printFormatter { let r = UIPrintPageRenderer(); r.addPrintFormatter(printFormatter, startingAtPageAt: 0); return drawn(r) }
        return (printingItems ?? printingItem.map { [$0] } ?? []).flatMap(pictures)
    }
    private weak var screen: UIViewController?
    private var gave: CGRect?
    @discardableResult open func present(animated: Bool, completionHandler done: CompletionHandler? = nil) -> Bool { opens(nil, .zero, nil, animated, done) }
    @discardableResult open func present(from r: CGRect, in v: UIView, animated: Bool, completionHandler done: CompletionHandler? = nil) -> Bool { opens(v, r, nil, animated, done) }
    @discardableResult open func present(from b: UIBarButtonItem, animated: Bool, completionHandler done: CompletionHandler? = nil) -> Bool { opens(nil, .zero, b, animated, done) }
    private func opens(_ v: UIView?, _ r: CGRect, _ b: UIBarButtonItem?, _ animated: Bool, _ done: CompletionHandler?) -> Bool {
        let all = sheets()
        guard !all.isEmpty, screen == nil, let root = (v?.window ?? UIWindow.seen.last { !($0 is Board.Pane) && $0 !== Keyboard.window })?.rootViewController else { return false }
        let c = PrintScreen(all, self) { [self] in
            delegate?.printInteractionControllerWillDismissPrinterOptions(self)
            screen?.presentingViewController?.dismiss(animated: true) { [self] in gone(done) }
        }
        let n = UINavigationController(rootViewController: c)
        c.left = { [self] in gone(done) }
        screen = n
        delegate?.printInteractionControllerWillPresentPrinterOptions(self)
        (delegate?.printInteractionControllerParentViewController(self) ?? sequence(first: root) { $0.presentedViewController }.reversed().first!).present(n, animated: animated) { [self] in delegate?.printInteractionControllerDidPresentPrinterOptions(self) }
        return true
    }
    private func gone(_ done: CompletionHandler?) { screen = nil; delegate?.printInteractionControllerDidDismissPrinterOptions(self); done?(self, false, nil) }
    open func dismiss(animated: Bool) { (screen as? UINavigationController)?.viewControllers.first.map { ($0 as! PrintScreen).closes() } }
    /// Nothing answers at that address.
    @discardableResult open func print(to p: UIPrinter, completionHandler done: CompletionHandler? = nil) -> Bool { let e = NSError(domain: "UIPrintErrorDomain", code: 4, userInfo: [NSLocalizedDescriptionKey: "Printer is not reachable"]); DispatchQueue.main.async { [self] in done?(self, false, e) }; return true }
}
public let UIPrintErrorDomain = "UIPrintErrorDomain"

/// The options of the system's, and under them the pages as they would be. What is chosen shows on those.
private final class PrintScreen: UITableViewController {
    private var pages: [UIImage], own: UIPrintInteractionController
    let closes: () -> Void
    var left: () -> Void = {}
    private var copies = 1, scale = 100, lies: Bool
    private let under = Under()
    private enum Row { case printer, copies, range, paper, way, scale, layout }
    private var rows: [[Row]] { [[.printer], (own.showsNumberOfCopies ? [.copies] : []) + (own.showsPageRange ? [.range] : []) + [.paper] + (own.showsPaperOrientation ? [.way] : []) + [.scale], [.layout]] }
    init(_ p: [UIImage], _ c: UIPrintInteractionController, _ f: @escaping () -> Void) { (pages, own, closes, lies) = (p, c, f, c.printInfo?.orientation == .landscape); super.init(style: .insetGrouped); title = String(system: "Options") }
    required init?(coder: NSCoder) { nil }
    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { [unowned self] _ in closes() })
        let p = UIBarButtonItem(image: UIImage(systemName: "printer")), s = UIBarButtonItem(systemItem: .action, primaryAction: UIAction { [unowned self] _ in present(UIActivityViewController(activityItems: pages, applicationActivities: nil), animated: true) })
        (p.style, p.isEnabled, p.accessibilityLabel) = (.done, false, String(system: "Print"))
        (p.sharesBackground, s.sharesBackground) = (false, false)
        navigationItem.rightBarButtonItems = [p, s]
        tableView.sectionFooterHeight = 0
        under.show(pages, scale)
    }
    override func viewDidAppear(_ a: Bool) { super.viewDidAppear(a); lays() }
    override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); lays() }
    /// The pages lie over the end of the list, which goes on under them.
    private func lays() {
        guard let v = navigationController?.view else { return }
        if under.superview == nil { v.addSubview(under); tableView.contentInset.bottom = 308 - view.safeAreaInsets.bottom }
        under.frame = CGRect(x: 0, y: v.bounds.height - 308, width: v.bounds.width, height: 308)
        under.isHidden = navigationController?.topViewController !== self
    }
    override func leftByHand() { left() }
    override func numberOfSections(in t: UITableView) -> Int { rows.count }
    override func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { rows[s].count }
    override func tableView(_ t: UITableView, heightForRowAt i: IndexPath) -> CGFloat { rows[i.section][i.row] == .layout ? 220 / 3 : 53 }
    override func tableView(_ t: UITableView, heightForHeaderInSection s: Int) -> CGFloat { s == 0 ? 16 : 35 }
    override func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell {
        let row = rows[i.section][i.row], c = UITableViewCell(style: row == .layout ? .subtitle : .value1, reuseIdentifier: nil)
        func says(_ n: String, _ d: String? = nil, goes: Bool = false) { (c.textLabel!.text, c.detailTextLabel!.text, c.accessoryType, c.selectionStyle) = (n, d, goes ? .disclosureIndicator : .none, goes ? .default : .none) }
        switch row {
        case .printer: says(String(system: "Printer"), String(system: "No Printer Selected"), goes: true)
        case .copies: says(String(system: "Copies")); c.accessoryView = Number(copies, 1...99, by: 1, "") { [unowned self] in copies = $0 }
        case .range: says(String(system: "Range"), pages.count == 1 ? String(system: "Page {0}", 1) : String(system: "All {0} Pages", pages.count))
        case .paper: says(String(system: "Paper Size"), own.printPaper.map { abs($0.paperSize.width - 612) < 1 ? "US Letter" : abs($0.paperSize.width - 595.28) < 1 ? "A4" : "\(Int($0.paperSize.width)) \u{d7} \(Int($0.paperSize.height))" } ?? (UIPrintPaper.usual.paperSize.width == 612 ? "US Letter" : "A4"), goes: true)
        case .way:
            says(String(system: "Orientation"), String(system: lies ? "Landscape" : "Portrait"))
            let s = UISegmentedControl(items: ["arrow.up.and.person.rectangle.portrait", "arrow.up.and.person.rectangle.turn.right"].map { UIImage(systemName: $0) ?? UIImage() })
            (s.frame, s.selectedSegmentIndex) = (CGRect(x: 0, y: 0, width: 262 / 3, height: 32), lies ? 1 : 0)
            s.addAction(UIAction { [unowned self, unowned s, unowned c] _ in
                lies = s.selectedSegmentIndex == 1
                c.detailTextLabel!.text = String(system: lies ? "Landscape" : "Portrait")
                pages = own.sheets(lying: lies)
                under.show(pages, scale)
            }, for: .valueChanged)
            c.accessoryView = s
        case .scale: says(String(system: "Scaling")); c.accessoryView = Number(scale, 1...1000, by: 1, "%") { [unowned self] in scale = $0; under.show(pages, scale) }
        case .layout: says(String(system: "Layout"), String(system: "1 page per sheet"), goes: true); c.detailTextLabel!.textColor = .secondaryLabel
        }
        return c
    }
    override func tableView(_ t: UITableView, didSelectRowAt i: IndexPath) {
        t.deselectRow(at: i, animated: true)
        switch rows[i.section][i.row] {
        case .printer: break
        case .paper: unready("the paper of a printer, where there is none")
        case .layout: unready("several pages on a sheet of paper")
        default: return
        }
        let c = UIViewController()
        c.title = String(system: "Printer")
        var none = UIContentUnavailableConfiguration.empty()
        (none.image, none.text, none.secondaryText) = (UIImage(systemName: "printer"), String(system: "No Printers Found"), "There is no printer where this phone is.")
        c.contentUnavailableConfiguration = none
        navigationController?.pushViewController(c, animated: true)
        lays()
    }
    /// A number that is written or counted
    private final class Number: UIView, UITextFieldDelegate {
        private let field = UITextField(), stepper = UIStepper(), sign: String, told: (Int) -> Void
        init(_ n: Int, _ r: ClosedRange<Int>, by: Int, _ sign: String, _ f: @escaping (Int) -> Void) {
            (self.sign, told) = (sign, f)
            super.init(frame: CGRect(x: 0, y: 0, width: 178, height: 32))
            (stepper.minimumValue, stepper.maximumValue, stepper.stepValue, stepper.value) = (Double(r.lowerBound), Double(r.upperBound), Double(by), Double(n))
            stepper.frame.origin = CGPoint(x: 84, y: 0)
            (field.frame, field.textAlignment, field.keyboardType, field.backgroundColor, field.delegate) = (CGRect(x: 0, y: 0, width: 76, height: 32), .center, .numberPad, .secondarySystemBackground, self)
            (field.layer.cornerRadius, field.layer.borderWidth, field.layer.borderColor) = (5, 1 / 3, UIColor.separator.cgColor)
            stepper.addAction(UIAction { [unowned self] _ in says() }, for: .valueChanged)
            [field, stepper].forEach(addSubview)
            field.text = "\(n)\(sign)"
        }
        required init?(coder: NSCoder) { nil }
        private func says() { field.text = "\(Int(stepper.value))\(sign)"; told(Int(stepper.value)) }
        func textFieldDidEndEditing(_ f: UITextField) { if let n = Double((f.text ?? "").filter(\.isNumber)) { stepper.value = n }; says() }
    }
    /// The pages beside one another, each with its number over its foot
    private final class Under: UIView {
        private let scroll = UIScrollView(), line = UIView()
        init() {
            super.init(frame: .zero)
            (backgroundColor, line.backgroundColor) = (.systemBackground, .separator)
            [scroll, line].forEach(addSubview)
        }
        required init?(coder: NSCoder) { nil }
        private var all: [(UIView, UILabel, CGSize)] = []
        func show(_ pages: [UIImage], _ percent: Int) {
            all.forEach { $0.0.removeFromSuperview() }
            all = pages.enumerated().map { i, p in
                let v = UIView(), one = UIImageView(image: p), l = UILabel(), k = min(242 / max(1, p.size.height), 242 / max(1, p.size.width)), size = CGSize(width: (p.size.width * k).rounded(), height: (p.size.height * k).rounded())
                (v.backgroundColor, v.layer.shadowOpacity, v.layer.shadowRadius, v.layer.shadowOffset) = (.white, 0.14, 8, .zero)
                let inside = UIView(frame: CGRect(origin: .zero, size: size)), z = CGFloat(percent) / 100
                inside.clipsToBounds = true
                one.frame = CGRect(x: 0, y: 0, width: size.width * z, height: size.height * z)
                inside.addSubview(one)
                (l.text, l.font, l.textColor, l.textAlignment, l.backgroundColor, l.clipsToBounds) = (String(system: "Page {0} of {1}", i + 1, pages.count), .systemFont(ofSize: 15, weight: .medium), UIColor(white: 0, alpha: 0.6), .center, UIColor(white: 245 / 255, alpha: 1), true)
                l.layer.cornerRadius = 16
                let wide = l.intrinsicContentSize.width + 22
                l.frame = CGRect(x: (size.width - wide) / 2, y: size.height - 48, width: wide, height: 32)
                [inside, l].forEach(v.addSubview)
                scroll.addSubview(v)
                return (v, l, size)
            }
            setNeedsLayout()
        }
        override func layoutSubviews() {
            super.layoutSubviews()
            (scroll.frame, line.frame) = (bounds, CGRect(x: 0, y: -1, width: bounds.width, height: 1))
            let wide = all.reduce(CGFloat(all.count - 1) * 16) { $0 + $1.2.width }
            var x = max(16, (bounds.width - wide) / 2)
            for (v, _, s) in all { v.frame = CGRect(x: x, y: 16 + (242 - s.height) / 2, width: s.width, height: s.height); x += s.width + 16 }
            scroll.contentSize = CGSize(width: max(bounds.width, x), height: bounds.height)
        }
    }
}
