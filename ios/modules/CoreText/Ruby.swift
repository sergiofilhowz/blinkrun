import CoreGraphics
import Foundation

// Small words over others that say how those are read, as in Japanese.

@_foreign public enum CTRubyAlignment: UInt8, Sendable { case auto, start, center, end, distributeLetter, distributeSpace, lineEdge, invalid = 255 }
@_foreign public enum CTRubyOverhang: UInt8, Sendable { case auto, start, end, none, invalid = 255 }
@_foreign public enum CTRubyPosition: UInt8, Sendable { case before, after, interCharacter, inline }
public final class CTRubyAnnotation: _CTKind, @unchecked Sendable {
    public var _cfType: CFTypeID { 303 }
    let alignment: CTRubyAlignment, overhang: CTRubyOverhang, factor: CGFloat
    /// What stands over the words, under them, and so on
    let texts: [CTRubyPosition: String], looks: [NSAttributedString.Key: Any]
    public var _values: AnyHashable? { [alignment, overhang, factor, texts, looks as NSDictionary] as [AnyHashable?] }
    init(_ a: CTRubyAlignment, _ o: CTRubyOverhang, _ f: CGFloat, _ t: [CTRubyPosition: String], _ l: [NSAttributedString.Key: Any] = [:]) { (alignment, overhang, factor, texts, looks) = (a, o, f, t, l) }
}
public func CTRubyAnnotationGetTypeID() -> CFTypeID { 303 }
public func CTRubyAnnotationCreate(_ a: CTRubyAlignment, _ o: CTRubyOverhang, _ factor: CGFloat, _ text: UnsafeMutablePointer<Unmanaged<CFString>?>) -> CTRubyAnnotation {
    CTRubyAnnotation(a, o, factor, Dictionary(uniqueKeysWithValues: (0..<4).compactMap { i in text[i].map { (CTRubyPosition(rawValue: UInt8(i))!, $0.takeUnretainedValue() as String) } }))
}
public func CTRubyAnnotationCreateWithAttributes(_ a: CTRubyAlignment, _ o: CTRubyOverhang, _ p: CTRubyPosition, _ s: CFString, _ attributes: CFDictionary) -> CTRubyAnnotation {
    var looks: [NSAttributedString.Key: Any] = [:]
    for (k, v) in attributes as NSDictionary { looks[NSAttributedString.Key(rawValue: k as! String)] = v }
    return CTRubyAnnotation(a, o, (looks[.init(kCTRubyAnnotationSizeFactorAttributeName as String)] as? NSNumber).map { CGFloat($0.doubleValue) } ?? 0.5, [p: s as String], looks)
}
public func CTRubyAnnotationCreateCopy(_ r: CTRubyAnnotation) -> CTRubyAnnotation { r }
public func CTRubyAnnotationGetAlignment(_ r: CTRubyAnnotation) -> CTRubyAlignment { r.alignment }
public func CTRubyAnnotationGetOverhang(_ r: CTRubyAnnotation) -> CTRubyOverhang { r.overhang }
public func CTRubyAnnotationGetSizeFactor(_ r: CTRubyAnnotation) -> CGFloat { r.factor }
public func CTRubyAnnotationGetTextForPosition(_ r: CTRubyAnnotation, _ p: CTRubyPosition) -> CFString? { r.texts[p].map { $0 as CFString } }

// MARK: Pictures that stand for letters

/// Something that has a picture for each size of the letters beside it.
public protocol CTAdaptiveImageProviding: NSObjectProtocol {
    func image(forProposedSize s: CGSize, scaleFactor k: CGFloat, imageOffset: UnsafeMutablePointer<CGPoint>, imageSize: UnsafeMutablePointer<CGSize>) -> CGImage?
}
/// It takes the room of one of the font's own pictures.
public func CTFontGetTypographicBoundsForAdaptiveImageProvider(_ f: CTFont, _ p: (any CTAdaptiveImageProviding)?) -> CGRect {
    let own = CTLine(NSAttributedString(string: "\u{1F600}", attributes: [.init(kCTFontAttributeName as String): f])), h = own.heights
    return CGRect(x: 0, y: -h.down, width: own.width, height: h.up + h.down)
}
public func CTFontDrawImageFromAdaptiveImageProviderAtPoint(_ f: CTFont, _ p: any CTAdaptiveImageProviding, _ at: CGPoint, _ ctx: CGContext) {
    let room = CTFontGetTypographicBoundsForAdaptiveImageProvider(f, p), t = ctx.ctm
    var off = CGPoint.zero, size = room.size
    guard let i = p.image(forProposedSize: room.size, scaleFactor: hypot(t.a, t.b), imageOffset: &off, imageSize: &size) else { return }
    ctx.draw(i, in: CGRect(origin: CGPoint(x: at.x + room.minX + off.x, y: at.y + room.minY + off.y), size: size))
}
