// Members that few apps ask for, of types that are in files of their own.

extension Formatter {
    /// Nothing, of a formatter that has no looks to give
    @objc open func attributedString(for v: Any, withDefaultAttributes: [NSAttributedString.Key: Any]? = nil) -> NSAttributedString? { nil }
}

extension NSCalendar {
    /// How the next time is looked for, in the words of a Calendar
    private func policy(_ o: Options) -> (Calendar.MatchingPolicy, Calendar.RepeatedTimePolicy, Calendar.SearchDirection) {
        let how: Calendar.MatchingPolicy = o.contains(.matchStrictly) ? .strict : o.contains(.matchPreviousTimePreservingSmallerUnits) ? .previousTimePreservingSmallerComponents : o.contains(.matchNextTimePreservingSmallerUnits) ? .nextTimePreservingSmallerComponents : .nextTime
        return (how, o.contains(.matchLast) ? .last : .first, o.contains(.searchBackwards) ? .backward : .forward)
    }
    public func enumerateDates(startingAfter d: Date, matching c: DateComponents, options o: Options = [], using f: (Date?, Bool, UnsafeMutablePointer<ObjCBool>) -> Void) {
        let (how, twice, way) = policy(o)
        held.enumerateDates(startingAfter: d, matching: c, matchingPolicy: how, repeatedTimePolicy: twice, direction: way) { found, exact, stop in var s = ObjCBool(false); f(found, exact, &s); stop = s.boolValue }
    }
    public func nextDate(after d: Date, matching c: DateComponents, options o: Options = []) -> Date? { let (how, twice, way) = policy(o); return held.nextDate(after: d, matching: c, matchingPolicy: how, repeatedTimePolicy: twice, direction: way) }
    public func nextDate(after d: Date, matching u: Unit, value: Int, options o: Options = []) -> Date? { var c = DateComponents(); c.setValue(value, for: u.component); return nextDate(after: d, matching: c, options: o) }
    public func nextDate(after d: Date, matchingHour h: Int, minute m: Int, second s: Int, options o: Options = []) -> Date? { nextDate(after: d, matching: DateComponents(hour: h, minute: m, second: s), options: o) }
    public func nextWeekendStart(_ start: AutoreleasingUnsafeMutablePointer<NSDate?>?, interval: UnsafeMutablePointer<TimeInterval>?, options o: Options = [], after d: Date) -> Bool { put(held.nextWeekend(startingAfter: d, direction: o.contains(.searchBackwards) ? .backward : .forward), start, interval) }
    public func range(ofWeekendStart start: AutoreleasingUnsafeMutablePointer<NSDate?>?, interval: UnsafeMutablePointer<TimeInterval>?, containing d: Date) -> Bool { put(held.dateIntervalOfWeekend(containing: d), start, interval) }
    private func put(_ i: DateInterval?, _ start: AutoreleasingUnsafeMutablePointer<NSDate?>?, _ length: UnsafeMutablePointer<TimeInterval>?) -> Bool { guard let i else { return false }; start?.pointee = i.start as NSDate; length?.pointee = i.duration; return true }
    public func getEra(_ e: UnsafeMutablePointer<Int>?, year y: UnsafeMutablePointer<Int>?, month m: UnsafeMutablePointer<Int>?, day d: UnsafeMutablePointer<Int>?, from: Date) {
        let c = held.dateComponents([.era, .year, .month, .day], from: from)
        e?.pointee = c.era ?? 0; y?.pointee = c.year ?? 0; m?.pointee = c.month ?? 0; d?.pointee = c.day ?? 0
    }
    public func getEra(_ e: UnsafeMutablePointer<Int>?, yearForWeekOfYear y: UnsafeMutablePointer<Int>?, weekOfYear w: UnsafeMutablePointer<Int>?, weekday d: UnsafeMutablePointer<Int>?, from: Date) {
        let c = held.dateComponents([.era, .yearForWeekOfYear, .weekOfYear, .weekday], from: from)
        e?.pointee = c.era ?? 0; y?.pointee = c.yearForWeekOfYear ?? 0; w?.pointee = c.weekOfYear ?? 0; d?.pointee = c.weekday ?? 0
    }
    public func getHour(_ h: UnsafeMutablePointer<Int>?, minute m: UnsafeMutablePointer<Int>?, second s: UnsafeMutablePointer<Int>?, nanosecond n: UnsafeMutablePointer<Int>?, from: Date) {
        let c = held.dateComponents([.hour, .minute, .second, .nanosecond], from: from)
        h?.pointee = c.hour ?? 0; m?.pointee = c.minute ?? 0; s?.pointee = c.second ?? 0; n?.pointee = c.nanosecond ?? 0
    }
}

extension NSString {
    /// Another way to say it that is as wide as there is room for, if a table gave it one: `NSStringVariableWidthRuleType`, which isn't read here yet
    public func variantFittingPresentationWidth(_ width: Int) -> String { self as String }
    public func propertyList() -> Any {
        guard let v = try? PropertyListSerialization.propertyList(from: Data((self as String).utf8), format: nil) else { _raise(.parseErrorException, "*** -[NSString propertyList]: not a property list") }
        return v
    }
    public func propertyListFromStringsFileFormat() -> [AnyHashable: Any]? { try? PropertyListSerialization.propertyList(from: Data((self as String).utf8), format: nil) as? [AnyHashable: Any] }
    public func getFileSystemRepresentation(_ into: UnsafeMutablePointer<CChar>, maxLength: Int) -> Bool {
        let all = Array((self as String).utf8CString)
        guard length > 0, all.count <= maxLength else { return false }
        into.update(from: all, count: all.count)
        return true
    }
    /// How many names begin as this path ends, which they have in common, and all of them
    public func completePath(into out: AutoreleasingUnsafeMutablePointer<NSString?>?, caseSensitive: Bool, matchesInto all: AutoreleasingUnsafeMutablePointer<NSArray?>?, filterTypes: [String]?) -> Int {
        let path = self as String, folder = path.hasSuffix("/") ? path : deletingLastPathComponent, start = path.hasSuffix("/") ? "" : lastPathComponent
        let options: String.CompareOptions = caseSensitive ? [] : .caseInsensitive
        let found = ((try? FileManager.default.contentsOfDirectory(atPath: folder.isEmpty ? "." : folder)) ?? []).filter { n in
            (start.isEmpty || n.range(of: start, options: [.anchored, options]) != nil) && (filterTypes?.contains { $0.compare((n as NSString).pathExtension, options: options) == .orderedSame } ?? true)
        }.sorted().map { (folder as NSString).appendingPathComponent($0) }
        guard let first = found.first else { return 0 }
        out?.pointee = (found.count == 1 ? first : found.dropFirst().reduce(first) { $0.commonPrefix(with: $1, options: options) }) as NSString
        all?.pointee = found as NSArray
        return found.count
    }
}

@_foreign("NSStringEncodingDetectionOptionsKey") public struct StringEncodingDetectionOptionsKey: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let suggestedEncodingsKey = Self(rawValue: "NSStringEncodingDetectionSuggestedEncodingsKey"), disallowedEncodingsKey = Self(rawValue: "NSStringEncodingDetectionDisallowedEncodingsKey"), useOnlySuggestedEncodingsKey = Self(rawValue: "NSStringEncodingDetectionUseOnlySuggestedEncodingsKey")
    public static let allowLossyKey = Self(rawValue: "NSStringEncodingDetectionAllowLossyKey"), fromWindowsKey = Self(rawValue: "NSStringEncodingDetectionFromWindowsKey"), lossySubstitutionKey = Self(rawValue: "NSStringEncodingDetectionLossySubstitutionKey"), likelyLanguageKey = Self(rawValue: "NSStringEncodingDetectionLikelyLanguageKey")
}

extension NSTextCheckingResult.CheckingType {
    public static let allSystemTypes = Self(rawValue: 0xffff_ffff), allCustomTypes = Self(rawValue: 0xffff_ffff << 32), allTypes = Self(rawValue: .max)
}

extension MeasurementFormatUnitUsage where UnitType == UnitPressure { public static var barometric: Self { Self("baromtrc") } }

extension Locale.Subdivision {
    /// All of a region, as if it were a part of itself
    public static func subdivision(for r: Locale.Region) -> Self { Self(r.identifier.lowercased() + "zzzz") }
}

@_foreign public struct NSDeviceCertification: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let iPhonePerformanceGaming = Self(rawValue: "NSDeviceCertificationiPhonePerformanceGaming")
}
@_foreign public enum NSProcessPerformanceProfile: Int, Sendable { case `default`, sustained }
extension ProcessInfo {
    public var isiOSAppOnVision: Bool { false }
    /// A simulator is none of the phones that Apple has measured.
    public func isDeviceCertified(for: NSDeviceCertification) -> Bool { false }
    public func hasPerformanceProfile(_ p: NSProcessPerformanceProfile) -> Bool { p == .default }
    /// The app is never stopped here while it works, so the block isn't called a second time.
    public func performExpiringActivity(withReason reason: String, using f: @escaping @Sendable (Bool) -> Void) {
        if reason.isEmpty { _raise(.invalidArgumentException, "*** -[NSProcessInfo performExpiringActivityWithReason:usingBlock:]: reason must be specified") }
        DispatchQueue.global().async { f(false) }
    }
}
extension ProcessInfo.ActivityOptions { public static let animationTrackingEnabled = Self(rawValue: 1 << 45), trackingEnabled = Self(rawValue: 1 << 46) }

extension Progress {
    public typealias UnpublishingHandler = @Sendable () -> Void
    public typealias PublishingHandler = @Sendable (Progress) -> UnpublishingHandler?
}
public typealias NSUserActivityPersistentIdentifier = String
public typealias SocketNativeHandle = Int32

extension PropertyListSerialization {
    public class func writePropertyList(_ v: Any, to s: OutputStream, format: PropertyListFormat, options: WriteOptions, error: NSErrorPointer) -> Int {
        do {
            let d = try data(fromPropertyList: v, format: format, options: options)
            return d.withUnsafeBytes { s.write($0.bindMemory(to: UInt8.self).baseAddress!, maxLength: d.count) }
        } catch let e { error?.pointee = e as NSError; return 0 }
    }
}

extension NSExpression {
    /// What one that is made of a block calls
    public var expressionBlock: (Any?, [NSExpression], NSMutableDictionary?) -> Any {
        guard case .block(let f, _) = _own else { _raise(.invalidArgumentException, "*** -[\(NSStringFromClass(type(of: self))) expressionBlock]: unrecognized selector sent to instance") }
        return { f($0, $1, $2) }
    }
}
@_foreign public protocol NSPredicateValidating: NSObjectProtocol {
    func visitPredicate(_ p: NSPredicate) throws
    func visitExpression(_ e: NSExpression) throws
    func visitOperatorType(_ t: NSComparisonPredicate.Operator) throws
    func visitExpressionKeyPath(_ e: NSExpression, scope: String?, key: String?) throws
}

extension Bundle {
    public static let didLoadNotification = NSNotification.Name("NSBundleDidLoadNotification")
    public var executableArchitectures: [NSNumber]? { executableURL == nil ? nil : [NSNumber(value: NSBundleExecutableArchitectureARM64)] }
    public func preflight() throws { if executableURL == nil { throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: bundlePath]) } }
    public func loadAndReturnError() throws { try preflight() }
    public func unload() -> Bool { false }
}
public let NSLoadedClasses = "NSLoadedClasses"
public let NSBundleExecutableArchitectureARM64 = 0x0100000c, NSBundleExecutableArchitectureI386 = 7, NSBundleExecutableArchitectureX86_64 = 0x01000007, NSBundleExecutableArchitecturePPC = 18, NSBundleExecutableArchitecturePPC64 = 0x01000012

extension RunLoop {
    private final class Waiting { let target: AnyObject, selector: Selector, given: Any?, order: Int, modes: [Mode]; var gone = false; init(_ t: AnyObject, _ s: Selector, _ a: Any?, _ o: Int, _ m: [Mode]) { (target, selector, given, order, modes) = (t, s, a, o, m) } }
    private static let key = "RunLoop.perform"
    private var waiting: [Waiting] { get { Thread.current.threadDictionary[Self.key] as? [Waiting] ?? [] } set { Thread.current.threadDictionary[Self.key] = newValue } }
    /// At the next turn of the loop, the lowest `order` first
    public func perform(_ s: Selector, target: Any, argument: Any?, order: Int, modes: [Mode]) {
        waiting.append(Waiting(target as AnyObject, s, argument, order, modes))
        perform(inModes: modes) { [self] in
            guard let mode = currentMode, case let now = waiting.filter({ $0.modes.contains(mode) || $0.modes.contains(.common) }), !now.isEmpty else { return }
            waiting.removeAll { w in now.contains { $0 === w } }
            for w in now.sorted(by: { $0.order < $1.order }) where !w.gone { w.selector.send(to: w.target, w.given) }
        }
    }
    public func cancelPerform(_ s: Selector, target: Any, argument: Any?) {
        let on = target as AnyObject
        for w in waiting where w.target === on && w.selector == s && (w.given == nil && argument == nil || same(w.given as Any, argument as Any)) { w.gone = true }
        waiting.removeAll { $0.gone }
    }
    public func cancelPerformSelectors(withTarget target: Any) { let on = target as AnyObject; for w in waiting where w.target === on { w.gone = true }; waiting.removeAll { $0.gone } }
}

extension NSAttributedString {
    /// With the words bent that ask for it
    public func inflecting() -> NSAttributedString { NSAttributedString(AttributedString(self).inflected()) }
}
@_foreign public struct NSAttributedStringFormattingContextKey: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let inflectionConcepts = Self(rawValue: "NSInflectionConceptsKey")
}
public enum DescriptiveNumberFormatConfiguration {
    public typealias CapitalizationContext = FormatStyleCapitalizationContext
    public struct Presentation: Hashable, Codable, Sendable {
        let option: Int
        public static let spellOut = Self(option: 0), ordinal = Self(option: 1)
    }
}
@_foreign public struct NSKeyValueOperator: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let averageKeyValueOperator = Self(rawValue: "avg"), countKeyValueOperator = Self(rawValue: "count"), maximumKeyValueOperator = Self(rawValue: "max"), minimumKeyValueOperator = Self(rawValue: "min"), sumKeyValueOperator = Self(rawValue: "sum")
    public static let distinctUnionOfArraysKeyValueOperator = Self(rawValue: "distinctUnionOfArrays"), distinctUnionOfObjectsKeyValueOperator = Self(rawValue: "distinctUnionOfObjects"), distinctUnionOfSetsKeyValueOperator = Self(rawValue: "distinctUnionOfSets")
    public static let unionOfArraysKeyValueOperator = Self(rawValue: "unionOfArrays"), unionOfObjectsKeyValueOperator = Self(rawValue: "unionOfObjects"), unionOfSetsKeyValueOperator = Self(rawValue: "unionOfSets")
}
/// One whose properties tell of changes as it likes
public protocol NSKeyValueObservingCustomization: NSObjectProtocol {
    static func keyPathsAffectingValue(for key: AnyKeyPath) -> Set<AnyKeyPath>
    static func automaticallyNotifiesObservers(for key: AnyKeyPath) -> Bool
}

// MARK: Watchers that many objects share

/// Who hears of the properties of many objects of one class: put together once, and given to each with `setSharedObservers`.
open class NSKeyValueSharedObservers: NSObject, @unchecked Sendable {
    struct One { let observer: NSObject, key: String, options: NSKeyValueObservingOptions, context: UnsafeMutableRawPointer? }
    private let of: AnyClass
    private var all: [One] = []
    public init(observableClass: AnyClass) { of = observableClass }
    open func addSharedObserver(_ o: NSObject, forKey key: String, options: NSKeyValueObservingOptions = [], context: UnsafeMutableRawPointer?) { all.append(One(observer: o, key: key, options: options, context: context)) }
    open func snapshot() -> NSKeyValueSharedObserversSnapshot { NSKeyValueSharedObserversSnapshot(all) }
}
open class NSKeyValueSharedObserversSnapshot: NSObject, @unchecked Sendable {
    let all: [NSKeyValueSharedObservers.One]
    init(_ all: [NSKeyValueSharedObservers.One]) { self.all = all }
}
extension NSObject {
    private enum Shared { static let lock = NSLock(); nonisolated(unsafe) static var of: [ObjectIdentifier: NSKeyValueSharedObserversSnapshot] = [:] }
    /// In place of those that were given to it before
    public func setSharedObservers(_ new: NSKeyValueSharedObserversSnapshot?) {
        let old = Shared.lock.withLock { let old = Shared.of[ObjectIdentifier(self)]; Shared.of[ObjectIdentifier(self)] = new; return old }
        for o in old?.all ?? [] { removeObserver(o.observer, forKeyPath: o.key, context: o.context) }
        for o in new?.all ?? [] { addObserver(o.observer, forKeyPath: o.key, options: o.options, context: o.context) }
    }
}

// MARK: Small things

/// An object as Core Foundation has it. Swift counts who holds it.
public func CFBridgingRetain(_ x: Any?) -> CFTypeRef? { x.map { $0 as AnyObject } }

/// One that stands for another object and hands on what is asked of it, which takes Objective-C
open class NSProxy: NSObjectProtocol {
    public init() { unready("NSProxy, which hands on messages of Objective-C") }
    open class func responds(to s: Selector!) -> Bool { false }
    open func responds(to s: Selector!) -> Bool { false }
    open func isEqual(_ o: Any?) -> Bool { o as AnyObject? === self }
    open var hash: Int { ObjectIdentifier(self).hashValue }
    public func `self`() -> Self { self }
    open func isProxy() -> Bool { true }
    open func isKind(of t: AnyClass) -> Bool { isMember(of: t) }
    open func isMember(of t: AnyClass) -> Bool { type(of: self) == t }
    open var description: String { "<\(Self.self)>" }
    open var debugDescription: String { description }
}

/// What a loop over an NSIndexSet goes by
public struct NSIndexSetIterator: IteratorProtocol, Sendable {
    private let of: [Int]
    private var at = 0
    init(_ s: IndexSet) { of = Array(s) }
    public mutating func next() -> Int? { guard at < of.count else { return nil }; at += 1; return of[at - 1] }
}

extension NSString {
    /// The words of the app's own tables for it, in the language of now. (A phone looks for them when the notification is shown.)
    public class func localizedUserNotificationString(forKey key: String, arguments: [Any]?) -> String {
        let form = Bundle.main.localizedString(forKey: key, value: nil, table: nil)
        return arguments.map { String(format: form, arguments: $0.map { $0 as? any CVarArg ?? "\($0)" as any CVarArg }) } ?? form
    }
    /// What bytes are a text in: what their first ones say, one that was suggested, or UTF-8. Nothing is guessed of others here.
    public class func stringEncoding(for d: Data, encodingOptions o: [StringEncodingDetectionOptionsKey: Any]? = nil, convertedString to: AutoreleasingUnsafeMutablePointer<NSString?>?, usedLossyConversion lossy: UnsafeMutablePointer<ObjCBool>?) -> UInt {
        let o = o ?? [:], no = Set((o[.disallowedEncodingsKey] as? [NSNumber] ?? []).map(\.uintValue)), hints = (o[.suggestedEncodingsKey] as? [NSNumber] ?? []).map(\.uintValue)
        let b = Array(d.prefix(4))
        var all = b.starts(with: [0xEF, 0xBB, 0xBF]) ? [String.Encoding.utf8.rawValue] : b.starts(with: [0xFF, 0xFE, 0, 0]) || b.starts(with: [0, 0, 0xFE, 0xFF]) ? [String.Encoding.utf32.rawValue] : b.starts(with: [0xFF, 0xFE]) || b.starts(with: [0xFE, 0xFF]) ? [String.Encoding.utf16.rawValue] : []
        all += hints
        let only = o[.useOnlySuggestedEncodingsKey] as? Bool ?? false
        if !only { all.append(String.Encoding.utf8.rawValue) }
        lossy?.pointee = false
        for e in all where !no.contains(e) { if let s = String(data: d, encoding: String.Encoding(rawValue: e)) { to?.pointee = s as NSString; return e } }
        if only || o[.allowLossyKey] as? Bool == false && !hints.isEmpty { to?.pointee = nil; return 0 }
        unready("which encoding a text is in that isn't UTF-8, nor in one that was suggested: NSString.stringEncoding(for:)")
    }
}
extension Locale {
    public static func windowsLocaleCode(fromIdentifier i: String) -> Int? { unready("Windows' numbers of languages: Locale.windowsLocaleCode(fromIdentifier:)") }
    public static func identifier(fromWindowsLocaleCode n: Int) -> String? { unready("Windows' numbers of languages: Locale.identifier(fromWindowsLocaleCode:)") }
}
extension NSLocale {
    public class func windowsLocaleCode(fromLocaleIdentifier i: String) -> UInt32 { unready("Windows' numbers of languages: NSLocale.windowsLocaleCode(fromLocaleIdentifier:)") }
    public class func localeIdentifier(fromWindowsLocaleCode n: UInt32) -> String? { unready("Windows' numbers of languages: NSLocale.localeIdentifier(fromWindowsLocaleCode:)") }
}
