// The small store that goes along to every device of a person. Nobody is signed in here, as on a simulator without an account: it is kept
// on this phone, nothing else ever changes it, and nothing is ever sent.

public let NSUbiquitousKeyValueStoreChangeReasonKey = "NSUbiquitousKeyValueStoreChangeReasonKey", NSUbiquitousKeyValueStoreChangedKeysKey = "NSUbiquitousKeyValueStoreChangedKeysKey"
public let NSUbiquitousKeyValueStoreServerChange = 0, NSUbiquitousKeyValueStoreInitialSyncChange = 1, NSUbiquitousKeyValueStoreQuotaViolationChange = 2, NSUbiquitousKeyValueStoreAccountChange = 3
open class NSUbiquitousKeyValueStore: NSObject, @unchecked Sendable {
    public static let didChangeExternallyNotification = NSNotification.Name("NSUbiquitousKeyValueStoreDidChangeExternallyNotification")
    private static let one = NSUbiquitousKeyValueStore()
    open class var `default`: NSUbiquitousKeyValueStore { one }
    private let lock = NSLock()
    private lazy var all: [String: Any] = Self.place.flatMap { FileManager.default.contents(atPath: $0) }.flatMap { try? PropertyListSerialization.propertyList(from: $0, format: nil) as? [String: Any] } ?? [:]
    private static var place: String? { let h = NSHomeDirectory(); return h == "/" ? nil : h + "/Library/.ubiquitous" }
    private func write() { if let p = Self.place, let d = try? PropertyListSerialization.data(fromPropertyList: all, format: .binary, options: 0) { try? d.write(to: URL(fileURLWithPath: p)) } }

    open func object(forKey k: String) -> Any? { lock.withLock { all[k] } }
    open func set(_ v: Any?, forKey k: String) { lock.withLock { all[k] = (v as? any OptionalValue)?.inner ?? v; write() } }
    open func removeObject(forKey k: String) { set(nil, forKey: k) }
    open func string(forKey k: String) -> String? { object(forKey: k) as? String }
    open func array(forKey k: String) -> [Any]? { object(forKey: k) as? [Any] }
    open func dictionary(forKey k: String) -> [String: Any]? { object(forKey: k) as? [String: Any] }
    open func data(forKey k: String) -> Data? { object(forKey: k) as? Data }
    open func longLong(forKey k: String) -> Int64 { (object(forKey: k) as? NSNumber)?.int64Value ?? 0 }
    open func double(forKey k: String) -> Double { (object(forKey: k) as? NSNumber)?.doubleValue ?? 0 }
    open func bool(forKey k: String) -> Bool { (object(forKey: k) as? NSNumber)?.boolValue ?? false }
    open func set(_ v: String?, forKey k: String) { set(v as Any?, forKey: k) }
    open func set(_ v: Data?, forKey k: String) { set(v as Any?, forKey: k) }
    open func set(_ v: [Any]?, forKey k: String) { set(v as Any?, forKey: k) }
    open func set(_ v: [String: Any]?, forKey k: String) { set(v as Any?, forKey: k) }
    open func set(_ v: Int64, forKey k: String) { set(NSNumber(value: v) as Any?, forKey: k) }
    open func set(_ v: Double, forKey k: String) { set(NSNumber(value: v) as Any?, forKey: k) }
    open func set(_ v: Bool, forKey k: String) { set(NSNumber(value: v) as Any?, forKey: k) }
    open var dictionaryRepresentation: [String: Any] { lock.withLock { all } }
    @discardableResult open func synchronize() -> Bool { true }
}
