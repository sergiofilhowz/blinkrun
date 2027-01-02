import Foundation

/// Which of an iPhone's fonts writes a letter where the system's font is asked and lacks it. A line has a run for each of them, and so a space between two words of Hebrew is one of its own.
@_spi(Modules) public enum Writers {
    /// The names of those that were told on a simulator at 17 points; `table` says by these numbers which letters each has.
    private static let names = """
        AppleSymbols .CJKSymbolsFallbackSC Menlo-Regular .SFArabic .AppleColorEmojiUI .HiraKakuInterface-W4 ZapfDingbatsITC STIXTwoMath-Regular HelveticaNeue .SFArmenian .ThonburiUI .PingFangUITextSC .SFHebrew .AppleSDGothicNeoI .SFGeorgian ArialMT Charter-Roman DINCondensed-Bold Rockwell-Regular .PhoneFallback MuktaMahee-Regular NotoSansPhagsPa-Regular Carlito .DecoTypeNastaleeqUrduUI Baskerville\

        """.split(separator: " ").map(String.init)
    private static let table = """
        zwcRAQYCAwMGAQMFBgEAAgMEEA4DAgkOAGAQAgACCQoQAgkCAAYJAhANEQEQAgB2CQIQDgAEEQYDAgACEQYABBIGAAMKJgACCgcAAQonAAEKAgACCgMAIA0YAAgNGwAFDQUAFwQQAAEYAQTiAQCBDgs6AAULHAD0BA8wAJUeCQEAAQkBAAMJAQADCQEABAkCAAEJAQAJCQEAAwkDAAMJAQUBAAEJAQABCQEABAkEBQEJCQAC\
        CQoAMBcBAAQJAQALCQEADgMCAAUTAgADEwEARgkBAAQBAgABBgEBAgkBAQEGAQEDCQEBAQMBAAIBAQkCAQIDAQECAAEJAQABAQEDAQEBAAEJAQEBCQEAAgECCQEBAwkBAQIGAQEDBQEJAggBAQQJAwABAQYJAQgBCQIIAQAPCQEAIBQDABIFAQAEAw8FAgMFDgUDAQ4CAgIAAg4BAwMOAQMDBgEAAQYBAwQGAg4BAwEOAQYB\
        DgEGAQ4BBgEDCw4EAwICAQABAgIAAQMFDgEDBAYBAwoBAgABAQMAAgEHAAEJAQACAQIJAQEBAAUBAgABAQwAAQEQAAEBCwABARcAAgECAAIBLwADAQQAAgEnAAEBKQwBARAAAQMCAAEDAQABBgIDCgIBAwEOAQMBAQIAAQMBBQIDBg4CAQEAAwUBBgIAAQEJAwEBAQMIAQIDBAECAwMBAQMDAQIDAQEBAwMBAgMGAQEDAwEC\
        AwMBAgMCAQEDBgECAwgBAgMBAQIDBAEDAAEDAwABAQkDAQEFBhMDAQEBBgIBDAYPAQEAAgEKAgIBDAgBBQsIBAUDAAQIAQBpBgkAAQYBAkIAGgIaAAEGCAABBgECCgABCQIAAQkBAggJAQICCQICAgkCAgIJAgICCQECMAMEAiUDDAIHCQECBwMBDgICAwMKAAIGAQ4HBQIDAQ4BAwMGAQADDgEAAw4BAwIAAw4BAAMOAQMC\
        AgIOAQYBAAIEAQMBAgEAAQYEAw4CBAABAwgGAQMLBQQDAQUFAAIDAgIBAwQFAQ4BAQEAAgMBBQIGAgUBAwMGAQUBBgIFAQMBBQIDAgUBAwMFAQMBFQEDAQUCAQgFAwkBAwIAAQMBAgEDAQIBAwUFDAMLBQEACAUBBgEJAQYCAAMDAgYJBQEGAgUCAwwBBAMCBQMDAQUCAwEFAQMBBQIIAwABBQEBBQUBAQIFAgABAQMFAgEB\
        CAoFAggFBQIIAgUBCAIGAQgCBQIIAQUBCAEFAggUBQIIBQUGCAEFBAgCBQEIAgABBwEFAQcCBQEDAgABBQUHAQUBBwIFAQABBQEHAQUBAAEHBQUBBwMFAQcGBQEHCgUCBw8FAQcCBQEHBAUBBwEFAQcEBQMHAQUBBwMABgcCBQIHEQAJBwEACQcBAAkHAgUDBwkFAQcCAAEHCwUBBw4FAQEFAwIBBAgDAAIBHAgEAaICAAIB\
        IAAEAQEOAQEoDgQBGwABAXMJAQEKAIACAQUFAwEKAwgGAQUCCAMBBAgBBgIIAgYBCCMAAwUBCAQFAQAKBgYAHAYCAAwJAgADBgEA6ggMAwABBgECAwwKAgIMBAYCFgIMAwYCDAkABgUBAAIGBAABDAMGAgUBAgEAAgJTBgMAAgIGBgICVgYEAgQGAQCAOgwJAPe7AQ4JAPhnBQMA/DUJAQACCQIZARUBAPoHDCAA\

        """
    private static let told: [(from: UInt32, name: Int)] = {
        var out: [(UInt32, Int)] = [], from: UInt32 = 0, v = 0, by = 0, isName = false
        for b in [UInt8](Data(base64Encoded: table)!) {
            v |= Int(b & 127) << by; by += 7
            guard b < 128 else { continue }
            if isName { out.append((from, v)) } else { from += UInt32(v) }
            (v, by, isName) = (0, 0, !isName)
        }
        return out
    }()
    /// Larger scripts, by where the next one begins. The Indian ones but the first are named as that one is, which nobody has asked yet.
    private static let scripts: [(to: UInt32, name: String)] = [(0x980, ".SFDevanagari"), (0xA00, ".SFBangla"), (0xA80, ".SFGurmukhi"), (0xB00, ".SFGujarati"), (0xB80, ".SFOdia"), (0xC00, ".SFTamil"), (0xC80, ".SFTelugu"), (0xD00, ".SFKannada"), (0xD80, ".SFMalayalam")]
    private static let hangul = ".AppleSDGothicNeoI", han = ".PingFangUITextSC", kana = ".CJKSymbolsFallbackSC"
    static let pictures = ".AppleColorEmojiUI"
    /// The font's name without its weight: an empty one is the system's own, and nil goes with the letter before it. One that isn't known has the number of its block.
    public static func name(of c: UInt32) -> String? {
        if c < 0x300 || c == UInt32(CTFont.raised) { return CTFont.isUnseen(c) ? nil : "" }
        if c < 0x370 || CTFont.isUnseen(c) || CTFont.isMark(c) || (0xFE00...0xFE0F).contains(c) { return nil }
        if c < 0x900 || (0xE00..<0xE80).contains(c) || (0x10D0..<0x1100).contains(c) || (0x2000..<0x3100).contains(c), case let i = told.partitioningIndex(where: { $0.from > c }), i > 0, told[i - 1].name > 0 { return names[told[i - 1].name - 1] }
        switch c {
        case 0x900..<0xD80: return scripts.first { c < $0.to }!.name
        case 0x1100..<0x1200, 0x3130..<0x3190, 0xAC00..<0xD7B0: return hangul
        case 0x3040..<0x3100, 0xFF66..<0xFFA0: return kana
        case 0x1E00..<0x2000, ..<0x530: return ""
        case 0x2E80..<0xA000, 0xF900..<0xFB00, 0xFE30..<0xFE50, 0xFF00..<0xFFF0, 0x20000..<0x40000: return Scripts.isLikeKana(c) ? kana : han
        case 0xFB1D..<0xFB50: return ".SFHebrew"
        case 0xFB50..<0xFE00, 0xFE70..<0xFF00: return ".SFArabic"
        case 0x1F000..<0x20000 where !Scripts.has(c): return pictures
        case 0x2000..<0x2C00: return ""
        case 0x1000..<0x10A0, 0x1200..<0x13A0, 0x1400..<0x1680, 0x1800..<0x18B0: return "?\(c < 0x1100 ? 0x20 : c < 0x13A0 ? 0x24 : c < 0x1680 ? 0x28 : 0x30)"
        default: return "?\(c >> 7)"
        }
    }
}
extension CTFont {
    /// Which font writes a letter where this one is asked and `next` comes after it: an empty name is this one's own, and nil goes with the letter before.
    @_spi(Modules) public func writer(of c: UInt32, then next: UInt32?) -> String? {
        let has = having(c)
        guard has.isSystem else { return has === self || has === rest.first ? "" : has.names.postScript }
        if has.file == nil, has.isPicture(c, then: next ?? 0) { return Writers.pictures }
        return Writers.name(of: c).map { $0.isEmpty && has !== self ? ".SFUI" : $0 }
    }
    /// SwiftUI calls some of its fonts otherwise than UIKit does: those of a style whose letters are all as wide, and narrow ones that lean.
    @_spi(Modules) public func renamed() -> CTFont {
        let own = ownNames.postScript, name = system == .mono ? own.replacingOccurrences(of: ".AppleSystemUIFontMonospaced", with: ".SFUIMono") + (descriptor.signs & 1 != 0 ? "Italic" : "") : width != 0 && own.hasSuffix("Italic") ? String(own.dropLast(6)) : own
        if name == own { return self }
        let one = CTFont(descriptor, size: size, matrix: matrix)
        one.lentName = name
        return one
    }
    /// This font under the name of the one that writes some letters for it.
    func lent(as name: String) -> CTFont {
        guard isSystem, !name.isEmpty, name.first != "?" else { return self }
        let one = CTFont(descriptor, size: size, matrix: matrix), own = ownNames.postScript
        let weight = own.split(separator: "-").last.map(String.init)?.replacingOccurrences(of: "Italic", with: "") ?? ""
        one.lentName = name == Writers.pictures ? name : name.contains("-") || name.first != "." ? name : (size >= 20 ? name.replacingOccurrences(of: "UIText", with: "UIDisplay") : name) + "-" + (weight.isEmpty || weight.contains(".") ? "Regular" : weight)
        return one
    }
}
