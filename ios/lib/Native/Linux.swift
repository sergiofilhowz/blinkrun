import Glibc

// Native.swift's functions for `swiftc`, which only the tests use. Unicode is asked of the ICU that comes with Swift's own toolchain.

/// Linux's number for an error, as Apple's systems have it.
private func apple(_ n: Int32) -> Int32 {
    switch n {
    case EAGAIN: return 35
    case EDEADLK: return 11
    case ENAMETOOLONG: return 63
    case ENOTEMPTY: return 66
    case ELOOP: return 62
    case ENOSYS: return 78
    case EOVERFLOW: return 84
    case EILSEQ: return 92
    case EOPNOTSUPP: return 102
    case EDQUOT: return 69
    case ESTALE: return 70
    default: return n
    }
}
private func said(_ r: Int32) -> Int32 { r < 0 ? -apple(errno) : r }
private func said(_ r: Int) -> Int { r < 0 ? -Int(apple(errno)) : r }
nonisolated(unsafe) private var failed: Int32 = 0

public func _native_open(_ path: String, _ flags: Int32, _ mode: Int32) -> Int32 { said(open(path, flags, mode_t(mode))) }
public func _native_close(_ file: Int32) -> Int32 { said(close(file)) }
public func _native_read(_ file: Int32, _ into: UnsafeMutableRawPointer, _ count: Int) -> Int { said(read(file, into, count)) }
public func _native_write(_ file: Int32, _ from: UnsafeRawPointer, _ count: Int) -> Int { said(write(file, from, count)) }
public func _native_seek(_ file: Int32, _ to: Int, _ from: Int32) -> Int { said(lseek(file, to, from)) }
public func _native_truncate(_ file: Int32, _ size: Int) -> Int32 { said(ftruncate(file, size)) }
public func _native_sync(_ file: Int32) -> Int32 { said(fsync(file)) }

/// Glibc's module has no `statx`, so the time a file was made is that of its last change.
private func told(_ r: Int32, _ s: stat) -> [Int] {
    guard r == 0 else { failed = apple(errno); return [] }
    return [Int(s.st_mode), Int(s.st_size), Int(s.st_ino), Int(s.st_dev), Int(s.st_nlink), Int(s.st_uid), Int(s.st_gid), Int(s.st_blocks),
            s.st_atim.tv_sec, s.st_atim.tv_nsec, s.st_mtim.tv_sec, s.st_mtim.tv_nsec, s.st_ctim.tv_sec, s.st_ctim.tv_nsec, s.st_ctim.tv_sec, s.st_ctim.tv_nsec]
}
public func _native_stat(_ path: String, _ follow: Bool) -> [Int] { var s = stat(); return told(follow ? stat(path, &s) : lstat(path, &s), s) }
public func _native_stat(_ file: Int32) -> [Int] { var s = stat(); return told(fstat(file, &s), s) }
public func _native_access(_ path: String, _ what: Int32) -> Int32 { said(access(path, what)) }
public func _native_list(_ path: String) -> [String] {
    guard let folder = opendir(path) else { failed = apple(errno); return [] }
    defer { closedir(folder) }
    failed = 0
    var names: [String] = []
    while let one = readdir(folder) {
        let name = withUnsafePointer(to: &one.pointee.d_name) { $0.withMemoryRebound(to: CChar.self, capacity: 256) { String(cString: $0) } }
        if name != ".", name != ".." { names.append(name) }
    }
    return names
}
public func _native_mkdir(_ path: String, _ mode: Int32) -> Int32 { said(mkdir(path, mode_t(mode))) }
public func _native_rmdir(_ path: String) -> Int32 { said(rmdir(path)) }
public func _native_unlink(_ path: String) -> Int32 { said(unlink(path)) }
public func _native_rename(_ from: String, _ to: String) -> Int32 { said(rename(from, to)) }
public func _native_link(_ from: String, _ to: String) -> Int32 { said(link(from, to)) }
public func _native_symlink(_ says: String, _ at: String) -> Int32 { said(symlink(says, at)) }
public func _native_readlink(_ path: String) -> String? {
    var bytes = [UInt8](repeating: 0, count: 4096)
    let n = bytes.withUnsafeMutableBytes { readlink(path, $0.baseAddress!.assumingMemoryBound(to: CChar.self), 4096) }
    guard n >= 0 else { failed = apple(errno); return nil }
    return String(decoding: bytes[..<n], as: UTF8.self)
}
public func _native_chmod(_ path: String, _ mode: Int32) -> Int32 { said(chmod(path, mode_t(mode))) }
public func _native_utimes(_ path: String, _ read: Int, _ written: Int) -> Int32 {
    func time(_ n: Int) -> timespec { let (s, r) = n.quotientAndRemainder(dividingBy: 1_000_000_000); return r < 0 ? timespec(tv_sec: s - 1, tv_nsec: r + 1_000_000_000) : timespec(tv_sec: s, tv_nsec: r) }
    return said(utimensat(AT_FDCWD, path, [time(read), time(written)], 0))
}
public func _native_volume(_ path: String) -> [Int] {
    var s = statvfs()
    guard statvfs(path, &s) == 0 else { failed = apple(errno); return [] }
    return [Int(s.f_blocks * s.f_frsize), Int(s.f_bfree * s.f_frsize), Int(s.f_bavail * s.f_frsize), Int(s.f_files), Int(s.f_ffree)]
}
public func _native_cwd() -> String {
    guard let c = getcwd(nil, 0) else { return "/" }
    defer { free(c) }
    return String(cString: c)
}
public func _native_chdir(_ path: String) -> Int32 { said(chdir(path)) }

public func _native_mark(_ path: String, _ name: String) -> [UInt8]? {
    let n = getxattr(path, name, nil, 0)
    if n < 0 { return nil }
    return [UInt8](unsafeUninitializedCapacity: max(n, 1)) { b, k in k = max(0, getxattr(path, name, b.baseAddress, n)) }
}
public func _native_set_mark(_ path: String, _ name: String, _ value: [UInt8]?) -> Int32 { said(value.map { setxattr(path, name, $0, $0.count, 0) } ?? removexattr(path, name)) }
@_silgen_name("setxattr") private func setxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeRawPointer?, _ size: Int, _ flags: Int32) -> Int32
@_silgen_name("getxattr") private func getxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeMutableRawPointer?, _ size: Int) -> Int
@_silgen_name("removexattr") private func removexattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>) -> Int32

public func _native_error() -> Int32 { failed }
public func _native_pid() -> Int32 { getpid() }
public func _native_arguments() -> [String] { CommandLine.arguments }
public func _native_environment() -> [String] {
    var all: [String] = [], at = environ
    while let one = at.pointee { all.append(String(cString: one)); at += 1 }
    return all
}
public func _native_program() -> String { _native_readlink("/proc/self/exe") ?? CommandLine.arguments[0] }
public func _native_user() -> Int32 { Int32(getuid()) }
private func clock(_ id: clockid_t) -> Int { var t = timespec(); clock_gettime(id, &t); return t.tv_sec * 1_000_000_000 + t.tv_nsec }
public func _native_now() -> Int { clock(CLOCK_REALTIME) }
public func _native_uptime() -> Int { clock(CLOCK_MONOTONIC) }
public func _native_exit(_ code: Int32) -> Never { exit(code) }

public func _native_superclass(_ type: AnyClass) -> AnyClass? { _getSuperclass(type) }

// MARK: ICU

nonisolated(unsafe) private let icu = dlopen("lib_FoundationICU.so", RTLD_NOW) ?? dlopen("/usr/lib/swift/linux/lib_FoundationICU.so", RTLD_NOW)
private func ask<T>(_ name: String, _ type: T.Type) -> T { unsafeBitCast(dlsym(icu, "swift_" + name)!, to: type) }
private typealias Status = UnsafeMutablePointer<Int32>
private typealias Units = UnsafePointer<UInt16>

private typealias Getter = @convention(c) (Status) -> OpaquePointer?
private typealias Mapper = @convention(c) (OpaquePointer?, Units?, Int32, UnsafeMutablePointer<UInt16>?, Int32, Status) -> Int32
private typealias Folder = @convention(c) (UnsafeMutablePointer<UInt16>?, Int32, Units?, Int32, UInt32, Status) -> Int32
public func _native_normalize(_ text: String, _ form: Int32) -> String {
    var status: Int32 = 0
    let way = ask(["unorm2_getNFDInstance", "unorm2_getNFCInstance", "unorm2_getNFKDInstance", "unorm2_getNFKCInstance"][Int(form)], Getter.self)(&status)
    let units = Array(text.utf16)
    var out = [UInt16](repeating: 0, count: units.count * 18 + 16)
    let n = ask("unorm2_normalize", Mapper.self)(way, units, Int32(units.count), &out, Int32(out.count), &status)
    return String(decoding: out[..<Int(n)], as: UTF16.self)
}
public func _native_fold(_ text: String, _ what: Int32) -> String {
    var s = text
    if what & 4 != 0 {
        s = String(String.UnicodeScalarView(s.unicodeScalars.flatMap { c in (0xFF00...0xFFEF).contains(c.value) || c.value == 0x3000 ? Array(_native_normalize(String(c), 2).unicodeScalars) : [c] }))
    }
    if what & 2 != 0 {
        s = String(String.UnicodeScalarView(_native_normalize(s, 0).unicodeScalars.filter { $0.properties.generalCategory != .nonspacingMark }))
        s = _native_normalize(s, 1)
    }
    if what & 1 != 0 {
        var status: Int32 = 0
        let units = Array(s.utf16)
        var out = [UInt16](repeating: 0, count: units.count * 3 + 4)
        let n = ask("u_strFoldCase", Folder.self)(&out, Int32(out.count), units, Int32(units.count), 0, &status)
        s = String(decoding: out[..<Int(n)], as: UTF16.self)
    }
    return s
}

private typealias Opener = @convention(c) (UnsafePointer<CChar>?, Status) -> OpaquePointer?
private typealias Setter = @convention(c) (OpaquePointer?, Int32, Int32, Status) -> Void
private typealias Collator = @convention(c) (OpaquePointer?, Units?, Int32, Units?, Int32) -> Int32
nonisolated(unsafe) private var orders: [String: OpaquePointer] = [:]
public func _native_collate(_ a: String, _ b: String, _ language: String, _ ignore: Int32) -> Int32 {
    let key = "\(language) \(ignore)"
    var order = orders[key]
    if order == nil {
        var status: Int32 = 0
        order = ask("ucol_open", Opener.self)(language, &status)
        let set = ask("ucol_setAttribute", Setter.self)
        set(order, 5, ignore & 2 != 0 ? 0 : ignore & 1 != 0 ? 1 : 2, &status)
        if ignore & 3 == 2 { set(order, 3, 17, &status) }
        if ignore & 8 != 0 { set(order, 7, 17, &status) }
        if ignore & 16 != 0 { set(order, 1, 20, &status); set(order, 5, 3, &status) }
        orders[key] = order
    }
    let x = Array((ignore & 4 != 0 ? _native_fold(a, 4) : a).utf16), y = Array((ignore & 4 != 0 ? _native_fold(b, 4) : b).utf16)
    return ask("ucol_strcoll", Collator.self)(order, x, Int32(x.count), y, Int32(y.count))
}

private typealias Breaker = @convention(c) (Int32, UnsafePointer<CChar>?, Units?, Int32, Status) -> OpaquePointer?
private typealias Next = @convention(c) (OpaquePointer?) -> Int32
private typealias Close = @convention(c) (OpaquePointer?) -> Void
public func _native_breaks(_ text: String, _ kind: Int32) -> [Int] {
    var status: Int32 = 0
    let units = Array(text.utf16)
    return units.withUnsafeBufferPointer { p in
        let it = ask("ubrk_open", Breaker.self)([1, 3, 2][Int(kind)], "en", p.baseAddress, Int32(p.count), &status)
        defer { ask("ubrk_close", Close.self)(it) }
        let next = ask("ubrk_next", Next.self), status = ask("ubrk_getRuleStatus", Next.self)
        var ends: [Int] = []
        while true {
            let end = Int(next(it))
            if end < 0 { return ends }
            ends.append(kind == 0 && status(it) >= 100 ? -end : end)
        }
    }
}

public func _native_pow(_ x: Double, _ y: Double) -> Double { pow(x, y) }
public func _native_exp(_ x: Double) -> Double { exp(x) }
public func _native_log(_ x: Double) -> Double { log(x) }
public func _native_sin(_ x: Double) -> Double { sin(x) }
public func _native_cos(_ x: Double) -> Double { cos(x) }
public func _native_atan2(_ y: Double, _ x: Double) -> Double { atan2(y, x) }
