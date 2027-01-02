import Foundation

// What became of the library since an app last looked, also if it didn't run in between.

@_foreign("PHObjectType") public enum PHObjectType: Int, Sendable { case asset = 1, assetCollection, collectionList }

/// Kept from the first time on that an app asks for a token, so that an app that never does pays nothing. What others did with the files is seen at the next look.
private struct Story: Codable {
    /// By `PHObjectType`
    struct Step: Codable { var new: [[String]], other: [[String]], gone: [[String]] }
    /// How many steps were let go
    var gone = 0, steps: [Step] = [], seen: [[String: String]] = []
}
final class Teller: @unchecked Sendable {
    static let shared = Teller()
    private static let file = URL(fileURLWithPath: NSHomeDirectory() + "/Library/.photos-story"), most = 1000
    private let lock = NSRecursiveLock()
    private var story = (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(Story.self, from: $0) }
    private static func now() -> [[String: String]] {
        let n = Roll.shared.notes
        return [
            Dictionary(Roll.shared.all().map { a in (a.localIdentifier, "\(a.modified?.timeIntervalSinceReferenceDate ?? 0) \(a.note)") }, uniquingKeysWith: { a, _ in a }),
            Dictionary(n.albums.map { ($0.id, "\($0.title) \($0.names)") }, uniquingKeysWith: { a, _ in a }),
            Dictionary((n.folders ?? []).map { ($0.id, "\($0.title) \($0.kids)") }, uniquingKeysWith: { a, _ in a }),
        ]
    }
    private func keep() { try? JSONEncoder().encode(story).write(to: Self.file) }
    func start() { lock.withLock { if story == nil { story = Story(seen: Self.now()); keep() } else { look() } } }
    func look() {
        lock.withLock {
            guard var s = story else { return }
            let now = Self.now()
            guard now != s.seen else { return }
            var step = Story.Step(new: [], other: [], gone: [])
            for (a, b) in zip(s.seen, now) {
                step.new.append(b.keys.filter { a[$0] == nil })
                step.other.append(b.filter { a[$0.key] != nil && a[$0.key] != $0.value }.map(\.key))
                step.gone.append(a.keys.filter { b[$0] == nil })
            }
            s.seen = now
            s.steps.append(step)
            if s.steps.count > Self.most { s.gone += s.steps.count - Self.most; s.steps.removeFirst(s.steps.count - Self.most) }
            story = s
            keep()
        }
    }
    var count: Int { lock.withLock { start(); return story!.gone + story!.steps.count } }
    func since(_ n: Int) throws -> [PHPersistentChange] {
        try lock.withLock {
            let end = count, s = story!
            // One from a library that was emptied since, or from before the first that is kept
            guard n >= s.gone, n <= end else { throw PHPhotosError(.persistentChangeTokenExpired) }
            return s.steps[(n - s.gone)...].enumerated().map { k, t in PHPersistentChange(n + k + 1, zip(zip(t.new, t.other), t.gone).map { [Set($0.0.0), Set($0.0.1), Set($0.1)] }) }
        }
    }
}

open class PHPersistentChangeToken: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    let n: Int
    init(_ n: Int) { self.n = n }
    public class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { n = c.decodeInteger(forKey: "n"); super.init() }
    open func encode(with c: NSCoder) { c.encode(n, forKey: "n") }
    public func copy(with: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? PHPersistentChangeToken)?.n == n }
    open override var hash: Int { n }
}
open class PHPersistentChange: NSObject, @unchecked Sendable {
    public let changeToken: PHPersistentChangeToken
    private let sets: [[Set<String>]]
    init(_ n: Int, _ s: [[Set<String>]]) { (changeToken, sets) = (PHPersistentChangeToken(n), s) }
    open func changeDetails(for t: PHObjectType) throws -> PHPersistentObjectChangeDetails { PHPersistentObjectChangeDetails(t, sets[t.rawValue - 1]) }
}
open class PHPersistentObjectChangeDetails: NSObject, @unchecked Sendable {
    public let objectType: PHObjectType, insertedLocalIdentifiers: Set<String>, updatedLocalIdentifiers: Set<String>, deletedLocalIdentifiers: Set<String>
    init(_ t: PHObjectType, _ s: [Set<String>]) { (objectType, insertedLocalIdentifiers, updatedLocalIdentifiers, deletedLocalIdentifiers) = (t, s[0], s[1], s[2]) }
}
open class PHPersistentChangeFetchResult: NSObject, Sequence, @unchecked Sendable {
    private let all: [PHPersistentChange]
    init(_ a: [PHPersistentChange]) { all = a }
    public func makeIterator() -> IndexingIterator<[PHPersistentChange]> { all.makeIterator() }
    open func enumerateChanges(_ f: @escaping (PHPersistentChange, UnsafeMutablePointer<ObjCBool>) -> Void) { var stop = ObjCBool(false); for c in all { f(c, &stop); if stop.boolValue { return } } }
}
public protocol PHPhotoLibraryPersistentChangesObserver: NSObjectProtocol { func photoLibraryPersistentChangesDidUpdate(_ l: PHPhotoLibrary) }

/// What an object is called by on all the phones of an account. Without an account none has such a name.
open class PHCloudIdentifier: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let archivalStringValue: String
    public init(stringValue s: String) { archivalStringValue = s }
    public init?(archivalStringValue s: String) { guard !s.isEmpty else { return nil }; archivalStringValue = s }
    open var stringValue: String { archivalStringValue }
    open class var notFound: PHCloudIdentifier { PHCloudIdentifier(stringValue: "") }
    public class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { archivalStringValue = c.decodeObject(of: NSString.self, forKey: "value") as String? ?? ""; super.init() }
    open func encode(with c: NSCoder) { c.encode(archivalStringValue as NSString, forKey: "value") }
    public func copy(with: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? PHCloudIdentifier)?.archivalStringValue == archivalStringValue }
    open override var hash: Int { archivalStringValue.hashValue }
}
/// In an error that says `multipleIdentifiersFound`: which
public let PHLocalIdentifiersErrorKey = "PHLocalIdentifiersErrorKey"
extension PHPhotoLibrary {
    public var currentChangeToken: PHPersistentChangeToken { Teller.shared.look(); return PHPersistentChangeToken(Teller.shared.count) }
    public func fetchPersistentChanges(since t: PHPersistentChangeToken) throws -> PHPersistentChangeFetchResult { Teller.shared.look(); return try PHPersistentChangeFetchResult(Teller.shared.since(t.n)) }
    public func cloudIdentifierMappings(forLocalIdentifiers i: [String]) -> [String: Result<PHCloudIdentifier, any Error>] { Dictionary(i.map { ($0, .failure(PHPhotosError(.identifierNotFound))) }, uniquingKeysWith: { a, _ in a }) }
    public func localIdentifierMappings(for i: [PHCloudIdentifier]) -> [PHCloudIdentifier: Result<String, any Error>] { Dictionary(i.map { ($0, .failure(PHPhotosError(.identifierNotFound))) }, uniquingKeysWith: { a, _ in a }) }
    public func localIdentifierMappings(forSynced i: [PHCloudIdentifier]) -> [PHCloudIdentifier: Result<String, any Error>] { localIdentifierMappings(for: i) }
}
