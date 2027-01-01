public struct Path {
    public let text: String
    public init(_ text: String) { self.text = text }
}
public func open(_ text: String) -> String { "file \(text)" }
