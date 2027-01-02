@_spi(Modules) import AudioToolbox

// What kind of thing a piece of a film is: its codec, its size, and whatever else a file says of it.

public typealias CMMediaType = FourCharCode
public typealias CMVideoCodecType = FourCharCode
public typealias CMAudioCodecType = FourCharCode
public typealias CMMuxedStreamType = FourCharCode
public typealias CMPixelFormatType = FourCharCode
public typealias CMClosedCaptionFormatType = FourCharCode
public typealias CMMetadataFormatType = FourCharCode
public typealias CMSubtitleFormatType = FourCharCode
public typealias CMTimeCodeFormatType = FourCharCode
public typealias CMTextFormatType = FourCharCode
public typealias CMTaggedBufferGroupFormatType = FourCharCode
public typealias CMTextDisplayFlags = UInt32
public typealias CMTextJustificationValue = Int8
public typealias CMAudioFormatDescriptionMask = UInt32
public typealias CMVideoFormatDescription = CMFormatDescription
public typealias CMAudioFormatDescription = CMFormatDescription
public typealias CMClosedCaptionFormatDescription = CMFormatDescription
public typealias CMMetadataFormatDescription = CMFormatDescription
public typealias CMMuxedFormatDescription = CMFormatDescription
public typealias CMTextFormatDescription = CMFormatDescription
public typealias CMTimeCodeFormatDescription = CMFormatDescription
public typealias CMTaggedBufferGroupFormatDescription = CMFormatDescription

@_foreign public struct CMVideoDimensions: Hashable, Sendable { public var width: Int32, height: Int32; public init() { (width, height) = (0, 0) }; public init(width: Int32, height: Int32) { (self.width, self.height) = (width, height) } }

public final class CMFormatDescription: NSObject, _CFKind, @unchecked Sendable {
    public typealias T = CMFormatDescription
    public enum Error { public static let invalidParameter = failure(-12710), allocationFailed = failure(-12711), valueNotAvailable = failure(-12718) }
    public struct MediaType: RawRepresentable, Hashable, Sendable, CustomStringConvertible { public let rawValue: CMMediaType; public init(rawValue: CMMediaType) { self.rawValue = rawValue }; public var description: String { fourLetters(rawValue) } }
    public struct MediaSubType: RawRepresentable, Hashable, Sendable, CustomStringConvertible { public let rawValue: FourCharCode; public init(rawValue: FourCharCode) { self.rawValue = rawValue }; public var description: String { fourLetters(rawValue) } }
    public struct TimeCode { public struct Flag: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue } } }
    public struct EqualityMask: OptionSet, Sendable { public let rawValue: CMAudioFormatDescriptionMask; public init(rawValue: CMAudioFormatDescriptionMask) { self.rawValue = rawValue } }
    public static var typeID: CFTypeID { CMFormatDescriptionGetTypeID() }
    public var _cfType: CFTypeID { CMFormatDescriptionGetTypeID() }

    public let mediaType: MediaType, mediaSubType: MediaSubType, dimensions: CMVideoDimensions, extensions: Extensions
    /// What sound is like, in memory that stays where it is
    fileprivate var sound: UnsafePointer<AudioStreamBasicDescription>?, layout: Data?, cookie: NSData?
    fileprivate var code: (frame: CMTime, quanta: UInt32, flags: UInt32)?
    fileprivate var sets: (all: [Data], header: Int, hevc: Bool)?, keys: [[String: Any]] = [], pieces: [[CMTag]]?
    deinit { sound?.deallocate() }
    fileprivate init(_ m: CMMediaType, _ s: FourCharCode, _ d: CMVideoDimensions = CMVideoDimensions(), _ e: Extensions = Extensions()) { (mediaType, mediaSubType, dimensions, extensions) = (MediaType(rawValue: m), MediaSubType(rawValue: s), d, e) }
    @_spi(Modules) public convenience init(mediaType m: CMMediaType, subtype s: FourCharCode, dimensions d: CMVideoDimensions = CMVideoDimensions()) { self.init(m, s, d) }
    public init(referencing o: CMFormatDescription) {
        (mediaType, mediaSubType, dimensions, extensions) = (o.mediaType, o.mediaSubType, o.dimensions, o.extensions)
        (layout, cookie, code, sets, keys, pieces) = (o.layout, o.cookie, o.code, o.sets, o.keys, o.pieces)
        super.init()
        if let s = o.sound { hear(s.pointee) }
    }
    fileprivate func hear(_ s: AudioStreamBasicDescription) { let kept = UnsafeMutablePointer<AudioStreamBasicDescription>.allocate(capacity: 1); kept.initialize(to: s); sound = UnsafePointer(kept) }

    public convenience init(mediaType: MediaType, mediaSubType: MediaSubType, extensions: Extensions? = nil) throws { self.init(mediaType.rawValue, mediaSubType.rawValue, CMVideoDimensions(), extensions ?? Extensions()) }
    public convenience init(videoCodecType: MediaSubType, width: Int, height: Int, extensions: Extensions? = nil) throws { self.init(kCMMediaType_Video, videoCodecType.rawValue, CMVideoDimensions(width: Int32(width), height: Int32(height)), extensions ?? Extensions()) }
    public convenience init(imageBuffer b: CVImageBuffer) throws {
        let known = CVBufferCopyAttachments(b, .shouldPropagate) as? [CFString: CFPropertyList] ?? [:], common = Set(Self.extensionKeysCommonWithImageBuffers.map { $0.rawValue as String })
        self.init(kCMMediaType_Video, CVPixelBufferGetPixelFormatType(b), CMVideoDimensions(width: Int32(CVPixelBufferGetWidth(b)), height: Int32(CVPixelBufferGetHeight(b))), Extensions(base: known.filter { common.contains($0.key as String) }))
    }
    public convenience init(audioStreamBasicDescription s: AudioStreamBasicDescription, layout: ManagedAudioChannelLayout? = nil, magicCookie: Data? = nil, extensions: Extensions? = nil) throws {
        self.init(kCMMediaType_Audio, s.mFormatID, CMVideoDimensions(), extensions ?? Extensions())
        hear(s)
        (self.layout, cookie) = (layout?.data, magicCookie.map { NSData(data: $0) })
    }
    public convenience init(h264ParameterSets all: [Data], nalUnitHeaderLength n: Int = 4) throws { try self.init(parameterSets: all, n, false, nil) }
    public convenience init(hevcParameterSets all: [Data], nalUnitHeaderLength n: Int = 4, extensions: Extensions? = nil) throws { try self.init(parameterSets: all, n, true, extensions) }
    fileprivate convenience init(parameterSets all: [Data], _ n: Int, _ hevc: Bool, _ more: Extensions?) throws {
        guard [1, 2, 4].contains(n), let d = Sets(all, hevc) else { throw Error.invalidParameter }
        var e = d.extensions(n)
        for (k, v) in more?.all ?? [:] { e.all[k] = v }
        self.init(kCMMediaType_Video, hevc ? kCMVideoCodecType_HEVC : kCMVideoCodecType_H264, CMVideoDimensions(width: d.width, height: d.height), e)
        sets = (all, n, hevc)
    }
    public convenience init(timeCodeFormatType: MediaSubType, frameDuration: CMTime, frameQuanta: UInt32, flags: TimeCode.Flag, extensions: Extensions? = nil) throws {
        self.init(kCMMediaType_TimeCode, timeCodeFormatType.rawValue, CMVideoDimensions(), extensions ?? Extensions())
        code = (frameDuration, frameQuanta, flags.rawValue)
    }
    public convenience init(muxType: MediaSubType, extensions: Extensions? = nil) throws { self.init(kCMMediaType_Muxed, muxType.rawValue, CMVideoDimensions(), extensions ?? Extensions()) }
    /// What is known of something, by keys each of which has a number of its own
    public convenience init(metadataType: MediaSubType, keys: [[String: Any]]? = nil) throws {
        self.init(kCMMediaType_Metadata, metadataType.rawValue)
        self.keys = (keys ?? []).enumerated().map { i, k in
            var k = k
            if k[kCMMetadataFormatDescriptionKey_LocalID as String] == nil { k[kCMMetadataFormatDescriptionKey_LocalID as String] = NSNumber(value: i + 1) }
            return k
        }
    }
    /// The same from what each is called, by its whole name, and what kind of thing it holds
    public convenience init(metadataType: MediaSubType, metadataSpecifications all: [[String: Any]]) throws { try self.init(metadataType: metadataType, keys: Self.keys(all)) }
    public convenience init(sourceDescription o: CMFormatDescription, metadataSpecifications all: [[String: Any]]) throws { try self.init(metadataType: o.mediaSubType, keys: o.keys + Self.keys(all)) }
    public convenience init(merging a: CMFormatDescription, _ b: CMFormatDescription) throws {
        let id = kCMMetadataFormatDescriptionKey_LocalID as String
        try self.init(metadataType: a.mediaSubType, keys: a.keys + b.keys.filter { k in !a.keys.contains { ($0[kCMMetadataFormatDescriptionKey_Value as String] as AnyObject).isEqual(k[kCMMetadataFormatDescriptionKey_Value as String]) } }.map { var k = $0; k[id] = nil; return k })
    }
    private static func keys(_ all: [[String: Any]]) throws -> [[String: Any]] {
        try all.map { s in
            guard let name = s[kCMMetadataFormatDescriptionMetadataSpecificationKey_Identifier as String] as? String, let kind = s[kCMMetadataFormatDescriptionMetadataSpecificationKey_DataType as String] else { throw Error.invalidParameter }
            var key: CFData?, space: CFString?
            try done(CMMetadataCreateKeyFromIdentifierAsCFData(allocator: nil, identifier: name as CFString, keyOut: &key))
            try done(CMMetadataCreateKeySpaceFromIdentifier(allocator: nil, identifier: name as CFString, keySpaceOut: &space))
            return [kCMMetadataFormatDescriptionKey_Value as String: key!, kCMMetadataFormatDescriptionKey_Namespace as String: space!, kCMMetadataFormatDescriptionKey_DataType as String: kind]
        }
    }
    public convenience init(taggedBuffers all: [CMTaggedBuffer]) throws { self.init(kCMMediaType_TaggedBufferGroup, kCMTaggedBufferGroupFormatType_TaggedBufferGroup); pieces = all.map(\.tags) }

    // MARK: What it says

    public var audioStreamBasicDescription: AudioStreamBasicDescription? { sound?.pointee }
    public var audioChannelLayout: ManagedAudioChannelLayout? { layout.map { ManagedAudioChannelLayout(data: $0) } }
    public var magicCookie: Data? { cookie.map { $0 as Data } }
    public func withMagicCookie<R>(_ body: (UnsafeRawBufferPointer?) throws -> R) rethrows -> R { try body(cookie.map { UnsafeRawBufferPointer(start: $0.bytes, count: $0.length) }) }
    /// The layers of a sound of several codecs: there is one in each that is made here.
    public var audioFormatList: [AudioFormatListItem] { sound.map { [AudioFormatListItem(mASBD: $0.pointee, mChannelLayoutTag: audioChannelLayout?.tag ?? 0)] } ?? [] }
    public var richestDecodableFormat: AudioFormatListItem? { audioFormatList.first }
    public var mostCompatibleFormat: AudioFormatListItem? { audioFormatList.last }

    /// A number, or how many of how many parts
    private static func number(_ v: Any?) -> CGFloat? { (v as? NSNumber).map { CGFloat($0.doubleValue) } ?? (v as? [NSNumber]).flatMap { $0.count == 2 && $0[1].doubleValue != 0 ? CGFloat($0[0].doubleValue / $0[1].doubleValue) : nil } }
    public func cleanAperture(originIsAtTopLeft top: Bool) -> CGRect {
        let (w, h) = (CGFloat(dimensions.width), CGFloat(dimensions.height))
        guard let a = extensions[kCMFormatDescriptionExtension_CleanAperture] as? [String: Any], let cw = Self.number(a[kCMFormatDescriptionKey_CleanApertureWidth as String]), let ch = Self.number(a[kCMFormatDescriptionKey_CleanApertureHeight as String]) else { return CGRect(x: 0, y: 0, width: w, height: h) }
        let x = Self.number(a[kCMFormatDescriptionKey_CleanApertureHorizontalOffset as String]) ?? 0, y = Self.number(a[kCMFormatDescriptionKey_CleanApertureVerticalOffset as String]) ?? 0
        return CGRect(x: (w - cw) / 2 + x, y: (h - ch) / 2 + (top ? y : -y), width: cw, height: ch)
    }
    public func presentationDimensions(usePixelAspectRatio: Bool = true, useCleanAperture: Bool = true) -> CGSize {
        var s = useCleanAperture ? cleanAperture(originIsAtTopLeft: true).size : CGSize(width: Int(dimensions.width), height: Int(dimensions.height))
        if usePixelAspectRatio, let p = extensions[kCMFormatDescriptionExtension_PixelAspectRatio] as? [String: Any], let h = Self.number(p[kCMFormatDescriptionKey_PixelAspectRatioHorizontalSpacing as String]), let v = Self.number(p[kCMFormatDescriptionKey_PixelAspectRatioVerticalSpacing as String]), h > 0, v > 0 { s.width = s.width * h / v }
        return s
    }
    public static var extensionKeysCommonWithImageBuffers: [Extensions.Key] {
        [kCMFormatDescriptionExtension_CleanAperture, kCMFormatDescriptionExtension_FieldCount, kCMFormatDescriptionExtension_FieldDetail, kCMFormatDescriptionExtension_PixelAspectRatio, kCMFormatDescriptionExtension_ColorPrimaries, kCMFormatDescriptionExtension_TransferFunction, kCMFormatDescriptionExtension_GammaLevel,
         kCMFormatDescriptionExtension_YCbCrMatrix, kCMFormatDescriptionExtension_ICCProfile, kCMFormatDescriptionExtension_ChromaLocationTopField, kCMFormatDescriptionExtension_ChromaLocationBottomField, kCMFormatDescriptionExtension_MasteringDisplayColorVolume, kCMFormatDescriptionExtension_ContentLightLevelInfo].map { Extensions.Key(rawValue: $0) }
    }
    public func matchesImageBuffer(_ b: CVImageBuffer) -> Bool {
        guard mediaType.rawValue == kCMMediaType_Video, mediaSubType.rawValue == CVPixelBufferGetPixelFormatType(b), Int(dimensions.width) == CVPixelBufferGetWidth(b), Int(dimensions.height) == CVPixelBufferGetHeight(b), let o = try? CMFormatDescription(imageBuffer: b) else { return false }
        return Self.extensionKeysCommonWithImageBuffers.allSatisfy { same(extensions[$0.rawValue], o.extensions[$0.rawValue]) }
    }
    public struct ParameterSetCollection: RandomAccessCollection, Sendable {
        let all: [Data]
        public var startIndex: Int { 0 }
        public var endIndex: Int { all.count }
        public subscript(i: Int) -> UnsafeRawBufferPointer { let d = all[i] as NSData; return UnsafeRawBufferPointer(start: d.bytes, count: d.length) }
    }
    public var parameterSets: ParameterSetCollection { ParameterSetCollection(all: sets?.all ?? []) }
    public var nalUnitHeaderLength: Int? { sets?.header }
    public var frameDuration: CMTime { code?.frame ?? .invalid }
    public var frameQuanta: UInt32 { code?.quanta ?? 0 }
    public var timeCodeFlags: TimeCode.Flag { TimeCode.Flag(rawValue: code?.flags ?? 0) }
    public func keyWithLocalID(_ id: OSType) -> [String: CFPropertyList]? { keys.first { ($0[kCMMetadataFormatDescriptionKey_LocalID as String] as? NSNumber)?.uint32Value == id }?.mapValues { $0 as AnyObject } }
    public var identifiers: [String] {
        keys.compactMap { k in
            var out: CFString?
            guard let v = k[kCMMetadataFormatDescriptionKey_Value as String], let s = k[kCMMetadataFormatDescriptionKey_Namespace as String] as? String else { return nil }
            return CMMetadataCreateIdentifierForKeyAndKeySpace(allocator: nil, key: v as AnyObject, keySpace: s as CFString, identifierOut: &out) == 0 ? out as String? : nil
        }
    }
    public var tagCollections: [[CMTag]]? { pieces }
    public func matchesTaggedBufferGroup(_ all: [CMTaggedBuffer]) -> Bool { pieces.map { p in p.count == all.count && zip(p, all).allSatisfy { Set($0) == Set($1.tags) } } ?? false }

    // MARK: Words on films

    private func said<V>(_ k: CFString, _ of: [String: Any]? = nil) throws -> V { guard let v = (of?[k as String] ?? extensions[k]) as? V else { throw Error.valueNotAvailable }; return v }
    public func displayFlags() throws -> Extensions.Value.TextDisplayFlags { Extensions.Value.TextDisplayFlags(rawValue: (try said(kCMTextFormatDescriptionExtension_DisplayFlags) as NSNumber).uint32Value) }
    public func justification() throws -> (horizontal: Extensions.Value.TextJustification, vertical: Extensions.Value.TextJustification) {
        func one(_ k: CFString) throws -> Extensions.Value.TextJustification { .init(rawValue: (try said(k) as NSNumber).int8Value) }
        return mediaSubType.rawValue == kCMTextFormatType_QTText ? (try one(kCMTextFormatDescriptionExtension_TextJustification), .init(rawValue: 0)) : (try one(kCMTextFormatDescriptionExtension_HorizontalJustification), try one(kCMTextFormatDescriptionExtension_VerticalJustification))
    }
    public func defaultTextBox(originIsAtTopLeft top: Bool, heightOfTextTrack h: CGFloat) throws -> CGRect {
        let b: [String: Any] = try said(kCMTextFormatDescriptionExtension_DefaultTextBox)
        func n(_ k: CFString) throws -> CGFloat { CGFloat((try said(k, b) as NSNumber).doubleValue) }
        let (t, l, u, r) = (try n(kCMTextFormatDescriptionRect_Top), try n(kCMTextFormatDescriptionRect_Left), try n(kCMTextFormatDescriptionRect_Bottom), try n(kCMTextFormatDescriptionRect_Right))
        return CGRect(x: l, y: top ? t : h - u, width: r - l, height: u - t)
    }
    public func defaultStyle() throws -> (localFontID: Int, bold: Bool, italic: Bool, underline: Bool, fontSize: CGFloat, colorComponents: [CGFloat]) {
        let s: [String: Any] = try said(kCMTextFormatDescriptionExtension_DefaultStyle), c: [String: Any] = try said(kCMTextFormatDescriptionStyle_ForegroundColor, s)
        func n(_ k: CFString, _ of: [String: Any]) throws -> Double { (try said(k, of) as NSNumber).doubleValue }
        let face = Int(try n(kCMTextFormatDescriptionStyle_FontFace, s)), most = mediaSubType.rawValue == kCMTextFormatType_QTText ? 65535.0 : 255
        let parts = try [kCMTextFormatDescriptionColor_Red, kCMTextFormatDescriptionColor_Green, kCMTextFormatDescriptionColor_Blue].map { CGFloat(try n($0, c) / most) }
        return (Int(try n(kCMTextFormatDescriptionStyle_Font, s)), face & 1 != 0, face & 2 != 0, face & 4 != 0, CGFloat(try n(kCMTextFormatDescriptionStyle_FontSize, s)), parts + [CGFloat(((try? n(kCMTextFormatDescriptionColor_Alpha, c)) ?? most) / most)])
    }
    public func fontName(localFontID id: Int) throws -> String { let all: [String: String] = try said(kCMTextFormatDescriptionExtension_FontTable); guard let n = all[String(id)] else { throw Error.valueNotAvailable }; return n }

    // MARK: Whether two are the same

    private func same(_ a: Any?, _ b: Any?) -> Bool { a == nil && b == nil || a.flatMap { a in b.map { (a as AnyObject).isEqual($0) } } ?? false }
    public func equalTo(_ o: CMFormatDescription, extensionKeysToIgnore: [Extensions.Key] = [], sampleDescriptionExtensionAtomKeysToIgnore atoms: [String] = []) -> Bool {
        guard mediaType == o.mediaType, mediaSubType == o.mediaSubType, dimensions == o.dimensions, audioStreamBasicDescription == o.audioStreamBasicDescription, layout == o.layout, cookie == o.cookie, same(keys, o.keys), pieces == o.pieces else { return false }
        guard code?.frame == o.code?.frame, code?.quanta == o.code?.quanta, code?.flags == o.code?.flags else { return false }
        func rest(_ e: Extensions) -> [String: Any] {
            var all = e.all
            for k in extensionKeysToIgnore { all[k.rawValue as String] = nil }
            let k = kCMFormatDescriptionExtension_SampleDescriptionExtensionAtoms as String
            if !atoms.isEmpty, var a = all[k] as? [String: Any] { for n in atoms { a[n] = nil }; all[k] = a.isEmpty ? nil : a }
            return all
        }
        return same(rest(extensions), rest(o.extensions))
    }
    public func equalTo(_ o: CMAudioFormatDescription, equalityMask m: EqualityMask = .all) -> (Bool, equalityMask: EqualityMask) {
        var held: EqualityMask = []
        if audioStreamBasicDescription == o.audioStreamBasicDescription { held.insert(.streamBasicDescription) }
        if cookie == o.cookie { held.insert(.magicCookie) }
        if layout == o.layout { held.insert(.channelLayout) }
        if same(extensions.all, o.extensions.all) { held.insert(.extensions) }
        return (held.isSuperset(of: m), held)
    }
    public static func == (a: CMFormatDescription, b: CMFormatDescription) -> Bool { a === b || a.equalTo(b) }
    public override func isEqual(_ o: Any?) -> Bool { (o as? CMFormatDescription).map { self == $0 } ?? false }
    public override var hash: Int { var h = Hasher(); h.combine(mediaType); h.combine(mediaSubType); h.combine(dimensions); return h.finalize() }

    /// Whatever else is said of it, by names
    public struct Extensions: Collection, Equatable, ExpressibleByDictionaryLiteral, @unchecked Sendable {
        public struct Key: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue } }
        fileprivate var all: [String: Any]
        public init() { all = [:] }
        public init(base: [CFString: CFPropertyList]?) { all = Dictionary(uniqueKeysWithValues: (base ?? [:]).map { ($0.key as String, $0.value as Any) }) }
        fileprivate init(_ d: CFDictionary?) { all = d as? [String: Any] ?? [:] }
        public init(dictionaryLiteral l: (Key, Value)...) { all = Dictionary(l.map { ($0.0.rawValue as String, $0.1.propertyListRepresentation as Any) }) { $1 } }
        public subscript(k: CFString) -> CFPropertyList? { get { all[k as String].map { $0 as AnyObject } } set { all[k as String] = newValue } }
        public subscript(k: Key) -> Value? { get { self[k.rawValue].map(Value.init) } set { self[k.rawValue] = newValue?.propertyListRepresentation } }
        public typealias Index = Dictionary<String, Any>.Index
        public var startIndex: Index { all.startIndex }
        public var endIndex: Index { all.endIndex }
        public func index(after i: Index) -> Index { all.index(after: i) }
        public subscript(i: Index) -> (key: Key, value: Value) { (Key(rawValue: all[i].key as CFString), Value(all[i].value as AnyObject)) }
        public static func == (a: Self, b: Self) -> Bool { (a.all as NSDictionary).isEqual(b.all) }
        fileprivate var inC: CFDictionary? { all.isEmpty ? nil : all as CFDictionary }
    }
}
extension CMFormatDescription.Extensions {
    public struct Value: Equatable, @unchecked Sendable {
        public let propertyListRepresentation: CFPropertyList
        public init(_ p: CFPropertyList) { propertyListRepresentation = p }
        private init(_ d: [CFString: Any]) { self.init(d as CFDictionary) }
        public static func == (a: Self, b: Self) -> Bool { a.propertyListRepresentation.isEqual(b.propertyListRepresentation) }
        public struct AlphaChannelMode: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue } }
        public struct ChromaLocation: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue } }
        public struct ColorPrimaries: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue } }
        public struct FieldDetail: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue } }
        public struct FontFace: OptionSet, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue } }
        public struct MPEG2VideoProfile: RawRepresentable, Hashable, Sendable { public let rawValue: Int32; public init(rawValue: Int32) { self.rawValue = rawValue } }
        public struct TextDisplayFlags: OptionSet, Hashable, Sendable { public let rawValue: CMTextDisplayFlags; public init(rawValue: CMTextDisplayFlags) { self.rawValue = rawValue }; public var scrollDirection: Self { intersection(.scrollDirectionMask) } }
        public struct TextJustification: RawRepresentable, Hashable, Sendable { public let rawValue: CMTextJustificationValue; public init(rawValue: CMTextJustificationValue) { self.rawValue = rawValue } }
        public struct TransferFunction: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue } }
        public struct Vendor: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue } }
        public struct YCbCrMatrix: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue } }
        public struct HeroEye: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue } }
        public struct LogTransferFunction: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue } }
        public struct ProjectionKind: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue } }
        public struct ViewPackingKind: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue } }

        public static func number<N: Numeric>(_ n: N) -> Self { Self(n as AnyObject) }
        public static func string(_ s: String) -> Self { Self(s as CFString) }
        public static func string(_ s: CFString) -> Self { Self(s) }
        public static func data(_ d: CFData) -> Self { Self(d) }
        public static func data(_ d: Data) -> Self { Self(d as CFData) }
        public static func alphaChannelMode(_ v: AlphaChannelMode) -> Self { Self(v.rawValue) }
        public static func chromaLocation(_ v: ChromaLocation) -> Self { Self(v.rawValue) }
        public static func colorPrimaries(_ v: ColorPrimaries) -> Self { Self(v.rawValue) }
        public static func fieldDetail(_ v: FieldDetail) -> Self { Self(v.rawValue) }
        public static func transferFunction(_ v: TransferFunction) -> Self { Self(v.rawValue) }
        public static func yCbCrMatrix(_ v: YCbCrMatrix) -> Self { Self(v.rawValue) }
        public static func heroEye(_ v: HeroEye) -> Self { Self(v.rawValue) }
        public static func logTransferFunction(_ v: LogTransferFunction) -> Self { Self(v.rawValue) }
        public static func projectionKind(_ v: ProjectionKind) -> Self { Self(v.rawValue) }
        public static func viewPackingKind(_ v: ViewPackingKind) -> Self { Self(v.rawValue) }
        public static func vendor(_ v: Vendor) -> Self { Self(v.rawValue) }
        public static func vendor(_ four: String) -> Self { Self(four as CFString) }
        public static func mpeg2VideoProfile(_ v: MPEG2VideoProfile) -> Self { Self(NSNumber(value: v.rawValue)) }
        public static func textDisplayFlags(_ all: Set<TextDisplayFlags>) -> Self { Self(NSNumber(value: all.reduce(0) { $0 | $1.rawValue })) }
        public static func textJustification(_ v: TextJustification) -> Self { Self(NSNumber(value: v.rawValue)) }
        public static func cleanAperture(width w: (numerator: Int, denominator: Int), height h: (numerator: Int, denominator: Int), horizontalOffet x: (numerator: Int, denominator: Int), verticalOffset y: (numerator: Int, denominator: Int)) -> Self {
            func two(_ n: (numerator: Int, denominator: Int)) -> [Int] { [n.numerator, n.denominator] }
            return Self([kCMFormatDescriptionKey_CleanApertureWidthRational: two(w), kCMFormatDescriptionKey_CleanApertureHeightRational: two(h), kCMFormatDescriptionKey_CleanApertureHorizontalOffsetRational: two(x), kCMFormatDescriptionKey_CleanApertureVerticalOffsetRational: two(y),
                         kCMFormatDescriptionKey_CleanApertureWidth: two(w), kCMFormatDescriptionKey_CleanApertureHeight: two(h), kCMFormatDescriptionKey_CleanApertureHorizontalOffset: two(x), kCMFormatDescriptionKey_CleanApertureVerticalOffset: two(y)])
        }
        public static func cleanAperture<W: Numeric, H: Numeric, X: Numeric, Y: Numeric>(width: W, height: H, horizontalOffet: X, verticalOffset: Y) -> Self { Self([kCMFormatDescriptionKey_CleanApertureWidth: width, kCMFormatDescriptionKey_CleanApertureHeight: height, kCMFormatDescriptionKey_CleanApertureHorizontalOffset: horizontalOffet, kCMFormatDescriptionKey_CleanApertureVerticalOffset: verticalOffset]) }
        public static func pixelAspectRatio<H: Numeric, V: Numeric>(horizontalSpacing: H, verticalSpacing: V) -> Self { Self([kCMFormatDescriptionKey_PixelAspectRatioHorizontalSpacing: horizontalSpacing, kCMFormatDescriptionKey_PixelAspectRatioVerticalSpacing: verticalSpacing]) }
        public static func fontTable(_ all: [Int: String]) -> Self { Self(Dictionary(uniqueKeysWithValues: all.map { (String($0.key), $0.value) }) as CFDictionary) }
        public static func sourceReferenceName(value: String, langCode: Int) -> Self { Self([kCMTimeCodeFormatDescriptionKey_Value: value, kCMTimeCodeFormatDescriptionKey_LangCode: langCode]) }
        public static func textRect(top: Int, left: Int, bottom: Int, right: Int) -> Self { Self([kCMTextFormatDescriptionRect_Top: top, kCMTextFormatDescriptionRect_Left: left, kCMTextFormatDescriptionRect_Bottom: bottom, kCMTextFormatDescriptionRect_Right: right]) }
        private static func color(_ c: [CGFloat], _ most: CGFloat, alpha: Bool) -> Self {
            let n = c.map { Int(($0 * most).rounded()) }
            var d: [CFString: Any] = [kCMTextFormatDescriptionColor_Red: n[0], kCMTextFormatDescriptionColor_Green: n[1], kCMTextFormatDescriptionColor_Blue: n[2]]
            if alpha { d[kCMTextFormatDescriptionColor_Alpha] = n[3] }
            return Self(d)
        }
        public static func mobile3GPPTextColor(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) -> Self { color([red, green, blue, alpha], 255, alpha: true) }
        public static func qtTextColor(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) -> Self { color([red, green, blue, alpha], 65535, alpha: false) }
        public static func mobile3GPPTextDefaultStyle(startChar: Int, endChar: Int, localFontID: Int, fontFace: FontFace, fontSize: Int, foregroundColor: Self) -> Self {
            Self([kCMTextFormatDescriptionStyle_StartChar: startChar, kCMTextFormatDescriptionStyle_EndChar: endChar, kCMTextFormatDescriptionStyle_Font: localFontID, kCMTextFormatDescriptionStyle_FontFace: fontFace.rawValue, kCMTextFormatDescriptionStyle_FontSize: fontSize, kCMTextFormatDescriptionStyle_ForegroundColor: foregroundColor.propertyListRepresentation])
        }
        public static func qtTextDefaultStyle(startChar: Int, height: Int, ascent: Int, localFontID: Int, fontFace: FontFace, fontSize: Int, foregroundColor: Self, defaultFontName: String?) -> Self {
            var d: [CFString: Any] = [kCMTextFormatDescriptionStyle_StartChar: startChar, kCMTextFormatDescriptionStyle_Height: height, kCMTextFormatDescriptionStyle_Ascent: ascent, kCMTextFormatDescriptionStyle_Font: localFontID]
            (d[kCMTextFormatDescriptionStyle_FontFace], d[kCMTextFormatDescriptionStyle_FontSize], d[kCMTextFormatDescriptionStyle_ForegroundColor]) = (fontFace.rawValue, fontSize, foregroundColor.propertyListRepresentation)
            if let n = defaultFontName { d[kCMTextFormatDescriptionExtension_DefaultFontName] = n }
            return Self(d)
        }
    }
}
private func fourLetters(_ c: UInt32) -> String { let b = [24, 16, 8, 0].map { UInt8(truncatingIfNeeded: c >> $0) }; return "'" + (b.allSatisfy { $0 > 31 && $0 < 127 } ? String(decoding: b, as: UTF8.self) : "\(c)") + "'" }

// MARK: What the parameters of H.264 and HEVC say

/// The size of the pictures, and what their colours are, out of the sets that go ahead of them
private struct Sets {
    private struct Bits {
        let b: [UInt8]
        var at = 0
        /// Without the bytes that only keep a start code from arising
        init(_ d: Data) { var out: [UInt8] = [], zeros = 0; for x in d { if zeros >= 2, x == 3 { zeros = 0; continue }; zeros = x == 0 ? zeros + 1 : 0; out.append(x) }; b = out }
        mutating func bit() -> Int { defer { at += 1 }; return at / 8 < b.count ? Int(b[at / 8] >> (7 - at % 8)) & 1 : 0 }
        mutating func bits(_ n: Int) -> Int { (0..<n).reduce(0) { v, _ in v << 1 | bit() } }
        mutating func ue() -> Int { var n = 0; while bit() == 0 { n += 1; if n > 31 || over { return 0 } }; return (1 << n) - 1 + bits(n) }
        mutating func se() -> Int { let v = ue(); return v % 2 == 1 ? (v + 1) / 2 : -v / 2 }
        var over: Bool { at > b.count * 8 }
    }
    private(set) var width: Int32 = 0, height: Int32 = 0
    private let all: [Data], hevc: Bool
    private var colours: (Int, Int, Int)?, full = false, ratio: (Int, Int)?, head: [UInt8] = [], chroma = 1, depth = (8, 8), timed = 0, nested = 0
    init?(_ all: [Data], _ hevc: Bool) {
        (self.all, self.hevc) = (all, hevc)
        let kinds = all.map { d in d.first.map { hevc ? Int($0 >> 1 & 63) : Int($0 & 31) } ?? -1 }
        guard let i = kinds.firstIndex(of: hevc ? 33 : 7), kinds.contains(hevc ? 34 : 8), !hevc || kinds.contains(32) else { return nil }
        var b = Bits(all[i])
        if hevc { high(&b) } else { old(&b) }
        if b.over || width <= 0 || height <= 0 { return nil }
    }
    private mutating func old(_ b: inout Bits) {
        b.at = 8
        head = [UInt8(b.bits(8)), UInt8(b.bits(8)), UInt8(b.bits(8))]
        _ = b.ue()
        var apart = false, chroma = 1
        if [100, 110, 122, 244, 44, 83, 86, 118, 128, 138, 139, 134, 135].contains(Int(head[0])) {
            chroma = b.ue()
            if chroma == 3 { apart = b.bit() == 1 }
            depth = (8 + b.ue(), 8 + b.ue())
            _ = b.bit()
            if b.bit() == 1 {
                for i in 0..<(chroma == 3 ? 12 : 8) where b.bit() == 1 {
                    var last = 8, next = 8
                    for _ in 0..<(i < 6 ? 16 : 64) { if next != 0 { next = (last + b.se() + 256) % 256 }; if next != 0 { last = next } }
                }
            }
        }
        self.chroma = chroma
        _ = b.ue()
        let order = b.ue()
        if order == 0 { _ = b.ue() } else if order == 1 { _ = b.bit(); _ = b.se(); _ = b.se(); for _ in 0..<min(b.ue(), 256) { _ = b.se() } }
        _ = b.ue(); _ = b.bit()
        let w = (b.ue() + 1) * 16, units = b.ue() + 1, frames = b.bit()
        if frames == 0 { _ = b.bit() }
        _ = b.bit()
        var cut = [0, 0, 0, 0]
        if b.bit() == 1 { cut = (0..<4).map { _ in b.ue() } }
        let x = apart || chroma == 0 || chroma == 3 ? 1 : 2, y = (apart || chroma != 1 ? 1 : 2) * (2 - frames)
        (width, height) = (Int32(w - (cut[0] + cut[1]) * x), Int32((2 - frames) * units * 16 - (cut[2] + cut[3]) * y))
        if b.bit() == 1 { usable(&b) }
    }
    private mutating func high(_ b: inout Bits) {
        b.at = 20
        timed = b.bits(3)
        nested = b.bit()
        let begin = b.at / 8
        head = Array(b.b[min(begin, b.b.count)..<min(begin + 12, b.b.count)])
        b.at += 96
        let parts = (0..<timed).map { _ in (b.bit(), b.bit()) }
        if timed > 0 { b.at += 2 * (8 - timed) }
        for p in parts { b.at += p.0 * 88 + p.1 * 8 }
        _ = b.ue()
        chroma = b.ue()
        if chroma == 3 { _ = b.bit() }
        let w = b.ue(), h = b.ue()
        var cut = [0, 0, 0, 0]
        if b.bit() == 1 { cut = (0..<4).map { _ in b.ue() } }
        let x = chroma == 1 || chroma == 2 ? 2 : 1, y = chroma == 1 ? 2 : 1
        (width, height) = (Int32(w - (cut[0] + cut[1]) * x), Int32(h - (cut[2] + cut[3]) * y))
        depth = (8 + b.ue(), 8 + b.ue())
    }
    /// What is said of how the pictures are to be shown
    private mutating func usable(_ b: inout Bits) {
        if b.bit() == 1 {
            let n = b.bits(8), known = [(0, 0), (1, 1), (12, 11), (10, 11), (16, 11), (40, 33), (24, 11), (20, 11), (32, 11), (80, 33), (18, 11), (15, 11), (64, 33), (160, 99), (4, 3), (3, 2), (2, 1)]
            ratio = n == 255 ? (b.bits(16), b.bits(16)) : n < known.count ? known[n] : nil
        }
        if b.bit() == 1 { _ = b.bit() }
        if b.bit() == 1 { _ = b.bits(3); full = b.bit() == 1; if b.bit() == 1 { colours = (b.bits(8), b.bits(8), b.bits(8)) } }
    }
    /// What a file would say of them beside their size: the sets themselves, as it has them
    func extensions(_ header: Int) -> CMFormatDescription.Extensions {
        var e = CMFormatDescription.Extensions(), d = Data()
        func two(_ n: Int) -> [UInt8] { [UInt8(n >> 8 & 255), UInt8(n & 255)] }
        if hevc {
            d.append(contentsOf: [1] + head + [0xf0, 0, 0xfc, 0xfc | UInt8(chroma), 0xf8 | UInt8(depth.0 - 8), 0xf8 | UInt8(depth.1 - 8), 0, 0, UInt8((timed + 1) << 3 | nested << 2 | header - 1)])
            let kinds = [32, 33, 34].compactMap { k -> (Int, [Data])? in let s = all.filter { Int($0[$0.startIndex] >> 1 & 63) == k }; return s.isEmpty ? nil : (k, s) }
            d.append(UInt8(kinds.count))
            for (k, s) in kinds { d.append(contentsOf: [0x80 | UInt8(k)] + two(s.count)); for x in s { d.append(contentsOf: two(x.count)); d.append(x) } }
        } else {
            let (s, p) = (all.filter { $0[$0.startIndex] & 31 == 7 }, all.filter { $0[$0.startIndex] & 31 == 8 })
            d.append(contentsOf: [1] + head + [0xfc | UInt8(header - 1), 0xe0 | UInt8(s.count)])
            for x in s { d.append(contentsOf: two(x.count)); d.append(x) }
            d.append(UInt8(p.count))
            for x in p { d.append(contentsOf: two(x.count)); d.append(x) }
            if [100, 110, 122, 144].contains(Int(head[0])) { d.append(contentsOf: [0xfc | UInt8(chroma), 0xf8 | UInt8(depth.0 - 8), 0xf8 | UInt8(depth.1 - 8), 0]) }
        }
        e[kCMFormatDescriptionExtension_SampleDescriptionExtensionAtoms] = [(hevc ? "hvcC" : "avcC"): d] as CFDictionary
        if let r = ratio, r.0 > 0, r.1 > 0 { e[.pixelAspectRatio] = .pixelAspectRatio(horizontalSpacing: r.0, verticalSpacing: r.1) }
        if let c = colours {
            e[kCMFormatDescriptionExtension_ColorPrimaries] = CVColorPrimariesGetStringForIntegerCodePoint(Int32(c.0))?.takeUnretainedValue()
            e[kCMFormatDescriptionExtension_TransferFunction] = CVTransferFunctionGetStringForIntegerCodePoint(Int32(c.1))?.takeUnretainedValue()
            e[kCMFormatDescriptionExtension_YCbCrMatrix] = CVYCbCrMatrixGetStringForIntegerCodePoint(Int32(c.2))?.takeUnretainedValue()
        }
        if !hevc { e[kCMFormatDescriptionExtension_FullRangeVideo] = NSNumber(value: full) }
        return e
    }
}

// MARK: The same in C

private func status(_ body: () throws -> Void) -> OSStatus { do { try body(); return 0 } catch { return OSStatus((error as NSError).code) } }
public func CMFormatDescriptionGetTypeID() -> CFTypeID { 288 }
public func CMFormatDescriptionCreate(allocator: CFAllocator?, mediaType: CMMediaType, mediaSubType: FourCharCode, extensions: CFDictionary?, formatDescriptionOut out: UnsafeMutablePointer<CMFormatDescription?>) -> OSStatus { out.pointee = CMFormatDescription(mediaType, mediaSubType, CMVideoDimensions(), .init(extensions)); return 0 }
public func CMFormatDescriptionGetMediaType(_ d: CMFormatDescription) -> CMMediaType { d.mediaType.rawValue }
public func CMFormatDescriptionGetMediaSubType(_ d: CMFormatDescription) -> FourCharCode { d.mediaSubType.rawValue }
public func CMFormatDescriptionGetExtension(_ d: CMFormatDescription, extensionKey k: CFString) -> CFPropertyList? { d.extensions[k] }
public func CMFormatDescriptionGetExtensions(_ d: CMFormatDescription) -> CFDictionary? { d.extensions.inC }
public func CMFormatDescriptionEqual(_ a: CMFormatDescription?, otherFormatDescription b: CMFormatDescription?) -> Bool { a == nil && b == nil || a.flatMap { a in b.map { a == $0 } } ?? false }
public func CMFormatDescriptionEqualIgnoringExtensionKeys(_ a: CMFormatDescription?, otherFormatDescription b: CMFormatDescription?, extensionKeysToIgnore k: CFTypeRef?, sampleDescriptionExtensionAtomKeysToIgnore atoms: CFTypeRef?) -> Bool {
    guard let a, let b else { return a == nil && b == nil }
    func names(_ o: CFTypeRef?) -> [String] { o as? [String] ?? (o as? String).map { [$0] } ?? [] }
    return a.equalTo(b, extensionKeysToIgnore: names(k).map { .init(rawValue: $0 as CFString) }, sampleDescriptionExtensionAtomKeysToIgnore: names(atoms))
}
public func CMVideoFormatDescriptionCreate(allocator: CFAllocator?, codecType: CMVideoCodecType, width: Int32, height: Int32, extensions: CFDictionary?, formatDescriptionOut out: UnsafeMutablePointer<CMVideoFormatDescription?>) -> OSStatus { out.pointee = CMFormatDescription(kCMMediaType_Video, codecType, CMVideoDimensions(width: width, height: height), .init(extensions)); return 0 }
public func CMVideoFormatDescriptionCreateForImageBuffer(allocator: CFAllocator?, imageBuffer b: CVImageBuffer, formatDescriptionOut out: UnsafeMutablePointer<CMVideoFormatDescription?>) -> OSStatus { status { out.pointee = try CMFormatDescription(imageBuffer: b) } }
public func CMVideoFormatDescriptionMatchesImageBuffer(_ d: CMVideoFormatDescription, imageBuffer b: CVImageBuffer) -> Bool { d.matchesImageBuffer(b) }
public func CMVideoFormatDescriptionGetDimensions(_ d: CMVideoFormatDescription) -> CMVideoDimensions { d.dimensions }
public func CMVideoFormatDescriptionGetCleanAperture(_ d: CMVideoFormatDescription, originIsAtTopLeft: Bool) -> CGRect { d.cleanAperture(originIsAtTopLeft: originIsAtTopLeft) }
public func CMVideoFormatDescriptionGetPresentationDimensions(_ d: CMVideoFormatDescription, usePixelAspectRatio: Bool, useCleanAperture: Bool) -> CGSize { d.presentationDimensions(usePixelAspectRatio: usePixelAspectRatio, useCleanAperture: useCleanAperture) }
public func CMVideoFormatDescriptionGetExtensionKeysCommonWithImageBuffers() -> CFArray { CMFormatDescription.extensionKeysCommonWithImageBuffers.map(\.rawValue) as CFArray }
private func given(_ n: Int, _ p: UnsafePointer<UnsafePointer<UInt8>>, _ s: UnsafePointer<Int>) -> [Data] { (0..<n).map { Data(bytes: p[$0], count: s[$0]) } }
public func CMVideoFormatDescriptionCreateFromH264ParameterSets(allocator: CFAllocator?, parameterSetCount n: Int, parameterSetPointers: UnsafePointer<UnsafePointer<UInt8>>, parameterSetSizes: UnsafePointer<Int>, nalUnitHeaderLength: Int32, formatDescriptionOut out: UnsafeMutablePointer<CMFormatDescription?>) -> OSStatus { status { out.pointee = try CMFormatDescription(h264ParameterSets: given(n, parameterSetPointers, parameterSetSizes), nalUnitHeaderLength: Int(nalUnitHeaderLength)) } }
public func CMVideoFormatDescriptionCreateFromHEVCParameterSets(allocator: CFAllocator?, parameterSetCount n: Int, parameterSetPointers: UnsafePointer<UnsafePointer<UInt8>>, parameterSetSizes: UnsafePointer<Int>, nalUnitHeaderLength: Int32, extensions: CFDictionary?, formatDescriptionOut out: UnsafeMutablePointer<CMFormatDescription?>) -> OSStatus { status { out.pointee = try CMFormatDescription(hevcParameterSets: given(n, parameterSetPointers, parameterSetSizes), nalUnitHeaderLength: Int(nalUnitHeaderLength), extensions: .init(extensions)) } }
private func set(_ d: CMFormatDescription, _ hevc: Bool, _ i: Int, _ p: UnsafeMutablePointer<UnsafePointer<UInt8>?>?, _ n: UnsafeMutablePointer<Int>?, _ all: UnsafeMutablePointer<Int>?, _ header: UnsafeMutablePointer<Int32>?) -> OSStatus {
    guard let s = d.sets, s.hevc == hevc else { return -12712 }
    all?.pointee = s.all.count; header?.pointee = Int32(s.header)
    guard p != nil || n != nil else { return 0 }
    guard s.all.indices.contains(i) else { return -12710 }
    let one = d.parameterSets[i]
    p?.pointee = one.baseAddress?.assumingMemoryBound(to: UInt8.self); n?.pointee = one.count
    return 0
}
public func CMVideoFormatDescriptionGetH264ParameterSetAtIndex(_ d: CMFormatDescription, parameterSetIndex i: Int, parameterSetPointerOut: UnsafeMutablePointer<UnsafePointer<UInt8>?>?, parameterSetSizeOut: UnsafeMutablePointer<Int>?, parameterSetCountOut: UnsafeMutablePointer<Int>?, nalUnitHeaderLengthOut: UnsafeMutablePointer<Int32>?) -> OSStatus { set(d, false, i, parameterSetPointerOut, parameterSetSizeOut, parameterSetCountOut, nalUnitHeaderLengthOut) }
public func CMVideoFormatDescriptionGetHEVCParameterSetAtIndex(_ d: CMFormatDescription, parameterSetIndex i: Int, parameterSetPointerOut: UnsafeMutablePointer<UnsafePointer<UInt8>?>?, parameterSetSizeOut: UnsafeMutablePointer<Int>?, parameterSetCountOut: UnsafeMutablePointer<Int>?, nalUnitHeaderLengthOut: UnsafeMutablePointer<Int32>?) -> OSStatus { set(d, true, i, parameterSetPointerOut, parameterSetSizeOut, parameterSetCountOut, nalUnitHeaderLengthOut) }
public func CMAudioFormatDescriptionCreate(allocator: CFAllocator?, asbd: UnsafePointer<AudioStreamBasicDescription>, layoutSize: Int, layout: UnsafePointer<AudioChannelLayout>?, magicCookieSize: Int, magicCookie: UnsafeRawPointer?, extensions: CFDictionary?, formatDescriptionOut out: UnsafeMutablePointer<CMAudioFormatDescription?>) -> OSStatus {
    status { out.pointee = try CMFormatDescription(audioStreamBasicDescription: asbd.pointee, layout: layoutSize > 0 ? layout.map { ManagedAudioChannelLayout(data: Data(bytes: $0, count: layoutSize)) } : nil, magicCookie: magicCookieSize > 0 ? magicCookie.map { Data(bytes: $0, count: magicCookieSize) } : nil, extensions: .init(extensions)) }
}
public func CMAudioFormatDescriptionGetStreamBasicDescription(_ d: CMAudioFormatDescription) -> UnsafePointer<AudioStreamBasicDescription>? { d.sound }
public func CMAudioFormatDescriptionGetMagicCookie(_ d: CMAudioFormatDescription, sizeOut: UnsafeMutablePointer<Int>?) -> UnsafeRawPointer? { sizeOut?.pointee = d.cookie?.length ?? 0; return d.cookie?.bytes }
public func CMAudioFormatDescriptionGetChannelLayout(_ d: CMAudioFormatDescription, sizeOut: UnsafeMutablePointer<Int>?) -> UnsafePointer<AudioChannelLayout>? { sizeOut?.pointee = d.layout?.count ?? 0; return d.layout.map { lasting(d, "layout", [UInt8]($0)).assumingMemoryBound(to: AudioChannelLayout.self) } }
public func CMAudioFormatDescriptionGetFormatList(_ d: CMAudioFormatDescription, sizeOut: UnsafeMutablePointer<Int>?) -> UnsafePointer<AudioFormatListItem>? { let all = d.audioFormatList; sizeOut?.pointee = all.count * MemoryLayout<AudioFormatListItem>.stride; return all.isEmpty ? nil : lasting(d, "list", all.withUnsafeBytes { [UInt8]($0) }).assumingMemoryBound(to: AudioFormatListItem.self) }
public func CMAudioFormatDescriptionGetMostCompatibleFormat(_ d: CMAudioFormatDescription) -> UnsafePointer<AudioFormatListItem>? { CMAudioFormatDescriptionGetFormatList(d, sizeOut: nil) }
public func CMAudioFormatDescriptionGetRichestDecodableFormat(_ d: CMAudioFormatDescription) -> UnsafePointer<AudioFormatListItem>? { CMAudioFormatDescriptionGetFormatList(d, sizeOut: nil) }
nonisolated(unsafe) private var lastingKey: UInt8 = 0
/// Memory for what C's functions point to, which lives as long as what it was asked of
private func lasting(_ d: CMFormatDescription, _ name: String, _ b: [UInt8]) -> UnsafeRawPointer {
    let all = objc_getAssociatedObject(d, &lastingKey) as? NSMutableDictionary ?? NSMutableDictionary()
    if let m = all[name] as? NSData { return m.bytes }
    let m = NSData(bytes: b, length: b.count)
    all[name] = m
    objc_setAssociatedObject(d, &lastingKey, all, .OBJC_ASSOCIATION_RETAIN)
    return m.bytes
}
public func CMAudioFormatDescriptionEqual(_ a: CMAudioFormatDescription, otherFormatDescription b: CMAudioFormatDescription, equalityMask: CMAudioFormatDescriptionMask, equalityMaskOut: UnsafeMutablePointer<CMAudioFormatDescriptionMask>?) -> Bool { let (same, m) = a.equalTo(b, equalityMask: .init(rawValue: equalityMask)); equalityMaskOut?.pointee = m.rawValue; return same }
/// One description that fits all of them has to know what codecs have in common.
public func CMAudioFormatDescriptionCreateSummary(allocator: CFAllocator?, formatDescriptionArray: CFArray, flags: UInt32, formatDescriptionOut out: UnsafeMutablePointer<CMAudioFormatDescription?>) -> OSStatus { unready("a summary of several formats of sound") }
public func CMMuxedFormatDescriptionCreate(allocator: CFAllocator?, muxType: CMMuxedStreamType, extensions: CFDictionary?, formatDescriptionOut out: UnsafeMutablePointer<CMMuxedFormatDescription?>) -> OSStatus { CMFormatDescriptionCreate(allocator: nil, mediaType: kCMMediaType_Muxed, mediaSubType: muxType, extensions: extensions, formatDescriptionOut: out) }
public func CMTimeCodeFormatDescriptionCreate(allocator: CFAllocator?, timeCodeFormatType: CMTimeCodeFormatType, frameDuration: CMTime, frameQuanta: UInt32, flags: UInt32, extensions: CFDictionary?, formatDescriptionOut out: UnsafeMutablePointer<CMTimeCodeFormatDescription?>) -> OSStatus { status { out.pointee = try CMFormatDescription(timeCodeFormatType: .init(rawValue: timeCodeFormatType), frameDuration: frameDuration, frameQuanta: frameQuanta, flags: .init(rawValue: flags), extensions: .init(extensions)) } }
public func CMTimeCodeFormatDescriptionGetFrameDuration(_ d: CMTimeCodeFormatDescription) -> CMTime { d.frameDuration }
public func CMTimeCodeFormatDescriptionGetFrameQuanta(_ d: CMTimeCodeFormatDescription) -> UInt32 { d.frameQuanta }
public func CMTimeCodeFormatDescriptionGetTimeCodeFlags(_ d: CMTimeCodeFormatDescription) -> UInt32 { d.timeCodeFlags.rawValue }
public func CMMetadataFormatDescriptionCreateWithKeys(allocator: CFAllocator?, metadataType: CMMetadataFormatType, keys: CFArray?, formatDescriptionOut out: UnsafeMutablePointer<CMMetadataFormatDescription?>) -> OSStatus { status { out.pointee = try CMFormatDescription(metadataType: .init(rawValue: metadataType), keys: keys as? [[String: Any]]) } }
public func CMMetadataFormatDescriptionCreateWithMetadataSpecifications(allocator: CFAllocator?, metadataType: CMMetadataFormatType, metadataSpecifications: CFArray, formatDescriptionOut out: UnsafeMutablePointer<CMMetadataFormatDescription?>) -> OSStatus { status { out.pointee = try CMFormatDescription(metadataType: .init(rawValue: metadataType), metadataSpecifications: metadataSpecifications as? [[String: Any]] ?? []) } }
public func CMMetadataFormatDescriptionCreateWithMetadataFormatDescriptionAndMetadataSpecifications(allocator: CFAllocator?, sourceDescription: CMMetadataFormatDescription, metadataSpecifications: CFArray, formatDescriptionOut out: UnsafeMutablePointer<CMMetadataFormatDescription?>) -> OSStatus { status { out.pointee = try CMFormatDescription(sourceDescription: sourceDescription, metadataSpecifications: metadataSpecifications as? [[String: Any]] ?? []) } }
public func CMMetadataFormatDescriptionCreateByMergingMetadataFormatDescriptions(allocator: CFAllocator?, sourceDescription: CMMetadataFormatDescription, otherSourceDescription: CMMetadataFormatDescription, formatDescriptionOut out: UnsafeMutablePointer<CMMetadataFormatDescription?>) -> OSStatus { status { out.pointee = try CMFormatDescription(merging: sourceDescription, otherSourceDescription) } }
public func CMMetadataFormatDescriptionGetKeyWithLocalID(_ d: CMMetadataFormatDescription, localKeyID: OSType) -> CFDictionary? { d.keyWithLocalID(localKeyID).map { $0 as CFDictionary } }
public func CMMetadataFormatDescriptionGetIdentifiers(_ d: CMMetadataFormatDescription) -> CFArray? { let all = d.identifiers; return all.isEmpty ? nil : all as CFArray }
public func CMTextFormatDescriptionGetDisplayFlags(_ d: CMFormatDescription, flagsOut: UnsafeMutablePointer<CMTextDisplayFlags>) -> OSStatus { status { flagsOut.pointee = try d.displayFlags().rawValue } }
public func CMTextFormatDescriptionGetJustification(_ d: CMFormatDescription, horizontalOut: UnsafeMutablePointer<CMTextJustificationValue>?, verticalOut: UnsafeMutablePointer<CMTextJustificationValue>?) -> OSStatus { status { let j = try d.justification(); horizontalOut?.pointee = j.horizontal.rawValue; verticalOut?.pointee = j.vertical.rawValue } }
public func CMTextFormatDescriptionGetDefaultTextBox(_ d: CMFormatDescription, originIsAtTopLeft: Bool, heightOfTextTrack: CGFloat, defaultTextBoxOut: UnsafeMutablePointer<CGRect>) -> OSStatus { status { defaultTextBoxOut.pointee = try d.defaultTextBox(originIsAtTopLeft: originIsAtTopLeft, heightOfTextTrack: heightOfTextTrack) } }
public func CMTextFormatDescriptionGetFontName(_ d: CMFormatDescription, localFontID: UInt16, fontNameOut: AutoreleasingUnsafeMutablePointer<CFString?>) -> OSStatus { status { fontNameOut.pointee = try d.fontName(localFontID: Int(localFontID)) as CFString } }
public func CMTextFormatDescriptionGetDefaultStyle(_ d: CMFormatDescription, localFontIDOut: UnsafeMutablePointer<UInt16>?, boldOut: UnsafeMutablePointer<DarwinBoolean>?, italicOut: UnsafeMutablePointer<DarwinBoolean>?, underlineOut: UnsafeMutablePointer<DarwinBoolean>?, fontSizeOut: UnsafeMutablePointer<CGFloat>?, colorComponentsOut: UnsafeMutablePointer<CGFloat>?) -> OSStatus {
    status {
        let s = try d.defaultStyle()
        localFontIDOut?.pointee = UInt16(truncatingIfNeeded: s.localFontID); boldOut?.pointee = DarwinBoolean(s.bold); italicOut?.pointee = DarwinBoolean(s.italic); underlineOut?.pointee = DarwinBoolean(s.underline); fontSizeOut?.pointee = s.fontSize
        if let c = colorComponentsOut { for i in 0..<4 { c[i] = s.colorComponents[i] } }
    }
}

// MARK: As files have it

public struct CMSoundDescriptionFlavor: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue }; public init(_ v: CFString) { rawValue = v } }
public struct CMImageDescriptionFlavor: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue }; public init(_ v: CFString) { rawValue = v } }
public struct CMMetadataDescriptionFlavor: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue }; public init(_ v: CFString) { rawValue = v } }
public struct CMTextDescriptionFlavor: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue }; public init(_ v: CFString) { rawValue = v } }
public struct CMTimeCodeDescriptionFlavor: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue }; public init(_ v: CFString) { rawValue = v } }
public struct CMClosedCaptionDescriptionFlavor: RawRepresentable, Hashable, Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue }; public init(_ v: CFString) { rawValue = v } }
public func CMDoesBigEndianSoundDescriptionRequireLegacyCBRSampleTableLayout(_ soundDescriptionBlockBuffer: CMBlockBuffer, flavor: CMSoundDescriptionFlavor?) -> Bool { unready("a format's description as a file has it") }
public func CMSwapBigEndianSoundDescriptionToHost(_ soundDescriptionData: UnsafeMutablePointer<UInt8>, _ soundDescriptionSize: Int) -> OSStatus { unready("a format's description as a file has it") }
public func CMSwapHostEndianSoundDescriptionToBig(_ soundDescriptionData: UnsafeMutablePointer<UInt8>, _ soundDescriptionSize: Int) -> OSStatus { unready("a format's description as a file has it") }
public func CMAudioFormatDescriptionCreateFromBigEndianSoundDescriptionData(allocator: CFAllocator?, bigEndianSoundDescriptionData soundDescriptionData: UnsafePointer<UInt8>, size: Int, flavor: CMSoundDescriptionFlavor?, formatDescriptionOut: UnsafeMutablePointer<CMAudioFormatDescription?>) -> OSStatus { unready("a format's description as a file has it") }
public func CMAudioFormatDescriptionCreateFromBigEndianSoundDescriptionBlockBuffer(allocator: CFAllocator?, bigEndianSoundDescriptionBlockBuffer soundDescriptionBlockBuffer: CMBlockBuffer, flavor: CMSoundDescriptionFlavor?, formatDescriptionOut: UnsafeMutablePointer<CMAudioFormatDescription?>) -> OSStatus { unready("a format's description as a file has it") }
public func CMAudioFormatDescriptionCopyAsBigEndianSoundDescriptionBlockBuffer(allocator: CFAllocator?, audioFormatDescription: CMAudioFormatDescription, flavor: CMSoundDescriptionFlavor?, blockBufferOut: UnsafeMutablePointer<CMBlockBuffer?>) -> OSStatus { unready("a format's description as a file has it") }
public func CMVideoFormatDescriptionCopyAsBigEndianImageDescriptionBlockBuffer(allocator: CFAllocator?, videoFormatDescription: CMVideoFormatDescription, stringEncoding: CFStringEncoding, flavor: CMImageDescriptionFlavor?, blockBufferOut: UnsafeMutablePointer<CMBlockBuffer?>) -> OSStatus { unready("a format's description as a file has it") }
public func CMVideoFormatDescriptionCreateFromBigEndianImageDescriptionBlockBuffer(allocator: CFAllocator?, bigEndianImageDescriptionBlockBuffer imageDescriptionBlockBuffer: CMBlockBuffer, stringEncoding: CFStringEncoding, flavor: CMImageDescriptionFlavor?, formatDescriptionOut: UnsafeMutablePointer<CMVideoFormatDescription?>) -> OSStatus { unready("a format's description as a file has it") }
public func CMVideoFormatDescriptionCreateFromBigEndianImageDescriptionData(allocator: CFAllocator?, bigEndianImageDescriptionData imageDescriptionData: UnsafePointer<UInt8>, size: Int, stringEncoding: CFStringEncoding, flavor: CMImageDescriptionFlavor?, formatDescriptionOut: UnsafeMutablePointer<CMVideoFormatDescription?>) -> OSStatus { unready("a format's description as a file has it") }
public func CMSwapBigEndianImageDescriptionToHost(_ imageDescriptionData: UnsafeMutablePointer<UInt8>, _ imageDescriptionSize: Int) -> OSStatus { unready("a format's description as a file has it") }
public func CMSwapHostEndianImageDescriptionToBig(_ imageDescriptionData: UnsafeMutablePointer<UInt8>, _ imageDescriptionSize: Int) -> OSStatus { unready("a format's description as a file has it") }
public func CMMetadataFormatDescriptionCopyAsBigEndianMetadataDescriptionBlockBuffer(allocator: CFAllocator?, metadataFormatDescription: CMMetadataFormatDescription, flavor: CMMetadataDescriptionFlavor?, blockBufferOut: UnsafeMutablePointer<CMBlockBuffer?>) -> OSStatus { unready("a format's description as a file has it") }
public func CMMetadataFormatDescriptionCreateFromBigEndianMetadataDescriptionBlockBuffer(allocator: CFAllocator?, bigEndianMetadataDescriptionBlockBuffer metadataDescriptionBlockBuffer: CMBlockBuffer, flavor: CMMetadataDescriptionFlavor?, formatDescriptionOut: UnsafeMutablePointer<CMMetadataFormatDescription?>) -> OSStatus { unready("a format's description as a file has it") }
public func CMMetadataFormatDescriptionCreateFromBigEndianMetadataDescriptionData(allocator: CFAllocator?, bigEndianMetadataDescriptionData metadataDescriptionData: UnsafePointer<UInt8>, size: Int, flavor: CMMetadataDescriptionFlavor?, formatDescriptionOut: UnsafeMutablePointer<CMMetadataFormatDescription?>) -> OSStatus { unready("a format's description as a file has it") }
public func CMSwapBigEndianMetadataDescriptionToHost(_ metadataDescriptionData: UnsafeMutablePointer<UInt8>, _ metadataDescriptionSize: Int) -> OSStatus { unready("a format's description as a file has it") }
public func CMSwapHostEndianMetadataDescriptionToBig(_ metadataDescriptionData: UnsafeMutablePointer<UInt8>, _ metadataDescriptionSize: Int) -> OSStatus { unready("a format's description as a file has it") }
public func CMTextFormatDescriptionCopyAsBigEndianTextDescriptionBlockBuffer(allocator: CFAllocator?, textFormatDescription: CMTextFormatDescription, flavor: CMTextDescriptionFlavor?, blockBufferOut: UnsafeMutablePointer<CMBlockBuffer?>) -> OSStatus { unready("a format's description as a file has it") }
public func CMTextFormatDescriptionCreateFromBigEndianTextDescriptionBlockBuffer(allocator: CFAllocator?, bigEndianTextDescriptionBlockBuffer textDescriptionBlockBuffer: CMBlockBuffer, flavor: CMTextDescriptionFlavor?, mediaType: CMMediaType, formatDescriptionOut: UnsafeMutablePointer<CMTextFormatDescription?>) -> OSStatus { unready("a format's description as a file has it") }
public func CMTextFormatDescriptionCreateFromBigEndianTextDescriptionData(allocator: CFAllocator?, bigEndianTextDescriptionData textDescriptionData: UnsafePointer<UInt8>, size: Int, flavor: CMTextDescriptionFlavor?, mediaType: CMMediaType, formatDescriptionOut: UnsafeMutablePointer<CMTextFormatDescription?>) -> OSStatus { unready("a format's description as a file has it") }
public func CMSwapBigEndianTextDescriptionToHost(_ textDescriptionData: UnsafeMutablePointer<UInt8>, _ textDescriptionSize: Int) -> OSStatus { unready("a format's description as a file has it") }
public func CMSwapHostEndianTextDescriptionToBig(_ textDescriptionData: UnsafeMutablePointer<UInt8>, _ textDescriptionSize: Int) -> OSStatus { unready("a format's description as a file has it") }
public func CMTimeCodeFormatDescriptionCopyAsBigEndianTimeCodeDescriptionBlockBuffer(allocator: CFAllocator?, timeCodeFormatDescription: CMTimeCodeFormatDescription, flavor: CMTimeCodeDescriptionFlavor?, blockBufferOut: UnsafeMutablePointer<CMBlockBuffer?>) -> OSStatus { unready("a format's description as a file has it") }
public func CMTimeCodeFormatDescriptionCreateFromBigEndianTimeCodeDescriptionBlockBuffer(allocator: CFAllocator?, bigEndianTimeCodeDescriptionBlockBuffer timeCodeDescriptionBlockBuffer: CMBlockBuffer, flavor: CMTimeCodeDescriptionFlavor?, formatDescriptionOut: UnsafeMutablePointer<CMTimeCodeFormatDescription?>) -> OSStatus { unready("a format's description as a file has it") }
public func CMTimeCodeFormatDescriptionCreateFromBigEndianTimeCodeDescriptionData(allocator: CFAllocator?, bigEndianTimeCodeDescriptionData timeCodeDescriptionData: UnsafePointer<UInt8>, size: Int, flavor: CMTimeCodeDescriptionFlavor?, formatDescriptionOut: UnsafeMutablePointer<CMTimeCodeFormatDescription?>) -> OSStatus { unready("a format's description as a file has it") }
public func CMSwapBigEndianTimeCodeDescriptionToHost(_ timeCodeDescriptionData: UnsafeMutablePointer<UInt8>, _ timeCodeDescriptionSize: Int) -> OSStatus { unready("a format's description as a file has it") }
public func CMSwapHostEndianTimeCodeDescriptionToBig(_ timeCodeDescriptionData: UnsafeMutablePointer<UInt8>, _ timeCodeDescriptionSize: Int) -> OSStatus { unready("a format's description as a file has it") }
public func CMClosedCaptionFormatDescriptionCopyAsBigEndianClosedCaptionDescriptionBlockBuffer(allocator: CFAllocator?, closedCaptionFormatDescription: CMClosedCaptionFormatDescription, flavor: CMClosedCaptionDescriptionFlavor?, blockBufferOut: UnsafeMutablePointer<CMBlockBuffer?>) -> OSStatus { unready("a format's description as a file has it") }
public func CMClosedCaptionFormatDescriptionCreateFromBigEndianClosedCaptionDescriptionBlockBuffer(allocator: CFAllocator?, bigEndianClosedCaptionDescriptionBlockBuffer closedCaptionDescriptionBlockBuffer: CMBlockBuffer, flavor: CMClosedCaptionDescriptionFlavor?, formatDescriptionOut: UnsafeMutablePointer<CMClosedCaptionFormatDescription?>) -> OSStatus { unready("a format's description as a file has it") }
public func CMClosedCaptionFormatDescriptionCreateFromBigEndianClosedCaptionDescriptionData(allocator: CFAllocator?, bigEndianClosedCaptionDescriptionData closedCaptionDescriptionData: UnsafePointer<UInt8>, size: Int, flavor: CMClosedCaptionDescriptionFlavor?, formatDescriptionOut: UnsafeMutablePointer<CMClosedCaptionFormatDescription?>) -> OSStatus { unready("a format's description as a file has it") }
public func CMSwapHostEndianClosedCaptionDescriptionToBig(_ closedCaptionDescriptionData: UnsafeMutablePointer<UInt8>, _ closedCaptionDescriptionSize: Int) -> OSStatus { unready("a format's description as a file has it") }
public func CMSwapBigEndianClosedCaptionDescriptionToHost(_ closedCaptionDescriptionData: UnsafeMutablePointer<UInt8>, _ closedCaptionDescriptionSize: Int) -> OSStatus { unready("a format's description as a file has it") }
