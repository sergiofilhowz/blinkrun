import Foundation
import UIKit

// The paper: a scroll view that a finger draws on, while two fingers move it.

@_foreign public enum PKCanvasViewDrawingPolicy: UInt, Sendable { case `default`, anyInput, pencilOnly }
@MainActor @objc public protocol PKCanvasViewDelegate: UIScrollViewDelegate {
    @objc optional func canvasViewDrawingDidChange(_ c: PKCanvasView)
    @objc optional func canvasViewDidFinishRendering(_ c: PKCanvasView)
    @objc optional func canvasViewDidBeginUsingTool(_ c: PKCanvasView)
    @objc optional func canvasViewDidEndUsingTool(_ c: PKCanvasView)
}
/// One finger, from where it lands
private final class Pen: UIGestureRecognizer {
    private(set) var at: [(CGPoint, TimeInterval)] = []
    private weak var finger: UITouch?
    override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent) {
        guard finger == nil, t.count == 1, let one = t.first, let view else { for one in t { ignore(one, for: e) }; if state == .began || state == .changed { state = .cancelled } else if state == .possible { state = .failed }; return }
        finger = one; at = [(one.location(in: view), one.timestamp)]; state = .began
    }
    override func touchesMoved(_ t: Set<UITouch>, with e: UIEvent) { guard let one = finger, t.contains(one), let view else { return }; for p in e.coalescedTouches(for: one) ?? [one] { at.append((p.location(in: view), p.timestamp)) }; state = .changed }
    override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent) { guard let one = finger, t.contains(one), let view else { return }; let p = one.location(in: view); if at.last?.0 != p { at.append((p, one.timestamp)) }; state = .ended }
    override func touchesCancelled(_ t: Set<UITouch>, with e: UIEvent) { state = .cancelled }
    override func reset() { super.reset(); finger = nil; at = [] }
}
/// Shows the strokes that are to be seen, however far the paper has been moved or enlarged.
private final class Sheet: UIView {
    var strokes: [PKStroke] = [] { didSet { setNeedsDisplay() } }
    var zoom: CGFloat = 1, moved = CGPoint.zero
    override func draw(_ r: CGRect) {
        guard !strokes.isEmpty, let c = UIGraphicsGetCurrentContext() else { return }
        c.translateBy(x: -moved.x, y: -moved.y); c.scaleBy(x: zoom, y: zoom)
        let seen = CGRect(x: moved.x / zoom, y: moved.y / zoom, width: bounds.width / zoom, height: bounds.height / zoom), dark = traitCollection.userInterfaceStyle == .dark
        for s in strokes where s.renderBounds.intersects(seen) { s.draw(in: c, dark: dark) }
    }
}
@MainActor @preconcurrency open class PKCanvasView: UIScrollView, PKToolPickerObserver {
    private let done = Sheet(), fresh = Sheet(), pen = Pen()
    private var before: PKDrawing?, told = false
    public override init(frame: CGRect) { super.init(frame: frame); begin() }
    public required init?(coder: NSCoder) { super.init(coder: coder); begin() }
    private func begin() {
        if backgroundColor == nil { backgroundColor = .systemBackground }
        for s in [done, fresh] { s.backgroundColor = .clear; s.isOpaque = false; s.isUserInteractionEnabled = false; addSubview(s) }
        pen.addTarget(self, action: #selector(draws))
        addGestureRecognizer(pen)
        heeds()
    }
    private var ear: (any PKCanvasViewDelegate)? { delegate as? any PKCanvasViewDelegate }
    open var tool: any PKTool = PKInkingTool(.pen) { didSet { if tool is PKLassoTool { _noted("PencilKit: the lasso picks nothing here") } } }
    open var drawingPolicy = PKCanvasViewDrawingPolicy.default { didSet { heeds() } }
    open var allowsFingerDrawing: Bool { get { drawingPolicy != .pencilOnly } set { drawingPolicy = newValue ? .anyInput : .pencilOnly } }
    open var isDrawingEnabled = true { didSet { heeds() } }
    open var isRulerActive = false { didSet { if isRulerActive { _noted("PencilKit: there is no ruler here") } } }
    open var maximumSupportedContentVersion = PKContentVersion.latest
    open var drawingGestureRecognizer: UIGestureRecognizer { pen }
    /// One finger draws, if it may, and it takes two to move the paper.
    private func heeds() {
        pen.allowedTouchTypes = drawingPolicy == .pencilOnly ? [2] : [0, 2]
        pen.isEnabled = isDrawingEnabled
        panGestureRecognizer.minimumNumberOfTouches = isDrawingEnabled && drawingPolicy != .pencilOnly ? 2 : 1
    }
    open var drawing = PKDrawing() { didSet { done.strokes = drawing.strokes; changed() } }
    /// Who hears of it hears once, when the code that changed it is done.
    private func changed() {
        if told { return }
        told = true
        DispatchQueue.main.async { [weak self] in guard let self else { return }; told = false; ear?.canvasViewDrawingDidChange?(self); ear?.canvasViewDidFinishRendering?(self) }
    }
    open override func layoutSubviews() {
        super.layoutSubviews()
        for s in [done, fresh] {
            if s.frame != bounds { s.frame = bounds }
            if s.zoom != zoomScale || s.moved != contentOffset { (s.zoom, s.moved) = (zoomScale, contentOffset); s.setNeedsDisplay() }
            bringSubviewToFront(s)
        }
    }
    open override func traitCollectionDidChange(_ t: UITraitCollection?) { super.traitCollectionDidChange(t); done.setNeedsDisplay() }
    open override var canBecomeFirstResponder: Bool { true }

    @objc private func draws() {
        switch pen.state {
        case .began: before = drawing; ear?.canvasViewDidBeginUsingTool?(self); moves()
        case .changed: moves()
        case .ended:
            moves()
            if let t = tool as? PKInkingTool { fresh.strokes = []; drawing.strokes.append(stroke(t)) }
            ear?.canvasViewDidEndUsingTool?(self)
            if let before, before.strokes.count != drawing.strokes.count || tool is PKEraserTool && before != drawing { keeps(before) }
            before = nil
        default: fresh.strokes = []; if let before, before != drawing { drawing = before }; if before != nil { ear?.canvasViewDidEndUsingTool?(self) }; before = nil
        }
    }
    /// What was there before can be had back.
    private func keeps(_ was: PKDrawing) { undoManager?.registerUndo(withTarget: self) { c in let now = c.drawing; c.drawing = was; c.keeps(now) } }
    private func stroke(_ t: PKInkingTool) -> PKStroke {
        let from = pen.at.first?.1 ?? 0, z = zoomScale
        return PKStroke(ink: t.ink, path: PKStrokePath(controlPoints: pen.at.map { PKStrokePoint(location: CGPoint(x: $0.0.x / z, y: $0.0.y / z), timeOffset: $0.1 - from, size: CGSize(width: t.width, height: t.width), opacity: 1, force: 1, azimuth: 0, altitude: .pi / 2) }, creationDate: Date()))
    }
    private func moves() {
        if let t = tool as? PKInkingTool { fresh.strokes = [stroke(t)] }
        else if let t = tool as? PKEraserTool, let p = pen.at.last?.0 {
            let z = zoomScale, at = CGPoint(x: p.x / z, y: p.y / z), all = drawing.strokes.flatMap { Self.erase($0, at, t) }
            if all.count != drawing.strokes.count || zip(all, drawing.strokes).contains(where: { $0.path.count != $1.path.count }) { drawing.strokes = all }
        }
    }
    /// What is left of a stroke once an eraser was here: all or nothing, or the pieces on both sides of it.
    private static func erase(_ s: PKStroke, _ at: CGPoint, _ t: PKEraserTool) -> [PKStroke] {
        let at = at.applying(s.transform.inverted()), dots = s.dots
        func hit(_ p: PKStrokePoint) -> Bool { hypot(p.location.x - at.x, p.location.y - at.y) <= t.width / 2 + p.size.width / 2 + (t.eraserType == .vector ? 4 : 0) }
        guard dots.contains(where: hit) else { return [s] }
        if t.eraserType == .vector { return [] }
        return dots.split(whereSeparator: hit).map { var one = PKStroke(ink: s.ink, path: PKStrokePath(controlPoints: $0, creationDate: s.path.creationDate), transform: s.transform, randomSeed: s.randomSeed); one.mask = s.mask; return one }
    }

    open func toolPickerSelectedToolDidChange(_ p: PKToolPicker) { tool = p.selectedTool }
    open func toolPickerIsRulerActiveDidChange(_ p: PKToolPicker) { isRulerActive = p.isRulerActive }
}
