// Files, folders and processes, over the kernel's own calls. The numbers of flags are the kernel's, which no app keeps anywhere;
// those of errors are Apple's.

import Native

public typealias pid_t = Int32
public typealias uid_t = UInt32
public typealias gid_t = UInt32
public typealias mode_t = UInt16
public typealias off_t = Int64
public typealias ssize_t = Int
public typealias size_t = Int
public typealias dev_t = Int32
public typealias ino_t = UInt64

public let O_RDONLY: Int32 = 0, O_WRONLY: Int32 = 1, O_RDWR: Int32 = 2, O_ACCMODE: Int32 = 3, O_CREAT: Int32 = 0o100, O_EXCL: Int32 = 0o200, O_NOCTTY: Int32 = 0o400, O_TRUNC: Int32 = 0o1000, O_APPEND: Int32 = 0o2000
public let O_NONBLOCK: Int32 = 0o4000, O_SYNC: Int32 = 0o4010000, O_DIRECTORY: Int32 = 0o200000, O_NOFOLLOW: Int32 = 0o400000, O_CLOEXEC: Int32 = 0o2000000, O_EVTONLY: Int32 = 0
public let F_DUPFD: Int32 = 0, F_GETFD: Int32 = 1, F_SETFD: Int32 = 2, F_GETFL: Int32 = 3, F_SETFL: Int32 = 4, F_DUPFD_CLOEXEC: Int32 = 1030, FD_CLOEXEC: Int32 = 1, F_FULLFSYNC: Int32 = 0xF051, F_SETNOSIGPIPE: Int32 = 0xF049, F_GETPATH: Int32 = 0xF050
public let SEEK_SET: Int32 = 0, SEEK_CUR: Int32 = 1, SEEK_END: Int32 = 2
public let R_OK: Int32 = 4, W_OK: Int32 = 2, X_OK: Int32 = 1, F_OK: Int32 = 0
public let LOCK_SH: Int32 = 1, LOCK_EX: Int32 = 2, LOCK_NB: Int32 = 4, LOCK_UN: Int32 = 8
public let S_IFMT: mode_t = 0o170000, S_IFIFO: mode_t = 0o010000, S_IFCHR: mode_t = 0o020000, S_IFDIR: mode_t = 0o040000, S_IFBLK: mode_t = 0o060000, S_IFREG: mode_t = 0o100000, S_IFLNK: mode_t = 0o120000, S_IFSOCK: mode_t = 0o140000
public let S_IRWXU: mode_t = 0o700, S_IRUSR: mode_t = 0o400, S_IWUSR: mode_t = 0o200, S_IXUSR: mode_t = 0o100, S_IRWXG: mode_t = 0o070, S_IRGRP: mode_t = 0o040, S_IWGRP: mode_t = 0o020, S_IXGRP: mode_t = 0o010, S_IRWXO: mode_t = 0o007, S_IROTH: mode_t = 0o004, S_IWOTH: mode_t = 0o002, S_IXOTH: mode_t = 0o001
public let STDIN_FILENO: Int32 = 0, STDOUT_FILENO: Int32 = 1, STDERR_FILENO: Int32 = 2, PATH_MAX: Int32 = 1024, NAME_MAX: Int32 = 255, MAXPATHLEN: Int32 = 1024
public let RENAME_EXCL: Int32 = 4, RENAME_SWAP: Int32 = 2

public func open(_ path: UnsafePointer<CChar>, _ flags: Int32) -> Int32 { return done(_native_open(String(cString: path), flags, 0)) }
public func open(_ path: UnsafePointer<CChar>, _ flags: Int32, _ mode: mode_t) -> Int32 { return done(_native_open(String(cString: path), flags, Int32(mode))) }
@discardableResult public func close(_ file: Int32) -> Int32 { return done(_native_close(file)) }
/// The stack that reads waits, and nobody else does, unless the file is one that nobody is to wait for.
public func read(_ file: Int32, _ to: UnsafeMutableRawPointer!, _ count: Int) -> Int { _ready(file, 1); return done(_native_read(file, to, count)) }
@discardableResult public func write(_ file: Int32, _ from: UnsafeRawPointer!, _ count: Int) -> Int { _ready(file, 4); return done(_native_write(file, from, count)) }
public func pread(_ file: Int32, _ to: UnsafeMutableRawPointer!, _ count: Int, _ at: off_t) -> Int { return done(_native_call(17, Int(file), Int(bitPattern: to), count, Int(at))) }
public func pwrite(_ file: Int32, _ from: UnsafeRawPointer!, _ count: Int, _ at: off_t) -> Int { return done(_native_call(18, Int(file), Int(bitPattern: from), count, Int(at))) }
func _ready(_ file: Int32, _ events: UInt16) { if _native_call(72, Int(file), 3) & 0o4000 == 0 { _ = _waitFile(file, events) } }
@discardableResult public func lseek(_ file: Int32, _ to: off_t, _ from: Int32) -> off_t { return off_t(done(_native_seek(file, Int(to), from))) }
@discardableResult public func ftruncate(_ file: Int32, _ size: off_t) -> Int32 { return done(_native_truncate(file, Int(size))) }
@discardableResult public func fsync(_ file: Int32) -> Int32 { return done(_native_sync(file)) }
@discardableResult public func fcntl(_ file: Int32, _ what: Int32) -> Int32 { return what == F_FULLFSYNC ? fsync(file) : Int32(done(_native_call(72, Int(file), Int(what)))) }
@discardableResult public func fcntl(_ file: Int32, _ what: Int32, _ value: Int32) -> Int32 {
    if what == F_FULLFSYNC { return fsync(file) }
    // No process here gets a SIGPIPE.
    return what == F_SETNOSIGPIPE ? 0 : Int32(done(_native_call(72, Int(file), Int(what), Int(value))))
}
public func dup(_ file: Int32) -> Int32 { return Int32(done(_native_call(32, Int(file)))) }
@discardableResult public func dup2(_ from: Int32, _ to: Int32) -> Int32 { return Int32(done(_native_call(33, Int(from), Int(to)))) }
public func pipe(_ ends: UnsafeMutablePointer<Int32>!) -> Int32 { return Int32(done(_native_call(22, Int(bitPattern: ends)))) }
public func isatty(_ file: Int32) -> Int32 { return _native_stat(file).first.map { mode_t($0) & S_IFMT == S_IFCHR } == true ? 1 : 0 }
@discardableResult public func flock(_ file: Int32, _ how: Int32) -> Int32 {
    var next = _now(0)
    while true {
        let r = _native_call(73, Int(file), Int(how | LOCK_NB))
        // Who has it may be another stack of ours: this one asks again a little later.
        if r != -35 || how & LOCK_NB != 0 { return Int32(done(r)) }
        next += 2_000_000
        _rest(until: next)
    }
}

@discardableResult public func unlink(_ path: UnsafePointer<CChar>) -> Int32 { return done(_native_unlink(String(cString: path))) }
@discardableResult public func rename(_ from: UnsafePointer<CChar>, _ to: UnsafePointer<CChar>) -> Int32 { return done(_native_rename(String(cString: from), String(cString: to))) }
/// Renames only where nothing stands yet, or both at once.
@discardableResult public func renamex_np(_ from: UnsafePointer<CChar>, _ to: UnsafePointer<CChar>, _ flags: UInt32) -> Int32 {
    return Int32(done(_native_call(316, -100, Int(bitPattern: from), -100, Int(bitPattern: to), flags == UInt32(RENAME_EXCL) ? 1 : flags == UInt32(RENAME_SWAP) ? 2 : 0)))
}
@discardableResult public func mkdir(_ path: UnsafePointer<CChar>, _ mode: mode_t) -> Int32 { return done(_native_mkdir(String(cString: path), Int32(mode))) }
@discardableResult public func rmdir(_ path: UnsafePointer<CChar>) -> Int32 { return done(_native_rmdir(String(cString: path))) }
@discardableResult public func remove(_ path: UnsafePointer<CChar>) -> Int32 { let r = _native_unlink(String(cString: path)); return done(r == -EISDIR ? _native_rmdir(String(cString: path)) : r) }
@discardableResult public func symlink(_ says: UnsafePointer<CChar>, _ at: UnsafePointer<CChar>) -> Int32 { return done(_native_symlink(String(cString: says), String(cString: at))) }
@discardableResult public func link(_ from: UnsafePointer<CChar>, _ to: UnsafePointer<CChar>) -> Int32 { return done(_native_link(String(cString: from), String(cString: to))) }
@discardableResult public func chmod(_ path: UnsafePointer<CChar>, _ mode: mode_t) -> Int32 { return done(_native_chmod(String(cString: path), Int32(mode))) }
public func access(_ path: UnsafePointer<CChar>, _ what: Int32) -> Int32 { return done(_native_access(String(cString: path), what)) }
@discardableResult public func chdir(_ path: UnsafePointer<CChar>) -> Int32 { return done(_native_chdir(String(cString: path))) }
public func getcwd(_ to: UnsafeMutablePointer<CChar>!, _ room: Int) -> UnsafeMutablePointer<CChar>! {
    let path = _native_cwd()
    guard let to else { return strdup(path) }
    guard path.utf8.count < room else { errno = ERANGE; return nil }
    return strcpy(to, path)
}
public func realpath(_ path: UnsafePointer<CChar>, _ to: UnsafeMutablePointer<CChar>!) -> UnsafeMutablePointer<CChar>! {
    let file = _native_open(String(cString: path), 0o12000000, 0)
    guard file >= 0 else { errno = -file; return nil }
    defer { _ = _native_close(file) }
    guard let whole = _native_readlink("/proc/self/fd/\(file)") else { errno = _native_error(); return nil }
    return to == nil ? strdup(whole) : strcpy(to, whole)
}
@discardableResult public func umask(_ mode: mode_t) -> mode_t { return mode_t(_native_call(95, Int(mode))) }

public struct stat: Sendable {
    public var st_dev: dev_t = 0, st_mode: mode_t = 0, st_nlink: UInt16 = 0, st_ino: ino_t = 0, st_uid: uid_t = 0, st_gid: gid_t = 0, st_rdev: dev_t = 0
    public var st_atimespec = timespec(), st_mtimespec = timespec(), st_ctimespec = timespec(), st_birthtimespec = timespec()
    public var st_size: off_t = 0, st_blocks: Int64 = 0, st_blksize: Int32 = 0, st_flags: UInt32 = 0
    public init() {}
    init(_ s: [Int]) {
        (st_mode, st_size, st_ino, st_dev, st_nlink, st_uid, st_gid, st_blocks, st_blksize) = (mode_t(s[0]), off_t(s[1]), ino_t(s[2]), dev_t(truncatingIfNeeded: s[3]), UInt16(truncatingIfNeeded: s[4]), uid_t(s[5]), gid_t(s[6]), Int64(s[7]), 4096)
        func time(_ i: Int) -> timespec { return timespec(tv_sec: s[i], tv_nsec: s[i + 1]) }
        (st_atimespec, st_mtimespec, st_ctimespec, st_birthtimespec) = (time(8), time(10), time(12), time(14))
    }
}
private func fill(_ out: UnsafeMutablePointer<stat>!, _ s: [Int]) -> Int32 { if s.isEmpty { errno = _native_error(); return -1 }; out.pointee = stat(s); return 0 }
public func stat(_ path: UnsafePointer<CChar>, _ out: UnsafeMutablePointer<stat>!) -> Int32 { return fill(out, _native_stat(String(cString: path), true)) }
public func lstat(_ path: UnsafePointer<CChar>, _ out: UnsafeMutablePointer<stat>!) -> Int32 { return fill(out, _native_stat(String(cString: path), false)) }
public func fstat(_ file: Int32, _ out: UnsafeMutablePointer<stat>!) -> Int32 { return fill(out, _native_stat(file)) }

// MARK: The process

public func getpid() -> pid_t { return _native_pid() }
public func getppid() -> pid_t { return Int32(_native_call(110)) }
public func getuid() -> uid_t { return uid_t(_native_user()) }
public func geteuid() -> uid_t { return uid_t(_native_call(107)) }
public func getgid() -> gid_t { return gid_t(_native_call(104)) }
public func exit(_ code: Int32) -> Never { _native_exit(code) }
public func _exit(_ code: Int32) -> Never { _native_exit(code) }
public func abort() -> Never { fatalError("abort() called") }

/// What the program was given, and what it changed since.
private var changes: [String: String?] = [:]
private var kept: [String: UnsafeMutablePointer<CChar>] = [:]
public func _environment() -> [String: String] {
    var all: [String: String] = [:]
    for one in _native_environment() { if let i = one.firstIndex(of: "=") { all[String(one[..<i])] = String(one[one.index(after: i)...]) } }
    for (name, value) in changes { all[name] = value }
    return all
}
/// Its text is good until the variable is set again.
public func getenv(_ name: UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>! {
    let name = String(cString: name)
    guard let value = _environment()[name] else { return nil }
    if let old = kept[name], String(cString: old) == value { return old }
    let text = strdup(value)
    kept[name] = text
    return text
}
@discardableResult public func setenv(_ name: UnsafePointer<CChar>, _ value: UnsafePointer<CChar>, _ over: Int32) -> Int32 {
    let name = String(cString: name)
    if over == 0, _environment()[name] != nil { return 0 }
    changes[name] = .some(String(cString: value))
    return 0
}
@discardableResult public func unsetenv(_ name: UnsafePointer<CChar>) -> Int32 { changes[String(cString: name)] = .some(nil); return 0 }

public let SIGHUP: Int32 = 1, SIGINT: Int32 = 2, SIGQUIT: Int32 = 3, SIGILL: Int32 = 4, SIGTRAP: Int32 = 5, SIGABRT: Int32 = 6, SIGFPE: Int32 = 8, SIGKILL: Int32 = 9, SIGBUS: Int32 = 10, SIGSEGV: Int32 = 11, SIGPIPE: Int32 = 13, SIGALRM: Int32 = 14, SIGTERM: Int32 = 15
public let SIGSTOP: Int32 = 17, SIGCONT: Int32 = 19, SIGCHLD: Int32 = 20, SIGWINCH: Int32 = 28, SIGUSR1: Int32 = 30, SIGUSR2: Int32 = 31
/// The kernel's number for a signal of Apple's
private func own(_ signal: Int32) -> Int { return [10: 7, 17: 19, 18: 20, 19: 18, 20: 17, 30: 10, 31: 12][Int(signal)] ?? Int(signal) }
@discardableResult public func kill(_ process: pid_t, _ signal: Int32) -> Int32 { return Int32(done(_native_call(62, Int(process), own(signal)))) }
@discardableResult public func raise(_ signal: Int32) -> Int32 { return kill(getpid(), signal) }
public typealias sig_t = @convention(c) (Int32) -> Void
public let SIG_DFL: sig_t? = nil, SIG_IGN: sig_t = { _ in }
/// A SIGPIPE never comes, whoever asks; what is to be told of other signals isn't yet.
@discardableResult public func signal(_ signal: Int32, _ handler: sig_t?) -> sig_t? { if signal != SIGPIPE, handler != nil { unready("signal(\(signal), …)") }; return nil }

public struct utsname {
    public var sysname = _none, nodename = _none, release = _none, version = _none, machine = _none
    public init() {}
}
@discardableResult public func uname(_ out: UnsafeMutablePointer<utsname>!) -> Int32 {
    let at = UnsafeMutableRawPointer(out!)
    memset(at, 0, 1280)
    for (i, text) in ["Darwin", "iPhone", "27.2.0", "Darwin Kernel Version 27.2.0", "arm64"].enumerated() { strcpy((at + i * 256).assumingMemoryBound(to: CChar.self), text) }
    return 0
}
public let _SC_PAGESIZE: Int32 = 29, _SC_PAGE_SIZE: Int32 = 29, _SC_NPROCESSORS_ONLN: Int32 = 58, _SC_NPROCESSORS_CONF: Int32 = 57, _SC_OPEN_MAX: Int32 = 5
public func sysconf(_ what: Int32) -> Int { switch what { case _SC_PAGESIZE: return 16384; case _SC_NPROCESSORS_ONLN, _SC_NPROCESSORS_CONF: return 6; case _SC_OPEN_MAX: return 256; default: return done(-Int(EINVAL)) } }
public func getpagesize() -> Int32 { return 16384 }

public struct rusage: Sendable { public var ru_utime = timeval(), ru_stime = timeval(), ru_maxrss = 0, ru_minflt = 0, ru_majflt = 0, ru_nvcsw = 0, ru_nivcsw = 0; public init() {} }
public let RUSAGE_SELF: Int32 = 0, RUSAGE_CHILDREN: Int32 = -1
@discardableResult public func getrusage(_ who: Int32, _ out: UnsafeMutablePointer<rusage>!) -> Int32 {
    var words = [Int](repeating: 0, count: 18)
    let r = words.withUnsafeMutableBytes { _native_call(98, Int(who), Int(bitPattern: $0.baseAddress!)) }
    var u = rusage()
    (u.ru_utime, u.ru_stime) = (timeval(tv_sec: words[0], tv_usec: Int32(words[1])), timeval(tv_sec: words[2], tv_usec: Int32(words[3])))
    // In bytes, where the kernel has it in thousands
    (u.ru_maxrss, u.ru_minflt, u.ru_majflt, u.ru_nvcsw, u.ru_nivcsw) = (words[4] * 1024, words[8], words[9], words[16], words[17])
    out.pointee = u
    return Int32(done(r))
}
