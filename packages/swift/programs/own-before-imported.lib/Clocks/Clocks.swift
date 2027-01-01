public enum Clocks {}
extension Clocks { public struct Timer { public init() {} } }
extension Optional {
    @available(*, unavailable) public func twice() -> Int { 1 }
    @available(iOS, obsoleted: 14.0, message: "There is another one.")
    public var publisher: String { "Clocks" }
}
