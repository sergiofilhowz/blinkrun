public enum Fault: Error { case one(String), two(String, Int) }
public struct Plain { public var a = 1; public init(_ a: Int) { self.a = a } }
public protocol Sized { static func < (a: Self, b: Self) -> Bool }
