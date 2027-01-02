@_spi(Modules) import CoreGraphics
import UIKit

// Names that say a part of an annotation's dictionary in another way.

@_foreign public enum PDFSelectionGranularity: UInt, Sendable { case character, word, line }
public struct PDFBorderKey: RawRepresentable, Hashable, Sendable {
    public var rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let lineWidth = Self(rawValue: "/W"), style = Self(rawValue: "/S"), dashPattern = Self(rawValue: "/D")
}
public struct PDFAppearanceCharacteristicsKey: RawRepresentable, Hashable, Sendable {
    public var rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let backgroundColor = Self(rawValue: "/BG"), borderColor = Self(rawValue: "/BC"), rotation = Self(rawValue: "/R"), caption = Self(rawValue: "/CA"), rolloverCaption = Self(rawValue: "/RC"), downCaption = Self(rawValue: "/AC")
}
/// How a field looks, as `MK` of its annotation says it.
open nonisolated class PDFAppearanceCharacteristics: NSObject, NSCopying, @unchecked Sendable {
    public var controlType = PDFWidgetControlType.unknownControl, backgroundColor: UIColor?, borderColor: UIColor?, rotation = 0, caption: String?, rolloverCaption: String?, downCaption: String?
    public override init() { super.init() }
    open func copy(with: NSZone? = nil) -> Any {
        let c = PDFAppearanceCharacteristics()
        (c.controlType, c.backgroundColor, c.borderColor, c.rotation, c.caption, c.rolloverCaption, c.downCaption) = (controlType, backgroundColor, borderColor, rotation, caption, rolloverCaption, downCaption)
        return c
    }
    open var appearanceCharacteristicsKeyValues: [AnyHashable: Any] {
        var all: [AnyHashable: Any] = [PDFAppearanceCharacteristicsKey.rotation.rawValue: rotation]
        for (k, v) in [(.backgroundColor, backgroundColor), (.borderColor, borderColor), (.caption, caption), (.rolloverCaption, rolloverCaption), (.downCaption, downCaption)] as [(PDFAppearanceCharacteristicsKey, Any?)] { if let v { all[k.rawValue] = v } }
        return all
    }
    var thing: PDFThing {
        var d: [String: PDFThing] = [:]
        if let backgroundColor { d["BG"] = PDFAnnotation.say(backgroundColor) }
        if let borderColor { d["BC"] = PDFAnnotation.say(borderColor) }
        if rotation != 0 { d["R"] = .whole(rotation) }
        for (k, s) in [("CA", caption), ("RC", rolloverCaption), ("AC", downCaption)] { if let s { d[k] = .words(s) } }
        return .dict(PDFDict(d))
    }
}
extension PDFAnnotation {
    public class func lineStyle(fromName n: String) -> PDFLineStyle { ends.firstIndex(of: bare(n)).flatMap { PDFLineStyle(rawValue: $0) } ?? .none }
    public class func name(for s: PDFLineStyle) -> String { "/" + ends[s.rawValue] }
}
extension PDFDestination { public convenience init(page p: PDFPage, atPoint q: CGPoint) { self.init(page: p, at: q) } }
extension PDFActionRemoteGoTo { public convenience init(pageIndex i: Int, atPoint p: CGPoint, fileURL u: URL) { self.init(pageIndex: i, at: p, fileURL: u) } }
