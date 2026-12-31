// The only door to the system. These functions have no body: our compiler has each of them in Kova. With `swiftc`,
// Linux.swift stands in the place of this file and has them over Glibc; Foundation/test.sh sees to it that both say the same.
//
// What can fail gives a negative number, -errno, with the numbers that Apple's systems have: from 35 on, and 11, they aren't Linux's.
// What gives something else leaves the errno for `_native_error()`.

// MARK: Files

/// `flags` are Linux's own: 0 read, 1 write, 2 both, 0o100 create, 0o200 only if new, 0o1000 empty it, 0o2000 append, 0o2000000 not for children.
public func _native_open(_ path: String, _ flags: Int32, _ mode: Int32) -> Int32
public func _native_close(_ file: Int32) -> Int32
/// How many bytes were read, 0 at the end.
public func _native_read(_ file: Int32, _ into: UnsafeMutableRawPointer, _ count: Int) -> Int
public func _native_write(_ file: Int32, _ from: UnsafeRawPointer, _ count: Int) -> Int
/// `from`: 0 the start, 1 where it is, 2 the end. Gives the new place.
public func _native_seek(_ file: Int32, _ to: Int, _ from: Int32) -> Int
public func _native_truncate(_ file: Int32, _ size: Int) -> Int32
public func _native_sync(_ file: Int32) -> Int32
/// Mode with type, size, inode, device, links, user, group, blocks of 512, then seconds and nanoseconds of: last read, last written, last changed, made.
/// Empty when it failed. `follow`: of what a link points to.
public func _native_stat(_ path: String, _ follow: Bool) -> [Int]
public func _native_stat(_ file: Int32) -> [Int]
/// `what`: 0 is there, 1 may be run, 2 written, 4 read.
public func _native_access(_ path: String, _ what: Int32) -> Int32
/// The names in a folder, without `.` and `..`, in the order the system has them.
public func _native_list(_ path: String) -> [String]
public func _native_mkdir(_ path: String, _ mode: Int32) -> Int32
public func _native_rmdir(_ path: String) -> Int32
public func _native_unlink(_ path: String) -> Int32
public func _native_rename(_ from: String, _ to: String) -> Int32
public func _native_link(_ from: String, _ to: String) -> Int32
public func _native_symlink(_ says: String, _ at: String) -> Int32
/// What a link says; nil when it isn't one.
public func _native_readlink(_ path: String) -> String?
public func _native_chmod(_ path: String, _ mode: Int32) -> Int32
/// Last read and last written, in nanoseconds since 1970.
public func _native_utimes(_ path: String, _ read: Int, _ written: Int) -> Int32
/// Bytes of the volume: all, free, free for who isn't root; then how many files it may have and how many more.
public func _native_volume(_ path: String) -> [Int]
public func _native_cwd() -> String
public func _native_chdir(_ path: String) -> Int32

/// A mark that a file carries besides what is in it (an extended attribute); nil when it has none of that name.
public func _native_mark(_ path: String, _ name: String) -> [UInt8]?
/// nil takes it away.
public func _native_set_mark(_ path: String, _ name: String, _ value: [UInt8]?) -> Int32

// MARK: The process and the clock

public func _native_error() -> Int32
public func _native_pid() -> Int32
public func _native_arguments() -> [String]
/// `NAME=value`, as it is now.
public func _native_environment() -> [String]
/// Whole path of the program. An app's own bundle is the folder it's in.
public func _native_program() -> String
/// The user's number.
public func _native_user() -> Int32
/// Nanoseconds since 1970.
public func _native_now() -> Int
/// Nanoseconds since the machine started, which never go back.
public func _native_uptime() -> Int
public func _native_exit(_ code: Int32) -> Never

/// The class that a class is made from. Only the running program knows it.
public func _native_superclass(_ type: AnyClass) -> AnyClass?

// MARK: Unicode

/// `form`: 0 NFD, 1 NFC, 2 NFKD, 3 NFKC.
public func _native_normalize(_ text: String, _ form: Int32) -> String
/// Lets go of what a comparison doesn't look at. `what`: 1 case (full folding), 2 marks, 4 width; added up.
public func _native_fold(_ text: String, _ what: Int32) -> String
/// Before (-1), the same (0) or after (1), by the rules of CLDR for a language. `ignore`: 1 case, 2 marks, 4 width; 8: digits count as numbers; 16: punctuation counts less than letters.
public func _native_collate(_ a: String, _ b: String, _ language: String, _ ignore: Int32) -> Int32
/// Where each piece ends, in UTF-16 units. `kind`: 0 words, 1 sentences, 2 places where a line may end. For words, a piece that is a word (letters, digits, kana, ideographs) comes with its end negated.
public func _native_breaks(_ text: String, _ kind: Int32) -> [Int]

// MARK: Numbers

public func _native_pow(_ x: Double, _ y: Double) -> Double
public func _native_exp(_ x: Double) -> Double
public func _native_log(_ x: Double) -> Double
public func _native_sin(_ x: Double) -> Double
public func _native_cos(_ x: Double) -> Double
public func _native_atan2(_ y: Double, _ x: Double) -> Double
