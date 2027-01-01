import Foundation
import os

// What a test measures, over and over. No baseline is kept, so nothing is ever a regression: what was measured is written down.

public final class XCTPerformanceMeasurementTimestamp: NSObject, @unchecked Sendable {
    public let absoluteTime: UInt64, date: Date
    public var absoluteTimeNanoSeconds: UInt64 { absoluteTime }
    public init(absoluteTime: UInt64, date: Date) { (self.absoluteTime, self.date) = (absoluteTime, date) }
    public convenience override init() { self.init(absoluteTime: DispatchTime.now().uptimeNanoseconds, date: Date()) }
}
public final class XCTPerformanceMeasurement: NSObject, @unchecked Sendable {
    public enum Polarity: Int, Sendable { case prefersSmaller = -1, unspecified, prefersLarger }
    public let identifier: String, displayName: String, doubleValue: Double, unitSymbol: String, polarity: Polarity
    public init(identifier: String, displayName: String, doubleValue: Double, unitSymbol: String, polarity: Polarity = .prefersSmaller) {
        (self.identifier, self.displayName, self.doubleValue, self.unitSymbol, self.polarity) = (identifier, displayName, doubleValue, unitSymbol, polarity)
    }
    public convenience init(identifier: String, displayName: String, value: Measurement<Unit>, polarity: Polarity = .prefersSmaller) {
        self.init(identifier: identifier, displayName: displayName, doubleValue: value.value, unitSymbol: value.unit.symbol, polarity: polarity)
    }
    public var value: Measurement<Unit> { Measurement(value: doubleValue, unit: Unit(symbol: unitSymbol)) }
}
@MainActor @preconcurrency public protocol XCTMetric: NSCopying, NSObjectProtocol {
    func willBeginMeasuring()
    func didStopMeasuring()
    func reportMeasurements(from a: XCTPerformanceMeasurementTimestamp, to b: XCTPerformanceMeasurementTimestamp) throws -> [XCTPerformanceMeasurement]
}
extension XCTMetric {
    public func willBeginMeasuring() {}
    public func didStopMeasuring() {}
}
public final class XCTClockMetric: NSObject, XCTMetric {
    public func copy(with zone: NSZone? = nil) -> Any { XCTClockMetric() }
    public func reportMeasurements(from a: XCTPerformanceMeasurementTimestamp, to b: XCTPerformanceMeasurementTimestamp) throws -> [XCTPerformanceMeasurement] {
        [XCTPerformanceMeasurement(identifier: "com.apple.dt.XCTMetric_Clock.time.monotonic", displayName: "Clock Monotonic Time", doubleValue: Double(b.absoluteTime - a.absoluteTime) / 1e9, unitSymbol: "s")]
    }
}
/// What a process has used since it began: seconds of the processor, KB of memory now and at most, KB written to files
public struct _Used: Sendable {
    public var seconds = 0.0, memory = 0.0, most = 0.0, written = 0.0
    public static func now(ofThread: Bool = false) -> _Used {
        func lines(_ file: String, _ names: String...) -> [Double] {
            let all = ((try? String(contentsOfFile: "/proc/self/" + file, encoding: .utf8)) ?? "").split(separator: "\n")
            return names.map { n in all.first { $0.hasPrefix(n) }.flatMap { $0.dropFirst(n.count).split(whereSeparator: { $0 == " " || $0 == "\t" }).first }.flatMap { Double($0) } ?? 0 }
        }
        var t = timespec()
        clock_gettime(ofThread ? CLOCK_THREAD_CPUTIME_ID : CLOCK_PROCESS_CPUTIME_ID, &t)
        let m = lines("status", "VmRSS:", "VmHWM:")
        return _Used(seconds: Double(t.tv_sec) + Double(t.tv_nsec) / 1e9, memory: m[0], most: m[1], written: lines("io", "wchar:")[0] / 1024)
    }
    /// For another process: what `of` reads
    public var words: String { "\(seconds) \(memory) \(most) \(written)" }
    public init(seconds: Double = 0, memory: Double = 0, most: Double = 0, written: Double = 0) { (self.seconds, self.memory, self.most, self.written) = (seconds, memory, most, written) }
    public init?(words: String) { let n = words.split(separator: " ").compactMap { Double($0) }; if n.count != 4 { return nil }; self.init(seconds: n[0], memory: n[1], most: n[2], written: n[3]) }
}
/// What is used between two moments, by this process or by an app that is driven from outside.
@MainActor private struct Between {
    let ask: () -> _Used
    var from = _Used(), to = _Used()
    init(_ ask: @escaping () -> _Used) { self.ask = ask }
    mutating func begin() { from = ask() }
    mutating func end() { to = ask() }
}
/// What the process, or one thread of it, took of the processor. How many instructions that were isn't known here.
public final class XCTCPUMetric: NSObject, XCTMetric {
    private var used: Between
    private init(_ b: Between) { used = b }
    public convenience override init() { self.init(Between { .now() }) }
    public convenience init(limitingToCurrentThread t: Bool) { self.init(Between { .now(ofThread: t) }) }
    public convenience init(_asking f: @escaping () -> _Used) { self.init(Between(f)) }
    public func copy(with zone: NSZone? = nil) -> Any { XCTCPUMetric(Between(used.ask)) }
    public func willBeginMeasuring() { used.begin() }
    public func didStopMeasuring() { used.end() }
    public func reportMeasurements(from a: XCTPerformanceMeasurementTimestamp, to b: XCTPerformanceMeasurementTimestamp) throws -> [XCTPerformanceMeasurement] {
        [XCTPerformanceMeasurement(identifier: "com.apple.dt.XCTMetric_CPU.time", displayName: "CPU Time", doubleValue: used.to.seconds - used.from.seconds, unitSymbol: "s")]
    }
}
/// How much more memory the process has after it.
public final class XCTMemoryMetric: NSObject, XCTMetric {
    private var used: Between
    private init(_ b: Between) { used = b }
    public convenience override init() { self.init(Between { .now() }) }
    public convenience init(_asking f: @escaping () -> _Used) { self.init(Between(f)) }
    public func copy(with zone: NSZone? = nil) -> Any { XCTMemoryMetric(Between(used.ask)) }
    public func willBeginMeasuring() { used.begin() }
    public func didStopMeasuring() { used.end() }
    public func reportMeasurements(from a: XCTPerformanceMeasurementTimestamp, to b: XCTPerformanceMeasurementTimestamp) throws -> [XCTPerformanceMeasurement] {
        [XCTPerformanceMeasurement(identifier: "com.apple.dt.XCTMetric_Memory.physical_peak", displayName: "Memory Peak Physical", doubleValue: used.to.most, unitSymbol: "kB"),
         XCTPerformanceMeasurement(identifier: "com.apple.dt.XCTMetric_Memory.physical", displayName: "Memory Physical", doubleValue: used.to.memory - used.from.memory, unitSymbol: "kB")]
    }
}
/// How much was written to files.
public final class XCTStorageMetric: NSObject, XCTMetric {
    private var used: Between
    private init(_ b: Between) { used = b }
    public convenience override init() { self.init(Between { .now() }) }
    public convenience init(_asking f: @escaping () -> _Used) { self.init(Between(f)) }
    public func copy(with zone: NSZone? = nil) -> Any { XCTStorageMetric(Between(used.ask)) }
    public func willBeginMeasuring() { used.begin() }
    public func didStopMeasuring() { used.end() }
    public func reportMeasurements(from a: XCTPerformanceMeasurementTimestamp, to b: XCTPerformanceMeasurementTimestamp) throws -> [XCTPerformanceMeasurement] {
        [XCTPerformanceMeasurement(identifier: "com.apple.dt.XCTMetric_Disk.logical_writes", displayName: "Disk Logical Writes", doubleValue: used.to.written - used.from.written, unitSymbol: "kB")]
    }
}
/// The time between two signposts, of the tests or of an app that they drive.
public final class XCTOSSignpostMetric: NSObject, XCTMetric {
    private let subsystem: String, category: String, name: String
    /// What the apps that are open know of it: when each interval began and ended
    nonisolated(unsafe) public static var _elsewhere: ((_ subsystem: String, _ category: String, _ name: String) -> [(UInt64, UInt64)])?
    public init(subsystem: String, category: String, name: String) { (self.subsystem, self.category, self.name) = (subsystem, category, name) }
    public func copy(with zone: NSZone? = nil) -> Any { XCTOSSignpostMetric(subsystem: subsystem, category: category, name: name) }
    public static func _intervals(_ subsystem: String, _ category: String, _ name: String) -> [(UInt64, UInt64)] {
        var open: [UInt64: UInt64] = [:], out: [(UInt64, UInt64)] = []
        for one in _Signposts.of(subsystem, category, name) {
            switch one.type { case .begin: open[one.id] = one.at; case .end: if let from = open.removeValue(forKey: one.id) { out.append((from, one.at)) }; case .event: break }
        }
        return out
    }
    public func reportMeasurements(from a: XCTPerformanceMeasurementTimestamp, to b: XCTPerformanceMeasurementTimestamp) throws -> [XCTPerformanceMeasurement] {
        let all = (Self._intervals(subsystem, category, name) + (Self._elsewhere?(subsystem, category, name) ?? [])).filter { $0.0 >= a.absoluteTime && $0.1 <= b.absoluteTime }
        if all.isEmpty { return [] }
        return [XCTPerformanceMeasurement(identifier: "com.apple.dt.XCTMetric_OSSignpost-\(name).duration", displayName: "Duration (\(name))", doubleValue: all.reduce(0) { $0 + Double($1.1 - $1.0) / 1e9 }, unitSymbol: "s")]
    }
}
/// What the process wrote to files.
public final class XCTStorageMetric: NSObject, XCTMetric {
    private var began = 0.0, took = 0.0
    public func copy(with zone: NSZone? = nil) -> Any { XCTStorageMetric() }
    private func now() -> Double {
        let all = (try? String(contentsOfFile: "/proc/self/io", encoding: .utf8)) ?? ""
        return all.split(separator: "\n").first { $0.hasPrefix("write_bytes:") }.flatMap { Double($0.dropFirst(13)) } ?? 0
    }
    public func willBeginMeasuring() { began = now() }
    public func didStopMeasuring() { took = now() - began }
    public func reportMeasurements(from a: XCTPerformanceMeasurementTimestamp, to b: XCTPerformanceMeasurementTimestamp) throws -> [XCTPerformanceMeasurement] {
        [XCTPerformanceMeasurement(identifier: "com.apple.dt.XCTMetric_Disk.logical_writes", displayName: "Disk Logical Writes", doubleValue: took / 1024, unitSymbol: "kB")]
    }
}
public final class XCTMeasureOptions: NSObject, NSCopying, @unchecked Sendable {
    public struct InvocationOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let manuallyStart = Self(rawValue: 1), manuallyStop = Self(rawValue: 2) }
    public var iterationCount = 5, invocationOptions: InvocationOptions = []
    public class var `default`: XCTMeasureOptions { XCTMeasureOptions() }
    public func copy(with zone: NSZone? = nil) -> Any { let o = XCTMeasureOptions(); (o.iterationCount, o.invocationOptions) = (iterationCount, invocationOptions); return o }
}
public struct XCTPerformanceMetric: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(_ s: String) { rawValue = s }
    public static let wallClockTime = Self("com.apple.XCTPerformanceMetric_WallClockTime")
}

/// What is being measured in a test.
@MainActor final class Measuring {
    private let metrics: [any XCTMetric], manual: XCTMeasureOptions.InvocationOptions
    private var from: XCTPerformanceMeasurementTimestamp?, to: XCTPerformanceMeasurementTimestamp?
    init(_ m: [any XCTMetric], _ o: XCTMeasureOptions.InvocationOptions) { (metrics, manual) = (m, o) }
    func start() { for m in metrics { m.willBeginMeasuring() }; from = XCTPerformanceMeasurementTimestamp() }
    func stop() { guard from != nil, to == nil else { return }; to = XCTPerformanceMeasurementTimestamp(); for m in metrics { m.didStopMeasuring() } }
    /// Once; what it took is asked for when all are over.
    func turn(_ block: () -> Void) -> (XCTPerformanceMeasurementTimestamp, XCTPerformanceMeasurementTimestamp) {
        (from, to) = (nil, nil)
        if !manual.contains(.manuallyStart) { start() }
        block()
        stop()
        let now = XCTPerformanceMeasurementTimestamp()
        return (from ?? now, to ?? now)
    }
    static func tell(_ name: String, _ unit: String, _ id: String, _ polarity: XCTPerformanceMeasurement.Polarity, _ all: [Double], _ place: String, _ test: String) {
        let mean = all.reduce(0, +) / Double(max(1, all.count)), off = (all.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(max(1, all.count))).squareRoot()
        func f(_ v: Double, _ n: Int) -> String { String(format: "%.\(n)f", v) }
        let likes = polarity == .prefersLarger ? "prefers larger" : polarity == .prefersSmaller ? "prefers smaller" : "unspecified"
        print("\(place): Test Case '\(test)' measured [\(name), \(unit)] average: \(f(mean, 3)), relative standard deviation: \(f(mean == 0 ? 0 : off / mean * 100, 3))%, values: [\(all.map { f($0, 6) }.joined(separator: ", "))], performanceMetricID:\(id), baselineName: \"\", baselineAverage: , polarity: \(likes), maxPercentRegression: 10.000%, maxPercentRelativeStandardDeviation: 10.000%, maxRegression: 0.100, maxStandardDeviation: 0.100")
    }
}
