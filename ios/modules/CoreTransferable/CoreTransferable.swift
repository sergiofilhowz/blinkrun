import Combine
@_exported import Foundation
@_exported import UniformTypeIdentifiers

// What can be carried from one place to another, and by which ways: as bytes of a type, as a file, or as something else that can.

public protocol Transferable: Sendable {
    associatedtype Representation: TransferRepresentation
    @TransferRepresentationBuilder<Self> static var transferRepresentation: Representation { get }
}
public protocol TransferRepresentation<Item>: Sendable {
    associatedtype Item: Transferable
    /// Another one, or `Never` for those that are made here.
    associatedtype Body
    @TransferRepresentationBuilder<Item> var body: Body { get }
}
extension TransferRepresentation where Body == Never { public var body: Never { fatalError() } }
@resultBuilder public struct TransferRepresentationBuilder<Item: Transferable> {
    public static func buildExpression<E: TopLevelEncoder, D: TopLevelDecoder>(_ r: CodableRepresentation<Item, E, D>) -> CodableRepresentation<Item, E, D> where Item: Codable, E.Output == Data, D.Input == Data { r }
    public static func buildExpression<R: TransferRepresentation>(_ r: R) -> R where R.Item == Item { r }
    public static func buildBlock<R: TransferRepresentation>(_ r: R) -> R where R.Item == Item { r }
    public static func buildBlock<each R: TransferRepresentation>(_ r: repeat each R) -> TupleTransferRepresentation<Item, (repeat each R)> {
        var all: [Way] = []
        repeat all += ways(of: each r)
        return TupleTransferRepresentation(all: all)
    }
}

/// One way for a thing to go, whatever it is, the values untyped.
struct Way: Sendable {
    var type: UTType, visibility = NSItemProviderRepresentationVisibility.all
    /// Nil where it only goes the other way.
    var give: (@Sendable (Any) async throws -> Data)?, file: (@Sendable (Any) async throws -> SentTransferredFile)?
    var take: (@Sendable (Data) async throws -> Any)?, open: (@Sendable (ReceivedTransferredFile) async throws -> Any)?
    var may: @Sendable (Any) -> Bool = { _ in true }, name: (@Sendable (Any) -> String?)?
    /// Whether a file is wanted where it is, and not as a copy.
    var inPlace = false
    var gives: Bool { give != nil || file != nil }
    var takes: Bool { take != nil || open != nil }
}
protocol Ways { var ways: [Way] { get } }
func ways<R: TransferRepresentation>(of r: R) -> [Way] {
    if let own = r as? any Ways { return own.ways }
    guard let more = r.body as? any TransferRepresentation else { unready("the transfer representation \(R.self)") }
    return ways(of: more)
}

public struct TupleTransferRepresentation<Item: Transferable, Value>: TransferRepresentation, Ways { let all: [Way]; var ways: [Way] { all }; public typealias Body = Never }
public struct DataRepresentation<Item: Transferable>: TransferRepresentation, Ways {
    let ways: [Way]
    public typealias Body = Never
    public init(contentType: UTType, exporting: @escaping @Sendable (Item) async throws -> Data, importing: @escaping @Sendable (Data) async throws -> Item) { ways = [Way(type: contentType, give: { try await exporting($0 as! Item) }, take: { try await importing($0) })] }
    public init(exportedContentType: UTType, exporting: @escaping @Sendable (Item) async throws -> Data) { ways = [Way(type: exportedContentType, give: { try await exporting($0 as! Item) })] }
    public init(importedContentType: UTType, importing: @escaping @Sendable (Data) async throws -> Item) { ways = [Way(type: importedContentType, take: { try await importing($0) })] }
}
public struct CodableRepresentation<Item: Transferable & Codable, Encoder: TopLevelEncoder, Decoder: TopLevelDecoder>: TransferRepresentation, Ways where Encoder.Output == Data, Decoder.Input == Data {
    let ways: [Way]
    public typealias Body = Never
    public init(for: Item.Type = Item.self, contentType: UTType) where Encoder == JSONEncoder, Decoder == JSONDecoder { self.init(for: Item.self, contentType: contentType, encoder: JSONEncoder(), decoder: JSONDecoder()) }
    public init(for: Item.Type = Item.self, contentType: UTType, encoder: Encoder, decoder: Decoder) { ways = [Way(type: contentType, give: { try encoder.encode($0 as! Item) }, take: { try decoder.decode(Item.self, from: $0) })] }
}
public struct SentTransferredFile: Sendable { public let file: URL, allowAccessingOriginalFile: Bool; public init(_ file: URL, allowAccessingOriginalFile: Bool = false) { (self.file, self.allowAccessingOriginalFile) = (file, allowAccessingOriginalFile) } }
public struct ReceivedTransferredFile: Sendable { public let file: URL, isOriginalFile: Bool }
public struct FileRepresentation<Item: Transferable>: TransferRepresentation, Ways {
    let ways: [Way]
    public typealias Body = Never
    public init(contentType: UTType, shouldAttemptToOpenInPlace: Bool = false, exporting: @escaping @Sendable (Item) async throws -> SentTransferredFile, importing: @escaping @Sendable (ReceivedTransferredFile) async throws -> Item) {
        ways = [Way(type: contentType, file: { try await exporting($0 as! Item) }, open: { try await importing($0) }, inPlace: shouldAttemptToOpenInPlace)]
    }
    public init(exportedContentType: UTType, shouldAllowToOpenInPlace: Bool = false, exporting: @escaping @Sendable (Item) async throws -> SentTransferredFile) { ways = [Way(type: exportedContentType, file: { try await exporting($0 as! Item) })] }
    public init(importedContentType: UTType, shouldAttemptToOpenInPlace: Bool = false, importing: @escaping @Sendable (ReceivedTransferredFile) async throws -> Item) { ways = [Way(type: importedContentType, open: { try await importing($0) }, inPlace: shouldAttemptToOpenInPlace)] }
}
/// It goes as something else does.
public struct ProxyRepresentation<Item: Transferable, ProxyRepresentation: Transferable>: TransferRepresentation, Ways {
    let ways: [Way]
    public typealias Body = Never
    public init(exporting: @escaping @Sendable (Item) async throws -> ProxyRepresentation, importing: @escaping @Sendable (ProxyRepresentation) async throws -> Item) { ways = Self.through(exporting, importing) }
    public init(exporting: @escaping @Sendable (Item) async throws -> ProxyRepresentation) { ways = Self.through(exporting, nil) }
    public init(importing: @escaping @Sendable (ProxyRepresentation) async throws -> Item) { ways = Self.through(nil, importing) }
    private static func through(_ out: (@Sendable (Item) async throws -> ProxyRepresentation)?, _ back: (@Sendable (ProxyRepresentation) async throws -> Item)?) -> [Way] {
        ProxyRepresentation.ways.compactMap { way in
            var w = Way(type: way.type, visibility: way.visibility, inPlace: way.inPlace)
            if let out, let give = way.give { w.give = { try await give(try await out($0 as! Item)) } }
            if let out, let file = way.file { w.file = { try await file(try await out($0 as! Item)) } }
            if let back, let take = way.take { w.take = { try await back(try await take($0) as! ProxyRepresentation) } }
            if let back, let open = way.open { w.open = { try await back(try await open($0) as! ProxyRepresentation) } }
            return w.gives || w.takes ? w : nil
        }
    }
}
/// A representation with something more to say of its ways.
public struct ChangedTransferRepresentation<Item: Transferable>: TransferRepresentation, Ways { let ways: [Way]; public typealias Body = Never }
extension TransferRepresentation {
    private func changed(_ f: (inout Way) -> Void) -> ChangedTransferRepresentation<Item> { ChangedTransferRepresentation(ways: CoreTransferable.ways(of: self).map { var w = $0; f(&w); return w }) }
    public func exportingCondition(_ c: @escaping @Sendable (Item) -> Bool) -> some TransferRepresentation<Item> { changed { w in let was = w.may; w.may = { was($0) && c($0 as! Item) } } }
    public func suggestedFileName(_ n: String) -> some TransferRepresentation<Item> { changed { $0.name = { _ in n } } }
    public func suggestedFileName(_ f: @escaping @Sendable (Item) -> String?) -> some TransferRepresentation<Item> { changed { $0.name = { f($0 as! Item) } } }
    public func visibility(_ v: TransferRepresentationVisibility) -> some TransferRepresentation<Item> { changed { $0.visibility = v.own } }
}
public struct TransferRepresentationVisibility: Equatable, Sendable { let own: NSItemProviderRepresentationVisibility; public static let all = Self(own: .all), team = Self(own: .team), group = Self(own: .group), ownProcess = Self(own: .ownProcess) }

// MARK: What can by itself

extension String: Transferable { public static var transferRepresentation: some TransferRepresentation { DataRepresentation(contentType: .utf8PlainText, exporting: { Data($0.utf8) }, importing: { String(decoding: $0, as: UTF8.self) }) } }
extension Data: Transferable { public static var transferRepresentation: some TransferRepresentation { DataRepresentation(contentType: .data, exporting: { $0 }, importing: { $0 }) } }
extension URL: Transferable {
    private static func read(_ d: Data) throws -> URL { guard let u = URL(string: String(decoding: d, as: UTF8.self)) else { throw NothingToTake(type: "URL") }; return u }
    public static var transferRepresentation: some TransferRepresentation {
        func way(_ t: UTType) -> [Way] { ways(of: DataRepresentation<URL>(contentType: t, exporting: { Data($0.absoluteString.utf8) }, importing: { try read($0) })) }
        var file = way(.fileURL)
        file[0].may = { ($0 as! URL).isFileURL }
        return ChangedTransferRepresentation<URL>(ways: way(.url) + file)
    }
}
/// Its words only: what they look like isn't carried yet.
extension AttributedString: Transferable {
    public static var transferRepresentation: some TransferRepresentation { DataRepresentation(contentType: .utf8PlainText, exporting: { Data(String($0.characters).utf8) }, importing: { AttributedString(String(decoding: $0, as: UTF8.self)) }) }
}

// MARK: Item providers

struct NothingToTake: Error, CustomStringConvertible { let type: String; var description: String { "CoreTransferable client application error: Cannot import \(type).Either this type doesn't support import, or the source (e.g., pasteboard) contains no compatible content." } }
extension Transferable {
    static var ways: [Way] { CoreTransferable.ways(of: transferRepresentation) }
    /// The types that one of these can be made of, the best first.
    @_spi(Modules) public static var importedTypes: [UTType] { ways.filter(\.takes).map(\.type) }

    /// The types that one can be made into, the best first, for who may see them.
    public static func exportedContentTypes(visibility v: TransferRepresentationVisibility = .all) -> [UTType] { ways.filter { $0.gives && $0.visibility.rawValue <= v.own.rawValue }.map(\.type) }
    /// The same of this one, for which some ways may be shut
    public func exportedContentTypes(_ v: TransferRepresentationVisibility = .all) -> [UTType] { Self.ways.filter { $0.gives && $0.may(self) && $0.visibility.rawValue <= v.own.rawValue }.map(\.type) }
    public static func importedContentTypes() -> [UTType] { importedTypes }
    public func importedContentTypes() -> [UTType] { Self.importedTypes }
    public var suggestedFilename: String? { Self.ways.lazy.filter { $0.gives && $0.may(self) }.compactMap { $0.name?(self) }.first }
    private func way(_ t: UTType?) -> Way? { Self.ways.first { w in w.gives && w.may(self) && t.map { w.type.conforms(to: $0) } ?? true } }
    public func exported(as t: UTType?) async throws -> Data {
        guard let way = way(t) else { throw TransferableError.noType(t) }
        if let give = way.give { return try await give(self) }
        return try Data(contentsOf: try await way.file!(self).file)
    }
    /// As a new file of `folder`, which is the caller's then
    public func export(to folder: URL, contentType t: UTType?) async throws -> URL {
        guard let way = way(t) else { throw TransferableError.notExported }
        if let file = way.file {
            let from = try await file(self).file, to = folder.appendingPathComponent(way.name?(self) ?? from.lastPathComponent)
            try FileManager.default.copyItem(at: from, to: to)
            return to
        }
        let to = folder.appendingPathComponent(way.name?(self) ?? UUID().uuidString, conformingTo: way.type)
        try await way.give!(self).write(to: to)
        return to
    }
    /// The file is there for as long as `f` takes.
    public func withExportedFile<R>(contentType t: UTType?, fileHandler f: (URL) async throws -> R) async throws -> R {
        guard let way = way(t) else { throw TransferableError.notExported }
        if let file = way.file { return try await f(try await file(self).file) }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        return try await f(try await export(to: folder, contentType: t))
    }
    private static func way(for t: UTType?) throws -> Way {
        guard let way = ways.first(where: { w in w.takes && t.map { $0.conforms(to: w.type) } ?? true }) else { throw TransferableError.notImported }
        return way
    }
    public init(importing data: Data, contentType t: UTType?) async throws {
        let way = try Self.way(for: t)
        if let take = way.take { self = try await take(data) as! Self; return }
        let at = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, conformingTo: way.type)
        try data.write(to: at)
        defer { try? FileManager.default.removeItem(at: at) }
        self = try await way.open!(ReceivedTransferredFile(file: at, isOriginalFile: false)) as! Self
    }
    public init(importing url: URL, contentType t: UTType?) async throws {
        let way = try Self.way(for: t ?? UTType(filenameExtension: url.pathExtension))
        if let take = way.take { self = try await take(Data(contentsOf: url)) as! Self } else { self = try await way.open!(ReceivedTransferredFile(file: url, isOriginalFile: true)) as! Self }
    }
}
/// Its words are Apple's.
private enum TransferableError: Error, CustomStringConvertible {
    case noType(UTType?), notExported, notImported
    var description: String {
        "[CoreTransferable] " + switch self {
        case .noType(let t): "No content types conforming to \(t?.identifier ?? "public.item") found."
        case .notExported: "Exporting the item failed for an unknown reason."
        case .notImported: "Importing the item failed for an unknown reason."
        }
    }
}
extension Never: Transferable, TransferRepresentation {
    public typealias Item = Never
    public static var transferRepresentation: Never { fatalError() }
}
private struct Handed<T>: @unchecked Sendable { let it: T }
extension NSItemProvider {
    public func register<T: Transferable>(_ t: @autoclosure @escaping @Sendable () -> T) {
        let it = t()
        for way in T.ways where way.gives && way.may(it) {
            if suggestedName == nil { suggestedName = way.name?(it) }
            registerDataRepresentation(for: way.type, visibility: way.visibility) { done in
                let done = Handed(it: done)
                Task {
                    do {
                        if let give = way.give { done.it(try await give(it), nil) } else { done.it(try Data(contentsOf: try await way.file!(it).file), nil) }
                    } catch { done.it(nil, error) }
                }
                return nil
            }
        }
    }
    /// Whether one of these can be made of what it has.
    @_spi(Modules) public func carries<T: Transferable>(_ t: T.Type) -> Bool { T.ways.contains { $0.takes && hasItemConforming(to: $0.type) } }
    @discardableResult public func loadTransferable<T: Transferable>(type: T.Type, completionHandler done: @escaping @Sendable (Result<T, any Error>) -> Void) -> Progress {
        guard let way = T.ways.first(where: { $0.takes && hasItemConforming(to: $0.type) }) else { done(.failure(NothingToTake(type: "\(T.self)"))); return Progress(totalUnitCount: 1) }
        if let take = way.take {
            return loadDataRepresentation(for: way.type) { data, error in
                guard let data else { return done(.failure(error ?? NothingToTake(type: "\(T.self)"))) }
                Task { do { done(.success(try await take(data) as! T)) } catch { done(.failure(error)) } }
            }
        }
        return loadFileRepresentation(for: way.type, openInPlace: way.inPlace) { url, own, error in
            guard let url else { return done(.failure(error ?? NothingToTake(type: "\(T.self)"))) }
            // The file is there for as long as this runs, and who takes it may take longer.
            var at = url
            if !own {
                at = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true).appendingPathComponent(url.lastPathComponent)
                do { try FileManager.default.createDirectory(at: at.deletingLastPathComponent(), withIntermediateDirectories: true); try FileManager.default.copyItem(at: url, to: at) } catch { return done(.failure(error)) }
            }
            let kept = at
            Task { do { done(.success(try await way.open!(ReceivedTransferredFile(file: kept, isOriginalFile: own)) as! T)) } catch { done(.failure(error)) } }
        }
    }
}
