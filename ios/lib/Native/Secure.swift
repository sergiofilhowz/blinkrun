// A connection that nobody else can read, over one that anybody can: TLS, done by the runtime.

public final class _Secure {
    public init() {}
    public func read(_ at: UnsafeMutableRawPointer, _ n: Int) -> Int { unready("TLS") }
    public func write(_ at: UnsafeRawPointer, _ n: Int) -> Int { unready("TLS") }
}
