// What went wrong with the last call, with the numbers and the words of Apple's systems.

import Native

@_native("rt.errno_at") private func errorAt() -> Int
/// C has the same.
public func __error() -> UnsafeMutablePointer<Int32>! { return UnsafeMutablePointer(bitPattern: errorAt()) }
public var errno: Int32 {
    get { return __error().pointee }
    set { __error().pointee = newValue }
}

public let EPERM: Int32 = 1, ENOENT: Int32 = 2, ESRCH: Int32 = 3, EINTR: Int32 = 4, EIO: Int32 = 5, ENXIO: Int32 = 6, E2BIG: Int32 = 7, ENOEXEC: Int32 = 8
public let EBADF: Int32 = 9, ECHILD: Int32 = 10, EDEADLK: Int32 = 11, ENOMEM: Int32 = 12, EACCES: Int32 = 13, EFAULT: Int32 = 14, ENOTBLK: Int32 = 15, EBUSY: Int32 = 16
public let EEXIST: Int32 = 17, EXDEV: Int32 = 18, ENODEV: Int32 = 19, ENOTDIR: Int32 = 20, EISDIR: Int32 = 21, EINVAL: Int32 = 22, ENFILE: Int32 = 23, EMFILE: Int32 = 24
public let ENOTTY: Int32 = 25, ETXTBSY: Int32 = 26, EFBIG: Int32 = 27, ENOSPC: Int32 = 28, ESPIPE: Int32 = 29, EROFS: Int32 = 30, EMLINK: Int32 = 31, EPIPE: Int32 = 32
public let EDOM: Int32 = 33, ERANGE: Int32 = 34, EAGAIN: Int32 = 35, EINPROGRESS: Int32 = 36, EALREADY: Int32 = 37, ENOTSOCK: Int32 = 38, EDESTADDRREQ: Int32 = 39
public let EMSGSIZE: Int32 = 40, EPROTOTYPE: Int32 = 41, ENOPROTOOPT: Int32 = 42, EPROTONOSUPPORT: Int32 = 43, ESOCKTNOSUPPORT: Int32 = 44, ENOTSUP: Int32 = 45
public let EPFNOSUPPORT: Int32 = 46, EAFNOSUPPORT: Int32 = 47, EADDRINUSE: Int32 = 48, EADDRNOTAVAIL: Int32 = 49, ENETDOWN: Int32 = 50, ENETUNREACH: Int32 = 51
public let ENETRESET: Int32 = 52, ECONNABORTED: Int32 = 53, ECONNRESET: Int32 = 54, ENOBUFS: Int32 = 55, EISCONN: Int32 = 56, ENOTCONN: Int32 = 57, ESHUTDOWN: Int32 = 58
public let ETOOMANYREFS: Int32 = 59, ETIMEDOUT: Int32 = 60, ECONNREFUSED: Int32 = 61, ELOOP: Int32 = 62, ENAMETOOLONG: Int32 = 63, EHOSTDOWN: Int32 = 64
public let EHOSTUNREACH: Int32 = 65, ENOTEMPTY: Int32 = 66, EPROCLIM: Int32 = 67, EUSERS: Int32 = 68, EDQUOT: Int32 = 69, ESTALE: Int32 = 70, EREMOTE: Int32 = 71
public let EBADRPC: Int32 = 72, ERPCMISMATCH: Int32 = 73, EPROGUNAVAIL: Int32 = 74, EPROGMISMATCH: Int32 = 75, EPROCUNAVAIL: Int32 = 76, ENOLCK: Int32 = 77
public let ENOSYS: Int32 = 78, EFTYPE: Int32 = 79, EAUTH: Int32 = 80, ENEEDAUTH: Int32 = 81, EPWROFF: Int32 = 82, EDEVERR: Int32 = 83, EOVERFLOW: Int32 = 84
public let EBADEXEC: Int32 = 85, EBADARCH: Int32 = 86, ESHLIBVERS: Int32 = 87, EBADMACHO: Int32 = 88, ECANCELED: Int32 = 89, EIDRM: Int32 = 90, ENOMSG: Int32 = 91
public let EILSEQ: Int32 = 92, ENOATTR: Int32 = 93, EBADMSG: Int32 = 94, EMULTIHOP: Int32 = 95, ENODATA: Int32 = 96, ENOLINK: Int32 = 97, ENOSR: Int32 = 98
public let ENOSTR: Int32 = 99, EPROTO: Int32 = 100, ETIME: Int32 = 101, EOPNOTSUPP: Int32 = 102, ENOPOLICY: Int32 = 103, ENOTRECOVERABLE: Int32 = 104
public let EOWNERDEAD: Int32 = 105, EQFULL: Int32 = 106, ENOTCAPABLE: Int32 = 107
public let EWOULDBLOCK: Int32 = 35, ELAST: Int32 = 107

/// What a call of Native's gives, as C has it: -1, and why in `errno`.
func done(_ r: Int) -> Int { if r < 0 { errno = Int32(-r); return -1 }; return r }
func done(_ r: Int32) -> Int32 { return Int32(done(Int(r))) }

private var words: UnsafeMutablePointer<CChar>?
/// Its text is good until it is asked again.
public func strerror(_ code: Int32) -> UnsafeMutablePointer<CChar>! {
    free(words)
    words = strdup(posixText(Int(code)) ?? "Unknown error: \(code)")
    return words
}
private var signalWords: UnsafeMutablePointer<CChar>?
/// "Segmentation fault: 11"; its text is good until it is asked again.
public func strsignal(_ n: Int32) -> UnsafeMutablePointer<CChar>! {
    free(signalWords)
    signalWords = strdup("\(signalText(Int(n)) ?? "Unknown signal"): \(n)")
    return signalWords
}
public func signalText(_ n: Int) -> String? {
    let all = ["Hangup", "Interrupt", "Quit", "Illegal instruction", "Trace/BPT trap", "Abort trap", "EMT trap", "Floating point exception", "Killed", "Bus error", "Segmentation fault", "Bad system call", "Broken pipe", "Alarm clock", "Terminated", "Urgent I/O condition", "Suspended (signal)", "Suspended", "Continued", "Child exited", "Stopped (tty input)", "Stopped (tty output)", "I/O possible", "Cputime limit exceeded", "Filesize limit exceeded", "Virtual timer expired", "Profiling timer expired", "Window size changes", "Information request", "User defined signal 1", "User defined signal 2"]
    return 1...all.count ~= n ? all[n - 1] : nil
}
public func perror(_ text: UnsafePointer<CChar>!) {
    let why = posixText(Int(errno)) ?? "Unknown error: \(errno)"
    if let text, text.pointee != 0 { fputs(text, stderr); fputs(": ", stderr) }
    fputs(why + "\n", stderr)
}
public func posixText(_ code: Int) -> String? {
    let all = posixTexts.split(separator: "\n")
    return code >= 0 && code < all.count ? String(all[code]) : nil
}
/// One line for each number from 0
private let posixTexts = """
    Undefined error: 0
    Operation not permitted
    No such file or directory
    No such process
    Interrupted system call
    Input/output error
    Device not configured
    Argument list too long
    Exec format error
    Bad file descriptor
    No child processes
    Resource deadlock avoided
    Cannot allocate memory
    Permission denied
    Bad address
    Block device required
    Resource busy
    File exists
    Cross-device link
    Operation not supported by device
    Not a directory
    Is a directory
    Invalid argument
    Too many open files in system
    Too many open files
    Inappropriate ioctl for device
    Text file busy
    File too large
    No space left on device
    Illegal seek
    Read-only file system
    Too many links
    Broken pipe
    Numerical argument out of domain
    Result too large
    Resource temporarily unavailable
    Operation now in progress
    Operation already in progress
    Socket operation on non-socket
    Destination address required
    Message too long
    Protocol wrong type for socket
    Protocol not available
    Protocol not supported
    Socket type not supported
    Operation not supported
    Protocol family not supported
    Address family not supported by protocol family
    Address already in use
    Can't assign requested address
    Network is down
    Network is unreachable
    Network dropped connection on reset
    Software caused connection abort
    Connection reset by peer
    No buffer space available
    Socket is already connected
    Socket is not connected
    Can't send after socket shutdown
    Too many references: can't splice
    Operation timed out
    Connection refused
    Too many levels of symbolic links
    File name too long
    Host is down
    No route to host
    Directory not empty
    Too many processes
    Too many users
    Disc quota exceeded
    Stale NFS file handle
    Too many levels of remote in path
    RPC struct is bad
    RPC version wrong
    RPC prog. not avail
    Program version wrong
    Bad procedure for program
    No locks available
    Function not implemented
    Inappropriate file type or format
    Authentication error
    Need authenticator
    Device power is off
    Device error
    Value too large to be stored in data type
    Bad executable (or shared library)
    Bad CPU type in executable
    Shared library version mismatch
    Malformed Mach-o file
    Operation canceled
    Identifier removed
    No message of desired type
    Illegal byte sequence
    Attribute not found
    Bad message
    EMULTIHOP (Reserved)
    No message available on STREAM
    ENOLINK (Reserved)
    No STREAM resources
    Not a STREAM
    Protocol error
    STREAM ioctl timeout
    Operation not supported on socket
    Policy not found
    State not recoverable
    Previous owner died
    Interface output queue is full
    Capabilities insufficient
    """

/// C's `Boolean`, of a byte
@frozen public struct DarwinBoolean: ExpressibleByBooleanLiteral, CustomStringConvertible, CustomReflectable, Equatable, Sendable {
    private var byte: UInt8
    public init(_ value: Bool) { byte = value ? 1 : 0 }
    public init(booleanLiteral value: Bool) { self.init(value) }
    public var boolValue: Bool { return byte != 0 }
    public var description: String { return boolValue.description }
    public var customMirror: Mirror { return Mirror(reflecting: boolValue) }
}
