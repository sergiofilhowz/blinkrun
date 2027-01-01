import Foundation

/// A drawing that is used more than once, in a context of its own.
public final class CGLayer: @unchecked Sendable {
    public let size: CGSize
    public let context: CGContext?
    public init?(_ c: CGContext, size s: CGSize, auxiliaryInfo: CFDictionary?) {
        guard s.width > 0, s.height > 0 else { return nil }
        size = s
        context = CGContext(layer: s)
        context!.fine = c.fine
    }
}
extension CGContext {
    public func draw(_ l: CGLayer, at p: CGPoint) { draw(l, in: CGRect(origin: p, size: l.size)) }
    public func draw(_ l: CGLayer, in r: CGRect) {
        guard let c = l.context, r.width > 0, r.height > 0 else { return }
        let list = DisplayList(), drawn = DisplayList()
        list.save()
        list.clip(.rect(CGRect(origin: .zero, size: l.size)))
        list.transform(CGAffineTransform(translationX: 0, y: l.size.height - CGFloat(c.height)))
        c.write(into: drawn)
        // It is px by then, as many as a unit has in the context it was made for. In a page of a file it stays what it was.
        if makesFile { list.append(drawn) } else { list.image(drawn.image(width: Int((CGFloat(c.width) * c.fine).rounded(.up)), height: Int((CGFloat(c.height) * c.fine).rounded(.up)), scale: c.fine, opaque: false), to: CGRect(x: 0, y: 0, width: c.width, height: c.height), quality: pen.interpolation) }
        list.restore()
        saveGState()
        concatenate(CGAffineTransform(a: r.width / l.size.width, b: 0, c: 0, d: -r.height / l.size.height, tx: r.minX, ty: r.maxY))
        add(.list(list))
        restoreGState()
    }
}
