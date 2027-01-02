@_exported import UIKit
@_exported import Combine
@_exported import Observation
@_exported import Accessibility
@_spi(Modules) @_exported import CoreTransferable

// The tree an app describes. Each view keeps what it was given, by name; nothing asks for a body yet.

@MainActor @preconcurrency public protocol View {
    associatedtype Body: View
    @ViewBuilder @MainActor @preconcurrency var body: Self.Body { get }
}
extension Never: View { public typealias Body = Never; public var body: Never { fatalError() } }
/// A view that the module draws itself, so it has no body. Apple's own views promise to be one in an extension, so most of them are
/// not of the main actor; those that are say so here.
nonisolated public protocol Basic: View where Body == Never {}
extension Basic { public var body: Never { unready("the body of \(Self.self)") } }

public struct EmptyView: Basic { public nonisolated init() {} }
public struct TupleView<T>: Basic { public var value: T; public nonisolated init(_ value: T) { self.value = value } }
public struct _ConditionalContent<A, B> { public enum Storage { case trueContent(A), falseContent(B) }; public let storage: Storage; @_spi(Modules) public nonisolated init(_ s: Storage) { storage = s } }
extension _ConditionalContent: View where A: View, B: View { public typealias Body = Never; public var body: Never { fatalError() } }
extension Optional: View where Wrapped: View { public typealias Body = Never; public var body: Never { unready("the body of an optional view") } }
public struct AnyView: Basic {
    let own: any View
    public nonisolated init<V: View>(_ view: V) { own = view }
    public nonisolated init<V: View>(erasing view: V) { own = view }
}

@resultBuilder public struct ViewBuilder {
    public static func buildExpression<C: View>(_ c: C) -> C { c }
    public static func buildBlock() -> EmptyView { EmptyView() }
    public static func buildBlock<C: View>(_ c: C) -> C { c }
    public static func buildBlock<each C: View>(_ c: repeat each C) -> TupleView<(repeat each C)> { TupleView((repeat each c)) }
    public static func buildIf<C: View>(_ c: C?) -> C? { c }
    public static func buildEither<A: View, B: View>(first: A) -> _ConditionalContent<A, B> { _ConditionalContent(.trueContent(first)) }
    public static func buildEither<A: View, B: View>(second: B) -> _ConditionalContent<A, B> { _ConditionalContent(.falseContent(second)) }
    public static func buildLimitedAvailability<C: View>(_ c: C) -> AnyView { AnyView(c) }
}

public struct Group<Content> { @_spi(Modules) public let content: Content; @_spi(Modules) public nonisolated init(own: Content) { content = own } }
extension Group: View where Content: View { public typealias Body = Never; public var body: Never { unready("the body of a group") }; public nonisolated init(@ViewBuilder content: () -> Content) { self.content = content() } }

nonisolated public protocol DynamicViewContent: View { associatedtype Data: Collection; var data: Data { get } }
public struct ForEach<Data: RandomAccessCollection, ID: Hashable, Content> {
    public var data: Data
    @_spi(Modules) public let id: (Data.Element) -> ID
    public var content: (Data.Element) -> Content
    let unnamed: Bool
    /// Of whatever a module makes of each: views here, marks in a chart.
    @_spi(Modules) public nonisolated init(data: Data, id: @escaping (Data.Element) -> ID, content: @escaping (Data.Element) -> Content, unnamed: Bool = false) { (self.data, self.id, self.content, self.unnamed) = (data, id, content, unnamed) }
}
extension ForEach: View, DynamicViewContent where Content: View { public typealias Body = Never; public var body: Never { unready("the body of a ForEach") } }
extension ForEach where Content: View {
    // A binding of a list is a list too, of bindings: the two below that take one as what it is go first. All others stand in one
    // line behind them, those for tabs, rows and rotors too: each that goes before these has the whole content looked at once more.
    @_disfavoredOverload public nonisolated init(_ data: Data, @ViewBuilder content: @escaping (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID { self.init(data: data, id: { $0.id }, content: content) }
    @_disfavoredOverload public nonisolated init(_ data: Data, id: KeyPath<Data.Element, ID>, @ViewBuilder content: @escaping (Data.Element) -> Content) { self.init(data: data, id: { $0[keyPath: id] }, content: content) }
    public nonisolated init<C>(_ data: Binding<C>, @ViewBuilder content: @escaping (Binding<C.Element>) -> Content) where Data == LazyMapSequence<C.Indices, (C.Index, ID)>, C: MutableCollection & RandomAccessCollection, C.Element: Identifiable, C.Index: Hashable, ID == C.Element.ID {
        let all = data.wrappedValue
        self.init(data: all.indices.lazy.map { ($0, all[$0].id) }, id: { $0.1 }, content: { at in content(data[at.0]) })
    }
    public nonisolated init<C>(_ data: Binding<C>, id: KeyPath<C.Element, ID>, @ViewBuilder content: @escaping (Binding<C.Element>) -> Content) where Data == LazyMapSequence<C.Indices, (C.Index, ID)>, C: MutableCollection & RandomAccessCollection, C.Index: Hashable {
        let all = data.wrappedValue
        self.init(data: all.indices.lazy.map { ($0, all[$0][keyPath: id]) }, id: { $0.1 }, content: { at in content(data[at.0]) })
    }
}
extension ForEach where Data == Range<Int>, ID == Int, Content: View { public nonisolated init(_ data: Range<Int>, @ViewBuilder content: @escaping (Int) -> Content) { self.init(data: data, id: { $0 }, content: content, unnamed: true) } }

@MainActor @preconcurrency public protocol ViewModifier { associatedtype Body: View; typealias Content = _ViewModifier_Content<Self>; @ViewBuilder @MainActor @preconcurrency func body(content: Self.Content) -> Self.Body }
public struct _ViewModifier_Content<M: ViewModifier>: Basic { let own: AnyView }
extension ViewModifier where Body == Never { public func body(content: Self.Content) -> Never { unready("the body of \(Self.self)") } }
public struct ModifiedContent<Content, Modifier> { public var content: Content, modifier: Modifier; public nonisolated init(content: Content, modifier: Modifier) { (self.content, self.modifier) = (content, modifier) } }
extension ModifiedContent: View where Content: View, Modifier: ViewModifier { public typealias Body = Never; public var body: Never { unready("the body of a modified view") } }
extension ModifiedContent: ViewModifier where Content: ViewModifier, Modifier: ViewModifier { public func body(content: _ViewModifier_Content<Self>) -> Never { unready("the body of two modifiers") } }
extension ModifiedContent: Equatable where Content: Equatable, Modifier: Equatable { public static func == (a: Self, b: Self) -> Bool { a.content == b.content && a.modifier == b.modifier } }
extension ModifiedContent: Animatable where Content: Animatable, Modifier: Animatable {
    public var animatableData: AnimatablePair<Content.AnimatableData, Modifier.AnimatableData> {
        get { AnimatablePair(content.animatableData, modifier.animatableData) }
        set { (content.animatableData, modifier.animatableData) = (newValue.first, newValue.second) }
    }
}
extension ModifiedContent: DynamicViewContent where Content: DynamicViewContent, Modifier: ViewModifier { public var data: Content.Data { content.data } }
extension ViewModifier { public nonisolated func concat<T>(_ m: T) -> ModifiedContent<Self, T> { ModifiedContent(content: self, modifier: m) } }
/// A modifier that is another one, which depends on what is around the view.
@MainActor @preconcurrency public protocol EnvironmentalModifier: ViewModifier where Body == Never { associatedtype ResolvedModifier: ViewModifier; func resolve(in environment: EnvironmentValues) -> ResolvedModifier }
extension EnvironmentalModifier { func apply(_ v: some View, _ e: EnvironmentValues) -> any View { v.modifier(resolve(in: e)) } }
nonisolated public struct EmptyModifier: ViewModifier { public typealias Body = Never; public nonisolated init() {}; public static let identity = EmptyModifier() }

/// A view with one more thing said of it: the modifier's name and what it was given. All of it is in one place, whoever has the view: twenty modifiers of one
/// another would else have what is in the view twenty times, and as often again wherever it goes.
public struct Kept<Content: View>: Basic {
    private final class All: SaidOfView {
        let content: Content, name: String, values: [Any]
        nonisolated init(_ c: Content, _ n: String, _ v: [Any]) { (content, name, values) = (c, n, v) }
        override func same(_ o: SaidOfView) -> Bool { (o as? All).map { $0 === self || $0.name == name && alike(content, $0.content) && alike(values, $0.values) } ?? false }
    }
    private let all: All
    nonisolated init(_ c: Content, _ n: String, _ v: [Any]) { all = All(c, n, v) }
    var content: Content { all.content }
    var name: String { all.name }
    var values: [Any] { all.values }
}
/// What is the same as another one by what is in it
class SaidOfView { nonisolated init() {}; func same(_ o: SaidOfView) -> Bool { self === o } }
extension ModifiedContent where Content: View, Modifier == AccessibilityAttachmentModifier { var kept: Kept<Content> { Kept(content, modifier.name, modifier.values) } }
extension View {
    @_spi(Modules) public nonisolated func kept(_ name: String = #function, _ values: Any...) -> Kept<Self> { Kept(self, name, values) }
    public nonisolated func modifier<M>(_ m: M) -> ModifiedContent<Self, M> { ModifiedContent(content: self, modifier: m) }
}
public struct EquatableView<Content: Equatable & View>: Basic { public var content: Content; public nonisolated init(content: Content) { self.content = content } }
extension View where Self: Equatable { public nonisolated func equatable() -> EquatableView<Self> { EquatableView(content: self) } }

/// For Xcode's canvas: here nothing asks for it.
public protocol PreviewProvider { associatedtype Previews: View; @ViewBuilder @MainActor @preconcurrency static var previews: Previews { get } }
extension View { public nonisolated func previewDisplayName(_ s: String?) -> some View { kept("previewDisplayName", s as Any) } }
