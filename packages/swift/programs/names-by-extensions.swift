// A name that a protocol has for an associated type, and an extension of it for what makes one
protocol Reads<In, Out> {
    associatedtype In
    associatedtype Out
    associatedtype _Body
    typealias Body = _Body
    var body: Body { get }
}
extension Reads where Body == Never { var body: Never { fatalError() } }
struct Request { }
protocol Router<Out>: Reads where In == Request {}
struct Whole<T>: Router { typealias Out = T; typealias In = Request; let of: T; init(_ of: T) { self.of = of } }
extension Reads where In == Request { typealias Body = Whole }
struct Site: Router {
    var body: some Router<Int> { Body(3) }
    typealias In = Request
    typealias Out = Int
}
func namesByExtensions() { print(Site().body) }
namesByExtensions()
