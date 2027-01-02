// How px lie, kind by kind: so many bits for so many px across, in one plane or several, of which those of colour have fewer.

@_spi(Modules) public struct PixelLook: Sendable {
    /// `bytes` hold `wide` by `tall` px of a plane that has one for each `across` by `down` of the picture.
    public struct Plane: Sendable { public var bytes = 0, wide = 1, tall = 1, across = 1, down = 1 }
    public let planes: [Plane], bits: Int
    /// A picture's sides have to be whole blocks: a sensor's px come in squares of two.
    let whole: Bool
    private let line: [Substring]
    /// What stands in a plane's words: `32w2>2v1#80108010`
    private static func words(_ s: Substring) -> [Character: Substring] {
        var d: [Character: Substring] = [:], k: Character = "b", at = s.startIndex
        for i in s.indices {
            guard k != "#", "whz>v#".contains(s[i]) else { continue }
            d[k] = s[at..<i]
            (k, at) = (s[i], s.index(after: i))
        }
        d[k] = s[at...]
        return d
    }
    private init(_ l: Substring) {
        line = l.split(separator: " ")
        let all = line[3].split(separator: "/")
        planes = all.map { p in
            let d = Self.words(p)
            func n(_ k: Character) -> Int { d[k].flatMap { Int($0) } ?? 1 }
            return Plane(bytes: n("b") / 8, wide: n("w"), tall: n("h"), across: all.count > 1 ? n(">") : 1, down: all.count > 1 ? n("v") : 1)
        }
        bits = Int(line[1]) ?? 0
        whole = line[2].contains("x")
    }
    private static func number(_ s: Substring) -> OSType { s.utf8.count == 4 ? s.utf8.reduce(0) { $0 << 8 | OSType($1) } : OSType(s) ?? 0 }
    fileprivate static let all: [(OSType, Substring)] = kinds.split(separator: "\n").map { l in (number(l.prefix { $0 != " " }), l) }
    public static func of(_ f: OSType) -> PixelLook? { all.first { $0.0 == f }.map { PixelLook($0.1) } }

    /// What Core Video tells of the kind
    fileprivate var said: [CFString: Any] {
        var d: [CFString: Any] = [kCVPixelFormatConstant: Self.number(line[0])]
        if bits > 0 { d[kCVPixelFormatBitsPerComponent] = bits }
        for (k, c) in [(kCVPixelFormatContainsAlpha, "a"), (kCVPixelFormatContainsGrayscale, "g"), (kCVPixelFormatContainsRGB, "r"), (kCVPixelFormatContainsYCbCr, "y")] as [(CFString, Character)] { d[k] = NSNumber(value: line[2].contains(c)) }
        for (k, c) in [(kCVPixelFormatContainsSenselArray, "s"), ("ContainsVersatileSenselArray", "v"), ("ContainsRegroupedSenselArray", "p"), (kCVPixelFormatQDCompatibility, "q")] as [(CFString, Character)] where line[2].contains(c) { d[k] = NSNumber(value: true) }
        // A large letter says yes, a small one no; of most kinds nothing is said.
        for (k, c) in [(kCVPixelFormatCGBitmapContextCompatibility, "C"), (kCVPixelFormatCGImageCompatibility, "I"), ("IOSurfaceOpenGLESFBOCompatibility", "E"), ("IOSurfaceOpenGLESTextureCompatibility", "T"), (kCVPixelFormatOpenGLESCompatibility, "O"), ("IOSurfaceCoreAnimationCompatibility", "K")] as [(CFString, String)] {
            if line[2].contains(c) { d[k] = NSNumber(value: true) } else if line[2].contains(c.lowercased()) { d[k] = NSNumber(value: false) }
        }
        for (k, c) in [(kCVPixelFormatComponentRange_FullRange, "F"), (kCVPixelFormatComponentRange_VideoRange, "V"), (kCVPixelFormatComponentRange_WideRange, "W")] as [(CFString, Character)] where line[2].contains(c) { d[kCVPixelFormatComponentRange] = k }
        if line.count > 4 { d[kCVPixelFormatCGBitmapInfo] = Int(line[4]) }
        let all = line[3].split(separator: "/").map { p -> [CFString: Any] in
            var d: [CFString: Any] = [:]
            for (k, v) in Self.words(p) {
                switch k {
                case "b": d[kCVPixelFormatBitsPerBlock] = Int(v)
                case "w": d[kCVPixelFormatBlockWidth] = Int(v)
                case "h": d[kCVPixelFormatBlockHeight] = Int(v)
                case "z": d[kCVPixelFormatBlockHorizontalAlignment] = Int(v)
                case ">": d[kCVPixelFormatHorizontalSubsampling] = Int(v)
                case "v": d[kCVPixelFormatVerticalSubsampling] = Int(v)
                default:
                    var n = UInt64(v, radix: 16) ?? 0, b: [UInt8] = []
                    for _ in 0..<v.utf8.count / 2 { b.insert(UInt8(truncatingIfNeeded: n), at: 0); n >>= 8 }
                    d[kCVPixelFormatBlackBlock] = Data(b)
                }
            }
            return d
        }
        if all.count > 1 { d[kCVPixelFormatPlanes] = all } else { d.merge(all[0]) { $1 } }
        return d
    }
}
/// Every kind in the order Core Video lists them: its name, bits of a part, what it has (a opacity, g grey, r RGB, y YCbCr, s a sensor's) and goes with, its planes, and Core Graphics' word for it
private let kinds = """
    L008 8 gCIETOF 8 0
    L016 16 gCIETOF 16 0
    L00h 16 gciETOF 16
    hdis 16 ciTOkF 16
    hdep 16 ciTOkF 16
    fdis 32 ciTOkF 32
    fdep 32 ciTOkF 32
    BGRA 8 arCIETOKF 32#000000ff 8196
    rg3h 16 rF 16/16/16
    420v 8 yETOKV 8#10/16>2v2#8080
    32 8 arqCIF 32#ff000000 16388
    24 8 rqcI 24 0
    16 5 arq 16#8000
    L565 6 rTO 16
    5551 5 arTO 16#0001
    L555 5 rTO 16#8000
    2vuy 8 yTOV 32w2>2v1#80108010
    2vuf 8 yF 32w2>2v1#80008000
    yuvs 8 yTOV 32w2>2v1#10801080
    yuvf 8 yTOF 32w2>2v1#00800080
    40 8 gq 8#ff
    L010 10 gciF 16
    L012 12 gciF 16
    L12L 12 gF 16
    2C08 8 ETO 16
    2C16 16 ETO 32
    LA08 8 agF 16#00ff
    LA16 16 agF 32#0000ffff
    3C16 16 - 48
    4C16 16 - 64
    5C16 16 - 80
    6C16 16 - 96
    7C16 16 - 112
    8C16 16 - 128
    9C16 16 - 144
    12Cs 16 - 192
    r408 8 ay 32#ff008080
    v408 8 ayV 32#801080eb
    y408 8 ayV 32#ff108080
    y416 16 ayV 64#ffff001000800080
    b64a 16 arF 64#ffff000000000000
    b48r 16 rF 48
    b32a 32 agF 32#ffff0000
    b16g 16 gF 16
    R10k 10 rF 32
    r210 10 rV 32
    v308 8 yV 24#801080
    v216 16 yV 64w2>2v1#0080001000800010
    v210 10 yV 128w6>2v1z8#00020120400008040002012040000804
    v410 10 yV 32#00080480
    r4fl 32 ay 128#0000803f000000008180003f8180003f
    grb4 14 sx 16
    rgg4 14 sx 16
    bgg4 14 sx 16
    gbr4 14 sx 16
    420f 8 yETOKF 8#00/16>2v2#8080
    411v 8 yETOV 8#10/16>4v1#8080
    411f 8 yETOF 8#00/16>4v1#8080
    422v 8 yETOV 8#10/16>2v1#8080
    422f 8 yETOF 8#00/16>2v1#8080
    444v 8 yETOKV 8#10/16#8080
    444f 8 yETOKF 8#00/16#8080
    v0a8 8 ayETOKV 8#10/16>2v2#8080/8#10
    y420 8 yV 8#10/8>2v2#80/8>2v2#80
    f420 8 yF 8#00/8>2v2#80/8>2v2#80
    a2vy 8 ayV 32w2#80108010/8#ff
    L00f 32 gciTOF 32
    2C0h 16 ciETO 32
    2C0f 32 ciTO 64
    21Ch 16 ci 32/16
    RGhA 16 arciETOKF 64#000000000000003c
    RGfA 32 arcietOF 128#0000000000000000000000000000803f
    rg3f 32 rF 32/32/32
    l10r 10 arciF 32#000000c0
    w30r 10 rciW 32#80010618
    w40a 10 arci 64#8001800180018001
    w40m 10 arciW 64#8001800180018001
    x420 10 yciTOV 16#0010/32>2v2#00800080
    xf20 10 yciTOF 16/32>2v2#00800080
    x422 10 yciV 16#0010/32>2v1#00800080
    x444 10 yciV 16#0010/32#00800080
    xw20 10 yciW 16#8001/32>2v2#00800080
    xw22 10 yciW 16#8001/32>2v1#00800080
    xw44 10 yciW 16#8001/32#00800080
    xf22 10 yciF 16/32>2v1#00800080
    xf44 10 yciF 16/32#00800080
    x44p 10 yciV 32#40000820
    xf4p 10 yciF 32#00000820
    xw4p 10 yciW 32#00020818
    x22p 10 yciV 64>2v1#0002400000024000
    xf2p 10 yciF 64>2v1#0002000000020000
    p420 10 yciV 32w3#40000104/64w3>2v2#0002082000020820
    p422 10 yciV 32w3#40000104/64w3>2v1#0002082000020820
    p444 10 yciV 32w3#40000104/64w3#0002082000020820
    pf20 10 yciF 32w3/64w3>2v2
    pf22 10 yciF 32w3/64w3>2v1
    pf44 10 yciF 32w3/64w3
    p400 10 gciV 32#40000104
    pw20 10 yciW 32w3#80010618/64w3>2v2
    pw22 10 yciW 32w3#80010618/64w3>2v1
    pw44 10 yciW 32w3#80010618/64w3
    b3a8 10 arciW 32/8#ff
    bgp0 10 sx 160w16
    grp0 10 sx 160w16
    rgp0 10 sx 160w16
    gbp0 10 sx 160w16
    bgp2 12 sx 96w8
    btp2 12 svx 96w8
    bgp4 14 sx 224w16
    bgc8 8 sx 8
    grc8 8 sx 8
    rgc8 8 sx 8
    gbc8 8 sx 8
    ===1 - y 64w2>2v1#000020ff000020ff
    ===2 - y 64w1#0000008000800000
    ===3 - y 64w2>2v1#0000008000000080
    l64r 16 ar 64#000000000000ffff
    tv20 12 yciV 16#0010/32>2v2#00800080
    tv22 12 yciV 16#0010/32>2v1#00800080
    tv44 12 yciV 16#0010/32#00800080
    tf20 12 yciF 16/32>2v2#00800080
    tf22 12 yciF 16/32>2v1#00800080
    tf44 12 yciF 16/32#00800080
    tw20 12 yciW 16#8001/32>2v2#00800080
    tw22 12 yciW 16#8001/32>2v1#00800080
    tw44 12 yciW 16#8001/32#00800080
    ptv0 12 yciV 64w5#0001100004400004/128w5>2v2#00088000200002200008800020000220
    ptv2 12 yciV 64w5#0001100004400004/128w5>2v1#00088000200002200008800020000220
    ptv4 12 yciV 64w5#0001100004400004/128w5#00088000200002200008800020000220
    ptf0 12 yciF 64w5/128w5>2v2
    ptf2 12 yciF 64w5/128w5>2v1
    ptf4 12 yciF 64w5/128w5
    ptw0 12 yciW 64w5#0006600018800118/128w5>2v2
    ptw2 12 yciW 64w5#0006600018800118/128w5>2v1
    ptw4 12 yciW 64w5#0006600018800118/128w5
    v2a8 8 ayETOKV 8#10/16>2v1#8080/8#ff
    v4a8 8 ayETOKV 8#10/16#8080/8#ff
    f308 8 yETOF 96w4#808000
    x4as 10 ayETOKV 16#1004010040/32#8020080200/16#ffff
    t4as 12 ayETOKV 16#800100/32#800800/16#ffff
    s4as 16 ayETOV 16#0010/32#00800080/16#ffff
    x2as 10 ayETOKV 16#1004010040/32>2v1#8020080200/16#ffff
    t2as 12 ayETOKV 16#800100/32>2v1#800800/16#ffff
    s2as 16 ayETOV 16#0010/32>2v1#00800080/16#ffff
    x0a8 10 ayETOKV 16#1004010040/32>2v2#8020080200/8#ff
    x2a8 10 ayETOKV 16#1004010040/32>2v1#8020080200/8#ff
    x4a8 10 ayETOKV 16#1004010040/32#8020080200/8#ff
    sv20 16 yETOV 16#0010/32>2v2#00800080
    sv22 16 yETOV 16#0010/32>2v1#00800080
    sv44 16 yETOV 16#0010/32#00800080
    sf20 16 yETOF 16/32>2v2
    sf22 16 yETOF 16/32>2v1
    sf44 16 yETOF 16/32
    rtgb 16 rF 16/32
    bp16 16 svxF 16
    b16q 16 svF 16>2v2/16>2v2/16>2v2/16>2v2
    b08d 8 svxF 8>2v1/8>2v1
    b12q 12 svF 16>2v2/16>2v2/16>2v2/16>2v2
    b10q 10 svF 16>2v2/16>2v2/16>2v2/16>2v2
    btcq 8 svF 8>2v2/8>2v2/8>2v2/8>2v2
    bp64 64 rETOF 64#000000000000ffff
    bp30 32 sxF 32
    hf20 16 yETOF 16/32>2v2
    hf22 16 yETOF 16/32>2v1
    hf44 16 yETOF 16/32
    q8q2 10 gETOF 160w16
    bu10 10 svxF 16
    bq82 10 svxF 160w16
    bveh 16 svxF 16
    b64h 16 svpF 64w2h2
    bvhq 16 svF 16>2v2/16>2v2/16>2v2/16>2v2
    bvc8 8 svxF 8
    bxc8 8 svxF 8
    l48r 16 rETOF 48
    f3a8 10 arETOKF 32/8#ff
    l40a 10 arETOF 64#000000000000ffff
    L001 1 gETOF 8w8
    bp01 1 svxF 8w8
    R12L 12 rF 288w8
    R12B 12 rF 288w8
    13.3 16 cieto 16 0
    11.5 16 cieto 16 0
    s7.5 16 cieto 16 0
    """
private final class Told: @unchecked Sendable { let lock = NSLock(); var own: [OSType: CFDictionary] = [:]; static let shared = Told() }
public func CVPixelFormatDescriptionCreateWithPixelFormatType(_ allocator: CFAllocator?, _ f: OSType) -> CFDictionary? { Told.shared.lock.withLock { Told.shared.own[f] } ?? PixelLook.of(f).map { $0.said as CFDictionary } }
/// A kind of an app's own. Nothing here can make px of it, which its use will say.
public func CVPixelFormatDescriptionRegisterDescriptionWithPixelFormatType(_ d: CFDictionary, _ f: OSType) { Told.shared.lock.withLock { Told.shared.own[f] = d } }
public func CVPixelFormatDescriptionArrayCreateWithAllPixelFormatTypes(_ allocator: CFAllocator?) -> CFArray? { (PixelLook.all.map(\.0) + Told.shared.lock.withLock { Told.shared.own.keys.filter { k in !PixelLook.all.contains { $0.0 == k } } }.sorted()) as CFArray }
/// The pressed kinds are a phone's chip's.
public func CVIsCompressedPixelFormatAvailable(_ f: OSType) -> Bool { false }
public func CVPixelFormatTypeCopyFourCharCodeString(_ f: OSType) -> CFString { (f < 0x20202020 ? String(f) : String(decoding: [24, 16, 8, 0].map { UInt8(truncatingIfNeeded: f >> $0) }, as: UTF8.self)) as CFString }

@_foreign public struct CVPlanarComponentInfo: Sendable { public var offset: Int32 = 0, rowBytes: UInt32 = 0; public init() {}; public init(offset: Int32, rowBytes: UInt32) { (self.offset, self.rowBytes) = (offset, rowBytes) } }
@_foreign public struct CVPlanarPixelBufferInfo: Sendable { public var componentInfo = CVPlanarComponentInfo(); public init() {}; public init(componentInfo: CVPlanarComponentInfo) { self.componentInfo = componentInfo } }
@_foreign public struct CVPlanarPixelBufferInfo_YCbCrPlanar: Sendable {
    public var componentInfoY = CVPlanarComponentInfo(), componentInfoCb = CVPlanarComponentInfo(), componentInfoCr = CVPlanarComponentInfo()
    public init() {}
    public init(componentInfoY: CVPlanarComponentInfo, componentInfoCb: CVPlanarComponentInfo, componentInfoCr: CVPlanarComponentInfo) { (self.componentInfoY, self.componentInfoCb, self.componentInfoCr) = (componentInfoY, componentInfoCb, componentInfoCr) }
}
@_foreign public struct CVPlanarPixelBufferInfo_YCbCrBiPlanar: Sendable {
    public var componentInfoY = CVPlanarComponentInfo(), componentInfoCbCr = CVPlanarComponentInfo()
    public init() {}
    public init(componentInfoY: CVPlanarComponentInfo, componentInfoCbCr: CVPlanarComponentInfo) { (self.componentInfoY, self.componentInfoCbCr) = (componentInfoY, componentInfoCbCr) }
}
public typealias CVFillExtendedPixelsCallBack = (CVPixelBuffer, UnsafeMutableRawPointer?) -> DarwinBoolean
@_foreign public struct CVFillExtendedPixelsCallBackData {
    public var version: CFIndex = 0, fillCallBack: CVFillExtendedPixelsCallBack?, refCon: UnsafeMutableRawPointer?
    public init() {}
    public init(version: CFIndex, fillCallBack: CVFillExtendedPixelsCallBack?, refCon: UnsafeMutableRawPointer?) { (self.version, self.fillCallBack, self.refCon) = (version, fillCallBack, refCon) }
}
