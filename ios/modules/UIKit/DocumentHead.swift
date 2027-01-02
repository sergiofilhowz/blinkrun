import CoreGraphics
import Foundation
@_spi(Modules) import QuartzCore
import UniformTypeIdentifiers

/// What a file is called where somebody is to know it: its name, and under that its kind and its size.
enum FileWords {
    static func kind(_ ending: String) -> String {
        switch ending.lowercased() {
        case "txt", "text": return String(system: "Text Document")
        case "pdf": return String(system: "PDF Document")
        case let e: return UTType(filenameExtension: e)?.localizedDescription?.capitalized ?? e.uppercased()
        }
    }
    static func of(_ u: URL) -> (name: String, line: String) {
        let size = (try? u.resourceValues(forKeys: [.fileSizeKey]))?.fileSize
        return (u.deletingPathExtension().lastPathComponent, [kind(u.pathExtension), size.map { ByteCountFormatter.string(fromByteCount: Int64($0), countStyle: .file) }].compactMap { $0 }.joined(separator: " \u{b7} "))
    }
    /// A picture is its own small one, and all else a page.
    static func picture(_ u: URL) -> UIImage? {
        guard let t = UTType(filenameExtension: u.pathExtension) else { return nil }
        if t.conforms(to: .image) { return UIImage(contentsOfFile: u.path) }
        // Of a PDF its first page
        guard t.conforms(to: .pdf), let p = CGPDFDocument(u as CFURL)?.page(at: 1) else { return nil }
        let r = p.getBoxRect(.cropBox), turned = p.rotationAngle % 180 != 0, k = 64 / max(1, r.width, r.height), s = CGSize(width: (turned ? r.height : r.width) * k, height: (turned ? r.width : r.height) * k)
        return UIGraphicsImageRenderer(size: s).image { c in
            UIColor.white.setFill(); c.fill(CGRect(origin: .zero, size: s))
            c.cgContext.translateBy(x: 0, y: s.height); c.cgContext.scaleBy(x: k, y: -k)
            c.cgContext.concatenate(p.getDrawingTransform(.cropBox, rect: CGRect(x: 0, y: 0, width: s.width / k, height: s.height / k), rotate: 0, preserveAspectRatio: true))
            c.cgContext.drawPDFPage(p)
        }
    }
}

/// The document that a screen stands for, over the rows of the menu of its title. Its places are those of a text on Apple's, where a page is 28 by 40.
final class DocumentHead: UIView {
    static let high: CGFloat = 72
    private let name: String, line: String, picture: UIImage?
    init(_ d: UIDocumentProperties) {
        if let u = d.url, d.metadata == nil { (name, line) = FileWords.of(u); picture = FileWords.picture(u) }
        else { let said = (d.metadata as? any Introduces)?.introduced; (name, line, picture) = (said?.title ?? "", said?.from.map { $0.isFileURL ? FileWords.kind($0.pathExtension) : $0.host ?? "" } ?? "", nil) }
        super.init(frame: .zero)
        isUserInteractionEnabled = false
    }
    required init?(coder: NSCoder) { nil }
    /// It begins where the glass does, over the room that is over the first row.
    private var top: CGFloat { -MenuPanel.edge }
    private var page: CGRect { CGRect(x: 16, y: top + 16, width: 28, height: 40) }
    private var rooms: (CGRect, CGRect) { let r = CGRect(x: 52, y: top + 17.5, width: MenuPanel.wide - 68, height: 18); return (r, r.offsetBy(dx: 0, dy: 18)) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let t = traitCollection, r = mirrored(page), (a, b) = rooms
        list.save()
        list.shadow(.rounded(r, 2), CGSize(width: 0, height: 2), sigma: 4, CGColor(gray: 0, alpha: 0.1))
        list.fill(.rounded(r, 2), .color(CGColor(gray: 1, alpha: 1)))
        if let picture { list.clip(.rounded(r, 2)); let k = max(r.width / picture.size.width, r.height / picture.size.height), s = CGSize(width: picture.size.width * k, height: picture.size.height * k); picture.write(into: list, in: CGRect(x: r.midX - s.width / 2, y: r.midY - s.height / 2, width: s.width, height: s.height), tint: nil) }
        list.restore()
        for (s, f, room, ink) in [(name, UIFont.systemFont(ofSize: 15, weight: .semibold), a, UIColor.label), (line, .systemFont(ofSize: 13), b, .secondaryLabel)] as [(String, UIFont, CGRect, UIColor)] {
            let w = NSAttributedString(string: s, attributes: [.font: f]), l = w.lines(width: room.width, atMost: 1, font: f)
            w.write(l, at: mirrored(CGRect(origin: CGPoint(x: room.minX, y: room.maxY - l.size.height), size: l.size)).origin, font: f, color: Looks.ink(ink, t), into: list)
        }
    }
    override var part: AskedPart? {
        let (a, b) = rooms
        return AskedPart(.other, [AskedPiece(self, .link, [name, line].filter { !$0.isEmpty }.joined(separator: ", "), CGRect(x: 16, y: top, width: MenuPanel.wide - 32, height: Self.high), in: [
            AskedPiece(self, .other, name, name: "LP.CaptionBar.TopCaption", mirrored(a)), AskedPiece(self, .other, line, name: "LP.CaptionBar.BottomCaption", mirrored(b)), AskedPiece(self, .image, nil, mirrored(page))])])
    }
}
