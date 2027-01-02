@_spi(Modules) import CoreGraphics
@_spi(Modules) import UIKit
import Metal

// Between Core Image and the kit.

/// Words as a picture, and lines from point to point.
private func words(_ s: NSAttributedString, _ g: Given) -> CIImage? {
    let scale = CGFloat(g.number("ScaleFactor")), edge = CGFloat(g.number("Padding")), size = s.size(), w = (size.width * scale).rounded(.up) + 2 * edge, h = (size.height * scale).rounded(.up) + 2 * edge
    guard s.length > 0, w >= 1, h >= 1, let c = CGContext(data: nil, width: Int(w), height: Int(h), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
    c.translateBy(x: edge, y: h - edge)
    c.scaleBy(x: scale, y: -scale)
    UIGraphicsPushContext(c)
    s.draw(at: .zero)
    UIGraphicsPopContext()
    return c.makeImage().map { CIImage(cgImage: $0) }
}
let written: [String: Maker] = [
    "TextImageGenerator": { g in
        let size = CGFloat(g.number("FontSize")), font = UIFont(name: g.f["inputFontName"] as? String ?? "", size: size) ?? .systemFont(ofSize: size)
        return words(NSAttributedString(string: g.f["inputText"] as? String ?? "", attributes: [.font: font]), g)
    },
    "AttributedTextImageGenerator": { g in (g.f["inputText"] as? NSAttributedString).flatMap { words($0, g) } },
    "MeshGenerator": { g in
        let lines = (g.f["inputMesh"] as? [Any] ?? []).compactMap { $0 as? CIVector }.filter { $0.count >= 4 }.map { (CGPoint(x: $0.x, y: $0.y), CGPoint(x: $0.z, y: $0.w)) }, wide = CGFloat(g.number("Width"))
        guard let one = lines.first else { return nil }
        let r = lines.reduce(CGRect(origin: one.0, size: .zero)) { $0.union(CGRect(origin: $1.0, size: .zero)).union(CGRect(origin: $1.1, size: .zero)) }.insetBy(dx: -wide, dy: -wide).integral
        guard let c = CGContext(data: nil, width: Int(r.width), height: Int(r.height), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        c.translateBy(x: -r.minX, y: -r.minY)
        c.setLineWidth(wide)
        c.setStrokeColor(g.color("Color").cg)
        for (a, b) in lines { c.move(to: a); c.addLine(to: b) }
        c.strokePath()
        return c.makeImage().map { CIImage(cgImage: $0).transformed(by: CGAffineTransform(translationX: r.minX, y: r.minY)) }
    },
]

extension CIImage {
    public convenience init?(image: UIImage) { self.init(image: image, options: nil) }
    public convenience init?(image: UIImage, options: [CIImageOption: Any]?) { guard let c = image.cgImage else { return nil }; self.init(cgImage: c, options: options) }
}
extension CIColor { public convenience init(color: UIColor) { self.init(cgColor: color.cgColor) } }
extension UIColor {
    public convenience init(ciColor c: CIColor) { self.init(cgColor: c.cg) }
    public var ciColor: CIColor { CIColor(color: self) }
}
extension UIImage {
    public convenience init(ciImage: CIImage) { self.init(ciImage: ciImage, scale: 1, orientation: .up) }
    /// Made when it is first drawn.
    public convenience init(ciImage i: CIImage, scale: CGFloat, orientation: Orientation) {
        let b = i.box.isEndless ? Box.none : i.box
        self.init(recipe: i, px: CGImage(width: b.width, height: b.height, space: CGColorSpace(name: CGColorSpace.sRGB)!) { CIContext().createCGImage(i, from: b.rect)?.dataProvider?.data as Data? ?? Data() }, scale: scale, orientation: orientation)
    }
    public var ciImage: CIImage? { recipe as? CIImage }
}
extension CIContext {
    public convenience init(mtlDevice: any MTLDevice) { self.init(options: nil) }
    public convenience init(mtlDevice: any MTLDevice, options: [CIContextOption: Any]?) { self.init(options: options) }
    public convenience init(mtlCommandQueue: any MTLCommandQueue) { self.init(options: nil) }
    public convenience init(mtlCommandQueue: any MTLCommandQueue, options: [CIContextOption: Any]?) { self.init(options: options) }
}
