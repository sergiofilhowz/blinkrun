import CoreGraphics
import Foundation

// For who reads with the fingers. No such display is ever beside this phone, so nobody makes a map or asks for one; a map that is
// decoded holds what it was given.

open class AXBrailleMap: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    /// How many pins it has
    public let dimensions: CGSize
    private var pins: [Float]
    private init(_ size: CGSize, _ pins: [Float]) { (dimensions, self.pins) = (size, pins) }
    /// The first pin is at the bottom, on the left.
    private func index(_ p: CGPoint) -> Int? {
        let x = Int(p.x), y = Int(p.y), w = Int(dimensions.width)
        return x >= 0 && y >= 0 && x < w && y < Int(dimensions.height) ? y * w + x : nil
    }
    open func setHeight(_ status: Float, at point: CGPoint) { if let i = index(point) { pins[i] = min(1, max(0, status)) } }
    open func height(at point: CGPoint) -> Float { index(point).map { pins[$0] } ?? 0 }
    open subscript(point: CGPoint) -> Float { get { height(at: point) } set { setHeight(newValue, at: point) } }
    open func present(_ image: CGImage) { unready("a picture on a braille display") }
    open func copy(with: NSZone? = nil) -> Any { AXBrailleMap(dimensions, pins) }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) {
        let w = c.decodeInteger(forKey: "width"), h = c.decodeInteger(forKey: "height"), d = c.decodeObject(of: NSData.self, forKey: "pins") as Data? ?? Data()
        guard w >= 0, h >= 0, d.count == w * h else { return nil }
        (dimensions, pins) = (CGSize(width: w, height: h), d.map { Float($0) / 255 })
    }
    open func encode(with c: NSCoder) {
        c.encode(Int(dimensions.width), forKey: "width"); c.encode(Int(dimensions.height), forKey: "height")
        c.encode(NSData(data: Data(pins.map { UInt8(($0 * 255).rounded()) })), forKey: "pins")
    }
}
@MainActor @preconcurrency public protocol AXBrailleMapRenderer: NSObjectProtocol {
    var accessibilityBrailleMapRenderRegion: CGRect { get set }
    var accessibilityBrailleMapRenderer: (AXBrailleMap) -> Void { get set }
}
extension AXBrailleMapRenderer {
    public var accessibilityBrailleMapRenderRegion: CGRect { get { .zero } set {} }
    public var accessibilityBrailleMapRenderer: (AXBrailleMap) -> Void { get { { _ in } } set {} }
}

/// How the letters of a language are written in dots. A phone has hundreds of these tables, and none is here.
public final class AXBrailleTable: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let identifier: String
    public init?(identifier: String) { unready("the tables of braille") }
    public init?(coder: NSCoder) { unready("the tables of braille") }
    public func encode(with c: NSCoder) { c.encode(identifier, forKey: "identifier") }
    public static var supportsSecureCoding: Bool { true }
    public func copy(with: NSZone? = nil) -> Any { self }
    public var isEightDot: Bool { unready("the tables of braille") }
    public var language: Locale.Language { unready("the tables of braille") }
    public var locales: Set<Locale> { unready("the tables of braille") }
    public var localizedName: String { unready("the tables of braille") }
    public var localizedProviderName: String { unready("the tables of braille") }
    public var providerIdentifier: String { unready("the tables of braille") }
    public class func defaultTable(for locale: Locale) -> AXBrailleTable? { unready("the tables of braille") }
    public class func languageAgnosticTables() -> Set<AXBrailleTable> { unready("the tables of braille") }
    public class func supportedLocales() -> Set<Locale> { unready("the tables of braille") }
    public class func tables(for locale: Locale) -> Set<AXBrailleTable> { unready("the tables of braille") }
}
public final class AXBrailleTranslator: NSObject, @unchecked Sendable {
    private let table: AXBrailleTable
    public init(brailleTable: AXBrailleTable) { table = brailleTable }
    public func translatePrintText(_ printText: String) -> AXBrailleTranslationResult { unready("words in braille") }
    public func backTranslateBraille(_ braille: String) -> AXBrailleTranslationResult { unready("words in braille") }
}
public final class AXBrailleTranslationResult: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let resultString: String
    public init?(coder: NSCoder) { unready("words in braille") }
    public func encode(with c: NSCoder) { c.encode(resultString, forKey: "resultString") }
    public static var supportsSecureCoding: Bool { true }
    public func copy(with: NSZone? = nil) -> Any { self }
    public func inputIndex(forResultIndex resultIndex: String.Index) -> String.Index? { unready("words in braille") }
}
