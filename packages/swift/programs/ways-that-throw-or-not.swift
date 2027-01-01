// Two of a name, one that throws and gives a value and one that gives an optional
import Foundation
protocol Base {}
protocol Strict: Base { init(x: Int) throws }
final class Mapper<N: Base> {
    init() {}
    func map(_ all: [String: Any]) -> N? { print("maybe"); return nil }
}
extension Mapper where N: Strict { func map(_ all: [String: Any]) throws -> N { print("throws"); return try N(x: 1) } }
struct Made: Strict { init(x: Int) {} }
func waysThatThrowOrNot() {
    let m = Mapper<Made>(), all: [String: Any] = [:]
    let a: Made! = m.map(all), b: Made? = m.map(all)
    print("\(a == nil) \(b == nil)")
    let c = try? m.map(all)
    print("\(type(of: c))")
    let d: Made? = try? m.map(all)
    print("\(d == nil)")
    let e = try! m.map(all)
    print("\(type(of: e))")
}
waysThatThrowOrNot()
