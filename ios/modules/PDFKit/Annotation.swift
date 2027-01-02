@_spi(Modules) import CoreGraphics
import UIKit

// What lies on a page beside what the page says: notes, marks, links, fields. Each is the dictionary that the file has of it, by names with types.

public struct PDFAnnotationKey: RawRepresentable, Hashable, Sendable {
    public var rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    private init(_ k: String) { rawValue = "/" + k }
    public static let appearanceDictionary = Self("AP"), appearanceState = Self("AS"), border = Self("Border"), color = Self("C"), contents = Self("Contents"), flags = Self("F"), date = Self("M"), name = Self("NM"), page = Self("P"), rect = Self("Rect"), subtype = Self("Subtype")
    public static let action = Self("A"), additionalActions = Self("AA"), borderStyle = Self("BS"), defaultAppearance = Self("DA"), destination = Self("Dest"), highlightingMode = Self("H"), inklist = Self("InkList"), interiorColor = Self("IC"), linePoints = Self("L"), lineEndingStyles = Self("LE"), iconName = Self("Name")
    public static let open = Self("Open"), parent = Self("Parent"), popup = Self("Popup"), quadding = Self("Q"), quadPoints = Self("QuadPoints"), textLabel = Self("T")
    public static let widgetDownCaption = Self("AC"), widgetBorderColor = Self("BC"), widgetBackgroundColor = Self("BG"), widgetCaption = Self("CA"), widgetDefaultValue = Self("DV"), widgetFieldFlags = Self("Ff"), widgetFieldType = Self("FT"), widgetAppearanceDictionary = Self("MK"), widgetMaxLen = Self("MaxLen"), widgetOptions = Self("Opt"), widgetRotation = Self("R"), widgetRolloverCaption = Self("RC"), widgetTextLabelUI = Self("TU"), widgetValue = Self("V")
}
public struct PDFAnnotationSubtype: RawRepresentable, Hashable, Sendable {
    public var rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    private init(_ k: String) { rawValue = "/" + k }
    public static let text = Self("Text"), link = Self("Link"), freeText = Self("FreeText"), line = Self("Line"), square = Self("Square"), circle = Self("Circle"), highlight = Self("Highlight"), underline = Self("Underline"), strikeOut = Self("StrikeOut"), ink = Self("Ink"), stamp = Self("Stamp"), popup = Self("Popup"), widget = Self("Widget")
}
public struct PDFAnnotationWidgetSubtype: RawRepresentable, Hashable, Sendable {
    public var rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let button = Self(rawValue: "/Btn"), choice = Self(rawValue: "/Ch"), signature = Self(rawValue: "/Sig"), text = Self(rawValue: "/Tx")
}
public struct PDFAnnotationHighlightingMode: RawRepresentable, Hashable, Sendable {
    public var rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let none = Self(rawValue: "/N"), invert = Self(rawValue: "/I"), outline = Self(rawValue: "/O"), push = Self(rawValue: "/P")
}
public struct PDFAnnotationLineEndingStyle: RawRepresentable, Hashable, Sendable {
    public var rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let none = Self(rawValue: "/None"), square = Self(rawValue: "/Square"), circle = Self(rawValue: "/Circle"), diamond = Self(rawValue: "/Diamond"), openArrow = Self(rawValue: "/OpenArrow"), closedArrow = Self(rawValue: "/ClosedArrow"), butt = Self(rawValue: "/Butt"), reverseOpenArrow = Self(rawValue: "/ROpenArrow"), reverseClosedArrow = Self(rawValue: "/RClosedArrow"), slash = Self(rawValue: "/Slash")
}
public struct PDFAnnotationTextIconType: RawRepresentable, Hashable, Sendable {
    public var rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let comment = Self(rawValue: "/Comment"), key = Self(rawValue: "/Key"), note = Self(rawValue: "/Note"), help = Self(rawValue: "/Help"), newParagraph = Self(rawValue: "/NewParagraph"), paragraph = Self(rawValue: "/Paragraph"), insert = Self(rawValue: "/Insert")
}
@_foreign public enum PDFLineStyle: Int, Sendable { case none, square, circle, diamond, openArrow, closedArrow }
@_foreign public enum PDFTextAnnotationIconType: Int, Sendable { case comment, key, note, help, newParagraph, paragraph, insert }
@_foreign public enum PDFMarkupType: Int, Sendable { case highlight, strikeOut, underline, redact }
@_foreign public enum PDFWidgetCellState: Int, Sendable { case mixedState = -1, offState, onState }
@_foreign public enum PDFWidgetControlType: Int, Sendable { case unknownControl = -1, pushButtonControl, radioButtonControl, checkBoxControl }
@_foreign public enum PDFBorderStyle: Int, Sendable { case solid, dashed, beveled, inset, underline }

open nonisolated class PDFBorder: NSObject, NSCopying, NSCoding, @unchecked Sendable {
    public var style = PDFBorderStyle.solid, lineWidth: CGFloat = 1, dashPattern: [Any]?
    public override init() { super.init() }
    public required init?(coder c: NSCoder) { (style, lineWidth, dashPattern) = (PDFBorderStyle(rawValue: c.decodeInteger(forKey: "style")) ?? .solid, CGFloat(c.decodeDouble(forKey: "lineWidth")), c.decodeObject(forKey: "dashPattern") as? [Any]); super.init() }
    open func encode(with c: NSCoder) { c.encode(style.rawValue, forKey: "style"); c.encode(Double(lineWidth), forKey: "lineWidth"); c.encode(dashPattern, forKey: "dashPattern") }
    open func copy(with: NSZone? = nil) -> Any { let b = PDFBorder(); (b.style, b.lineWidth, b.dashPattern) = (style, lineWidth, dashPattern); return b }
    var dashes: [CGFloat] { style == .dashed ? (dashPattern ?? [3]).compactMap { ($0 as? NSNumber).map { CGFloat($0.doubleValue) } } : [] }
    public var borderKeyValues: [AnyHashable: Any] { ["/S": "/" + Self.letters[style.rawValue], "/W": lineWidth] }
    static let letters = ["S", "D", "B", "I", "U"]
    open func draw(in r: CGRect) {
        guard let c = UIGraphicsGetCurrentContext(), lineWidth > 0 else { return }
        if style == .underline { c.fill(CGRect(x: r.minX, y: r.minY, width: r.width, height: lineWidth)) } else { c.setLineDash(phase: 0, lengths: dashes); c.stroke(r.insetBy(dx: lineWidth / 2, dy: lineWidth / 2), width: lineWidth) }
    }
    /// From `BS` with its style, or from the older list `[corner corner width dashes]`.
    static func read(_ d: PDFDict) -> PDFBorder? {
        let b = PDFBorder()
        if let s = d.dict("BS") { b.lineWidth = s.number("W") ?? 1; b.style = letters.firstIndex(of: s.name("S") ?? "S").flatMap { PDFBorderStyle(rawValue: $0) } ?? .solid; if b.style == .dashed { b.dashPattern = s.numbers("D") ?? [3] }; return b }
        guard let l = d.list("Border"), l.count >= 3, let w = l[2].number else { return nil }
        b.lineWidth = w
        if l.count > 3, case .list(let x) = l[3], !x.items.isEmpty { b.style = .dashed; b.dashPattern = x.items.compactMap(\.number) }
        return b
    }
    var thing: PDFThing { var d: [String: PDFThing] = ["Type": .name("Border"), "S": .name(Self.letters[style.rawValue]), "W": .real(lineWidth)]; if style == .dashed { d["D"] = .numbers(dashes) }; return .dict(PDFDict(d)) }
}

open nonisolated class PDFAnnotation: NSObject, NSCopying, @unchecked Sendable {
    public internal(set) weak var page: PDFPage?
    let id: Int?
    private(set) var dict: PDFDict
    /// The look that the file has for it holds until somebody changes what it shows.
    private var isChanged = false
    private var leads: PDFDestination??, does: PDFAction??, writes: UIFont?
    /// Curves that were added, whose corners alone the file can say.
    private var curves: [UIBezierPath]?
    public required init(_ d: PDFDict, _ n: Int?, _ p: PDFPage?) {
        (dict, id, page) = (PDFDict(d.all, d.file), n, p)
        // A note is an icon of one size, whatever room the file gives it.
        if d.file != nil, d.name("Subtype") == "Text", let b = d.box("Rect") { dict.all["Rect"] = .box(CGRect(x: b.minX, y: b.maxY - 24, width: 24, height: 24)) }
        guard d.file != nil else { return }
        // What the file leaves open is there for who asks.
        if d.all["F"] == nil { dict.all["F"] = .whole(0) }
        switch d.name("Subtype") {
        case "FreeText"? where PDFBorder.read(d) == nil: dict.all["Border"] = .numbers([0, 0, 1])
        case "Stamp"? where d.all["Name"] == nil: dict.all["Name"] = .name("Draft")
        default: break
        }
    }
    public init(bounds b: CGRect, forType t: PDFAnnotationSubtype, withProperties o: [AnyHashable: Any]?) {
        (id, dict) = (nil, PDFDict(["Type": .name("Annot"), "Subtype": .name(Self.bare(t.rawValue)), "Rect": .box(b), "F": .whole(4), "T": .words(""), "M": PDFFile.date(Date())]))
        switch Self.bare(t.rawValue) {
        case "Square", "Circle", "Line", "Ink": dict.all["Border"] = .numbers([0, 0, 1])
        case "Highlight", "Underline", "StrikeOut", "Squiggly": dict.all["QuadPoints"] = .numbers([b.minX, b.maxY, b.maxX, b.maxY, b.minX, b.minY, b.maxX, b.minY])
        default: break
        }
        super.init()
        for (k, v) in o ?? [:] { set(v, Self.key(k)) }
    }
    open func copy(with: NSZone? = nil) -> Any { let a = type(of: self).init(dict, nil, nil); (a.isChanged, a.leads, a.does, a.writes, a.curves, a.popup, a.shouldDisplay, a.shouldPrint) = (isChanged, leads, does, writes, curves, popup, shouldDisplay, shouldPrint); return a }

    // MARK: By key

    static func bare(_ s: String) -> String { s.hasPrefix("/") ? String(s.dropFirst()) : s }
    private static func key(_ k: AnyHashable) -> String { bare((k.base as? PDFAnnotationKey)?.rawValue ?? "\(k)") }
    private static let names: Set<String> = ["Subtype", "AS", "FT", "H", "Name"], texts: Set<String> = ["Contents", "NM", "T", "TU", "TM", "DA", "M", "URI", "CA", "RC", "AC"]
    private func thing(_ v: Any, _ k: String) -> PDFThing? {
        switch v {
        case let s as String: Self.names.contains(k) || s.hasPrefix("/") && !Self.texts.contains(k) ? .name(Self.bare(s)) : .words(s)
        case let c as UIColor: Self.say(c)
        case let d as Date: PDFFile.date(d)
        case let b as PDFBorder: b.thing
        case let a as PDFAppearanceCharacteristics: a.thing
        case let s as PDFAnnotationSubtype: .name(Self.bare(s.rawValue))
        case let s as PDFAnnotationWidgetSubtype: .name(Self.bare(s.rawValue))
        case let s as PDFAnnotationHighlightingMode: .name(Self.bare(s.rawValue))
        case let s as PDFAnnotationLineEndingStyle: .name(Self.bare(s.rawValue))
        case let s as PDFAnnotationTextIconType: .name(Self.bare(s.rawValue))
        case let r as CGRect: .box(r)
        case let n as NSNumber: CFGetTypeID(n) == CFBooleanGetTypeID() ? .yes(n.boolValue) : CFNumberIsFloatType(n) ? .real(CGFloat(n.doubleValue)) : .whole(n.intValue)
        case let n as NSValue: .box(n.cgRectValue)
        case let l as [Any]: .list(PDFList(l.compactMap { thing($0, k) }))
        case let d as [AnyHashable: Any]: .dict(PDFDict(Dictionary(d.compactMap { x in let k = Self.key(x.key); return thing(x.value, k).map { (k, $0) } }) { a, _ in a }))
        default: nil
        }
    }
    private func value(_ t: PDFThing?, _ k: String) -> Any? {
        switch t {
        case .yes(let y)?: NSNumber(value: y)
        case .whole(let n)?: NSNumber(value: n)
        case .real(let n)?: NSNumber(value: Double(n))
        case .name(let n)?: "/" + n
        case .text(let b)?: k == "M" ? PDFFile.date(PDFFile.words(b)) as Any? ?? PDFFile.words(b) : PDFFile.words(b)
        case .list(let l)?: l.items.compactMap { value(dict.file?.real($0) ?? PDFFile.bare($0), k) }
        case .dict(let d)?: Dictionary(d.all.keys.compactMap { k in value(d[k], k).map { ("/" + k as AnyHashable, $0) } }) { a, _ in a }
        default: nil
        }
    }
    @discardableResult private func set(_ v: Any, _ k: String) -> Bool {
        switch (k, v) {
        case ("A", let a as PDFAction): action = a
        case ("Dest", let d as PDFDestination): destination = d
        case ("Popup", let p as PDFAnnotation): popup = p
        case ("P", let p as PDFPage): page = p
        case ("Border", let b as PDFBorder), ("BS", let b as PDFBorder): border = b
        default: guard let t = thing(v, k) else { return false }; put(t, k)
        }
        return true
    }
    private func put(_ t: PDFThing?, _ k: String) { dict.all[k] = t; if k != "NM", k != "M", k != "F", k != "AP" { isChanged = true }; page?.changed() }
    @discardableResult open func setValue(_ v: Any, forAnnotationKey k: PDFAnnotationKey) -> Bool { set(v, Self.bare(k.rawValue)) }
    @discardableResult open func setBoolean(_ y: Bool, forAnnotationKey k: PDFAnnotationKey) -> Bool { put(.yes(y), Self.bare(k.rawValue)); return true }
    @discardableResult open func setRect(_ r: CGRect, forAnnotationKey k: PDFAnnotationKey) -> Bool { put(.box(r), Self.bare(k.rawValue)); return true }
    open func removeValue(forAnnotationKey k: PDFAnnotationKey) { let k = Self.bare(k.rawValue); if k == "A" { action = nil }; if k == "Dest" { destination = nil }; put(nil, k) }
    open func value(forAnnotationKey k: PDFAnnotationKey) -> Any? {
        let k = Self.bare(k.rawValue)
        return switch k {
        case "C", "IC": color(k)
        case "Rect": NSValue(cgRect: bounds)
        case "Border", "BS": border
        case "A": action
        case "Dest": destination
        case "P": page
        case "Popup": popup
        default: value(field(k), k)
        }
    }
    open var annotationKeyValues: [AnyHashable: Any] { Dictionary(uniqueKeysWithValues: (Array(dict.all.keys.filter { $0 != "P" }) + (page == nil || dict.file != nil && dict.all["P"] == nil ? [] : ["P"])).compactMap { k in ["Parent", "AP", "Type"].contains(k) || k == "BS" && dict.file != nil && dict.all["Border"] != nil ? nil : value(forAnnotationKey: PDFAnnotationKey(rawValue: "/" + k)).map { ("/" + (k == "BS" && dict.file != nil ? "Border" : k) as AnyHashable, $0) } }) }

    // MARK: What every one has

    public var type: String? { get { dict.name("Subtype") } set { put(newValue.map { .name(Self.bare($0)) }, "Subtype") } }
    open var bounds: CGRect {
        get { dict.box("Rect") ?? .zero }
        set {
            // What lies within goes along.
            let by = CGPoint(x: newValue.minX - bounds.minX, y: newValue.minY - bounds.minY)
            func move(_ l: [CGFloat]) -> PDFThing { .numbers(l.enumerated().map { $0.offset % 2 == 0 ? $0.element + by.x : $0.element + by.y }) }
            for k in ["QuadPoints", "L"] { if let l = dict.numbers(k) { dict.all[k] = move(l) } }
            if let l = ink { dict.all["InkList"] = .list(PDFList(l.map(move))) }
            let was = isChanged, resized = newValue.size != bounds.size
            put(.box(newValue), "Rect")
            isChanged = was || resized
        }
    }
    open var modificationDate: Date? { get { dict.text("M").flatMap { PDFFile.date($0) } } set { put(newValue.map { PDFFile.date($0) }, "M") } }
    open var userName: String? { get { dict.text("T") } set { put(newValue.map { .words($0) }, "T") } }
    open var popup: PDFAnnotation?
    /// The note that a room beside it is of.
    weak var note: PDFAnnotation?
    /// Bit 2 hides it everywhere, bit 6 on the screen, and bit 3 lets it be printed.
    private func flag(_ bit: Int) -> Bool { (dict.whole("F") ?? 0) >> (bit - 1) & 1 == 1 }
    open lazy var shouldDisplay = !flag(2) && !flag(6)
    open lazy var shouldPrint = flag(3)
    open var border: PDFBorder? { get { PDFBorder.read(dict) } set { dict.all["Border"] = nil; put(newValue?.thing, "BS") } }
    static func say(_ c: UIColor) -> PDFThing { var (r, g, b, a) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0)); c.getRed(&r, green: &g, blue: &b, alpha: &a); return .numbers(a < 1 ? [r, g, b, a] : [r, g, b]) }
    private func color(_ k: String, in d: PDFDict? = nil) -> UIColor? {
        guard let n = (d ?? dict).numbers(k) else { return nil }
        return switch n.count {
        case 1: UIColor(white: n[0], alpha: 1)
        case 3: dict.file == nil ? UIColor(red: n[0], green: n[1], blue: n[2], alpha: 1) : CGColor(colorSpace: CGColorSpaceCreateDeviceRGB(), components: n + [1]).map { UIColor(cgColor: $0) }
        case 4: dict.file == nil || (d ?? dict).file == nil ? UIColor(red: n[0], green: n[1], blue: n[2], alpha: n[3]) : UIColor(cgColor: CGColor(genericCMYKCyan: n[0], magenta: n[1], yellow: n[2], black: n[3], alpha: 1))
        default: nil
        }
    }
    /// How much of what is below a mark lets through.
    private func put(color c: UIColor?, _ k: String) { if let c, c.cgColor.alpha < 1, type != "Widget" { dict.all["CA"] = .real(c.cgColor.alpha); put(Self.say(c.withAlphaComponent(1)), k) } else { put(c.map(Self.say), k) } }
    private var alpha: CGFloat { type == "Widget" ? 1 : dict.number("CA") ?? 1 }
    open var color: UIColor { get { (color("C") ?? .black).withAlphaComponent(alpha) } set { put(color: newValue, "C") } }
    open var interiorColor: UIColor? { get { color("IC")?.withAlphaComponent(alpha) } set { put(color: newValue, "IC") } }
    open var contents: String? { get { dict.text("Contents") } set { put(newValue.map { .words($0) }, "Contents") } }
    open var toolTip: String? { type == "Widget" ? dict.text("TU") : contents }
    open var action: PDFAction? {
        get { if let does { return does }; let a = PDFAction.read(dict.dict("A"), page?.document) ?? dict.all["Dest"].flatMap { PDFDestination.read($0, page?.document) }.map { PDFActionGoTo(destination: $0) }; does = .some(a); return a }
        set { does = .some(newValue); leads = .some((newValue as? PDFActionGoTo)?.destination) }
    }
    open var destination: PDFDestination? { get { if let leads { return leads }; return (action as? PDFActionGoTo)?.destination } set { leads = .some(newValue); does = .some(newValue.map { PDFActionGoTo(destination: $0) }) } }
    open var url: URL? { get { (action as? PDFActionURL)?.url } set { action = newValue.map { PDFActionURL(url: $0) } } }
    open var hasAppearanceStream: Bool { look != nil }
    open var isHighlighted = false { didSet { if isHighlighted != oldValue { page?.changed() } } }

    // MARK: Letters

    /// `/Helv 12 Tf 1 0 0 rg`, taken apart
    private var writing: (font: String?, size: CGFloat, color: UIColor?) {
        guard let s = field("DA").flatMap({ if case .text(let b) = $0 { PDFFile.words(b) } else { nil } }) ?? dict.file?.root?.dict("AcroForm")?.text("DA") else { return (nil, 0, nil) }
        let w = s.split(whereSeparator: \.isWhitespace).map(String.init)
        func before(_ o: String, _ n: Int) -> [CGFloat]? { guard let i = w.lastIndex(of: o), i >= n else { return nil }; return w[(i - n)..<i].map { CGFloat(Double($0) ?? 0) } }
        let c = before("rg", 3).map { UIColor(red: $0[0], green: $0[1], blue: $0[2], alpha: 1) } ?? before("g", 1).map { UIColor(white: $0[0], alpha: 1) } ?? before("k", 4).map { UIColor(cgColor: CGColor(genericCMYKCyan: $0[0], magenta: $0[1], yellow: $0[2], black: $0[3], alpha: 1)) }
        let i = w.firstIndex(of: "Tf")
        return (i.flatMap { $0 >= 2 ? Self.bare(w[$0 - 2]) : nil }, i.flatMap { $0 >= 1 ? Double(w[$0 - 1]).map { CGFloat($0) } : nil } ?? 0, c)
    }
    private func write(font: UIFont?, color: UIColor?) {
        let w = writing
        var s = "/\(font?.fontName ?? w.font ?? "Helvetica") \(Double(font?.pointSize ?? w.size)) Tf"
        if let c = color ?? w.color { var (r, g, b, a) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0)); c.getRed(&r, green: &g, blue: &b, alpha: &a); s += " \(Double(r)) \(Double(g)) \(Double(b)) rg" }
        put(.words(s), "DA")
    }
    open var font: UIFont? {
        get {
            if let writes { return writes }
            let w = writing
            guard let n = w.font else { return nil }
            let real = dict.file?.root?.dict("AcroForm")?.dict("DR")?.dict("Font")?.dict(n)?.name("BaseFont") ?? n, size = w.size
            return UIFont(name: ["Helv": "Helvetica", "HeBo": "Helvetica-Bold", "TiRo": "TimesNewRomanPSMT", "Cour": "Courier", "ZaDb": "ZapfDingbatsITC"][real] ?? real, size: size) ?? UIFont(name: "Helvetica", size: size)
        }
        set { writes = newValue; write(font: newValue, color: nil) }
    }
    open var fontColor: UIColor? { get { writing.color } set { write(font: writes, color: newValue) } }
    open var alignment: NSTextAlignment { get { switch field("Q")?.whole { case 1?: .center; case 2?: .right; default: .left } } set { put(.whole(newValue == .center ? 1 : newValue == .right ? 2 : 0), "Q") } }

    // MARK: Lines and marks, counted from the corner of the bounds

    private func line(_ k: Int) -> CGPoint { let l = dict.numbers("L") ?? []; return l.count == 4 ? CGPoint(x: l[k] - bounds.minX, y: l[k + 1] - bounds.minY) : .zero }
    private func line(_ k: Int, _ p: CGPoint) { var l = dict.numbers("L") ?? [bounds.minX, bounds.minY, bounds.minX, bounds.minY]; if l.count != 4 { l = [0, 0, 0, 0] }; (l[k], l[k + 1]) = (p.x + bounds.minX, p.y + bounds.minY); put(.numbers(l), "L") }
    open var startPoint: CGPoint { get { line(0) } set { line(0, newValue) } }
    open var endPoint: CGPoint { get { line(2) } set { line(2, newValue) } }
    static let ends = ["None", "Square", "Circle", "Diamond", "OpenArrow", "ClosedArrow"]
    private func end(_ k: Int) -> PDFLineStyle { let l = dict.list("LE") ?? []; return l.indices.contains(k) ? Self.ends.firstIndex(of: l[k].name ?? "").flatMap { PDFLineStyle(rawValue: $0) } ?? .none : .none }
    private func end(_ k: Int, _ s: PDFLineStyle) { var l = [end(0), end(1)]; l[k] = s; put(.list(PDFList(l.map { .name(Self.ends[$0.rawValue]) })), "LE") }
    open var startLineStyle: PDFLineStyle { get { end(0) } set { end(0, newValue) } }
    open var endLineStyle: PDFLineStyle { get { end(1) } set { end(1, newValue) } }
    private static let icons = ["Comment", "Key", "Note", "Help", "NewParagraph", "Paragraph", "Insert"]
    open var iconType: PDFTextAnnotationIconType { get { Self.icons.firstIndex(of: dict.name("Name") ?? "Note").flatMap { PDFTextAnnotationIconType(rawValue: $0) } ?? .note } set { put(.name(Self.icons[newValue.rawValue]), "Name") } }
    open var stampName: String? { get { dict.name("Name") } set { put(newValue.map { .name(Self.bare($0)) }, "Name") } }
    /// Four corners for each mark: top left, top right, bottom left, bottom right.
    open var quadrilateralPoints: [NSValue]? {
        get { dict.numbers("QuadPoints").map { l in stride(from: 0, to: l.count - 1, by: 2).map { NSValue(cgPoint: CGPoint(x: l[$0] - bounds.minX, y: l[$0 + 1] - bounds.minY)) } } }
        set { put(newValue.map { .numbers($0.flatMap { [$0.cgPointValue.x + bounds.minX, $0.cgPointValue.y + bounds.minY] }) }, "QuadPoints") }
    }
    open var markupType: PDFMarkupType {
        get { ["Highlight": .highlight, "StrikeOut": .strikeOut, "Underline": .underline][type ?? ""] ?? .highlight }
        set { type = ["Highlight", "StrikeOut", "Underline", "Redact"][newValue.rawValue] }
    }
    private var ink: [[CGFloat]]? { dict.list("InkList")?.map { t in (t.list?.items ?? []).compactMap { (dict.file?.real($0) ?? $0).number } } }
    open var paths: [UIBezierPath]? {
        if let curves { return curves }
        return ink?.map { l in let b = UIBezierPath(); for i in stride(from: 0, to: l.count - 1, by: 2) { let p = CGPoint(x: l[i] - bounds.minX, y: l[i + 1] - bounds.minY); if i == 0 { b.move(to: p) } else { b.addLine(to: p) } }; return b }
    }
    private func put(paths: [UIBezierPath]) {
        curves = paths
        let b = bounds
        put(.list(PDFList(paths.map { p in
            var l: [CGFloat] = []
            p.cgPath.applyWithBlock { e in let e = e.pointee; switch e.type { case .moveToPoint, .addLineToPoint: l += [e.points[0].x + b.minX, e.points[0].y + b.minY]; case .addQuadCurveToPoint: l += [e.points[1].x + b.minX, e.points[1].y + b.minY]; case .addCurveToPoint: l += [e.points[2].x + b.minX, e.points[2].y + b.minY]; default: break } }
            return .numbers(l)
        })), "InkList")
    }
    open func add(_ p: UIBezierPath) { put(paths: (paths ?? []) + [p]) }
    open func remove(_ p: UIBezierPath) { put(paths: (paths ?? []).filter { $0 !== p }) }

    // MARK: Fields

    /// What a field has, or the one that it is a part of.
    private func field(_ k: String) -> PDFThing? { var d: PDFDict? = dict; for _ in 0..<16 { if let v = d?[k] { return v }; d = d?.dict("Parent") }; return nil }
    private func words(_ t: PDFThing?) -> String? { switch t { case .text(let b)?: PDFFile.words(b); case .name(let n)?: n; case .stream(let s)?: s.bytes.map(PDFFile.words); default: nil } }
    /// Set where it is now: several marks may share one field.
    private func put(field v: PDFThing?, _ k: String) {
        var d: PDFDict? = dict
        for _ in 0..<16 { if let x = d, x !== dict, x.all[k] != nil || x.all["T"] != nil && dict.all["T"] == nil { x.all[k] = v; isChanged = true; page?.changed(); return }; d = d?.dict("Parent") }
        put(v, k)
    }
    private func bit(_ n: Int) -> Bool { (field("Ff")?.whole ?? 0) >> (n - 1) & 1 == 1 }
    private func bit(_ n: Int, _ y: Bool) { let f = field("Ff")?.whole ?? 0; put(field: .whole(y ? f | 1 << (n - 1) : f & ~(1 << (n - 1))), "Ff") }
    open var fieldName: String? {
        get { var parts: [String] = [], d: PDFDict? = dict; for _ in 0..<16 { if let t = d?.text("T") { parts.insert(t, at: 0) }; d = d?.dict("Parent") }; return parts.isEmpty ? nil : parts.joined(separator: ".") }
        set { put(newValue.map { .words($0) }, "T") }
    }
    open var widgetFieldType: PDFAnnotationWidgetSubtype { get { PDFAnnotationWidgetSubtype(rawValue: field("FT")?.name.map { "/" + $0 } ?? "") } set { put(.name(Self.bare(newValue.rawValue)), "FT") } }
    open var widgetControlType: PDFWidgetControlType {
        get { widgetFieldType != .button ? .unknownControl : bit(17) ? .pushButtonControl : bit(16) ? .radioButtonControl : .checkBoxControl }
        set { bit(17, newValue == .pushButtonControl); bit(16, newValue == .radioButtonControl) }
    }
    open var isReadOnly: Bool { get { bit(1) } set { bit(1, newValue) } }
    open var isMultiline: Bool { get { bit(13) } set { bit(13, newValue) } }
    open var isPasswordField: Bool { bit(14) }
    open var hasComb: Bool { get { bit(25) } set { bit(25, newValue) } }
    open var allowsToggleToOff: Bool { get { !bit(15) } set { bit(15, !newValue) } }
    open var radiosInUnison: Bool { get { bit(26) } set { bit(26, newValue) } }
    open var isListChoice: Bool { get { widgetFieldType == .choice && !bit(18) } set { bit(18, !newValue) } }
    public var isActivatableTextField: Bool { widgetFieldType == .text && !isReadOnly }
    open var maximumLength: Int { get { field("MaxLen")?.whole ?? 0 } set { put(field: .whole(newValue), "MaxLen") } }
    open var widgetStringValue: String? { get { words(field("V")) } set { put(field: newValue.map { .words($0) }, "V") } }
    open var widgetDefaultStringValue: String? { get { words(field("DV")) } set { put(field: newValue.map { .words($0) }, "DV") } }
    private var options: [(String, String)] { (field("Opt")?.list?.items ?? []).compactMap { t in let t = dict.file?.real(t) ?? t; if let l = t.list, l.items.count > 1 { return (words(dict.file?.real(l.items[0]) ?? l.items[0]) ?? "", words(dict.file?.real(l.items[1]) ?? l.items[1]) ?? "") }; return words(t).map { ($0, $0) } } }
    private func put(values: [String], shown: [String]) { put(field: .list(PDFList(shown.enumerated().map { values.indices.contains($0.offset) && values[$0.offset] != $0.element ? .list(PDFList([.words(values[$0.offset]), .words($0.element)])) : .words($0.element) })), "Opt") }
    open var choices: [String]? { get { let o = options; return o.isEmpty ? nil : o.map(\.1) } set { put(values: options.map(\.0), shown: newValue ?? []) } }
    open var values: [String]? { get { let o = options; return o.isEmpty ? nil : o.map(\.0) } set { put(values: newValue ?? [], shown: options.isEmpty ? newValue ?? [] : options.map(\.1)) } }
    /// The name of what a button is when it is on.
    private var on: String { dict.dict("AP")?.dict("N")?.all.keys.filter { $0 != "Off" }.sorted().first ?? made ?? "Yes" }
    private var made: String?
    open var buttonWidgetStateString: String { get { on } set { made = newValue; page?.changed() } }
    open var buttonWidgetState: PDFWidgetCellState {
        get { dict.name("AS").map { $0 == "Off" ? .offState : .onState } ?? (field("V")?.name.map { $0 == on ? .onState : .offState } ?? .offState) }
        set {
            let to = newValue == .onState ? on : "Off"
            dict.all["AS"] = .name(to)
            put(field: .name(to), "V")
            isChanged = dict.all["AP"] == nil
            // One of several circles that go together puts the others off.
            if newValue == .onState, widgetControlType == .radioButtonControl, let n = fieldName { for a in page?.annotations ?? [] where a !== self && a.fieldName == n && a.widgetControlType == .radioButtonControl { a.dict.all["AS"] = .name("Off") } }
        }
    }
    open var caption: String? { get { dict.dict("MK")?.text("CA") } set { mark(newValue.map { .words($0) }, "CA") } }
    open var backgroundColor: UIColor? { get { dict.dict("MK").flatMap { color("BG", in: $0) } } set { mark(newValue.map(Self.say), "BG") } }
    private func mark(_ t: PDFThing?, _ k: String) { let d = PDFDict(dict.dict("MK")?.all ?? [:], dict.dict("MK")?.file); d.all[k] = t; put(.dict(d), "MK") }
    private var rim: UIColor? { dict.dict("MK").flatMap { color("BC", in: $0) } }

    // MARK: How it looks

    /// The drawing that the file has for it as it is now
    private var look: PDFStream? {
        guard !isChanged, let n = dict.dict("AP")?["N"] else { return nil }
        if case .stream(let s) = n { return s }
        return n.dict?.stream(dict.name("AS") ?? "Off")
    }
    /// In the space of the page, where its bounds are.
    open func draw(with b: PDFDisplayBox, in c: CGContext) {
        if let s = look, let f = dict.file {
            // Its room, turned as it says, is made to fill the bounds.
            let m = s.dict.matrix("Matrix") ?? .identity, box = (s.dict.box("BBox") ?? CGRect(origin: .zero, size: bounds.size)).applying(m), to = bounds
            guard box.width > 0, box.height > 0 else { return }
            var (across, up) = (to.width / box.width, to.height / box.height)
            // An icon keeps its shape.
            if type == "Text" { (across, up) = (min(across, up), min(across, up)) }
            c.saveGState()
            if type == "Highlight" { c.setBlendMode(.multiply); c.beginTransparencyLayer(auxiliaryInfo: nil) }
            c.concatenate(CGAffineTransform(a: across, b: 0, c: 0, d: up, tx: to.midX - box.midX * across, ty: to.midY - box.midY * up))
            PDFDrawer(f, c).draw(form: s)
            if type == "Highlight" { c.endTransparencyLayer() }
            c.restoreGState()
        } else { own(c) }
        if isHighlighted { c.saveGState(); c.setFillColor(CGColor(gray: 0, alpha: 0.2)); c.fill(bounds); c.restoreGState() }
    }
    private func letters(_ s: String, _ r: CGRect, _ c: CGContext, size usual: CGFloat = 12, middle: Bool = false) {
        let f = font ?? UIFont(name: "Helvetica", size: usual)!, p = NSMutableParagraphStyle()
        p.alignment = alignment
        if middle { p.lineBreakMode = .byClipping }
        let t = NSAttributedString(string: s, attributes: [.font: f.pointSize > 0 ? f : f.withSize(usual), .foregroundColor: fontColor ?? .black, .paragraphStyle: p])
        UIGraphicsPushContext(c)
        c.saveGState()
        c.clip(to: r)
        c.translateBy(x: r.minX, y: r.maxY)
        c.scaleBy(x: 1, y: -1)
        t.draw(in: CGRect(x: 0, y: middle ? (r.height - t.size().height) / 2 : 0, width: r.width, height: r.height))
        c.restoreGState()
        UIGraphicsPopContext()
    }
    private func own(_ c: CGContext) {
        let b = bounds, rim = border, wide = rim?.lineWidth ?? 1, ink = color.cgColor
        // Around a link and a text a line of one is as thin as the screen has any (measured).
        func around() {
            guard let rim, rim.lineWidth > 0 else { return }
            let w = rim.lineWidth <= 1 ? 1 / max(1e-3, hypot(c.ctm.a, c.ctm.b)) : rim.lineWidth
            c.stroke(b.insetBy(dx: w / 2, dy: w / 2), width: w)
        }
        c.saveGState()
        defer { c.restoreGState() }
        c.setStrokeColor(ink)
        c.setLineWidth(wide)
        c.setLineDash(phase: 0, lengths: rim?.dashes ?? [])
        switch type {
        case "Highlight"?, "Underline"?, "StrikeOut"?:
            let q = (quadrilateralPoints ?? [CGPoint(x: 0, y: b.height), CGPoint(x: b.width, y: b.height), .zero, CGPoint(x: b.width, y: 0)].map { NSValue(cgPoint: $0) }).map { CGPoint(x: $0.cgPointValue.x + b.minX, y: $0.cgPointValue.y + b.minY) }
            if type == "Highlight" { c.setBlendMode(.multiply) }
            c.setFillColor(ink)
            for i in stride(from: 0, to: q.count - 3, by: 4) {
                let (a, d, e, f) = (q[i], q[i + 1], q[i + 2], q[i + 3]), high = hypot(a.x - e.x, a.y - e.y)
                switch type {
                case "Highlight"?:
                    // As a pen leaves it: a tenth of the height stays free above and below, and its ends are round.
                    c.saveGState()
                    let w = hypot(f.x - e.x, f.y - e.y), h = high
                    guard w > 0, h > 0 else { c.restoreGState(); continue }
                    c.concatenate(CGAffineTransform(a: (f.x - e.x) / w, b: (f.y - e.y) / w, c: (a.x - e.x) / h, d: (a.y - e.y) / h, tx: e.x, ty: e.y))
                    c.beginPath()
                    c.move(to: CGPoint(x: 0, y: h / 2))
                    c.addCurve(to: CGPoint(x: h * 0.2, y: h * 0.9), control1: CGPoint(x: 0, y: h * 0.7), control2: CGPoint(x: h * 0.1, y: h * 0.9))
                    c.addLine(to: CGPoint(x: w - h * 0.2, y: h * 0.9))
                    c.addCurve(to: CGPoint(x: w, y: h / 2), control1: CGPoint(x: w - h * 0.1, y: h * 0.9), control2: CGPoint(x: w, y: h * 0.7))
                    c.addCurve(to: CGPoint(x: w - h * 0.2, y: h * 0.1), control1: CGPoint(x: w, y: h * 0.3), control2: CGPoint(x: w - h * 0.1, y: h * 0.1))
                    c.addLine(to: CGPoint(x: h * 0.2, y: h * 0.1))
                    c.addCurve(to: CGPoint(x: 0, y: h / 2), control1: CGPoint(x: h * 0.1, y: h * 0.1), control2: CGPoint(x: 0, y: h * 0.3))
                    c.fillPath()
                    c.restoreGState()
                case "Underline"?: c.setLineWidth(high * 0.08); c.strokeLineSegments(between: [CGPoint(x: e.x, y: e.y + high * 0.08), CGPoint(x: f.x, y: f.y + high * 0.08)])
                default: c.setLineWidth(high * 0.08); c.strokeLineSegments(between: [CGPoint(x: (a.x + e.x) / 2, y: (a.y + e.y) / 2), CGPoint(x: (d.x + f.x) / 2, y: (d.y + f.y) / 2)])
                }
            }
        case "Square"?, "Circle"?:
            let r = b.insetBy(dx: wide / 2, dy: wide / 2), p = type == "Square" ? CGPath(rect: r, transform: nil) : CGPath(ellipseIn: r, transform: nil)
            if let f = interiorColor { c.setFillColor(f.cgColor); c.addPath(p); c.fillPath() }
            if wide > 0 { c.addPath(p); c.strokePath() }
        case "Line"?:
            let (p, q) = (startPoint, endPoint), (a, d) = (CGPoint(x: p.x + b.minX, y: p.y + b.minY), CGPoint(x: q.x + b.minX, y: q.y + b.minY))
            c.strokeLineSegments(between: [a, d])
            end(startLineStyle, a, from: d, wide, c)
            end(endLineStyle, d, from: a, wide, c)
        case "Ink"?:
            c.translateBy(x: b.minX, y: b.minY)
            c.setLineCap(.round)
            c.setLineJoin(.round)
            for p in paths ?? [] { c.setLineWidth(rim == nil && curves != nil ? p.lineWidth : wide); c.addPath(p.cgPath); c.strokePath() }
        case "FreeText"?:
            if dict.all["C"] != nil { c.setFillColor(ink); c.fill(b) }
            c.setStrokeColor(CGColor(gray: 0, alpha: 1))
            around()
            if let s = contents { letters(s, b.insetBy(dx: max(rim?.lineWidth ?? 0, 0) + 2, dy: max(rim?.lineWidth ?? 0, 0) + 2), c) }
        case "Link"?: if dict.all["C"] != nil { around() }
        case "Text"?:
            // A sheet with a corner folded
            let w = (b.width - 1) * 0.84, h = b.height - 1, r = CGRect(x: b.midX - w / 2, y: b.minY + 0.5, width: w, height: h), fold = CGPoint(x: r.maxX - w / 4, y: r.minY + h / 4)
            c.setFillColor(ink); c.setStrokeColor(CGColor(gray: 0, alpha: 1)); c.setLineWidth(1)
            c.addLines(between: [CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.minX, y: r.maxY), CGPoint(x: r.maxX, y: r.maxY), CGPoint(x: r.maxX, y: fold.y), CGPoint(x: fold.x, y: r.minY), CGPoint(x: r.minX, y: r.minY)])
            c.drawPath(using: .fillStroke)
            c.strokeLineSegments(between: [CGPoint(x: r.maxX, y: fold.y), fold, fold, CGPoint(x: fold.x, y: r.minY)])
        case "Widget"?: widget(b, wide, c)
        default: break
        }
    }
    private func end(_ s: PDFLineStyle, _ p: CGPoint, from q: CGPoint, _ wide: CGFloat, _ c: CGContext) {
        let n = 3 * wide + 3, turn = atan2(q.y - p.y, q.x - p.x)
        guard s != .none else { return }
        c.saveGState()
        c.translateBy(x: p.x, y: p.y)
        c.rotate(by: turn)
        c.setLineDash(phase: 0, lengths: [])
        c.setFillColor((interiorColor ?? color).cgColor)
        let l: [CGPoint] = switch s { case .square: [CGPoint(x: -n / 2, y: -n / 2), CGPoint(x: n / 2, y: -n / 2), CGPoint(x: n / 2, y: n / 2), CGPoint(x: -n / 2, y: n / 2)]; case .diamond: [CGPoint(x: -n / 2, y: 0), CGPoint(x: 0, y: n / 2), CGPoint(x: n / 2, y: 0), CGPoint(x: 0, y: -n / 2)]; default: [CGPoint(x: n * 1.5, y: n * 0.75), .zero, CGPoint(x: n * 1.5, y: -n * 0.75)] }
        if s == .circle { c.addEllipse(in: CGRect(x: -n / 2, y: -n / 2, width: n, height: n)) } else { c.addLines(between: l); if s != .openArrow { c.closePath() } }
        c.drawPath(using: s == .openArrow ? .stroke : .fillStroke)
        c.restoreGState()
    }
    private func widget(_ b: CGRect, _ wide: CGFloat, _ c: CGContext) {
        let round = widgetControlType == .radioButtonControl, room = b.insetBy(dx: wide / 2, dy: wide / 2)
        if let f = backgroundColor { c.setFillColor(f.cgColor); if round { c.fillEllipse(in: b) } else { c.fill(b) } }
        if let rim { c.setStrokeColor(rim.cgColor); if round { c.strokeEllipse(in: room) } else { c.stroke(room) } }
        switch widgetFieldType {
        case .button where widgetControlType == .pushButtonControl: if let s = caption { letters(s, b.insetBy(dx: 2, dy: 1), c, middle: true) }
        case .button:
            guard buttonWidgetState == .onState else { return }
            let n = min(b.width, b.height), i = b.insetBy(dx: (b.width - n) / 2 + n * 0.25, dy: (b.height - n) / 2 + n * 0.25)
            c.setFillColor((fontColor ?? .black).cgColor)
            c.setStrokeColor((fontColor ?? .black).cgColor)
            if round { c.fillEllipse(in: i) } else { c.setLineWidth(n / 10); c.addLines(between: [CGPoint(x: i.minX, y: i.midY), CGPoint(x: i.minX + i.width * 0.35, y: i.minY), CGPoint(x: i.maxX, y: i.maxY)]); c.strokePath() }
        case .text, .choice:
            guard let v = widgetStringValue, !v.isEmpty else { return }
            let shown = widgetFieldType == .choice ? options.first { $0.0 == v }?.1 ?? v : isPasswordField ? String(repeating: "•", count: v.count) : v, usual = isMultiline ? 12 : min(12, max(4, b.height * 0.7))
            if hasComb, maximumLength > 0 { let n = b.width / CGFloat(maximumLength); for (i, x) in shown.enumerated() { letters(String(x), CGRect(x: b.minX + CGFloat(i) * n, y: b.minY, width: n, height: b.height), c, size: usual, middle: true) } }
            else { letters(shown, b.insetBy(dx: 2, dy: isMultiline ? 2 : 0), c, size: usual, middle: !isMultiline) }
        default: break
        }
    }

    // MARK: Writing

    /// What a file says of it. Whoever can't draw it finds how it looks beside it.
    func say(_ w: PDFWriter, _ page: Int, _ file: PDFFile?) -> [String: PDFThing] {
        let mine = dict.all.filter { $0.key != "Popup" && $0.key != "P" && !(isChanged && $0.key == "AP") && !(does != nil && ($0.key == "A" || $0.key == "Dest")) }
        var d = dict.file.map { w.out.copy(PDFDict(mine), from: $0) } ?? mine
        d["P"] = .ref(page, 0)
        if d["Type"] == nil { d["Type"] = .name("Annot") }
        // Without one a reader draws a line around it.
        if d["Border"] == nil, d["BS"] == nil { d["Border"] = .numbers([0, 0, 0]) }
        if let x = does { if let g = (x as? PDFActionGoTo)?.destination.say(w) { d["Dest"] = g } else if let a = x?.say(w) { d["A"] = .dict(PDFDict(["Type": .name("Action")].merging(a) { $1 })) } }
        if let p = popup.flatMap(w.number) { d["Popup"] = .ref(p, 0) }
        if let p = note.flatMap(w.number) { d["Parent"] = .ref(p, 0) }
        if d["AP"] == nil, type != "Link", type != "Popup", !bounds.isEmpty {
            func form(_ state: PDFWidgetCellState? = nil) -> PDFThing {
                let was = dict.all["AS"]
                if let state { dict.all["AS"] = .name(state == .onState ? on : "Off") }
                let (text, needs) = w.drawing(bounds) { self.draw(with: .mediaBox, in: $0) }
                dict.all["AS"] = was
                return w.out.put(["Type": .name("XObject"), "Subtype": .name("Form"), "BBox": .box(bounds), "Resources": needs], text)
            }
            if widgetFieldType == .button, widgetControlType != .pushButtonControl { d["AP"] = .dict(PDFDict(["N": .dict(PDFDict([on: form(.onState), "Off": form(.offState)]))])); d["AS"] = .name(buttonWidgetState == .onState ? on : "Off") }
            else { d["AP"] = .dict(PDFDict(["N": form()])) }
        }
        return d
    }
    open override var description: String { "<PDFAnnotation: 0x\(String(UInt(bitPattern: ObjectIdentifier(self).hashValue), radix: 16))> Type: '\(type ?? "")', Bounds: (\(bounds.minX), \(bounds.minY)) [\(bounds.width), \(bounds.height)]" }
}
