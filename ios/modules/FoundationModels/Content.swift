@_exported import Foundation
import Synchronization

// What a model is told to make, and what it has made: text, numbers, lists and things with names, which an app's own types are read out of.

public protocol ConvertibleFromGeneratedContent: SendableMetatype { init(_ content: GeneratedContent) throws }
public protocol ConvertibleToGeneratedContent: InstructionsRepresentable, PromptRepresentable { var generatedContent: GeneratedContent { get } }
public protocol Generable: ConvertibleFromGeneratedContent, ConvertibleToGeneratedContent {
    /// The same with only what has been said so far
    associatedtype PartiallyGenerated: ConvertibleFromGeneratedContent = Self
    static var generationSchema: GenerationSchema { get }
}
extension Generable {
    public func asPartiallyGenerated() -> PartiallyGenerated { do { return try PartiallyGenerated(generatedContent) } catch { fatalError("\(Self.self) can't be read out of what it says of itself: \(error)") } }
}
extension ConvertibleToGeneratedContent {
    public var instructionsRepresentation: Instructions { Instructions(_text: generatedContent.jsonString) }
    public var promptRepresentation: Prompt { Prompt(_text: generatedContent.jsonString) }
}
public struct GenerationID: Hashable, Sendable { private let own = UUID(); public init() {} }

public struct GeneratedContent: Equatable, Sendable, CustomDebugStringConvertible {
    public enum Kind: Equatable, Sendable { case null, bool(Bool), number(Double), string(String), array([GeneratedContent]), structure(properties: [String: GeneratedContent], orderedKeys: [String]) }
    public let kind: Kind
    public var id: GenerationID?
    public init(kind: Kind, id: GenerationID? = nil) { (self.kind, self.id) = (kind, id) }
    public init(_ v: some ConvertibleToGeneratedContent) { self = v.generatedContent }
    public init(_ v: some ConvertibleToGeneratedContent, id: GenerationID) { self = v.generatedContent; self.id = id }
    public init(properties p: KeyValuePairs<String, any ConvertibleToGeneratedContent>, id: GenerationID? = nil) { self.init(properties: p.map { ($0.key, $0.value) }, id: id) { _, last in last } }
    public init<S: Sequence>(properties p: S, id: GenerationID? = nil, uniquingKeysWith f: (GeneratedContent, GeneratedContent) throws -> some ConvertibleToGeneratedContent) rethrows where S.Element == (String, any ConvertibleToGeneratedContent) {
        var all: [String: GeneratedContent] = [:], order: [String] = []
        for (k, v) in p { if let was = all[k] { all[k] = try f(was, v.generatedContent).generatedContent } else { all[k] = v.generatedContent; order.append(k) } }
        self.init(kind: .structure(properties: all, orderedKeys: order), id: id)
    }
    public init<S: Sequence>(elements e: S, id: GenerationID? = nil) where S.Element == any ConvertibleToGeneratedContent { self.init(kind: .array(e.map(\.generatedContent)), id: id) }
    /// What `@Generable` writes: a nothing among the values isn't there.
    public init(_parts p: [(String, (any ConvertibleToGeneratedContent)?)]) { let all = p.compactMap { k, v in v.map { (k, $0.generatedContent) } }.filter { $0.1.kind != .null }; self.init(kind: .structure(properties: Dictionary(uniqueKeysWithValues: all), orderedKeys: all.map(\.0))) }

    // MARK: JSON, also of what isn't all there yet

    public private(set) var isComplete = true
    public init(json: String) throws {
        var r = Reader(b: Array(json.utf8))
        let k = try? r.value()
        r.space()
        guard let k, r.i == r.b.count else { throw ParsingError(description: "Failed to convert text into GeneratedContent\nText: \(json)") }
        kind = k; isComplete = !r.short; id = GenerationID()
    }
    private struct Reader {
        let b: [UInt8]
        var i = 0, short = false
        struct Wrong: Error {}
        mutating func space() { while i < b.count, b[i] == 32 || b[i] == 10 || b[i] == 13 || b[i] == 9 { i += 1 } }
        mutating func value() throws -> Kind? {
            space()
            guard i < b.count else { short = true; return nil }
            switch b[i] {
            case UInt8(ascii: "{"):
                i += 1
                var all: [String: GeneratedContent] = [:], order: [String] = []
                while true {
                    space()
                    guard i < b.count else { short = true; break }
                    if b[i] == UInt8(ascii: "}") { i += 1; break }
                    if b[i] == UInt8(ascii: ","), !order.isEmpty { i += 1; continue }
                    guard b[i] == UInt8(ascii: "\"") else { throw Wrong() }
                    let (key, whole) = try text()
                    space()
                    guard whole, i < b.count else { short = true; break }
                    guard b[i] == UInt8(ascii: ":") else { throw Wrong() }
                    i += 1
                    guard let v = try value() else { break }
                    if all.updateValue(GeneratedContent(kind: v), forKey: key) == nil { order.append(key) }
                    if short { break }
                }
                return .structure(properties: all, orderedKeys: order)
            case UInt8(ascii: "["):
                i += 1
                var all: [GeneratedContent] = []
                while true {
                    space()
                    guard i < b.count else { short = true; break }
                    if b[i] == UInt8(ascii: "]") { i += 1; break }
                    if b[i] == UInt8(ascii: ","), !all.isEmpty { i += 1; continue }
                    guard let v = try value() else { break }
                    all.append(GeneratedContent(kind: v))
                    if short { break }
                }
                return .array(all)
            case UInt8(ascii: "\""): let (s, whole) = try text(); if !whole { short = true }; return .string(s)
            default:
                let from = i
                while i < b.count, !",]} \n\r\t".utf8.contains(b[i]) { i += 1 }
                let word = String(decoding: b[from..<i], as: UTF8.self)
                switch word { case "true": return .bool(true); case "false": return .bool(false); case "null": return .null; default: break }
                // A number may go on as long as nothing stands behind it.
                if let n = Double(word) { if i == b.count { short = true }; return .number(n) }
                if i == b.count, ["true", "false", "null"].contains(where: { $0.hasPrefix(word) }) || word == "-" { short = true; return nil }
                throw Wrong()
            }
        }
        /// A text, and whether its end is there
        private mutating func text() throws -> (String, Bool) {
            i += 1
            var out: [UInt16] = [], plain: [UInt8] = []
            func joined() -> String { String(decoding: out, as: UTF16.self) + String(decoding: plain, as: UTF8.self) }
            func flush() { if !plain.isEmpty { out += Array(String(decoding: plain, as: UTF8.self).utf16); plain = [] } }
            while i < b.count {
                let c = b[i]
                if c == UInt8(ascii: "\"") { i += 1; return (joined(), true) }
                guard c == UInt8(ascii: "\\") else { plain.append(c); i += 1; continue }
                guard i + 1 < b.count else { i = b.count; break }
                let e = b[i + 1]
                i += 2
                switch e {
                case UInt8(ascii: "n"): plain.append(10)
                case UInt8(ascii: "t"): plain.append(9)
                case UInt8(ascii: "r"): plain.append(13)
                case UInt8(ascii: "b"): plain.append(8)
                case UInt8(ascii: "f"): plain.append(12)
                case UInt8(ascii: "u"):
                    guard i + 4 <= b.count else { i = b.count; break }
                    guard let n = UInt16(String(decoding: b[i..<(i + 4)], as: UTF8.self), radix: 16) else { throw Wrong() }
                    flush(); out.append(n); i += 4
                default: plain.append(e)
                }
            }
            return (joined(), false)
        }
    }
    private static func quoted(_ s: String) -> String { (try? JSONEncoder().encode([s])).map { String(decoding: $0.dropFirst().dropLast(), as: UTF8.self).replacingOccurrences(of: "\\/", with: "/") } ?? "\"\"" }
    public var jsonString: String {
        switch kind {
        case .null: "null"
        case .bool(let b): b ? "true" : "false"
        case .number(let n): n == n.rounded() && abs(n) < 1e15 ? (n.sign == .minus && n == 0 ? "-0" : String(Int(n))) : String(n)
        case .string(let s): Self.quoted(s)
        case .array(let a): "[" + a.map(\.jsonString).joined(separator: ", ") + "]"
        case .structure(let p, let order): "{" + order.compactMap { k in p[k].map { Self.quoted(k) + ": " + $0.jsonString } }.joined(separator: ", ") + "}"
        }
    }
    public var debugDescription: String { jsonString }
    public static func == (a: Self, b: Self) -> Bool { a.kind == b.kind }

    // MARK: Reading

    private func part(_ k: String) -> GeneratedContent? { guard case .structure(let p, _) = kind else { return nil }; return p[k] }
    struct ParsingError: LocalizedError, CustomStringConvertible { let description: String; var errorDescription: String? { "Failed to parse generated content." } }
    static func not(_ t: Any.Type, _ c: GeneratedContent) -> any Error { ParsingError(description: "GeneratedContent does not contain \(t).\nContent: \(c.jsonString)") }
    public func value<V: ConvertibleFromGeneratedContent>(_ t: V.Type = V.self) throws -> V { try V(self) }
    public func value<V: ConvertibleFromGeneratedContent>(_ t: V.Type = V.self, forProperty k: String) throws -> V { guard let c = part(k) else { throw ParsingError(description: "GeneratedContent does not contain a property '\(k)'.\nContent: \(jsonString)") }; return try V(c) }
    public func value<V: ConvertibleFromGeneratedContent>(_ t: V?.Type = V?.self, forProperty k: String) throws -> V? { guard let c = part(k), c.kind != .null else { return nil }; return try V(c) }
}
extension GeneratedContent: Generable {
    public init(_ c: GeneratedContent) { self = c }
    public var generatedContent: GeneratedContent { self }
    public static var generationSchema: GenerationSchema { GenerationSchema(own: [:], root: [:]) }
}

// MARK: What can be made by itself

extension String: Generable {
    public init(_ c: GeneratedContent) throws { guard case .string(let s) = c.kind else { throw GeneratedContent.not(Self.self, c) }; self = s }
    public var generatedContent: GeneratedContent { GeneratedContent(kind: .string(self)) }
    public static var generationSchema: GenerationSchema { GenerationSchema(own: [:], root: ["type": .string("string")]) }
    public var instructionsRepresentation: Instructions { Instructions(_text: self) }
    public var promptRepresentation: Prompt { Prompt(_text: self) }
}
extension Bool: Generable {
    public init(_ c: GeneratedContent) throws { guard case .bool(let b) = c.kind else { throw GeneratedContent.not(Self.self, c) }; self = b }
    public var generatedContent: GeneratedContent { GeneratedContent(kind: .bool(self)) }
    public static var generationSchema: GenerationSchema { GenerationSchema(own: [:], root: ["type": .string("boolean")]) }
}
extension Int: Generable {
    public init(_ c: GeneratedContent) throws { guard case .number(let n) = c.kind, let i = Int(exactly: n) else { throw GeneratedContent.not(Self.self, c) }; self = i }
    public var generatedContent: GeneratedContent { GeneratedContent(kind: .number(Double(self))) }
    public static var generationSchema: GenerationSchema { GenerationSchema(own: [:], root: ["type": .string("integer")]) }
}
extension Double: Generable {
    public init(_ c: GeneratedContent) throws { guard case .number(let n) = c.kind else { throw GeneratedContent.not(Self.self, c) }; self = n }
    public var generatedContent: GeneratedContent { GeneratedContent(kind: .number(self)) }
    public static var generationSchema: GenerationSchema { GenerationSchema(own: [:], root: ["type": .string("number")]) }
}
extension Float: Generable {
    public init(_ c: GeneratedContent) throws { self = Float(try Double(c)) }
    public var generatedContent: GeneratedContent { GeneratedContent(kind: .number(Double(self))) }
    public static var generationSchema: GenerationSchema { Double.generationSchema }
}
extension Decimal: Generable {
    public init(_ c: GeneratedContent) throws { self = Decimal(try Double(c)) }
    public var generatedContent: GeneratedContent { GeneratedContent(kind: .number(NSDecimalNumber(decimal: self).doubleValue)) }
    public static var generationSchema: GenerationSchema { Double.generationSchema }
}
extension Array: ConvertibleFromGeneratedContent where Element: ConvertibleFromGeneratedContent { public init(_ c: GeneratedContent) throws { guard case .array(let a) = c.kind else { throw GeneratedContent.not(Self.self, c) }; self = try a.map { try Element($0) } } }
extension Array: InstructionsRepresentable where Element: ConvertibleToGeneratedContent {}
extension Array: PromptRepresentable where Element: ConvertibleToGeneratedContent {}
extension Array: ConvertibleToGeneratedContent where Element: ConvertibleToGeneratedContent { public var generatedContent: GeneratedContent { GeneratedContent(kind: .array(map(\.generatedContent))) } }
extension Array: Generable where Element: Generable {
    public typealias PartiallyGenerated = [Element.PartiallyGenerated]
    public static var generationSchema: GenerationSchema { let e = Element.generationSchema.part; return GenerationSchema(own: e.defs, root: ["type": .string("array"), "items": .structure(e.root)]) }
}
extension Optional where Wrapped: Generable { public typealias PartiallyGenerated = Wrapped.PartiallyGenerated }
extension Optional: InstructionsRepresentable where Wrapped: ConvertibleToGeneratedContent {}
extension Optional: PromptRepresentable where Wrapped: ConvertibleToGeneratedContent {}
extension Optional: ConvertibleToGeneratedContent where Wrapped: ConvertibleToGeneratedContent { public var generatedContent: GeneratedContent { self?.generatedContent ?? GeneratedContent(kind: .null) } }

// What `@Generable` can't write, or has to say
public func _never(_ name: String) -> Never { unready("a case with values (\(name)) of an enum that is @Generable") }
public func _unknown(_ c: GeneratedContent, _ t: Any.Type) -> any Error { GeneratedContent.ParsingError(description: "Unexpected value \(c.jsonString) for \(t)") }

// MARK: Descriptions

/// A number, a text or a list within bounds
public struct GenerationGuide<Value>: @unchecked Sendable {
    var adds: [String: GenerationSchema.Part] = [:]
    init(_ a: [String: GenerationSchema.Part]) { adds = a }
}
extension GenerationGuide where Value == String {
    public static func constant(_ s: String) -> Self { Self(["const": .string(s)]) }
    public static func anyOf(_ s: [String]) -> Self { Self(["enum": .list(s.map { .string($0) })]) }
    public static func pattern<Output>(_ r: Regex<Output>) -> Self { Self(["pattern": .string("\(r)")]) }
}
extension GenerationGuide where Value == Int { public static func minimum(_ n: Int) -> Self { Self(["minimum": .number(Double(n))]) }; public static func maximum(_ n: Int) -> Self { Self(["maximum": .number(Double(n))]) }; public static func range(_ r: ClosedRange<Int>) -> Self { Self(["minimum": .number(Double(r.lowerBound)), "maximum": .number(Double(r.upperBound))]) } }
extension GenerationGuide where Value == Double { public static func minimum(_ n: Double) -> Self { Self(["minimum": .number(n)]) }; public static func maximum(_ n: Double) -> Self { Self(["maximum": .number(n)]) }; public static func range(_ r: ClosedRange<Double>) -> Self { Self(["minimum": .number(r.lowerBound), "maximum": .number(r.upperBound)]) } }
extension GenerationGuide where Value == Float { public static func minimum(_ n: Float) -> Self { Self(["minimum": .number(Double(n))]) }; public static func maximum(_ n: Float) -> Self { Self(["maximum": .number(Double(n))]) }; public static func range(_ r: ClosedRange<Float>) -> Self { Self(["minimum": .number(Double(r.lowerBound)), "maximum": .number(Double(r.upperBound))]) } }
extension GenerationGuide where Value == Decimal { public static func minimum(_ n: Decimal) -> Self { Self(["minimum": .number(NSDecimalNumber(decimal: n).doubleValue)]) }; public static func maximum(_ n: Decimal) -> Self { Self(["maximum": .number(NSDecimalNumber(decimal: n).doubleValue)]) }; public static func range(_ r: ClosedRange<Decimal>) -> Self { Self(["minimum": .number(NSDecimalNumber(decimal: r.lowerBound).doubleValue), "maximum": .number(NSDecimalNumber(decimal: r.upperBound).doubleValue)]) } }
extension GenerationGuide {
    public static func minimumCount<E>(_ n: Int) -> GenerationGuide<[E]> where Value == [E] { GenerationGuide<[E]>(["minItems": .number(Double(n))]) }
    public static func maximumCount<E>(_ n: Int) -> GenerationGuide<[E]> where Value == [E] { GenerationGuide<[E]>(["maxItems": .number(Double(n))]) }
    public static func count<E>(_ r: ClosedRange<Int>) -> GenerationGuide<[E]> where Value == [E] { GenerationGuide<[E]>(["minItems": .number(Double(r.lowerBound)), "maxItems": .number(Double(r.upperBound))]) }
    public static func count<E>(_ n: Int) -> GenerationGuide<[E]> where Value == [E] { count(n...n) }
    public static func element<E>(_ g: GenerationGuide<E>) -> GenerationGuide<[E]> where Value == [E] { GenerationGuide<[E]>(["items": .structure(g.adds)]) }
}

public struct GenerationSchema: Codable, Sendable, CustomDebugStringConvertible {
    /// What JSON has, in order
    public indirect enum Part: Codable, Equatable, Sendable {
        case string(String), number(Double), bool(Bool), list([Part]), structure([String: Part])
        func has(_ p: [String: Part]) -> Bool { switch self { case .structure(let s): s["$ref"] != nil && s["$ref"] == p["$ref"] || s.values.contains { $0.has(p) }; case .list(let l): l.contains { $0.has(p) }; default: false } }
        /// With what these names stand for in the place of the names
        func filled(_ by: [String: [String: Part]]) -> Part {
            switch self {
            case .list(let l): return .list(l.map { $0.filled(by) })
            case .structure(let s):
                if case .string(let n)? = s["$ref"], let b = by[String(n.dropFirst("#/$defs/".count))] { return .structure(b.merging(s.filter { $0.key != "$ref" }) { $1 }) }
                return .structure(s.mapValues { $0.filled(by) })
            default: return self
            }
        }
        public func encode(to e: any Encoder) throws { var c = e.singleValueContainer(); switch self { case .string(let s): try c.encode(s); case .number(let n): if n == n.rounded() { try c.encode(Int(n)) } else { try c.encode(n) }; case .bool(let b): try c.encode(b); case .list(let l): try c.encode(l); case .structure(let s): try c.encode(s) } }
        public init(from d: any Decoder) throws { let c = try d.singleValueContainer(); if let b = try? c.decode(Bool.self) { self = .bool(b) } else if let n = try? c.decode(Double.self) { self = .number(n) } else if let s = try? c.decode(String.self) { self = .string(s) } else if let l = try? c.decode([Part].self) { self = .list(l) } else { self = .structure(try c.decode([String: Part].self)) } }
    }
    public enum SchemaError: LocalizedError, Sendable {
        public struct Context: Sendable { public let debugDescription: String, underlyingErrors: [any Error]; public init(debugDescription d: String, underlyingErrors u: [any Error] = []) { (debugDescription, underlyingErrors) = (d, u) } }
        case duplicateType(schema: String?, type: String, context: Context), duplicateProperty(schema: String, property: String, context: Context), emptyTypeChoices(schema: String, context: Context), undefinedReferences(schema: String?, references: [String], context: Context)
        public var errorDescription: String? { switch self { case .duplicateType(_, _, let c), .duplicateProperty(_, _, let c), .emptyTypeChoices(_, let c): c.debugDescription; case .undefinedReferences(_, let r, _): "Schema contains undefined references: [\(r.joined(separator: ", "))]" } }
        public var recoverySuggestion: String? { if case .undefinedReferences = self { "Define dynamic schema for the undefined types and try again" } else { nil } }
    }
    public struct Property: Sendable {
        let name: String, schema: GenerationSchema, isOptional: Bool
        init(name: String, about: String?, schema whole: GenerationSchema, guides: [[String: Part]], isOptional: Bool) {
            let s = whole.part
            var root = s.root
            for g in guides { for (k, v) in g { if case .structure(let more) = v, case .structure(let was)? = root[k] { root[k] = .structure(was.merging(more) { $1 }) } else { root[k] = v } } }
            if let about { root["description"] = .string(about) }
            (self.name, schema, self.isOptional) = (name, GenerationSchema(own: s.defs, root: root), isOptional)
        }
        public init<V: Generable>(name: String, description: String? = nil, type: V.Type, guides: [GenerationGuide<V>] = []) { self.init(name: name, about: description, schema: V.generationSchema, guides: guides.map(\.adds), isOptional: false) }
        public init<V: Generable>(name: String, description: String? = nil, type: V?.Type, guides: [GenerationGuide<V>] = []) { self.init(name: name, about: description, schema: V.generationSchema, guides: guides.map(\.adds), isOptional: true) }
        public init<Output>(name: String, description: String? = nil, type: String.Type, guides: [Regex<Output>] = []) { self.init(name: name, about: description, schema: String.generationSchema, guides: guides.map { ["pattern": .string("\($0)")] }, isOptional: false) }
        public init<Output>(name: String, description: String? = nil, type: String?.Type, guides: [Regex<Output>] = []) { self.init(name: name, about: description, schema: String.generationSchema, guides: guides.map { ["pattern": .string("\($0)")] }, isOptional: true) }
    }
    let defs: [String: Part], root: [String: Part]
    private var name: String?
    init(own d: [String: Part], root r: [String: Part]) { (defs, root) = (d, r) }
    private init(name: String, _ body: [String: Part], description: String?, _ more: [[String: Part]]) {
        var body = body
        if let description { body["description"] = .string(description) }
        body["title"] = .string(name)
        self.init(name: name, body, more.reduce([:]) { $0.merging($1) { a, _ in a } })
    }
    /// One that has itself somewhere in it stands among the others too, and is only named at the root.
    private init(name: String, _ body: [String: Part], _ more: [String: Part]) {
        let own = Self.named(name)
        if Part.structure(body).has(own) || more.values.contains(where: { $0.has(own) }) { (defs, root) = (more.merging([name: .structure(body)]) { $1 }, own) } else { (defs, root, self.name) = (more, body, name) }
    }
    static func named(_ n: String) -> [String: Part] { ["$ref": .string("#/$defs/\(n)")] }
    /// As another has it in it: a thing with names is described once and named there, a choice of texts stands where it is used.
    var part: GenerationSchema {
        guard let name else { return self }
        if root["enum"] != nil { var bare = root; bare["title"] = nil; return GenerationSchema(own: defs, root: bare) }
        return GenerationSchema(own: defs.merging([name: .structure(root)]) { $1 }, root: Self.named(name))
    }
    /// Types that are being described: one that has itself somewhere in it is only named there.
    private static let going = Mutex<Set<ObjectIdentifier>>([])
    public init(type: any Generable.Type, description: String? = nil, properties: @autoclosure () -> [Property]) {
        let name = String(describing: type), id = ObjectIdentifier(type)
        guard Self.going.withLock({ $0.insert(id).inserted }) else { self.init(own: [:], root: Self.named(name)); return }
        defer { Self.going.withLock { _ = $0.remove(id) } }
        let all = properties()
        self.init(name: name, Self.object(all.map { ($0.name, .structure($0.schema.root), $0.isOptional) }), description: description, all.map(\.schema.defs))
    }
    public init(type: any Generable.Type, description: String? = nil, anyOf: [String]) { self.init(name: String(describing: type), ["type": .string("string"), "enum": .list(anyOf.map { .string($0) })], description: description, []) }
    public init(type: any Generable.Type, description: String? = nil, anyOf: [any Generable.Type]) { let all = anyOf.map { $0.generationSchema.part }; self.init(name: String(describing: type), ["anyOf": .list(all.map { .structure($0.root) })], description: description, all.map(\.defs)) }
    static func object(_ p: [(String, Part, Bool)]) -> [String: Part] { ["type": .string("object"), "properties": .structure(Dictionary(p.map { ($0.0, $0.1) }) { $1 }), "required": .list(p.filter { !$0.2 }.map { .string($0.0) }), "x-order": .list(p.map { .string($0.0) }), "additionalProperties": .bool(false)] }
    public init(root r: DynamicGenerationSchema, dependencies d: [DynamicGenerationSchema]) throws {
        var defs: [String: Part] = [:]
        for one in [r] + d { if let n = one.name { if defs[n] != nil { throw SchemaError.duplicateType(schema: r.name, type: n, context: .init(debugDescription: "There are two schemas named \(n).")) }; defs[n] = .structure(one.body) }; defs.merge(one.defs) { a, _ in a } }
        for one in [r] + d { if let e = one.wrong { throw e }; let lost = one.names.filter { defs[$0] == nil }; if !lost.isEmpty { throw SchemaError.undefinedReferences(schema: r.name, references: lost, context: .init(debugDescription: "Undefined types: [\(lost.joined(separator: ", "))]")) } }
        var bare: [String: [String: Part]] = [:]
        for (n, one) in defs { if case .structure(var b) = one { if b["enum"] != nil { bare[n] = b } else { b["title"] = .string(n); defs[n] = .structure(b) } } }
        for n in bare.keys { defs[n] = nil }
        defs = defs.mapValues { $0.filled(bare) }
        guard let n = r.name else { if case .structure(let b) = Part.structure(r.body).filled(bare) { self.init(own: defs, root: b) } else { self.init(own: defs, root: r.body) }; return }
        if let b = bare[n] { self.init(own: [:], root: b.merging(["title": .string(n)]) { $1 }) } else if case .structure(let b)? = defs.removeValue(forKey: n) { self.init(name: n, b, defs) } else { self.init(own: defs, root: r.body) }
    }
    private var all: [String: Part] { defs.isEmpty ? root : root.merging(["$defs": .structure(defs)]) { $1 } }
    public func encode(to e: any Encoder) throws { var c = e.singleValueContainer(); try c.encode(all) }
    public init(from d: any Decoder) throws { var r = try d.singleValueContainer().decode([String: Part].self); if case .structure(let s)? = r.removeValue(forKey: "$defs") { defs = s } else { defs = [:] }; root = r }
    public var debugDescription: String { let e = JSONEncoder(); e.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]; return (try? e.encode(self)).map { String(decoding: $0, as: UTF8.self) } ?? "" }
}
/// A description that is put together while the app runs
public struct DynamicGenerationSchema: Sendable {
    let name: String?, body: [String: GenerationSchema.Part], defs: [String: GenerationSchema.Part], names: [String], wrong: GenerationSchema.SchemaError?
    private init(_ n: String?, _ b: [String: GenerationSchema.Part], _ about: String? = nil, from: [DynamicGenerationSchema] = [], names: [String] = [], wrong: GenerationSchema.SchemaError? = nil) {
        name = n
        body = about.map { b.merging(["description": .string($0)]) { $1 } } ?? b
        defs = from.reduce([:]) { all, one in all.merging(one.defs) { a, _ in a }.merging(one.name.map { [$0: .structure(one.body)] } ?? [:]) { a, _ in a } }
        self.names = names + from.flatMap(\.names)
        self.wrong = wrong ?? from.lazy.compactMap(\.wrong).first
    }
    private var part: GenerationSchema.Part { .structure(name.map { GenerationSchema.named($0) } ?? body) }
    public struct Property: Sendable { let name: String, about: String?, schema: DynamicGenerationSchema, isOptional: Bool; public init(name: String, description: String? = nil, schema: DynamicGenerationSchema, isOptional: Bool = false) { (self.name, about, self.schema, self.isOptional) = (name, description, schema, isOptional) } }
    public init(name: String, description: String? = nil, properties p: [Property]) {
        let twice = Dictionary(grouping: p, by: \.name).first { $0.value.count > 1 }?.key
        self.init(name, GenerationSchema.object(p.map { one in (one.name, one.about.map { a in if case .structure(let s) = one.schema.part { return .structure(s.merging(["description": .string(a)]) { $1 }) }; return one.schema.part } ?? one.schema.part, one.isOptional) }), description, from: p.map(\.schema), wrong: twice.map { .duplicateProperty(schema: name, property: $0, context: .init(debugDescription: "\(name) has two properties named \($0).")) })
    }
    public init(name: String, description: String? = nil, anyOf c: [DynamicGenerationSchema]) { self.init(name, ["anyOf": .list(c.map(\.part))], description, from: c, wrong: c.isEmpty ? .emptyTypeChoices(schema: name, context: .init(debugDescription: "\(name) has nothing to choose from.")) : nil) }
    public init(name: String, description: String? = nil, anyOf c: [String]) { self.init(name, ["type": .string("string"), "enum": .list(c.map { .string($0) })], description, wrong: c.isEmpty ? .emptyTypeChoices(schema: name, context: .init(debugDescription: "\(name) has nothing to choose from.")) : nil) }
    public init(arrayOf i: DynamicGenerationSchema, minimumElements a: Int? = nil, maximumElements b: Int? = nil) { var s: [String: GenerationSchema.Part] = ["type": .string("array"), "items": i.part]; if let a { s["minItems"] = .number(Double(a)) }; if let b { s["maxItems"] = .number(Double(b)) }; self.init(nil, s, from: [i]) }
    public init<V: Generable>(type: V.Type, guides: [GenerationGuide<V>] = []) { let p = GenerationSchema.Property(name: "", type: type, guides: guides); self.init(nil, p.schema.root); self = Self(p.schema.root, p.schema.defs) }
    private init(_ b: [String: GenerationSchema.Part], _ d: [String: GenerationSchema.Part]) { (name, body, defs, names, wrong) = (nil, b, d, [], nil) }
    public init(referenceTo n: String) { self.init(nil, GenerationSchema.named(n), names: [n]) }
}
// What `@Generable` writes for a variable: its name, its type, and what `@Guide` says
public func _property<V: Generable>(_ name: String, _ t: V.Type, description: String? = nil, _ g: GenerationGuide<V>...) -> GenerationSchema.Property { .init(name: name, description: description, type: t, guides: g) }
public func _property<V: Generable>(_ name: String, _ t: V?.Type, description: String? = nil, _ g: GenerationGuide<V>...) -> GenerationSchema.Property { .init(name: name, description: description, type: t, guides: g) }
public func _property<Output>(_ name: String, _ t: String.Type, description: String? = nil, _ r: Regex<Output>) -> GenerationSchema.Property { .init(name: name, description: description, type: t, guides: [r]) }
