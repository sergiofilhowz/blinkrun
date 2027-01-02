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
    /// How it was said before there was a `sizeThatFits`, and still is by some
    func _overrideSizeThatFits(_ size: inout CGSize, in proposedSize: _ProposedSize, uiView: UIViewType)
}
public struct _ProposedSize: Equatable, Sendable { var width: CGFloat?, height: CGFloat? }
extension UIViewRepresentable { public static func dismantleUIView(_ v: UIViewType, coordinator: Coordinator) {}; public func _overrideSizeThatFits(_ size: inout CGSize, in proposedSize: _ProposedSize, uiView: UIViewType) {}; public func sizeThatFits(_ p: ProposedViewSize, uiView: UIViewType, context: Context) -> CGSize? { nil }; public var body: Never { unready("the body of \(Self.self)") } }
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

public struct UIHostingConfiguration<Content: View, Background: View>: UIContentConfiguration {
    let content: Content, under: Background
    var edges = EdgeInsets(top: 11, leading: 16, bottom: 11, trailing: 16)
    public nonisolated func margins(_ e: Edge.Set = .all, _ n: CGFloat) -> Self { margins(e, EdgeInsets(top: n, leading: n, bottom: n, trailing: n)) }
    public nonisolated func margins(_ e: Edge.Set = .all, _ i: EdgeInsets) -> Self { var c = self; if e.contains(.top) { c.edges.top = i.top }; if e.contains(.leading) { c.edges.leading = i.leading }; if e.contains(.bottom) { c.edges.bottom = i.bottom }; if e.contains(.trailing) { c.edges.trailing = i.trailing }; return c }
    public nonisolated func minSize(width: CGFloat? = nil, height: CGFloat? = nil) -> Self { self }
    public nonisolated func background<B: View>(@ViewBuilder content b: () -> B) -> UIHostingConfiguration<Content, B> { UIHostingConfiguration<Content, B>(content: content, under: b(), edges: edges) }
    public func makeContentView() -> UIView & UIContentView { HostContent(self) }
    public func updated(for state: any UIConfigurationState) -> Self { self }
}
extension UIHostingConfiguration where Background == EmptyView { public nonisolated init(@ViewBuilder content: () -> Content) { (self.content, under) = (content(), EmptyView()) } }

// MARK: The app itself

@MainActor @preconcurrency public protocol Scene { associatedtype Body: Scene; @SceneBuilder @MainActor @preconcurrency var body: Body { get } }
extension Never: Scene {}
nonisolated public protocol BasicScene: Scene where Body == Never {}
extension BasicScene { public var body: Never { unready("the body of \(Self.self)") } }
@resultBuilder public struct SceneBuilder { public static func buildBlock<S: Scene>(_ s: S) -> S { s }; public static func buildExpression<S: Scene>(_ s: S) -> S { s }; public static func buildBlock<A: Scene, B: Scene>(_ a: A, _ b: B) -> KeptScene<A> { KeptScene(own: a) { $0 } } }
/// A scene with something said about it, as what that does to its view. A phone has no menu to put commands in.
public struct KeptScene<S: Scene>: BasicScene { let own: S, over: @MainActor (AnyView) -> any View; public nonisolated init(own: S, _ over: @escaping @MainActor (AnyView) -> any View) { (self.own, self.over) = (own, over) } }
public struct WindowGroup<Content: View>: BasicScene { let content: () -> Content; public nonisolated init(@ViewBuilder content: @escaping () -> Content) { self.content = content }; public nonisolated init(id: String, @ViewBuilder content: @escaping () -> Content) { self.content = content } }
extension Scene {
    public nonisolated func commands<C: Commands>(@CommandsBuilder content: () -> C) -> some Scene { KeptScene(own: self) { $0 } }
    public nonisolated func onChange<V: Equatable>(of v: V, initial: Bool = false, _ f: @escaping (V, V) -> Void) -> some Scene { KeptScene(own: self) { $0.onChange(of: v, initial: initial, f) } }
    public nonisolated func onChange<V: Equatable>(of v: V, initial: Bool = false, _ f: @escaping () -> Void) -> some Scene { KeptScene(own: self) { $0.onChange(of: v, initial: initial, f) } }
    @_disfavoredOverload public nonisolated func onChange<V: Equatable>(of v: V, perform f: @escaping (V) -> Void) -> some Scene { KeptScene(own: self) { $0.onChange(of: v, perform: f) } }
    public nonisolated func defaultAppStorage(_ s: UserDefaults) -> some Scene { KeptScene(own: self) { $0.defaultAppStorage(s) } }
    public nonisolated func environment<V>(_ p: WritableKeyPath<EnvironmentValues, V>, _ v: V) -> some Scene { KeptScene(own: self) { $0.environment(p, v) } }
}
@MainActor @preconcurrency public protocol App { associatedtype Body: Scene; @SceneBuilder @MainActor @preconcurrency var body: Body { get }; init() }
@MainActor @preconcurrency public protocol Commands { associatedtype Body: Commands; @CommandsBuilder @MainActor @preconcurrency var body: Body { get } }
extension Never: Commands {}
nonisolated public protocol BasicCommands: Commands where Body == Never {}
extension BasicCommands { public var body: Never { unready("the body of \(Self.self)") } }
@resultBuilder public struct CommandsBuilder { public static func buildExpression<C: Commands>(_ c: C) -> C { c }; public static func buildBlock() -> EmptyCommands { EmptyCommands() }; public static func buildBlock<C: Commands>(_ c: C) -> C { c }; public static func buildBlock<each C: Commands>(_ c: repeat each C) -> TupleCommands<(repeat each C)> { TupleCommands(value: (repeat each c)) }; public static func buildIf<C: Commands>(_ c: C?) -> MaybeCommands<C> { MaybeCommands(own: c) } }
public struct EmptyCommands: BasicCommands { public nonisolated init() {} }
public struct TupleCommands<T>: BasicCommands { let value: T }
public struct MaybeCommands<C: Commands>: BasicCommands { let own: C? }
public struct CommandGroupPlacement: Sendable { let own: String; public static let appInfo = Self(own: "appInfo"), appSettings = Self(own: "appSettings"), newItem = Self(own: "newItem"), saveItem = Self(own: "saveItem"), undoRedo = Self(own: "undoRedo"), pasteboard = Self(own: "pasteboard"), textEditing = Self(own: "textEditing"), textFormatting = Self(own: "textFormatting"), toolbar = Self(own: "toolbar"), sidebar = Self(own: "sidebar"), windowSize = Self(own: "windowSize"), windowList = Self(own: "windowList"), help = Self(own: "help"), printItem = Self(own: "printItem"), systemServices = Self(own: "systemServices"), appVisibility = Self(own: "appVisibility"), appTermination = Self(own: "appTermination") }
public struct CommandGroup<Content: View>: BasicCommands { let way: String, place: CommandGroupPlacement, content: Content; public nonisolated init(after p: CommandGroupPlacement, @ViewBuilder addition: () -> Content) { (way, place, content) = ("after", p, addition()) }; public nonisolated init(before p: CommandGroupPlacement, @ViewBuilder addition: () -> Content) { (way, place, content) = ("before", p, addition()) }; public nonisolated init(replacing p: CommandGroupPlacement, @ViewBuilder addition: () -> Content) { (way, place, content) = ("replacing", p, addition()) } }
public struct CommandMenu<Content: View>: BasicCommands { let name: Text, content: Content; public nonisolated init(_ k: LocalizedStringKey, @ViewBuilder content: () -> Content) { (name, self.content) = (Text(k), content()) } }
