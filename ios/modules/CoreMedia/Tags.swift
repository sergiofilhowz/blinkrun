// What a picture among several is for: the left eye's, the second layer's, and what is known of what.

/// A word of a kind, with a number that only the kind tells how to read
public class CMTag: Hashable, CustomStringConvertible, @unchecked Sendable {
    public typealias RawCategory = FourCharCode
    public enum Value: Hashable, Sendable {
        case int64(Int64), float64(Float64), flags(UInt64), osType(OSType)
        fileprivate var said: String { switch self { case .int64(let v): "\(v)"; case .float64(let v): "\(v)"; case .flags(let v): "0x" + String(v, radix: 16); case .osType(let v): "'" + letters(v) + "'" } }
    }
    public final let rawCategory: RawCategory, rawTagValue: Value
    public init(rawCategory: RawCategory, rawTagValue: Value) { (self.rawCategory, self.rawTagValue) = (rawCategory, rawTagValue) }
    public static func == (a: CMTag, b: CMTag) -> Bool { a.rawCategory == b.rawCategory && a.rawTagValue == b.rawTagValue }
    public func hash(into h: inout Hasher) { h.combine(rawCategory); h.combine(rawTagValue) }
    public var description: String { "{category:'\(letters(rawCategory))' value:\(rawTagValue.said)}" }
    public func value<T: Sendable>(onlyIfMatching c: CMTypedTag<T>.Category) -> T? { c.rawCategory == rawCategory ? c.read(rawTagValue) : nil }

    public static func mediaType(_ v: CMFormatDescription.MediaType) -> CMTypedTag<CMFormatDescription.MediaType> { CMTypedTag(category: .mediaType, value: v) }
    public static func mediaSubType(_ v: CMFormatDescription.MediaSubType) -> CMTypedTag<CMFormatDescription.MediaSubType> { CMTypedTag(category: .mediaSubType, value: v) }
    public static func trackID(_ v: CMPersistentTrackID) -> CMTypedTag<CMPersistentTrackID> { CMTypedTag(category: .trackID, value: v) }
    public static func channelID(_ v: Int64) -> CMTypedTag<Int64> { CMTypedTag(category: .channelID, value: v) }
    public static func videoLayerID(_ v: Int64) -> CMTypedTag<Int64> { CMTypedTag(category: .videoLayerID, value: v) }
    public static func pixelFormat(_ v: OSType) -> CMTypedTag<OSType> { CMTypedTag(category: .pixelFormat, value: v) }
    public static func packingType(_ v: CMPackingType) -> CMTypedTag<CMPackingType> { CMTypedTag(category: .packingType, value: v) }
    public static func projectionType(_ v: CMProjectionType) -> CMTypedTag<CMProjectionType> { CMTypedTag(category: .projectionType, value: v) }
    public static func stereoView(_ v: CMStereoViewComponents) -> CMTypedTag<CMStereoViewComponents> { CMTypedTag(category: .stereoView, value: v) }
    public static func stereoViewInterpretation(_ v: CMStereoViewInterpretationOptions) -> CMTypedTag<CMStereoViewInterpretationOptions> { CMTypedTag(category: .stereoViewInterpretation, value: v) }
}
private func letters(_ c: UInt32) -> String { String(decoding: [24, 16, 8, 0].map { UInt8(truncatingIfNeeded: c >> $0) }, as: UTF8.self) }

public final class CMTypedTag<TypedValue: Sendable>: CMTag, @unchecked Sendable {
    public struct Category: Sendable {
        public typealias RawCategory = CMTag.RawCategory
        public let rawCategory: RawCategory
        fileprivate let read: @Sendable (CMTag.Value) -> TypedValue?, write: @Sendable (TypedValue) -> CMTag.Value
        public init(rawCategory: RawCategory, valueForTagValue: @escaping @Sendable (CMTag.Value) -> TypedValue?, tagValueForValue: @escaping @Sendable (TypedValue) -> CMTag.Value) { (self.rawCategory, read, write) = (rawCategory, valueForTagValue, tagValueForValue) }
        public func tagValue(for v: TypedValue) -> CMTag.Value { write(v) }
    }
    public typealias RawCategory = CMTag.RawCategory
    public final let category: Category
    public init(category: Category, value: TypedValue) { self.category = category; super.init(rawCategory: category.rawCategory, rawTagValue: category.write(value)) }
    public var value: TypedValue { category.read(rawTagValue)! }
}
extension CMTypedTag.Category where TypedValue == CMFormatDescription.MediaType { public static var mediaType: Self { Self(rawCategory: 0x6d646961, valueForTagValue: { if case .osType(let v) = $0 { .init(rawValue: v) } else { nil } }, tagValueForValue: { .osType($0.rawValue) }) } }
extension CMTypedTag.Category where TypedValue == CMFormatDescription.MediaSubType { public static var mediaSubType: Self { Self(rawCategory: 0x6d737562, valueForTagValue: { if case .osType(let v) = $0 { .init(rawValue: v) } else { nil } }, tagValueForValue: { .osType($0.rawValue) }) } }
extension CMTypedTag.Category where TypedValue == CMPersistentTrackID { public static var trackID: Self { Self(rawCategory: 0x7472616b, valueForTagValue: { if case .int64(let v) = $0 { CMPersistentTrackID(truncatingIfNeeded: v) } else { nil } }, tagValueForValue: { .int64(Int64($0)) }) } }
extension CMTypedTag.Category where TypedValue == Int64 {
    private static func number(_ c: FourCharCode) -> Self { Self(rawCategory: c, valueForTagValue: { if case .int64(let v) = $0 { v } else { nil } }, tagValueForValue: { .int64($0) }) }
    public static var channelID: Self { number(0x7663686e) }
    public static var videoLayerID: Self { number(0x766c6179) }
}
extension CMTypedTag.Category where TypedValue == OSType { public static var pixelFormat: Self { Self(rawCategory: 0x70697866, valueForTagValue: { if case .osType(let v) = $0 { v } else { nil } }, tagValueForValue: { .osType($0) }) } }
extension CMTypedTag.Category where TypedValue == CMPackingType { public static var packingType: Self { Self(rawCategory: 0x7061636b, valueForTagValue: { if case .osType(let v) = $0 { .init(rawValue: UInt64(v)) } else { nil } }, tagValueForValue: { .osType(OSType($0.rawValue)) }) } }
extension CMTypedTag.Category where TypedValue == CMProjectionType { public static var projectionType: Self { Self(rawCategory: 0x70726f6a, valueForTagValue: { if case .osType(let v) = $0 { .init(rawValue: UInt64(v)) } else { nil } }, tagValueForValue: { .osType(OSType($0.rawValue)) }) } }
extension CMTypedTag.Category where TypedValue == CMStereoViewComponents { public static var stereoView: Self { Self(rawCategory: 0x65796573, valueForTagValue: { if case .flags(let v) = $0 { .init(rawValue: v) } else { nil } }, tagValueForValue: { .flags($0.rawValue) }) } }
extension CMTypedTag.Category where TypedValue == CMStereoViewInterpretationOptions { public static var stereoViewInterpretation: Self { Self(rawCategory: 0x65796970, valueForTagValue: { if case .flags(let v) = $0 { .init(rawValue: v) } else { nil } }, tagValueForValue: { .flags($0.rawValue) }) } }

public enum CMPackingType: UInt64, CaseIterable, Sendable { case none = 0x6e6f6e65, sideBySide = 0x73696465, overUnder = 0x6f766572 }
public enum CMProjectionType: UInt64, CaseIterable, Sendable { case rectangular = 0x72656374, equirectangular = 0x65717569, halfEquirectangular = 0x68657175, fisheye = 0x66697368, parametricImmersive = 0x7072696d }
public struct CMStereoViewComponents: OptionSet, Hashable, Sendable { public let rawValue: UInt64; public init(rawValue: UInt64) { self.rawValue = rawValue }; public static var leftEye: Self { Self(rawValue: 1) }; public static var rightEye: Self { Self(rawValue: 2) } }
public struct CMStereoViewInterpretationOptions: OptionSet, Hashable, Sendable { public let rawValue: UInt64; public init(rawValue: UInt64) { self.rawValue = rawValue }; public static var stereoOrderReversed: Self { Self(rawValue: 1) }; public static var additionalViews: Self { Self(rawValue: 2) } }

/// A picture, or a piece of a film, and what it is for
public struct CMTaggedBuffer: @unchecked Sendable {
    public enum Buffer { case pixelBuffer(CVPixelBuffer), sampleBuffer(CMSampleBuffer) }
    public let tags: [CMTag], buffer: Buffer
    public init(tags: [CMTag], buffer: Buffer) { (self.tags, self.buffer) = (tags, buffer) }
    public init(tags: [CMTag], pixelBuffer: CVPixelBuffer) { self.init(tags: tags, buffer: .pixelBuffer(pixelBuffer)) }
    public init(tags: [CMTag], sampleBuffer: CMSampleBuffer) { self.init(tags: tags, buffer: .sampleBuffer(sampleBuffer)) }
}
extension Collection where Element == CMTaggedBuffer {
    /// The first of those that are for what is asked
    public func first(matchingTags t: [CMTag]) -> CMTaggedBuffer? { first { b in t.allSatisfy(b.tags.contains) } }
}
