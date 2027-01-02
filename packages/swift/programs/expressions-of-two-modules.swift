// A type that two modules have: the one is meant that has such an `init`, also one that a protocol
// gives it. Foundation's `Expression` is made of a closure.
import Foundation
import Tables

let t = B()
print(t.column(Expression<String>("note"), defaultValue: "text"))
print(t.column(Expression<String>("note")))
let x = Expression<String>("one")
print(t.column(x, defaultValue: "text"), type(of: x))
