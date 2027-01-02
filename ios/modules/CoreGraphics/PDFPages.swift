import Foundation

// A context whose marks become pages of a file.

/// Where bytes go that Core Graphics makes.
public final class CGDataConsumer {
    private let take: ([UInt8]) -> Void, end: () -> Void
    private var ended = false
    public init?(data: CFMutableData) { let to = data as NSMutableData; (take, end) = ({ to.append(Data($0)) }, {}) }
    public init?(url: CFURL) { let all = NSMutableData(), u = url as URL; (take, end) = ({ all.append(Data($0)) }, { try? (all as Data).write(to: u) }) }
    public init?(info: UnsafeMutableRawPointer?, cbks: UnsafePointer<CGDataConsumerCallbacks>) {
        let c = cbks.pointee
        guard let put = c.putBytes else { return nil }
        (take, end) = ({ b in _ = b.withUnsafeBytes { put(info, $0.baseAddress!, b.count) } }, { c.releaseConsumer?(info) })
    }
    @_spi(Modules) public func put(_ b: [UInt8]) { if !b.isEmpty { take(b) } }
    func finish() { if !ended { ended = true; end() } }
    deinit { finish() }
}
public typealias CGDataConsumerPutBytesCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeRawPointer, Int) -> Int
public typealias CGDataConsumerReleaseInfoCallback = @convention(c) (UnsafeMutableRawPointer?) -> Void
public struct CGDataConsumerCallbacks {
    public var putBytes: CGDataConsumerPutBytesCallback?, releaseConsumer: CGDataConsumerReleaseInfoCallback?
    public init(putBytes: CGDataConsumerPutBytesCallback?, releaseConsumer: CGDataConsumerReleaseInfoCallback?) { (self.putBytes, self.releaseConsumer) = (putBytes, releaseConsumer) }
}

public nonisolated let kCGPDFContextMediaBox = "MediaBox" as CFString, kCGPDFContextCropBox = "CropBox" as CFString, kCGPDFContextBleedBox = "BleedBox" as CFString, kCGPDFContextTrimBox = "TrimBox" as CFString, kCGPDFContextArtBox = "ArtBox" as CFString
public nonisolated let kCGPDFContextTitle = "Title" as CFString, kCGPDFContextAuthor = "Author" as CFString, kCGPDFContextSubject = "Subject" as CFString, kCGPDFContextKeywords = "Keywords" as CFString, kCGPDFContextCreator = "Creator" as CFString
public nonisolated let kCGPDFContextOwnerPassword = "kCGPDFContextOwnerPassword" as CFString, kCGPDFContextUserPassword = "kCGPDFContextUserPassword" as CFString, kCGPDFContextEncryptionKeyLength = "kCGPDFContextEncryptionKeyLength" as CFString
public nonisolated let kCGPDFContextAllowsPrinting = "kCGPDFContextAllowsPrinting" as CFString, kCGPDFContextAllowsCopying = "kCGPDFContextAllowsCopying" as CFString, kCGPDFContextAccessPermissions = "kCGPDFContextAccessPermissions" as CFString
public nonisolated let kCGPDFContextOutputIntent = "kCGPDFContextOutputIntent" as CFString, kCGPDFContextOutputIntents = "kCGPDFContextOutputIntents" as CFString, kCGPDFContextCreateLinearizedPDF = "kCGPDFContextCreateLinearizedPDF" as CFString, kCGPDFContextCreatePDFA = "kCGPDFContextCreatePDFA" as CFString

/// The file that a context makes, page by page.
final class PDFPages {
    private let out: PDFOutput, to: CGDataConsumer?, usual: CGRect, teller: PDFTeller.Kept, info: [String: PDFThing]
    private var pages: [PDFThing] = [], sizes: [String: CGRect] = [:], notes: [PDFThing] = [], places: [String: PDFThing] = [:], about: Data?
    private(set) var isOpen = false, isOver = false
    /// What can be seen of the page that is open, or of those that say nothing else.
    var box: CGRect { sizes["MediaBox"] ?? usual }
    private lazy var root = out.number()
    private lazy var tree = out.number()
    /// Without somebody who takes it, it is a part of what another puts together.
    init(_ c: CGDataConsumer?, _ b: CGRect, _ said: [String: Any], into o: PDFOutput = PDFOutput()) {
        (out, to, usual, teller) = (o, c, b.standardized, PDFTeller.Kept())
        guard c != nil else { info = [:]; return }
        out.lock(said)
        var all: [String: PDFThing] = [:]
        let now = PDFFile.date(Date())
        (all["Producer"], all["CreationDate"], all["ModDate"]) = (.words(PDFOutput.maker), now, now)
        for k in ["Title", "Author", "Subject", "Creator"] { if let s = said[k] as? String { all[k] = .words(s) } }
        if let k = said["Keywords"] { all["Keywords"] = .words((k as? [String])?.joined(separator: ", ") ?? "\(k)") }
        info = all
    }
    func begin(_ said: [String: Any]) {
        sizes = [:]
        for k in ["MediaBox", "CropBox", "BleedBox", "TrimBox", "ArtBox"] {
            if let r = said[k] as? CGRect { sizes[k] = r.standardized }
            else if let d = said[k] as? Data, d.count == MemoryLayout<CGRect>.size { sizes[k] = d.withUnsafeBytes { $0.loadUnaligned(as: CGRect.self) }.standardized }
        }
        (isOpen, notes) = (true, [])
    }
    func end(_ marks: DisplayList, high: CGFloat) {
        guard isOpen else { return }
        isOpen = false
        let t = PDFTeller(out, seen: box, high: high)
        t.kept = teller
        let (text, needs) = t.page(marks)
        var page: [String: PDFThing] = ["Type": .name("Page"), "Parent": .ref(tree, 0), "Resources": needs, "Contents": out.put([:], text), "MediaBox": .box(box)]
        for (k, r) in sizes { page[k] = .box(r) }
        if !notes.isEmpty { page["Annots"] = .list(PDFList(notes)) }
        pages.append(out.put(.dict(PDFDict(page)), as: here))
        next = nil
    }
    /// The number of the page that is open, for what leads to it.
    private var next: Int?
    private var here: Int { if let next { return next }; let n = out.number(); next = n; return n }
    private func link(_ r: CGRect, _ more: [String: PDFThing]) { notes.append(out.put(.dict(PDFDict(["Type": .name("Annot"), "Subtype": .name("Link"), "Rect": .box(r), "Border": .numbers([0, 0, 0])].merging(more) { a, _ in a })))) }
    func link(_ u: URL, _ r: CGRect) { link(r, ["A": .dict(PDFDict(["Type": .name("Action"), "S": .name("URI"), "URI": .words(u.absoluteString)]))]) }
    func link(name: String, _ r: CGRect) { link(r, ["Dest": .words(name)]) }
    func place(_ n: String, _ p: CGPoint) { places[n] = .list(PDFList([.ref(here, 0), .name("XYZ"), .real(p.x), .real(p.y), .null])) }
    func says(_ d: Data) { about = d }
    /// The titles that a reader shows beside the pages, one in another.
    var outline: [String: Any]?
    /// Writes the titles in one, and gives the number of each.
    private func titles(_ of: [[String: Any]], in up: Int) -> [PDFThing] {
        let each = of.map { ($0, out.number()) }
        for (i, (said, me)) in each.enumerated() {
            var d: [String: PDFThing] = ["Title": .words(said[kCGPDFOutlineTitle as String] as? String ?? ""), "Parent": .ref(up, 0)]
            if i > 0 { d["Prev"] = .ref(each[i - 1].1, 0) }
            if i + 1 < each.count { d["Next"] = .ref(each[i + 1].1, 0) }
            switch said[kCGPDFOutlineDestination as String] {
            case let n as Int where pages.indices.contains(n - 1):
                let r = (said[kCGPDFOutlineDestinationRect as String] as? NSDictionary).flatMap { CGRect(dictionaryRepresentation: $0 as CFDictionary) } ?? said[kCGPDFOutlineDestinationRect as String] as? CGRect
                d["Dest"] = .list(PDFList([pages[n - 1]] + (r.map { [.name("FitR"), .real($0.minX), .real($0.minY), .real($0.maxX), .real($0.maxY)] } ?? [.name("Fit")])))
            case let u as URL: d["A"] = .dict(PDFDict(["Type": .name("Action"), "S": .name("URI"), "URI": .words(u.absoluteString)]))
            case let n as String: d["Dest"] = .words(n)
            default: break
            }
            let inside = titles(said[kCGPDFOutlineChildren as String] as? [[String: Any]] ?? [], in: me)
            if let a = inside.first, let b = inside.last { (d["First"], d["Last"], d["Count"]) = (a, b, .whole(-inside.count)) }
            out.put(.dict(PDFDict(d)), as: me)
        }
        return each.map { .ref($0.1, 0) }
    }
    func finish() {
        guard !isOver, let to else { return }
        isOver = true
        let t = PDFTeller(out, seen: box, high: 0)
        t.kept = teller
        t.end()
        out.put(.dict(PDFDict(["Type": .name("Pages"), "Count": .whole(pages.count), "Kids": .list(PDFList(pages)), "MediaBox": .box(usual)])), as: tree)
        var top: [String: PDFThing] = ["Type": .name("Catalog"), "Pages": .ref(tree, 0)]
        if !places.isEmpty { top["Names"] = .dict(PDFDict(["Dests": out.put(.dict(PDFDict(["Names": .list(PDFList(places.sorted { $0.key < $1.key }.flatMap { [.words($0.key), $0.value] }))])))])) }
        if let outline, let all = outline[kCGPDFOutlineChildren as String] as? [[String: Any]], !all.isEmpty {
            let me = out.number(), k = titles(all, in: me)
            out.put(.dict(PDFDict(["Type": .name("Outlines"), "First": k.first!, "Last": k.last!, "Count": .whole(k.count)])), as: me)
            top["Outlines"] = .ref(me, 0)
        }
        if let about { top["Metadata"] = out.put(["Type": .name("Metadata"), "Subtype": .name("XML")], [UInt8](about)) }
        out.put(.dict(PDFDict(top)), as: root)
        to.put([UInt8](out.end(root: .ref(root, 0), info: out.put(.dict(PDFDict(info))))))
        to.finish()
    }
}
/// A file that somebody puts together of pages from others and of drawings.
@_spi(Modules) public final class PDFBinder {
    public let out = PDFOutput()
    private let kept = PDFTeller.Kept()
    public init() {}
    /// What somebody draws in a room, as a page or a form says it, and what that needs.
    public func drawing(_ box: CGRect, _ body: (CGContext) -> Void) -> (text: [UInt8], needs: PDFThing) {
        let p = PDFPages(nil, box, [:], into: out), c = CGContext(pages: p, high: Int(box.maxY.rounded(.up))), l = DisplayList()
        c.beginPDFPage(nil)
        body(c)
        c.write(into: l)
        let t = PDFTeller(out, seen: box, high: CGFloat(c.height))
        t.kept = kept
        return t.page(l)
    }
    public func end(root: PDFThing, info: PDFThing?) -> Data {
        let t = PDFTeller(out, seen: .zero, high: 0)
        t.kept = kept
        t.end()
        return out.end(root: root, info: info)
    }
}
extension CGContext {
    private static let letter = CGRect(x: 0, y: 0, width: 612, height: 792)
    public convenience init?(consumer: CGDataConsumer, mediaBox: UnsafePointer<CGRect>?, _ about: CFDictionary?) {
        let box = mediaBox?.pointee ?? Self.letter
        self.init(pages: PDFPages(consumer, box, (about as? [String: Any]) ?? [:]), high: Int(box.standardized.maxY.rounded(.up)))
    }
    public convenience init?(_ url: CFURL, mediaBox: UnsafePointer<CGRect>?, _ about: CFDictionary?) {
        guard (url as URL).isFileURL, let c = CGDataConsumer(url: url) else { return nil }
        self.init(consumer: c, mediaBox: mediaBox, about)
    }
    public func beginPDFPage(_ about: CFDictionary?) {
        endPDFPage()
        pages?.begin((about as? [String: Any]) ?? [:])
        startAnew()
    }
    public func endPDFPage() {
        guard let pages, pages.isOpen else { return }
        let l = DisplayList()
        write(into: l)
        pages.end(l, high: CGFloat(height))
        startAnew()
    }
    public func beginPage(mediaBox: UnsafePointer<CGRect>?) { beginPDFPage(mediaBox.map { [kCGPDFContextMediaBox: $0.pointee] as CFDictionary }) }
    public func endPage() { endPDFPage() }
    public func closePDF() { endPDFPage(); pages?.finish() }
    public func addDocumentMetadata(_ d: CFData?) { if let d { pages?.says(d as Data) } }
    public func setURL(_ url: CFURL, for r: CGRect) { pages?.link(url as URL, r) }
    public func addDestination(_ n: CFString, at p: CGPoint) { pages?.place(n as String, p) }
    public func setDestination(_ n: CFString, for r: CGRect) { pages?.link(name: n as String, r) }
}
