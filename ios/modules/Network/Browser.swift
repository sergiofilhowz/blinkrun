import Native

// Services of the local net: what is said of one, and who looks for them. Which net that is stands in Foundation's Neighbours.swift.
//
// UNMEASURED, as nothing is announced from a Mac for it: when a browser says that it is ready and what it has found (at once, and all that
// is there together); which interfaces a result has (none but the loopback is used); that a connection to a service that isn't there
// stays `preparing` until it is; that a listener which is cancelled doesn't say that its name is gone; that a service goes a second after
// that was said (RFC 6762, and so MultipeerConnectivity does it there).

/// What is said of a service: keys, each with a text, with bytes, with nothing after its `=`, or without one.
public struct NWTXTRecord: Collection, Equatable, Sendable, CustomDebugStringConvertible {
    public enum Entry: Hashable, Sendable, CustomDebugStringConvertible {
        case none, empty, string(String), data(Data)
        /// What comes after the `=`, if there is one
        public init(_ d: Data?) { self = d.map { $0.isEmpty ? .empty : String(validating: $0, as: UTF8.self).map { .string($0) } ?? .data($0) } ?? .none }
        public var data: Data? { switch self { case .none: nil; case .empty: Data(); case .string(let s): Data(s.utf8); case .data(let d): d } }
        public var debugDescription: String { switch self { case .none: "<none>"; case .empty: "<empty>"; case .string(let s): s; case .data(let d): "\(d)" } }
        public static func == (a: Entry, b: Entry) -> Bool { if case .none = a { if case .none = b { return true }; return false }; if case .none = b { return false }; return a.data == b.data }
        public func hash(into h: inout Hasher) { h.combine(data) }
    }
    public typealias Element = (key: String, value: Entry)
    public struct Index: Comparable, Sendable { let at: Int; public static func < (a: Index, b: Index) -> Bool { a.at < b.at } }
    private var all: [(key: String, value: Entry)] = []
    public init() {}
    public init(_ d: [String: String]) { for (k, v) in d { _ = setEntry(v.isEmpty ? .empty : .string(v), for: k) } }
    @available(iOS 26.4, *) public init(_ d: [String: Data]) { for (k, v) in d { _ = setEntry(Entry(v), for: k) } }
    @available(iOS 26.4, *) public init(_ d: [String: Entry]) { for (k, v) in d { _ = setEntry(v, for: k) } }
    public init(_ d: Data) {
        for p in _textParts([UInt8](d)) {
            let i = p.firstIndex(of: 61)
            guard i != 0, let k = String(validating: p[..<(i ?? p.count)], as: UTF8.self), place(k) == nil else { continue }
            all.append((k, Entry(i.map { Data(p[($0 + 1)...]) })))
        }
    }
    public var data: Data {
        var out: [UInt8] = []
        for (k, v) in all { let one = Array(k.utf8) + (v.data.map { [61] + [UInt8]($0) } ?? []); out += [UInt8(one.count)] + one }
        return Data(out)
    }
    /// Those that are text
    public var dictionary: [String: String] { var d: [String: String] = [:]; for (k, v) in all { if let s = text(v) { d[k] = s } }; return d }
    @available(iOS 26.4, *) public var dataDictionary: [String: Data] { var d: [String: Data] = [:]; for (k, v) in all { if let b = v.data { d[k] = b } }; return d }
    @available(iOS 26.4, *) public var entries: [String: Entry] { Dictionary(uniqueKeysWithValues: all.map { ($0.key, $0.value) }) }
    private func text(_ v: Entry) -> String? { switch v { case .none: nil; case .empty: ""; case .string(let s): s; case .data(let d): String(validating: d, as: UTF8.self) } }
    private func place(_ k: String) -> Int? { let k = k.lowercased(); return all.firstIndex { $0.key.lowercased() == k } }
    public func getEntry(for k: String) -> Entry? { place(k).map { all[$0].value } }
    @discardableResult public mutating func setEntry(_ v: Entry, for k: String) -> Bool {
        guard !k.isEmpty, k.utf8.allSatisfy({ (32...126).contains($0) && $0 != 61 }), k.utf8.count + 1 + (v.data?.count ?? 0) < 256 else { return false }
        if let i = place(k) { all[i].value = v } else { all.append((k, v)) }
        return true
    }
    @discardableResult public mutating func removeEntry(key k: String) -> Bool { guard let i = place(k) else { return false }; all.remove(at: i); return true }
    public subscript(k: String) -> String? { get { getEntry(for: k).flatMap(text) } set { if let newValue { setEntry(newValue.isEmpty ? .empty : .string(newValue), for: k) } else { removeEntry(key: k) } } }
    public var startIndex: Index { Index(at: 0) }
    public var endIndex: Index { Index(at: all.count) }
    public func index(after i: Index) -> Index { Index(at: i.at + 1) }
    public subscript(i: Index) -> Element { all[i.at] }
    public static func == (a: NWTXTRecord, b: NWTXTRecord) -> Bool { a.data == b.data }
    public var debugDescription: String { "\(dictionary)" }
}

public final class NWBrowser: CustomDebugStringConvertible, @unchecked Sendable {
    public enum State: Equatable, Sendable { case setup, ready, failed(NWError), cancelled, waiting(NWError) }
    public enum Descriptor: Sendable { case bonjour(type: String, domain: String?), bonjourWithTXTRecord(type: String, domain: String?), applicationService(name: String) }
    public struct Result: Hashable, Sendable {
        public enum Metadata: Equatable, Sendable, CustomDebugStringConvertible {
            case none, bonjour(NWTXTRecord)
            public var debugDescription: String { switch self { case .none: "<none>"; case .bonjour(let r): "\(r)" } }
        }
        public enum Change: Hashable, Sendable {
            public struct Flags: OptionSet, Hashable, Sendable {
                public let rawValue: UInt8
                public init(rawValue: UInt8) { self.rawValue = rawValue }
                public static let identical = Self(rawValue: 1), interfaceAdded = Self(rawValue: 2), interfaceRemoved = Self(rawValue: 4), metadataChanged = Self(rawValue: 8)
            }
            case identical, added(Result), removed(Result), changed(old: Result, new: Result, flags: Flags)
            public init(between a: Result?, _ b: Result?) {
                switch (a, b) {
                case (nil, nil): self = .identical
                case (nil, let b?): self = .added(b)
                case (let a?, nil): self = .removed(a)
                case (let a?, let b?):
                    if a.endpoint != b.endpoint { self = .added(b); return }
                    let was = Set(a.interfaces), now = Set(b.interfaces)
                    var f: Flags = []
                    if !now.isSubset(of: was) { f.insert(.interfaceAdded) }
                    if !was.isSubset(of: now) { f.insert(.interfaceRemoved) }
                    if a.metadata != b.metadata { f.insert(.metadataChanged) }
                    self = f.isEmpty ? .identical : .changed(old: a, new: b, flags: f)
                }
            }
        }
        public let endpoint: NWEndpoint, interfaces: [NWInterface], metadata: Metadata
        public func hash(into h: inout Hasher) { h.combine(endpoint); h.combine(interfaces) }
    }
    public let descriptor: Descriptor, parameters: NWParameters
    public var stateUpdateHandler: (@Sendable (State) -> Void)?, browseResultsChangedHandler: (@Sendable (Set<Result>, Set<Result.Change>) -> Void)?
    public private(set) var state = State.setup, browseResults: Set<Result> = [], queue: DispatchQueue?
    private var looks: UInt64?
    nonisolated(unsafe) private static var made = 0
    private let number: Int
    public init(for d: Descriptor, using p: NWParameters) { NWBrowser.made += 1; (descriptor, parameters, number) = (d, p, NWBrowser.made) }
    deinit { if let looks { _Nearby.leave(looks) } }
    public var debugDescription: String { "[B\(number) \(descriptor)]" }
    private func become(_ s: State) { state = s; queue!.async { self.stateUpdateHandler?(s) } }
    public func start(queue q: DispatchQueue) {
        guard queue == nil else { return }
        queue = q
        let type: String, domain: String?, tells: Bool
        switch descriptor {
        case .bonjour(let t, let d): (type, domain, tells) = (t, d, false)
        case .bonjourWithTXTRecord(let t, let d): (type, domain, tells) = (t, d, true)
        case .applicationService(let n): unready("looking for the application service \(n)")
        }
        guard _Offer.isType(type) else { return become(.failed(.dns(-65540))) }
        become(.ready)
        guard _Offer.isNear(domain) else { return }
        func result(_ o: _Offer) -> Result { Result(endpoint: .service(name: o.name, type: o.type, domain: "local.", interface: nil), interfaces: [.loopback], metadata: tells ? .bonjour(NWTXTRecord(Data(o.text))) : .none) }
        looks = _Nearby.look(type) { [weak self] all in
            q.async {
                guard let self, self.state == .ready else { return }
                var changes: Set<Result.Change> = []
                for e in all {
                    switch e {
                    case .came(let o): if self.browseResults.insert(result(o)).inserted { changes.insert(.added(result(o))) }
                    case .went(let o): if let r = self.browseResults.remove(result(o)) { changes.insert(.removed(r)) }
                    case .changed(let a, let b):
                        let (old, new) = (result(a), result(b))
                        if old != new { self.browseResults.remove(old); self.browseResults.insert(new); changes.insert(.changed(old: old, new: new, flags: .metadataChanged)) }
                    }
                }
                if !changes.isEmpty { self.browseResultsChangedHandler?(self.browseResults, changes) }
            }
        }
    }
    public func cancel() {
        guard queue != nil, state != .cancelled else { return }
        if let looks { _Nearby.leave(looks) }
        looks = nil
        become(.cancelled)
    }
}
