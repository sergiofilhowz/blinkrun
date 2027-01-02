@_spi(Modules) import CoreGraphics
import UIKit

// A page: how large it is, what it says, and how it is drawn.

@_foreign public enum PDFDisplayBox: Int, Sendable { case mediaBox, cropBox, bleedBox, trimBox, artBox }
extension PDFPage {
    public struct ImageInitializationOption: RawRepresentable, Hashable, Sendable {
        public var rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let mediaBox = Self(rawValue: "/MediaBox"), rotation = Self(rawValue: "/Rotation"), upscaleIfSmaller = Self(rawValue: "/UpscaleIfSmaller"), compressionQuality = Self(rawValue: "/CompressionQuality")
    }
}

open nonisolated class PDFPage: NSObject, NSCopying, @unchecked Sendable {
    public internal(set) weak var document: PDFDocument?
    /// What the file says, and what somebody made of it since.
    private(set) var first: PDFDict?, dict = PDFDict(["Type": .name("Page"), "MediaBox": .box(CGRect(x: 0, y: 0, width: 612, height: 792))])
    /// The one that the file belongs to goes with its pages wherever they go.
    private(set) var file: PDFFile?, picture: UIImage?
    var notes: [PDFAnnotation]?
    public required override init() { super.init() }
    public convenience init?(image: UIImage) { self.init(image: image, options: [:]) }
    public convenience init?(image i: UIImage, options o: [ImageInitializationOption: Any]) {
        self.init()
        guard i.size.width > 0, i.size.height > 0 else { return nil }
        picture = i
        dict.all["MediaBox"] = .box(o[.mediaBox] as? CGRect ?? CGRect(origin: .zero, size: i.size))
        if let r = (o[.rotation] as? NSNumber)?.intValue { rotation = r }
    }
    func take(_ d: PDFDict, _ o: PDFDocument) { (first, file, document, dict) = (d, o.file, o, PDFDict(d.all, o.file)) }
    open func copy(with: NSZone? = nil) -> Any {
        let p = type(of: self).init()
        (p.first, p.file, p.picture, p.dict) = (first, file, picture, PDFDict(dict.all, file))
        p.notes = notes?.map { let a = $0.copy() as! PDFAnnotation; a.page = p; return a }
        return p
    }
    public var pageRef: CGPDFPage? { guard let first, let d = document?.documentRef, let i = d.file.pages.firstIndex(where: { $0 === first }) else { return nil }; return d.page(at: i + 1) }

    // MARK: Its room

    open var label: String? {
        guard let document else { return nil }
        let i = document.index(for: self)
        guard i != NSNotFound else { return nil }
        return document.label(i) ?? String(i + 1)
    }
    open func bounds(for b: PDFDisplayBox) -> CGRect { CGPDFPage.box(CGPDFBox(rawValue: Int32(b.rawValue))!, of: dict) }
    open func setBounds(_ r: CGRect, for b: PDFDisplayBox) { dict.all[["MediaBox", "CropBox", "BleedBox", "TrimBox", "ArtBox"][b.rawValue]] = .box(r) }
    open var rotation: Int { get { (((dict.whole("Rotate") ?? 0) / 90 * 90) % 360 + 360) % 360 } set { precondition(newValue % 90 == 0, "rotation must be a multiple of 90"); dict.all["Rotate"] = .whole((newValue % 360 + 360) % 360) } }
    /// As somebody sees it, upright and with its corner at zero.
    open func transform(for b: PDFDisplayBox) -> CGAffineTransform {
        let r = bounds(for: b), t = CGAffineTransform(translationX: -r.minX, y: -r.minY)
        return switch rotation {
        case 90: t.concatenating(CGAffineTransform(a: 0, b: -1, c: 1, d: 0, tx: 0, ty: r.width))
        case 180: t.concatenating(CGAffineTransform(a: -1, b: 0, c: 0, d: -1, tx: r.width, ty: r.height))
        case 270: t.concatenating(CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: r.height, ty: 0))
        default: t
        }
    }
    open func transform(_ c: CGContext, for b: PDFDisplayBox) { c.concatenate(transform(for: b)) }
    func size(_ b: PDFDisplayBox) -> CGSize { let s = bounds(for: b).size; return rotation % 180 == 0 ? s : CGSize(width: s.height, height: s.width) }

    // MARK: Drawing

    open var displaysAnnotations = true
    open func draw(with b: PDFDisplayBox, to c: CGContext) {
        c.saveGState()
        transform(c, for: b)
        c.clip(to: bounds(for: b))
        content(c)
        if displaysAnnotations { for a in annotations where a.shouldDisplay { c.saveGState(); a.draw(with: b, in: c); c.restoreGState() } }
        c.restoreGState()
    }
    func content(_ c: CGContext) {
        if let picture { let r = bounds(for: .mediaBox); picture.cgImage.map { _ in UIGraphicsPushContext(c); c.saveGState(); c.translateBy(x: r.minX, y: r.maxY); c.scaleBy(x: 1, y: -1); picture.draw(in: CGRect(origin: .zero, size: r.size)); c.restoreGState(); UIGraphicsPopContext() } }
        else if let file { PDFDrawer(file, c).draw(page: dict) }
    }
    /// On white, as large as it fits.
    open func thumbnail(of s: CGSize, for b: PDFDisplayBox) -> UIImage {
        let own = size(b), k = min(s.width / own.width, s.height / own.height), room = CGSize(width: max(1, (own.width * k + 1e-6).rounded(.down)), height: max(1, (own.height * k + 1e-6).rounded(.down)))
        let one = UIGraphicsImageRendererFormat()
        one.scale = 1
        return UIGraphicsImageRenderer(size: room, format: one).image { c in
            UIColor.white.setFill()
            c.fill(CGRect(origin: .zero, size: room))
            c.cgContext.translateBy(x: 0, y: room.height)
            c.cgContext.scaleBy(x: room.width / own.width, y: -room.height / own.height)
            draw(with: b, to: c.cgContext)
        }
    }

    // MARK: What lies on it

    open var annotations: [PDFAnnotation] {
        if let notes { return notes }
        var all: [PDFAnnotation] = []
        if let l = dict["Annots"]?.list {
            for t in l.items {
                guard let d = (file?.real(t) ?? t).dict, let kind = d.name("Subtype") else { continue }
                all.append(((document?.delegate?.class(forAnnotationType: kind) ?? PDFAnnotation.self) as? PDFAnnotation.Type ?? PDFAnnotation.self).init(d, t.id, self))
            }
            for a in all { if let p = a.dict.all["Popup"]?.id { a.popup = all.first { $0.id == p } } }
        }
        notes = all
        return all
    }
    open func addAnnotation(_ a: PDFAnnotation) { let all = annotations; a.page?.removeAnnotation(a); a.page = self; notes = all.filter { $0 !== a } + [a]; changed() }
    open func removeAnnotation(_ a: PDFAnnotation) { guard annotations.contains(where: { $0 === a }) else { return }; notes!.removeAll { $0 === a }; a.page = nil; changed() }
    /// The one on top.
    open func annotation(at p: CGPoint) -> PDFAnnotation? { annotations.last { $0.shouldDisplay && $0.bounds.contains(p) } }
    func changed() { NotificationCenter.default.post(name: Self.looksNew, object: self) }
    static let looksNew = NSNotification.Name("PDFPageLooksNew")

    // MARK: Words

    private var read: PDFWords?
    var words: PDFWords {
        if let read { return read }
        var all: [PDFLetter] = []
        if let file { let d = PDFDrawer(file, nil); d.onText = { all += $0 }; d.draw(page: dict) }
        let w = PDFWords(all)
        read = w
        return w
    }
    open var numberOfCharacters: Int { words.text.length }
    open var string: String? { file == nil || words.string.isEmpty ? nil : words.string }
    open var attributedString: NSAttributedString? {
        let w = words, all = NSMutableAttributedString(string: w.string)
        var i = 0
        while i < w.looks.count {
            var j = i
            while j < w.looks.count, w.looks[j] == w.looks[i] || w.looks[j] < 0 { j += 1 }
            if w.looks[i] >= 0 {
                let k = w.fonts[Int(w.looks[i])], ink = k.ink ?? CGColor(gray: 0, alpha: 1)
                all.addAttributes([.font: UIFont(name: k.font.name == "ZapfDingbats" ? "ZapfDingbatsITC" : k.font.name, size: k.size) ?? UIFont(name: "Helvetica", size: k.size)!, .foregroundColor: UIColor(cgColor: ink), NSAttributedString.Key("kCPfillColor"): ink, NSAttributedString.Key("CTBaselineOffset"): k.rise as NSNumber], range: NSRange(location: i, length: j - i))
            }
            i = j
        }
        return all
    }
    open func characterBounds(at i: Int) -> CGRect { words.place(ofLetter: i).map { words.rooms[$0] } ?? .zero }
    open func characterIndex(at p: CGPoint) -> Int { words.index(at: p).map(words.letter) ?? NSNotFound }
    private func chosen(_ r: NSRange?) -> PDFSelection? { r.flatMap { $0.length > 0 ? PDFSelection(document, self, $0) : nil } }
    open func selection(for r: NSRange) -> PDFSelection? { r.location == NSNotFound ? nil : chosen(NSIntersectionRange(r, NSRange(location: 0, length: numberOfCharacters))) }
    /// The letters whose middle is in the room; also of a page without any it is a selection, in which nothing is.
    open func selection(for r: CGRect) -> PDFSelection? {
        let w = words, s = PDFSelection(document, self, NSRange(location: 0, length: 0))
        var from: Int?
        for i in 0...w.boxes.count {
            let isIn = i < w.boxes.count && (w.boxes[i].isNull ? from != nil && w.text.character(at: i) != 10 : r.contains(CGPoint(x: w.boxes[i].midX, y: w.boxes[i].midY)))
            if isIn { if from == nil { from = i } } else if let f = from { s.take(self, NSRange(location: f, length: i - f)); from = nil }
        }
        return s
    }
    open func selectionForWord(at p: CGPoint) -> PDFSelection? { chosen(words.nearest(p).flatMap(words.word)) }
    open func selectionForLine(at p: CGPoint) -> PDFSelection? { chosen(words.nearest(p).flatMap(words.line)) }
    open func selection(from a: CGPoint, to b: CGPoint) -> PDFSelection? {
        guard let i = words.caret(a), let j = words.caret(b) else { return nil }
        return chosen(NSRange(location: min(i, j), length: abs(i - j)))
    }

    open var dataRepresentation: Data? { let d = PDFDocument(); let p = copy() as! PDFPage; d.insert(p, at: 0); return d.dataRepresentation() }
    open override var description: String { "<PDFPage: 0x\(String(UInt(bitPattern: ObjectIdentifier(self).hashValue), radix: 16))> page \(label ?? "-")" }
}
