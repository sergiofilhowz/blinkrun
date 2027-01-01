// What is left open is the `P` of `any P?` and of `some P?`, and the optional is around it
protocol Named: AnyObject { var name: String { get } }
final class Dog: Named { let name = "dog" }
final class Bridge {
    weak var owner: any Named?
    var other: (any Named)? = nil
    func said() -> String { owner!.name + (other?.name ?? "-") }
}
func same(_ x: any Named?) -> any Named? { x }
func length(_ x: some Collection?) -> Int { x?.count ?? -1 }
func list(_ there: Bool) -> some Collection<Int>? {
    let all: [Int]? = there ? [1, 2] : nil
    return all
}

let dog = Dog(), bridge = Bridge()
print(bridge.owner == nil)
bridge.owner = dog
print(bridge.said(), same(nil) == nil, same(dog)?.name ?? "?")
print(length([1, 2, 3]), length("ab" as String?), list(true)?.count ?? 0, list(false) == nil)
print(type(of: bridge.owner), type(of: same(dog)))
