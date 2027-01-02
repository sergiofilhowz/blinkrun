public protocol Reads<In, Out> {
    associatedtype In
    associatedtype Out
    associatedtype _Body
    typealias Body = _Body
    var body: Body { get }
}
extension Reads where Body == Never { public var body: Never { fatalError() } }
