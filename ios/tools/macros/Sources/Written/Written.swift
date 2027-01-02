/// What it is given, twice
@freestanding(expression) public macro twice<T: Numeric>(_ value: T) -> T = #externalMacro(module: "WrittenMacros", type: "Twice")
/// Writes `#twice(…)`, another macro
@freestanding(expression) public macro again<T: Numeric>(_ value: T) -> T = #externalMacro(module: "WrittenMacros", type: "Again")
/// Writes whole numbers, and is a Double
@freestanding(expression) public macro half(_ value: Int) -> Double = #externalMacro(module: "WrittenMacros", type: "Half")
/// The line that it is in
@freestanding(expression) public macro lineHere() -> Int = #externalMacro(module: "PlacedMacros", type: "Line")
/// What became of something that it may not do
@freestanding(expression) public macro tries(_ what: String) -> String = #externalMacro(module: "WrittenMacros", type: "Tries")
/// Types by their names
@freestanding(declaration, names: arbitrary) public macro empties(_ names: String...) = #externalMacro(module: "WrittenMacros", type: "Empties")

@attached(member, names: named(typeName)) public macro Named() = #externalMacro(module: "WrittenMacros", type: "Named")
public protocol Titled { static var title: String { get } }
@attached(extension, conformances: Titled, names: named(title)) public macro Title() = #externalMacro(module: "WrittenMacros", type: "Title")
/// A function beside this one that does it twice
@attached(peer, names: suffixed(Twice)) public macro Doubled() = #externalMacro(module: "WrittenMacros", type: "Doubled")
/// A variable that is never below nothing
@attached(accessor) @attached(peer, names: prefixed(_)) public macro Floor() = #externalMacro(module: "WrittenMacros", type: "Floor")
/// Keeps the value in a variable beside it, as what observes does, and says more of it in `$x`
@attached(accessor, names: named(init), named(get), named(set)) @attached(peer, names: prefixed(_), prefixed(`$`)) public macro Seen() = #externalMacro(module: "WrittenMacros", type: "Seen")
/// Says something to other macros, and writes nothing
@attached(accessor, names: named(willSet)) public macro Silent() = #externalMacro(module: "WrittenMacros", type: "Silent")
@attached(memberAttribute) public macro AllFloor() = #externalMacro(module: "WrittenMacros", type: "AllFloor")
