@_spi(Modules) import UIKit

// What other modules of ours ask of this one, beyond what an app may.

/// How large a view is that is in no tree yet, as it would be where these are the values around it.
@_spi(Modules) @MainActor public func _measured(_ v: some View, _ e: EnvironmentValues, _ p: ProposedViewSize = .unspecified) -> CGSize {
    if let t = v as? Text { var c = GraphicsContext(); c.environment = e; return c.resolve(t).measure(in: CGSize(width: p.width ?? .infinity, height: p.height ?? .infinity)) }
    let h = HostView(frame: .zero)
    h.host.still = true
    h.host.more = { $0 = e }
    h.host.show(v)
    defer { h.host.end() }
    return h.host.size(p)
}

/// How far a view without words stays over another one.
@_spi(Modules) @MainActor public func _room(over v: some View, _ e: EnvironmentValues) -> CGFloat {
    let h = HostView(frame: .zero)
    h.host.still = true
    h.host.more = { $0 = e }
    h.host.show(v)
    defer { h.host.end() }
    return ViewSpacing().distance(to: h.host.rims, along: .vertical)
}

/// A part of a picture that is heard by itself: a bar of a chart, a pin of a map.
@_spi(Modules) public struct SpokenPart {
    /// Where it is in the view, and what a test is told of it beyond what somebody who listens hears.
    public var at: CGRect, label: String?, value: String?, name: String?, traits: UIAccessibilityTraits, act: (() -> Void)?
    public init(at: CGRect, label: String?, value: String? = nil, name: String? = nil, traits: UIAccessibilityTraits = [], act: (() -> Void)? = nil) { (self.at, self.label, self.value, self.name, self.traits, self.act) = (at, label, value, name, traits, act) }
}
extension View {
    /// What is heard of a view that draws all of its parts by itself. Nobody is asked before somebody listens.
    /// `whole`: they are in a group that is as large as the view, and not as they take together.
    @_spi(Modules) public nonisolated func speaks(whole: Bool = false, _ parts: @escaping @MainActor () -> [SpokenPart]) -> some View { kept("speaks", parts, whole) }
}
extension Marked {
    func parts() -> [NSObject] {
        let all = (values[0] as! @MainActor () -> [SpokenPart])()
        return all.map { one in
            let v = Voiced(self)
            (v.accessibilityLabel, v.accessibilityValue, v.accessibilityIdentifier, v.accessibilityTraits, v.act) = (one.label, one.value, one.name, one.traits, one.act)
            v.more = AskedPart(frame: seen(one.at.offsetBy(dx: frame.minX, dy: frame.minY)))
            v.place = one.at
            return v
        }
    }
}
extension GeometryProxy {
    /// A rectangle of it, as another view can ask for it.
    @_spi(Modules) public func _anchor(_ r: CGRect) -> Anchor<CGRect> { let own = own; return Anchor(source: .rect(r), spot: own, at: MainActor.assumeIsolated { own.box?.frame(in: .global) } ?? r) }
}
extension Text { @_spi(Modules) @MainActor public func _said(_ e: EnvironmentValues) -> String { attributed(e).string } }
/// A view of UIKit that shows one of ours, with these values around it: what stands on a map.
@_spi(Modules) @MainActor public func _hosts(_ v: some View, _ e: EnvironmentValues, in old: UIView? = nil) -> UIView {
    let h = old as? HostView ?? HostView(frame: .zero)
    h.isOpaque = false
    h.host.regions = []
    h.host.more = { $0 = e }
    h.host.show(v)
    return h
}
/// A shape in a picture of UIKit's, as a style looks here: filled, or along its line.
@_spi(Modules) @MainActor public func _inks(_ p: CGPath, _ s: any ShapeStyle, _ line: StrokeStyle?, _ e: EnvironmentValues, in c: CGContext) {
    let list = DisplayList(), pen = Pen(list: list, scale: e.displayScale), d = e.dye(s), room = p.boundingBoxOfPath
    if let line { pen.stroke(.path(p), in: room, d, line, e) } else { pen.fill(.path(p), in: room, d, e, rule: .evenOdd) }
    c.add(.list(list))
}
/// What a label says and shows, for who draws it in its own way.
@_spi(Modules) @MainActor public func _label(_ v: some View) -> (title: Text?, image: Image?) { if let t = v as? Text { return (t, nil) }; if let l = v as? Label<Text, Image> { return (l.title, l.icon) }; return (nil, v as? Image) }
@_spi(Modules) extension Image { @MainActor public func _picture(_ e: EnvironmentValues) -> UIImage? { uiKit(e) } }
