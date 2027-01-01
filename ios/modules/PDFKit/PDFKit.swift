@_exported import UIKit

// PDFs. Nothing reads one yet: opening a file that looks like one says so, and one that doesn't is refused as it is on a phone.

@MainActor @preconcurrency public final class PDFDocument: NSObject {
    public private(set) var documentURL: URL?
    private var pages: [PDFPage] = []
    public init?(url: URL) { guard let d = try? Data(contentsOf: url, options: .mappedIfSafe), d.prefix(1024).range(of: Data("%PDF-".utf8)) != nil else { return nil }; unready("reading a PDF") }
    public init?(data d: Data) { guard d.prefix(1024).range(of: Data("%PDF-".utf8)) != nil else { return nil }; unready("reading a PDF") }
    public override init() { super.init() }
    public var pageCount: Int { pages.count }
    public var isLocked: Bool { false }
    public var isEncrypted: Bool { false }
    public var string: String? { nil }
    public func unlock(withPassword: String) -> Bool { false }
    public func page(at i: Int) -> PDFPage? { pages.indices.contains(i) ? pages[i] : nil }
    public func index(for p: PDFPage) -> Int { pages.firstIndex { $0 === p } ?? NSNotFound }
    public func insert(_ p: PDFPage, at i: Int) { pages.insert(p, at: i); p.document = self }
    public func findString(_ s: String, withOptions: NSString.CompareOptions = []) -> [PDFSelection] { [] }
    public func dataRepresentation() -> Data? { unready("writing a PDF") }
}
@_foreign public enum PDFDisplayBox: Int, Sendable { case mediaBox, cropBox, bleedBox, trimBox, artBox }
@MainActor @preconcurrency open class PDFPage: NSObject { public fileprivate(set) weak var document: PDFDocument?; public override init() { super.init() }; open var string: String? { nil }; open var numberOfCharacters: Int { 0 }; open func bounds(for: PDFDisplayBox) -> CGRect { CGRect(x: 0, y: 0, width: 612, height: 792) }; open func selection(for r: NSRange) -> PDFSelection? { nil }; open func thumbnail(of: CGSize, for: PDFDisplayBox) -> UIImage { unready("a picture of a PDF's page") } }
@MainActor @preconcurrency public final class PDFSelection: NSObject { public var pages: [PDFPage] = [], color: UIColor?; public var string: String? { nil }; public func range(at: Int, on: PDFPage) -> NSRange { NSRange(location: NSNotFound, length: 0) }; public func bounds(for: PDFPage) -> CGRect { .zero } }
@_foreign public enum PDFDisplayMode: Int, Sendable { case singlePage, singlePageContinuous, twoUp, twoUpContinuous }
@_foreign public enum PDFDisplayDirection: Int, Sendable { case vertical, horizontal }
@_foreign public enum PDFThumbnailLayoutMode: Int, Sendable { case vertical, horizontal }
@MainActor @preconcurrency open class PDFView: UIView {
    open var document: PDFDocument? { didSet { currentPage = document?.page(at: 0) } }
    open private(set) var currentPage: PDFPage?
    open var displayMode = PDFDisplayMode.singlePageContinuous, displayDirection = PDFDisplayDirection.vertical, displaysPageBreaks = true, pageShadowsEnabled = true, pageBreakMargins = UIEdgeInsets.zero, autoScales = false, scaleFactor: CGFloat = 1, minScaleFactor: CGFloat = 0.1, maxScaleFactor: CGFloat = 5, highlightedSelections: [PDFSelection]?, isInMarkupMode = false
    open var scaleFactorForSizeToFit: CGFloat { 1 }
    open private(set) var currentSelection: PDFSelection?
    open func setCurrentSelection(_ s: PDFSelection?, animate: Bool) { currentSelection = s }
    open func clearSelection() { currentSelection = nil }
    open func go(to p: PDFPage) { currentPage = p }
    open func go(to s: PDFSelection) { currentPage = s.pages.first }
    open func usePageViewController(_ on: Bool, withViewOptions: [AnyHashable: Any]? = nil) {}
    open func layoutDocumentView() {}
}
@MainActor @preconcurrency open class PDFThumbnailView: UIView { open weak var pdfView: PDFView?; open var thumbnailSize = CGSize(width: 40, height: 40), layoutMode = PDFThumbnailLayoutMode.vertical, contentInset = UIEdgeInsets.zero }
extension NSNotification.Name { public nonisolated static let PDFViewPageChanged = NSNotification.Name("PDFViewChangedPage"), PDFViewScaleChanged = NSNotification.Name("PDFViewChangedScale"), PDFViewSelectionChanged = NSNotification.Name("PDFViewSelectionChanged"), PDFViewDocumentChanged = NSNotification.Name("PDFViewDocumentChanged") }
