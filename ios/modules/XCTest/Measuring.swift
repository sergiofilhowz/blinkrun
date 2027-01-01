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
    @_foreign("XCTPerformanceMeasurementPolarity") public enum Polarity: Int, Sendable { case prefersSmaller = -1, unspecified, prefersLarger }
    public let identifier: String, displayName: String, doubleValue: Double, unitSymbol: String, polarity: Polarity
    public init(identifier: String, displayName: String, doubleValue: Double, unitSymbol: String, polarity: Polarity) {
        (self.identifier, self.displayName, self.doubleValue, self.unitSymbol, self.polarity) = (identifier, displayName, doubleValue, unitSymbol, polarity)
    }
    public convenience init(identifier: String, displayName: String, doubleValue: Double, unitSymbol: String) { self.init(identifier: identifier, displayName: displayName, doubleValue: doubleValue, unitSymbol: unitSymbol, polarity: .prefersSmaller) }
    public convenience init(identifier: String, displayName: String, value: Measurement<Unit>) { self.init(identifier: identifier, displayName: displayName, value: value, polarity: .prefersSmaller) }
    public convenience init(identifier: String, displayName: String, value: Measurement<Unit>, polarity: Polarity) {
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
    public init(seconds: Double = 0, memory: Double = 0, most: Double = 0, written: Double = 0) { (self.seconds, self.memory, self.most, self.written) = (seconds, memory, most, written) }
    /// Of this process, or of another one that is known by its number
    public static func now(of pid: pid_t? = nil) -> _Used {
        let place = "/proc/\(pid.map { "\($0)" } ?? "self")/"
        func lines(_ file: String, _ names: String...) -> [Double] {
            let all = ((try? String(contentsOfFile: place + file, encoding: .utf8)) ?? "").split(separator: "\n")
            return names.map { n in all.first { $0.hasPrefix(n) }.flatMap { $0.dropFirst(n.count).split(whereSeparator: { $0 == " " || $0 == "\t" }).first }.flatMap { Double($0) } ?? 0 }
        }
        var t = timespec()
        if pid == nil { clock_gettime(CLOCK_PROCESS_CPUTIME_ID, &t) } else {
            // Each thread says how many nanoseconds it ran.
            let all = (try? FileManager.default.contentsOfDirectory(atPath: place + "task")) ?? []
            let ran = all.reduce(0) { sum, one in sum + ((try? String(contentsOfFile: place + "task/\(one)/schedstat", encoding: .utf8))?.split(separator: " ").first.flatMap { Int($0) } ?? 0) }
            (t.tv_sec, t.tv_nsec) = (ran / 1_000_000_000, ran % 1_000_000_000)
        }
        let m = lines("status", "VmRSS:", "VmHWM:")
        return _Used(seconds: Double(t.tv_sec) + Double(t.tv_nsec) / 1e9, memory: m[0], most: m[1], written: lines("io", "wchar:")[0] / 1024)
    }
}
/// What is used between two moments, by this process or by an app that is driven from outside.
@MainActor private struct Between {
    let ask: () -> _Used
    /// The app that it is about, by its bundle
    let app: String?
    var from = _Used(), to = _Used()
    init(_ app: String? = nil, _ ask: @escaping () -> _Used) { (self.app, self.ask) = (app, ask) }
    var again: Between { Between(app, ask) }
    func found(_ kind: String, _ what: String, _ title: String, _ value: Double, _ unit: String) -> XCTPerformanceMeasurement {
        let whose = app.map { "-" + $0 } ?? "", name = app.map { " (\($0.split(separator: ".").last ?? ""))" } ?? ""
        return XCTPerformanceMeasurement(identifier: "com.apple.dt.XCTMetric_\(kind)\(whose).\(what)", displayName: title + name, doubleValue: value, unitSymbol: unit)
    }
    mutating func begin() { from = ask() }
    mutating func end() { to = ask() }
}
/// What the process took of the processor. How many instructions and cycles that were isn't known here, and of one thread Apple's simulator says
/// nothing at all.
public final class XCTCPUMetric: NSObject, XCTMetric {
    private var used: Between, isOfThread = false
    private init(_ b: Between) { used = b }
    public convenience override init() { self.init(Between { .now() }) }
    public convenience init(limitingToCurrentThread t: Bool) { self.init(Between { .now() }); isOfThread = t }
    public convenience init(_of app: String, _ f: @escaping () -> _Used) { self.init(Between(app, f)) }
    public func copy(with zone: NSZone? = nil) -> Any { { let m = XCTCPUMetric(used.again); m.isOfThread = isOfThread; return m }() }
    public func willBeginMeasuring() { used.begin() }
    public func didStopMeasuring() { used.end() }
    public func reportMeasurements(from a: XCTPerformanceMeasurementTimestamp, to b: XCTPerformanceMeasurementTimestamp) throws -> [XCTPerformanceMeasurement] {
        isOfThread ? [] : [used.found("CPU", "time", "CPU Time", used.to.seconds - used.from.seconds, "s")]
    }
}
/// How much more memory the process has after it.
public final class XCTMemoryMetric: NSObject, XCTMetric {
    private var used: Between
    private init(_ b: Between) { used = b }
    public convenience override init() { self.init(Between { .now() }) }
    public convenience init(_of app: String, _ f: @escaping () -> _Used) { self.init(Between(app, f)) }
    public func copy(with zone: NSZone? = nil) -> Any { XCTMemoryMetric(used.again) }
    public func willBeginMeasuring() { used.begin() }
    public func didStopMeasuring() { used.end() }
    public func reportMeasurements(from a: XCTPerformanceMeasurementTimestamp, to b: XCTPerformanceMeasurementTimestamp) throws -> [XCTPerformanceMeasurement] {
        [used.found("Memory", "physical_peak", "Memory Peak Physical", used.to.most, "kB"), used.found("Memory", "physical", "Memory Physical", used.to.memory - used.from.memory, "kB")]
            + (used.app == nil ? [] : [used.found("Memory", "physical_absolute", "Absolute Memory Physical", used.to.memory, "kB")])
    }
}
/// How much was written to files.
public final class XCTStorageMetric: NSObject, XCTMetric {
    private var used: Between
    private init(_ b: Between) { used = b }
    public convenience override init() { self.init(Between { .now() }) }
    public convenience init(_of app: String, _ f: @escaping () -> _Used) { self.init(Between(app, f)) }
    public func copy(with zone: NSZone? = nil) -> Any { XCTStorageMetric(used.again) }
    public func willBeginMeasuring() { used.begin() }
    public func didStopMeasuring() { used.end() }
    public func reportMeasurements(from a: XCTPerformanceMeasurementTimestamp, to b: XCTPerformanceMeasurementTimestamp) throws -> [XCTPerformanceMeasurement] {
        [used.found("Disk", "logical_writes", "Disk Logical Writes", used.to.written - used.from.written, "kB")]
    }
}
/// The time between two signposts, of the tests or of an app that they drive.
public final class XCTOSSignpostMetric: NSObject, XCTMetric {
    private let subsystem: String, category: String, name: String
    /// What the apps that are open know of it: when each interval began and ended
    nonisolated(unsafe) public static var _elsewhere: ((_ subsystem: String, _ category: String, _ name: String) -> [(UInt64, UInt64)])?
    /// Those that UIKit has of its own
    private convenience init(own: String) { self.init(subsystem: "com.apple.UIKit", category: "UIKit", name: own) }
    public class var navigationTransitionMetric: any XCTMetric { XCTOSSignpostMetric(own: "NavigationTransition") }
    public class var customNavigationTransitionMetric: any XCTMetric { XCTOSSignpostMetric(own: "CustomNavigationTransition") }
    public class var scrollingAndDecelerationMetric: any XCTMetric { XCTOSSignpostMetric(own: "Scroll_DraggingAndDeceleration") }
    public class var scrollDecelerationMetric: any XCTMetric { XCTOSSignpostMetric(own: "Scroll_Deceleration") }
    public class var scrollDraggingMetric: any XCTMetric { XCTOSSignpostMetric(own: "Scroll_Dragging") }
    /// Older than the metric that it stands for
    private var launch: XCTApplicationLaunchMetric?
    public class var applicationLaunch: XCTOSSignpostMetric { let m = XCTOSSignpostMetric(own: "ApplicationLaunch"); m.launch = XCTApplicationLaunchMetric(); return m }
    public init(subsystem: String, category: String, name: String) { (self.subsystem, self.category, self.name) = (subsystem, category, name) }
    public func copy(with zone: NSZone? = nil) -> Any { let m = XCTOSSignpostMetric(subsystem: subsystem, category: category, name: name); m.launch = launch?.copy(with: nil) as? XCTApplicationLaunchMetric; return m }
    public func willBeginMeasuring() { launch?.willBeginMeasuring() }
    public func didStopMeasuring() { launch?.didStopMeasuring() }
    public func reportMeasurements(from a: XCTPerformanceMeasurementTimestamp, to b: XCTPerformanceMeasurementTimestamp) throws -> [XCTPerformanceMeasurement] {
        if let launch { return try launch.reportMeasurements(from: a, to: b) }
        let all = (_Signposts.intervals(subsystem, category, name) + (Self._elsewhere?(subsystem, category, name) ?? [])).filter { $0.0 >= a.absoluteTime && $0.1 <= b.absoluteTime }
        if all.isEmpty { return [] }
        return [XCTPerformanceMeasurement(identifier: "com.apple.dt.XCTMetric_OSSignpost-\(name).duration", displayName: "Duration (\(name))", doubleValue: all.reduce(0) { $0 + Double($1.1 - $1.0) / 1e9 }, unitSymbol: "s")]
    }
}
/// What an app had to leave out of what it was to show. Apple's simulator measures nothing of it either: only a phone does.
public final class XCTHitchMetric: NSObject, XCTMetric {
    public override init() {}
    public func copy(with zone: NSZone? = nil) -> Any { XCTHitchMetric() }
    public func reportMeasurements(from a: XCTPerformanceMeasurementTimestamp, to b: XCTPerformanceMeasurementTimestamp) throws -> [XCTPerformanceMeasurement] { [] }
}
/// From when an app was asked to open until it shows its first screen, or until it answers a finger.
public final class XCTApplicationLaunchMetric: NSObject, XCTMetric {
    /// When each app that a test opened was asked for, was there, and was at rest
    public static var _launches: [(from: UInt64, seen: UInt64, ready: UInt64)] = []
    private let waits: Bool
    public convenience override init() { self.init(waitUntilResponsive: false) }
    public init(waitUntilResponsive w: Bool) { waits = w }
    public func copy(with zone: NSZone? = nil) -> Any { XCTApplicationLaunchMetric(waitUntilResponsive: waits) }
    public func reportMeasurements(from a: XCTPerformanceMeasurementTimestamp, to b: XCTPerformanceMeasurementTimestamp) throws -> [XCTPerformanceMeasurement] {
        let all = Self._launches.filter { $0.from >= a.absoluteTime && $0.seen <= b.absoluteTime }, name = waits ? "ApplicationFirstFramePresentationResponsive" : "AppLaunch"
        if all.isEmpty { return [] }
        return [XCTPerformanceMeasurement(identifier: "com.apple.dt.XCTMetric_ApplicationLaunch-\(name).duration", displayName: "Duration (\(name))", doubleValue: all.reduce(0) { $0 + Double((waits ? $1.ready : $1.seen) - $1.from) / 1e9 } / Double(all.count), unitSymbol: "s")]
    }
}
public final class XCTMeasureOptions: NSObject, NSCopying, @unchecked Sendable {
    @_foreign("XCTMeasurementInvocationOptions") public struct InvocationOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let manuallyStart = Self(rawValue: 1), manuallyStop = Self(rawValue: 2) }
    public var iterationCount = 5, invocationOptions: InvocationOptions = []
    public class var `default`: XCTMeasureOptions { XCTMeasureOptions() }
    public func copy(with zone: NSZone? = nil) -> Any { let o = XCTMeasureOptions(); (o.iterationCount, o.invocationOptions) = (iterationCount, invocationOptions); return o }
}
@_foreign public struct XCTPerformanceMetric: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(_ s: String) { rawValue = s }
    public static let wallClockTime = Self("com.apple.XCTPerformanceMetric_WallClockTime")
}

/// What is being measured in a test, once.
@MainActor final class Measuring {
    enum Wrong: String {
        case unbegun = "-startMeasuring wasn't called this iteration in manualStart mode", unended = "-stopMeasuring wasn't called this iteration in manualStop mode"
        case ended = "-stopMeasuring shouldn't be called in autoStop mode"
    }
    private let metrics: [any XCTMetric], manual: XCTMeasureOptions.InvocationOptions
    private var from: XCTPerformanceMeasurementTimestamp?, to: XCTPerformanceMeasurementTimestamp?
    /// What the block did that it shouldn't have, said when all are over
    private(set) var wrong: Wrong?
    /// And what the one of the turn before did
    let before: Wrong?
    init(_ m: [any XCTMetric], _ o: XCTMeasureOptions.InvocationOptions, _ w: Wrong?) { (metrics, manual, before) = (m, o, w) }
    func start() { for m in metrics { m.willBeginMeasuring() }; from = XCTPerformanceMeasurementTimestamp() }
    private func end() { to = XCTPerformanceMeasurementTimestamp(); for m in metrics { m.didStopMeasuring() } }
    /// Asked for by the block
    func stop() {
        if from == nil { Going.breaks(Wrong.unbegun.rawValue) }
        if manual.contains(.manuallyStop) { end() } else { wrong = .ended }
    }
    func turn(_ block: () -> Void) {
        if !manual.contains(.manuallyStart) { start() }
        block()
        if from == nil { wrong = .unbegun } else if !manual.contains(.manuallyStop) { end() } else if to == nil { wrong = .unended }
    }
    func measured() throws -> [XCTPerformanceMeasurement] { guard let from, let to else { return [] }; return try metrics.flatMap { try $0.reportMeasurements(from: from, to: to) } }
    static func tell(_ name: String, _ unit: String, _ id: String, _ polarity: XCTPerformanceMeasurement.Polarity, _ all: [Double], _ place: (String, UInt), _ test: String, slack: String = "0.000") {
        let mean = all.reduce(0, +) / Double(max(1, all.count)), off = (all.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(max(1, all.count))).squareRoot()
        func f(_ v: Double, _ n: Int) -> String { String(format: "%.\(n)f", v) }
        let likes = polarity == .prefersLarger ? "prefers larger" : polarity == .prefersSmaller ? "prefers smaller" : "unspecified"
        print("\(place.0):\(place.1): Test Case '\(test)' measured [\(name), \(unit)] average: \(f(mean, 3)), relative standard deviation: \(f(mean == 0 ? 0 : off / mean * 100, 3))%, values: [\(all.map { f($0, 6) }.joined(separator: ", "))], performanceMetricID:\(id), baselineName: \"\", baselineAverage: , polarity: \(likes), maxPercentRegression: 10.000%, maxPercentRelativeStandardDeviation: 10.000%, maxRegression: \(slack), maxStandardDeviation: \(slack)")
    }
}
/// The older way, which has only the time
@MainActor final class Timing {
    private var from: TimeInterval?, to: TimeInterval?
    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }
    var seconds: TimeInterval { (to ?? 0) - (from ?? 0) }
    func start() {
        if from != nil { Going.breaks("Already called -startMeasuring once this iteration.") }
        from = now
    }
    func stop() {
        if from == nil { Going.breaks("Cannot stop measuring before starting measuring") }
        if to != nil { Going.breaks("Already called -stopMeasuring once this iteration.") }
        to = now
    }
    func end() {
        if from == nil { Going.breaks("-startMeasuring must be called during the block.") }
        if to == nil { to = now }
    }
}
