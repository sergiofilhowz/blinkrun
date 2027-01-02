// What is said in a log: words, and values that are written as the message asks for, or are hidden.

/// A value of a message as it is kept: what it was, and not yet how it is written
public enum _LogValue: Sendable { case signed(Int64), unsigned(UInt64), double(Double), string(String), data(Data) }
/// The words before a value and then, but for the last ones, the value, with its mark as `printf` would have it: `%{public}-8d`
public struct _LogPart: @unchecked Sendable {
    public var words: String, mark = ""
    var value: (() -> _LogValue?)?
}

@frozen public struct OSLogMessage: ExpressibleByStringInterpolation, ExpressibleByStringLiteral {
    public typealias StringInterpolation = OSLogInterpolation
    let parts: [_LogPart]
    public init(stringLiteral text: String) { parts = text.isEmpty ? [] : [_LogPart(words: text)] }
    public init(stringInterpolation i: OSLogInterpolation) { parts = i.last.isEmpty ? i.parts : i.parts + [_LogPart(words: i.last)] }
}

public struct OSLogPrivacy: Sendable {
    public enum Mask: Sendable { case hash, none }
    private enum How: String { case auto = "", open = "public", hidden = "private", secret = "sensitive" }
    private let how: How, mask: Mask
    private init(_ h: How, _ m: Mask = .none) { (how, mask) = (h, m) }
    public static var `public`: Self { Self(.open) }
    public static var `private`: Self { Self(.hidden) }
    public static var sensitive: Self { Self(.secret) }
    public static var auto: Self { Self(.auto) }
    public static func `private`(mask: Mask) -> Self { Self(.hidden, mask) }
    public static func sensitive(mask: Mask) -> Self { Self(.secret, mask) }
    public static func auto(mask: Mask) -> Self { Self(.auto, mask) }
    /// As the mark of a value has it
    fileprivate var words: [String] { (how == .auto ? [] : [how.rawValue]) + (mask == .hash ? ["mask.hash"] : []) }
}
public struct OSLogStringAlignment {
    fileprivate let left: Bool, columns: (() -> Int)?
    public static var none: Self { Self(left: false, columns: nil) }
    public static func left(columns: @autoclosure @escaping () -> Int) -> Self { Self(left: true, columns: columns) }
    public static func right(columns: @autoclosure @escaping () -> Int) -> Self { Self(left: false, columns: columns) }
    fileprivate var mark: String { columns.map { "\(left ? "-" : "")\($0())" } ?? "" }
}
@frozen public struct OSLogIntegerFormatting {
    /// The flags of `printf`, the digits that there are at least, and the letter: of `d` the value itself says whether it's `u`.
    fileprivate let flags: String, digits: (() -> Int)?, letter: String
    private static func signs(_ plus: Bool, _ prefix: Bool) -> String { (plus ? "+" : "") + (prefix ? "#" : "") }
    public static var decimal: Self { Self(flags: "", digits: nil, letter: "d") }
    public static func decimal(explicitPositiveSign p: Bool = false) -> Self { Self(flags: signs(p, false), digits: nil, letter: "d") }
    public static func decimal(explicitPositiveSign p: Bool = false, minDigits: @autoclosure @escaping () -> Int) -> Self { Self(flags: signs(p, false), digits: minDigits, letter: "d") }
    public static var hex: Self { Self(flags: "", digits: nil, letter: "x") }
    public static func hex(explicitPositiveSign p: Bool = false, includePrefix i: Bool = false, uppercase u: Bool = false) -> Self { Self(flags: signs(p, i), digits: nil, letter: u ? "X" : "x") }
    public static func hex(explicitPositiveSign p: Bool = false, includePrefix i: Bool = false, uppercase u: Bool = false, minDigits: @autoclosure @escaping () -> Int) -> Self { Self(flags: signs(p, i), digits: minDigits, letter: u ? "X" : "x") }
    public static var octal: Self { Self(flags: "", digits: nil, letter: "o") }
    public static func octal(explicitPositiveSign p: Bool = false, includePrefix i: Bool = false, uppercase: Bool = false) -> Self { Self(flags: signs(p, i), digits: nil, letter: "o") }
    public static func octal(explicitPositiveSign p: Bool = false, includePrefix i: Bool = false, uppercase: Bool = false, minDigits: @autoclosure @escaping () -> Int) -> Self { Self(flags: signs(p, i), digits: minDigits, letter: "o") }
}
@frozen public struct OSLogFloatFormatting {
    fileprivate let plus: Bool, precision: (() -> Int)?, letter: String
    private init(_ p: Bool, _ n: (() -> Int)?, _ l: String, _ upper: Bool = false) { (plus, precision, letter) = (p, n, upper ? l.uppercased() : l) }
    public static var fixed: Self { Self(false, nil, "f") }
    public static func fixed(explicitPositiveSign p: Bool = false, uppercase u: Bool = false) -> Self { Self(p, nil, "f", u) }
    public static func fixed(precision: @autoclosure @escaping () -> Int, explicitPositiveSign p: Bool = false, uppercase u: Bool = false) -> Self { Self(p, precision, "f", u) }
    public static var hex: Self { Self(false, nil, "a") }
    public static func hex(explicitPositiveSign p: Bool = false, uppercase u: Bool = false) -> Self { Self(p, nil, "a", u) }
    public static var exponential: Self { Self(false, nil, "e") }
    public static func exponential(explicitPositiveSign p: Bool = false, uppercase u: Bool = false) -> Self { Self(p, nil, "e", u) }
    public static func exponential(precision: @autoclosure @escaping () -> Int, explicitPositiveSign p: Bool = false, uppercase u: Bool = false) -> Self { Self(p, precision, "e", u) }
    public static var hybrid: Self { Self(false, nil, "g") }
    public static func hybrid(explicitPositiveSign p: Bool = false, uppercase u: Bool = false) -> Self { Self(p, nil, "g", u) }
    public static func hybrid(precision: @autoclosure @escaping () -> Int, explicitPositiveSign p: Bool = false, uppercase u: Bool = false) -> Self { Self(p, precision, "g", u) }
}
public enum OSLogBoolFormat: Sendable { case truth, answer }
public enum OSLogInt32ExtendedFormat: Sendable {
    case truth, answer, ipv4Address, secondsSince1970, darwinErrno, darwinMode, darwinSignal, bitrate, bitrateIEC, byteCount, byteCountIEC, machErrno
    fileprivate var word: String {
        switch self {
        case .truth: "bool"; case .answer: "BOOL"; case .ipv4Address: "network:in_addr"; case .secondsSince1970: "time_t"; case .darwinErrno: "darwin.errno"; case .darwinMode: "darwin.mode"
        case .darwinSignal: "darwin.signal"; case .bitrate: "bitrate"; case .bitrateIEC: "iec-bitrate"; case .byteCount: "bytes"; case .byteCountIEC: "iec-bytes"; case .machErrno: "mach.errno"
        }
    }
}
public enum OSLogIntExtendedFormat: Sendable {
    case secondsSince1970, bitrate, bitrateIEC, byteCount, byteCountIEC
    fileprivate var word: String { switch self { case .secondsSince1970: "time_t"; case .bitrate: "bitrate"; case .bitrateIEC: "iec-bitrate"; case .byteCount: "bytes"; case .byteCountIEC: "iec-bytes" } }
}
public enum OSLogPointerFormat: Sendable {
    case none, ipv6Address, sockaddr, timeval, timespec, uuid
    fileprivate var word: [String] { switch self { case .none: []; case .ipv6Address: ["network:in6_addr"]; case .sockaddr: ["network:sockaddr"]; case .timeval: ["timeval"]; case .timespec: ["timespec"]; case .uuid: ["uuid_t"] } }
}

@frozen public struct OSLogInterpolation: StringInterpolationProtocol {
    fileprivate var parts: [_LogPart] = [], last = ""
    public init(literalCapacity: Int, interpolationCount: Int) { parts.reserveCapacity(interpolationCount + 1) }
    public mutating func appendLiteral(_ s: String) { last += s }
    private mutating func add(_ words: [String], _ mark: String, _ value: @escaping () -> _LogValue?) {
        parts.append(_LogPart(words: last, mark: "%" + (words.isEmpty ? "" : "{\(words.joined(separator: ", "))}") + mark, value: value))
        last = ""
    }
    private func said(_ p: OSLogPrivacy, _ attributes: String = "", _ more: [String] = []) -> [String] { p.words + more + (attributes.isEmpty ? [] : [attributes]) }

    private mutating func whole<T: FixedWidthInteger>(_ n: @escaping () -> T, _ f: OSLogIntegerFormatting, _ a: OSLogStringAlignment, _ p: OSLogPrivacy, _ attributes: String = "") {
        let size = T.self == Int.self || T.self == UInt.self ? "l" : ["hh", "h", "", "ll"][T.bitWidth.trailingZeroBitCount - 3], mark = a.mark
        add(said(p, attributes), (mark.hasPrefix("-") ? "-" : "") + f.flags + (mark.hasPrefix("-") ? String(mark.dropFirst()) : mark) + (f.digits.map { ".\($0())" } ?? "") + size + (f.letter == "d" && !T.isSigned ? "u" : f.letter)) { T.isSigned ? .signed(Int64(n())) : .unsigned(UInt64(n())) }
    }
    public mutating func appendInterpolation(_ n: @autoclosure @escaping () -> Int, format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) { whole(n, format, align, privacy) }
    public mutating func appendInterpolation(_ n: @autoclosure @escaping () -> Int8, format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) { whole(n, format, align, privacy) }
    public mutating func appendInterpolation(_ n: @autoclosure @escaping () -> Int16, format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) { whole(n, format, align, privacy) }
    public mutating func appendInterpolation(_ n: @autoclosure @escaping () -> Int32, format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) { whole(n, format, align, privacy) }
    public mutating func appendInterpolation(_ n: @autoclosure @escaping () -> Int64, format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) { whole(n, format, align, privacy) }
    public mutating func appendInterpolation(_ n: @autoclosure @escaping () -> UInt, format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) { whole(n, format, align, privacy) }
    public mutating func appendInterpolation(_ n: @autoclosure @escaping () -> UInt8, format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) { whole(n, format, align, privacy) }
    public mutating func appendInterpolation(_ n: @autoclosure @escaping () -> UInt16, format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) { whole(n, format, align, privacy) }
    public mutating func appendInterpolation(_ n: @autoclosure @escaping () -> UInt32, format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) { whole(n, format, align, privacy) }
    public mutating func appendInterpolation(_ n: @autoclosure @escaping () -> UInt64, format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) { whole(n, format, align, privacy) }
    public mutating func appendInterpolation<T: FixedWidthInteger>(_ n: @autoclosure @escaping () -> T, format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto, attributes: String) { whole(n, format, align, privacy, attributes) }
    public mutating func appendInterpolation(_ n: @autoclosure @escaping () -> Int32, format: OSLogInt32ExtendedFormat, privacy: OSLogPrivacy = .auto) { add(said(privacy, "", [format.word]), "d") { .signed(Int64(n())) } }
    public mutating func appendInterpolation(_ n: @autoclosure @escaping () -> Int32, format: OSLogInt32ExtendedFormat, privacy: OSLogPrivacy = .auto, attributes: String) { add(said(privacy, attributes, [format.word]), "d") { .signed(Int64(n())) } }
    public mutating func appendInterpolation(_ n: @autoclosure @escaping () -> Int, format: OSLogIntExtendedFormat, privacy: OSLogPrivacy = .auto, attributes: String = "") { add(said(privacy, attributes, [format.word]), "ld") { .signed(Int64(n())) } }

    private mutating func real(_ x: @escaping () -> Double, _ f: OSLogFloatFormatting, _ a: OSLogStringAlignment, _ p: OSLogPrivacy, _ attributes: String = "") {
        let mark = a.mark
        add(said(p, attributes), (mark.hasPrefix("-") ? "-" : "") + (f.plus ? "+" : "") + (mark.hasPrefix("-") ? String(mark.dropFirst()) : mark) + (f.precision.map { ".\($0())" } ?? "") + f.letter) { .double(x()) }
    }
    public mutating func appendInterpolation(_ n: @autoclosure @escaping () -> Double, format: OSLogFloatFormatting = .fixed, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) { real(n, format, align, privacy) }
    public mutating func appendInterpolation(_ n: @autoclosure @escaping () -> Double, format: OSLogFloatFormatting = .fixed, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto, attributes: String) { real(n, format, align, privacy, attributes) }
    public mutating func appendInterpolation(_ n: @autoclosure @escaping () -> Float, format: OSLogFloatFormatting = .fixed, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) { real({ Double(n()) }, format, align, privacy) }
    public mutating func appendInterpolation(_ n: @autoclosure @escaping () -> Float, format: OSLogFloatFormatting = .fixed, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto, attributes: String) { real({ Double(n()) }, format, align, privacy, attributes) }
    public mutating func appendInterpolation(_ b: @autoclosure @escaping () -> Bool, format: OSLogBoolFormat = .truth, privacy: OSLogPrivacy = .auto) { add(said(privacy, "", [format == .truth ? "bool" : "BOOL"]), "d") { .signed(b() ? 1 : 0) } }

    private mutating func text(_ s: @escaping () -> String, _ a: OSLogStringAlignment, _ p: OSLogPrivacy, _ attributes: String = "") { add(said(p, attributes), a.mark + "s") { .string(s()) } }
    public mutating func appendInterpolation(_ s: @autoclosure @escaping () -> String, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) { text(s, align, privacy) }
    public mutating func appendInterpolation(_ s: @autoclosure @escaping () -> String, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto, attributes: String) { text(s, align, privacy, attributes) }
    public mutating func appendInterpolation<T: CustomStringConvertible>(_ v: @autoclosure @escaping () -> T, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) { text({ v().description }, align, privacy) }
    public mutating func appendInterpolation<T: CustomStringConvertible>(_ v: @autoclosure @escaping () -> T, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto, attributes: String) { text({ v().description }, align, privacy, attributes) }
    public mutating func appendInterpolation(_ t: @autoclosure @escaping () -> any Any.Type, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) { text({ _typeName(t(), qualified: false) }, align, privacy) }
    public mutating func appendInterpolation(_ t: @autoclosure @escaping () -> any Any.Type, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto, attributes: String) { text({ _typeName(t(), qualified: false) }, align, privacy, attributes) }

    private mutating func object(_ o: @escaping () -> Any?, _ p: OSLogPrivacy, _ attributes: String = "") { add(said(p, attributes), "@") { o().map { .string("\($0)") } } }
    public mutating func appendInterpolation(_ o: @autoclosure @escaping () -> NSObject, privacy: OSLogPrivacy = .auto) { object(o, privacy) }
    public mutating func appendInterpolation(_ o: @autoclosure @escaping () -> NSObject, privacy: OSLogPrivacy = .auto, attributes: String) { object(o, privacy, attributes) }
    public mutating func appendInterpolation(_ o: @autoclosure @escaping () -> NSObject?, privacy: OSLogPrivacy = .auto, attributes: String = "") { object(o, privacy, attributes) }
    public mutating func appendInterpolation(_ e: @autoclosure @escaping () -> any Error, privacy: OSLogPrivacy = .auto, attributes: String = "") { object({ e() as NSError }, privacy, attributes) }
    public mutating func appendInterpolation(_ e: @autoclosure @escaping () -> (any Error)?, privacy: OSLogPrivacy = .auto, attributes: String = "") { object({ e().map { $0 as NSError } }, privacy, attributes) }

    private mutating func bytes(_ b: @escaping () -> Data, _ f: OSLogPointerFormat, _ p: OSLogPrivacy, _ attributes: String = "") { add(said(p, attributes, f.word), f == .uuid || f == .ipv6Address ? ".16P" : ".*P") { .data(b()) } }
    public mutating func appendInterpolation(_ p: @autoclosure @escaping () -> UnsafeRawBufferPointer, format: OSLogPointerFormat = .none, privacy: OSLogPrivacy = .auto) { bytes({ Data(p()) }, format, privacy) }
    public mutating func appendInterpolation(_ p: @autoclosure @escaping () -> UnsafeRawBufferPointer, format: OSLogPointerFormat = .none, privacy: OSLogPrivacy = .auto, attributes: String) { bytes({ Data(p()) }, format, privacy, attributes) }
    public mutating func appendInterpolation(_ p: @autoclosure @escaping () -> UnsafeRawPointer, bytes n: @autoclosure @escaping () -> Int, format: OSLogPointerFormat = .none, privacy: OSLogPrivacy = .auto) { bytes({ Data(bytes: p(), count: n()) }, format, privacy) }
    public mutating func appendInterpolation(_ p: @autoclosure @escaping () -> UnsafeRawPointer, bytes n: @autoclosure @escaping () -> Int, format: OSLogPointerFormat = .none, privacy: OSLogPrivacy = .auto, attributes: String) { bytes({ Data(bytes: p(), count: n()) }, format, privacy, attributes) }
}

// MARK: As C writes it

extension _LogPart {
    /// `"%{public}@ took %.2f s"` and its values
    static func all(_ format: StaticString, _ values: [any CVarArg]) -> [_LogPart] {
        var out: [_LogPart] = [], words = "", rest = "\(format)"[...], given = values[...]
        while let at = rest.firstIndex(of: "%") {
            words += rest[..<at]
            let from = rest[at...]
            rest = rest[rest.index(after: at)...]
            if rest.first == "%" { words += "%"; rest = rest.dropFirst(); continue }
            if rest.first == "{", let end = rest.firstIndex(of: "}") { rest = rest[rest.index(after: end)...] }
            guard let letter = rest.firstIndex(where: { $0.isLetter && !"hlqLzjt".contains($0) || $0 == "@" }) else { words += from; rest = ""; break }
            let kind = rest[letter], stars = rest[..<letter].filter { $0 == "*" }.count
            rest = rest[rest.index(after: letter)...]
            var mark = String(from[..<rest.startIndex])
            for _ in 0..<stars { if let n = given.popFirst(), let i = mark.firstIndex(of: "*") { mark.replaceSubrange(i...i, with: "\(n)") } }
            let one = given.popFirst()
            out.append(_LogPart(words: words, mark: mark) { value(one, kind) })
            words = ""
        }
        words += rest
        return words.isEmpty ? out : out + [_LogPart(words: words)]
    }
    private static func value(_ v: (any CVarArg)?, _ kind: Character) -> _LogValue? {
        switch v {
        case nil: nil
        case let x as Double: .double(x)
        case let x as Float: .double(Double(x))
        case let x as CGFloat: .double(Double(x))
        case let n as any FixedWidthInteger & SignedInteger: "uxXop".contains(kind) ? .unsigned(UInt64(UInt(bitPattern: Int(n)))) : .signed(Int64(n))
        case let n as any FixedWidthInteger & UnsignedInteger: .unsigned(UInt64(n))
        case let n as NSNumber where kind != "@": n.stringValue.contains(".") ? .double(n.doubleValue) : .signed(n.int64Value)
        case let s as String: .string(s)
        case let p as UnsafePointer<CChar> where kind == "s": .string(String(cString: p))
        case let p?: .string("\(p)")
        }
    }
}

// MARK: As it is read

/// One message, with what it was told when it was written
public final class _LogSaid: @unchecked Sendable {
    public let level: OSLogType, subsystem: String, category: String, parts: [(_LogPart, _LogValue?)], at = Date(), thread: UInt64
    /// For a signpost: its name, what it is and its number
    public let post: (name: String, type: OSSignpostType, id: UInt64)?
    init(level: OSLogType, subsystem: String, category: String, _ parts: [(_LogPart, _LogValue?)], post: (name: String, type: OSSignpostType, id: UInt64)? = nil) {
        (self.level, self.subsystem, self.category, self.post, thread) = (level, subsystem, category, post, UInt64(_stackSerial()))
        self.parts = parts.map { p, v in (_LogPart(words: p.words, mark: p.mark), v) }
    }
    /// They are kept only in a program that may read them, which the module OSLog is for: the last fifty thousand.
    static let isKept = _classNamed("OSLog.OSLogStore") != nil
    private static let lock = NSLock(), most = 50_000
    nonisolated(unsafe) private static var kept: [_LogSaid] = []
    static func keep(_ one: _LogSaid) { if isKept { lock.withLock { kept.append(one); if kept.count > most + most / 10 { kept.removeFirst(kept.count - most) } } } }
    public static var all: [_LogSaid] { lock.withLock { kept } }

    public var text: String { parts.map { $0.0.words + ($0.0.mark.isEmpty ? "" : _LogSaid.written($0.1, $0.0.mark)) }.joined() }
    public static func written(_ v: _LogValue?, _ mark: String) -> String {
        var words: [String] = [], plain = mark
        if let a = mark.firstIndex(of: "{"), let b = mark.firstIndex(of: "}") { words = mark[mark.index(after: a)..<b].split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }; plain = "%" + mark[mark.index(after: b)...] }
        let isText: Bool = switch v { case .string, .data: true; default: false }
        if words.contains("mask.hash"), v != nil {
            let b: Data = switch v! { case .string(let s): Data(s.utf8); case .data(let d): d; case .signed(let n): withUnsafeBytes(of: n) { Data($0) }; case .unsigned(let n): withUnsafeBytes(of: n) { Data($0) }; case .double(let x): withUnsafeBytes(of: x) { Data($0) } }
            return "<mask.hash: '\(Data(_digest(0, [UInt8](b))).base64EncodedString())'>"
        }
        if words.contains("private") || words.contains("sensitive") || isText && !words.contains("public") { return "<private>" }
        guard let v else { return "(null)" }
        let kind = plain.last ?? "@", special = words.first { !["public", "private", "sensitive", "auto"].contains($0) } ?? ""
        switch v {
        case .signed(let n):
            if let s = _LogSaid.told(n, special) { return s }
            return kind == "c" ? String(format: plain, Int32(truncatingIfNeeded: n)) : String(format: wide(plain), n)
        case .unsigned(let n): return _LogSaid.told(Int64(truncatingIfNeeded: n), special) ?? (kind == "p" ? "0x" + String(n, radix: 16) : String(format: wide(plain), n))
        case .double(let x): return String(format: plain, x)
        case .string(let s): return padded(s, plain)
        case .data(let d): return bytes([UInt8](d), special)
        }
    }
    /// The same mark for a number of 64 bits, which every value here is
    private static func wide(_ mark: String) -> String { let m = mark.filter { !"hlqLzjt".contains($0) }; return m.dropLast() + "ll" + m.suffix(1) }
    private static func padded(_ s: String, _ mark: String) -> String {
        let n = Int(mark.filter(\.isNumber)) ?? 0, room = String(repeating: " ", count: max(0, n - s.utf8.count))
        return mark.contains("-") ? s + room : room + s
    }
    private static func told(_ n: Int64, _ what: String) -> String? {
        func size(_ units: [String], _ step: Double) -> String {
            var x = Double(n), i = 0
            while abs(x) >= step, i < units.count - 1 { x /= step; i += 1 }
            return i == 0 ? "\(n) \(units[0])" : String(format: "%.\(abs(x) < 10 ? 2 : abs(x) < 100 ? 1 : 0)f %@", x, units[i])
        }
        switch what {
        case "bool": return n == 0 ? "false" : "true"
        case "BOOL": return n == 0 ? "NO" : "YES"
        case "errno", "darwin.errno": return "[\(n): \(String(cString: strerror(Int32(truncatingIfNeeded: n))))]"
        case "mach.errno": return "[0x\(String(UInt32(truncatingIfNeeded: n), radix: 16)): \(n == 0 ? "(os/kern) successful" : "unknown error code")]"
        case "darwin.mode":
            let m = Int(n), kind: Character = switch m & 0o170000 { case 0o040000: "d"; case 0o120000: "l"; case 0o020000: "c"; case 0o060000: "b"; case 0o010000: "p"; case 0o140000: "s"; case 0o100000: "-"; default: "?" }
            return String(kind) + String("rwxrwxrwx".enumerated().map { m & (0o400 >> $0.0) != 0 ? $0.1 : "-" })
        case "darwin.signal":
            let names = ["hup", "int", "quit", "ill", "trap", "abrt", "emt", "fpe", "kill", "bus", "segv", "sys", "pipe", "alrm", "term", "urg", "stop", "tstp", "cont", "chld", "ttin", "ttou", "io", "xcpu", "xfsz", "vtalrm", "prof", "winch", "info", "usr1", "usr2"]
            let said = String(cString: strsignal(Int32(truncatingIfNeeded: n)))
            return 1...31 ~= n ? "[sig\(names[Int(n) - 1]): \(said)]" : "[\(n): \(said)]"
        case "bitrate": return size(["bps", "kbps", "Mbps", "Gbps", "Tbps", "Pbps"], 1000)
        case "iec-bitrate": return size(["bps", "Kibps", "Mibps", "Gibps", "Tibps", "Pibps"], 1024)
        case "bytes": return size(["B", "kB", "MB", "GB", "TB", "PB"], 1000)
        case "iec-bytes": return size(["B", "KiB", "MiB", "GiB", "TiB", "PiB"], 1024)
        case "time_t": return moment(n)
        case "network:in_addr": let u = UInt32(truncatingIfNeeded: n); return (0..<4).map { "\(u >> ($0 * 8) & 255)" }.joined(separator: ".")
        default: return nil
        }
    }
    private static func moment(_ n: Int64) -> String {
        let f = DateFormatter()
        (f.locale, f.dateFormat) = (Locale(identifier: "en_US_POSIX"), "yyyy-MM-dd HH:mm:ss")
        return f.string(from: Date(timeIntervalSince1970: Double(n)))
    }
    private static func bytes(_ b: [UInt8], _ what: String) -> String {
        func number(_ from: Int, _ n: Int) -> Int64 { from + n <= b.count ? b[from..<(from + n)].reversed().reduce(0) { $0 << 8 | Int64($1) } : 0 }
        func six(_ b: [UInt8]) -> String {
            var a = in6_addr(), room = [CChar](repeating: 0, count: 46)
            withUnsafeMutableBytes(of: &a) { $0.copyBytes(from: b.prefix(16)) }
            return inet_ntop(AF_INET6, &a, &room, 46).map { String(cString: $0) } ?? ""
        }
        switch what {
        case "uuid_t" where b.count >= 16: return UUID(uuid: (b[0], b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8], b[9], b[10], b[11], b[12], b[13], b[14], b[15])).uuidString
        case "network:in6_addr" where b.count >= 16: return six(b)
        case "timeval": return moment(number(0, 8)) + String(format: ".%06lld", number(8, 4))
        case "timespec": return moment(number(0, 8)) + String(format: ".%09lld", number(8, 8))
        case "network:sockaddr" where b.count >= 16: return b[1] == 2 ? b[4..<8].map { "\($0)" }.joined(separator: ".") + ":\(Int(b[2]) << 8 | Int(b[3]))" : b.count >= 24 ? six(Array(b[8...])) : ""
        default: return "<" + b.map { String(format: "%02x", $0) }.joined() + ">"
        }
    }
}
