import Foundation

/// A film of 4 seconds and 320 × 180 that is nothing but its header: enough for whoever asks how long and how large it is.
enum SmallFilm {
    static func bytes(heard: Bool) -> Data {
        Data(box("ftyp", Array("isom".utf8), large(0, 4)) + box("mdat", large(0, 300)) + box("moov", box("mvhd", large(0, 12), large(1000, 4), large(4000, 4), large(0, 80)), track("vide", "avc1"), heard ? track("soun", "mp4a") : []))
    }
    private static func large(_ n: Int, _ bytes: Int) -> [UInt8] { (0 ..< bytes).reversed().map { UInt8(n >> (8 * $0) & 255) } }
    private static func box(_ name: String, _ parts: [UInt8]...) -> [UInt8] { let b = parts.flatMap { $0 }; return large(b.count + 8, 4) + Array(name.utf8) + b }
    private static func track(_ kind: String, _ code: String) -> [UInt8] {
        let entry = kind == "vide" ? box(code, large(0, 24), large(320, 2), large(180, 2), large(0, 50)) : box(code, large(0, 6), large(1, 2), large(0, 8), large(1, 2), large(16, 2), large(0, 4), large(8000 << 16, 4))
        let table = box("stbl", box("stsd", large(0, 4), large(1, 4), entry), box("stts", large(0, 4), large(1, 4), large(96, 4), large(1, 4)), box("stsz", large(0, 4), large(1000, 4), large(96, 4)))
        let media = box("mdia", box("mdhd", large(0, 12), large(24, 4), large(96, 4), large(0, 4)), box("hdlr", large(0, 8), Array(kind.utf8), large(0, 13)), box("minf", table))
        let plain = [65536, 0, 0, 0, 65536, 0, 0, 0, 1 << 30].flatMap { large($0, 4) }
        return box("trak", box("tkhd", large(0, 12), large(1, 4), large(0, 24), plain, large(320 << 16, 4), large(180 << 16, 4)), media)
    }
}
