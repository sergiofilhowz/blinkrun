import Foundation
import Native

/// A protocol under this one says what scripts see of the classes that adopt it.
@objc public protocol JSExport {}

/// A member of a class that scripts see.
struct Export {
    enum Kind: UInt8 { case method, fixed, maker, get, variable }
    let kind: Kind, name: String
    /// What calls it; of a variable what reads it, and what writes it if anybody can.
    let functions: [Function]

    /// The members of a class's own, not those of the classes above it
    static func all(of type: AnyClass) -> [Export] {
        var all: [Export] = []
        for (text, value) in _exports(type) {
            let parts = text.split(separator: " ", maxSplits: 1).map(String.init), name = parts[1]
            switch parts[0] {
            case "method":
                let method = _opener(Swift.type(of: value), "JavaScriptCore", "_method")!(value, NSNull()) as! Method
                guard let shape = method.shape else { unready("JSExport of \(name), for its parameters") }
                all.append(Export(kind: .method, name: property(name), functions: [Function(value, nil, shape.kinds) { r, c, this in try shape.call(method.of(mine(this, type)), &r, c) }]))
            case "static", "init":
                guard let function = Function.of(value) else { unready("JSExport of \(name), for its parameters") }
                all.append(Export(kind: parts[0] == "init" ? .maker : .fixed, name: property(name), functions: [function]))
            case "get", "variable":
                var functions = [Function(value, nil, []) { _, _, this in _message(try mine(this, type), name, 1)!(this!, nil, nil) }]
                if parts[0] == "variable" {
                    let shape = Shape.of(Swift.type(of: value))!
                    functions.append(Function(value, nil, shape.kinds) { r, c, this in
                        let new = try shape.first!(&r, c)
                        _ = _message(try mine(this, type), name, 2)!(this!, new, nil)
                        return nil
                    })
                }
                all.append(Export(kind: functions.count == 1 ? .get : .variable, name: name, functions: functions))
            default: unready("JSExport of \(name)")
            }
        }
        // Nobody could say which one `new` is to call.
        return all.filter { $0.kind == .maker }.count > 1 ? all.filter { $0.kind != .maker } : all
    }
    /// The object that a script calls a member on, if that has it
    private static func mine(_ this: AnyObject?, _ type: AnyClass) throws -> AnyObject {
        var at: AnyClass? = this.map { Swift.type(of: $0) }
        while let one = at, one != type { at = _native_superclass(one) }
        guard let this, at != nil else { throw Wrong(text: "self type check failed for Objective-C instance method") }
        return this
    }
    /// `addTo` for `add:to:`
    private static func property(_ selector: String) -> String {
        let parts = selector.split(separator: ":", omittingEmptySubsequences: true).map(String.init)
        return parts[0] + parts.dropFirst().map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined()
    }
}

/// A method that waits for its object.
final class Method {
    let shape: Shape?, of: (AnyObject) -> Any
    init(_ shape: Shape?, _ of: @escaping (AnyObject) -> Any) { (self.shape, self.of) = (shape, of) }
}
/// Opened with the class and the type of the function that the method is then.
func _method1<This, F>(_ f: Any, _: AnyObject) -> Any? {
    let f = f as! (This) -> F
    return Method(Shape.of(F.self)) { f($0 as! This) }
}
