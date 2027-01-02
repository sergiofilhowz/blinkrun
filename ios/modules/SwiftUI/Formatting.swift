import CoreTransferable
@_spi(Modules) import UIKit
@_spi(Modules) import Foundation

// How an attributed text may look in a view: which attributes it may have, and which values of them.

public protocol AttributedTextFormattingDefinition<Scope> {
    associatedtype Scope: AttributeScope where Scope == Body.Scope
    associatedtype Body: AttributedTextFormattingDefinition
    @AttributedTextFormatting.DefinitionBuilder<Scope> var body: Body { get }
    /// What it does to what a part of the text says of its looks
    func _hold(_ c: inout AttributeContainer)
}
extension AttributedTextFormattingDefinition {
    public typealias ValueConstraint = AttributedTextFormatting.ValueConstraint
    public func constrain(_ c: inout AttributeContainer) { _hold(&c) }
    public func constrain(_ s: inout AttributedString) { for run in s.runs { var c = run.attributes; _hold(&c); s[run.range].setAttributes(c) } }
    public func _hold(_ c: inout AttributeContainer) { body._hold(&c) }
}
extension AttributedTextFormattingDefinition where Body == Self { public var body: Self { self } }

/// Says of one attribute which values it may have. It reads the others as what stands before it in the definition left them.
public protocol AttributedTextValueConstraint: Hashable, Sendable, AttributedTextFormattingDefinition where Body == Self {
    associatedtype AttributeKey: AttributedStringKey where AttributeKey.Value: Sendable
    typealias Attributes = AttributedTextFormatting.AttributeContainerProxy<Scope, AttributeKey>
    func constrain(_ container: inout Attributes)
}
extension AttributedTextValueConstraint {
    public func _hold(_ c: inout AttributeContainer) { var a = Attributes(held: c); constrain(&a); c[AttributeKey.self] = a.held[AttributeKey.self] }
}

public enum AttributedTextFormatting {
    /// The looks of a part of a text, of which one may be changed.
    @dynamicMemberLookup public struct AttributeContainerProxy<Scope: AttributeScope, Attribute: AttributedStringKey> where Attribute.Value: Sendable {
        var held: AttributeContainer
        public subscript(_: Attribute.Type) -> Attribute.Value? { get { held[Attribute.self] } set { held[Attribute.self] = newValue } }
        @_disfavoredOverload public subscript(dynamicMember path: KeyPath<AttributeDynamicLookup, Attribute>) -> Attribute.Value? { get { held[Attribute.self] } set { held[Attribute.self] = newValue } }
        public subscript(dynamicMember path: KeyPath<Scope, Attribute>) -> Attribute.Value? { get { held[Attribute.self] } set { held[Attribute.self] = newValue } }
        public subscript<K: AttributedStringKey>(_: K.Type) -> K.Value? where K.Value: Sendable { held[K.self] }
        @_disfavoredOverload public subscript<K: AttributedStringKey>(dynamicMember path: KeyPath<AttributeDynamicLookup, K>) -> K.Value? where K.Value: Sendable { held[K.self] }
        public subscript<K: AttributedStringKey>(dynamicMember path: KeyPath<Scope, K>) -> K.Value? where K.Value: Sendable { held[K.self] }
        public subscript<S: AttributeScope>(_: S.Type) -> Scoped<S> { get { Scoped(held: held) } set { held = newValue.held } }
        public subscript<S: AttributeScope>(dynamicMember path: KeyPath<Scope, S>) -> Scoped<S> { get { Scoped(held: held) } set { held = newValue.held } }
        public subscript<S: AttributeScope>(dynamicMember path: KeyPath<AttributeScopes, S.Type>) -> Scoped<S> { get { Scoped(held: held) } set { held = newValue.held } }
        /// The same, of the attributes of one scope alone
        @dynamicMemberLookup public struct Scoped<Subscope: AttributeScope> {
            var held: AttributeContainer
            public subscript(dynamicMember path: KeyPath<Subscope, Attribute>) -> Attribute.Value? { get { held[Attribute.self] } set { held[Attribute.self] = newValue } }
            public subscript<K: AttributedStringKey>(dynamicMember path: KeyPath<Subscope, K>) -> K.Value? { held[K.self] }
        }
    }
    /// Says nothing of any value: a text may have all attributes of the scope.
    public struct EmptyDefinition<Scope: AttributeScope>: AttributedTextFormattingDefinition { public typealias Body = Self; public init() {}; public func _hold(_ c: inout AttributeContainer) {} }
    public struct AnyDefinition<Scope: AttributeScope>: AttributedTextFormattingDefinition {
        public typealias Body = Self
        let hold: (inout AttributeContainer) -> Void
        public init<D: AttributedTextFormattingDefinition>(_ d: D) where D.Scope == Scope { hold = d._hold }
        public func _hold(_ c: inout AttributeContainer) { hold(&c) }
    }
    /// Several, one after the other
    public struct TupleDefinition<Scope: AttributeScope, each Definition: AttributedTextFormattingDefinition>: AttributedTextFormattingDefinition {
        public typealias Body = Self
        let all: (repeat each Definition)
        public init(definition: repeat each Definition) { all = (repeat each definition) }
        public func _hold(_ c: inout AttributeContainer) { repeat (each all)._hold(&c) }
    }
    /// One of these values, or else this one
    public struct ValueConstraint<Scope: AttributeScope, AttributeKey: AttributedStringKey>: AttributedTextValueConstraint where AttributeKey.Value: Sendable {
        public typealias Body = Self
        let allowed: Set<AttributeKey.Value?>, usual: AttributeKey.Value?
        public init(for _: AttributeKey.Type, values: Set<AttributeKey.Value?>, default usual: AttributeKey.Value?) { (allowed, self.usual) = (values, usual) }
        public init(for _: KeyPath<Scope, AttributeKey>, values: Set<AttributeKey.Value?>, default usual: AttributeKey.Value?) { (allowed, self.usual) = (values, usual) }
        public func constrain(_ c: inout Attributes) { if !allowed.contains(c[AttributeKey.self]) { c[AttributeKey.self] = usual } }
    }
    @resultBuilder public struct DefinitionBuilder<Scope> {
        public static func buildExpression<D: AttributedTextFormattingDefinition>(_ d: D) -> D where D.Scope == Scope { d }
        public static func buildBlock<S: AttributeScope>() -> EmptyDefinition<S> { EmptyDefinition() }
        public static func buildBlock<D: AttributedTextFormattingDefinition>(_ d: D) -> D { d }
        public static func buildBlock<F: AttributedTextFormattingDefinition, each D: AttributedTextFormattingDefinition>(_ first: F, _ rest: repeat each D) -> TupleDefinition<F.Scope, F, repeat each D> { TupleDefinition(definition: first, repeat each rest) }
        public static func buildIf<D: AttributedTextFormattingDefinition>(_ d: D?) -> D? where D.Scope == Scope { d }
        public static func buildEither<T: AttributedTextFormattingDefinition, F: AttributedTextFormattingDefinition>(first: T) -> _ConditionalContent<T, F> where T.Scope == Scope, T.Scope == F.Scope { _ConditionalContent(.trueContent(first)) }
        public static func buildEither<T: AttributedTextFormattingDefinition, F: AttributedTextFormattingDefinition>(second: F) -> _ConditionalContent<T, F> where T.Scope == Scope, T.Scope == F.Scope { _ConditionalContent(.falseContent(second)) }
        public static func buildLimitedAvailability<D: AttributedTextFormattingDefinition>(_ d: D) -> AnyDefinition<Scope> where D.Scope == Scope { AnyDefinition(d) }
    }
    /// An attributed text on its way to another app, as RTF.
    public struct Transferable: CoreTransferable.Transferable {
        let words: Data
        init(words: Data) { self.words = words }
        public init(text: AttributedString, in e: EnvironmentValues) {
            let s = MainActor.assumeIsolated { Text(text).attributed(e) }
            words = (try? s.data(from: NSRange(location: 0, length: s.length), documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])) ?? Data()
        }
        public static var transferRepresentation: some TransferRepresentation { DataRepresentation(contentType: .rtf) { $0.words } importing: { Self(words: $0) } }
    }
}
extension Optional: AttributedTextFormattingDefinition where Wrapped: AttributedTextFormattingDefinition {
    public typealias Scope = Wrapped.Scope
    public typealias Body = Self
    public func _hold(_ c: inout AttributeContainer) { self?._hold(&c) }
}
extension _ConditionalContent: AttributedTextFormattingDefinition where A: AttributedTextFormattingDefinition, B: AttributedTextFormattingDefinition, A.Scope == B.Scope {
    public typealias Scope = A.Scope
    public typealias Body = Self
    public func _hold(_ c: inout AttributeContainer) { switch storage { case .trueContent(let a): a._hold(&c); case .falseContent(let b): b._hold(&c) } }
}
/// What views around a text say of its looks
struct Bounds {
    let hold: (inout AttributeContainer) -> Void
    init<D: AttributedTextFormattingDefinition>(_ d: D) { hold = { c in c = c.within(D.Scope.self); d._hold(&c) } }
}
extension View {
    public nonisolated func attributedTextFormattingDefinition<D: AttributedTextFormattingDefinition>(_ d: D) -> some View { kept("attributedTextFormattingDefinition", Bounds(d)) }
    /// Any value of what is in this scope, and nothing else.
    public nonisolated func attributedTextFormattingDefinition<S: AttributeScope>(_ scope: S.Type) -> some View { attributedTextFormattingDefinition(AttributedTextFormatting.EmptyDefinition<S>()) }
    public nonisolated func attributedTextFormattingDefinition<S: AttributeScope>(_ path: KeyPath<AttributeScopes, S.Type>) -> some View { attributedTextFormattingDefinition(AttributedTextFormatting.EmptyDefinition<S>()) }
}
extension AttributedString {
    /// With each part as it may look.
    func held(by b: Bounds) -> Self {
        var s = self
        for run in runs { var c = run.attributes; b.hold(&c); s[run.range].setAttributes(c) }
        return s
    }
    public init(transferable t: AttributedTextFormatting.Transferable, in e: EnvironmentValues) throws {
        let s = try NSAttributedString(data: t.words, options: [.documentType: NSAttributedString.DocumentType.rtf], documentAttributes: nil)
        self.init()
        s.enumerateAttributes(in: NSRange(location: 0, length: s.length)) { a, r, _ in
            var c = AttributeContainer()
            if let f = a[.font] as? UIFont { c.font = Font(f) }
            if let k = a[.foregroundColor] as? UIColor { c.foregroundColor = Color(k) }
            if let k = a[.backgroundColor] as? UIColor { c.backgroundColor = Color(k) }
            if let n = a[.underlineStyle] as? Int { c.underlineStyle = Text.LineStyle(nsUnderlineStyle: NSUnderlineStyle(rawValue: n), color: a[.underlineColor] as? UIColor) }
            if let n = a[.strikethroughStyle] as? Int { c.strikethroughStyle = Text.LineStyle(nsUnderlineStyle: NSUnderlineStyle(rawValue: n), color: a[.strikethroughColor] as? UIColor) }
            if let k = a[.kern] as? CGFloat, k != 0 { c.kern = k }
            if let k = a[.baselineOffset] as? CGFloat, k != 0 { c.baselineOffset = k }
            if let l = a[.link] as? URL { c.link = l }
            if let b: Bounds = e.told("attributedTextFormattingDefinition") { b.hold(&c) }
            self += AttributedString((s.string as NSString).substring(with: r), attributes: c)
        }
    }
}
