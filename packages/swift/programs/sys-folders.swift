// What is in a folder, who the user is, and which interfaces there are.
import Darwin

func bytes(_ a: UnsafeMutablePointer<sockaddr>?) -> [UInt8]? { return a.map { a in Array(UnsafeRawBufferPointer(start: a, count: max(2, Int(a.pointee.sa_len)))) } }
var list: UnsafeMutablePointer<ifaddrs>?
print("interfaces", getifaddrs(&list))
var at = list, names: Set<String> = []
while let one = at?.pointee {
    at = one.ifa_next
    let name = String(cString: one.ifa_name)
    names.insert(name)
    guard name == "lo0" else { continue }
    guard let a = bytes(one.ifa_addr), a[1] != 30 || a[8] != 0xFE else { continue }
    print(name, String(one.ifa_flags, radix: 16), a)
    print("   mask", bytes(one.ifa_netmask) ?? [], "other", bytes(one.ifa_dstaddr) ?? [])
    if let d = one.ifa_data?.assumingMemoryBound(to: if_data.self).pointee { print("   data", d.ifi_type, d.ifi_addrlen, d.ifi_hdrlen, d.ifi_mtu, d.ifi_baudrate, d.ifi_ibytes > 0) }
}
freeifaddrs(list)
print(names.contains("en0"), if_nametoindex("lo0"), if_nametoindex("none"), errno)
var name = [CChar](repeating: 0, count: Int(IF_NAMESIZE))
print(if_indextoname(1, &name).map { String(cString: $0) } ?? "nil", if_indextoname(999, &name) == nil, errno)

var path = Array("/tmp/blinkrun-folder-XXXXXX".utf8CString)
print("made", mkdtemp(&path) != nil)
let folder = String(cString: path)
print("deep", mkpath_np(folder + "/a/b/c", 0o755), mkpath_np(folder + "/a/b/c", 0o755), mkpath_np(folder + "/a/b/d/", 0o755))
close(open(folder + "/file", O_CREAT | O_WRONLY, 0o644)); symlink("file", folder + "/link"); symlink("/nowhere/at/all", folder + "/é ü")
func show(_ path: String) {
    guard let d = opendir(path) else { print("no folder", errno); return }
    var all: [String] = []
    while let e = readdir(d) { all.append("\(withUnsafePointer(to: &e.pointee.d_name) { $0.withMemoryRebound(to: CChar.self, capacity: 1024) { String(cString: $0) } }) type \(e.pointee.d_type) length \(e.pointee.d_namlen) of \(e.pointee.d_reclen % 4)") }
    print("first", all.prefix(2)); print(all.sorted())
    print("file", dirfd(d) > 2, "closed", closedir(d))
}
show(folder); show(folder + "/a/b"); show(folder + "/file"); show(folder + "/none")
var room = [CChar](repeating: 46, count: 64)
let n = readlink(folder + "/link", &room, 64); print("link", n, room.prefix(6))
print("short", readlink(folder + "/link", &room, 2), "no link", readlink(folder + "/file", &room, 64), errno, "none", readlink(folder + "/none", &room, 64), errno)
// How files are opened
let f = open(folder + "/file", O_RDWR | O_APPEND | O_NONBLOCK | O_CLOEXEC)
print("flags", fcntl(f, F_GETFL), "closes", fcntl(f, F_GETFD), "then", fcntl(f, F_SETFL, 0), fcntl(f, F_GETFL))
print("again", open(folder + "/file", O_CREAT | O_EXCL | O_RDWR, 0o644), errno, "not followed", open(folder + "/link", O_RDONLY | O_NOFOLLOW), errno, "no folder", open(folder + "/file", O_RDONLY | O_DIRECTORY), errno)
var where_ = [CChar](repeating: 0, count: 1024)
print("its path", fcntl(f, F_GETPATH, &where_), String(cString: where_).hasSuffix("/file"))
var lock = flock(l_start: 0, l_len: 10, l_pid: 0, l_type: Int16(F_WRLCK), l_whence: Int16(SEEK_SET))
print("locks", fcntl(f, F_SETLK, &lock), fcntl(f, F_GETLK, &lock), lock.l_type, lock.l_len)
print("constants", O_RDONLY, O_WRONLY, O_RDWR, O_ACCMODE, O_CREAT, O_EXCL, O_TRUNC, O_APPEND, O_NONBLOCK, O_SYNC, O_NOCTTY, O_DIRECTORY, O_NOFOLLOW, O_CLOEXEC, O_EVTONLY, O_SYMLINK, O_SHLOCK, O_EXLOCK, O_DSYNC, F_DUPFD_CLOEXEC, F_FULLFSYNC, F_GETPATH, F_SETNOSIGPIPE)
close(f)
for one in ["/a/b/c", "/a/b/d", "/a/b", "/a", ""] { if one == "" { unlink(folder + "/file"); unlink(folder + "/link"); unlink(folder + "/é ü") }; print("gone", rmdir(folder + one)) }
// The user
let me = getpwuid(getuid())!.pointee
print(me.pw_uid == getuid(), me.pw_gid == getgid(), strlen(me.pw_name) > 0, String(cString: me.pw_dir).hasPrefix("/"))
print(getpwnam(me.pw_name)?.pointee.pw_uid == getuid(), getpwnam("nobody-at-all") == nil)
let root = getpwuid(0)!.pointee
print(String(cString: root.pw_name), root.pw_uid, root.pw_gid, String(cString: root.pw_gecos), String(cString: root.pw_dir), String(cString: root.pw_shell))
var entry = passwd(), text = [CChar](repeating: 0, count: 4096), found: UnsafeMutablePointer<passwd>?
print(getpwuid_r(0, &entry, &text, 4096, &found), found != nil, String(cString: entry.pw_name), getpwnam_r("nobody-at-all", &entry, &text, 4096, &found), found == nil, getpwuid_r(0, &entry, &text, 3, &found), found == nil)
// How much there is to read
var two: [Int32] = [0, 0], waiting: Int32 = -1
pipe(&two); write(two[1], "hello", 5)
print("ioctl", ioctl(two[0], 0x4004667F, &waiting), waiting)
var on: Int32 = 1
print("no waiting", ioctl(two[0], 0x8004667E, &on), fcntl(two[0], F_GETFL))
