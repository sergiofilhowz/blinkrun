public class Closed { public init() {}; public func name() -> String { "" } }
open class Opened {
    public init() {}
    open func name() -> String { "" }
    public func kept() {}
    open internal(set) var count: Int = 0
    open var size: Int = 0
    func hidden() {}
}
public protocol Asked { func answer() -> Int; var size: Int { get } }
