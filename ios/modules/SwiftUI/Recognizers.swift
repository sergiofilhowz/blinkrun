@_spi(Modules) import UIKit

// Recognizers of UIKit's on a view of SwiftUI's. They sit on the UIView that the view is drawn on, and hear only of fingers that land on the view.

/// What stays of one while its view is made again.
@MainActor final class RecognizerSeat {
    weak var node: Node?
    var own: UIGestureRecognizer?, coordinator: Any?, slots: [AnyObject?] = [], stamp: Int?
    private var box: Box? { node?.boxes.first }
    private var canvas: UIView? { box?.canvas?.view }
    func sits() {
        guard let own else { return }
        for b in node?.boxes ?? [] { b.isListened = true }
        if let canvas, own.view !== canvas { canvas.addGestureRecognizer(own) }
        own.takes = { [weak self] touch in self?.has(touch) == true }
    }
    private func has(_ touch: UITouch) -> Bool {
        guard let box, let canvas, node?.env.isEnabled == true else { return false }
        let top = sequence(first: box, next: \.over).prefix { $0.canvas === box.canvas }.reduce(box) { $1 }
        let at = touch.location(in: canvas), boxes = node!.boxes
        if top.hit(at).map({ sequence(first: $0, next: \.over).contains { b in boxes.contains { $0 === b } } }) == true { return true }
        return node?.host?.isNear(at, touch, top, to: boxes) == true
    }
    /// A place on the UIView, as one of these spaces has it.
    private func place(_ p: CGPoint, _ s: CoordinateSpace) -> CGPoint? { box.map { Point(phase: .moved, at: p, start: p, time: .distantPast, began: .distantPast, speed: .zero, box: $0).place(p, s) } }
    func brought(_ p: CGPoint, _ s: CoordinateSpace) -> CGPoint { canvas.flatMap { place($0.convert(p, from: nil), s) } ?? p }
    func location(_ s: CoordinateSpace) -> CGPoint { own.flatMap { place($0.location(in: canvas), s) } ?? .zero }
    /// A way on the UIView, which is longer or shorter in a view that is drawn smaller or larger.
    func way(_ s: CoordinateSpace, _ of: (UIPanGestureRecognizer, UIView) -> CGPoint) -> CGPoint? {
        guard let pan = own as? UIPanGestureRecognizer, let canvas else { return nil }
        let at = pan.location(in: canvas), v = of(pan, canvas)
        guard let a = place(at, s), let b = place(CGPoint(x: at.x + v.x, y: at.y + v.y), s) else { return nil }
        return CGPoint(x: b.x - a.x, y: b.y - a.y)
    }
}
final class Recognizing<R: UIGestureRecognizerRepresentable>: Doing {
    private var value: R
    private var seat: RecognizerSeat?
    nonisolated init(_ v: R) { value = v }
    private func context(_ s: RecognizerSeat) -> R.Context { R.Context(coordinator: s.coordinator as! R.Coordinator, converter: .init(seat: s), environment: s.node?.env ?? EnvironmentValues()) }
    override func began(after old: Doing?) {
        let was = old as? Recognizing<R>
        seat = was?.seat ?? RecognizerSeat()
        // One that is as it was, with the same around it, isn't told again.
        if let was, let node, seat?.stamp == node.env.stamp, alike(was.value, value) { value = was.value; seat?.own?.ear = hears() } else { again() }
    }
    private func hears() -> () -> Void { { [weak self, weak g = seat?.own] in if let g { self?.heard(g) } } }
    override func again() {
        guard let node, let seat else { return }
        (seat.node, seat.stamp) = (node, node.env.stamp)
        var v = value
        node.ask(&v, &seat.slots) { v in
            if seat.own == nil {
                seat.coordinator = v.makeCoordinator(converter: .init(seat: seat))
                seat.own = v.makeUIGestureRecognizer(context: context(seat))
            }
            seat.own!.ear = hears()
            v.updateUIGestureRecognizer(seat.own as! R.UIGestureRecognizerType, context: context(seat))
        }
        value = v
    }
    private func heard(_ g: UIGestureRecognizer) { if let seat { value.handleUIGestureRecognizerAction(g as! R.UIGestureRecognizerType, context: context(seat)) } }
    override func settle(_ host: Host) { seat?.sits() }
    override func ended() { if let g = seat?.own { g.view?.removeGestureRecognizer(g) }; seat = nil }
}
public struct UIGestureRecognizerRepresentableContext<Representable: UIGestureRecognizerRepresentable> { public let coordinator: Representable.Coordinator, converter: UIGestureRecognizerRepresentableCoordinateSpaceConverter; public var environment = EnvironmentValues() }
@MainActor @preconcurrency public struct UIGestureRecognizerRepresentableCoordinateSpaceConverter {
    let seat: RecognizerSeat
    public var localLocation: CGPoint { seat.location(.local) }
    /// Of a pan, like the speed. Others have none.
    public var localTranslation: CGPoint? { translation(in: .local) }
    public var localVelocity: CGPoint? { velocity(in: .local) }
    public func location(in s: some CoordinateSpaceProtocol) -> CGPoint { seat.location(s.coordinateSpace) }
    public func convert(globalPoint p: CGPoint, to s: some CoordinateSpaceProtocol = .local) -> CGPoint { seat.brought(p, s.coordinateSpace) }
    public func translation(in s: some CoordinateSpaceProtocol) -> CGPoint? { seat.way(s.coordinateSpace) { $0.translation(in: $1) } }
    public func velocity(in s: some CoordinateSpaceProtocol) -> CGPoint? { seat.way(s.coordinateSpace) { $0.velocity(in: $1) } }
}
@MainActor @preconcurrency public protocol UIGestureRecognizerRepresentable {
    associatedtype UIGestureRecognizerType: UIGestureRecognizer
    associatedtype Coordinator = Void
    typealias Context = UIGestureRecognizerRepresentableContext<Self>
    typealias CoordinateSpaceConverter = UIGestureRecognizerRepresentableCoordinateSpaceConverter
    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator
    func makeUIGestureRecognizer(context: Context) -> UIGestureRecognizerType
    func updateUIGestureRecognizer(_ g: UIGestureRecognizerType, context: Context)
    func handleUIGestureRecognizerAction(_ g: UIGestureRecognizerType, context: Context)
}
extension UIGestureRecognizerRepresentable { public func updateUIGestureRecognizer(_ g: UIGestureRecognizerType, context: Context) {}; public func handleUIGestureRecognizerAction(_ g: UIGestureRecognizerType, context: Context) {} }
extension UIGestureRecognizerRepresentable where Coordinator == Void { public func makeCoordinator(converter: CoordinateSpaceConverter) {} }
