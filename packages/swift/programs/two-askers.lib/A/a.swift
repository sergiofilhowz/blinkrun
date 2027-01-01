public protocol P { associatedtype T; static func p() -> T }
extension Int: P { public struct T { public var of = "A" }; public static func p() -> T { T() } }
// Only what the function gives says what it is.
extension String: P { public static func p() -> [Int] { [1, 2] } }
public struct Kept<X: P> { public var t: X.T; public init(_ x: X) { t = X.p() } }
public func name<X: P>(_ x: X) -> String { "\(X.T.self)" }
extension Bool: P { public typealias T = Character; public static func p() -> T { "p" } }
