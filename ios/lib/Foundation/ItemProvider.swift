/// What can go to another app as bytes, in one of several types
public protocol NSItemProviderWriting: NSObjectProtocol {
    static var writableTypeIdentifiersForItemProvider: [String] { get }
    static func itemProviderVisibilityForRepresentation(withTypeIdentifier: String) -> NSItemProviderRepresentationVisibility
    var writableTypeIdentifiersForItemProvider: [String]? { get }
    func itemProviderVisibilityForRepresentation(withTypeIdentifier: String) -> NSItemProviderRepresentationVisibility
    func loadData(withTypeIdentifier: String, forItemProviderCompletionHandler: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress?
}
extension NSItemProviderWriting {
    public static func itemProviderVisibilityForRepresentation(withTypeIdentifier: String) -> NSItemProviderRepresentationVisibility { .all }
    public var writableTypeIdentifiersForItemProvider: [String]? { nil }
    public func itemProviderVisibilityForRepresentation(withTypeIdentifier t: String) -> NSItemProviderRepresentationVisibility { Self.itemProviderVisibilityForRepresentation(withTypeIdentifier: t) }
}
/// What can be made of such bytes
public protocol NSItemProviderReading: NSObjectProtocol {
    static var readableTypeIdentifiersForItemProvider: [String] { get }
    static func object(withItemProviderData: Data, typeIdentifier: String) throws -> Self
}
@_foreign public enum NSItemProviderRepresentationVisibility: Int, Sendable { case all, team = 1, group, ownProcess }
@_foreign public struct NSItemProviderFileOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let openInPlace = Self(rawValue: 1) }

/// What an app offers and takes when it copies, drags or opens.
open class NSItemProvider: NSObject, NSCopying, @unchecked Sendable {
    public typealias Done = @Sendable (Data?, (any Error)?) -> Void
    @_foreign public enum ErrorCode: Int, Sendable { case unknownError = -1, itemUnavailableError = -1000, unexpectedValueClassError = -1100, unavailableCoercionError = -1200 }
    public static let errorDomain = "NSItemProviderErrorDomain"
    open var suggestedName: String?
    private var types: [(id: String, load: (@escaping Done) -> Progress?)] = []
    private var file: URL?
    /// Its type is asked for when somebody wants it: who knows the types may come after the file.
    private func file(as id: String) -> URL? { file.flatMap { Self.conforms(Self.typeOfFile($0), id) ? $0 : nil } }
    /// Whoever asks for what was put in gets it as it is.
    private var objects: [Any] = []

    public override init() {}
    public convenience init(object: any NSItemProviderWriting) { self.init(); registerObject(object, visibility: .all) }
    public convenience init(item: (any NSSecureCoding)?, typeIdentifier: String?) {
        self.init()
        let bytes = item as? Data ?? (item as? String).map { Data($0.utf8) } ?? (item as? URL).map { Data($0.absoluteString.utf8) }
        registerDataRepresentation(forTypeIdentifier: typeIdentifier ?? "public.data") { $0(bytes, nil); return nil }
    }
    public convenience init?(contentsOf url: URL!) {
        guard let url, FileManager.default.fileExists(atPath: url.path) else { return nil }
        self.init()
        suggestedName = url.lastPathComponent
        file = url
    }
    /// Set by UniformTypeIdentifiers: which type a file's name says, and which types another one is.
    nonisolated(unsafe) public static var typeOfFile: (URL) -> String = { _ in "public.data" }
    nonisolated(unsafe) public static var conforms: (String, String) -> Bool = { $0 == $1 }
    open func copy(with zone: NSZone? = nil) -> Any { let p = NSItemProvider(); (p.suggestedName, p.types, p.file, p.objects) = (suggestedName, types, file, objects); return p }

    open func registerObject(_ o: any NSItemProviderWriting, visibility v: NSItemProviderRepresentationVisibility) {
        objects.append(o)
        for id in o.writableTypeIdentifiersForItemProvider ?? type(of: o).writableTypeIdentifiersForItemProvider { registerDataRepresentation(forTypeIdentifier: id, visibility: o.itemProviderVisibilityForRepresentation(withTypeIdentifier: id)) { o.loadData(withTypeIdentifier: id, forItemProviderCompletionHandler: $0) } }
    }
    /// One that is only made once somebody wants it
    open func registerObject(ofClass c: any NSItemProviderWriting.Type, visibility: NSItemProviderRepresentationVisibility, loadHandler make: @escaping @Sendable (@escaping ((any NSItemProviderWriting)?, (any Error)?) -> Void) -> Progress?) {
        for id in c.writableTypeIdentifiersForItemProvider { registerDataRepresentation(forTypeIdentifier: id, visibility: visibility) { done in make { o, e in if let o { _ = o.loadData(withTypeIdentifier: id, forItemProviderCompletionHandler: done) } else { done(nil, e) } } } }
    }
    open func registerDataRepresentation(forTypeIdentifier id: String, visibility: NSItemProviderRepresentationVisibility = .all, loadHandler: @escaping (@escaping Done) -> Progress?) { types.append((id, loadHandler)) }
    open func registerFileRepresentation(forTypeIdentifier id: String, fileOptions: NSItemProviderFileOptions = [], visibility: NSItemProviderRepresentationVisibility = .all, loadHandler: @escaping (@escaping (URL?, Bool, (any Error)?) -> Void) -> Progress?) {
        types.append((id, { done in loadHandler { url, _, error in done(url.flatMap { try? Data(contentsOf: $0) }, error) } }))
    }
    open func registerItem(forTypeIdentifier id: String, loadHandler: @escaping (((any NSSecureCoding)?, (any Error)?) -> Void, AnyClass, [AnyHashable: Any]) -> Void) {
        types.append((id, { done in loadHandler({ i, e in done(i as? Data ?? (i as? String).map { Data($0.utf8) } ?? (i as? URL).map { Data($0.absoluteString.utf8) }, e) }, NSObject.self, [:]); return nil }))
    }
    open var registeredTypeIdentifiers: [String] { (file.map { [Self.typeOfFile($0)] } ?? []) + types.map(\.id) }
    open func registeredTypeIdentifiers(fileOptions o: NSItemProviderFileOptions) -> [String] { o.contains(.openInPlace) ? file.map { [Self.typeOfFile($0)] } ?? [] : registeredTypeIdentifiers }
    open func hasItemConformingToTypeIdentifier(_ id: String) -> Bool { registeredTypeIdentifiers.contains { Self.conforms($0, id) } }
    open func hasRepresentationConforming(toTypeIdentifier id: String, fileOptions: NSItemProviderFileOptions = []) -> Bool { registeredTypeIdentifiers(fileOptions: fileOptions).contains { Self.conforms($0, id) } }

    /// Nobody hears of it in the same breath, and never on the main thread.
    private func later(_ f: @escaping @Sendable () -> Void) { DispatchQueue.global().async(execute: f) }
    private static func none(_ id: String) -> NSError { NSError(domain: errorDomain, code: ErrorCode.itemUnavailableError.rawValue, userInfo: [NSLocalizedDescriptionKey: "Cannot load representation of type \(id)"]) }
    @discardableResult open func loadDataRepresentation(forTypeIdentifier id: String, completionHandler done: @escaping Done) -> Progress {
        let progress = Progress(totalUnitCount: 1)
        nonisolated(unsafe) let file = file(as: id), one = types.first { Self.conforms($0.id, id) }
        later {
            if let file { done(try? Data(contentsOf: file), nil) } else if let one { _ = one.load { d, e in done(d, d == nil ? e ?? Self.none(id) : nil) } } else { done(nil, Self.none(id)) }
            progress.completedUnitCount = 1
        }
        return progress
    }
    @discardableResult open func loadFileRepresentation(forTypeIdentifier id: String, completionHandler done: @escaping @Sendable (URL?, (any Error)?) -> Void) -> Progress {
        let name = suggestedName ?? "file"
        return loadDataRepresentation(forTypeIdentifier: id) { data, error in
            guard let data else { return done(nil, error) }
            let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true), to = folder.appendingPathComponent(name)
            defer { try? FileManager.default.removeItem(at: folder) }
            do {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                try data.write(to: to)
                done(to, nil)
            } catch { done(nil, error) }
        }
    }
    @discardableResult open func loadInPlaceFileRepresentation(forTypeIdentifier id: String, completionHandler done: @escaping @Sendable (URL?, Bool, (any Error)?) -> Void) -> Progress {
        if let file = file(as: id) { later { done(file, true, nil) }; return Progress(totalUnitCount: 1) }
        return loadFileRepresentation(forTypeIdentifier: id) { done($0, false, $1) }
    }
    /// A link as a link, words as words, and bytes of everything else
    open func loadItem(forTypeIdentifier id: String, options: [AnyHashable: Any]? = nil, completionHandler done: (((any NSSecureCoding)?, (any Error)?) -> Void)? = nil) {
        nonisolated(unsafe) let done = done
        if let file = file(as: id) { return later { done?(file as NSURL, nil) } }
        let real = types.first { Self.conforms($0.id, id) }?.id ?? id
        loadDataRepresentation(forTypeIdentifier: id) { d, e in
            guard let d else { done?(nil, e); return }
            let words = String(decoding: d, as: UTF8.self)
            done?(Self.conforms(real, "public.url") ? NSURL(string: words) : Self.conforms(real, "public.plain-text") ? words as NSString : d as NSData, nil)
        }
    }
    public func loadItem(forTypeIdentifier id: String, options: [AnyHashable: Any]? = nil) async throws -> any NSSecureCoding {
        try await withCheckedThrowingContinuation { k in loadItem(forTypeIdentifier: id, options: options) { i, e in nonisolated(unsafe) let i = i; if let i { k.resume(returning: i) } else { k.resume(throwing: e ?? Self.none(id)) } } }
    }

    open func canLoadObject(ofClass c: any NSItemProviderReading.Type) -> Bool { objects.contains { type(of: $0) == c } || c.readableTypeIdentifiersForItemProvider.contains(where: hasItemConformingToTypeIdentifier) }
    public func canLoadObject<T>(ofClass: T.Type) -> Bool where T: _ObjectiveCBridgeable, T._ObjectiveCType: NSItemProviderReading { canLoadObject(ofClass: T._ObjectiveCType.self) }
    @discardableResult open func loadObject(ofClass c: any NSItemProviderReading.Type, completionHandler done: @escaping @Sendable ((any NSItemProviderReading)?, (any Error)?) -> Void) -> Progress {
        nonisolated(unsafe) let own = objects.first { type(of: $0) == c } as? any NSItemProviderReading
        if let own { later { done(own, nil) }; return Progress(totalUnitCount: 1) }
        guard let id = c.readableTypeIdentifiersForItemProvider.first(where: hasItemConformingToTypeIdentifier) else {
            later { done(nil, NSError(domain: Self.errorDomain, code: ErrorCode.unavailableCoercionError.rawValue, userInfo: [NSLocalizedDescriptionKey: "Could not coerce an item to class \(c)"])) }
            return Progress(totalUnitCount: 1)
        }
        let real = registeredTypeIdentifiers.first { Self.conforms($0, id) } ?? id
        return loadDataRepresentation(forTypeIdentifier: id) { data, error in
            guard let data else { return done(nil, error) }
            do { done(try c.object(withItemProviderData: data, typeIdentifier: real), nil) } catch { done(nil, error) }
        }
    }
    @discardableResult public func loadObject<T>(ofClass: T.Type, completionHandler done: @escaping @Sendable (T?, (any Error)?) -> Void) -> Progress where T: _ObjectiveCBridgeable, T._ObjectiveCType: NSItemProviderReading {
        loadObject(ofClass: T._ObjectiveCType.self) { o, e in done(o.flatMap { ($0 as? T._ObjectiveCType).map { T._unconditionallyBridgeFromObjectiveC($0) } }, e) }
    }
}

// MARK: What goes by itself

extension NSString: NSItemProviderWriting, NSItemProviderReading {
    public class var writableTypeIdentifiersForItemProvider: [String] { ["public.utf8-plain-text"] }
    public func loadData(withTypeIdentifier: String, forItemProviderCompletionHandler done: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress? { done(Data((self as String).utf8), nil); return nil }
    public class var readableTypeIdentifiersForItemProvider: [String] { ["public.utf8-plain-text", "public.plain-text", "public.text", "public.url"] }
    public class func object(withItemProviderData d: Data, typeIdentifier: String) throws -> Self { self.init(string: String(decoding: d, as: UTF8.self)) }
}
extension NSURL: NSItemProviderWriting, NSItemProviderReading {
    public class var writableTypeIdentifiersForItemProvider: [String] { ["public.url"] }
    public var writableTypeIdentifiersForItemProvider: [String]? { [isFileURL ? "public.file-url" : "public.url"] }
    public func loadData(withTypeIdentifier: String, forItemProviderCompletionHandler done: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress? { done(Data((absoluteString ?? "").utf8), nil); return nil }
    public class var readableTypeIdentifiersForItemProvider: [String] { ["public.url"] }
    public class func object(withItemProviderData d: Data, typeIdentifier: String) throws -> Self {
        guard let u = self.init(string: String(decoding: d, as: UTF8.self)) else { throw NSError(domain: NSItemProvider.errorDomain, code: NSItemProvider.ErrorCode.unavailableCoercionError.rawValue) }
        return u
    }
}
extension NSAttributedString: NSItemProviderWriting, NSItemProviderReading {
    public class var writableTypeIdentifiersForItemProvider: [String] { ["public.utf8-plain-text"] }
    public func loadData(withTypeIdentifier: String, forItemProviderCompletionHandler done: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress? { done(Data(string.utf8), nil); return nil }
    public class var readableTypeIdentifiersForItemProvider: [String] { ["public.utf8-plain-text", "public.plain-text"] }
    public class func object(withItemProviderData d: Data, typeIdentifier: String) throws -> Self { self.init(string: String(decoding: d, as: UTF8.self)) }
}
