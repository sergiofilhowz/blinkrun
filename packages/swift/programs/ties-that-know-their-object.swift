// What is hung onto an object and knows it in turn ends with it, once
import Foundation
import ObjectiveC

final class View { var said: [Int] = []; let n: Int; init(_ n: Int) { self.n = n } }
nonisolated(unsafe) let key = malloc(1)!
final class Keeper {
    weak var view: View?
    unowned let sure: View
    let name: String
    init(_ v: View) { (view, sure, name) = (v, v, "keeper \(v.n)") }
    deinit { print(name, "ends", view == nil) }
    static func of(_ v: View) -> Keeper {
        if let k = objc_getAssociatedObject(v, key) as? Keeper { return k }
        let k = Keeper(v)
        objc_setAssociatedObject(v, key, k, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        return k
    }
}
func use(_ n: Int) { let v = View(n); Keeper.of(v).view?.said.append(n); print(v.said, Keeper.of(v) === Keeper.of(v)) }
for n in 0..<3 { use(n) }
// None of those that come later are in one place
let all = (0..<64).map { View($0) }
for v in all { _ = Keeper.of(v); v.said.append(v.n) }
print(Set(all.map(ObjectIdentifier.init)).count, all.allSatisfy { $0.said == [$0.n] && Keeper.of($0).name == "keeper \($0.n)" })
