// Between SwiftUI and UIKit.

public struct UIViewRepresentableContext<R: UIViewRepresentable> { public let coordinator: R.Coordinator; public var transaction = Transaction(), environment = EnvironmentValues(); public func animate(changes: () -> Void, completion: (() -> Void)? = nil) { changes(); completion?() } }
@MainActor @preconcurrency public protocol UIViewRepresentable: View where Body == Never {
    associatedtype UIViewType: UIView
    associatedtype Coordinator = Void
    typealias Context = UIViewRepresentableContext<Self>
    func makeUIView(context: Context) -> UIViewType
    func updateUIView(_ v: UIViewType, context: Context)
    static func dismantleUIView(_ v: UIViewType, coordinator: Coordinator)
    func makeCoordinator() -> Coordinator
    func sizeThatFits(_ p: ProposedViewSize, uiView: UIViewType, context: Context) -> CGSize?
}
extension UIViewRepresentable { public static func dismantleUIView(_ v: UIViewType, coordinator: Coordinator) {}; public func sizeThatFits(_ p: ProposedViewSize, uiView: UIViewType, context: Context) -> CGSize? { nil }; public var body: Never { unready("the body of \(Self.self)") } }
extension UIViewRepresentable where Coordinator == Void { public func makeCoordinator() {} }
public struct UIViewControllerRepresentableContext<R: UIViewControllerRepresentable> { public let coordinator: R.Coordinator; public var transaction = Transaction(), environment = EnvironmentValues() }
@MainActor @preconcurrency public protocol UIViewControllerRepresentable: View where Body == Never {
    associatedtype UIViewControllerType: UIViewController
    associatedtype Coordinator = Void
    typealias Context = UIViewControllerRepresentableContext<Self>
    func makeUIViewController(context: Context) -> UIViewControllerType
    func updateUIViewController(_ c: UIViewControllerType, context: Context)
    static func dismantleUIViewController(_ c: UIViewControllerType, coordinator: Coordinator)
    func makeCoordinator() -> Coordinator
    func sizeThatFits(_ p: ProposedViewSize, uiViewController: UIViewControllerType, context: Context) -> CGSize?
}
extension UIViewControllerRepresentable { public static func dismantleUIViewController(_ c: UIViewControllerType, coordinator: Coordinator) {}; public func sizeThatFits(_ p: ProposedViewSize, uiViewController: UIViewControllerType, context: Context) -> CGSize? { nil }; public var body: Never { unready("the body of \(Self.self)") } }
extension UIViewControllerRepresentable where Coordinator == Void { public func makeCoordinator() {} }

public struct UIGestureRecognizerRepresentableContext<R: UIGestureRecognizerRepresentable> { public let coordinator: R.Coordinator, converter: UIGestureRecognizerRepresentableCoordinateSpaceConverter; public var environment = EnvironmentValues() }
@MainActor @preconcurrency public struct UIGestureRecognizerRepresentableCoordinateSpaceConverter { public var localLocation: CGPoint { unready("where a gesture is in a view") }; public var localTranslation: CGPoint? { unready("where a gesture is in a view") }; public var localVelocity: CGPoint? { unready("where a gesture is in a view") }; public func location(in: some CoordinateSpaceProtocol) -> CGPoint { unready("where a gesture is in a view") }; public func translation(in: some CoordinateSpaceProtocol) -> CGPoint? { unready("where a gesture is in a view") }; public func velocity(in: some CoordinateSpaceProtocol) -> CGPoint? { unready("where a gesture is in a view") } }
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

/// Where a SwiftUI view would be drawn. The first time something needs it laid out, it says that it isn't ready.
final class HostView: UIView {
    var showing: Any.Type = Never.self
    override func layoutSubviews() { unready("showing the SwiftUI view \(showing)") as Void }
    override func sizeThatFits(_ size: CGSize) -> CGSize { unready("the size of the SwiftUI view \(showing)") }
    override var intrinsicContentSize: CGSize { unready("the size of the SwiftUI view \(showing)") }
}
public struct UIHostingControllerSizingOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let preferredContentSize = Self(rawValue: 1), intrinsicContentSize = Self(rawValue: 2) }
@MainActor open class UIHostingController<Content: View>: UIViewController {
    public var rootView: Content { didSet { viewIfLoaded?.setNeedsLayout() } }
    public init(rootView: Content) { self.rootView = rootView; super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { unready("a controller out of a nib") }
    open override func loadView() { let v = HostView(frame: UIScreen.main.bounds); v.showing = Content.self; v.backgroundColor = .systemBackground; view = v }
    open func sizeThatFits(in size: CGSize) -> CGSize { unready("the size of the SwiftUI view \(Content.self)") }
    public var sizingOptions: UIHostingControllerSizingOptions = [], safeAreaRegions = SafeAreaRegions.all
}
public struct UIHostingConfiguration<Content: View, Background: View>: UIContentConfiguration {
    let content: Content, under: Background
    public nonisolated func margins(_ e: Edge.Set = .all, _ n: CGFloat) -> Self { self }
    public nonisolated func margins(_ e: Edge.Set = .all, _ i: EdgeInsets) -> Self { self }
    public nonisolated func minSize(width: CGFloat? = nil, height: CGFloat? = nil) -> Self { self }
    public nonisolated func background<B: View>(@ViewBuilder content b: () -> B) -> UIHostingConfiguration<Content, B> { UIHostingConfiguration<Content, B>(content: content, under: b()) }
    public func makeContentView() -> UIView & UIContentView { HostContent(self) }
    public func updated(for state: any UIConfigurationState) -> Self { self }
}
extension UIHostingConfiguration where Background == EmptyView { public nonisolated init(@ViewBuilder content: () -> Content) { (self.content, under) = (content(), EmptyView()) } }
final class HostContent: UIView, UIContentView {
    var configuration: any UIContentConfiguration
    init(_ c: any UIContentConfiguration) { configuration = c; super.init(frame: .zero) }
    required init?(coder: NSCoder) { unready() }
    override func layoutSubviews() { unready("showing a SwiftUI view in a cell") as Void }
    override func sizeThatFits(_ size: CGSize) -> CGSize { unready("the size of a SwiftUI view in a cell") }
    override func systemLayoutSizeFitting(_ size: CGSize, withHorizontalFittingPriority: UILayoutPriority, verticalFittingPriority: UILayoutPriority) -> CGSize { unready("the size of a SwiftUI view in a cell") }
}

// MARK: The app itself

@MainActor @preconcurrency public protocol Scene { associatedtype Body: Scene; @SceneBuilder @MainActor @preconcurrency var body: Body { get } }
extension Never: Scene {}
public protocol BasicScene: Scene where Body == Never {}
extension BasicScene { public var body: Never { unready("the body of \(Self.self)") } }
@resultBuilder public struct SceneBuilder { public static func buildBlock<S: Scene>(_ s: S) -> S { s }; public static func buildExpression<S: Scene>(_ s: S) -> S { s }; public static func buildBlock<A: Scene, B: Scene>(_ a: A, _ b: B) -> KeptScene<A> { KeptScene(own: a, name: "and", values: [b]) } }
public struct KeptScene<S: Scene>: BasicScene { let own: S, name: String, values: [Any] }
public struct WindowGroup<Content: View>: BasicScene { let content: () -> Content; public nonisolated init(@ViewBuilder content: @escaping () -> Content) { self.content = content }; public nonisolated init(id: String, @ViewBuilder content: @escaping () -> Content) { self.content = content } }
extension Scene {
    public nonisolated func commands<C: Commands>(@CommandsBuilder content: () -> C) -> some Scene { KeptScene(own: self, name: "commands", values: [content()]) }
    public nonisolated func onChange<V: Equatable>(of v: V, initial: Bool = false, _ f: @escaping (V, V) -> Void) -> some Scene { KeptScene(own: self, name: "onChange", values: [v, f]) }
    public nonisolated func onChange<V: Equatable>(of v: V, initial: Bool = false, _ f: @escaping () -> Void) -> some Scene { KeptScene(own: self, name: "onChange", values: [v, f]) }
    public nonisolated func environment<V>(_ p: WritableKeyPath<EnvironmentValues, V>, _ v: V) -> some Scene { KeptScene(own: self, name: "environment", values: [p, v]) }
}
@MainActor @preconcurrency public protocol App { associatedtype Body: Scene; @SceneBuilder @MainActor @preconcurrency var body: Body { get }; init() }
extension App { public static func main() { unready("starting an app") as Void } }
@MainActor @preconcurrency public protocol Commands { associatedtype Body: Commands; @CommandsBuilder @MainActor @preconcurrency var body: Body { get } }
extension Never: Commands {}
public protocol BasicCommands: Commands where Body == Never {}
extension BasicCommands { public var body: Never { unready("the body of \(Self.self)") } }
@resultBuilder public struct CommandsBuilder { public static func buildExpression<C: Commands>(_ c: C) -> C { c }; public static func buildBlock() -> EmptyCommands { EmptyCommands() }; public static func buildBlock<C: Commands>(_ c: C) -> C { c }; public static func buildBlock<each C: Commands>(_ c: repeat each C) -> TupleCommands<(repeat each C)> { TupleCommands(value: (repeat each c)) }; public static func buildIf<C: Commands>(_ c: C?) -> MaybeCommands<C> { MaybeCommands(own: c) } }
public struct EmptyCommands: BasicCommands { public nonisolated init() {} }
public struct TupleCommands<T>: BasicCommands { let value: T }
public struct MaybeCommands<C: Commands>: BasicCommands { let own: C? }
public struct CommandGroupPlacement: Sendable { let own: String; public static let appInfo = Self(own: "appInfo"), appSettings = Self(own: "appSettings"), newItem = Self(own: "newItem"), saveItem = Self(own: "saveItem"), undoRedo = Self(own: "undoRedo"), pasteboard = Self(own: "pasteboard"), textEditing = Self(own: "textEditing"), textFormatting = Self(own: "textFormatting"), toolbar = Self(own: "toolbar"), sidebar = Self(own: "sidebar"), windowSize = Self(own: "windowSize"), windowList = Self(own: "windowList"), help = Self(own: "help"), printItem = Self(own: "printItem"), systemServices = Self(own: "systemServices"), appVisibility = Self(own: "appVisibility"), appTermination = Self(own: "appTermination") }
public struct CommandGroup<Content: View>: BasicCommands { let way: String, place: CommandGroupPlacement, content: Content; public nonisolated init(after p: CommandGroupPlacement, @ViewBuilder addition: () -> Content) { (way, place, content) = ("after", p, addition()) }; public nonisolated init(before p: CommandGroupPlacement, @ViewBuilder addition: () -> Content) { (way, place, content) = ("before", p, addition()) }; public nonisolated init(replacing p: CommandGroupPlacement, @ViewBuilder addition: () -> Content) { (way, place, content) = ("replacing", p, addition()) } }
public struct CommandMenu<Content: View>: BasicCommands { let name: Text, content: Content; public nonisolated init(_ k: LocalizedStringKey, @ViewBuilder content: () -> Content) { (name, self.content) = (Text(k), content()) } }
