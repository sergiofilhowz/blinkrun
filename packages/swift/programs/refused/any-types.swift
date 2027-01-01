// What is known to be a type and no more isn't opened by who takes a `T.Type` in Swift 5, and a regex is no pattern.
func show<T>(_ t: T.Type) { print(T.self) }
func make<T>(_ t: T.Type, _ v: Any) -> T? { v as? T }
let k: Any.Type = Int.self
show(k) // refused
show(Any.self)
print(make(k, 5) as Any) // refused
switch "ab" { case #/ab/#: print(1); default: break } // refused
