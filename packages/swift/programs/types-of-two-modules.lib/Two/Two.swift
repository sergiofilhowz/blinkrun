public struct Clock1 { public init(label: String) { print("two", label) }; public init(label: String, n: Int) { print("two", n) } }
public class Store<A, B> { public init(at: String) { print("two", A.self, B.self) } }
