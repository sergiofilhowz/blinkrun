public class Clock1 { public init(every: Int) { print("one") }; public static func tell() {} }
public class Store<A> { public init(size: Int) { print("one", A.self) } }
public struct Tint { public static let clear = Tint(n: 1); public let n: Int; public func wide(_ x: Int) -> Int { n + x } }
public struct Shade { public let n: Int; public init(_ n: Int) { self.n = n } }
