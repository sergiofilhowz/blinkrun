import Foundation

// What an app asks of a file of PDF in C: pages, and the things in it by pointers that nobody has to let go.

public final class CGPDFDocument: Hashable, @unchecked Sendable {
    @_spi(Modules) public let file: PDFFile
    /// A page keeps its file, which somebody may have let go of; so the file doesn't keep its pages.
    private struct Made { weak var page: CGPDFPage? }
    private var made: [Int: Made] = [:]
    private let lock = NSLock()
    public init?(_ p: CGDataProvider) { guard let d = p.data, let f = PDFFile(d as Data) else { return nil }; file = f }
    public init?(_ url: CFURL) { guard let d = try? Data(contentsOf: url as URL, options: .mappedIfSafe), let f = PDFFile(d) else { return nil }; file = f }
    @_spi(Modules) public init(_ f: PDFFile) { file = f }
    public var numberOfPages: Int { file.isLocked ? 0 : file.pages.count }
    /// They count from 1.
    public func page(at n: Int) -> CGPDFPage? {
        guard n >= 1, n <= numberOfPages else { return nil }
        return lock.withLock { if let p = made[n]?.page { return p }; let p = CGPDFPage(self, n, file.pages[n - 1]); made[n] = Made(page: p); return p }
    }
    public var isEncrypted: Bool { file.isEncrypted }
    public var isUnlocked: Bool { !file.isLocked }
    public func unlockWithPassword(_ w: UnsafePointer<CChar>) -> Bool { file.unlock(String(cString: w)) }
    public var accessPermissions: CGPDFAccessPermissions {
        guard isUnlocked else { return [] }
        guard isEncrypted, !file.isOwner, let p = file.permissions else { return CGPDFAccessPermissions(rawValue: 0xFF) }
        func has(_ bit: Int) -> Bool { p >> (bit - 1) & 1 == 1 }
        var all: CGPDFAccessPermissions = []
        if has(3) { all.insert(.allowsLowQualityPrinting); if has(12) { all.insert(.allowsHighQualityPrinting) } }
        if has(4) { all.insert(.allowsDocumentChanges) }
        if has(11) { all.insert(.allowsDocumentAssembly) }
        if has(5) { all.insert(.allowsContentCopying) }
        if has(10) { all.insert(.allowsContentAccessibility) }
        if has(6) { all.insert(.allowsCommenting) }
        if has(9) { all.insert(.allowsFormFieldEntry) }
        return all
    }
    /// What ImageIO says of a file of pages
    @_spi(Modules) public var said: [String: Any] {
        let may = accessPermissions, names = ["LowQualityPrinting", "HighQualityPrinting", "DocumentChanges", "DocumentAssembly", "ContentCopying", "ContentAccessibility", "Commenting", "FormFieldEntry"]
        var out: [String: Any] = ["IsEncrypted": isEncrypted, "IsUnlocked": isUnlocked]
        for (i, n) in names.enumerated() { out["Allows" + n] = may.contains(CGPDFAccessPermissions(rawValue: 1 << UInt32(i))) }
        guard isUnlocked, let d = file.trailer.dict("Info") else { return out }
        for k in ["Title", "Author", "Subject", "Keywords", "Creator", "Producer"] { if let w = d.text(k) { out[k] = w } }
        for (k, n) in [("CreationDate", "CreationDate"), ("ModDate", "ModificationDate")] {
            guard let w = d.text(k).map({ Array($0.filter(\.isNumber)) }), w.count >= 14 else { continue }
            func part(_ a: Int, _ b: Int) -> String { String(w[a..<b]) }
            out[n] = "\(part(0, 4)):\(part(4, 6)):\(part(6, 8)) \(part(8, 10)):\(part(10, 12)):\(part(12, 14))"
        }
        return out
    }
    public var allowsPrinting: Bool { accessPermissions.contains(.allowsLowQualityPrinting) }
    public var allowsCopying: Bool { accessPermissions.contains(.allowsContentCopying) }
    public var catalog: CGPDFDictionaryRef? { file.root.map(Held.pointer) }
    public var info: CGPDFDictionaryRef? { file.trailer.dict("Info").map(Held.pointer) }
    public var fileIdentifier: CGPDFArrayRef? { if case .list(let l)? = file.trailer["ID"] { Held.pointer(l, file) } else { nil } }
    public func getVersion(majorVersion a: UnsafeMutablePointer<Int32>, minorVersion b: UnsafeMutablePointer<Int32>) { (a.pointee, b.pointee) = (Int32(file.version.0), Int32(file.version.1)) }
    public static func == (a: CGPDFDocument, b: CGPDFDocument) -> Bool { a === b }
    public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
}
@_foreign public struct CGPDFAccessPermissions: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let allowsLowQualityPrinting = Self(rawValue: 1), allowsHighQualityPrinting = Self(rawValue: 2), allowsDocumentChanges = Self(rawValue: 4), allowsDocumentAssembly = Self(rawValue: 8)
    public static let allowsContentCopying = Self(rawValue: 16), allowsContentAccessibility = Self(rawValue: 32), allowsCommenting = Self(rawValue: 64), allowsFormFieldEntry = Self(rawValue: 128)
}
@_foreign public enum CGPDFBox: Int32, Sendable {
    case mediaBox, cropBox, bleedBox, trimBox, artBox
    var key: String { ["MediaBox", "CropBox", "BleedBox", "TrimBox", "ArtBox"][Int(rawValue)] }
}
public final class CGPDFPage: Hashable, @unchecked Sendable {
    public let document: CGPDFDocument?
    public let pageNumber: Int
    @_spi(Modules) public let page: PDFDict
    private let file: PDFFile
    init(_ d: CGPDFDocument, _ n: Int, _ p: PDFDict) { (document, pageNumber, page, file) = (d, n, p, d.file) }
    @_spi(Modules) public static func box(_ b: CGPDFBox, of p: PDFDict) -> CGRect {
        let whole = p.box("MediaBox") ?? CGRect(x: 0, y: 0, width: 612, height: 792)
        if b == .mediaBox { return whole }
        func cut(_ k: String, _ usual: CGRect) -> CGRect { p.box(k).flatMap { let r = $0.intersection(whole); return r.isEmpty ? nil : r } ?? usual }
        let crop = cut("CropBox", whole)
        return b == .cropBox ? crop : cut(b.key, crop)
    }
    public func getBoxRect(_ b: CGPDFBox) -> CGRect { Self.box(b, of: page) }
    public var rotationAngle: Int32 { Int32((((page.whole("Rotate") ?? 0) / 90 * 90) % 360 + 360) % 360) }
    /// From the page to a room, turned as the page is and a little more if asked; it is never made larger than it is.
    public func getDrawingTransform(_ b: CGPDFBox, rect: CGRect, rotate: Int32, preserveAspectRatio keeps: Bool) -> CGAffineTransform {
        let box = getBoxRect(b), turn = ((Int(rotationAngle) + Int(rotate)) % 360 + 360) % 360, lies = turn == 90 || turn == 270
        let size = lies ? CGSize(width: box.height, height: box.width) : box.size
        var (x, y) = (rect.width / size.width, rect.height / size.height)
        if keeps { let k = min(x, y); (x, y) = (k, k) }
        (x, y) = (min(1, x), min(1, y))
        let way = turn == 90 ? CGAffineTransform(a: 0, b: -1, c: 1, d: 0, tx: 0, ty: 0) : turn == 180 ? CGAffineTransform(scaleX: -1, y: -1) : turn == 270 ? CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: 0, ty: 0) : CGAffineTransform(rotationAngle: -CGFloat(turn) * .pi / 180)
        return CGAffineTransform(translationX: -box.midX, y: -box.midY).concatenating(way).concatenating(CGAffineTransform(scaleX: x, y: y)).concatenating(CGAffineTransform(translationX: rect.midX, y: rect.midY))
    }
    public var dictionary: CGPDFDictionaryRef? { Held.pointer(page) }
    public static func == (a: CGPDFPage, b: CGPDFPage) -> Bool { a === b }
    public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
}
extension CGContext {
    /// Inside of what is cropped, in its own space.
    public func drawPDFPage(_ p: CGPDFPage) {
        guard let d = p.document else { return }
        saveGState()
        clip(to: p.getBoxRect(.cropBox))
        PDFDrawer(d.file, self).draw(page: p.page)
        restoreGState()
    }
}

// MARK: Things by pointers

public typealias CGPDFDictionaryRef = OpaquePointer
public typealias CGPDFArrayRef = OpaquePointer
public typealias CGPDFStreamRef = OpaquePointer
public typealias CGPDFStringRef = OpaquePointer
public typealias CGPDFObjectRef = OpaquePointer
public typealias CGPDFScannerRef = OpaquePointer
public typealias CGPDFContentStreamRef = OpaquePointer
public typealias CGPDFOperatorTableRef = OpaquePointer
public typealias CGPDFInteger = Int
public typealias CGPDFReal = CGFloat
public typealias CGPDFBoolean = UInt8
public typealias CGPDFDictionaryApplierFunction = @convention(c) (UnsafePointer<CChar>, CGPDFObjectRef, UnsafeMutableRawPointer?) -> Void
public typealias CGPDFOperatorCallback = @convention(c) (CGPDFScannerRef, UnsafeMutableRawPointer?) -> Void
@_foreign public enum CGPDFObjectType: Int32, Sendable { case null = 1, boolean, integer, real, name, string, array, dictionary, stream }

/// What a pointer leads to, kept as long as the program runs: in C it lives as long as its document, which nobody can see here.
final class Held {
    let thing: PDFThing, file: PDFFile?
    /// Bytes at one place, for who wants to read them in C.
    private(set) lazy var bytes: (at: UnsafeMutablePointer<UInt8>, count: Int) = {
        let b: [UInt8] = switch thing { case .text(let t): t; case .name(let n): Array(n.utf8); default: [] }
        let p = UnsafeMutablePointer<UInt8>.allocate(capacity: b.count + 1)
        for (i, c) in b.enumerated() { p[i] = c }
        p[b.count] = 0
        return (p, b.count)
    }()
    private init(_ t: PDFThing, _ f: PDFFile?) { (thing, file) = (t, f) }
    private static let lock = NSLock()
    nonisolated(unsafe) private static var shared: [ObjectIdentifier: Held] = [:], rest: [Held] = []
    static func pointer(_ t: PDFThing, _ f: PDFFile?) -> OpaquePointer {
        lock.withLock {
            let id: ObjectIdentifier? = switch t { case .dict(let d): ObjectIdentifier(d); case .list(let l): ObjectIdentifier(l); case .stream(let s): ObjectIdentifier(s); default: nil }
            if let id, let h = shared[id] { return OpaquePointer(Unmanaged.passUnretained(h).toOpaque()) }
            let h = Held(t, f)
            if let id { shared[id] = h } else { rest.append(h) }
            return OpaquePointer(Unmanaged.passUnretained(h).toOpaque())
        }
    }
    static func pointer(_ d: PDFDict) -> OpaquePointer { pointer(.dict(d), d.file) }
    static func pointer(_ l: PDFList, _ f: PDFFile?) -> OpaquePointer { pointer(.list(l), f) }
    static func at(_ p: OpaquePointer) -> Held { Unmanaged<Held>.fromOpaque(UnsafeRawPointer(p)).takeUnretainedValue() }
    var dict: PDFDict? { thing.dict }
    func item(_ i: Int) -> PDFThing? { guard case .list(let l) = thing, i >= 0, i < l.items.count else { return nil }; return file?.real(l.items[i]) ?? PDFFile.bare(l.items[i]) ?? .null }
}
/// Puts a thing where C wants it, if it is of the kind.
private func give(_ t: PDFThing?, _ f: PDFFile?, whole to: UnsafeMutablePointer<Int>?) -> Bool { guard case .whole(let n)? = t else { return false }; to?.pointee = n; return true }
private func give(_ t: PDFThing?, _ f: PDFFile?, number to: UnsafeMutablePointer<CGFloat>?) -> Bool { guard let n = t?.number else { return false }; to?.pointee = n; return true }
private func give(_ t: PDFThing?, _ f: PDFFile?, yes to: UnsafeMutablePointer<UInt8>?) -> Bool { guard case .yes(let y)? = t else { return false }; to?.pointee = y ? 1 : 0; return true }
private func give(_ t: PDFThing?, _ f: PDFFile?, name to: UnsafeMutablePointer<UnsafePointer<CChar>?>?) -> Bool {
    guard let t, case .name = t else { return false }
    to?.pointee = UnsafeRawPointer(Held.at(Held.pointer(t, f)).bytes.at).assumingMemoryBound(to: CChar.self)
    return true
}
private func give(_ t: PDFThing?, _ f: PDFFile?, _ kind: CGPDFObjectType?, to: UnsafeMutablePointer<OpaquePointer?>?) -> Bool {
    guard let t, kind == nil || type(t) == kind else { return false }
    to?.pointee = Held.pointer(t, f)
    return true
}
private func type(_ t: PDFThing) -> CGPDFObjectType { switch t { case .null, .ref: .null; case .yes: .boolean; case .whole: .integer; case .real: .real; case .name: .name; case .text: .string; case .list: .array; case .dict: .dictionary; case .stream: .stream } }

public func CGPDFDictionaryGetCount(_ d: CGPDFDictionaryRef) -> Int { Held.at(d).dict?.all.count ?? 0 }
private func thing(_ d: CGPDFDictionaryRef, _ k: UnsafePointer<CChar>) -> (PDFThing?, PDFFile?) { let h = Held.at(d); return (h.dict?[String(cString: k)], h.file ?? h.dict?.file) }
public func CGPDFDictionaryGetInteger(_ d: CGPDFDictionaryRef, _ k: UnsafePointer<CChar>, _ to: UnsafeMutablePointer<CGPDFInteger>?) -> Bool { let (t, f) = thing(d, k); return give(t, f, whole: to) }
public func CGPDFDictionaryGetNumber(_ d: CGPDFDictionaryRef, _ k: UnsafePointer<CChar>, _ to: UnsafeMutablePointer<CGPDFReal>?) -> Bool { let (t, f) = thing(d, k); return give(t, f, number: to) }
public func CGPDFDictionaryGetBoolean(_ d: CGPDFDictionaryRef, _ k: UnsafePointer<CChar>, _ to: UnsafeMutablePointer<CGPDFBoolean>?) -> Bool { let (t, f) = thing(d, k); return give(t, f, yes: to) }
public func CGPDFDictionaryGetName(_ d: CGPDFDictionaryRef, _ k: UnsafePointer<CChar>, _ to: UnsafeMutablePointer<UnsafePointer<CChar>?>?) -> Bool { let (t, f) = thing(d, k); return give(t, f, name: to) }
public func CGPDFDictionaryGetObject(_ d: CGPDFDictionaryRef, _ k: UnsafePointer<CChar>, _ to: UnsafeMutablePointer<CGPDFObjectRef?>?) -> Bool { let (t, f) = thing(d, k); return give(t, f, nil, to: to) }
public func CGPDFDictionaryGetString(_ d: CGPDFDictionaryRef, _ k: UnsafePointer<CChar>, _ to: UnsafeMutablePointer<CGPDFStringRef?>?) -> Bool { let (t, f) = thing(d, k); return give(t, f, .string, to: to) }
public func CGPDFDictionaryGetArray(_ d: CGPDFDictionaryRef, _ k: UnsafePointer<CChar>, _ to: UnsafeMutablePointer<CGPDFArrayRef?>?) -> Bool { let (t, f) = thing(d, k); return give(t, f, .array, to: to) }
public func CGPDFDictionaryGetDictionary(_ d: CGPDFDictionaryRef, _ k: UnsafePointer<CChar>, _ to: UnsafeMutablePointer<CGPDFDictionaryRef?>?) -> Bool { let (t, f) = thing(d, k); return give(t, f, .dictionary, to: to) }
public func CGPDFDictionaryGetStream(_ d: CGPDFDictionaryRef, _ k: UnsafePointer<CChar>, _ to: UnsafeMutablePointer<CGPDFStreamRef?>?) -> Bool { let (t, f) = thing(d, k); return give(t, f, .stream, to: to) }
public func CGPDFDictionaryApplyFunction(_ d: CGPDFDictionaryRef, _ f: CGPDFDictionaryApplierFunction, _ info: UnsafeMutableRawPointer?) { _ = each(d) { k, o in f(k, o, info); return true } }
public func CGPDFDictionaryApplyBlock(_ d: CGPDFDictionaryRef, _ f: (UnsafePointer<CChar>, CGPDFObjectRef, UnsafeMutableRawPointer?) -> Bool, _ info: UnsafeMutableRawPointer?) { _ = each(d) { f($0, $1, info) } }
private func each(_ d: CGPDFDictionaryRef, _ f: (UnsafePointer<CChar>, CGPDFObjectRef) -> Bool) -> Bool {
    let h = Held.at(d)
    for k in (h.dict?.all.keys.sorted() ?? []) { if let t = h.dict?[k] { let o = Held.pointer(t, h.file); if !k.withCString({ f($0, o) }) { return false } } }
    return true
}

public func CGPDFArrayGetCount(_ a: CGPDFArrayRef) -> Int { if case .list(let l) = Held.at(a).thing { l.items.count } else { 0 } }
public func CGPDFArrayGetInteger(_ a: CGPDFArrayRef, _ i: Int, _ to: UnsafeMutablePointer<CGPDFInteger>?) -> Bool { give(Held.at(a).item(i), nil, whole: to) }
public func CGPDFArrayGetNumber(_ a: CGPDFArrayRef, _ i: Int, _ to: UnsafeMutablePointer<CGPDFReal>?) -> Bool { give(Held.at(a).item(i), nil, number: to) }
public func CGPDFArrayGetBoolean(_ a: CGPDFArrayRef, _ i: Int, _ to: UnsafeMutablePointer<CGPDFBoolean>?) -> Bool { give(Held.at(a).item(i), nil, yes: to) }
public func CGPDFArrayGetName(_ a: CGPDFArrayRef, _ i: Int, _ to: UnsafeMutablePointer<UnsafePointer<CChar>?>?) -> Bool { give(Held.at(a).item(i), nil, name: to) }
public func CGPDFArrayGetNull(_ a: CGPDFArrayRef, _ i: Int) -> Bool { if case .null? = Held.at(a).item(i) { true } else { false } }
public func CGPDFArrayGetObject(_ a: CGPDFArrayRef, _ i: Int, _ to: UnsafeMutablePointer<CGPDFObjectRef?>?) -> Bool { give(Held.at(a).item(i), Held.at(a).file, nil, to: to) }
public func CGPDFArrayGetString(_ a: CGPDFArrayRef, _ i: Int, _ to: UnsafeMutablePointer<CGPDFStringRef?>?) -> Bool { give(Held.at(a).item(i), Held.at(a).file, .string, to: to) }
public func CGPDFArrayGetArray(_ a: CGPDFArrayRef, _ i: Int, _ to: UnsafeMutablePointer<CGPDFArrayRef?>?) -> Bool { give(Held.at(a).item(i), Held.at(a).file, .array, to: to) }
public func CGPDFArrayGetDictionary(_ a: CGPDFArrayRef, _ i: Int, _ to: UnsafeMutablePointer<CGPDFDictionaryRef?>?) -> Bool { give(Held.at(a).item(i), Held.at(a).file, .dictionary, to: to) }
public func CGPDFArrayGetStream(_ a: CGPDFArrayRef, _ i: Int, _ to: UnsafeMutablePointer<CGPDFStreamRef?>?) -> Bool { give(Held.at(a).item(i), Held.at(a).file, .stream, to: to) }
public func CGPDFArrayApplyBlock(_ a: CGPDFArrayRef, _ f: (Int, CGPDFObjectRef, UnsafeMutableRawPointer?) -> Bool, _ info: UnsafeMutableRawPointer?) { let h = Held.at(a); for i in 0..<CGPDFArrayGetCount(a) { if !f(i, Held.pointer(h.item(i) ?? .null, h.file), info) { return } } }

public func CGPDFObjectGetType(_ o: CGPDFObjectRef?) -> CGPDFObjectType { o.map { type(Held.at($0).thing) } ?? .null }
public func CGPDFObjectGetValue(_ o: CGPDFObjectRef?, _ kind: CGPDFObjectType, _ to: UnsafeMutableRawPointer?) -> Bool {
    guard let o else { return kind == .null }
    let h = Held.at(o)
    switch kind {
    case .null: return type(h.thing) == .null
    case .boolean: return give(h.thing, h.file, yes: to?.assumingMemoryBound(to: UInt8.self))
    case .integer: return give(h.thing, h.file, whole: to?.assumingMemoryBound(to: Int.self))
    case .real: return give(h.thing, h.file, number: to?.assumingMemoryBound(to: CGFloat.self))
    case .name: return give(h.thing, h.file, name: to?.assumingMemoryBound(to: UnsafePointer<CChar>?.self))
    default: return give(h.thing, h.file, kind, to: to?.assumingMemoryBound(to: OpaquePointer?.self))
    }
}
public func CGPDFStringGetLength(_ s: CGPDFStringRef) -> Int { Held.at(s).bytes.count }
public func CGPDFStringGetBytePtr(_ s: CGPDFStringRef) -> UnsafePointer<UInt8>? { UnsafePointer(Held.at(s).bytes.at) }
public func CGPDFStringCopyTextString(_ s: CGPDFStringRef) -> CFString? { if case .text(let b) = Held.at(s).thing { PDFFile.words(b) as CFString } else { nil } }
public func CGPDFStringCopyDate(_ s: CGPDFStringRef) -> CFDate? { if case .text(let b) = Held.at(s).thing { PDFFile.date(PDFFile.words(b)).map { $0 as CFDate } } else { nil } }
public func CGPDFStreamGetDictionary(_ s: CGPDFStreamRef) -> CGPDFDictionaryRef? { Held.at(s).dict.map(Held.pointer) }
public func CGPDFStreamCopyData(_ s: CGPDFStreamRef, _ format: UnsafeMutablePointer<CGPDFDataFormat>?) -> CFData? {
    guard case .stream(let x) = Held.at(s).thing, let c = x.content else { return nil }
    format?.pointee = c.kind
    return Data(c.bytes) as CFData
}
extension PDFFile {
    /// `D:20270101120000+01'00'`, of which the end may be missing; how far from Greenwich it is only counts with its last stroke (measured).
    public static func date(_ s: String) -> Date? {
        let all = Array((s.hasPrefix("D:") ? String(s.dropFirst(2)) : s).utf8)
        func number(_ from: Int, _ n: Int, _ usual: Int) -> Int { guard from + n <= all.count, all[from..<(from + n)].allSatisfy({ $0 >= 48 && $0 < 58 }) else { return usual }; return all[from..<(from + n)].reduce(0) { $0 * 10 + Int($1 - 48) } }
        guard all.count >= 4, number(0, 4, -1) >= 0 else { return nil }
        var c = DateComponents()
        (c.year, c.month, c.day, c.hour, c.minute, c.second) = (number(0, 4, 0), number(4, 2, 1), number(6, 2, 1), number(8, 2, 0), number(10, 2, 0), number(12, 2, 0))
        let minutes = all.count > 14 && all.last == 39 && (all[14] == 43 || all[14] == 45) ? (number(15, 2, 0) * 60 + number(all.count > 17 && all[17] == 39 ? 18 : 17, 2, 0)) * (all[14] == 45 ? -1 : 1) : 0
        var k = Calendar(identifier: .gregorian)
        k.timeZone = TimeZone(secondsFromGMT: minutes * 60) ?? .gmt
        return k.date(from: c)
    }
    public static func date(_ d: Date) -> PDFThing {
        var k = Calendar(identifier: .gregorian)
        k.timeZone = .gmt
        let c = k.dateComponents([.year, .month, .day, .hour, .minute, .second], from: d)
        return .words(String(format: "D:%04d%02d%02d%02d%02d%02dZ00'00'", c.year!, c.month!, c.day!, c.hour!, c.minute!, c.second!))
    }
}

// MARK: What a page says, word by word

private final class Content { let bytes: [UInt8], has: PDFDict?, file: PDFFile?; init(_ b: [UInt8], _ h: PDFDict?, _ f: PDFFile?) { (bytes, has, file) = (b, h, f) } }
private final class Operators { var all: [String: CGPDFOperatorCallback] = [:] }
private final class Scanner { let content: Content, operators: Operators?, info: UnsafeMutableRawPointer?; var held: [PDFThing] = [], isOver = false; init(_ c: Content, _ o: Operators?, _ i: UnsafeMutableRawPointer?) { (content, operators, info) = (c, o, i) } }
private func made(_ o: AnyObject) -> OpaquePointer { OpaquePointer(Unmanaged.passRetained(o).toOpaque()) }
private func seen<T: AnyObject>(_ p: OpaquePointer, _: T.Type) -> T { Unmanaged<T>.fromOpaque(UnsafeRawPointer(p)).takeUnretainedValue() }

public func CGPDFContentStreamCreateWithPage(_ p: CGPDFPage) -> CGPDFContentStreamRef { made(Content(PDFDrawer.content(p.page) ?? [], p.page.dict("Resources"), p.page.file)) }
public func CGPDFContentStreamCreateWithStream(_ s: CGPDFStreamRef, _ has: CGPDFDictionaryRef, _ parent: CGPDFContentStreamRef?) -> CGPDFContentStreamRef { let h = Held.at(s); return made(Content({ if case .stream(let x) = h.thing { x.bytes ?? [] } else { [] } }(), Held.at(has).dict ?? parent.flatMap { seen($0, Content.self).has }, h.file)) }
public func CGPDFContentStreamRetain(_ c: CGPDFContentStreamRef) -> CGPDFContentStreamRef { _ = Unmanaged.passRetained(seen(c, Content.self)); return c }
public func CGPDFContentStreamRelease(_ c: CGPDFContentStreamRef) { Unmanaged<Content>.fromOpaque(UnsafeRawPointer(c)).release() }
public func CGPDFContentStreamGetStreams(_ c: CGPDFContentStreamRef) -> CFArray? { [Any]() as CFArray }
public func CGPDFContentStreamGetResource(_ c: CGPDFContentStreamRef, _ kind: UnsafePointer<CChar>, _ n: UnsafePointer<CChar>) -> CGPDFObjectRef? { let c = seen(c, Content.self); return c.has?.dict(String(cString: kind))?[String(cString: n)].map { Held.pointer($0, c.file) } }

public func CGPDFOperatorTableCreate() -> CGPDFOperatorTableRef? { made(Operators()) }
public func CGPDFOperatorTableRetain(_ t: CGPDFOperatorTableRef) -> CGPDFOperatorTableRef { _ = Unmanaged.passRetained(seen(t, Operators.self)); return t }
public func CGPDFOperatorTableRelease(_ t: CGPDFOperatorTableRef) { Unmanaged<Operators>.fromOpaque(UnsafeRawPointer(t)).release() }
public func CGPDFOperatorTableSetCallback(_ t: CGPDFOperatorTableRef, _ n: UnsafePointer<CChar>, _ f: @escaping CGPDFOperatorCallback) { seen(t, Operators.self).all[String(cString: n)] = f }

public func CGPDFScannerCreate(_ c: CGPDFContentStreamRef, _ t: CGPDFOperatorTableRef?, _ info: UnsafeMutableRawPointer?) -> CGPDFScannerRef { made(Scanner(seen(c, Content.self), t.map { seen($0, Operators.self) }, info)) }
public func CGPDFScannerRetain(_ s: CGPDFScannerRef) -> CGPDFScannerRef { _ = Unmanaged.passRetained(seen(s, Scanner.self)); return s }
public func CGPDFScannerRelease(_ s: CGPDFScannerRef) { Unmanaged<Scanner>.fromOpaque(UnsafeRawPointer(s)).release() }
public func CGPDFScannerGetContentStream(_ s: CGPDFScannerRef) -> CGPDFContentStreamRef { OpaquePointer(Unmanaged.passUnretained(seen(s, Scanner.self).content).toOpaque()) }
public func CGPDFScannerStop(_ s: CGPDFScannerRef) { seen(s, Scanner.self).isOver = true }
public func CGPDFScannerScan(_ s: CGPDFScannerRef) -> Bool {
    let me = seen(s, Scanner.self)
    me.isOver = false
    PDFDrawer.words(me.content.bytes, me.content.has, me.content.file) { w, held in
        me.held = held
        me.operators?.all[w]?(s, me.info)
        return !me.isOver
    }
    return true
}
/// What is asked for as something that it isn't is gone all the same.
private func pop(_ s: CGPDFScannerRef, _ fits: (PDFThing) -> Bool) -> (PDFThing, PDFFile?)? { let me = seen(s, Scanner.self); guard let t = me.held.popLast(), fits(t) else { return nil }; return (t, me.content.file) }
public func CGPDFScannerPopObject(_ s: CGPDFScannerRef, _ to: UnsafeMutablePointer<CGPDFObjectRef?>) -> Bool { pop(s) { _ in true }.map { give($0.0, $0.1, nil, to: to) } ?? false }
public func CGPDFScannerPopBoolean(_ s: CGPDFScannerRef, _ to: UnsafeMutablePointer<CGPDFBoolean>) -> Bool { pop(s) { type($0) == .boolean }.map { give($0.0, $0.1, yes: to) } ?? false }
public func CGPDFScannerPopInteger(_ s: CGPDFScannerRef, _ to: UnsafeMutablePointer<CGPDFInteger>) -> Bool { pop(s) { type($0) == .integer }.map { give($0.0, $0.1, whole: to) } ?? false }
public func CGPDFScannerPopNumber(_ s: CGPDFScannerRef, _ to: UnsafeMutablePointer<CGPDFReal>) -> Bool { pop(s) { $0.number != nil }.map { give($0.0, $0.1, number: to) } ?? false }
public func CGPDFScannerPopName(_ s: CGPDFScannerRef, _ to: UnsafeMutablePointer<UnsafePointer<CChar>?>) -> Bool { pop(s) { type($0) == .name }.map { give($0.0, $0.1, name: to) } ?? false }
public func CGPDFScannerPopString(_ s: CGPDFScannerRef, _ to: UnsafeMutablePointer<CGPDFStringRef?>) -> Bool { pop(s) { type($0) == .string }.map { give($0.0, $0.1, nil, to: to) } ?? false }
public func CGPDFScannerPopArray(_ s: CGPDFScannerRef, _ to: UnsafeMutablePointer<CGPDFArrayRef?>) -> Bool { pop(s) { type($0) == .array }.map { give($0.0, $0.1, nil, to: to) } ?? false }
public func CGPDFScannerPopDictionary(_ s: CGPDFScannerRef, _ to: UnsafeMutablePointer<CGPDFDictionaryRef?>) -> Bool { pop(s) { type($0) == .dictionary }.map { give($0.0, $0.1, nil, to: to) } ?? false }
public func CGPDFScannerPopStream(_ s: CGPDFScannerRef, _ to: UnsafeMutablePointer<CGPDFStreamRef?>) -> Bool { pop(s) { type($0) == .stream }.map { give($0.0, $0.1, nil, to: to) } ?? false }
