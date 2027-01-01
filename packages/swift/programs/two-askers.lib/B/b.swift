public protocol Q { associatedtype T; associatedtype U = T?; static func q() -> T }
extension Q { public static func u() -> U? { nil } }
extension Int: Q { public typealias T = Bool; public static func q() -> Bool { true } }
extension String: Q { public typealias T = Double; public static func q() -> Double { 1.5 } }
extension Bool: Q { public static func q() -> String { "q" } }
public struct Held<X: Q> { public var t: X.T; public init(_ x: X) { t = X.q() } }
public protocol R: Q where T: Equatable { func same(_ t: T) -> Bool }
extension Int: R { public func same(_ t: Bool) -> Bool { t == Self.q() } }
