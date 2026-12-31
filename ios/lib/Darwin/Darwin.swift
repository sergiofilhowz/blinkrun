// What C has on Apple's systems, for who imports Darwin, or Foundation, which gives it on.

import Native

public struct FILE { let _file: Int32 }
private func stream(_ file: Int32) -> UnsafeMutablePointer<FILE>! { let p = UnsafeMutablePointer<FILE>.allocate(capacity: 1); p.initialize(to: FILE(_file: file)); return p }
public var stdin: UnsafeMutablePointer<FILE>! = stream(0)
public var stdout: UnsafeMutablePointer<FILE>! = stream(1)
public var stderr: UnsafeMutablePointer<FILE>! = stream(2)
public let EOF: Int32 = -1, _IOFBF: Int32 = 0, _IOLBF: Int32 = 1, _IONBF: Int32 = 2
@discardableResult public func setvbuf(_ stream: UnsafeMutablePointer<FILE>!, _ buffer: UnsafeMutablePointer<CChar>!, _ mode: Int32, _ size: Int) -> Int32 { return 0 }
public func setbuf(_ stream: UnsafeMutablePointer<FILE>!, _ buffer: UnsafeMutablePointer<CChar>!) {}
@discardableResult public func fflush(_ stream: UnsafeMutablePointer<FILE>!) -> Int32 { _flush(); return 0 }
@discardableResult public func fputs(_ text: String, _ stream: UnsafeMutablePointer<FILE>!) -> Int32 { _write(text, Int(stream.pointee._file)); return 1 }
@discardableResult public func puts(_ text: String) -> Int32 { _write(text + "\n", 1); return 1 }
public func exit(_ code: Int32) -> Never { _native_exit(code) }
public func getpid() -> Int32 { return _native_pid() }

public struct timespec: Sendable {
    public var tv_sec: Int, tv_nsec: Int
    public init() { (tv_sec, tv_nsec) = (0, 0) }
    public init(tv_sec: Int, tv_nsec: Int) { (self.tv_sec, self.tv_nsec) = (tv_sec, tv_nsec) }
}
