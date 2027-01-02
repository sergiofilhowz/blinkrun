@_spi(Modules) import Foundation
import SwiftUI
import UIKit

// A hint in the middle of a screen, or in a bubble that points at something.

public struct TipViewStyleConfiguration {
    public let tip: any Tip
    public var title: Text? { tip.title }
    public var message: Text? { tip.message }
    public var image: Image? { tip.image }
    public var actions: [Tips.Action] { Tips.Action.numbered(tip.actions) }
    let perform: (Tips.Action) -> Void
}
@MainActor @preconcurrency public protocol TipViewStyle { associatedtype Body: View; typealias Configuration = TipViewStyleConfiguration; @ViewBuilder @MainActor func makeBody(configuration: Configuration) -> Body }
public struct MiniTipViewStyle: TipViewStyle {
    public nonisolated init() {}
    public func makeBody(configuration c: Configuration) -> some View { Usual(c: c) }
}
extension TipViewStyle where Self == MiniTipViewStyle { public nonisolated static var miniTip: MiniTipViewStyle { MiniTipViewStyle() } }
private struct StyleKey: EnvironmentKey { nonisolated(unsafe) static let defaultValue: any TipViewStyle = MiniTipViewStyle() }
private struct BackKey: EnvironmentKey { static let defaultValue: AnyShapeStyle? = nil }
private struct CornerKey: EnvironmentKey { static let defaultValue: CGFloat = 13 }
private struct ImageKey: EnvironmentKey { static let defaultValue: CGSize? = nil }
private struct InkKey: EnvironmentKey { static let defaultValue: AnyShapeStyle? = nil }
extension EnvironmentValues {
    fileprivate var tipStyle: any TipViewStyle { get { self[StyleKey.self] } set { self[StyleKey.self] = newValue } }
    fileprivate var tipBack: AnyShapeStyle? { get { self[BackKey.self] } set { self[BackKey.self] = newValue } }
    fileprivate var tipCorner: CGFloat { get { self[CornerKey.self] } set { self[CornerKey.self] = newValue } }
    fileprivate var tipImage: CGSize? { get { self[ImageKey.self] } set { self[ImageKey.self] = newValue } }
    fileprivate var tipInk: AnyShapeStyle? { get { self[InkKey.self] } set { self[InkKey.self] = newValue } }
}
extension View {
    public nonisolated func tipViewStyle(_ s: some TipViewStyle) -> some View { environment(\.tipStyle, s) }
    public nonisolated func tipBackground(_ s: some ShapeStyle) -> some View { environment(\.tipBack, AnyShapeStyle(s)) }
    public nonisolated func tipCornerRadius(_ r: Double, antialiased: Bool = true) -> some View { environment(\.tipCorner, r) }
    public nonisolated func tipImageSize(_ s: CGSize) -> some View { environment(\.tipImage, s) }
    public nonisolated func tipImageStyle(_ s: some ShapeStyle) -> some View { environment(\.tipInk, AnyShapeStyle(s)) }
    public nonisolated func tipImageStyle(_ a: some ShapeStyle, _ b: some ShapeStyle) -> some View { environment(\.tipInk, AnyShapeStyle(a)) }
    public nonisolated func popoverTip(_ tip: (any Tip)?, arrowEdge: Edge? = nil, action: @escaping (Tips.Action) -> Void = { _ in }) -> some View { modifier(Bubble(tip: tip, shown: nil, edge: arrowEdge, action: action)) }
    public nonisolated func popoverTip(_ tip: (any Tip)?, isPresented: Binding<Bool>? = nil, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds), arrowEdge: Edge? = nil, arrowEdges: Edge.Set? = nil, action: @escaping (Tips.Action) -> Void = { _ in }) -> some View { modifier(Bubble(tip: tip, shown: isPresented, edge: arrowEdge, action: action)) }
}
/// A picture, the words beside it, a cross in the corner, and under a line what can be done about it.
private struct Usual: View {
    let c: TipViewStyleConfiguration
    @Environment(\.tipImage) private var size
    @Environment(\.tipInk) private var ink
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if let i = c.image { i.resizable().aspectRatio(contentMode: .fit).frame(width: size?.width ?? 36, height: size?.height ?? 36).foregroundStyle(ink ?? AnyShapeStyle(.tint)).accessibilityHidden(true) }
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) { if let t = c.title { t.font(.headline) }; if let m = c.message { m.font(.subheadline).foregroundStyle(.secondary) } }.frame(maxWidth: .infinity, alignment: .leading)
                    Button { c.tip.invalidate(reason: .tipClosed) } label: { Image(systemName: "xmark").font(.system(size: 14, weight: .semibold)).foregroundStyle(.secondary) }.buttonStyle(.plain).accessibilityLabel(String(system: "Close"))
                }
                ForEach(c.actions) { a in Divider().padding(.vertical, 8); Button { a.handler(); c.perform(a) } label: { a.label().font(a.index == 0 ? .body.weight(.semibold) : .body).frame(maxWidth: .infinity, alignment: .leading) }.disabled(a.disabled).buttonStyle(.borderless) }
            }
        }.padding(12)
    }
}
private struct Styled: View {
    let tip: any Tip, action: (Tips.Action) -> Void
    @Environment(\.tipStyle) private var style
    private func made(_ s: some TipViewStyle) -> AnyView { AnyView(s.makeBody(configuration: TipViewStyleConfiguration(tip: tip, perform: action))) }
    var body: some View { made(style) }
}
public struct TipView<Content: Tip>: View {
    private let tip: Content?, edge: Edge?, action: (Tips.Action) -> Void, shown: Binding<Bool>?
    public nonisolated init(_ tip: Content, arrowEdge: Edge? = nil, action: @escaping (Tips.Action) -> Void = { _ in }) { (self.tip, edge, self.action, shown) = (tip, arrowEdge, action, nil) }
    public nonisolated init(_ tip: Content?, isPresented: Binding<Bool>? = nil, arrowEdge: Edge? = nil, action: @escaping (Tips.Action) -> Void = { _ in }) { (self.tip, edge, self.action, shown) = (tip, arrowEdge, action, isPresented) }
    @Environment(\.tipBack) private var back
    @Environment(\.tipCorner) private var corner
    public var body: some View {
        if let tip, tip.shouldDisplay {
            VStack(spacing: 0) {
                if edge == .top { Arrow().fill(back ?? AnyShapeStyle(Color(uiColor: .secondarySystemGroupedBackground))).frame(width: 24, height: 11) }
                Styled(tip: tip, action: action).background(back ?? AnyShapeStyle(Color(uiColor: .secondarySystemGroupedBackground)), in: .rect(cornerRadius: corner, style: .continuous))
                if edge == .bottom { Arrow().fill(back ?? AnyShapeStyle(Color(uiColor: .secondarySystemGroupedBackground))).frame(width: 24, height: 11).rotationEffect(.degrees(180)) }
            }
            .onAppear { TipCenter.one.appeared(tip); shown?.wrappedValue = true }.onDisappear { TipCenter.one.went(tip); shown?.wrappedValue = false }
            .accessibilityElement(children: .contain)
        }
    }
}
private struct Arrow: Shape { nonisolated func path(in r: CGRect) -> Path { Path { p in p.move(to: CGPoint(x: r.minX, y: r.maxY)); p.addLine(to: CGPoint(x: r.midX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); p.closeSubpath() } } }
private struct Bubble: ViewModifier {
    let tip: (any Tip)?, shown: Binding<Bool>?, edge: Edge?, action: (Tips.Action) -> Void
    func body(content: Content) -> some View {
        content.popover(isPresented: Binding(get: { tip?.shouldDisplay ?? false }, set: { if !$0 { tip?.invalidate(reason: .tipClosed) } }), arrowEdge: edge ?? .top) {
            if let tip { Styled(tip: tip, action: action).frame(width: 300).onAppear { TipCenter.one.appeared(tip); shown?.wrappedValue = true }.onDisappear { TipCenter.one.went(tip); shown?.wrappedValue = false }.presentationCompactAdaptation(.popover) }
        }
    }
}

// MARK: For views of UIKit

@MainActor private func erased(_ t: any Tip, _ e: Edge?, _ f: @escaping (Tips.Action) -> Void) -> AnyView { func open<T: Tip>(_ t: T) -> AnyView { AnyView(TipView(t, arrowEdge: e, action: f)) }; return open(t) }
@MainActor @preconcurrency open class TipUIView: UIView {
    private let host: UIHostingController<AnyView>
    open var imageSize: CGSize?, imageStyle: (any ShapeStyle)?, cornerRadius: CGFloat = 13, viewStyle: (any TipViewStyle)?
    public init(_ tip: any Tip, arrowEdge: Edge? = nil, actionHandler: @escaping (Tips.Action) -> Void = { _ in }) {
        host = UIHostingController(rootView: erased(tip, arrowEdge, actionHandler))
        host.sizingOptions = .intrinsicContentSize
        super.init(frame: .zero)
        host.view.backgroundColor = .clear
        addSubview(host.view)
        host.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([host.view.topAnchor.constraint(equalTo: topAnchor), host.view.bottomAnchor.constraint(equalTo: bottomAnchor), host.view.leadingAnchor.constraint(equalTo: leadingAnchor), host.view.trailingAnchor.constraint(equalTo: trailingAnchor)])
    }
    public required init?(coder: NSCoder) { unready("a hint out of a nib") }
}
@MainActor @preconcurrency open class TipUIPopoverViewController: UIHostingController<AnyView> {
    private let tip: any Tip
    public init(_ tip: any Tip, sourceItem: any UIPopoverPresentationControllerSourceItem, actionHandler f: @escaping (Tips.Action) -> Void = { _ in }) {
        self.tip = tip
        super.init(rootView: AnyView(Styled(tip: tip, action: f).frame(width: 300)))
        modalPresentationStyle = .popover
        popoverPresentationController?.sourceItem = sourceItem
        sizingOptions = .preferredContentSize
    }
    public required init?(coder: NSCoder) { unready("a hint out of a nib") }
    open override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); TipCenter.one.appeared(tip) }
    open override func viewDidDisappear(_ animated: Bool) { super.viewDidDisappear(animated); TipCenter.one.went(tip) }
}
@MainActor @preconcurrency open class TipUICollectionViewCell: UICollectionViewCell {
    private var held: TipUIView?
    open func configureTip(_ tip: any Tip, arrowEdge: Edge? = nil, actionHandler f: @escaping (Tips.Action) -> Void = { _ in }) { held?.removeFromSuperview(); let v = TipUIView(tip, arrowEdge: arrowEdge, actionHandler: f); v.frame = contentView.bounds; v.autoresizingMask = [.flexibleWidth, .flexibleHeight]; contentView.addSubview(v); held = v }
}
