import Foundation
@_spi(Modules) import UIKit

// What is chosen in an attributed text, and the editor that writes one.

public struct AttributedTextSelection: Equatable, Hashable, Sendable {
    public enum Indices: Equatable, Hashable, Sendable {
        case insertionPoint(AttributedString.Index), ranges(RangeSet<AttributedString.Index>)
        public func hash(into h: inout Hasher) { switch self { case .insertionPoint(let i): h.combine(i); case .ranges(let r): for r in r.ranges { h.combine(r) } } }
    }
    /// Without any it is where a text begins. What is written at a place may have looks of its own.
    enum Own: Equatable, Hashable, Sendable { case nowhere, at(AttributedString.Index, AttributeContainer?), parts([Range<AttributedString.Index>]) }
    var own: Own
    public init() { own = .nowhere }
    public init(insertionPoint i: AttributedString.Index, typingAttributes: AttributeContainer? = nil) { own = .at(i, typingAttributes) }
    public init(range r: Range<AttributedString.Index>) { own = r.isEmpty ? .at(r.lowerBound, nil) : .parts([r]) }
    public init(ranges: RangeSet<AttributedString.Index>) { own = ranges.isEmpty ? .nowhere : .parts(Array(ranges.ranges)) }
    public func affinity(in text: AttributedString) -> TextSelectionAffinity { .automatic }
    public func indices(in text: AttributedString) -> Indices {
        func inside(_ i: AttributedString.Index) -> AttributedString.Index { min(max(i, text.startIndex), text.endIndex) }
        switch own {
        case .nowhere: return .insertionPoint(text.startIndex)
        case .at(let i, _): return .insertionPoint(inside(i))
        case .parts(let all):
            let r = RangeSet(all.map { inside($0.lowerBound)..<inside($0.upperBound) })
            return r.isEmpty ? .insertionPoint(inside(all[0].lowerBound)) : .ranges(r)
        }
    }
    /// How what is typed now would look: as what is before it, or as what it replaces begins.
    public func typingAttributes(in text: AttributedString) -> AttributeContainer {
        if case .at(_, let said?) = own { return said }
        let at: AttributedString.Index = switch indices(in: text) { case .insertionPoint(let i): i > text.startIndex ? text.index(beforeCharacter: i) : i; case .ranges(let r): r.ranges.first!.lowerBound }
        return at < text.endIndex ? text.runs[at].attributes : AttributeContainer()
    }
    /// All looks that are in it
    public func attributes(in text: AttributedString) -> Attributes<AttributedString> {
        guard case .ranges(let r) = indices(in: text) else { return Attributes(all: [typingAttributes(in: text)]) }
        return Attributes(all: r.ranges.flatMap { text[$0].runs.map(\.attributes) })
    }
    public struct Attributes<Text>: Sequence, Sendable {
        let all: [AttributeContainer]
        public func makeIterator() -> IndexingIterator<[AttributeContainer]> { all.makeIterator() }
        public subscript<K: AttributedStringKey>(_: KeyPath<AttributeDynamicLookup, K>) -> [K.Value?] { all.map { $0[K.self] } }
        public subscript<K: AttributedStringKey>(_: K.Type) -> [K.Value?] { all.map { $0[K.self] } }
    }
    /// As ranges that a text can follow, and back
    fileprivate func ranges(in text: AttributedString) -> [Range<AttributedString.Index>] { switch indices(in: text) { case .insertionPoint(let i): [i..<i]; case .ranges(let r): Array(r.ranges) } }
    fileprivate func moved(_ r: [Range<AttributedString.Index>]) -> Self {
        if case .at(_, let said) = own, let p = r.first { return Self(insertionPoint: p.lowerBound, typingAttributes: said) }
        let left = r.filter { !$0.isEmpty }
        return left.isEmpty ? r.first.map { Self(insertionPoint: $0.lowerBound) } ?? Self() : Self(ranges: RangeSet(left))
    }
}

extension AttributedString {
    /// The chosen part of it, or parts: where nothing is chosen there is nothing in it.
    public subscript(_ s: AttributedTextSelection) -> DiscontiguousAttributedSubstring {
        get { self[s.parts(in: self)] }
        set { self[s.parts(in: self)] = newValue }
    }
    /// Changes it while the selection stays at the same words. Where another text takes its place, that is at its end.
    public mutating func transform<E: Error>(updating s: inout AttributedTextSelection, body: (inout AttributedString) throws(E) -> Void) throws(E) {
        let now = try transform(updating: s.ranges(in: self), body: body)
        s = now.map { s.moved($0) } ?? AttributedTextSelection(insertionPoint: endIndex)
    }
    /// Changes the looks of what is chosen, or of what will be written there.
    public mutating func transformAttributes<E: Error>(in s: inout AttributedTextSelection, body: (inout AttributeContainer) throws(E) -> Void) throws(E) {
        switch s.indices(in: self) {
        case .insertionPoint(let i):
            var look = s.typingAttributes(in: self)
            try body(&look)
            s = AttributedTextSelection(insertionPoint: i, typingAttributes: look)
        case .ranges(let all):
            for r in all.ranges { for run in Array(self[r].runs) { var look = run.attributes; try body(&look); self[run.range].setAttributes(look) } }
        }
    }
    public mutating func replaceSelection(_ s: inout AttributedTextSelection, withCharacters c: some Collection<Character>) { replaceSelection(&s, with: AttributedString(String(c), attributes: s.typingAttributes(in: self))) }
    public mutating func replaceSelection(_ s: inout AttributedTextSelection, with new: some AttributedStringProtocol) {
        let all = s.ranges(in: self), first = all[0]
        for r in all.dropFirst().reversed() { removeSubrange(r) }
        replaceSubrange(first, with: new)
        s = AttributedTextSelection(insertionPoint: index(first.lowerBound, offsetByUnicodeScalars: new.unicodeScalars.count))
    }
}
extension AttributedTextSelection { fileprivate func parts(in text: AttributedString) -> RangeSet<AttributedString.Index> { if case .ranges(let r) = indices(in: text) { r } else { RangeSet() } } }

extension TextEditor {
    /// One that keeps how each part of it looks. What is typed looks as what is before it.
    public nonisolated init(text: Binding<AttributedString>, selection: Binding<AttributedTextSelection>? = nil) { self.init(rich: RichWords(text: text, selection: selection)) }
}
/// A text with looks that an editor writes, and where in it one is
struct RichWords: Sendable {
    let text: Binding<AttributedString>, selection: Binding<AttributedTextSelection>?
    /// What the editor has to choose so that it says the same
    @MainActor static func range(_ s: AttributedTextSelection, in text: AttributedString) -> NSRange {
        let all = s.ranges(in: text)
        return NSRange(all[0].lowerBound..<all[all.count - 1].upperBound, in: text)
    }
    /// The same text once the words are others: what is the same at both ends keeps its looks.
    @MainActor static func written(_ new: String, in old: AttributedString, _ look: AttributeContainer) -> AttributedString {
        let was = old.characters, now = Array(new)
        var a = was.startIndex, i = 0
        while a < was.endIndex, i < now.count, was[a] == now[i] { a = was.index(after: a); i += 1 }
        var z = was.endIndex, j = now.count
        while z > a, j > i { let y = was.index(before: z); guard was[y] == now[j - 1] else { break }; z = y; j -= 1 }
        var out = old
        out.replaceSubrange(a..<z, with: AttributedString(String(now[i..<j]), attributes: look))
        return out
    }
}
