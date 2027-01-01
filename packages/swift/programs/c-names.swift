#if canImport(Darwin)
import Darwin
#endif

// Dates
var when: time_t = 1_700_000_000, parts = tm(), room = [CChar](repeating: 0, count: 200)
gmtime_r(&when, &parts)
print(parts.tm_year, parts.tm_mon, parts.tm_mday, parts.tm_hour, parts.tm_min, parts.tm_sec, parts.tm_wday, parts.tm_yday, parts.tm_isdst)
print(strftime(&room, room.count, "%Y-%m-%d %H:%M:%S %a %b %j", &parts), String(cString: room), timegm(&parts))
var read = tm()
print(strptime("2024-02-29 01:02:03", "%Y-%m-%d %T", &read).map { String(cString: $0) } ?? "nil", read.tm_yday, read.tm_wday, read.tm_mon)
print(difftime(10, 4), String(cString: asctime_r(&parts, &room)), terminator: "")
var later = tm(), noon = timegm(&parts)
setenv("TZ", "America/Sao_Paulo", 1)
tzset()
localtime_r(&noon, &later)
print(later.tm_hour, later.tm_gmtoff, String(cString: later.tm_zone), mktime(&later) == noon)

// Numbers and texts
var rest: UnsafeMutablePointer<CChar>?
let number = "0x1fz".withCString { s -> (Int, Int) in let v = strtol(s, &rest, 0); return (v, rest! - UnsafeMutablePointer(mutating: s)) }
print(number, strtod("2.5e3", nil), strtoul("777", nil, 8), atoi("42x"), strtoll("-9", nil, 10))
print(div(17, 5), ldiv(-17, 5).rem, labs(-4), ffs(40), flsl(1 << 40))
var whole = 0.0, power: Int32 = 0
print(modf(2.75, &whole), whole, frexp(12.0, &power), power, scalbn(1.5, Int32(4)), FLT_RADIX, DBL_MANT_DIG, DBL_MAX, FLT_EPSILON)
print(toupper(97), isalpha(65) != 0, isdigit(65), strcasecmp("ABC", "abc"), strncmp("abd", "abc", 2))
var line = Array("a,b;;c".utf8CString), state: UnsafeMutablePointer<CChar>?, words: [String] = []
var next = strtok_r(&line, ",;", &state)
while let word = next { words.append(String(cString: word)); next = strtok_r(nil, ",;", &state) }
print(words, strspn("aabbc", "ab"), strcspn("hello", "l"))
print(fnmatch("*.sw?ft", "a.swift", 0), fnmatch("*.c", "a.swift", 0) == FNM_NOMATCH)

// Order
var numbers: [Int32] = [5, 3, 9, 1, 7]
qsort(&numbers, numbers.count, 4) { a, b in
    let x = a!.load(as: Int32.self), y = b!.load(as: Int32.self)
    return x < y ? -1 : x > y ? 1 : 0
}
var wanted: Int32 = 7
let found = bsearch(&wanted, &numbers, numbers.count, 4) { $0!.load(as: Int32.self) - $1!.load(as: Int32.self) }
print(numbers, found != nil, found!.load(as: Int32.self))

// Files
let temporary = getenv("TMPDIR").map { String(cString: $0) } ?? "/tmp"
let path = temporary + "/c-names-\(getpid())"
let file = fopen(path, "w")!
fputs("one\ntwo\n", file)
fwrite("three\n", 1, 6, file)
putc(52, file)
print(ftell(file), fileno(file) > 2, fclose(file))
let again = fopen(path, "r+")!
while fgets(&room, 64, again) != nil { print(String(cString: room), terminator: "|") }
print(feof(again) != 0, ferror(again), fseek(again, 4, SEEK_SET), getc(again), ungetc(33, again), getc(again))
rewind(again)
var held: UnsafeMutablePointer<CChar>?, size = 0
print(getline(&held, &size, again), String(cString: held!), size > 0, terminator: " ")
free(held)
print(fclose(again), fopen(path + "/no", "r") == nil, errno == ENOTDIR, String(cString: strerror(ENOTDIR)))
var about = stat()
print(stat(path, &about), about.st_size, about.st_mode & S_IFMT == S_IFREG, String(cString: basename(&line)))
let folder = openat(AT_FDCWD, temporary, O_RDONLY | O_DIRECTORY)
let inside = openat(folder, "c-names-\(getpid())", O_RDONLY)
print(folder > 2, inside > 2, openat(folder, "none-\(getpid())", O_RDONLY), errno == ENOENT, pread(inside, &room, 3, 4), room[0], close(inside), close(folder))
print(unlink(path), unlink(path), errno)

// The system
var terminal = termios()
print(tcgetattr(0, &terminal), isatty(0), errno == ENOTTY || errno == ENODEV || errno == EOPNOTSUPP, MemoryLayout<termios>.size, TCSAFLUSH, ECHO, VMIN)
var limit = rlimit()
print(getrlimit(RLIMIT_NOFILE, &limit), limit.rlim_cur > 0, limit.rlim_max >= limit.rlim_cur)
print(umask(0o22) >= 0, umask(0o22), getpriority(PRIO_PROCESS, 0) >= 0, getpgrp() > 0, getppid() > 0)
var info = kinfo_proc(), ask = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()], bytes = MemoryLayout<kinfo_proc>.stride
print(sysctl(&ask, 4, &info, &bytes, nil, 0), bytes, info.kp_proc.p_flag & P_TRACED, info.kp_proc.p_pid == getpid(), info.kp_eproc.e_ppid == getppid())
withUnsafeBytes(of: info.kp_proc.p_comm) { print(String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) == String(cString: getprogname()).prefix(16)) }
ask[3] = 999_999
bytes = 648
print(sysctl(&ask, 4, &info, &bytes, nil, 0), bytes)
ask = [CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0]
print(sysctl(&ask, 4, &info, &bytes, nil, 0), errno)
bytes = 0
print(sysctl(&ask, 4, nil, &bytes, nil, 0), bytes > 648 * 5, bytes % 648)
var many = [kinfo_proc](repeating: kinfo_proc(), count: bytes / 648 + 50)
bytes = many.count * 648
print(sysctl(&ask, 3, &many, &bytes, nil, 0), many.prefix(bytes / 648).contains { $0.kp_proc.p_pid == getpid() })
var cores: Int32 = 0
bytes = 4
print(sysctlbyname("hw.ncpu", &cores, &bytes, nil, 0), bytes, cores > 0, sysctlbyname("no.such", nil, nil, nil, 0), errno, sysctlbyname("kern.proc.pid", nil, nil, nil, 0), errno)
bytes = 2
print(sysctlbyname("hw.ncpu", &cores, &bytes, nil, 0), errno, bytes)

// Options
var given = ["tool", "--size=3", "-v", "name"].map { (s: String) in strdup(s) } + [nil]
let long = [option(name: strdup("size"), has_arg: required_argument, flag: nil, val: 115), option()]
var said: [String] = []
while case let c = getopt_long(4, &given, "v", long, nil), c != -1 { said.append("\(UnicodeScalar(UInt32(c))!) \(optarg.map { String(cString: $0) } ?? "-")") }
print(said, optind)

// Sockets' names and places in structures
var local = sockaddr_un()
withUnsafeMutablePointer(to: &local.sun_path.0) { _ = strcpy($0, "/tmp/s") }
print(local.sun_path.1, local.sun_path.6, type(of: local.sun_path.0), MemoryLayout.size(ofValue: local.sun_path), MemoryLayout<dirent>.size, MemoryLayout<timeval>.size)
print(INADDR_LOOPBACK, UInt16(80).bigEndian == 80 << 8, String(cString: gai_strerror(EAI_NONAME)), if_nametoindex("none"))
let zone = malloc_default_zone()!, block = zone.pointee.malloc(zone, 20)!
print(String(cString: zone.pointee.zone_name), zone.pointee.size(zone, block), malloc_size(block))
zone.pointee.free(zone, block)
fputs("to stdout\n", stdout)
puts("puts")
fwrite("fwrite\n", 1, 7, stdout)
fflush(nil)
print("the end")
