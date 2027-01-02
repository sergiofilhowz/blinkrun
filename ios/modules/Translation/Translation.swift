@_exported import Foundation

// Apple's translator. It doesn't work in a simulator: languages can be asked for there, but none of them goes with another, and nothing is translated.

private let known = ["ar-AE", "ar-SA", "da-DK", "de-AT", "de-CH", "de-DE", "en-AU", "en-CA", "en-GB", "en-IE", "en-IN", "en-NZ", "en-SG", "en-US", "en-ZA", "es-CL", "es-ES", "es-MX", "es-US", "fi-FI", "fr-BE", "fr-CA", "fr-CH", "fr-FR", "he-IL", "hi-IN", "id-ID", "it-CH", "it-IT", "ja-JP", "ko-KR", "ms-MY", "nb-NO", "nl-BE", "nl-NL", "pl-PL", "pt-BR", "pt-PT", "ru-RU", "sv-SE", "th-TH", "tr-TR", "uk-UA", "vi-VN", "zh-CN", "zh-HK", "zh-TW"].map { Locale.Language(identifier: $0) }

public struct TranslationError: LocalizedError, Sendable {
    enum Cause { case unsupportedSourceLanguage, unsupportedTargetLanguage, unsupportedLanguagePairing, unableToIdentifyLanguage, nothingToTranslate, internalError, alreadyCancelled, notInstalled }
    let cause: Cause
    var sourceLanguage: Locale.Language?, targetLanguage: Locale.Language?
    public static let unsupportedSourceLanguage = Self(cause: .unsupportedSourceLanguage), unsupportedTargetLanguage = Self(cause: .unsupportedTargetLanguage), unsupportedLanguagePairing = Self(cause: .unsupportedLanguagePairing), unableToIdentifyLanguage = Self(cause: .unableToIdentifyLanguage)
    public static let nothingToTranslate = Self(cause: .nothingToTranslate), internalError = Self(cause: .internalError), alreadyCancelled = Self(cause: .alreadyCancelled), notInstalled = Self(cause: .notInstalled)
    public static func ~= (a: Self, b: any Error) -> Bool { (b as? Self)?.cause == a.cause }
    public var errorDescription: String? { cause == .nothingToTranslate ? "Translation Request Empty" : "Unable to Translate" }
    public var failureReason: String? {
        switch cause {
        case .unsupportedSourceLanguage: "Translation from this language is not supported. Please try another language."
        case .unsupportedTargetLanguage: "Translation into this language is not supported. Please try another language."
        case .unsupportedLanguagePairing: "This language pairing is not supported."
        case .unableToIdentifyLanguage: "The language could not be automatically detected."
        case .nothingToTranslate: "Please provide text to translate and try again."
        case .internalError: "Something went wrong. Please try again later."
        case .alreadyCancelled: "The session was cancelled."
        case .notInstalled: "The languages are not installed."
        }
    }
}
public final class LanguageAvailability: @unchecked Sendable {
    public enum Status: Hashable, Sendable { case installed, supported, unsupported }
    public init() {}
    public var supportedLanguages: [Locale.Language] { get async { known } }
    public func status(from a: Locale.Language, to b: Locale.Language?) async -> Status { .unsupported }
    public func status(for text: String, to b: Locale.Language?) async throws -> Status { .unsupported }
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
        _noted("Translation: nothing is translated here, as in a simulator")
        return TranslationError(cause: .unsupportedLanguagePairing, sourceLanguage: sourceLanguage, targetLanguage: targetLanguage)
    }
    public func prepareTranslation() async throws { throw refusal(["a"]) }
    public func translate(_ s: String) async throws -> Response { throw refusal([s]) }
    public func translations(from r: [Request]) async throws -> [Response] { throw refusal(r.map(\.sourceText)) }
    public func translate(batch r: [Request]) -> BatchResponse { BatchResponse(why: refusal(r.map(\.sourceText))) }
    public func cancel() { ended = true }
}
