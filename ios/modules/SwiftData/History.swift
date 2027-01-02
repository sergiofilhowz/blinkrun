// What was done to a container, save by save: for widgets, for servers, for whoever wasn't there

import CoreData

public protocol HistoryToken: Comparable, Hashable, Codable, Identifiable, Sendable { associatedtype TokenType: Codable, Hashable; var tokenValue: TokenType? { get }; var storeIdentifier: String { get } }
extension HistoryToken { public var id: Int { hashValue } }
public struct DefaultHistoryToken: HistoryToken {
    public let tokenValue: [String: Int64]?
    public var storeIdentifier: String { tokenValue?.keys.sorted().first ?? "" }
    public static func < (a: Self, b: Self) -> Bool { let y = b.tokenValue ?? [:]; return (a.tokenValue ?? [:]).contains { $1 < y[$0] ?? 0 } }
}

public protocol HistoryTransaction<TokenType>: Hashable, Identifiable, Sendable {
    associatedtype TokenType: HistoryToken
    associatedtype TransactionIdentifier: Comparable, Hashable, Sendable
    var transactionIdentifier: TransactionIdentifier { get }
    var author: String? { get }
    var changes: [HistoryChange] { get }
    var storeIdentifier: String { get }
    var timestamp: Date { get }
    var token: TokenType { get }
}
extension HistoryTransaction { public var id: TransactionIdentifier { transactionIdentifier } }
public struct DefaultHistoryTransaction: HistoryTransaction {
    public let author: String?, bundleIdentifier: String, processIdentifier: String, storeIdentifier: String, timestamp: Date, token: DefaultHistoryToken, transactionIdentifier: Int64, changes: [HistoryChange]
    public var id: Int64 { transactionIdentifier }
    init(_ t: NSPersistentHistoryTransaction) {
        (author, bundleIdentifier, processIdentifier, storeIdentifier, timestamp) = (t.author, t.bundleID, t.processID, t.storeID, t.timestamp)
        (token, transactionIdentifier) = (DefaultHistoryToken(tokenValue: t.token._numbers.mapValues { Int64($0) }), t.transactionNumber)
        changes = (t.changes ?? []).compactMap { c in
            guard let type = c.changedObjectID.entity._modelType as? any PersistentModel.Type else { return nil }
            return Self.change(c, type, t.transactionNumber)
        }
    }
    private static func change<T: PersistentModel>(_ c: NSPersistentHistoryChange, _ t: T.Type, _ n: Int64) -> HistoryChange {
        let who = PersistentIdentifier(c.changedObjectID)
        switch c.changeType {
        case .insert: return .insert(DefaultHistoryInsert<T>(changeIdentifier: c.changeID, changedPersistentIdentifier: who, transactionIdentifier: n))
        case .update:
            let named = Set((c.updatedProperties ?? []).map(\.name)), paths = T._$model.all.filter { named.contains($0.name) }.compactMap { $0.path as? PartialKeyPath<T> }
            return .update(DefaultHistoryUpdate<T>(changeIdentifier: c.changeID, changedPersistentIdentifier: who, transactionIdentifier: n, updatedAttributes: paths))
        case .delete:
            var left: [(PartialKeyPath<T>, Any)] = []
            for f in T._$model.all { if let p = f.path as? PartialKeyPath<T>, let v = c.tombstone?[f.name] { left.append((p, f.back(v))) } }
            return .delete(DefaultHistoryDelete<T>(changeIdentifier: c.changeID, changedPersistentIdentifier: who, transactionIdentifier: n, tombstone: HistoryTombstone(all: left)))
        }
    }
    public static func == (a: Self, b: Self) -> Bool { a.token == b.token && a.storeIdentifier == b.storeIdentifier }
    public func hash(into h: inout Hasher) { h.combine(token) }
}
extension _Field {
    /// A value of this variable's type from what a store says plainly
    func back(_ v: Any) -> Any {
        if let t = bare as? any _Plain.Type { return t.init(_kept: _Kept(loose: v)) }
        return v
    }
}

public protocol HistoryInsert<Model>: Hashable, Sendable { associatedtype Model: PersistentModel; associatedtype ChangeIdentifier: Comparable, Hashable, Sendable; associatedtype TransactionIdentifier: Comparable, Hashable, Sendable; var changeIdentifier: ChangeIdentifier { get }; var changedPersistentIdentifier: PersistentIdentifier { get }; var transactionIdentifier: TransactionIdentifier { get } }
public protocol HistoryUpdate<Model>: Hashable, Sendable { associatedtype Model: PersistentModel; associatedtype ChangeIdentifier: Comparable, Hashable, Sendable; associatedtype TransactionIdentifier: Comparable, Hashable, Sendable; var changeIdentifier: ChangeIdentifier { get }; var changedPersistentIdentifier: PersistentIdentifier { get }; var transactionIdentifier: TransactionIdentifier { get }; typealias PropertyUpdate = PartialKeyPath<Model>; var updatedAttributes: [PropertyUpdate] { get } }
public protocol HistoryDelete<Model>: Hashable, Sendable { associatedtype Model: PersistentModel; associatedtype ChangeIdentifier: Comparable, Hashable, Sendable; associatedtype TransactionIdentifier: Comparable, Hashable, Sendable; var changeIdentifier: ChangeIdentifier { get }; var changedPersistentIdentifier: PersistentIdentifier { get }; var transactionIdentifier: TransactionIdentifier { get }; var tombstone: HistoryTombstone<Model> { get } }
public struct DefaultHistoryInsert<Model: PersistentModel>: HistoryInsert { public let changeIdentifier: Int64, changedPersistentIdentifier: PersistentIdentifier, transactionIdentifier: Int64 }
public struct DefaultHistoryUpdate<Model: PersistentModel>: HistoryUpdate, @unchecked Sendable { public let changeIdentifier: Int64, changedPersistentIdentifier: PersistentIdentifier, transactionIdentifier: Int64, updatedAttributes: [PartialKeyPath<Model>] }
public struct DefaultHistoryDelete<Model: PersistentModel>: HistoryDelete, @unchecked Sendable { public let changeIdentifier: Int64, changedPersistentIdentifier: PersistentIdentifier, transactionIdentifier: Int64, tombstone: HistoryTombstone<Model>; public static func == (a: Self, b: Self) -> Bool { a.changeIdentifier == b.changeIdentifier && a.changedPersistentIdentifier == b.changedPersistentIdentifier && a.transactionIdentifier == b.transactionIdentifier }; public func hash(into h: inout Hasher) { h.combine(changeIdentifier); h.combine(changedPersistentIdentifier) } }
/// What is kept of a model that is gone: its attributes that say `.preserveValueOnDeletion`
public struct HistoryTombstone<Model: PersistentModel>: Sequence, @unchecked Sendable {
    let all: [(PartialKeyPath<Model>, Any)]
    public subscript<V>(p: KeyPath<Model, V>) -> V? { all.first { $0.0 == p }?.1 as? V }
    public subscript(p: PartialKeyPath<Model>) -> (any Sendable)? { all.first { $0.0 == p }.map { $0.1 as! any Sendable } }
    public func makeIterator() -> some IteratorProtocol<any Sendable> { all.map { $0.1 as! any Sendable }.makeIterator() }
}
public enum HistoryChange: Sendable {
    case insert(any HistoryInsert), update(any HistoryUpdate), delete(any HistoryDelete)
    public var changedPersistentIdentifier: PersistentIdentifier { switch self { case .insert(let c): c.changedPersistentIdentifier; case .update(let c): c.changedPersistentIdentifier; case .delete(let c): c.changedPersistentIdentifier } }
}
public struct HistoryDescriptor<Transaction: HistoryTransaction> {
    public var predicate: Predicate<Transaction>?, sortBy: [SortDescriptor<Transaction>] = [], fetchLimit: UInt64?
    public init(predicate: Predicate<Transaction>? = nil, sortBy: [SortDescriptor<Transaction>] = []) { (self.predicate, self.sortBy) = (predicate, sortBy) }
}

extension ModelContext {
    public func fetchHistory<T: HistoryTransaction>(_ d: HistoryDescriptor<T>) throws -> [T] {
        guard T.self == DefaultHistoryTransaction.self else {
            for b in container.bridges { if let s = b.store as? any HistoryProviding, let all = try s.history(of: T.self, d) { return all } }
            throw SwiftDataError.invalidTransactionFetchRequest
        }
        let found: [NSPersistentHistoryTransaction]
        do { found = (try core.execute(NSPersistentHistoryChangeRequest.fetchHistory(after: nil as NSPersistentHistoryToken?)) as? NSPersistentHistoryResult)?.result as? [NSPersistentHistoryTransaction] ?? [] } catch let e as NSError where e.code == NSPersistentHistoryTokenExpiredError { throw SwiftDataError.historyTokenExpired }
        var all = try found.map { DefaultHistoryTransaction($0) as! T }.filter { try d.predicate?.evaluate($0) ?? true }
        if !d.sortBy.isEmpty { all.sort(using: d.sortBy) }
        return d.fetchLimit.map { Array(all.prefix(Int($0))) } ?? all
    }
    public func deleteHistory<T: HistoryTransaction>(_ d: HistoryDescriptor<T>) throws {
        for b in container.bridges { if let s = b.store as? any HistoryProviding, try s.forget(d) { return } }
        let gone = Set(try fetchHistory(d).compactMap { ($0 as? DefaultHistoryTransaction)?.transactionIdentifier })
        if !gone.isEmpty { try core._forget(gone) }
    }
}
/// A store of an app's own that knows what was done to it
public protocol HistoryProviding {
    associatedtype HistoryType: HistoryTransaction
    static var historyType: HistoryType.Type { get }
    func fetchHistory(_ descriptor: HistoryDescriptor<HistoryType>) throws -> [HistoryType]
    func deleteHistory(_ descriptor: HistoryDescriptor<HistoryType>) throws
}
extension HistoryProviding {
    public static var historyType: HistoryType.Type { HistoryType.self }
    func history<T: HistoryTransaction>(of t: T.Type, _ d: HistoryDescriptor<T>) throws -> [T]? { try (d as? HistoryDescriptor<HistoryType>).flatMap { try fetchHistory($0) as? [T] } }
    func forget<T: HistoryTransaction>(_ d: HistoryDescriptor<T>) throws -> Bool { guard let d = d as? HistoryDescriptor<HistoryType> else { return false }; try deleteHistory(d); return true }
}
