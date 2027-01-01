import Darwin
import Foundation
let d = NSTemporaryDirectory() + "flags-\(getpid())"; mkdir(d, 0o755)
let p = d + "/a"; var s = stat()
func e(_ r: Int32) -> String { r == 0 ? "ok" : String(cString: strerror(errno)) }
let f = open(p, O_CREAT | O_RDWR, 0o644)
print(fstat(f, &s), s.st_flags, e(fchflags(f, UInt32(UF_HIDDEN | UF_NODUMP))), fstat(f, &s), s.st_flags, stat(p, &s), s.st_flags, lstat(p, &s), s.st_flags)
print(listxattr(p, nil, 0, 0), e(chflags(p, UInt32(UF_IMMUTABLE))), open(p, O_WRONLY), e(-1), open(p, O_RDONLY) > 0)
print(e(unlink(p)), e(rename(p, d + "/b")), e(truncate(p, 3)), write(f, "x", 1))
print(e(chflags(p, UInt32(UF_APPEND))), open(p, O_WRONLY), open(p, O_WRONLY | O_APPEND) > 0, e(unlink(p)))
print(e(chflags(p, 0)), stat(p, &s), s.st_flags, e(chflags(p, UInt32(SF_IMMUTABLE))), e(chflags(d + "/none", 1)), e(fchflags(99, 1)))
print(e(chflags(d, UInt32(UF_HIDDEN))), stat(d, &s), s.st_flags, e(fchflagsat(AT_FDCWD, d, 0, 0)), stat(d, &s), s.st_flags)
var ends: [Int32] = [0, 0]
let g = open(p, O_RDONLY | O_CLOFORK), h = open(p, O_RDONLY | O_CLOEXEC)
print(fcntl(g, F_GETFD), fcntl(h, F_GETFD), fcntl(h, F_SETFD, FD_CLOFORK), fcntl(h, F_GETFD), fcntl(dup(g), F_GETFD), fcntl(fcntl(h, F_DUPFD_CLOFORK, 0), F_GETFD), fcntl(h, F_SETFD, 0), fcntl(h, F_GETFD))
var v = statfs(); _ = statfs(d, &v)
print(withUnsafeBytes(of: v.f_mntfromname) { String(cString: $0.baseAddress!.assumingMemoryBound(to: CChar.self)).hasPrefix("/dev/disk") })
unlink(p); print(e(rmdir(d)))
