import Foundation

// Text with looks: what the words of a message mean, and the few marks of Markdown that a sentence uses.

public struct InlinePresentationIntent: OptionSet, Hashable, Codable, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let emphasized = Self(rawValue: 1), stronglyEmphasized = Self(rawValue: 2), code = Self(rawValue: 4), strikethrough = Self(rawValue: 32), softBreak = Self(rawValue: 64), lineBreak = Self(rawValue: 128), inlineHTML = Self(rawValue: 256) }
public enum AnnouncementPriority: Int, Hashable, Codable, Sendable { case low, `default`, high }
extension AttributeScopes {
    public struct BlinkrunAttributes: AttributeScope {
        public enum Intent: AttributedStringKey { public typealias Value = InlinePresentationIntent; public static let name = "NSInlinePresentationIntent" }
        public enum Priority: AttributedStringKey { public typealias Value = AnnouncementPriority; public static let name = "UIAccessibilitySpeechAttributeAnnouncementPriority" }
        public let inlinePresentationIntent: Intent, accessibilitySpeechAnnouncementPriority: Priority
    }
}
extension AttributeDynamicLookup { public subscript<T: AttributedStringKey>(dynamicMember path: KeyPath<AttributeScopes.BlinkrunAttributes, T>) -> T { self[T.self] } }

extension Range where Bound == AttributedString.Index {
    public init?(_ r: NSRange, in s: AttributedString) {
        let units = s.utf16
        guard r.location != NSNotFound, let a = units.index(units.startIndex, offsetBy: r.location, limitedBy: units.endIndex), let b = units.index(a, offsetBy: r.length, limitedBy: units.endIndex) else { return nil }
        self = a..<b
    }
}
extension AttributedString {
    /// `**strong**`, `*soft*`, `` `code` ``, `~~gone~~` and `[words](address)`. What has no end stays as it is written.
    public init(markdown s: String) throws {
        self.init()
        var rest = s[...], plain = ""
        func close() { if !plain.isEmpty { self.append(AttributedString(plain)); plain = "" } }
        while let c = rest.first {
            if c == "\\", let next = rest.dropFirst().first, next.isPunctuation || next.isSymbol { plain.append(next); rest = rest.dropFirst(2); continue }
            let marks: [(String, InlinePresentationIntent)] = [("**", .stronglyEmphasized), ("__", .stronglyEmphasized), ("~~", .strikethrough), ("*", .emphasized), ("_", .emphasized), ("`", .code)]
            if let (mark, intent) = marks.first(where: { rest.hasPrefix($0.0) }), let end = rest.dropFirst(mark.count).range(of: mark), end.lowerBound > rest.index(rest.startIndex, offsetBy: mark.count), mark != "_" || plain.last?.isLetter != true {
                close()
                let words = String(rest[rest.index(rest.startIndex, offsetBy: mark.count)..<end.lowerBound])
                var inner = intent == .code ? AttributedString(words) : try AttributedString(markdown: words)
                for run in Array(inner.runs) { inner[run.range].inlinePresentationIntent = (run.inlinePresentationIntent ?? []).union(intent) }
                self.append(inner)
                rest = rest[end.upperBound...]
            } else if c == "[", let middle = rest.range(of: "]("), let end = rest[middle.upperBound...].firstIndex(of: ")") {
                close()
                var inner = try AttributedString(markdown: String(rest[rest.index(after: rest.startIndex)..<middle.lowerBound]))
                inner.link = URL(string: String(rest[middle.upperBound..<end]))
                self.append(inner)
                rest = rest[rest.index(after: end)...]
            } else { plain.append(c); rest = rest.dropFirst() }
        }
        close()
    }
}

extension NSMutableAttributedString {
    /// Linux's own ends the process where the range has a value of the name already and neither is of Core Foundation's types;
    /// its `addAttributes` does not. An object goes here before it goes there, as this asks for more.
    public func addAttribute(_ name: NSAttributedString.Key, value: NSObject, range: NSRange) { addAttributes([name: value], range: range) }
}
