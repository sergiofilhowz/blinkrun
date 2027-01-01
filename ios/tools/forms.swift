// Asked of Apple's simulator by tools/forms.py: how wide slanted letters are, those of Hebrew, and those of Arabic in each of their forms.
//
//     xcrun -sdk iphonesimulator swiftc -target arm64-apple-ios27.2-simulator forms.swift -o forms && xcrun simctl spawn <device> ./forms > forms.txt
import CoreText
import UIKit

func wide(_ s: String, _ font: UIFont) -> CGFloat {
    let l = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: font]))
    return CGFloat(CTLineGetTypographicBounds(l, nil, nil, nil)) / font.pointSize * 16384
}
func letter(_ c: UInt32) -> String { UnicodeScalar(c).map { String($0) } ?? "" }
for (weight, w) in [("ultraLight", UIFont.Weight.ultraLight), ("regular", .regular), ("black", .black)] {
    for size in [17, 28] as [CGFloat] {
        let f = UIFont.systemFont(ofSize: size, weight: w), i = UIFont(descriptor: f.fontDescriptor.withSymbolicTraits(f.fontDescriptor.symbolicTraits.union(.traitItalic))!, size: size)
        func say(_ kind: String, _ all: [CGFloat]) { print(kind, weight, Int(size), all.map { String(Int($0.rounded())) }.joined(separator: " ")) }
        say("slanted", (0x20..<0x180).map { wide(letter($0), i) - wide(letter($0), f) })
        say("hebrew", (0x5D0..<0x5F5).map { wide(letter($0), f) })
        // Between lines that join them to what is before and after, each letter takes the form it has in a word.
        let line = "\u{640}", own = wide(line, f)
        for (form, before, after) in [("alone", "", ""), ("first", "", line), ("middle", line, line), ("last", line, "")] {
            say("arabic " + form, (0x60C..<0x6D6).map { wide(before + letter($0) + after, f) - own * CGFloat(before.utf16.count + after.utf16.count) })
        }
        // An alef that follows a lam is one letter with it.
        for (form, before) in [("alone", ""), ("last", line)] { say("lam " + form, [0x622, 0x623, 0x625, 0x627].map { wide(before + "\u{644}" + letter($0), f) - own * CGFloat(before.utf16.count) }) }
    }
}
for size in [6, 8, 10, 12, 15, 17, 18, 20, 22, 24, 26, 28, 34, 40, 60, 80] as [CGFloat] {
    let f = UIFont.systemFont(ofSize: size)
    print("size", Int(size), Int(wide("\u{5D0}", f).rounded()), Int(wide("\u{628}", f).rounded()), Int(wide("\u{633}", f).rounded()), Int(wide("\u{628}\u{633}\u{645}", f).rounded()))
}
