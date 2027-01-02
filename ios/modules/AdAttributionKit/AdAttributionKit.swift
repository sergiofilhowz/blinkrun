@_exported import Foundation

// Telling an advertiser that its picture brought somebody here. Nothing was ever advertised on a simulator: a postback isn't taken, a picture that isn't signed can't be shown.

public enum AdAttributionKitError: Error, Sendable { case malformedImpression, signatureVerificationFailed, invalidAdvertisedItemIdentifier, unsupported, internalError, impressionNotFound }
public enum CoarseConversionValue: String, Codable, Hashable, Sendable { case low, medium, high }
public struct Postback: Sendable {
    public static func updateConversionValue(_ v: Int, coarseConversionValue c: CoarseConversionValue, lockPostback: Bool) async throws { _noted("a value for an advertiser, which nobody hears") }
    public static func updateConversionValue(_ v: Int, lockPostback: Bool) async throws { _noted("a value for an advertiser, which nobody hears") }
}
public struct AppImpression: Sendable {
    public static var isSupported: Bool { false }
    public init(compactJWS s: String) async throws { throw AdAttributionKitError.malformedImpression }
    public func handleTap() async throws {}
    public func beginView() async throws {}
    public func endView() async throws {}
}
