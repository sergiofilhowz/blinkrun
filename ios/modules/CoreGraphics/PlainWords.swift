import Foundation

/// Words in one of the fonts that every reader of paper knows: Helvetica, Times or Courier, by what a name says.
@_spi(Modules) public enum PlainWords {
    /// The shapes of a line from where it begins, y up.
    public static func outline(_ s: String, font: String, size: CGFloat, spacing: CGFloat) -> CGPath {
        let n = font.lowercased(), fixed = n.contains("courier") || n.contains("mono"), serif = !fixed && (n.contains("times") || n.contains("georgia") || n.contains("serif") && !n.contains("sans"))
        let all = serif ? PDFNames.serif : PDFNames.sans, face = PDFFace(like: font, fixed: fixed, serif: serif, bold: false, italic: false).sized(size)
        let letters = s.map { c in let u = Array(String(c).utf16); return u.count == 1 ? u[0] : Clusters.number(String(c)) }, wide = s.unicodeScalars.count == letters.count ? s.unicodeScalars.map { fixed ? 600 : all[$0.value] ?? 500 } : letters.map { _ in 500 }, p = CGMutablePath()
        var x: CGFloat = 0
        for (o, w) in zip(DisplayList.outlines(face, size: size, letters, wide: wide.map { $0 * size / 1000 }), wide) {
            p.addPath(o, transform: CGAffineTransform(translationX: x, y: 0))
            x += w * size / 1000 + spacing
        }
        return p
    }
}
