// A literal beside a call of several `init`s, given to a function that has to hear first whether what it is given is in an `any`
import Foundation
struct Marks: OptionSet { let rawValue: Int; static let a = Marks(rawValue: 1), b = Marks(rawValue: 2) }
func coded<T: Encodable>(_ v: T, _ f: Marks) { print("\(T.self)", f.rawValue) }
func same<T: Equatable>(_ v: T, _ f: Marks = [.b], _ then: (T) -> Void = { _ in }) { print("\(T.self)", f.rawValue) }
func table<T: Encodable>(_ v: T, _ f: Set<Int>, _ g: [String: Int?]) { print("\(T.self)", f.sorted(), g.count) }
coded([Int](), [.a])
coded([[Int]](), [.a, .b])
coded([String: [Int]](), [])
coded(Array<Array<Int>>(), [.b])
same([[Int]](), [.a])
same([Int]())
same(Set<String>(), [.a]) { print($0.count) }
table([Int](), [2, 1], ["a": nil, "b": 1])
let some: any Encodable = 1
coded(some, [.a])
