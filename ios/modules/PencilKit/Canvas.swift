import Foundation
@_spi(Modules) import UIKit

// The paper: a scroll view that a finger draws on, while two fingers move it.

@_foreign public enum PKCanvasViewDrawingPolicy: UInt, Sendable { case `default`, anyInput, pencilOnly }
@MainActor @objc public protocol PKCanvasViewDelegate: UIScrollViewDelegate {
    @objc optional func canvasViewDrawingDidChange(_ c: PKCanvasView)
    @objc optional func canvasViewDidFinishRendering(_ c: PKCanvasView)
    @objc optional func canvasViewDidBeginUsingTool(_ c: PKCanvasView)
    @objc optional func canvasViewDidEndUsingTool(_ c: PKCanvasView)
}
/// One finger, from where it lands
private final class PKDrawingGestureRecognizer: UIGestureRecognizer {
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
    var isGround = false
    var zoom: CGFloat = 1, moved = CGPoint.zero
    override func draw(_ r: CGRect) {
        guard let c = UIGraphicsGetCurrentContext() else { return }
        // Paper without a colour of its own is as light or dark as the screen.
        if isGround, let p = superview, p.isOpaque, p.backgroundColor == nil { c.setFillColor(UIColor.systemBackground.resolvedColor(with: traitCollection).cgColor); c.fill(bounds) }
        if strokes.isEmpty { return }
        c.translateBy(x: -moved.x, y: -moved.y); c.scaleBy(x: zoom, y: zoom)
        let seen = CGRect(x: moved.x / zoom, y: moved.y / zoom, width: bounds.width / zoom, height: bounds.height / zoom), dark = traitCollection.userInterfaceStyle == .dark
        for s in strokes where s.renderBounds.intersects(seen) { s.draw(in: c, dark: dark) }
    }
}
@MainActor @preconcurrency open class PKCanvasView: UIScrollView, PKToolPickerObserver {
    private let done = Sheet(), fresh = Sheet(), pen = PKDrawingGestureRecognizer()
    private var before: PKDrawing?, told = false
    public override init(frame: CGRect) { super.init(frame: frame); begin() }
    public required init?(coder: NSCoder) { super.init(coder: coder); begin() }
    private func begin() {
        isOpaque = true
        done.isGround = true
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
    open var drawing = PKDrawing() { didSet { done.strokes = drawing.strokes; ear?.canvasViewDrawingDidChange?(self); if before == nil { appears() } } }
    /// What an app lays on it is said to be drawn a little later, and what a finger draws isn't said at all.
    private func appears() {
        if told { return }
        told = true
        DispatchQueue.main.async { [weak self] in guard let self else { return }; told = false; ear?.canvasViewDidFinishRendering?(self) }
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
    @_spi(Modules) public override var isPaper: Bool { true }
    /// Who listens to the screen finds each stroke by its ink and its colour, and then what an app has laid on the paper.
    open override var accessibilityElements: [Any]? {
        get {
            super.accessibilityElements ?? drawing.strokes.map { s in
                let e = UIAccessibilityElement(accessibilityContainer: self)
                (e.isAccessibilityElement, e.accessibilityLabel) = (true, "\(s.ink.inkType.said), \(s.ink.color.accessibilityName)")
                e.accessibilityFrameInContainerSpace = s.renderBounds.applying(CGAffineTransform(scaleX: zoomScale, y: zoomScale))
                return e
            } + subviews.filter { $0 !== done && $0 !== fresh }
        }
        set { super.accessibilityElements = newValue }
    }

    @objc private func draws() {
        switch pen.state {
        case .began: (before, rubbed) = (drawing, false); ear?.canvasViewDidBeginUsingTool?(self); moves()
        case .changed: moves()
        case .ended:
            moves()
            ear?.canvasViewDidEndUsingTool?(self)
            if let t = tool as? PKInkingTool { fresh.strokes = []; keeps(drawing, "Added strokes"); drawing.strokes.append(stroke(t)) }
            else if let t = tool as? PKEraserTool, t.eraserType != .vector { let all = rubs(t); if all.count != drawing.strokes.count || rubbed { keeps(drawing, "Pixel Erase"); drawing.strokes = all } }
            before = nil
        default: fresh.strokes = []; if let before, before.strokes.count != drawing.strokes.count { drawing = before } else { done.strokes = drawing.strokes }; if before != nil { ear?.canvasViewDidEndUsingTool?(self) }; before = nil
        }
    }
    /// What was there before can be had back.
    private func keeps(_ was: PKDrawing, _ name: String) {
        undoManager?.registerUndo(withTarget: self) { c in let now = c.drawing; c.keeps(now, name); c.drawing = was }
        undoManager?.setActionName(name)
    }
    private var rubbed = false
    private func stroke(_ t: PKInkingTool) -> PKStroke {
        let from = pen.at.first?.1 ?? 0, z = zoomScale, a = pen.at.first?.0 ?? .zero, b = pen.at.last?.0 ?? .zero
        // A finger has no weight, and what it holds lies across the way that it goes.
        let way: CGFloat = a == b ? -.pi : atan2(b.y - a.y, b.x - a.x) + .pi / 2, wide = t.inkType == .pen ? 2.5 + 0.0983 * t.width : t.width
        return PKStroke(ink: t.ink, path: PKStrokePath(controlPoints: pen.at.map { PKStrokePoint(location: CGPoint(x: $0.0.x / z, y: $0.0.y / z), timeOffset: $0.1 - from, size: CGSize(width: wide, height: wide), opacity: 1, force: 0, azimuth: way, altitude: .pi / 2) }, creationDate: Date()))
    }
    private func moves() {
        if let t = tool as? PKInkingTool { fresh.strokes = [stroke(t)] }
        else if let t = tool as? PKEraserTool, let p = pen.at.last?.0 {
            if t.eraserType != .vector { done.strokes = rubs(t); return }
            let z = zoomScale, at = CGPoint(x: p.x / z, y: p.y / z), all = drawing.strokes.filter { s in
                let at = at.applying(s.transform.inverted())
                return !s.dots.contains { hypot($0.location.x - at.x, $0.location.y - at.y) <= s.ink.inkType.nib($0.size).width + 4 && s.mask?.contains($0.location) ?? true }
            }
            if all.count != drawing.strokes.count { keeps(drawing, "Erase"); drawing.strokes = all }
        }
    }
    /// What is left where an eraser went: each piece is the whole stroke behind a mask of its own.
    private func rubs(_ t: PKEraserTool) -> [PKStroke] {
        let z = zoomScale, way = CGMutablePath(), at = pen.at.map { CGPoint(x: $0.0.x / z, y: $0.0.y / z) }
        guard let first = at.first else { return drawing.strokes }
        way.move(to: first)
        for p in at.dropFirst() where p != way.currentPoint { way.addLine(to: p) }
        let one = way.currentPoint == first && way.boundingBoxOfPath.isEmpty && at.allSatisfy { $0 == first }
        let gone = one ? CGPath(ellipseIn: CGRect(x: first.x - t.reach, y: first.y - t.reach, width: 2 * t.reach, height: 2 * t.reach), transform: nil) : way.copy(strokingWithWidth: 2 * t.reach, lineCap: .round, lineJoin: .round, miterLimit: 10)
        rubbed = false
        return drawing.strokes.flatMap { s -> [PKStroke] in
            var back = s.transform.inverted()
            guard s.renderBounds.intersects(gone.boundingBoxOfPath), let gone = gone.copy(using: &back) else { return [s] }
            let was = s.mask?.cgPath ?? s.outline, left = was.subtracting(gone)
            if left.boundingBoxOfPath == was.boundingBoxOfPath, was.intersection(gone).isEmpty { return [s] }
            rubbed = true
            return left.componentsSeparated().sorted { $0.boundingBoxOfPath.minX < $1.boundingBoxOfPath.minX }.map { var one = s; one.mask = UIBezierPath(cgPath: $0); return one }
        }
    }

    open func toolPickerSelectedToolDidChange(_ p: PKToolPicker) { tool = p.selectedTool }
    open func toolPickerIsRulerActiveDidChange(_ p: PKToolPicker) { isRulerActive = p.isRulerActive }
}
