@_spi(Modules) import CoreGraphics
import UIKit

// Where things lead to, what they do, and the table of what a document has.

public nonisolated let kPDFDestinationUnspecifiedValue: CGFloat = CGFloat(Float.greatestFiniteMagnitude)
open nonisolated class PDFDestination: NSObject, NSCopying, @unchecked Sendable {
    public private(set) weak var page: PDFPage?
    public let point: CGPoint
    public var zoom = kPDFDestinationUnspecifiedValue
    /// Kept as long as the destination, where that made it.
    private var held: PDFPage?
    public init(page p: PDFPage, at q: CGPoint) { (page, point) = (p, q); if p.document == nil { held = p } }
    open func copy(with: NSZone? = nil) -> Any { guard let page else { return self }; let d = PDFDestination(page: page, at: point); d.zoom = zoom; return d }
    /// A list as `[page /XYZ x y zoom]`, a name for one, or a dictionary with it.
    static func read(_ t: PDFThing?, _ d: PDFDocument?, deep: Int = 0) -> PDFDestination? {
        guard let d, deep < 4 else { return nil }
        switch d.file?.real(t) ?? t {
        case .text(let b)?: return read(d.destination(String(decoding: b, as: UTF8.self)), d, deep: deep + 1)
        case .name(let n)?: return read(d.destination(n), d, deep: deep + 1)
        case .dict(let x)?: return read(x.all["D"], d, deep: deep + 1)
        case .list(let l)?:
            guard let first = l.items.first, let p = d.page(first) else { return nil }
            let rest = l.items.dropFirst(2).map { d.file?.real($0)?.number }, none = kPDFDestinationUnspecifiedValue
            func at(_ i: Int) -> CGFloat? { rest.indices.contains(i) ? rest[i] : nil }
            let o: PDFDestination
            switch l.items.count > 1 ? d.file?.real(l.items[1])?.name : nil {
            case "XYZ"?: o = PDFDestination(page: p, at: CGPoint(x: at(0) ?? none, y: at(1) ?? none)); if let z = at(2), z > 0 { o.zoom = z }
            case "FitH"?, "FitBH"?: o = PDFDestination(page: p, at: CGPoint(x: none, y: at(0) ?? none))
            case "FitV"?, "FitBV"?: o = PDFDestination(page: p, at: CGPoint(x: at(0) ?? none, y: none))
            case "FitR"?: o = PDFDestination(page: p, at: CGPoint(x: at(0) ?? none, y: at(3) ?? none))
            default: o = PDFDestination(page: p, at: CGPoint(x: none, y: none))
            }
            return o
        default: return nil
        }
    }
    func say(_ w: PDFWriter) -> PDFThing? {
        guard let page, let n = w.number(page) else { return nil }
        func one(_ v: CGFloat) -> PDFThing { v == kPDFDestinationUnspecifiedValue ? .null : .real(v) }
        return .list(PDFList([.ref(n, 0), .name("XYZ"), one(point.x), one(point.y), zoom == kPDFDestinationUnspecifiedValue ? .real(0) : .real(zoom)]))
    }
    open func compare(_ o: PDFDestination) -> ComparisonResult {
        guard let page, let other = o.page, let d = page.document, d === other.document else { return .orderedSame }
        let (a, b) = ((d.index(for: page), -point.y), (d.index(for: other), -o.point.y))
        return a < b ? .orderedAscending : a > b ? .orderedDescending : .orderedSame
    }
    open override var description: String { "<PDFDestination: 0x\(String(UInt(bitPattern: ObjectIdentifier(self).hashValue), radix: 16))> page = \(page?.label ?? "-"), point = (\(point.x), \(point.y))" }
}

open nonisolated class PDFAction: NSObject, NSCopying, @unchecked Sendable {
    public var type: String { kind }
    fileprivate let kind: String
    fileprivate init(_ k: String) { kind = k }
    open func copy(with: NSZone? = nil) -> Any { self }
    static func read(_ t: PDFDict?, _ d: PDFDocument?) -> PDFAction? {
        guard let t, let s = t.name("S") else { return nil }
        switch s {
        case "URI": return t.text("URI").flatMap { URL(string: $0) ?? $0.addingPercentEncoding(withAllowedCharacters: .urlFragmentAllowed).flatMap { URL(string: $0) } }.map { PDFActionURL(url: $0) }
        case "GoTo": return PDFDestination.read(t.all["D"], d).map { PDFActionGoTo(destination: $0) }
        case "Named": return PDFActionNamed(name: PDFActionNamed.names.first { $0.value == t.name("N") }?.key ?? .none)
        case "GoToR":
            guard let f = (t.dict("F")?.text("UF") ?? t.dict("F")?.text("F") ?? t.text("F")) else { return nil }
            let l = t.list("D") ?? [], n = l.dropFirst(2).map(\.number)
            return PDFActionRemoteGoTo(pageIndex: l.first?.whole ?? 0, at: CGPoint(x: (n.first ?? nil) ?? kPDFDestinationUnspecifiedValue, y: (n.dropFirst().first ?? nil) ?? kPDFDestinationUnspecifiedValue), fileURL: URL(fileURLWithPath: f))
        case "ResetForm":
            let a = PDFActionResetForm()
            a.fields = t.list("Fields")?.compactMap { if case .text(let b) = $0 { PDFFile.words(b) } else { $0.dict?.text("T") } }
            a.fieldsIncludedAreCleared = (t.whole("Flags") ?? 0) & 1 == 0
            return a
        default: return PDFAction(s)
        }
    }
    func say(_ w: PDFWriter) -> [String: PDFThing]? { nil }
}
open nonisolated class PDFActionURL: PDFAction, @unchecked Sendable {
    public var url: URL?
    public init(url u: URL) { url = u; super.init("URI") }
    override func say(_ w: PDFWriter) -> [String: PDFThing]? { url.map { ["S": .name("URI"), "URI": .words($0.absoluteString)] } }
}
open nonisolated class PDFActionGoTo: PDFAction, @unchecked Sendable {
    public var destination: PDFDestination
    public init(destination d: PDFDestination) { destination = d; super.init("GoTo") }
    override func say(_ w: PDFWriter) -> [String: PDFThing]? { destination.say(w).map { ["S": .name("GoTo"), "D": $0] } }
}
@_foreign public enum PDFActionNamedName: Int, Sendable { case none, nextPage, previousPage, firstPage, lastPage, goBack, goForward, goToPage, find, print, zoomIn, zoomOut }
open nonisolated class PDFActionNamed: PDFAction, @unchecked Sendable {
    public var name: PDFActionNamedName
    static let names: [PDFActionNamedName: String] = [.nextPage: "NextPage", .previousPage: "PrevPage", .firstPage: "FirstPage", .lastPage: "LastPage", .goBack: "GoBack", .goForward: "GoForward", .goToPage: "GoToPage", .find: "Find", .print: "Print", .zoomIn: "ZoomIn", .zoomOut: "ZoomOut"]
    public init(name n: PDFActionNamedName) { name = n; super.init("Named") }
    override func say(_ w: PDFWriter) -> [String: PDFThing]? { Self.names[name].map { ["S": .name("Named"), "N": .name($0)] } }
}
open nonisolated class PDFActionRemoteGoTo: PDFAction, @unchecked Sendable {
    public var pageIndex: Int, point: CGPoint, url: URL
    public init(pageIndex i: Int, at p: CGPoint, fileURL u: URL) { (pageIndex, point, url) = (i, p, u); super.init("GoToR") }
    override func say(_ w: PDFWriter) -> [String: PDFThing]? { ["S": .name("GoToR"), "F": .words(url.path), "D": .list(PDFList([.whole(pageIndex), .name("XYZ"), .real(point.x), .real(point.y), .real(0)]))] }
}
open nonisolated class PDFActionResetForm: PDFAction, @unchecked Sendable {
    public var fields: [String]?, fieldsIncludedAreCleared = true
    public init() { super.init("ResetForm") }
    override func say(_ w: PDFWriter) -> [String: PDFThing]? { var d: [String: PDFThing] = ["S": .name("ResetForm"), "Flags": .whole(fieldsIncludedAreCleared ? 0 : 1)]; if let fields { d["Fields"] = .list(PDFList(fields.map { .words($0) })) }; return d }
}

open nonisolated class PDFOutline: NSObject, @unchecked Sendable {
    public private(set) weak var document: PDFDocument?
    public private(set) weak var parent: PDFOutline?
    private let from: PDFDict?
    private var kids: [PDFOutline]?, leads: PDFDestination??, does: PDFAction??
    open var label: String?
    open var isOpen = false
    public override init() { from = nil; super.init(); kids = [] }
    init(_ d: PDFDict, _ o: PDFDocument, _ up: PDFOutline? = nil) { (from, document, parent) = (d, o, up); super.init(); label = d.text("Title") ?? (up == nil ? "" : nil); isOpen = (d.whole("Count") ?? 0) > 0 || up == nil }
    /// Each of them leads to the next, which a broken file may do in a ring.
    private var all: [PDFOutline] {
        if let kids { return kids }
        var out: [PDFOutline] = [], seen: Set<ObjectIdentifier> = [], up: PDFOutline? = self
        while let u = up { if let f = u.from { seen.insert(ObjectIdentifier(f)) }; up = u.parent }
        var next = from?.dict("First")
        while let n = next, seen.insert(ObjectIdentifier(n)).inserted, let document { out.append(PDFOutline(n, document, self)); next = n.dict("Next") }
        kids = out
        return out
    }
    func own(_ d: PDFDocument?) { document = d; for k in kids ?? [] { k.own(d) } }
    public var numberOfChildren: Int { all.count }
    public var index: Int { parent?.all.firstIndex { $0 === self } ?? 0 }
    open func child(at i: Int) -> PDFOutline? { all.indices.contains(i) ? all[i] : nil }
    open func insertChild(_ c: PDFOutline, at i: Int) { c.removeFromParent(); var k = all; k.insert(c, at: min(max(0, i), k.count)); kids = k; c.parent = self; c.own(document) }
    open func removeFromParent() { guard let p = parent else { return }; p.kids = p.all.filter { $0 !== self }; parent = nil; own(nil) }
    open var destination: PDFDestination? {
        get {
            if let leads { return leads }
            let d = from.flatMap { f in f.all["Dest"].flatMap { PDFDestination.read($0, document) } } ?? (action as? PDFActionGoTo)?.destination
            leads = .some(d)
            return d
        }
        set { leads = .some(newValue); does = .some(newValue.map { PDFActionGoTo(destination: $0) }) }
    }
    open var action: PDFAction? {
        get { if let does { return does }; let a = PDFAction.read(from?.dict("A"), document) ?? from?.all["Dest"].flatMap { PDFDestination.read($0, document) }.map { PDFActionGoTo(destination: $0) }; does = .some(a); return a }
        set { does = .some(newValue); leads = .some((newValue as? PDFActionGoTo)?.destination) }
    }
    /// How many lines of it and below are seen when it is open.
    private var seen: Int { all.reduce(0) { $0 + 1 + ($1.isOpen ? $1.seen : 0) } }
    /// Writes what is in it, and gives its own number.
    func say(_ w: PDFWriter, up: Int? = nil) -> Int {
        let out = w.out, me = out.number(), k = all.map { $0.say(w, up: me) }
        var d: [String: PDFThing] = up == nil ? ["Type": .name("Outlines")] : ["Title": .words(label ?? ""), "Parent": .ref(up!, 0)]
        if let a = k.first, let b = k.last { (d["First"], d["Last"], d["Count"]) = (.ref(a, 0), .ref(b, 0), .whole(up == nil || isOpen ? seen : -all.count)) }
        if up != nil { if let g = (action as? PDFActionGoTo)?.destination ?? destination, let t = g.say(w) { d["Dest"] = t } else if let a = action?.say(w) { d["A"] = .dict(PDFDict(a)) } }
        w.chain[me] = d
        for (i, n) in k.enumerated() { if i > 0 { w.chain[n]!["Prev"] = .ref(k[i - 1], 0) }; if i + 1 < k.count { w.chain[n]!["Next"] = .ref(k[i + 1], 0) } }
        return me
    }
}
