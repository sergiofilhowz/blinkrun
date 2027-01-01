@_spi(Staff) public struct Status { public var open = true; public init() {} }
public struct Door {
    public init() {}
    public func knock() -> Int { 1 }
    @_spi(Staff) public func unlock() -> Int { 2 }
}
@_spi(Staff) extension Door { public var key: Int { 3 } }
