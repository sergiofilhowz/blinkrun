// When a picture is shown: a fraction of a second, and a stamp with the clocks of the machine and of the film.

@_foreign public struct CVTime: Hashable, Sendable {
    public var timeValue: Int64 = 0, timeScale: Int32 = 0, flags: Int32 = 0
    public init() {}
    public init(timeValue: Int64, timeScale: Int32, flags: Int32) { (self.timeValue, self.timeScale, self.flags) = (timeValue, timeScale, flags) }
    public init(timeValue: Int64, timeScale: Int32) { self.init(timeValue: timeValue, timeScale: timeScale, flags: 0) }
    public var flagOptions: CVTimeFlags { get { CVTimeFlags(rawValue: flags) } set { flags = newValue.rawValue } }
    public static var zero: CVTime { kCVZeroTime }
    public static var indefinite: CVTime { kCVIndefiniteTime }
}
public let kCVZeroTime = CVTime(timeValue: 0, timeScale: 1, flags: 0), kCVIndefiniteTime = CVTime(timeValue: 0, timeScale: 0, flags: 1)
public struct CVTimeFlags: OptionSet, Sendable { public let rawValue: Int32; public init(rawValue: Int32) { self.rawValue = rawValue }; public static var isIndefinite: Self { Self(rawValue: 1) } }
public enum CVSMPTETimeType: UInt32, Sendable { case type24, type25, type30Drop, type30, type2997, type2997Drop, type60, type5994 }
public struct CVSMPTETimeFlags: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static var valid: Self { Self(rawValue: 1) }; public static var running: Self { Self(rawValue: 2) } }
public struct CVTimeStampFlags: OptionSet, Sendable {
    public let rawValue: UInt64
    public init(rawValue: UInt64) { self.rawValue = rawValue }
    private static func bit(_ i: Int) -> Self { Self(rawValue: 1 << i) }
    public static var videoTimeValid: Self { bit(0) }
    public static var hostTimeValid: Self { bit(1) }
    public static var smpteTimeValid: Self { bit(2) }
    public static var videoRefreshPeriodValid: Self { bit(3) }
    public static var rateScalarValid: Self { bit(4) }
    public static var topField: Self { bit(16) }
    public static var bottomField: Self { bit(17) }
    public static var videoHostTimeValid: Self { [videoTimeValid, hostTimeValid] }
    public static var isInterlaced: Self { [topField, bottomField] }
}
@_foreign public struct CVSMPTETime: Sendable {
    public var subframes: Int16 = 0, subframeDivisor: Int16 = 0, counter: UInt32 = 0, type: UInt32 = 0, flags: UInt32 = 0, hours: Int16 = 0, minutes: Int16 = 0, seconds: Int16 = 0, frames: Int16 = 0
    public init() {}
    public init(subframes: Int16, subframeDivisor: Int16, counter: UInt32, type: UInt32, flags: UInt32, hours: Int16, minutes: Int16, seconds: Int16, frames: Int16) {
        (self.subframes, self.subframeDivisor, self.counter, self.type, self.flags) = (subframes, subframeDivisor, counter, type, flags)
        (self.hours, self.minutes, self.seconds, self.frames) = (hours, minutes, seconds, frames)
    }
    public var flagOptions: CVSMPTETimeFlags { get { CVSMPTETimeFlags(rawValue: flags) } set { flags = newValue.rawValue } }
    public var typeOptions: CVSMPTETimeType { get { CVSMPTETimeType(rawValue: type) ?? .type24 } set { type = newValue.rawValue } }
}
@_foreign public struct CVTimeStamp: Sendable {
    public var version: UInt32 = 0, videoTimeScale: Int32 = 0, videoTime: Int64 = 0, hostTime: UInt64 = 0, rateScalar = 0.0, videoRefreshPeriod: Int64 = 0, smpteTime = CVSMPTETime(), flags: UInt64 = 0, reserved: UInt64 = 0
    public init() {}
    public init(version: UInt32, videoTimeScale: Int32, videoTime: Int64, hostTime: UInt64, rateScalar: Double, videoRefreshPeriod: Int64, smpteTime: CVSMPTETime, flags: UInt64, reserved: UInt64) {
        (self.version, self.videoTimeScale, self.videoTime, self.hostTime, self.rateScalar) = (version, videoTimeScale, videoTime, hostTime, rateScalar)
        (self.videoRefreshPeriod, self.smpteTime, self.flags, self.reserved) = (videoRefreshPeriod, smpteTime, flags, reserved)
    }
    /// What is given is what is marked as known.
    public init(videoTime: CVTime? = nil, hostTime: UInt64? = nil, rateScaler: Double? = nil, videoRefreshPeriod: Int64? = nil, smpteTime: CVSMPTETime? = nil, additionalFlags: CVTimeStampFlags = []) {
        var f = additionalFlags
        if let videoTime { (self.videoTime, videoTimeScale) = (videoTime.timeValue, videoTime.timeScale); f.insert(.videoTimeValid) }
        if let hostTime { self.hostTime = hostTime; f.insert(.hostTimeValid) }
        if let rateScaler { rateScalar = rateScaler; f.insert(.rateScalarValid) }
        if let videoRefreshPeriod { self.videoRefreshPeriod = videoRefreshPeriod; f.insert(.videoRefreshPeriodValid) }
        if let smpteTime { self.smpteTime = smpteTime; f.insert(.smpteTimeValid) }
        flags = f.rawValue
    }
    public var flagOptions: CVTimeStampFlags { get { CVTimeStampFlags(rawValue: flags) } set { flags = newValue.rawValue } }
}
public func CVGetCurrentHostTime() -> UInt64 { mach_absolute_time() }
public func CVGetHostClockFrequency() -> Double { var i = mach_timebase_info_data_t(); mach_timebase_info(&i); return 1e9 * Double(i.denom) / Double(i.numer) }
public func CVGetHostClockMinimumTimeDelta() -> UInt32 { 1 }
