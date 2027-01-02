import Dispatch
import Foundation
import Native

// Protocols that an app writes itself: what it makes of the bytes that come and of the messages that go. Its code runs on the stack of the
// connection, one call after the other.
//
// UNMEASURED: two framers, one over the other; one over TLS; `parseOutput` where less goes than is asked for.

public protocol NWProtocolFramerImplementation: AnyObject {
    static var label: String { get }
    init(framer: NWProtocolFramer.Instance)
    func start(framer: NWProtocolFramer.Instance) -> NWProtocolFramer.StartResult
    /// How many bytes have to be there for it to be called again; 0 for any
    func handleInput(framer: NWProtocolFramer.Instance) -> Int
    func handleOutput(framer: NWProtocolFramer.Instance, message: NWProtocolFramer.Message, messageLength: Int, isComplete: Bool)
    func wakeup(framer: NWProtocolFramer.Instance)
    /// False: it says itself, with `markFailed`, when all of it has gone.
    func stop(framer: NWProtocolFramer.Instance) -> Bool
    func cleanup(framer: NWProtocolFramer.Instance)
}

public class NWProtocolFramer: NWProtocol {
    public enum StartResult: Sendable { case ready, willMarkReady }
    public final class Definition: NWProtocolDefinition, @unchecked Sendable {
        let kind: any NWProtocolFramerImplementation.Type
        public init(implementation k: any NWProtocolFramerImplementation.Type) { kind = k; super.init(k.label) }
        /// How C makes one: what starts it says who hears of the rest.
        private(set) var starts: nw_framer_start_handler_t?
        init(_ n: String, _ f: @escaping nw_framer_start_handler_t) { (kind, starts) = (CFraming.self, f); super.init(n) }
    }
    public final class Options: NWProtocolOptions, @unchecked Sendable {
        let definition: Definition
        private var values: [String: Any] = [:]
        public init(definition d: Definition) { definition = d }
        /// What is kept is an object: a text comes back as an `NSString`.
        public subscript(key: String) -> Any? { get { values[key] } set { values[key] = newValue.map { $0 as AnyObject } } }
    }
    public final class Message: NWProtocolMetadata, @unchecked Sendable {
        let definition: Definition
        private var values: [String: Any] = [:]
        public init(definition d: NWProtocolFramer.Definition) { definition = d }
        public init(instance i: Instance) { definition = i.options.definition }
        /// What is kept is an object: a text comes back as an `NSString`.
        public subscript(key: String) -> Any? { get { values[key] } set { values[key] = newValue.map { $0 as AnyObject } } }
    }

    /// One framer of one connection. Above it is the app or another framer, below it the net or another one.
    public final class Instance: CustomDebugStringConvertible, @unchecked Sendable {
        /// When it is to be woken: so long from now, or not any more
        public enum WakeupTime: Equatable, Sendable { case milliseconds(UInt64), forever }
        public let options: Options, parameters: NWParameters?
        public internal(set) var remote: NWEndpoint?, local: NWEndpoint?
        private(set) var ready = false, problem: NWError?
        private var it: (any NWProtocolFramerImplementation)!
        private unowned let connection: NWConnection
        /// What has come and wasn't parsed, and how much of what is to come is to be left out
        private var come: [UInt8] = [], at = 0, skips = 0, ended = false, needs = 0
        /// What of the bytes to come belongs to a message that was given on already
        private var owed: (left: Int, message: Message, whole: Bool)?
        private var goes: (bytes: [UInt8], at: Int)?
        private var through = (input: false, output: false), works: [() -> Void] = [], alarm = 0
        /// To who is above: a part of a message, whether it is its last, and whether it is the last of what has come
        var up: ([UInt8], Message, Bool, Bool) -> Void = { _, _, _, _ in }, down: ([UInt8]) -> Void = { _ in }

        init(_ o: Options, _ c: NWConnection, _ remote: NWEndpoint, _ local: NWEndpoint?) {
            (options, connection, parameters, self.remote, self.local) = (o, c, c.parameters, remote, local)
            it = o.definition.kind.init(framer: self)
        }
        public var debugDescription: String { options.definition.name }
        func begin() { if it.start(framer: self) == .ready { ready = true } }
        /// Bytes from below
        func take(_ b: [UInt8], end: Bool) {
            if at > 0 { come.removeFirst(at); at = 0 }
            if come.isEmpty { come = b } else { come += b }
            if end { ended = true }
            read()
        }
        private func read() {
            while problem == nil {
                if skips > 0 { let n = min(skips, come.count - at); at += n; skips -= n; if skips > 0 { return } }
                if let o = owed {
                    let n = min(o.left, come.count - at)
                    if n == 0, o.left > 0 { return }
                    owed = o.left == n ? nil : (o.left - n, o.message, o.whole)
                    at += n
                    up(Array(come[(at - n)..<at]), o.message, o.whole && owed == nil, n > 0 && at == come.count)
                    if owed != nil { return }
                }
                if through.input { if at < come.count { let b = Array(come[at...]); at = come.count; up(b, Message(definition: options.definition), false, true) }; return }
                let was = come.count - at
                if was < max(1, needs), !(ended && was > 0) { return }
                needs = it.handleInput(framer: self)
                // Whoever left everything where it was waits for more.
                if come.count - at == was && owed == nil && skips == 0 { return }
            }
        }
        /// A message, or a part of one, from above
        func send(_ b: [UInt8], _ m: Message?, _ whole: Bool) {
            if through.output { return down(b) }
            goes = (b, 0)
            it.handleOutput(framer: self, message: m ?? Message(definition: options.definition), messageLength: b.count, isComplete: whole)
            goes = nil
        }
        /// What it asked to have done; whether there was something
        func work() -> Bool { if works.isEmpty { return false }; let all = works; works = []; for w in all { w() }; return true }
        func stop() -> Bool { it.stop(framer: self) }
        /// The last it hears, where the app hears what became of the connection
        func over(_ q: DispatchQueue) { alarm += 1; q.async { [self, connection] in it.cleanup(framer: self); it = nil; withExtendedLifetime(connection) {} } }

        // MARK: What it can do

        public func markReady() { if !ready { ready = true; connection.wake() } }
        public func markFailed(error: NWError?) { if problem == nil { problem = error ?? .posix(.ECONNABORTED); connection.wake() } }
        public func prependApplicationProtocol(options: NWProtocolOptions) throws { unready("NWProtocolFramer.Instance.prependApplicationProtocol") }
        public func prependApplicationProtocolIgnoringReady(options: NWProtocolOptions) throws { unready("NWProtocolFramer.Instance.prependApplicationProtocolIgnoringReady") }
        public func passThroughInput() { through.input = true }
        public func passThroughOutput() { through.output = true }
        public func async(execute f: @escaping () -> Void) { works.append(f); connection.wake() }
        public func scheduleWakeup(wakeupTime t: WakeupTime) {
            alarm += 1
            guard case .milliseconds(let ms) = t else { return }
            let n = alarm
            DispatchQueue.global().asyncAfter(deadline: .now() + .milliseconds(Int(clamping: ms))) { [weak self] in guard let self, alarm == n else { return }; async { [weak self] in guard let self else { return }; if self.alarm == n { self.it?.wakeup(framer: self) } } }
        }
        /// Gives what is there, `most` at most; what `parse` answers is left behind, be it there already or not. Nothing is given, and the answer
        /// is false, if less than `least` is there.
        public func parseInput(minimumIncompleteLength least: Int, maximumLength most: Int, parse: (UnsafeMutableRawBufferPointer?, Bool) -> Int) -> Bool {
            let there = come.count - at
            if there < least, !(ended && there > 0) { _ = parse(UnsafeMutableRawBufferPointer(start: nil, count: 0), ended); return false }
            let n = min(there, most), last = ended && n == there, here = at
            let took = come.withUnsafeMutableBytes { parse(n == 0 ? nil : UnsafeMutableRawBufferPointer(rebasing: $0[here..<(here + n)]), last) }
            at += min(took, there)
            skips = max(0, took - there)
            return there >= least
        }
        public func deliverInput(data: Data, message: Message, isComplete: Bool) { up([UInt8](data), message, isComplete, false) }
        /// True if all of it was there.
        public func deliverInputNoCopy(length: Int, message: Message, isComplete: Bool) -> Bool {
            let n = min(length, come.count - at), all = n == length
            at += n
            if n > 0 || all { up(Array(come[(at - n)..<at]), message, isComplete && all, n > 0 && at == come.count) }
            if !all { owed = (length - n, message, isComplete) }
            return all
        }
        public func parseOutput(minimumIncompleteLength least: Int, maximumLength most: Int, parse: (UnsafeMutableRawBufferPointer?, Bool) -> Int) -> Bool {
            guard var g = goes, g.bytes.count - g.at >= least else { return false }
            let n = min(g.bytes.count - g.at, most), here = g.at
            let took = g.bytes.withUnsafeMutableBytes { parse(n == 0 ? nil : UnsafeMutableRawBufferPointer(rebasing: $0[here..<(here + n)]), here + n == $0.count) }
            g.at = min(g.bytes.count, g.at + took)
            goes = g
            return true
        }
        public func writeOutput(data: Data) { down([UInt8](data)) }
        public func writeOutput<Output: DataProtocol>(data: Output) { down([UInt8](data)) }
        public func writeOutputNoCopy(length: Int) throws {
            guard let g = goes, g.bytes.count - g.at >= length else { throw NWError.posix(.EINVAL) }
            goes!.at += length
            down(Array(g.bytes[g.at..<(g.at + length)]))
        }
    }
}

/// The framers of a connection, the one next to the app first
final class Framers {
    let all: [NWProtocolFramer.Instance]
    /// What is to go to the net, how much of it has gone, and who is told when it has gone so far
    private(set) var out: [UInt8] = [], sent = 0
    private var drops = false, gone = 0, marks: [(at: Int, done: (NWError?) -> Void)] = []
    var owed: Int { out.count - sent }
    var owes: Bool { sent < out.count }
    init(_ o: [NWProtocolFramer.Options], _ c: NWConnection, _ remote: NWEndpoint, _ local: NWEndpoint?, _ up: @escaping ([UInt8], NWProtocolFramer.Message, Bool, Bool) -> Void) {
        all = o.map { NWProtocolFramer.Instance($0, c, remote, local) }
        for (i, f) in all.enumerated() {
            f.up = i == 0 ? up : { [unowned f = all[i - 1]] b, _, _, _ in f.take(b, end: false) }
            f.down = i + 1 < all.count ? { [unowned f = all[i + 1]] b in f.send(b, nil, true) } : { [unowned self] b in if !drops { out += b } }
        }
    }
    var problem: NWError? { all.lazy.compactMap(\.problem).first }
    /// Each begins when what is below it is ready. True when all are.
    private var begun = 0
    func begin() -> Bool {
        while true {
            if begun > 0, !all[all.count - begun].ready { return false }
            if begun == all.count { return true }
            begun += 1
            all[all.count - begun].begin()
        }
    }
    func take(_ b: [UInt8], end: Bool) { all.last!.take(b, end: end) }
    func send(_ b: [UInt8]?, _ m: NWProtocolFramer.Message?, _ whole: Bool, _ done: @escaping (NWError?) -> Void) {
        if let b { all[0].send(b, m, whole) }
        if owes { marks.append((gone + owed, done)) } else { done(nil) }
    }
    /// One that comes too late is made into bytes all the same, which go nowhere.
    func lose(_ b: [UInt8], _ m: NWProtocolFramer.Message?, _ whole: Bool) { drops = true; all[0].send(b, m, whole); drops = false }
    func work() { while all.reduce(false, { $1.work() || $0 }) {} }
    func went(_ n: Int) {
        sent += n
        gone += n
        if !owes { (out, sent) = ([], 0) }
        while let m = marks.first, m.at <= gone { marks.removeFirst(); m.done(nil) }
    }
    func fail(_ e: NWError) { for m in marks { m.done(e) }; marks = [] }
    /// True if nobody has more to do.
    func stop() -> Bool { all.reduce(true) { $1.stop() && $0 } }
    func over(_ q: DispatchQueue) { for f in all { f.over(q) } }
}
