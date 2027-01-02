public class Base {
    private func begins() { print("base begins") }
    fileprivate var name: String { "base" }
    public init() {}
    public func goes() { begins(); print(name) }
}
