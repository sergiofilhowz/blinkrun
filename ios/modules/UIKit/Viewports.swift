import CoreGraphics
import Foundation
import QuartzCore

// A text view tells what of its text is seen, and hears of every fragment there as it is laid out. It draws them itself, so that is for an app's kind of text view, which does more there.

extension UITextView: NSTextViewportLayoutControllerDelegate {
    func seenBy(_ c: NSTextViewportLayoutController) { c.surface = self; c.delegate = self }
    /// Goes through what is seen, where somebody of an app's hears of it.
    func laysViewport() { if CALayer.isApps(type(of: self)), let c = newer?.0.textViewportLayoutController, c.delegate === self { c.layoutViewport() } }
    /// What is seen of the text, as its container counts.
    @objc open func viewportBounds(for c: NSTextViewportLayoutController) -> CGRect {
        let top = max(0, bounds.minY - textContainerInset.top)
        return CGRect(x: 0, y: top, width: bounds.width, height: max(0, bounds.maxY - textContainerInset.top - top))
    }
    @objc open func textViewportLayoutControllerWillLayout(_ c: NSTextViewportLayoutController) {}
    @objc open func textViewportLayoutController(_ c: NSTextViewportLayoutController, configureRenderingSurfaceFor f: NSTextLayoutFragment) {}
    @objc open func textViewportLayoutControllerDidLayout(_ c: NSTextViewportLayoutController) {}
    @objc open func textViewportLayoutControllerReceivedSetNeedsLayout(_ c: NSTextViewportLayoutController) { setNeedsLayout() }
}
