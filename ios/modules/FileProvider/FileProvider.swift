@_exported import Foundation
@_exported import UniformTypeIdentifiers

// Files of a service that the Files app shows. There is no Files app that would ask for them: a domain can't be added, and an extension is never called.

public let NSFileProviderErrorDomain = "NSFileProviderErrorDomain"
public struct NSFileProviderError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { NSFileProviderErrorDomain }
    @_foreign("NSFileProviderErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = NSFileProviderError; case notAuthenticated = -1000, filenameCollision = -1001, syncAnchorExpired = -1002, insufficientQuota = -1003, serverUnreachable = -1004, noSuchItem = -1005, versionOutOfDate = -1006, directoryNotEmpty = -1007, providerNotFound = -2001, cannotSynchronize = -2005 }
}
public struct NSFileProviderItemIdentifier: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ s: String) { rawValue = s }; public static let rootContainer = Self("NSFileProviderRootContainerItemIdentifier"), workingSet = Self("NSFileProviderWorkingSetContainerItemIdentifier"), trashContainer = Self("NSFileProviderTrashContainerItemIdentifier") }
public struct NSFileProviderDomainIdentifier: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ s: String) { rawValue = s } }
public struct NSFileProviderItemCapabilities: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let allowsReading = Self(rawValue: 1), allowsWriting = Self(rawValue: 2), allowsReparenting = Self(rawValue: 4), allowsRenaming = Self(rawValue: 8), allowsTrashing = Self(rawValue: 16), allowsDeleting = Self(rawValue: 32), allowsAddingSubItems = Self(rawValue: 2), allowsContentEnumerating = Self(rawValue: 1) }
public struct NSFileProviderItemVersion: Sendable { public let contentVersion: Data, metadataVersion: Data; public init(contentVersion c: Data, metadataVersion m: Data) { (contentVersion, metadataVersion) = (c, m) } }
public struct NSFileProviderPage: RawRepresentable, Hashable, Sendable { public let rawValue: Data; public init(rawValue: Data) { self.rawValue = rawValue }; public init(_ d: Data) { rawValue = d }; public static let initialPageSortedByDate = Self(Data("date".utf8)), initialPageSortedByName = Self(Data("name".utf8)) }
public struct NSFileProviderSyncAnchor: RawRepresentable, Hashable, Sendable { public let rawValue: Data; public init(rawValue: Data) { self.rawValue = rawValue }; public init(_ d: Data) { rawValue = d } }
public protocol NSFileProviderItemProtocol: NSObjectProtocol { var itemIdentifier: NSFileProviderItemIdentifier { get }; var parentItemIdentifier: NSFileProviderItemIdentifier { get }; var filename: String { get }; var contentType: UTType { get }; var capabilities: NSFileProviderItemCapabilities { get }; var documentSize: NSNumber? { get }; var itemVersion: NSFileProviderItemVersion { get } }
extension NSFileProviderItemProtocol { public var contentType: UTType { .data }; public var capabilities: NSFileProviderItemCapabilities { .allowsReading }; public var documentSize: NSNumber? { nil }; public var itemVersion: NSFileProviderItemVersion { NSFileProviderItemVersion(contentVersion: Data(), metadataVersion: Data()) } }
public typealias NSFileProviderItem = any NSFileProviderItemProtocol
public protocol NSFileProviderEnumerationObserver: NSObjectProtocol { func didEnumerate(_ i: [any NSFileProviderItemProtocol]); func finishEnumerating(upTo: NSFileProviderPage?); func finishEnumeratingWithError(_ e: any Error) }
public protocol NSFileProviderEnumerator: NSObjectProtocol { func invalidate(); func enumerateItems(for o: any NSFileProviderEnumerationObserver, startingAt: NSFileProviderPage) }
open class NSFileProviderDomain: NSObject, @unchecked Sendable { public let identifier: NSFileProviderDomainIdentifier, displayName: String; public init(identifier i: NSFileProviderDomainIdentifier, displayName d: String) { (identifier, displayName) = (i, d) }; public init(identifier i: NSFileProviderDomainIdentifier, displayName d: String, pathRelativeToDocumentStorage: String) { (identifier, displayName) = (i, d) } }
open class NSFileProviderRequest: NSObject, @unchecked Sendable { override init() {} }
open class NSFileProviderManager: NSObject, @unchecked Sendable {
    private static let only = NSFileProviderManager()
    private override init() {}
    open class var `default`: NSFileProviderManager { only }
    public convenience init?(for d: NSFileProviderDomain) { return nil }
    private static var none: NSFileProviderError { NSFileProviderError(.providerNotFound) }
    open var documentStorageURL: URL { FileManager.default.temporaryDirectory.appendingPathComponent("File Provider Storage") }
    open class func add(_ d: NSFileProviderDomain, completionHandler f: @escaping ((any Error)?) -> Void) { DispatchQueue.main.async { f(none) } }
    open class func add(_ d: NSFileProviderDomain) async throws { throw none }
    open class func remove(_ d: NSFileProviderDomain, completionHandler f: @escaping ((any Error)?) -> Void) { DispatchQueue.main.async { f(none) } }
    open class func remove(_ d: NSFileProviderDomain) async throws { throw none }
    open class func getDomainsWithCompletionHandler(_ f: @escaping ([NSFileProviderDomain], (any Error)?) -> Void) { DispatchQueue.main.async { f([], nil) } }
    open class func domains() async throws -> [NSFileProviderDomain] { [] }
    open func signalEnumerator(for i: NSFileProviderItemIdentifier, completionHandler f: @escaping ((any Error)?) -> Void) { DispatchQueue.main.async { f(Self.none) } }
}
open class NSFileProviderExtension: NSObject, @unchecked Sendable {
    public override init() {}
    open func item(for i: NSFileProviderItemIdentifier) throws -> any NSFileProviderItemProtocol { throw NSFileProviderError(.noSuchItem) }
    open func urlForItem(withPersistentIdentifier i: NSFileProviderItemIdentifier) -> URL? { nil }
    open func persistentIdentifierForItem(at u: URL) -> NSFileProviderItemIdentifier? { nil }
    open func providePlaceholder(at u: URL, completionHandler f: @escaping ((any Error)?) -> Void) { f(nil) }
    open func startProvidingItem(at u: URL, completionHandler f: (((any Error)?) -> Void)? = nil) { f?(nil) }
    open func itemChanged(at u: URL) {}
    open func stopProvidingItem(at u: URL) {}
    open func enumerator(for i: NSFileProviderItemIdentifier) throws -> any NSFileProviderEnumerator { throw NSFileProviderError(.noSuchItem) }
}

extension NSNotification.Name {
    public static let fileProviderDomainDidChange = Self("NSFileProviderDomainDidChange"), fileProviderMaterializedSetDidChange = Self("NSFileProviderMaterializedSetDidChange"), fileProviderPendingSetDidChange = Self("NSFileProviderPendingSetDidChange")
}
extension NSError {
    public class func fileProviderErrorForCollision(with item: NSFileProviderItem) -> NSError { NSError(domain: NSFileProviderErrorDomain, code: NSFileProviderError.Code.filenameCollision.rawValue, userInfo: ["NSFileProviderErrorCollidingItem": item]) }
    public class func fileProviderErrorForNonExistentItem(withIdentifier i: NSFileProviderItemIdentifier) -> NSError { NSError(domain: NSFileProviderErrorDomain, code: NSFileProviderError.Code.noSuchItem.rawValue, userInfo: ["NSFileProviderErrorNonExistentItemIdentifier": i.rawValue]) }
}
