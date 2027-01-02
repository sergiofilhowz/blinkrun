import Reading

public struct Request {}
public protocol Router<Out>: Reads where In == Request {}
public struct Whole<T>: Router {
    public typealias Out = T
    public typealias In = Request
    let of: T
    public init(_ of: T) { self.of = of }
}
extension Reads where In == Request { public typealias Body = Routing.Whole }
