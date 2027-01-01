import Foundation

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
/// What the process, or one thread of it, took of the processor. How many instructions that were isn't known here.
public final class XCTCPUMetric: NSObject, XCTMetric {
    private let ofThread: Bool
    private var began = 0.0, took = 0.0
    public override init() { ofThread = false }
    public init(limitingToCurrentThread t: Bool) { ofThread = t }
    public func copy(with zone: NSZone? = nil) -> Any { XCTCPUMetric(limitingToCurrentThread: ofThread) }
    private func now() -> Double { var t = timespec(); clock_gettime(ofThread ? CLOCK_THREAD_CPUTIME_ID : CLOCK_PROCESS_CPUTIME_ID, &t); return Double(t.tv_sec) + Double(t.tv_nsec) / 1e9 }
    public func willBeginMeasuring() { began = now() }
    public func didStopMeasuring() { took = now() - began }
    public func reportMeasurements(from a: XCTPerformanceMeasurementTimestamp, to b: XCTPerformanceMeasurementTimestamp) throws -> [XCTPerformanceMeasurement] {
        [XCTPerformanceMeasurement(identifier: "com.apple.dt.XCTMetric_CPU.time", displayName: "CPU Time", doubleValue: took, unitSymbol: "s")]
    }
}
/// How much more memory the process has after it.
public final class XCTMemoryMetric: NSObject, XCTMetric {
    private var began = 0.0, took = 0.0, most = 0.0
    public func copy(with zone: NSZone? = nil) -> Any { XCTMemoryMetric() }
    private func now(_ what: String) -> Double {
        let all = (try? String(contentsOfFile: "/proc/self/status", encoding: .utf8)) ?? ""
        return all.split(separator: "\n").first { $0.hasPrefix(what) }.flatMap { $0.split(whereSeparator: { $0 == " " || $0 == "\t" }).dropFirst().first }.flatMap { Double($0) } ?? 0
    }
    public func willBeginMeasuring() { began = now("VmRSS:") }
    public func didStopMeasuring() { took = now("VmRSS:") - began; most = now("VmHWM:") }
    public func reportMeasurements(from a: XCTPerformanceMeasurementTimestamp, to b: XCTPerformanceMeasurementTimestamp) throws -> [XCTPerformanceMeasurement] {
        [XCTPerformanceMeasurement(identifier: "com.apple.dt.XCTMetric_Memory.physical_peak", displayName: "Memory Peak Physical", doubleValue: most, unitSymbol: "kB"),
         XCTPerformanceMeasurement(identifier: "com.apple.dt.XCTMetric_Memory.physical", displayName: "Memory Physical", doubleValue: took, unitSymbol: "kB")]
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
