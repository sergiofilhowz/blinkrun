import Foundation

// Written by tools/serifs.py: how wide the Greek, Cyrillic and slanted letters with serifs of an iPhone are, as its simulator says.

struct Serifs {
    /// From where to where the letters are, one run after the other.
    let runs: [UInt32]
    /// Of each in eighths of 2048ths of the size: at 17 points, how much more at 28, and both again for what comes to them in bold.
    let table: [Int16]
    init(_ runs: [UInt32], _ table: String) { (self.runs, self.table) = (runs, Letters.numbers(table).map { Int16(bitPattern: $0) }) }
    func has(_ c: UInt32) -> Int? {
        var before = 0
        for i in stride(from: 0, to: runs.count, by: 2) {
            if c < runs[i] { return nil }
            if c < runs[i + 1] { return before + Int(c - runs[i]) }
            before += Int(runs[i + 1] - runs[i])
        }
        return nil
    }
    /// In 2048ths
    func width(_ c: UInt32, large: CGFloat, bold: CGFloat) -> CGFloat? {
        guard let i = has(c) else { return nil }
        func at(_ k: Int) -> CGFloat { CGFloat(table[i * 4 + k]) / 8 }
        return at(0) + at(1) * large + (at(2) + at(3) * large) * bold
    }
    /// How wide they are upright
    static let upright = Serifs([0x218, 0x21C, 0x391, 0x3A2, 0x3A3, 0x3AA, 0x3AC, 0x3B0, 0x3B1, 0x3CA, 0x3CC, 0x3CF, 0x402, 0x403, 0x408, 0x40C, 0x40F, 0x450, 0x451, 0x453, 0x454, 0x455, 0x456, 0x45C, 0x45F, 0x460, 0x491, 0x492, 0x1E9E, 0x1E9F, 0x20AC, 0x20AD, 0x2122, 0x2123], """
        oyQ4/8QCDQDpHQb/fAIOAJQq/v6GARoACxfr/kQCGwCPLPL+IwIhAJgqBf/xAyQAJyQD/3wCFQAiKRn/NgINABcoAv8EAhAApCZL/1oC/v9gM+b+jAImAOAzQf8gAg4AwRUF//oCGgDfKiD/AAQRABQs/v4QAwsApzrV/tEBGABBMcj+TAAM\
        ACcqX//GAOz/2DNC/70BDgAgMuX+lQIpAIknFv+zBB8AJihc/7QB9f+UKv7+hgEaAFIqJv9SAvz/qzdn/6gEEAAsKyv/gAICAGM1d/9gBSAAOTCR/8IB+v+AKCP/gwIbADsgGf8OBAAAgiQZ//cDGwAZFDT/AAMPAIAoI/+DAhsAjiRe/xgD\
        BQCsISv/3gMVADQkLP/yAhcAOyAZ/w4EAAC6GTf/EAPo/4IkGf/3AxsAAiVG/zkDGwAZFDT/AAMPAEAjFP/5AycA1CBJ/5oDAwA5JRX/hAMeALkiFv9ZAwsA8RtV//MB7//ZJDX/PwMYANwkO//cA+7/ziQv/w8DHgB8Hxz/PgIIAKsmGv/q\
        AhYA0x4a/ygDFQDtIg7/7wELAM8xxP5vAxoAmB9S/xIEAgD4LNb+oAP4/5QvG/+tBP7/2SQ1/z8DGADtIg7/7wELAJQvG/+cBPn/ejU3/7sCAwDQFAT/ugIrAEFBFf9fAwgAwEX1/tgDJQBzO9v+sgIbABAz5v6EAiYAjyzy/iMCIQBcKA3/\
        gwQdAJgqBf/xAyQAXCT+/mMCGACCL/j+EQEFABcoAv8EAhAAgD1x/14F8v9pJyX/qAEIACU04P6fAiIAJTTg/p8CIgDfKiD/AAQRAAMvCv/nAQkApzrV/tEBGABgM+b+jAImANgzQv+9AQ4AEDPm/oQCJgCJJxb/ogQaAOksNP+8AAoAlCr+\
        /oYBGgDqLCf/bQH5/xM5V/+iBQ0ALCsr/4ACAgAVNO/+WAIfAAsx3f4OAysAZ0cC/zEFEwBjSAv/DAULALQvHP8JBBoAEjyr/nUHLQCUKBv/4gMWAO4tL/92AAkAAkcI/40DIQBlKh3/pgMnAAciA//NAxcARyYx/48CEAAFI//+pgQUADgd\
        BP8YAwwAriTh/mkCDADtIQ3/GgIPAKs0zP7cBS8Aeh4Z/0EDBwDMKN3+KQQTAMwo3f4pBBMAZyT0/p4EGQBKJPj+KgMNAPEuqf6rAyQAZiji/jQEEQDNJS3/rQIRAAAo5v5CBBEAxiYP/+UCFADEHyr/cQIIAG4hLv/aAvf/tCHt/jwCEwDV\
        Ly3/UwYXAP8h4/44AhIAWSjo/lcEDwABJvf+qgQNAHk6uv5OBRoA0jq8/mYFGADzJhr/CgUPAKgyt/5sBx0ANCEM/50EEQARITT/UQIRAKU14P4oBR4A1CIc/2gEFADtIQ3/GgIPALok6v5wBBwAQyA4/ycCBQCdEg3/KAMQAJ0SDf8oAxAA\
        2BEU/94CFADKMfj+1wQQAAE25/61BRQAeSfo/i0EEwAAKOb+QgQRANobCP8cAw4AIS0W/58E/v9HLFD/GAEMAPI7Tv6kAw4A
        """)
    /// How much wider slanted ones are
    static let leaning = Serifs([0x21, 0x7F, 0xA1, 0xA4, 0xA5, 0xA6, 0xA7, 0xA8, 0xA9, 0xAC, 0xAE, 0xAF, 0xB0, 0xB4, 0xB6, 0xB8, 0xB9, 0x108, 0x10C, 0x114, 0x116, 0x11C, 0x11E, 0x120, 0x122, 0x124, 0x12A, 0x12C, 0x12E, 0x132, 0x136, 0x138, 0x139, 0x13F, 0x141, 0x149, 0x14C, 0x14E, 0x150, 0x156, 0x158, 0x15C, 0x15E, 0x166, 0x16A, 0x16C, 0x16E, 0x17F, 0x218, 0x21C, 0x391, 0x3A2, 0x3A3, 0x3AA, 0x3AC, 0x3B0, 0x3B1, 0x3CA, 0x3CC, 0x3CF, 0x402, 0x403, 0x408, 0x40C, 0x40F, 0x450, 0x451, 0x453, 0x456, 0x45C, 0x45F, 0x460, 0x1E9E, 0x1E9F, 0x2013, 0x2015, 0x2018, 0x201B, 0x201C, 0x201F, 0x2020, 0x2023, 0x2026, 0x2027, 0x2039, 0x203B, 0x20AC, 0x20AD, 0x2122, 0x2123], """
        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\
        /2z9GAB2APv/
        """)
}
