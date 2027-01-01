// What Swift sees of the C library (`ios/lib/C`), which Darwin gives on. Here is only what Darwin is written with;
// what a program asks for by name is added to this module as the program is read: `Table` in packages/swift/src/cc.

import Native

/// As in C/include/stdio.h. The three that each program has lie behind `errno`, for C and for Swift: `AT_STREAMS`.
public struct __sFILE {
    public var _file: Int32
    var _buffer, _at, _end: UnsafeMutablePointer<UInt8>?, _room: Int
    var _writes, _reads, _ended, _failed, _how, _held, _own: Int32
    var _text: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?, _size: UnsafeMutablePointer<Int>?
    public var _next: UnsafeMutablePointer<__sFILE>?
}
public typealias FILE = __sFILE

@_c("fflush") public func _c_fflush(_: UnsafeMutablePointer<FILE>!) -> Int32
@_c("fputs") public func _c_fputs(_: UnsafePointer<CChar>!, _: UnsafeMutablePointer<FILE>!) -> Int32
@_c("setvbuf") public func _c_setvbuf(_: UnsafeMutablePointer<FILE>!, _: UnsafeMutablePointer<CChar>!, _: Int32, _: Int) -> Int32
