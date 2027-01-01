@_spi(Modules) import CoreGraphics
@_spi(Modules) import UIKit
import Metal

// Between Core Image and the kit.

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
