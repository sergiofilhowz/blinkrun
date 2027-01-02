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
        public var debugDescription: String { switch self { case .none: "<none>"; case .empty: "<empty>"; case .string(let s): s; case .data(let d): "<" + d.map { String(format: "%02x", $0) }.joined() + ">" } }
        public static func == (a: Entry, b: Entry) -> Bool { if case .none = a { if case .none = b { return true }; return false }; if case .none = b { return false }; return a.data == b.data }
        public func hash(into h: inout Hasher) { h.combine(data) }
    }
    public typealias Element = (key: String, value: Entry)
    public struct Index: Comparable, Sendable { let at: Int; public static func < (a: Index, b: Index) -> Bool { a.at < b.at } }
    /// What it is written as: pieces, each with its length before it, and what comes after the last whole one. What was given stays as it was.
    private var pieces: [[UInt8]] = [], rest: [UInt8] = []
    public init() {}
    public init(_ d: [String: String]) { for (k, v) in d { _ = setEntry(v.isEmpty ? .empty : .string(v), for: k) } }
    @available(iOS 26.4, *) public init(_ d: [String: Data]) { for (k, v) in d { _ = setEntry(Entry(v), for: k) } }
    @available(iOS 26.4, *) public init(_ d: [String: Entry]) { for (k, v) in d { _ = setEntry(v, for: k) } }
    public init(_ d: Data) {
        let b = [UInt8](d)
        if b == [0] { return }
        pieces = _textParts(b)
        rest = Array(b.dropFirst(pieces.reduce(0) { $0 + 1 + $1.count }))
    }
    /// One without anything in it has a piece of no length.
    public var data: Data { pieces.isEmpty && rest.isEmpty ? Data([0]) : Data(pieces.flatMap { [UInt8($0.count)] + $0 } + rest) }
    private static func read(_ p: [UInt8]) -> Element? {
        let i = p.firstIndex(of: 61)
        return String(validating: p[..<(i ?? p.count)], as: UTF8.self).map { ($0, Entry(i.map { Data(p[($0 + 1)...]) })) }
    }
    /// Of those with one key the last counts.
    private var all: [Element] {
        var out: [Element] = [], at: [String: Int] = [:]
        for case let one? in pieces.map(NWTXTRecord.read) { let k = one.key.lowercased(); if let i = at[k] { out[i].value = one.value } else { at[k] = out.count; out.append(one) } }
        return out
    }
    /// Those that are text
    public var dictionary: [String: String] { var d: [String: String] = [:]; for (k, v) in all { if let s = text(v) { d[k] = s } }; return d }
    @available(iOS 26.4, *) public var dataDictionary: [String: Data] { var d: [String: Data] = [:]; for (k, v) in all { if let b = v.data { d[k] = b } }; return d }
    @available(iOS 26.4, *) public var entries: [String: Entry] { Dictionary(uniqueKeysWithValues: all.map { ($0.key, $0.value) }) }
    private func text(_ v: Entry) -> String? { switch v { case .none: nil; case .empty: ""; case .string(let s): s; case .data(let d): String(validating: d, as: UTF8.self) } }
    private func places(_ k: String) -> [Int] { let k = k.lowercased(); return pieces.indices.filter { NWTXTRecord.read(pieces[$0])?.key.lowercased() == k } }
    public func getEntry(for k: String) -> Entry? { places(k).last.flatMap { NWTXTRecord.read(pieces[$0])?.value } }
    @discardableResult public mutating func setEntry(_ v: Entry, for k: String) -> Bool {
        guard !k.isEmpty, k.utf8.allSatisfy({ (32...126).contains($0) && $0 != 61 }), k.utf8.count + 1 + (v.data?.count ?? 0) < 256 else { return false }
        let was = places(k), one = Array(k.utf8) + (v.data.map { [61] + [UInt8]($0) } ?? [])
        if let i = was.first { pieces[i] = one; for j in was.dropFirst().reversed() { pieces.remove(at: j) } } else { pieces.append(one) }
        return true
    }
    @discardableResult public mutating func removeEntry(key k: String) -> Bool { let was = places(k); for i in was.reversed() { pieces.remove(at: i) }; return !was.isEmpty }
    public subscript(k: String) -> String? { get { getEntry(for: k).flatMap(text) } set { if let newValue { setEntry(newValue.isEmpty ? .empty : .string(newValue), for: k) } else { removeEntry(key: k) } } }
    public var startIndex: Index { Index(at: 0) }
    public var endIndex: Index { Index(at: all.count) }
    public func index(after i: Index) -> Index { Index(at: i.at + 1) }
    public subscript(i: Index) -> Element { all[i.at] }
    private var byKey: [String: Entry] { Dictionary(uniqueKeysWithValues: all.map { ($0.key.lowercased(), $0.value) }) }
    public static func == (a: NWTXTRecord, b: NWTXTRecord) -> Bool { a.byKey == b.byKey }
    public var debugDescription: String { isEmpty ? "[:]" : "[" + all.map { "\($0.key): \($0.value)" }.joined(separator: ", ") + "]" }
}

public final class NWBrowser: CustomDebugStringConvertible, @unchecked Sendable {
    public enum State: Equatable, Sendable, CustomDebugStringConvertible {
        case setup, ready, failed(NWError), cancelled, waiting(NWError)
        public var debugDescription: String { switch self { case .setup: "setup"; case .ready: "ready"; case .cancelled: "cancelled"; case .failed(let e): "failed(error: \(e.localizedDescription))"; case .waiting(let e): "waiting(error: \(e.localizedDescription))" } }
    }
    public enum Descriptor: Sendable {
        case bonjour(type: String, domain: String?), bonjourWithTXTRecord(type: String, domain: String?), applicationService(name: String)
        fileprivate var words: String {
            func service(_ t: String, _ d: String?, _ text: String) -> String { "<nw_browse_descriptor bonjour \(t).\(d ?? "<NULL>") (\(text))>" }
            return switch self { case .bonjour(let t, let d): service(t, d, "no txt"); case .bonjourWithTXTRecord(let t, let d): service(t, d, "txt"); case .applicationService(let n): "<nw_browse_descriptor application_service \(n)>" }
        }
    }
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
    public var debugDescription: String { "[B\(number) \(descriptor.words), \(parameters)]" }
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
