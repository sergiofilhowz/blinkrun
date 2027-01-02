import CoreGraphics

/// What UIKit calls the looks of an `AttributedString`: `text.font`, `text.foregroundColor` with a `UIFont` and a `UIColor`. They are the
/// same looks that an `NSAttributedString` has under its keys.
extension AttributeScopes {
    public var uiKit: UIKitAttributes.Type { UIKitAttributes.self }
    public struct UIKitAttributes: AttributeScope {
        public enum FontAttribute: CodableAttributedStringKey { public typealias Value = UIFont; public static let name = "NSFont" }
        public enum ParagraphStyleAttribute: CodableAttributedStringKey { public typealias Value = NSParagraphStyle; public static let name = "NSParagraphStyle" }
        public enum ForegroundColorAttribute: CodableAttributedStringKey { public typealias Value = UIColor; public static let name = "NSColor" }
        public enum BackgroundColorAttribute: CodableAttributedStringKey { public typealias Value = UIColor; public static let name = "NSBackgroundColor" }
        public enum LigatureAttribute: CodableAttributedStringKey { public typealias Value = Int; public static let name = "NSLigature" }
        public enum KernAttribute: CodableAttributedStringKey { public typealias Value = CGFloat; public static let name = "NSKern" }
        public enum TrackingAttribute: CodableAttributedStringKey { public typealias Value = CGFloat; public static let name = "CTTracking" }
        public enum StrikethroughStyleAttribute: CodableAttributedStringKey, ObjectiveCConvertibleAttributedStringKey { public typealias Value = NSUnderlineStyle; public static let name = "NSStrikethrough" }
        public enum UnderlineStyleAttribute: CodableAttributedStringKey, ObjectiveCConvertibleAttributedStringKey { public typealias Value = NSUnderlineStyle; public static let name = "NSUnderline" }
        public enum StrokeColorAttribute: CodableAttributedStringKey { public typealias Value = UIColor; public static let name = "NSStrokeColor" }
        public enum StrokeWidthAttribute: CodableAttributedStringKey { public typealias Value = CGFloat; public static let name = "NSStrokeWidth" }
        public enum ShadowAttribute: CodableAttributedStringKey { public typealias Value = NSShadow; public static let name = "NSShadow" }
        public enum AttachmentAttribute: CodableAttributedStringKey { public typealias Value = NSTextAttachment; public static let name = "NSAttachment" }
        public enum BaselineOffsetAttribute: CodableAttributedStringKey { public typealias Value = CGFloat; public static let name = "NSBaselineOffset" }
        public enum UnderlineColorAttribute: CodableAttributedStringKey { public typealias Value = UIColor; public static let name = "NSUnderlineColor" }
        public enum StrikethroughColorAttribute: CodableAttributedStringKey { public typealias Value = UIColor; public static let name = "NSStrikethroughColor" }
        public enum ObliquenessAttribute: CodableAttributedStringKey { public typealias Value = CGFloat; public static let name = "NSObliqueness" }
        public enum TextEffectAttribute: CodableAttributedStringKey, ObjectiveCConvertibleAttributedStringKey {
            public typealias Value = NSAttributedString.TextEffectStyle
            public static let name = "NSTextEffect"
            public static func objectiveCValue(for v: Value) throws -> NSString { v.rawValue as NSString }
            public static func value(for o: NSString) throws -> Value { Value(rawValue: o as String) }
        }
        public enum TextItemTagAttribute: CodableAttributedStringKey { public typealias Value = String; public static let name = "UITextItemTagAttribute" }
        public enum AdaptiveImageGlyphAttribute: CodableAttributedStringKey, ObjectiveCConvertibleAttributedStringKey {
            public typealias Value = AttributedString.AdaptiveImageGlyph
            public static let name = NSAttributedString.Key.adaptiveImageGlyph.rawValue, inheritedByAddedText = false, runBoundaries: AttributedString.AttributeRunBoundaries? = .character("\u{FFFC}")
            public static func objectiveCValue(for v: Value) throws -> NSAdaptiveImageGlyph { v.own }
            public static func value(for o: NSAdaptiveImageGlyph) throws -> Value { Value(o) }
        }
        public let textEffect: TextEffectAttribute, textItemTag: TextItemTagAttribute, adaptiveImageGlyph: AdaptiveImageGlyphAttribute
        public let font: FontAttribute, paragraphStyle: ParagraphStyleAttribute, foregroundColor: ForegroundColorAttribute, backgroundColor: BackgroundColorAttribute, ligature: LigatureAttribute, kern: KernAttribute, tracking: TrackingAttribute
        public let strikethroughStyle: StrikethroughStyleAttribute, underlineStyle: UnderlineStyleAttribute, strokeColor: StrokeColorAttribute, strokeWidth: StrokeWidthAttribute, shadow: ShadowAttribute, attachment: AttachmentAttribute
        public let baselineOffset: BaselineOffsetAttribute, underlineColor: UnderlineColorAttribute, strikethroughColor: StrikethroughColorAttribute, obliqueness: ObliquenessAttribute, foundation: FoundationAttributes, accessibility: AccessibilityAttributes
    }
}
extension AttributeDynamicLookup { public subscript<T: AttributedStringKey>(dynamicMember path: KeyPath<AttributeScopes.UIKitAttributes, T>) -> T { self[T.self] } }

private func unwritten(_ what: Any) -> Never { unready("\(what) of an AttributedString in an archive or JSON") }
extension EncodableAttributedStringKey where Value: NSObject { public static func encode(_ v: Value, to e: any Encoder) throws { unwritten(Value.self) } }
extension DecodableAttributedStringKey where Value: NSObject { public static func decode(from d: any Decoder) throws -> Value { unwritten(Value.self) } }
extension EncodableAttributedStringKey where Value == NSUnderlineStyle { public static func encode(_ v: Value, to e: any Encoder) throws { try v.rawValue.encode(to: e) } }
extension DecodableAttributedStringKey where Value == NSUnderlineStyle { public static func decode(from d: any Decoder) throws -> Value { NSUnderlineStyle(rawValue: try Int(from: d)) } }
extension ObjectiveCConvertibleAttributedStringKey where Value == NSUnderlineStyle {
    public static func objectiveCValue(for v: NSUnderlineStyle) throws -> NSNumber { v.rawValue as NSNumber }
    public static func value(for o: NSNumber) throws -> NSUnderlineStyle { NSUnderlineStyle(rawValue: o.intValue) }
}
extension AttributeScopes.UIKitAttributes.TextEffectAttribute {
    public static func encode(_ v: Value, to e: any Encoder) throws { try v.rawValue.encode(to: e) }
    public static func decode(from d: any Decoder) throws -> Value { Value(rawValue: try String(from: d)) }
}

/// The scope that goes over to and from an NSAttributedString by itself: see _LooksOfModule.
final class _Looks: _LooksOfModule { override class var scope: any AttributeScope.Type { AttributeScopes.UIKitAttributes.self } }
