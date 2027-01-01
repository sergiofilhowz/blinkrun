// Asked of Apple's simulator by tools/signs.py: how wide signs and emoji are that the system's fonts don't have themselves.
//
//     xcrun -sdk iphonesimulator swiftc -target arm64-apple-ios27.2-simulator signs.swift -o signs && xcrun simctl spawn <device> ./signs > signs.txt
import CoreText
import UIKit

func run(_ c: UInt32, _ font: UIFont) -> (font: String, advance: CGFloat, box: CGRect) {
    let l = CTLineCreateWithAttributedString(NSAttributedString(string: String(UnicodeScalar(c)!), attributes: [.font: font]))
    guard let r = (CTLineGetGlyphRuns(l) as! [CTRun]).first else { return ("-", 0, .zero) }
    let n = CTRunGetGlyphCount(r), own = (CTRunGetAttributes(r) as NSDictionary)[kCTFontAttributeName] as! CTFont
    var a = [CGSize](repeating: .zero, count: n), g = [CGGlyph](repeating: 0, count: n)
    CTRunGetAdvances(r, CFRange(), &a)
    CTRunGetGlyphs(r, CFRange(), &g)
    return (CTFontCopyPostScriptName(own) as String, a.reduce(0) { $0 + $1.width }, CTFontGetBoundingRectsForGlyphs(own, .horizontal, g, nil, n))
}
for c in Array(0x2100..<0x2C00) as [UInt32] {
    for (name, f) in [("sign", UIFont.systemFont(ofSize: 17)), ("mono", .monospacedSystemFont(ofSize: 17, weight: .regular))] {
        let a = run(c, f)
        print(name, c, a.font, a.advance)
    }
}
for size in (Array(6...40) + [44, 48, 56, 64, 80, 96, 128]).map(CGFloat.init) {
    for (name, c) in [("emoji", 0x1F44D), ("square", 0x65E5), ("kana", 0x3042), ("hangul", 0xAC00)] as [(String, UInt32)] {
        let a = run(c, .systemFont(ofSize: size)), b = run(c, UIFont(name: "Helvetica", size: size)!)
        print(name, size, a.advance, b.advance, a.box.minX, a.box.minY, a.box.width, b.box.minX, b.box.minY, b.box.width)
    }
}
