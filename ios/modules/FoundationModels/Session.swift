import Foundation
import Observation

// Talking to Apple's model. There is none here, and a phone that can't have it says the same: an app is told before it asks, and refused if it does.

@Observable public final class SystemLanguageModel: @unchecked Sendable {
    public static let `default` = SystemLanguageModel()
    public enum Availability: Equatable, Sendable { public enum UnavailableReason: Equatable, Sendable { case deviceNotEligible, appleIntelligenceNotEnabled, modelNotReady }; case available, unavailable(UnavailableReason) }
    public struct UseCase: Equatable, Sendable { let own: Int; public static let general = Self(own: 0), contentTagging = Self(own: 1) }
    public struct Guardrails: Sendable { let own: Int; public static let `default` = Self(own: 0), permissiveContentTransformations = Self(own: 1) }
    public init(useCase: UseCase = .general, guardrails: Guardrails = .default) {}
    public var availability: Availability { .unavailable(.deviceNotEligible) }
    public var isAvailable: Bool { availability == .available }
    public var supportedLanguages: Set<Locale.Language> { Set(["da", "de", "en", "en-AU", "en-GB", "en-IN", "es", "es-419", "es-US", "fr", "fr-CA", "it", "ja", "ko", "nl", "nb", "pt", "pt-PT", "sv", "tr", "vi", "zh", "zh-HK", "zh-TW"].map { Locale.Language(identifier: $0) }) }
    public func supportsLocale(_ l: Locale = .current) -> Bool { supportedLanguages.contains { $0.languageCode == l.language.languageCode } }
    public var contextSize: Int { 8192 }
}
public struct GenerationOptions: Equatable, Sendable {
    public struct SamplingMode: Equatable, Sendable {
        private enum Own: Equatable, Sendable { case greedy, top(Int, UInt64?), nucleus(Double, UInt64?) }
        private let own: Own
        public static var greedy: Self { Self(own: .greedy) }
        public static func random(top k: Int, seed: UInt64? = nil) -> Self { Self(own: .top(k, seed)) }
        public static func random(probabilityThreshold p: Double, seed: UInt64? = nil) -> Self { Self(own: .nucleus(p, seed)) }
    }
    public var sampling: SamplingMode?, temperature: Double?, maximumResponseTokens: Int?
    public init(sampling: SamplingMode? = nil, temperature: Double? = nil, maximumResponseTokens: Int? = nil) { (self.sampling, self.temperature, self.maximumResponseTokens) = (sampling, temperature, maximumResponseTokens) }
}

// MARK: What it is told

public protocol InstructionsRepresentable { @InstructionsBuilder var instructionsRepresentation: Instructions { get } }
public protocol PromptRepresentable { @PromptBuilder var promptRepresentation: Prompt { get } }
public struct Instructions: InstructionsRepresentable, Sendable {
    let text: String
    public init(_text t: String) { text = t }
    public init(_ c: some InstructionsRepresentable) { self = c.instructionsRepresentation }
    public init(@InstructionsBuilder _ c: () throws -> Instructions) rethrows { self = try c() }
    /// `return`, so that no builder goes around it again
    public var instructionsRepresentation: Instructions { return self }
}
public struct Prompt: PromptRepresentable, Sendable {
    let text: String
    public init(_text t: String) { text = t }
    public init(_ c: some PromptRepresentable) { self = c.promptRepresentation }
    public init(@PromptBuilder _ c: () throws -> Prompt) rethrows { self = try c() }
    public var promptRepresentation: Prompt { return self }
}
@resultBuilder public enum InstructionsBuilder {
    public static func buildExpression(_ e: Instructions) -> Instructions { e }
    public static func buildExpression<I: InstructionsRepresentable>(_ e: I) -> I { e }
    public static func buildBlock<each I: InstructionsRepresentable>(_ c: repeat each I) -> Instructions { var all: [String] = []; for one in repeat each c { all.append(one.instructionsRepresentation.text) }; return Instructions(_text: all.filter { !$0.isEmpty }.joined(separator: "\n")) }
    public static func buildArray(_ a: [some InstructionsRepresentable]) -> Instructions { Instructions(_text: a.map(\.instructionsRepresentation.text).joined(separator: "\n")) }
    public static func buildEither(first c: some InstructionsRepresentable) -> Instructions { c.instructionsRepresentation }
    public static func buildEither(second c: some InstructionsRepresentable) -> Instructions { c.instructionsRepresentation }
    public static func buildOptional(_ c: Instructions?) -> Instructions { c ?? Instructions(_text: "") }
    public static func buildLimitedAvailability(_ c: some InstructionsRepresentable) -> Instructions { c.instructionsRepresentation }
}
@resultBuilder public enum PromptBuilder {
    public static func buildExpression(_ e: Prompt) -> Prompt { e }
    public static func buildExpression<P: PromptRepresentable>(_ e: P) -> P { e }
    public static func buildBlock<each P: PromptRepresentable>(_ c: repeat each P) -> Prompt { var all: [String] = []; for one in repeat each c { all.append(one.promptRepresentation.text) }; return Prompt(_text: all.filter { !$0.isEmpty }.joined(separator: "\n")) }
    public static func buildArray(_ a: [some PromptRepresentable]) -> Prompt { Prompt(_text: a.map(\.promptRepresentation.text).joined(separator: "\n")) }
    public static func buildEither(first c: some PromptRepresentable) -> Prompt { c.promptRepresentation }
    public static func buildEither(second c: some PromptRepresentable) -> Prompt { c.promptRepresentation }
    public static func buildOptional(_ c: Prompt?) -> Prompt { c ?? Prompt(_text: "") }
    public static func buildLimitedAvailability(_ c: some PromptRepresentable) -> Prompt { c.promptRepresentation }
}
public protocol Tool<Arguments, Output>: Sendable {
    associatedtype Output: PromptRepresentable
    associatedtype Arguments: ConvertibleFromGeneratedContent
    var name: String { get }
    var description: String { get }
    var parameters: GenerationSchema { get }
    var includesSchemaInInstructions: Bool { get }
    @concurrent func call(arguments: Arguments) async throws -> Output
}
extension Tool { public var name: String { String(describing: Self.self) }; public var includesSchemaInInstructions: Bool { true } }
extension Tool where Arguments: Generable { public var parameters: GenerationSchema { Arguments.generationSchema } }

// MARK: What was said

public struct Transcript: Codable, Equatable, Sendable, RandomAccessCollection {
    private var entries: [Entry]
    public init(entries: some Sequence<Entry> = []) { self.entries = Array(entries) }
    public var startIndex: Int { 0 }
    public var endIndex: Int { entries.count }
    public subscript(_ i: Int) -> Entry { entries[i] }
    mutating func add(_ e: Entry) { entries.append(e) }
    public struct TextSegment: Codable, Equatable, Sendable, Identifiable, CustomStringConvertible { public var id: String, content: String; public init(id: String = UUID().uuidString, content: String) { (self.id, self.content) = (id, content) }; public var description: String { content } }
    public struct StructuredSegment: Equatable, Sendable, Identifiable, CustomStringConvertible { public var id: String, source: String, content: GeneratedContent; public init(id: String = UUID().uuidString, source: String, content: GeneratedContent) { (self.id, self.source, self.content) = (id, source, content) }; public var description: String { content.jsonString } }
    public enum Segment: Codable, Equatable, Sendable, Identifiable, CustomStringConvertible { case text(TextSegment), structure(StructuredSegment); public var id: String { switch self { case .text(let t): t.id; case .structure(let s): s.id } }; public var description: String { switch self { case .text(let t): t.description; case .structure(let s): s.description } } }
    public struct ToolDefinition: Codable, Sendable, Equatable { public var name: String, description: String; private let parameters: GenerationSchema; public init(name: String, description: String, parameters: GenerationSchema) { (self.name, self.description, self.parameters) = (name, description, parameters) }; public init(tool t: some Tool) { self.init(name: t.name, description: t.description, parameters: t.parameters) }; public static func == (a: Self, b: Self) -> Bool { a.name == b.name && a.description == b.description } }
    public struct Instructions: Codable, Equatable, Sendable, Identifiable, CustomStringConvertible { public var id: String, segments: [Segment], toolDefinitions: [ToolDefinition]; public init(id: String = UUID().uuidString, segments: [Segment], toolDefinitions: [ToolDefinition]) { (self.id, self.segments, self.toolDefinitions) = (id, segments, toolDefinitions) }; public var description: String { segments.map(\.description).joined(separator: "\n") } }
    public struct ResponseFormat: Codable, Equatable, Sendable { public let name: String; public init<C: Generable>(type: C.Type) { name = String(describing: type) }; public init(schema: GenerationSchema) { name = "" } }
    public struct Prompt: Equatable, Sendable, Identifiable, CustomStringConvertible { public var id: String, segments: [Segment], options: GenerationOptions, responseFormat: ResponseFormat?; public init(id: String = UUID().uuidString, segments: [Segment], options: GenerationOptions = GenerationOptions(), responseFormat: ResponseFormat? = nil) { (self.id, self.segments, self.options, self.responseFormat) = (id, segments, options, responseFormat) }; public var description: String { segments.map(\.description).joined(separator: "\n") } }
    public struct Response: Codable, Equatable, Sendable, Identifiable, CustomStringConvertible { public var id: String, assetIDs: [String], segments: [Segment]; public init(id: String = UUID().uuidString, assetIDs: [String], segments: [Segment]) { (self.id, self.assetIDs, self.segments) = (id, assetIDs, segments) }; public var description: String { segments.map(\.description).joined(separator: "\n") } }
    public struct ToolCall: Equatable, Sendable, Identifiable, CustomStringConvertible { public var id: String, toolName: String, arguments: GeneratedContent; public init(id: String, toolName: String, arguments: GeneratedContent) { (self.id, self.toolName, self.arguments) = (id, toolName, arguments) }; public var description: String { toolName + " " + arguments.jsonString } }
    public struct ToolCalls: Codable, Equatable, Sendable, Identifiable, RandomAccessCollection, CustomStringConvertible { public var id: String; private var calls: [ToolCall]; public init<S: Sequence>(id: String = UUID().uuidString, _ c: S) where S.Element == ToolCall { (self.id, calls) = (id, Array(c)) }; public var startIndex: Int { 0 }; public var endIndex: Int { calls.count }; public subscript(_ i: Int) -> ToolCall { calls[i] }; public var description: String { calls.map(\.description).joined(separator: "\n") } }
    public struct ToolOutput: Codable, Equatable, Sendable, Identifiable, CustomStringConvertible { public var id: String, toolName: String, segments: [Segment]; public init(id: String, toolName: String, segments: [Segment]) { (self.id, self.toolName, self.segments) = (id, toolName, segments) }; public var description: String { segments.map(\.description).joined(separator: "\n") } }
    public enum Entry: Codable, Equatable, Sendable, Identifiable, CustomStringConvertible {
        case instructions(Instructions), prompt(Prompt), toolCalls(ToolCalls), toolOutput(ToolOutput), response(Response)
        public var id: String { switch self { case .instructions(let x): x.id; case .prompt(let x): x.id; case .toolCalls(let x): x.id; case .toolOutput(let x): x.id; case .response(let x): x.id } }
        public var description: String { switch self { case .instructions(let x): x.description; case .prompt(let x): x.description; case .toolCalls(let x): x.description; case .toolOutput(let x): x.description; case .response(let x): x.description } }
    }
}
extension GeneratedContent: Codable { public func encode(to e: any Encoder) throws { var c = e.singleValueContainer(); try c.encode(jsonString) }; public init(from d: any Decoder) throws { try self.init(json: d.singleValueContainer().decode(String.self)) } }
extension Transcript.StructuredSegment: Codable {}
extension Transcript.ToolCall: Codable {}
extension Transcript.Prompt: Codable {
    private enum Keys: CodingKey { case id, segments, temperature, maximum, format }
    public func encode(to e: any Encoder) throws { var c = e.container(keyedBy: Keys.self); try c.encode(id, forKey: .id); try c.encode(segments, forKey: .segments); try c.encodeIfPresent(options.temperature, forKey: .temperature); try c.encodeIfPresent(options.maximumResponseTokens, forKey: .maximum); try c.encodeIfPresent(responseFormat, forKey: .format) }
    public init(from d: any Decoder) throws { let c = try d.container(keyedBy: Keys.self); self.init(id: try c.decode(String.self, forKey: .id), segments: try c.decode([Transcript.Segment].self, forKey: .segments), options: GenerationOptions(temperature: try c.decodeIfPresent(Double.self, forKey: .temperature), maximumResponseTokens: try c.decodeIfPresent(Int.self, forKey: .maximum)), responseFormat: try c.decodeIfPresent(Transcript.ResponseFormat.self, forKey: .format)) }
}

// MARK: Talking

@Observable public final class LanguageModelSession: @unchecked Sendable {
    public enum GenerationError: LocalizedError, Sendable {
        public struct Context: Sendable { public let debugDescription: String; public init(debugDescription d: String) { debugDescription = d } }
        public struct Refusal: Sendable { public init(transcriptEntries e: [Transcript.Entry]) {}; public var explanation: Response<String> { get async throws { throw LanguageModelSession.refusal } } }
        case exceededContextWindowSize(Context), assetsUnavailable(Context), guardrailViolation(Context), unsupportedGuide(Context), unsupportedLanguageOrLocale(Context), decodingFailure(Context), rateLimited(Context), concurrentRequests(Context), refusal(Refusal, Context)
        private var said: (String, Context) { switch self { case .exceededContextWindowSize(let c): ("Exceeded model context window size", c); case .assetsUnavailable(let c): ("Model is unavailable", c); case .guardrailViolation(let c): ("May contain sensitive or unsafe content", c); case .unsupportedGuide(let c): ("Unsupported generation guide", c); case .unsupportedLanguageOrLocale(let c): ("Unsupported language or locale", c); case .decodingFailure(let c): ("Failed to deserialize a Generable type from model output", c); case .rateLimited(let c): ("Session has been rate limited", c); case .concurrentRequests(let c): ("Multiple requests were made to the session at once", c); case .refusal(_, let c): ("The model refused to answer", c) } }
        public var errorDescription: String? { said.0 }
        public var failureReason: String? { said.1.debugDescription }
        public var recoverySuggestion: String? { nil }
    }
    public struct ToolCallError: LocalizedError, Sendable { public var tool: any Tool, underlyingError: any Error; public init(tool: any Tool, underlyingError: any Error) { (self.tool, self.underlyingError) = (tool, underlyingError) }; public var errorDescription: String? { "The tool \(tool.name) failed: \(underlyingError.localizedDescription)" } }
    public struct Response<Content> { public let content: Content, rawContent: GeneratedContent, transcriptEntries: ArraySlice<Transcript.Entry> }
    public struct ResponseStream<Content: Generable>: AsyncSequence {
        public struct Snapshot { public var content: Content.PartiallyGenerated, rawContent: GeneratedContent }
        public typealias Element = Snapshot
        public struct AsyncIterator: AsyncIteratorProtocol { var over = false; public mutating func next(isolation: isolated (any Actor)? = #isolation) async throws -> Snapshot? { if over { return nil }; over = true; throw LanguageModelSession.refusal }; public mutating func next() async throws -> Snapshot? { if over { return nil }; over = true; throw LanguageModelSession.refusal } }
        public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
        public func collect() async throws -> Response<Content> { throw LanguageModelSession.refusal }
    }
    public private(set) var transcript: Transcript
    public private(set) var isResponding = false
    public init(model: SystemLanguageModel = .default, tools: [any Tool] = [], transcript: Transcript) { self.transcript = transcript }
    private static func begin(_ tools: [any Tool], _ i: Instructions?) -> Transcript { i == nil && tools.isEmpty ? Transcript() : Transcript(entries: [.instructions(.init(segments: i.map { [.text(.init(content: $0.text))] } ?? [], toolDefinitions: tools.map { Transcript.ToolDefinition(name: $0.name, description: $0.description, parameters: $0.parameters) }))]) }
    public convenience init(model: SystemLanguageModel = .default, tools: [any Tool] = [], instructions: Instructions? = nil) { self.init(model: model, transcript: Self.begin(tools, instructions)) }
    public convenience init(model: SystemLanguageModel = .default, tools: [any Tool] = [], instructions: String) { self.init(model: model, transcript: Self.begin(tools, Instructions(instructions))) }
    public convenience init(model: SystemLanguageModel = .default, tools: [any Tool] = [], @InstructionsBuilder instructions: () throws -> Instructions) rethrows { self.init(model: model, transcript: Self.begin(tools, try instructions())) }
    public func prewarm(promptPrefix: Prompt? = nil) {}
    fileprivate static var refusal: GenerationError { _noted("FoundationModels: there is no model here, and SystemLanguageModel says so"); return .assetsUnavailable(.init(debugDescription: "Model assets are unavailable")) }

    @discardableResult nonisolated(nonsending) public func respond(to p: Prompt, options: GenerationOptions = GenerationOptions()) async throws -> Response<String> { throw Self.refusal }
    @discardableResult nonisolated(nonsending) public func respond(to p: String, options: GenerationOptions = GenerationOptions()) async throws -> Response<String> { throw Self.refusal }
    @discardableResult nonisolated(nonsending) public func respond(options: GenerationOptions = GenerationOptions(), @PromptBuilder prompt: () throws -> Prompt) async throws -> Response<String> { _ = try prompt(); throw Self.refusal }
    @discardableResult nonisolated(nonsending) public func respond(to p: Prompt, schema: GenerationSchema, includeSchemaInPrompt: Bool = true, options: GenerationOptions = GenerationOptions()) async throws -> Response<GeneratedContent> { throw Self.refusal }
    @discardableResult nonisolated(nonsending) public func respond(to p: String, schema: GenerationSchema, includeSchemaInPrompt: Bool = true, options: GenerationOptions = GenerationOptions()) async throws -> Response<GeneratedContent> { throw Self.refusal }
    @discardableResult nonisolated(nonsending) public func respond(schema: GenerationSchema, includeSchemaInPrompt: Bool = true, options: GenerationOptions = GenerationOptions(), @PromptBuilder prompt: () throws -> Prompt) async throws -> Response<GeneratedContent> { _ = try prompt(); throw Self.refusal }
    @discardableResult nonisolated(nonsending) public func respond<C: Generable>(to p: Prompt, generating t: C.Type = C.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = GenerationOptions()) async throws -> Response<C> { throw Self.refusal }
    @discardableResult nonisolated(nonsending) public func respond<C: Generable>(to p: String, generating t: C.Type = C.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = GenerationOptions()) async throws -> Response<C> { throw Self.refusal }
    @discardableResult nonisolated(nonsending) public func respond<C: Generable>(generating t: C.Type = C.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = GenerationOptions(), @PromptBuilder prompt: () throws -> Prompt) async throws -> Response<C> { _ = try prompt(); throw Self.refusal }

    public func streamResponse(to p: Prompt, options: GenerationOptions = GenerationOptions()) -> ResponseStream<String> { .init() }
    public func streamResponse(to p: String, options: GenerationOptions = GenerationOptions()) -> ResponseStream<String> { .init() }
    public func streamResponse(options: GenerationOptions = GenerationOptions(), @PromptBuilder prompt: () throws -> Prompt) rethrows -> ResponseStream<String> { _ = try prompt(); return .init() }
    public func streamResponse(to p: Prompt, schema: GenerationSchema, includeSchemaInPrompt: Bool = true, options: GenerationOptions = GenerationOptions()) -> ResponseStream<GeneratedContent> { .init() }
    public func streamResponse(to p: String, schema: GenerationSchema, includeSchemaInPrompt: Bool = true, options: GenerationOptions = GenerationOptions()) -> ResponseStream<GeneratedContent> { .init() }
    public func streamResponse<C: Generable>(to p: Prompt, generating t: C.Type = C.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = GenerationOptions()) -> ResponseStream<C> { .init() }
    public func streamResponse<C: Generable>(to p: String, generating t: C.Type = C.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = GenerationOptions()) -> ResponseStream<C> { .init() }
    public func streamResponse<C: Generable>(generating t: C.Type = C.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = GenerationOptions(), @PromptBuilder prompt: () throws -> Prompt) rethrows -> ResponseStream<C> { _ = try prompt(); return .init() }
    @discardableResult public func logFeedbackAttachment(sentiment: LanguageModelFeedback.Sentiment?, issues: [LanguageModelFeedback.Issue] = [], desiredOutput: Transcript.Entry? = nil) -> Data { _noted("what is thought of a model's answer is written nowhere"); return Data() }
}
public struct LanguageModelFeedback {
    public enum Sentiment: Hashable, CaseIterable, Sendable { case positive, negative, neutral }
    public struct Issue: Sendable { public enum Category: Hashable, CaseIterable, Sendable { case unhelpful, tooVerbose, didNotFollowInstructions, incorrect, stereotypeOrBias, suggestiveOrSexual, vulgarOrOffensive, triggeredGuardrailUnexpectedly }; public init(category: Category, explanation: String? = nil) {} }
}
