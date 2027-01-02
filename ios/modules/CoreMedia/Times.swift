@_spi(Modules) @_exported import AudioToolbox
@_exported import CoreVideo

// Times are fractions: what they come to is exact as long as it can be written down, and says so when it isn't.

public typealias CMTimeValue = Int64
public typealias CMTimeScale = Int32
public typealias CMTimeEpoch = Int64
public typealias CMItemCount = CFIndex
public typealias CMItemIndex = CFIndex
public typealias CMBaseClassVersion = UInt
public typealias CMStructVersion = UInt
public typealias CMPersistentTrackID = Int32
public var kCMPersistentTrackID_Invalid: CMPersistentTrackID { 0 }
public var kCMTimeMaxTimescale: Int { 0x7fff_ffff }

@_foreign public struct CMTimeFlags: OptionSet, Sendable, Hashable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let valid = Self(rawValue: 1), hasBeenRounded = Self(rawValue: 2), positiveInfinity = Self(rawValue: 4), negativeInfinity = Self(rawValue: 8), indefinite = Self(rawValue: 16)
    public static let impliedValueFlagsMask: Self = [.positiveInfinity, .negativeInfinity, .indefinite]
}
@_foreign public enum CMTimeRoundingMethod: UInt32, Sendable {
    case roundHalfAwayFromZero = 1, roundTowardZero, roundAwayFromZero, quickTime, roundTowardPositiveInfinity, roundTowardNegativeInfinity
    public static let `default` = roundHalfAwayFromZero
}

/// What is counted in where the scales of two times have no other in common
private let billion: CMTimeScale = 1_000_000_000

@_foreign public struct CMTime: Hashable, Comparable, Sendable {
    public var value: CMTimeValue, timescale: CMTimeScale, flags: CMTimeFlags, epoch: CMTimeEpoch
    public init() { (value, timescale, flags, epoch) = (0, 0, [], 0) }
    public init(value: CMTimeValue, timescale: CMTimeScale, flags: CMTimeFlags, epoch: CMTimeEpoch) { (self.value, self.timescale, self.flags, self.epoch) = (value, timescale, flags, epoch) }
    /// A scale that isn't above nothing makes no time.
    public init(value: CMTimeValue, timescale: CMTimeScale) { self = timescale > 0 ? Self(value: value, timescale: timescale, flags: .valid, epoch: 0) : .invalid }
    public init(seconds s: Double, preferredTimescale t: CMTimeScale) {
        guard t > 0 else { self = .invalid; return }
        // What is no number is none of the scale's pieces, and what lies between two pieces is cut off.
        guard !s.isNaN else { self.init(value: 0, timescale: t, flags: [.valid, .hasBeenRounded], epoch: 0); return }
        var scale = t
        while scale > 1, abs(s * Double(scale)) >= 0x1p63 { scale /= 2 }
        let all = s * Double(scale), v = all.rounded(.towardZero)
        guard abs(v) < 0x1p63 else { self = s > 0 ? .positiveInfinity : .negativeInfinity; return }
        self.init(value: CMTimeValue(v), timescale: scale)
        if v != all { flags.insert(.hasBeenRounded) }
    }
    /// A fraction as well as it can be written: with a smaller scale if its value is too large, and far away if that doesn't help.
    fileprivate init(_ v: Int128, _ scale: Int128, rounded: Bool = false, epoch: CMTimeEpoch = 0) {
        var at = scale > 0x7fff_ffff ? Int128(billion) : scale, (own, inexact) = Self.to(v, scale, at, .default)
        while Int64(exactly: own) == nil, at > 1 { at /= 2; (own, inexact) = Self.to(v, scale, at, .default) }
        guard let fits = Int64(exactly: own) else { self = v > 0 ? .positiveInfinity : .negativeInfinity; return }
        self.init(value: fits, timescale: CMTimeScale(at), flags: rounded || inexact ? [.valid, .hasBeenRounded] : .valid, epoch: epoch)
    }
    /// A value of one scale in another, and whether something was lost
    private static func to(_ v: Int128, _ from: Int128, _ to: Int128, _ how: CMTimeRoundingMethod) -> (Int128, Bool) {
        if from == to { return (v, false) }
        let (q, r) = (v * to).quotientAndRemainder(dividingBy: from), way: Int128 = v < 0 ? -1 : 1
        guard r != 0 else { return (q, false) }
        let up = switch how {
        case .roundHalfAwayFromZero: abs(r) * 2 >= from
        case .roundTowardZero: false
        case .roundAwayFromZero: true
        // To a coarser scale it goes down, to a finer one away from zero.
        case .quickTime: to > from || v < 0
        case .roundTowardPositiveInfinity: v > 0
        case .roundTowardNegativeInfinity: v < 0
        }
        return (up ? q + way : q, true)
    }
    public static let zero = Self(value: 0, timescale: 1), invalid = Self(), indefinite = Self(value: 0, timescale: 0, flags: [.valid, .indefinite], epoch: 0)
    public static let positiveInfinity = Self(value: 0, timescale: 0, flags: [.valid, .positiveInfinity], epoch: 0), negativeInfinity = Self(value: 0, timescale: 0, flags: [.valid, .negativeInfinity], epoch: 0)
    public var isValid: Bool { flags.contains(.valid) }
    public var isIndefinite: Bool { isValid && flags.contains(.indefinite) }
    public var isPositiveInfinity: Bool { isValid && flags.contains(.positiveInfinity) }
    public var isNegativeInfinity: Bool { isValid && flags.contains(.negativeInfinity) }
    public var isNumeric: Bool { isValid && flags.isDisjoint(with: .impliedValueFlagsMask) }
    public var hasBeenRounded: Bool { isNumeric && flags.contains(.hasBeenRounded) }
    public var seconds: Double { isNumeric ? Double(value) / Double(timescale) : isPositiveInfinity ? .infinity : isNegativeInfinity ? -.infinity : .nan }
    public func convertScale(_ t: CMTimeScale, method: CMTimeRoundingMethod) -> CMTime {
        guard isNumeric else { return self }
        guard t > 0, timescale > 0 else { return .invalid }
        let (v, inexact) = Self.to(Int128(value), Int128(timescale), Int128(t), method)
        guard let fits = Int64(exactly: v) else { return v > 0 ? .positiveInfinity : .negativeInfinity }
        return Self(value: fits, timescale: t, flags: inexact ? flags.union(.hasBeenRounded) : flags, epoch: epoch)
    }
    /// Where it stands among all: what has no number lies beyond the others, and nothing at all last.
    private var rank: Int { !isValid ? 4 : isPositiveInfinity ? 3 : isIndefinite ? 2 : isNegativeInfinity ? 0 : 1 }
    fileprivate static func compare(_ a: Self, _ b: Self) -> Int32 {
        func order<T: Comparable>(_ a: T, _ b: T) -> Int32 { a < b ? -1 : a > b ? 1 : 0 }
        let (p, q) = (a.rank, b.rank)
        guard p == 1, q == 1 else { return order(p, q) }
        return a.epoch != b.epoch ? order(a.epoch, b.epoch) : order(Int128(a.value) * Int128(b.timescale), Int128(b.value) * Int128(a.timescale))
    }
    public static func == (a: Self, b: Self) -> Bool { compare(a, b) == 0 }
    public static func < (a: Self, b: Self) -> Bool { compare(a, b) < 0 }
    public func hash(into h: inout Hasher) { h.combine(rank); if rank == 1 { h.combine(epoch); h.combine(seconds) } }
    private static func sum(_ a: Self, _ b: Self, _ k: Int128) -> Self {
        guard a.isNumeric, b.isNumeric else {
            guard a.isValid, b.isValid else { return .invalid }
            /// Which end of time something is, as it counts here
            func end(_ t: Self, _ k: Int128) -> Int128 { t.isPositiveInfinity ? k : t.isNegativeInfinity ? -k : 0 }
            let (p, q) = (end(a, 1), end(b, k))
            if p != 0 || q != 0 { return p + q == 0 ? .invalid : p + q > 0 ? .positiveInfinity : .negativeInfinity }
            return .indefinite
        }
        guard a.epoch == b.epoch || a.epoch == 0 || b.epoch == 0 else { return .invalid }
        var (m, n) = (Int128(a.timescale), Int128(b.timescale))
        while n != 0 { (m, n) = (n, m % n) }
        let both = Int128(a.timescale) / m * Int128(b.timescale)
        var at: CMTimeScale = both > 0x7fff_ffff ? billion : CMTimeScale(both)
        while true {
            let (x, y) = (Self.to(Int128(a.value), Int128(a.timescale), Int128(at), .default), Self.to(Int128(b.value), Int128(b.timescale), Int128(at), .default)), all = x.0 + k * y.0
            if let fits = Int64(exactly: all), Int64(exactly: x.0) != nil, Int64(exactly: y.0) != nil {
                return Self(value: fits, timescale: at, flags: a.hasBeenRounded || b.hasBeenRounded || x.1 || y.1 ? [.valid, .hasBeenRounded] : .valid, epoch: a.epoch == b.epoch ? 0 : a.epoch + b.epoch)
            }
            guard at > 1 else { return all > 0 ? .positiveInfinity : .negativeInfinity }
            at /= 2
        }
    }
    public static func + (a: Self, b: Self) -> Self { sum(a, b, 1) }
    public static func - (a: Self, b: Self) -> Self { sum(a, b, -1) }
    /// Times a number whose sign is known: what has no number only changes its side.
    fileprivate func scaled(_ sign: Int, _ body: () -> CMTime) -> CMTime {
        if isNumeric { return body() }
        return sign < 0 && isPositiveInfinity ? .negativeInfinity : sign < 0 && isNegativeInfinity ? .positiveInfinity : self
    }
    fileprivate func times(_ m: Int128, over d: Int128) -> CMTime {
        scaled(m.signum() == d.signum() ? 1 : -1) { Self(Int128(value) * m * Int128(d.signum()), Int128(timescale) * abs(d), rounded: hasBeenRounded, epoch: epoch) }
    }
    fileprivate func times(_ m: Double) -> CMTime {
        scaled(m < 0 ? -1 : 1) {
            let n = inBillionths, v = Double(n.value) * m, whole = v.rounded(.toNearestOrAwayFromZero)
            guard abs(whole) < 0x1p63 else { return v > 0 ? .positiveInfinity : .negativeInfinity }
            return Self(value: Int64(whole), timescale: n.timescale, flags: n.hasBeenRounded || Int64(exactly: Double(n.value)) != n.value ? [.valid, .hasBeenRounded] : .valid, epoch: epoch)
        }
    }
    /// In the scale that is taken where the times' own don't do, or as near to it as its value allows
    fileprivate var inBillionths: CMTime {
        var at = max(billion, timescale)
        while true {
            let n = convertScale(at, method: .default)
            if n.isNumeric || at == 1 { return n }
            at /= 2
        }
    }
    fileprivate var said: String {
        if !isValid { return "{INVALID}" }
        if !isNumeric { return isPositiveInfinity ? "{+INFINITY}" : isNegativeInfinity ? "{-INFINITY}" : "{INDEFINITE}" }
        return "{\(value)/\(timescale) = \(String(format: "%.3f", seconds))\(hasBeenRounded ? ", rounded" : "")\(epoch != 0 ? ", epoch=\(epoch)" : "")}"
    }
}

public func CMTimeGetSeconds(_ t: CMTime) -> Double { t.seconds }
public func CMTimeMake(value: Int64, timescale: Int32) -> CMTime { CMTime(value: value, timescale: timescale) }
public func CMTimeMakeWithEpoch(value: Int64, timescale: Int32, epoch: Int64) -> CMTime { var t = CMTime(value: value, timescale: timescale); if t.isValid { t.epoch = epoch }; return t }
public func CMTimeMakeWithSeconds(_ s: Double, preferredTimescale t: Int32) -> CMTime { CMTime(seconds: s, preferredTimescale: t) }
public func CMTIME_IS_VALID(_ t: CMTime) -> Bool { t.isValid }
public func CMTIME_IS_INVALID(_ t: CMTime) -> Bool { !t.isValid }
public func CMTIME_IS_POSITIVEINFINITY(_ t: CMTime) -> Bool { t.isPositiveInfinity }
public func CMTIME_IS_NEGATIVEINFINITY(_ t: CMTime) -> Bool { t.isNegativeInfinity }
public func CMTIME_IS_INDEFINITE(_ t: CMTime) -> Bool { t.isIndefinite }
public func CMTIME_IS_NUMERIC(_ t: CMTime) -> Bool { t.isNumeric }
public func CMTIME_HAS_BEEN_ROUNDED(_ t: CMTime) -> Bool { t.hasBeenRounded }
public func CMTimeAdd(_ a: CMTime, _ b: CMTime) -> CMTime { a + b }
public func CMTimeSubtract(_ a: CMTime, _ b: CMTime) -> CMTime { a - b }
public func CMTimeMultiply(_ t: CMTime, multiplier m: Int32) -> CMTime { t.times(Int128(m), over: 1) }
public func CMTimeMultiplyByFloat64(_ t: CMTime, multiplier m: Float64) -> CMTime { t.times(m) }
public func CMTimeMultiplyByRatio(_ t: CMTime, multiplier m: Int32, divisor d: Int32) -> CMTime {
    guard d == 0 else { return t.isNumeric && t.value == 0 ? t : t.times(Int128(m), over: Int128(d)) }
    return t.scaled(m < 0 ? -1 : 1) { m == 0 || t.value == 0 ? .invalid : (m > 0) == (t.value > 0) ? .positiveInfinity : .negativeInfinity }
}
public func CMTimeConvertScale(_ t: CMTime, timescale s: Int32, method: CMTimeRoundingMethod) -> CMTime { t.convertScale(s, method: method) }
public func CMTimeCompare(_ a: CMTime, _ b: CMTime) -> Int32 { CMTime.compare(a, b) }
public func CMTimeMaximum(_ a: CMTime, _ b: CMTime) -> CMTime { a < b ? b : a }
public func CMTimeMinimum(_ a: CMTime, _ b: CMTime) -> CMTime { a < b ? a : b }
public func CMTimeAbsoluteValue(_ t: CMTime) -> CMTime { t.isNegativeInfinity ? .positiveInfinity : t.isNumeric && t.value < 0 ? t.times(-1, over: 1) : t }
public func CMTimeShow(_ t: CMTime) { FileHandle.standardError.write(Data((t.said + "\n").utf8)) }
public func CMTimeCopyDescription(allocator: CFAllocator?, time t: CMTime) -> CFString? { t.said as CFString }
public let kCMTimeValueKey: CFString = "value", kCMTimeScaleKey: CFString = "timescale", kCMTimeEpochKey: CFString = "epoch", kCMTimeFlagsKey: CFString = "flags"
public func CMTimeCopyAsDictionary(_ t: CMTime, allocator: CFAllocator?) -> CFDictionary? {
    let all: [CFString: Any] = [kCMTimeValueKey: NSNumber(value: t.value), kCMTimeScaleKey: NSNumber(value: t.timescale), kCMTimeEpochKey: NSNumber(value: t.epoch), kCMTimeFlagsKey: NSNumber(value: t.flags.rawValue)]
    return all as CFDictionary
}
public func CMTimeMakeFromDictionary(_ d: CFDictionary?) -> CMTime {
    guard let d, let v = d[kCMTimeValueKey] as? NSNumber, let s = d[kCMTimeScaleKey] as? NSNumber, let f = d[kCMTimeFlagsKey] as? NSNumber else { return .invalid }
    return CMTime(value: v.int64Value, timescale: s.int32Value, flags: CMTimeFlags(rawValue: f.uint32Value), epoch: (d[kCMTimeEpochKey] as? NSNumber)?.int64Value ?? 0)
}

// MARK: Ranges

@_foreign public struct CMTimeRange: Hashable, Sendable {
    public var start: CMTime, duration: CMTime
    public init() { (start, duration) = (.invalid, .invalid) }
    public init(start: CMTime, duration: CMTime) { (self.start, self.duration) = (start, duration) }
    public init(start: CMTime, end: CMTime) {
        let d = end - start
        self = d.isValid && d < .zero ? .invalid : Self(start: start, duration: d)
    }
    public static let zero = Self(start: .zero, duration: .zero), invalid = Self()
    public var end: CMTime { start + duration }
    public var isValid: Bool { start.isValid && duration.isValid && duration.epoch == 0 && duration.value >= 0 }
    public var isIndefinite: Bool { isValid && (start.isIndefinite || duration.isIndefinite) }
    public var isEmpty: Bool { isValid && duration == .zero }
    public static func == (a: Self, b: Self) -> Bool { a.start == b.start && a.duration == b.duration }
    /// The end doesn't belong to it.
    public func containsTime(_ t: CMTime) -> Bool { isValid && !isEmpty && t.isValid && t >= start && t < end }
    public func containsTimeRange(_ r: CMTimeRange) -> Bool { isValid && !isEmpty && r.start >= start && r.end >= start && r.end <= end }
    public func intersection(_ r: CMTimeRange) -> CMTimeRange {
        let (a, b) = (CMTimeMaximum(start, r.start), CMTimeMinimum(end, r.end))
        return a < b ? Self(start: a, end: b) : .zero
    }
    public func union(_ r: CMTimeRange) -> CMTimeRange { Self(start: CMTimeMinimum(start, r.start), end: CMTimeMaximum(end, r.end)) }
    fileprivate var said: String { "{\(start.said), \(duration.said)}" }
}
public func CMTimeRangeMake(start: CMTime, duration: CMTime) -> CMTimeRange { CMTimeRange(start: start, duration: duration) }
public func CMTimeRangeFromTimeToTime(start: CMTime, end: CMTime) -> CMTimeRange { CMTimeRange(start: start, end: end) }
public func CMTimeRangeEqual(_ a: CMTimeRange, _ b: CMTimeRange) -> Bool { a == b }
public func CMTimeRangeContainsTime(_ r: CMTimeRange, time: CMTime) -> Bool { r.containsTime(time) }
public func CMTimeRangeContainsTimeRange(_ r: CMTimeRange, otherRange: CMTimeRange) -> Bool { r.containsTimeRange(otherRange) }
public func CMTIMERANGE_IS_EMPTY(_ r: CMTimeRange) -> Bool { r.isEmpty }
public func CMTIMERANGE_IS_INDEFINITE(_ r: CMTimeRange) -> Bool { r.isIndefinite }
public func CMTIMERANGE_IS_INVALID(_ r: CMTimeRange) -> Bool { !r.isValid }
public func CMTIMERANGE_IS_VALID(_ r: CMTimeRange) -> Bool { r.isValid }
public func CMTimeRangeGetEnd(_ r: CMTimeRange) -> CMTime { r.end }
public func CMTimeRangeGetIntersection(_ r: CMTimeRange, otherRange: CMTimeRange) -> CMTimeRange { r.intersection(otherRange) }
public func CMTimeRangeGetUnion(_ r: CMTimeRange, otherRange: CMTimeRange) -> CMTimeRange { r.union(otherRange) }
public func CMTimeClampToRange(_ t: CMTime, range r: CMTimeRange) -> CMTime { !t.isValid || !r.isValid || r.isEmpty ? .invalid : min(max(t, r.start), r.end) }
public func CMTimeFoldIntoRange(_ t: CMTime, foldRange r: CMTimeRange) -> CMTime {
    guard t.isNumeric, r.start.isNumeric, r.duration.isNumeric, r.duration.value != 0 else { return .invalid }
    let far = t - r.start, scale = Int128(far.timescale) * Int128(r.duration.timescale), length = Int128(r.duration.value) * Int128(far.timescale)
    guard far.isNumeric else { return .invalid }
    let rest = Int128(far.value) * Int128(r.duration.timescale) % length, back = CMTime(rest < 0 && length > 0 ? rest + length : rest, scale)
    return r.start + back.convertScale(max(far.timescale, r.duration.timescale), method: .default)
}
/// As much longer as the one range is than the other
private func stretched(_ t: CMTime, _ from: CMTime, _ to: CMTime) -> CMTime {
    guard from.isNumeric, to.isNumeric, from.value != 0 else { return from.isPositiveInfinity && to.isPositiveInfinity ? t : .invalid }
    guard from != to, t.isNumeric else { return t }
    var n = CMTimeMultiplyByFloat64(t, multiplier: to.seconds / from.seconds)
    n.flags.remove(.hasBeenRounded)
    return n
}
public func CMTimeMapDurationFromRangeToRange(_ d: CMTime, fromRange: CMTimeRange, toRange: CMTimeRange) -> CMTime {
    d.isValid && d.epoch == 0 && fromRange.isValid && toRange.isValid && !fromRange.isEmpty && !toRange.isEmpty ? stretched(d, fromRange.duration, toRange.duration) : .invalid
}
public func CMTimeMapTimeFromRangeToRange(_ t: CMTime, fromRange: CMTimeRange, toRange: CMTimeRange) -> CMTime {
    guard t.isValid, t.epoch == fromRange.start.epoch, fromRange.isValid, toRange.isValid, !fromRange.isEmpty, !toRange.isEmpty else { return .invalid }
    return t == fromRange.start ? toRange.start : fromRange == toRange ? t : stretched(t - fromRange.start, fromRange.duration, toRange.duration) + toRange.start
}
public let kCMTimeRangeStartKey: CFString = "start", kCMTimeRangeDurationKey: CFString = "duration"
public func CMTimeRangeCopyAsDictionary(_ r: CMTimeRange, allocator: CFAllocator?) -> CFDictionary? {
    let all: [CFString: Any] = [kCMTimeRangeStartKey: CMTimeCopyAsDictionary(r.start, allocator: nil)!, kCMTimeRangeDurationKey: CMTimeCopyAsDictionary(r.duration, allocator: nil)!]
    return all as CFDictionary
}
public func CMTimeRangeMakeFromDictionary(_ d: CFDictionary) -> CMTimeRange { CMTimeRange(start: CMTimeMakeFromDictionary(d[kCMTimeRangeStartKey] as? CFDictionary), duration: CMTimeMakeFromDictionary(d[kCMTimeRangeDurationKey] as? CFDictionary)) }
public func CMTimeRangeCopyDescription(allocator: CFAllocator?, range r: CMTimeRange) -> CFString? { r.said as CFString }
public func CMTimeRangeShow(_ r: CMTimeRange) { FileHandle.standardError.write(Data((r.said + "\n").utf8)) }

/// A piece of one thing that becomes a piece of another, in another length perhaps
@_foreign public struct CMTimeMapping: Hashable, Sendable {
    public var source: CMTimeRange, target: CMTimeRange
    public init() { (source, target) = (.invalid, .invalid) }
    public init(source: CMTimeRange, target: CMTimeRange) { (self.source, self.target) = (source, target) }
    public static let invalid = Self()
    fileprivate var said: String { "{\(source.said), \(target.said)}" }
}
public func CMTimeMappingMake(source: CMTimeRange, target: CMTimeRange) -> CMTimeMapping { CMTimeMapping(source: source, target: target) }
public func CMTimeMappingMakeEmpty(target: CMTimeRange) -> CMTimeMapping { CMTimeMapping(source: .invalid, target: target) }
public let kCMTimeMappingSourceKey: CFString = "source", kCMTimeMappingTargetKey: CFString = "target"
public func CMTimeMappingCopyAsDictionary(_ m: CMTimeMapping, allocator: CFAllocator?) -> CFDictionary? {
    let all: [CFString: Any] = [kCMTimeMappingSourceKey: CMTimeRangeCopyAsDictionary(m.source, allocator: nil)!, kCMTimeMappingTargetKey: CMTimeRangeCopyAsDictionary(m.target, allocator: nil)!]
    return all as CFDictionary
}
public func CMTimeMappingMakeFromDictionary(_ d: CFDictionary) -> CMTimeMapping { CMTimeMapping(source: (d[kCMTimeMappingSourceKey] as? CFDictionary).map(CMTimeRangeMakeFromDictionary) ?? .invalid, target: (d[kCMTimeMappingTargetKey] as? CFDictionary).map(CMTimeRangeMakeFromDictionary) ?? .invalid) }
public func CMTimeMappingCopyDescription(allocator: CFAllocator?, mapping m: CMTimeMapping) -> CFString? { m.said as CFString }
public func CMTimeMappingShow(_ m: CMTimeMapping) { FileHandle.standardError.write(Data((m.said + "\n").utf8)) }
