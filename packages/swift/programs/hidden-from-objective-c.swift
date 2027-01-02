// A method that says `@nonobjc` has no name that others find, also where one beside it has the same.
import Foundation
class Desk: NSObject {
    @objc(put:) func put(named a: AnyObject) { print("by its name") }
    @nonobjc func put(_ n: Int) { print("a number", n) }
    @nonobjc func hidden(_ n: AnyObject) {}
    @objc func seen(_ n: AnyObject) { print("seen") }
}
func hiddenFromObjectiveC() {
    let d = Desk()
    d.put(3)
    _ = d.perform(Selector(("put:")), with: d)
    _ = d.perform(Selector(("seen:")), with: d)
    print(d.responds(to: Selector(("hidden:"))), d.responds(to: Selector(("seen:"))))
}
hiddenFromObjectiveC()
