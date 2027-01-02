import CoreGraphics

/// What UIKit calls the looks of an `AttributedString`: `text.font`, `text.foregroundColor` with a `UIFont` and a `UIColor`. They are the
/// same looks that an `NSAttributedString` has under its keys.
extension AttributeScopes {
    public var uiKit: UIKitAttributes.Type { UIKitAttributes.self }
    public struct UIKitAttributes: AttributeScope {
        public enum FontAttribute: AttributedStringKey { public typealias Value = UIFont; public static let name = "NSFont" }
        public enum ParagraphStyleAttribute: AttributedStringKey { public typealias Value = NSParagraphStyle; public static let name = "NSParagraphStyle" }
        public enum ForegroundColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = "NSColor" }
        public enum BackgroundColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = "NSBackgroundColor" }
        public enum LigatureAttribute: AttributedStringKey { public typealias Value = Int; public static let name = "NSLigature" }
        public enum KernAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = "NSKern" }
        public enum TrackingAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = "CTTracking" }
        public enum StrikethroughStyleAttribute: AttributedStringKey { public typealias Value = NSUnderlineStyle; public static let name = "NSStrikethrough" }
        public enum UnderlineStyleAttribute: AttributedStringKey { public typealias Value = NSUnderlineStyle; public static let name = "NSUnderline" }
        public enum StrokeColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = "NSStrokeColor" }
        public enum StrokeWidthAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = "NSStrokeWidth" }
        public enum ShadowAttribute: AttributedStringKey { public typealias Value = NSShadow; public static let name = "NSShadow" }
        public enum AttachmentAttribute: AttributedStringKey { public typealias Value = NSTextAttachment; public static let name = "NSAttachment" }
        public enum BaselineOffsetAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = "NSBaselineOffset" }
        public enum UnderlineColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = "NSUnderlineColor" }
        public enum StrikethroughColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = "NSStrikethroughColor" }
        public enum ObliquenessAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = "NSObliqueness" }
        public enum TextEffectAttribute: ObjectiveCConvertibleAttributedStringKey {
            public typealias Value = NSAttributedString.TextEffectStyle
            public static let name = "NSTextEffect"
            public static func objectiveCValue(for v: Value) throws -> NSString { v.rawValue as NSString }
            public static func value(for o: NSString) throws -> Value { Value(rawValue: o as String) }
        }
        public enum TextItemTagAttribute: AttributedStringKey { public typealias Value = String; public static let name = "UITextItemTagAttribute" }
        public enum AdaptiveImageGlyphAttribute: ObjectiveCConvertibleAttributedStringKey {
            public typealias Value = AttributedString.AdaptiveImageGlyph
            public static let name = NSAttributedString.Key.adaptiveImageGlyph.rawValue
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

/// The scope that goes over to and from an NSAttributedString by itself: see _LooksOfModule.
final class _Looks: _LooksOfModule { override class var scope: any AttributeScope.Type { AttributeScopes.UIKitAttributes.self } }
