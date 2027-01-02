public struct Clock1 { public init(label: String) { print("two", label) }; public init(label: String, n: Int) { print("two", n) } }
public class Store<A, B> { public init(at: String) { print("two", A.self, B.self) } }
public class Tint { public let red: Int; public init(red: Int) { self.red = red }; public static let dark = Tint(red: 7) }
public final class Ink { public let name: String; public init(_ name: String) { self.name = name } }
public typealias Shade = Ink
