public protocol Path {}
public func open(_ text: String) -> String { "shape \(text)" }
public struct Dot: Path { public init() {} }
