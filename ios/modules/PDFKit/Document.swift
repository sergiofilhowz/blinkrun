@_exported import UIKit
@_spi(Modules) import CoreGraphics

// A file of PDF: its pages, what it says about itself, and how it is written again.

public struct PDFDocumentAttribute: RawRepresentable, Hashable, Sendable, _HasCustomAnyHashableRepresentation {
    public var rawValue: String
    /// Among other keys it is its name.
    public func _toCustomAnyHashable() -> AnyHashable? { rawValue }
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let titleAttribute = Self(rawValue: "Title"), authorAttribute = Self(rawValue: "Author"), subjectAttribute = Self(rawValue: "Subject"), creatorAttribute = Self(rawValue: "Creator"), producerAttribute = Self(rawValue: "Producer")
    public static let creationDateAttribute = Self(rawValue: "CreationDate"), modificationDateAttribute = Self(rawValue: "ModDate"), keywordsAttribute = Self(rawValue: "Keywords")
}
public struct PDFDocumentWriteOption: RawRepresentable, Hashable, Sendable, _HasCustomAnyHashableRepresentation {
    public var rawValue: String
    /// Among other keys it is its name.
    public func _toCustomAnyHashable() -> AnyHashable? { rawValue }
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let ownerPasswordOption = Self(rawValue: "kCGPDFContextOwnerPassword"), userPasswordOption = Self(rawValue: "kCGPDFContextUserPassword"), accessPermissionsOption = Self(rawValue: "kCGPDFContextAccessPermissions")
    public static let burnInAnnotationsOption = Self(rawValue: "PDFDocumentWriteBurnInAnnotations"), saveTextFromOCROption = Self(rawValue: "PDFDocumentWriteSaveTextFromOCR"), saveImagesAsJPEGOption = Self(rawValue: "PDFDocumentWriteSaveImagesAsJPEG"), optimizeImagesForScreenOption = Self(rawValue: "PDFDocumentWriteOptimizeImagesForScreen")
}
@_foreign public enum PDFDocumentPermissions: Int, Sendable { case none, user, owner }
@_foreign public struct PDFAccessPermissions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let allowsLowQualityPrinting = Self(rawValue: 1), allowsHighQualityPrinting = Self(rawValue: 2), allowsDocumentChanges = Self(rawValue: 4), allowsDocumentAssembly = Self(rawValue: 8)
    public static let allowsContentCopying = Self(rawValue: 16), allowsContentAccessibility = Self(rawValue: 32), allowsCommenting = Self(rawValue: 64), allowsFormFieldEntry = Self(rawValue: 128)
}
public protocol PDFDocumentDelegate: NSObjectProtocol {
    func documentDidUnlock(_ n: Notification)
    func documentDidBeginDocumentFind(_ n: Notification)
    func documentDidEndDocumentFind(_ n: Notification)
    func documentDidBeginPageFind(_ n: Notification)
    func documentDidEndPageFind(_ n: Notification)
    func documentDidFindMatch(_ n: Notification)
    func didMatchString(_ s: PDFSelection)
    func classForPage() -> AnyClass
    func `class`(forAnnotationType: String) -> AnyClass
}
extension PDFDocumentDelegate {
    public func documentDidUnlock(_ n: Notification) {}
    public func documentDidBeginDocumentFind(_ n: Notification) {}
    public func documentDidEndDocumentFind(_ n: Notification) {}
    public func documentDidBeginPageFind(_ n: Notification) {}
    public func documentDidEndPageFind(_ n: Notification) {}
    public func documentDidFindMatch(_ n: Notification) {}
    public func didMatchString(_ s: PDFSelection) {}
    public func classForPage() -> AnyClass { PDFPage.self }
    public func `class`(forAnnotationType: String) -> AnyClass { PDFAnnotation.self }
}
public nonisolated let PDFDocumentFoundSelectionKey = "PDFDocumentFoundSelection", PDFDocumentPageIndexKey = "PDFDocumentPageIndex"
extension NSNotification.Name {
    public nonisolated static let PDFDocumentDidUnlock = NSNotification.Name("PDFDidUnlock"), PDFDocumentDidBeginFind = NSNotification.Name("PDFDidBeginFind"), PDFDocumentDidEndFind = NSNotification.Name("PDFDidEndFind"), PDFDocumentDidFindMatch = NSNotification.Name("PDFDidFindMatch")
    public nonisolated static let PDFDocumentDidBeginPageFind = NSNotification.Name("PDFDidBeginPageFind"), PDFDocumentDidEndPageFind = NSNotification.Name("PDFDidEndPageFind"), PDFDocumentDidBeginWrite = NSNotification.Name("PDFDidBeginWrite"), PDFDocumentDidEndWrite = NSNotification.Name("PDFDidEndWrite")
    public nonisolated static let PDFDocumentDidBeginPageWrite = NSNotification.Name("PDFDidBeginPageWrite"), PDFDocumentDidEndPageWrite = NSNotification.Name("PDFDidEndPageWrite")
}

open nonisolated class PDFDocument: NSObject, NSCopying, @unchecked Sendable {
    public private(set) var documentURL: URL?
    public private(set) var documentRef: CGPDFDocument?
    open weak var delegate: (any PDFDocumentDelegate)?
    /// Each is made when somebody asks for it.
    private enum Place { case there(PDFDict), made(PDFPage) }
    private var places: [Place] = [], isRead = false, about: [AnyHashable: Any]??, top: PDFOutline??
    var file: PDFFile? { documentRef?.file }

    public override init() { super.init(); isRead = true }
    public init?(url: URL) {
        super.init()
        guard let d = try? Data(contentsOf: url, options: .mappedIfSafe), let f = PDFFile(d) else { return nil }
        (documentRef, documentURL) = (CGPDFDocument(f), url)
    }
    public init?(data d: Data) {
        super.init()
        guard let f = PDFFile(d) else { return nil }
        documentRef = CGPDFDocument(f)
    }
    open func copy(with: NSZone? = nil) -> Any { let d = PDFDocument(); (d.documentURL, d.documentRef, d.isRead) = (documentURL, documentRef, isRead); d.places = places.map { if case .made(let p) = $0 { let q = p.copy() as! PDFPage; q.document = d; return .made(q) }; return $0 }; return d }

    // MARK: What it may be used for

    public var majorVersion: Int { file?.version.0 ?? 1 }
    public var minorVersion: Int { file?.version.1 ?? 3 }
    public var isEncrypted: Bool { file?.isEncrypted ?? false }
    public var isLocked: Bool { file?.isLocked ?? false }
    open func unlock(withPassword w: String) -> Bool {
        guard let file else { return true }
        let was = file.isLocked, ok = file.unlock(w)
        if was, ok { let n = Notification(name: .PDFDocumentDidUnlock, object: self); NotificationCenter.default.post(n); delegate?.documentDidUnlock(n) }
        return ok
    }
    public var permissionsStatus: PDFDocumentPermissions { isLocked ? .none : file?.isOwner ?? true || !isEncrypted ? .owner : .user }
    public var accessPermissions: PDFAccessPermissions { PDFAccessPermissions(rawValue: documentRef.map { UInt($0.accessPermissions.rawValue) } ?? 0xFF) }
    public var allowsPrinting: Bool { accessPermissions.contains(.allowsLowQualityPrinting) }
    public var allowsCopying: Bool { accessPermissions.contains(.allowsContentCopying) }
    public var allowsDocumentChanges: Bool { accessPermissions.contains(.allowsDocumentChanges) }
    public var allowsDocumentAssembly: Bool { accessPermissions.contains(.allowsDocumentAssembly) }
    public var allowsContentAccessibility: Bool { accessPermissions.contains(.allowsContentAccessibility) }
    public var allowsCommenting: Bool { accessPermissions.contains(.allowsCommenting) }
    public var allowsFormFieldEntry: Bool { accessPermissions.contains(.allowsFormFieldEntry) }

    // MARK: What it says about itself

    open var documentAttributes: [AnyHashable: Any]? {
        get {
            if let about { return about }
            var all: [AnyHashable: Any] = [:]
            if let d = file?.trailer.dict("Info"), !isLocked {
                // By the names that the attributes have, each as what it is.
                for k in d.all.keys {
                    guard let s = d.text(k) else { continue }
                    all[k] = k == "CreationDate" || k == "ModDate" ? PDFFile.date(s) as Any? ?? s : k == "Keywords" ? s.components(separatedBy: CharacterSet(charactersIn: ",;")).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty } : s as NSString
                }
            }
            return all
        }
        set { about = .some(newValue) }
    }
    open var outlineRoot: PDFOutline? {
        get {
            if let top { return top }
            let made = isLocked ? nil : file?.root?.dict("Outlines").flatMap { $0.all["First"] == nil ? nil : PDFOutline($0, self) }
            top = .some(made)
            return made
        }
        set { top = .some(newValue); newValue?.own(self) }
    }
    open func outlineItem(for s: PDFSelection) -> PDFOutline? {
        guard let p = s.pages.first else { return nil }
        let here = (index(for: p), -s.bounds(for: p).minY)
        var best: PDFOutline?
        func go(_ o: PDFOutline) { if let d = o.destination, let q = d.page { let at = (index(for: q), -d.point.y); if at <= here { best = o } }; for i in 0..<o.numberOfChildren { if let c = o.child(at: i) { go(c) } } }
        if let outlineRoot { go(outlineRoot) }
        return best
    }

    // MARK: Pages

    open var pageClass: AnyClass { delegate?.classForPage() ?? PDFPage.self }
    private func read() {
        guard !isRead, let file else { return }
        // Of a locked one nothing is known but that it has a page.
        if file.isLocked { if places.isEmpty { places = [.there(PDFDict())] }; return }
        (isRead, places) = (true, file.pages.map { .there($0) })
    }
    public var pageCount: Int { read(); return places.count }
    open func page(at i: Int) -> PDFPage? {
        read()
        guard places.indices.contains(i) else { return nil }
        switch places[i] {
        case .made(let p): return p
        case .there(let d):
            let p = (pageClass as? PDFPage.Type ?? PDFPage.self).init()
            p.take(d, self)
            places[i] = .made(p)
            return p
        }
    }
    open func index(for p: PDFPage) -> Int { read(); return places.firstIndex { if case .made(let q) = $0 { q === p } else { false } } ?? NSNotFound }
    open func insert(_ p: PDFPage, at i: Int) {
        read()
        precondition(i >= 0 && i <= places.count, "index out of range")
        places.insert(.made(p), at: i)
        p.document = self
        changed()
    }
    open func removePage(at i: Int) { read(); guard places.indices.contains(i) else { return }; if case .made(let p) = places.remove(at: i) { p.document = nil }; changed() }
    open func exchangePage(at a: Int, withPageAt b: Int) { read(); guard places.indices.contains(a), places.indices.contains(b) else { return }; places.swapAt(a, b); changed() }
    private func changed() { NotificationCenter.default.post(name: Self.pagesChanged, object: self) }
    static let pagesChanged = NSNotification.Name("PDFDocumentPagesChanged")
    /// The page that a thing in the file leads to.
    func page(_ t: PDFThing?) -> PDFPage? {
        read()
        if let n = t?.whole { return page(at: n) }
        guard let d = file?.real(t)?.dict, let i = places.firstIndex(where: { switch $0 { case .there(let x): x === d; case .made(let p): p.first === d } }) else { return nil }
        return page(at: i)
    }
    /// All of them, without making those that nobody asked for.
    var leaves: [(page: PDFPage?, dict: PDFDict)] { read(); return places.map { switch $0 { case .there(let d): (nil, d); case .made(let p): (p, p.dict) } } }
    var hasOwnOutline: Bool { top != nil }
    /// What stands on a page for its number, where the file says so: its kind of digits, after some letters, from some number on.
    func label(_ i: Int) -> String? {
        if marks == nil {
            var all: [(Int, PDFDict)] = []
            func go(_ d: PDFDict, _ deep: Int) {
                if let l = d.list("Nums") { for k in stride(from: 0, to: l.count - 1, by: 2) { if let n = l[k].whole, let x = l[k + 1].dict { all.append((n, x)) } } }
                if deep < 32 { for k in d.list("Kids") ?? [] { if let k = k.dict { go(k, deep + 1) } } }
            }
            if let d = file?.root?.dict("PageLabels") { go(d, 0) }
            marks = all.sorted { $0.0 < $1.0 }
        }
        guard let (from, d) = marks!.last(where: { $0.0 <= i }) else { return nil }
        let n = i - from + (d.whole("St") ?? 1)
        func letters(_ a: UInt8) -> String { String(repeating: String(UnicodeScalar(a + UInt8((n - 1) % 26))), count: (n - 1) / 26 + 1) }
        func roman() -> String { var n = n, s = ""; for (v, t) in [(1000, "m"), (900, "cm"), (500, "d"), (400, "cd"), (100, "c"), (90, "xc"), (50, "l"), (40, "xl"), (10, "x"), (9, "ix"), (5, "v"), (4, "iv"), (1, "i")] { while n >= v { s += t; n -= v } }; return s }
        return (d.text("P") ?? "") + (switch d.name("S") { case "D"?: String(n); case "r"?: roman(); case "R"?: roman().uppercased(); case "a"? where n > 0: letters(97); case "A"? where n > 0: letters(65); default: "" })
    }
    private var marks: [(Int, PDFDict)]?
    private var names: [String: PDFThing]?
    /// Where a name leads to, by either of the two lists that a file may have.
    func destination(_ n: String) -> PDFThing? {
        if names == nil {
            var all: [String: PDFThing] = [:]
            func go(_ d: PDFDict, _ deep: Int) {
                if let l = d.list("Names") { for i in stride(from: 0, to: l.count - 1, by: 2) { if case .text(let b) = l[i] { all[String(decoding: b, as: UTF8.self)] = l[i + 1] } } }
                if deep < 32 { for k in d.list("Kids") ?? [] { if let k = k.dict { go(k, deep + 1) } } }
            }
            if let d = file?.root?.dict("Names")?.dict("Dests") { go(d, 0) }
            if let d = file?.root?.dict("Dests") { for k in d.all.keys { all[k] = d[k] } }
            names = all
        }
        return names![n]
    }

    // MARK: Words

    open var string: String? { read(); return pageCount == 0 ? nil : (0..<pageCount).map { let s = page(at: $0)!.string ?? ""; return s.isEmpty || $0 == pageCount - 1 ? s : s + "\n" }.joined() }
    open var selectionForEntireDocument: PDFSelection? { let s = PDFSelection(document: self); for i in 0..<pageCount { let p = page(at: i)!; if p.numberOfCharacters > 0 { s.take(p, NSRange(location: 0, length: p.numberOfCharacters)) } }; return s.isEmpty ? nil : s }
    open func selection(from a: PDFPage, at p: CGPoint, to b: PDFPage, at q: CGPoint) -> PDFSelection? { guard let i = a.words.caret(p), let j = b.words.caret(q) else { return nil }; return select(a, i, b, j) }
    /// Whole words or lines, from that of the one place to that of the other.
    open func selection(from a: PDFPage, at p: CGPoint, to b: PDFPage, at q: CGPoint, with g: PDFSelectionGranularity) -> PDFSelection? {
        guard g != .character else { return selection(from: a, at: p, to: b, at: q) }
        func part(_ w: PDFWords, _ p: CGPoint) -> NSRange? { w.nearest(p).flatMap { g == .word ? w.word($0) : w.line($0) } }
        guard let i = part(a.words, p), let j = part(b.words, q) else { return nil }
        return (index(for: a), i.location) <= (index(for: b), j.location) ? select(a, i.location, b, NSMaxRange(j)) : select(b, j.location, a, NSMaxRange(i))
    }
    open func selection(from a: PDFPage, atCharacterIndex i: Int, to b: PDFPage, atCharacterIndex j: Int) -> PDFSelection? {
        guard var i = a.words.place(ofLetter: i), var j = b.words.place(ofLetter: j) else { return nil }
        if (index(for: a), i) <= (index(for: b), j) { j += 1 } else { i += 1 }
        return select(a, i, b, j)
    }
    /// From before one letter to before another
    private func select(_ a: PDFPage, _ i: Int, _ b: PDFPage, _ j: Int) -> PDFSelection? {
        var (m, n, i, j) = (index(for: a), index(for: b), i, j)
        guard m != NSNotFound, n != NSNotFound else { return nil }
        if (n, j) < (m, i) { (m, n, i, j) = (n, m, j, i) }
        let s = PDFSelection(document: self)
        for k in m...n { let p = page(at: k)!, from = k == m ? i : 0; s.take(p, NSRange(location: from, length: max(0, (k == n ? j : p.numberOfCharacters) - from))) }
        return s.isEmpty ? nil : s
    }

    // MARK: Searching

    public private(set) var isFinding = false
    private var search = 0
    open func findString(_ w: String, withOptions o: NSString.CompareOptions = []) -> [PDFSelection] { (0..<pageCount).flatMap { find([w], o, on: $0) } }
    private func find(_ w: [String], _ o: NSString.CompareOptions, on i: Int) -> [PDFSelection] { let p = page(at: i)!; return w.flatMap { p.words.find($0, o) }.map { PDFSelection(self, p, $0) } }
    /// The next one after a selection, or before it when searching backwards.
    open func findString(_ w: String, fromSelection s: PDFSelection?, withOptions o: NSString.CompareOptions = []) -> PDFSelection? {
        let back = o.contains(.backwards), all = findString(w, withOptions: o.subtracting(.backwards))
        func place(_ s: PDFSelection) -> (Int, Int)? { guard let p = back ? s.pages.first : s.pages.last else { return nil }; let r = s.ranges(on: p); return (index(for: p), back ? r.first!.location : NSMaxRange(r.last!)) }
        guard let s, let at = place(s) else { return back ? all.last : all.first }
        return back ? all.last { let r = $0.ranges(on: $0.pages[0])[0]; return (index(for: $0.pages[0]), NSMaxRange(r)) <= at } : all.first { let r = $0.ranges(on: $0.pages[0])[0]; return (index(for: $0.pages[0]), r.location) >= at }
    }
    open func beginFindString(_ w: String, withOptions o: NSString.CompareOptions = []) { beginFindStrings([w], withOptions: o) }
    /// A page at a time, so that the screen goes on.
    open func beginFindStrings(_ w: [String], withOptions o: NSString.CompareOptions = []) {
        search += 1
        isFinding = true
        tell(.PDFDocumentDidBeginFind, [:]) { $0.documentDidBeginDocumentFind($1) }
        go(search, w, o, 0)
    }
    private func go(_ id: Int, _ w: [String], _ o: NSString.CompareOptions, _ i: Int) {
        DispatchQueue.main.async { [self] in
            guard id == search, isFinding else { return }
            guard i < pageCount else { isFinding = false; return tell(.PDFDocumentDidEndFind, [:]) { $0.documentDidEndDocumentFind($1) } }
            tell(.PDFDocumentDidBeginPageFind, [PDFDocumentPageIndexKey: i]) { $0.documentDidBeginPageFind($1) }
            for s in find(w, o, on: i) where id == search { tell(.PDFDocumentDidFindMatch, [PDFDocumentFoundSelectionKey: s]) { $0.documentDidFindMatch($1) }; delegate?.didMatchString(s) }
            tell(.PDFDocumentDidEndPageFind, [PDFDocumentPageIndexKey: i]) { $0.documentDidEndPageFind($1) }
            go(id, w, o, i + 1)
        }
    }
    func tell(_ n: NSNotification.Name, _ about: [AnyHashable: Any], _ to: (any PDFDocumentDelegate, Notification) -> Void) {
        let n = Notification(name: n, object: self, userInfo: about)
        NotificationCenter.default.post(n)
        if let delegate { to(delegate, n) }
    }
    open func cancelFindString() { guard isFinding else { return }; isFinding = false; search += 1; tell(.PDFDocumentDidEndFind, [:]) { $0.documentDidEndDocumentFind($1) } }

    // MARK: Writing

    open func dataRepresentation() -> Data? { dataRepresentation(options: [:]) }
    open func dataRepresentation(options o: [AnyHashable: Any] = [:]) -> Data? { isLocked ? nil : PDFWriter(self, Dictionary(o.map { ("\($0.key)", $0.value) }) { a, _ in a }).data() }
    @discardableResult open func write(to u: URL) -> Bool { write(to: u, withOptions: nil) }
    @discardableResult open func write(to u: URL, withOptions o: [PDFDocumentWriteOption: Any]? = nil) -> Bool { u.isFileURL && write(toFile: u.path, withOptions: o) }
    @discardableResult open func write(toFile p: String) -> Bool { write(toFile: p, withOptions: nil) }
    @discardableResult open func write(toFile p: String, withOptions o: [PDFDocumentWriteOption: Any]? = nil) -> Bool { guard let d = dataRepresentation(options: o ?? [:]) else { return false }; return (try? d.write(to: URL(fileURLWithPath: p))) != nil }
}
