@_exported import Foundation
import NaturalLanguage

// Apple's translator. It doesn't work in a simulator: languages can be asked for there, but nothing is translated.

private let known = ["ar-AE", "de-DE", "en-GB", "en-US", "es-ES", "fr-FR", "hi-IN", "id-ID", "it-IT", "ja-JP", "ko-KR", "nl-NL", "pl-PL", "pt-BR", "ru-RU", "th-TH", "tr-TR", "uk-UA", "vi-VN", "zh-CN", "zh-TW"].map { Locale.Language(identifier: $0) }
private func knows(_ l: Locale.Language) -> Bool { known.contains { $0.languageCode == l.languageCode } }

public struct TranslationError: LocalizedError, CustomStringConvertible, @unchecked Sendable {
    private let own: Int, says: String, cause: (any Error)?
    private init(_ n: Int, _ s: String) { (own, says, cause) = (n, s, nil) }
    public static let unsupportedSourceLanguage = Self(0, "The source language isn’t supported."), unsupportedTargetLanguage = Self(1, "The target language isn’t supported."), unsupportedLanguagePairing = Self(2, "Translation between these languages isn’t supported."), unableToIdentifyLanguage = Self(3, "The language couldn’t be identified.")
    public static let nothingToTranslate = Self(4, "There’s nothing to translate."), internalError = Self(5, "Unable to Translate"), alreadyCancelled = Self(6, "The session was cancelled."), notInstalled = Self(7, "The languages aren’t installed.")
    public static func ~= (a: Self, b: any Error) -> Bool { (b as? Self)?.own == a.own }
    public var errorDescription: String? { says }
    public var failureReason: String? { nil }
    public var description: String { says }
}
public final class LanguageAvailability: @unchecked Sendable {
    public enum Status: Hashable, Sendable { case installed, supported, unsupported }
    public init() {}
    public var supportedLanguages: [Locale.Language] { get async { known } }
    public func status(from a: Locale.Language, to b: Locale.Language?) async -> Status {
        let b = b ?? Locale.current.language
        return knows(a) && knows(b) && a.languageCode != b.languageCode ? .supported : .unsupported
    }
    public func status(for text: String, to b: Locale.Language?) async throws -> Status {
        guard !text.isEmpty else { throw TranslationError.nothingToTranslate }
        guard let found = NLLanguageRecognizer.dominantLanguage(for: text) else { throw TranslationError.unableToIdentifyLanguage }
        return await status(from: Locale.Language(identifier: found.rawValue), to: b)
    }
}
public final class TranslationSession: @unchecked Sendable {
    public struct Configuration: Equatable, Sendable {
        public var source: Locale.Language?, target: Locale.Language?
        public private(set) var version = 0
        public init(source: Locale.Language? = nil, target: Locale.Language? = nil) { (self.source, self.target) = (source, target) }
        /// The same languages once more, for another text
        public mutating func invalidate() { version += 1 }
    }
    public struct Request: Equatable, Sendable { public var sourceText: String, clientIdentifier: String?; public init(sourceText: String, clientIdentifier: String? = nil) { (self.sourceText, self.clientIdentifier) = (sourceText, clientIdentifier) } }
    public struct Response: Equatable, Sendable { public let sourceLanguage: Locale.Language, targetLanguage: Locale.Language, sourceText: String, targetText: String, clientIdentifier: String?; public init(sourceLanguage: Locale.Language, targetLanguage: Locale.Language, sourceText: String, targetText: String, clientIdentifier: String? = nil) { (self.sourceLanguage, self.targetLanguage, self.sourceText, self.targetText, self.clientIdentifier) = (sourceLanguage, targetLanguage, sourceText, targetText, clientIdentifier) } }
    public struct BatchResponse: AsyncSequence, Sendable {
        public typealias Element = Response
        let why: TranslationError
        public struct AsyncIterator: AsyncIteratorProtocol { var why: TranslationError?; public mutating func next() async throws -> Response? { guard let w = why else { return nil }; why = nil; throw w } }
        public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(why: why) }
    }
    public let sourceLanguage: Locale.Language?, targetLanguage: Locale.Language?
    private var ended = false
    public init(installedSource a: Locale.Language, target b: Locale.Language? = nil) { (sourceLanguage, targetLanguage) = (a, b) }
    @_spi(Modules) public init(_own c: Configuration) { (sourceLanguage, targetLanguage) = (c.source, c.target) }
    public var isReady: Bool { get async { false } }
    public var canRequestDownloads: Bool { false }
    private func refusal(_ texts: [String]) -> TranslationError {
        if ended { return .alreadyCancelled }
        if texts.allSatisfy({ $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) { return .nothingToTranslate }
        if let a = sourceLanguage, !knows(a) { return .unsupportedSourceLanguage }
        if let b = targetLanguage, !knows(b) { return .unsupportedTargetLanguage }
        _noted("Translation: nothing is translated here, as in a simulator")
        return .internalError
    }
    public func prepareTranslation() async throws { throw refusal(["a"]) }
    public func translate(_ s: String) async throws -> Response { throw refusal([s]) }
    public func translations(from r: [Request]) async throws -> [Response] { if r.isEmpty { return [] }; throw refusal(r.map(\.sourceText)) }
    public func translate(batch r: [Request]) -> BatchResponse { BatchResponse(why: refusal(r.map(\.sourceText))) }
    public func cancel() { ended = true }
}
