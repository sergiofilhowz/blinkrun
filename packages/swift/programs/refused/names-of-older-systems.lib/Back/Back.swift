// What a package has for systems that don't have it yet, as swift-perception's `Bindable`
@available(iOS, introduced: 13, obsoleted: 17, message: "Use the other one")
public struct Bound<Value> {
    public init(_ value: Value) {}
    public func old() {}
}

@available(iOS, introduced: 13, obsoleted: 18)
public struct Seen {
    public init() {}
    public func old() {}
}
