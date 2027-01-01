// What C has on Apple's systems, for who imports Darwin, or Foundation, which gives it on.

import Native
@_exported import __C

private func stream(_ i: Int) -> UnsafeMutablePointer<FILE>! { return (UnsafeMutableRawPointer(__error()!) + 16352).assumingMemoryBound(to: FILE.self) + i }
public var stdin: UnsafeMutablePointer<FILE>! = stream(0)
public var stdout: UnsafeMutablePointer<FILE>! = stream(1)
public var stderr: UnsafeMutablePointer<FILE>! = stream(2)
/// What goes to these goes the way of `print`. Other files are the C library's, which isn't read before there is one.
private func isOurs(_ file: UnsafeMutablePointer<FILE>!) -> Bool { return file == stream(1) || file == stream(2) }
public let EOF: Int32 = -1, _IOFBF: Int32 = 0, _IOLBF: Int32 = 1, _IONBF: Int32 = 2
@discardableResult public func setvbuf(_ file: UnsafeMutablePointer<FILE>!, _ buffer: UnsafeMutablePointer<CChar>!, _ mode: Int32, _ size: Int) -> Int32 {
    return isOurs(file) ? 0 : _c_setvbuf(file, buffer, mode, size)
}
public func setbuf(_ file: UnsafeMutablePointer<FILE>!, _ buffer: UnsafeMutablePointer<CChar>!) { setvbuf(file, buffer, buffer == nil ? _IONBF : _IOFBF, 1024) }
@discardableResult public func fflush(_ file: UnsafeMutablePointer<FILE>!) -> Int32 {
    if file == nil || isOurs(file) { _flush() }
    // All that C has open hang on the first.
    return isOurs(file) || (file == nil && stream(0).pointee._next == nil) ? 0 : _c_fflush(file)
}
@discardableResult public func fputs(_ text: UnsafePointer<CChar>!, _ file: UnsafeMutablePointer<FILE>!) -> Int32 {
    return isOurs(file) ? _put(Int(file.pointee._file), text, strlen(text)) < 0 ? EOF : 1 : _c_fputs(text, file)
}
@discardableResult public func puts(_ text: UnsafePointer<CChar>!) -> Int32 {
    fputs(text, stream(1))
    return fputs("\n", stream(1))
}
