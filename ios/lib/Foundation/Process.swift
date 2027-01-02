@_foreign("NSOperatingSystemVersion") public struct OperatingSystemVersion: Hashable, Codable, Sendable {
    public var majorVersion: Int, minorVersion: Int, patchVersion: Int
    public init() { self.init(majorVersion: 0, minorVersion: 0, patchVersion: 0) }
    public init(majorVersion: Int, minorVersion: Int, patchVersion: Int) { (self.majorVersion, self.minorVersion, self.patchVersion) = (majorVersion, minorVersion, patchVersion) }
}
open class ProcessInfo: NSObject, @unchecked Sendable {
    @_foreign("NSProcessInfoThermalState") public enum ThermalState: Int, Sendable { case nominal, fair, serious, critical }
    @_foreign("NSActivityOptions") public struct ActivityOptions: OptionSet, Sendable {
        public let rawValue: UInt64
        public init(rawValue: UInt64) { self.rawValue = rawValue }
        public static let idleDisplaySleepDisabled = Self(rawValue: 1 << 40), idleSystemSleepDisabled = Self(rawValue: 1 << 20), suddenTerminationDisabled = Self(rawValue: 1 << 14), automaticTerminationDisabled = Self(rawValue: 1 << 15)
        public static let userInitiated = Self(rawValue: 0xffffff | 1 << 20), userInitiatedAllowingIdleSystemSleep = Self(rawValue: 0xffffff & ~(1 << 20)), background = Self(rawValue: 0xff), latencyCritical = Self(rawValue: 0xff00000000), userInteractive = Self(rawValue: 0xffffff | 1 << 20 | 0xff00000000)
    }
    public static let processInfo = ProcessInfo()
    /// What the simulated phone runs.
    nonisolated(unsafe) public static var version = OperatingSystemVersion(majorVersion: 27, minorVersion: 2, patchVersion: 0)
    nonisolated(unsafe) public static var build = "24C52"

    open var environment: [String: String] {
        var out: [String: String] = [:]
        for s in _native_environment() { if let eq = s.utf8.firstIndex(of: 61) { out[String(s[..<eq])] = String(s[s.utf8.index(after: eq)...]) } }
        return out
    }
    /// One of them, without a table of all.
    func value(_ name: String) -> String? {
        for s in _native_environment() where s.utf8.count > name.utf8.count && s.utf8.starts(with: name.utf8) { let r = s.utf8.dropFirst(name.utf8.count); if r.first == 61 { return String(Substring(r.dropFirst())) } }
        return nil
    }
    open var arguments: [String] { _native_arguments() }
    open var processIdentifier: Int32 { _native_pid() }
    private var called: String?
    open var processName: String { get { called ?? Paths.last(arguments.first ?? _native_program()) } set { called = newValue } }
    open var hostName: String { Files.read("/etc/hostname").map { String(decoding: $0, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines) } ?? "localhost" }
    /// Nobody in the simulator: see `getpwuid`.
    open var userName: String { value("SIMULATOR_UDID") != nil ? "" : Files.owner(Int(_native_user()), "/etc/passwd") ?? value("USER") ?? "mobile" }
    open var fullUserName: String { userName }
    open var globallyUniqueString: String { "\(UUID().uuidString)-\(processIdentifier)-\(String(_native_uptime(), radix: 16, uppercase: true))" }
    open var systemUptime: TimeInterval { Double(_native_uptime()) / 1e9 }
    open var operatingSystemVersion: OperatingSystemVersion { ProcessInfo.version }
    open var operatingSystemVersionString: String { let v = ProcessInfo.version; return "Version \(v.majorVersion).\(v.minorVersion)\(v.patchVersion > 0 ? ".\(v.patchVersion)" : "") (Build \(ProcessInfo.build))" }
    open func isOperatingSystemAtLeast(_ v: OperatingSystemVersion) -> Bool { let o = operatingSystemVersion; return (o.majorVersion, o.minorVersion, o.patchVersion) >= (v.majorVersion, v.minorVersion, v.patchVersion) }
    private lazy var cores = max(1, (Files.read("/proc/cpuinfo") ?? []).split(separator: 10).lazy.filter { $0.starts(with: "processor".utf8) }.count)
    open var processorCount: Int { cores }
    open var activeProcessorCount: Int { cores }
    open var physicalMemory: UInt64 {
        for line in (Files.read("/proc/meminfo") ?? []).split(separator: 10) where line.starts(with: "MemTotal:".utf8) { return line.reduce(0) { $1 >= 48 && $1 <= 57 ? $0 * 10 + UInt64($1 - 48) : $0 } * 1024 }
        return 0
    }
    open var thermalState: ThermalState { .nominal }
    open var isLowPowerModeEnabled: Bool { false }
    open var isMacCatalystApp: Bool { false }
    open var isiOSAppOnMac: Bool { false }
    open func beginActivity(options: ActivityOptions = [], reason: String) -> any NSObjectProtocol { NSString(holding: reason) }
    open func endActivity(_ activity: any NSObjectProtocol) {}
    open func performActivity(options: ActivityOptions = [], reason: String, using f: @escaping () -> Void) { f() }
    open func disableSuddenTermination() {}
    open func enableSuddenTermination() {}
    open func disableAutomaticTermination(_ reason: String) {}
    open func enableAutomaticTermination(_ reason: String) {}
    open var automaticTerminationSupportEnabled: Bool { get { false } set {} }
}
extension ProcessInfo { public static let thermalStateDidChangeNotification = NSNotification.Name("NSProcessInfoThermalStateDidChangeNotification") }
extension NSNotification.Name { public static let NSProcessInfoPerformanceProfileDidChange = NSNotification.Name("com.apple.system.performance_profile_changed") }
extension NSNotification.Name { public static let NSProcessInfoPowerStateDidChange = NSNotification.Name("NSProcessInfoPowerStateDidChangeNotification") }
