@_exported import Foundation
@_exported import Network

/// What the things of this framework are made of: values by their names, which are what is copied, kept in a file and told. A list of enumerations or of numbers is held as the numbers.
open class _Parts: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    private(set) var parts: [String: Any]
    public override init() { parts = [:]; super.init() }
    init(_ p: [String: Any]) { parts = p; super.init() }
    public required init(_parts p: [String: Any]) { parts = p; super.init() }
    subscript<T>(_ n: String) -> T? {
        get { parts[n] as? T }
        set { if let p = newValue as? _Parts { parts[n] = p.copy() } else { parts[n] = newValue } }
    }
    subscript<T>(_ n: String, _ first: T) -> T { parts[n] as? T ?? first }

    open func copy(with z: NSZone? = nil) -> Any {
        type(of: self).init(_parts: parts.mapValues { ($0 as? _Parts)?.copy() ?? ($0 as? [_Parts])?.map { $0.copy() as! _Parts } ?? $0 })
    }
    open override func isEqual(_ o: Any?) -> Bool { (o as? _Parts).map { $0 === self || type(of: $0) == type(of: self) && NSDictionary(dictionary: $0.parts).isEqual(to: parts) } ?? false }
    open override var hash: Int { parts.count }

    open class var supportsSecureCoding: Bool { true }
    private static let kinds: [AnyClass] = [NSDictionary.self, NSArray.self, NSString.self, NSNumber.self, NSData.self, NSURL.self, _Parts.self]
    open func encode(with c: NSCoder) { c.encode(NSDictionary(dictionary: parts), forKey: "parts") }
    public required init?(coder c: NSCoder) {
        guard let p = c.decodeObject(of: _Parts.kinds, forKey: "parts") as? [String: Any] else { return nil }
        parts = p
        super.init()
    }

    /// What it says of itself, each by its name and in this order; nothing is said of what isn't there.
    var lines: [(String, Any?)] { [] }
    /// Most are only told as a part of another.
    var speaks: Bool { false }
    open override var description: String { speaks ? "\n" + told(lines, 1) : super.description }
}

/// Lines of names and values, one under the other
private func told(_ all: [(String, Any?)], _ depth: Int) -> String {
    all.compactMap { n, v in v.map { String(repeating: "    ", count: depth) + n + " = " + told($0, depth) } }.joined(separator: "\n")
}
/// A value, as it stands after its name
func told(_ v: Any, _ depth: Int) -> String {
    let end = "\n" + String(repeating: "    ", count: depth), more = end + "    "
    switch v {
    case let b as Bool where type(of: v) == Bool.self: return b ? "YES" : "NO"
    case let p as _Parts: return "{\n" + told(p.lines, depth + 1) + end + "}"
    case let d as Data: return (d as NSData).description
    case let a as [Any]: return a.isEmpty ? "()" : "(" + a.map { more + told($0, depth + 1) + "," }.joined() + end + ")"
    case let d as [String: Any]: return "{" + d.sorted { $0.key < $1.key }.map { more + $0.key + " = " + told($0.value, depth + 1) + "," }.joined() + end + "}"
    default: return "\(v)"
    }
}
