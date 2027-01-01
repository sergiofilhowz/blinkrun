protocol Emptiable { static var empty: Any { get }; static func make(_ n: Int) -> Any; init(); static var n: Int { get set } }
extension Optional: Emptiable { static var empty: Any { Optional<Wrapped>.none as Any }; static func make(_ n: Int) -> Any { "\(Wrapped.self) \(n)" }; init() { self = nil }; static var n: Int { get { 3 } set { print(newValue) } } }
func e<T>(_ t: T.Type) { if let k = T.self as? any Emptiable.Type { print(k.empty, k.make(3), k.init(), k.n); k.n = 5 } else { print("no", t) }
  print((T.self as? Emptiable.Type)?.empty as? T as Any) }
e(Int.self); e(Int?.self); e(String?.self)
