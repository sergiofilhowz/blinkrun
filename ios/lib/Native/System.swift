// The only door to the system, over the kernel's own calls: what Native.swift says that there is. The numbers are those of
// Linux on x86-64. Text is the runtime's: it has the tables of Unicode.
//
// What can fail gives a negative number, -errno, with the numbers that Apple's systems have.
// What gives something else leaves the errno for `_native_error()`.

@_native("rt.system") func _ask(_ call: Int, _ a: Int, _ b: Int, _ c: Int, _ d: Int, _ e: Int, _ f: Int, _ g: Int) -> Int
@_native("rt.flush") public func _flush()
/// To standard output, in turn with what `print` writes, or to another file
@_native("rt.put") public func _put(_ file: Int, _ from: UnsafeRawPointer, _ count: Int) -> Int
@_native("rt.given") func _given(_ out: inout String, _ kind: Int, _ at: Int) -> Bool
@_native("rt.set_variable") func _setVariable(_ text: Int)
@_native("rt.exit") func _exit(_ code: Int)
@_native("rt.class_above") func _classAbove(_ type: AnyClass) -> AnyClass?
@_native("rt.fold") func _fold(_ text: String, _ what: Int) -> String
@_native("rt.collate") func _collate(_ a: String, _ b: String, _ order: Int, _ ignore: Int) -> Int
@_native("rt.order_of") func _orderOf(_ place: String) -> Int
@_native("rt.breaks") func _breaks(_ text: String, _ kind: Int, _ into: Int, _ room: Int) -> Int
@_native("rt.line_breaks") func _lineBreaks(_ at: Int, _ count: Int, _ into: Int) -> Int
@_native("rt.hyphen_cuts") func _hyphenCuts(_ at: Int, _ count: Int, _ language: Int, _ size: Int, _ into: Int) -> Int
/// Of the time zones that come with blinkrun: 0 one by its name, as a file of the tz database, 1 the names that an iPhone lists, a line each, 2 the version.
/// How long it is, and it is written if there is room for it.
@_native("rt.zone") func _zone(_ what: Int, _ name: String, _ to: Int, _ room: Int) -> Int
public func _zoneBytes(_ what: Int, _ name: String = "") -> [UInt8] {
    let room = what == 1 ? 16384 : 8192
    return [UInt8](unsafeUninitializedCapacity: room) { b, n in n = _zone(what, name, Int(bitPattern: b.baseAddress!), room) }
}
@_native("rt.charset") func _charset(_ how: Int, _ name: String, _ at: Int, _ count: Int, _ to: Int, _ room: Int, _ none: Int) -> Int
/// A text in an older encoding, by the name that the web has for it, to UTF-8; or the other way round, if `back`, with a `?` for what has no place if `lossy`.
public func _recoded(_ bytes: UnsafeRawBufferPointer, _ name: String, back: Bool = false, lossy: Bool = false) -> [UInt8]? {
    if bytes.isEmpty { return [] }
    let how = (back ? 1 : 0) + (lossy ? 2 : 0), from = Int(bitPattern: bytes.baseAddress!)
    // No character takes more than three times what it took, but for the marks that Japanese mail has around its letters.
    var room = bytes.count * 3 + 16
    while true {
        var need = 0
        let out = [UInt8](unsafeUninitializedCapacity: room) { b, n in need = _charset(how, name, from, bytes.count, Int(bitPattern: b.baseAddress!), room, 0); n = need < 0 || need > room ? 0 : need }
        if need < 0 { return nil }
        if need <= room { return out }
        room = need
    }
}
/// A part of what a language says, as lines of text; `LocaleText` of Foundation says which there are.
@_native("rt.language") func _language(_ name: String, _ part: Int, _ to: Int, _ room: Int) -> Int
public func _languageBytes(_ name: String, _ part: Int) -> [UInt8] {
    let count = _language(name, part, 0, 0)
    return count == 0 ? [] : [UInt8](unsafeUninitializedCapacity: count) { b, n in n = _language(name, part, Int(bitPattern: b.baseAddress!), count) }
}
@_native("rt.packed_part") func _packedPart(_ which: Int, _ part: Int, _ to: Int, _ room: Int) -> Int
/// A part of what `packages/text/tools` packed, as lines: `which` 0 is the kinds of characters, 1 the rules of transforms. Nothing when there is no such part.
public func _nativePart(_ which: Int, _ part: Int) -> String {
    let count = _packedPart(which, part, 0, 0)
    return count == 0 ? "" : String(unsafeUninitializedCapacity: count) { _packedPart(which, part, Int(bitPattern: $0.baseAddress!), count) }
}
/// The words of English, a line each and sorted by their bytes; `!` ends one that isn't to be offered.
@_native("rt.words") func _words(_ to: Int, _ room: Int) -> Int
public func _wordsBytes() -> [UInt8] {
    let count = _words(0, 0)
    return count == 0 ? [] : [UInt8](unsafeUninitializedCapacity: count) { b, n in n = _words(Int(bitPattern: b.baseAddress!), count) }
}
@_native("rt.host") func _host(_ kind: Int, _ at: Int, _ count: Int) -> Int
@_native("rt.host_take") func _hostTake(_ to: Int)
@_native("rt.script") func _script(_ kind: Int, _ at: Int, _ count: Int) -> Int
@_native("rt.room") func _room(_ at: Int) -> Int
@_native("rt.size") func _size(_ at: Int) -> Int
@_native("rt.resize") func _resize(_ at: Int, _ bytes: Int)
@_native("rt.tell") func _tell(_ place: Int)
@_native("rt.word_change") func _wordChange(_ at: Int, _ was: Int, _ now: Int) -> Int
@_native("rt.at_ends") func _atEnds(_ who: Int)
@_native("rt.is_offline") func _flies(_ x: Int) -> Int

func system(_ call: Int, _ a: Int = 0, _ b: Int = 0, _ c: Int = 0, _ d: Int = 0, _ e: Int = 0) -> Int {
    return apple(_ask(call, a, b, c, d, e, 0, 0))
}
/// Linux's number for an error, as Apple's systems have it: the numbers up to 34 are the same but for 11.
private let _codes: [Int: Int] = [
    11: 35, 35: 11, 36: 63, 37: 77, 38: 78, 39: 66, 40: 62, 42: 91, 43: 90, 60: 99, 61: 96, 62: 101, 63: 98, 66: 71, 67: 97, 71: 100, 72: 95, 74: 94, 75: 84, 84: 92, 87: 68, 88: 38, 89: 39, 90: 40, 91: 41, 92: 42,
    93: 43, 94: 44, 95: 102, 96: 46, 97: 47, 98: 48, 99: 49, 100: 50, 101: 51, 102: 52, 103: 53, 104: 54, 105: 55, 106: 56, 107: 57, 108: 58, 109: 59, 110: 60, 111: 61, 112: 64, 113: 65,
    114: 37, 115: 36, 116: 70, 122: 69, 125: 89, 130: 105, 131: 104,
]
func apple(_ r: Int) -> Int { return r >= 0 || r < -4095 ? r : -(_codes[-r] ?? -r) }
private var failed: Int32 = 0
/// Whether the program was begun without a network (`BLINKRUN_NETWORK=off`): then the runtime lets no socket reach anybody but the program itself.
public var _isOffline: Bool { return _flies(0) != 0 }
/// Any call of the kernel's, by its number: what it gives, or -errno.
public func _native_call(_ call: Int, _ a: Int = 0, _ b: Int = 0, _ c: Int = 0, _ d: Int = 0, _ e: Int = 0) -> Int { return system(call, a, b, c, d, e) }
/// Memory of a file's, or of nobody's: where it is, or -errno.
public func _native_map(_ at: Int, _ count: Int, _ may: Int, _ how: Int, _ file: Int, _ from: Int) -> Int { return apple(_ask(9, at, count, may, how, file, from, 0)) }
/// All of a file that says it has no size, as those of `/proc`
public func _native_text(_ path: String) -> String? {
    let file = _native_open(path, 0, 0)
    guard file >= 0 else { failed = -file; return nil }
    defer { _ = _native_close(file) }
    var all: [UInt8] = [], room = [UInt8](repeating: 0, count: 4096)
    while true {
        let n = _native_read(file, &room, 4096)
        if n <= 0 { return String(decoding: all, as: UTF8.self) }
        all += room[..<n]
    }
}
/// How much a block of memory that was given out is of, and how much it holds, which may be more; it is of `bytes` from now on
public func _native_block_size(_ at: Int) -> Int { return at == 0 ? 0 : _size(at) }
public func _native_block_room(_ at: Int) -> Int { return at == 0 ? 0 : _room(at) }
public func _native_block_resize(_ at: Int, _ bytes: Int) { _resize(at, bytes) }
/// The function whose address will be at `place` is told of each block that is given out or back, as `malloc_logger` is.
public func _native_tell_blocks(_ place: Int) { _tell(place) }
/// Who is told the address of each object that ends with something tied to it, when nothing of its own is left.
public func _native_at_ends(_ who: @convention(c) (Int) -> Void) { _atEnds(unsafeBitCast(who, to: Int.self)) }
/// Bytes of address space, of memory, and of what of it is shared with files
public func _native_memory() -> [Int] {
    let all = (_native_text("/proc/self/statm") ?? "").split(separator: " ").compactMap { Int($0) }
    return all.count > 2 ? [all[0] * 4096, all[1] * 4096, all[2] * 4096] : [0, 0, 0]
}
private func with(_ path: String, _ call: (Int) -> Int) -> Int { return path.withCString { call(Int(bitPattern: $0)) } }
private func with(_ a: String, _ b: String, _ call: (Int, Int) -> Int) -> Int { return with(a) { x in with(b) { y in call(x, y) } } }
/// -100: a path that isn't whole is from where the process is.
private let here = -100

/// The flags that `chflags` gave a file, which C's `system.c` writes beside it: the kernel has no such thing for a program to say.
private func flags(_ call: Int, _ at: Int) -> Int {
    var all: UInt32 = 0
    let n = with("user.\u{1}flags") { name in withUnsafeMutablePointer(to: &all) { system(call, at, name, Int(bitPattern: $0), 4) } }
    return n == 4 ? Int(all) : 0
}
/// Whether a file is to stay as it is, as `UF_IMMUTABLE` and, unless it only grows, `UF_APPEND` say
private func stays(_ path: String, _ grows: Bool = false) -> Bool { return with(path) { flags(192, $0) } & (grows ? 2 : 6) != 0 }

public func _native_open(_ path: String, _ flags: Int32, _ mode: Int32) -> Int32 {
    if flags & 0o1003 != 0, stays(path, flags & 0o2000 != 0) { return -1 }
    return Int32(with(path) { system(257, here, $0, Int(flags), Int(mode)) })
}
public func _native_close(_ file: Int32) -> Int32 { Int32(system(3, Int(file))) }
public func _native_read(_ file: Int32, _ into: UnsafeMutableRawPointer, _ count: Int) -> Int { system(0, Int(file), Int(bitPattern: into), count) }
public func _native_write(_ file: Int32, _ from: UnsafeRawPointer, _ count: Int) -> Int {
    if file == 1 || file == 2 { _flush() }
    return system(1, Int(file), Int(bitPattern: from), count)
}
public func _native_seek(_ file: Int32, _ to: Int, _ from: Int32) -> Int { system(8, Int(file), to, Int(from)) }
public func _native_truncate(_ file: Int32, _ size: Int) -> Int32 { Int32(system(77, Int(file), size)) }
/// How many bytes can be read at once, or -errno
public func _native_waiting(_ file: Int32) -> Int {
    var count: Int32 = 0
    let r = withUnsafeMutablePointer(to: &count) { system(16, Int(file), 0x541B, Int(bitPattern: $0)) }
    return r < 0 ? r : Int(count)
}
/// The others go first: they'd go on in threads of their own while this one waits for the disk.
public func _native_sync(_ file: Int32) -> Int32 { _yieldStack(); return Int32(system(74, Int(file))) }

private extension [Int] { func and(_ more: () -> Int) -> [Int] { return isEmpty ? self : self + [more()] } }
/// Words of `struct statx`, and the flags of the file
private func told(_ call: (Int) -> Int) -> [Int] {
    var s = [UInt64](repeating: 0, count: 32)
    let r = s.withUnsafeMutableBytes { call(Int(bitPattern: $0.baseAddress!)) }
    guard r >= 0 else { failed = Int32(-r); return [] }
    func low(_ i: Int) -> Int { Int(s[i] & 0xFFFF_FFFF) }
    func high(_ i: Int) -> Int { Int(s[i] >> 32) }
    let major = low(17), minor = high(17)
    let device = (minor & 0xFF) | (major & 0xFFF) << 8 | (minor & ~0xFF) << 12
    var all = [high(3) & 0xFFFF, Int(s[5]), Int(s[4]), device, low(2), high(2), low(3), Int(s[6])]
    for at in [8, 14, 12, 10] { all.append(Int(bitPattern: UInt(s[at]))); all.append(low(at + 1)) }
    // Where the volume doesn't say when a file was made: when it last changed
    if low(0) & 0x800 == 0 { all[14] = all[12]; all[15] = all[13] }
    return all
}
public func _native_stat(_ path: String, _ follow: Bool) -> [Int] { told { at in with(path) { system(332, here, $0, follow ? 0 : 0x100, 0xFFF, at) } }.and { with(path) { flags(follow ? 191 : 192, $0) } } }
public func _native_stat(_ file: Int32) -> [Int] { told { at in with("") { system(332, Int(file), $0, 0x1000, 0xFFF, at) } }.and { flags(193, Int(file)) } }
public func _native_access(_ path: String, _ what: Int32) -> Int32 { Int32(with(path) { system(21, $0, Int(what)) }) }
public func _native_list(_ path: String) -> [String] {
    let folder = _native_open(path, 0o2200000, 0)
    guard folder >= 0 else { failed = -folder; return [] }
    defer { _ = _native_close(folder) }
    failed = 0
    var names: [String] = [], bytes = [UInt8](repeating: 0, count: 32768)
    while true {
        let n = bytes.withUnsafeMutableBytes { system(217, Int(folder), Int(bitPattern: $0.baseAddress!), 32768) }
        if n < 0 { failed = Int32(-n) }
        if n <= 0 { return names }
        var at = 0
        while at < n {
            var end = at + 19
            while bytes[end] != 0 { end += 1 }
            let name = String(decoding: bytes[(at + 19)..<end], as: UTF8.self)
            if name != ".", name != ".." { names.append(name) }
            at += Int(bytes[at + 16]) | Int(bytes[at + 17]) << 8
        }
    }
}
public func _native_mkdir(_ path: String, _ mode: Int32) -> Int32 { Int32(with(path) { system(83, $0, Int(mode)) }) }
public func _native_rmdir(_ path: String) -> Int32 { stays(path) ? -1 : Int32(with(path) { system(84, $0) }) }
public func _native_unlink(_ path: String) -> Int32 { stays(path) ? -1 : Int32(with(path) { system(87, $0) }) }
public func _native_rename(_ from: String, _ to: String) -> Int32 { stays(from) || stays(to) ? -1 : Int32(with(from, to) { system(82, $0, $1) }) }
public func _native_link(_ from: String, _ to: String) -> Int32 { Int32(with(from, to) { system(86, $0, $1) }) }
public func _native_symlink(_ says: String, _ at: String) -> Int32 { Int32(with(says, at) { system(88, $0, $1) }) }
/// What a call writes as text, in as much room as it may take
private func text(_ room: Int, _ call: (Int, Int) -> Int) -> String? {
    var bytes = [UInt8](repeating: 0, count: room)
    let n = bytes.withUnsafeMutableBytes { call(Int(bitPattern: $0.baseAddress!), room) }
    guard n >= 0 else { failed = Int32(-n); return nil }
    return String(decoding: bytes[..<n], as: UTF8.self)
}
public func _native_readlink(_ path: String) -> String? { text(4096) { at, room in with(path) { system(89, $0, at, room) } } }
public func _native_chmod(_ path: String, _ mode: Int32) -> Int32 { Int32(with(path) { system(90, $0, Int(mode)) }) }
public func _native_utimes(_ path: String, _ read: Int, _ written: Int) -> Int32 {
    var all: [Int] = []
    for n in [read, written] {
        let (s, r) = n.quotientAndRemainder(dividingBy: 1_000_000_000)
        all.append(r < 0 ? s - 1 : s)
        all.append(r < 0 ? r + 1_000_000_000 : r)
    }
    return Int32(all.withUnsafeBytes { times in with(path) { system(280, here, $0, Int(bitPattern: times.baseAddress!), 0) } })
}
/// Words of `struct statfs`.
public func _native_volume(_ path: String) -> [Int] {
    var s = [Int](repeating: 0, count: 16)
    let r = s.withUnsafeMutableBytes { at in with(path) { system(137, $0, Int(bitPattern: at.baseAddress!)) } }
    guard r >= 0 else { failed = Int32(-r); return [] }
    let size = s[9] == 0 ? s[1] : s[9]
    return [s[2] * size, s[3] * size, s[4] * size, s[5], s[6]]
}
/// The kernel counts the zero at the end.
public func _native_cwd() -> String { text(4096) { system(79, $0, $1) - 1 } ?? "/" }
public func _native_chdir(_ path: String) -> Int32 { Int32(with(path) { system(80, $0) }) }

public func _native_mark(_ path: String, _ name: String) -> [UInt8]? {
    let n = with(path, name) { system(191, $0, $1, 0, 0) }
    if n < 0 { return nil }
    var bytes = [UInt8](repeating: 0, count: n + 1)
    let got = bytes.withUnsafeMutableBytes { at in with(path, name) { system(191, $0, $1, Int(bitPattern: at.baseAddress!), n) } }
    return Array(bytes[..<max(0, got)])
}
public func _native_set_mark(_ path: String, _ name: String, _ value: [UInt8]?) -> Int32 {
    guard let value else { return Int32(with(path, name) { system(197, $0, $1) }) }
    return Int32(value.withUnsafeBytes { at in with(path, name) { system(188, $0, $1, Int(bitPattern: at.baseAddress), value.count, 0) } })
}

public func _native_error() -> Int32 { failed }
/// What Blinkrun itself answers, which runs this program and has the screen. Nil where nobody does: the program runs by itself.
public func _native_host(_ kind: Int, _ bytes: [UInt8]) -> (good: Bool, bytes: [UInt8])? {
    let n = bytes.withUnsafeBytes { _host(kind, Int(bitPattern: $0.baseAddress), $0.count) }
    if n == -1 { return nil }
    let count = n < 0 ? -2 - n : n
    let out = [UInt8](unsafeUninitializedCapacity: count) { to, made in
        if count > 0 { _hostTake(Int(bitPattern: to.baseAddress!)) }
        made = count
    }
    return (n >= 0, out)
}
/// What the JavaScript engine answers: to a request, or to what a function of the program gave that a script had called.
public func _native_script(_ back: Bool, _ bytes: [UInt8]) -> [UInt8] {
    let count = bytes.withUnsafeBytes { _script(back ? 1 : 0, Int(bitPattern: $0.baseAddress), $0.count) }
    return [UInt8](unsafeUninitializedCapacity: count) { to, made in
        _hostTake(Int(bitPattern: to.baseAddress!))
        made = count
    }
}
public func _native_pid() -> Int32 { Int32(system(39)) }
/// What the program was given: 0 its arguments, 1 its environment, 2 where it is.
private func given(_ kind: Int) -> [String] {
    var all: [String] = [], one = ""
    while _given(&one, kind, all.count) { all.append(one) }
    return all
}
public func _native_arguments() -> [String] { given(0) }
/// `NAME=value` each: what the program was given, and what it changed since, also in C.
public func _native_environment() -> [String] { given(1) }
public func _native_set_environment(_ name: String, _ value: String?) {
    (value.map { "\(name)=\($0)" } ?? name).withCString { _setVariable(Int(bitPattern: $0)) }
}
public func _native_program() -> String { given(2)[0] }
public func _native_user() -> Int32 { Int32(system(102)) }
public func _native_now() -> Int { Int(_now(1)) }
public func _native_uptime() -> Int { Int(_now(0)) }
public func _native_exit(_ code: Int32) -> Never { _exit(Int(code)); fatalError() }

public func _native_superclass(_ type: AnyClass) -> AnyClass? { _classAbove(type) }

public func _native_normalize(_ text: String, _ form: Int32) -> String { _strNormal(text, 0, text.utf8.count, [1, 0, 3, 2][Int(form)]) }
/// Where `m` bytes are among `n`, or -1. `how` is 1 for the last place, and 2 for letters in either case, those that are looked for being small.
public func _native_find(_ at: UnsafeRawPointer, _ n: Int, _ what: UnsafeRawPointer, _ m: Int, _ how: Int = 0) -> Int { _memFind(Int(bitPattern: at), n, Int(bitPattern: what), m, how) }
/// Below 0, 0 or above it, as the bytes of one are less than the other's, the same or more
public func _native_compare(_ a: UnsafeRawPointer, _ b: UnsafeRawPointer, _ n: Int) -> Int { _memCompare(Int(bitPattern: a), Int(bitPattern: b), n) }
/// Puts a word in the place of another, if that one is still there, in memory that other processes have too. Whether it did.
public func _native_change(_ at: Int, _ was: UInt32, _ now: UInt32) -> Bool { _wordChange(at, Int(was), Int(now)) != 0 }
public func _native_fold(_ text: String, _ what: Int32) -> String { _fold(text, Int(what)) }
/// `order` is what `_nativeOrder` gives for a place, `sv` or `de+phonebook`: 0 when it has none of its own.
public func _native_collate(_ a: String, _ b: String, _ order: Int, _ ignore: Int32) -> Int32 { Int32(_collate(a, b, order, Int(ignore))) }
public func _nativeOrder(_ place: String) -> Int { _orderOf(place) }
public func _native_breaks(_ text: String, _ kind: Int32) -> [Int] {
    var ends = [Int](repeating: 0, count: text.utf8.count + 1)
    let room = ends.count
    let n = ends.withUnsafeMutableBytes { _breaks(text, Int(kind), Int(bitPattern: $0.baseAddress!), room) }
    return Array(ends[..<n])
}
/// For each UTF-16 unit of a text, whether a line of it may end before it.
public func _native_line_breaks(_ u: [UInt16]) -> [Bool] {
    var may = [Bool](repeating: false, count: u.count)
    if u.count > 1 { u.withUnsafeBytes { a in may.withUnsafeMutableBytes { _ = _lineBreaks(Int(bitPattern: a.baseAddress!), u.count, Int(bitPattern: $0.baseAddress!)) } } }
    return may
}
/// For each unit of a word, whether a line may end before it with a hyphen; nothing for a language whose words we can't cut.
public func _native_hyphen_cuts(_ word: [UInt16], _ language: String) -> [Bool]? {
    var may = [Bool](repeating: false, count: word.count + 1), name = Array(language.utf8)
    name.append(0)
    let known = word.withUnsafeBytes { w in name.withUnsafeBytes { n in may.withUnsafeMutableBytes { _hyphenCuts(Int(bitPattern: w.baseAddress!), word.count, Int(bitPattern: n.baseAddress!), name.count - 1, Int(bitPattern: $0.baseAddress!)) } } }
    return known == 1 ? may : nil
}
