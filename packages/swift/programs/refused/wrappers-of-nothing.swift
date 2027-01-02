// What is refused of wrappers that would have to be made with nothing said, and of `Self` inside of other types
import Foundation
@propertyWrapper final class Flag {
    var wrappedValue = false
    init(_ names: String...) {}
}
@propertyWrapper final class Held<Value> {
    var held: Value?
    var wrappedValue: Value { held! }
    init() {}
}
@propertyWrapper final class Told<Value> {
    var held: Value?
    var wrappedValue: Value { held! }
    init(name: String = "a") {}
}
protocol Empty { static var empty: Self { get } }
extension Int: Empty { static var empty: Int { 0 } }
@propertyWrapper struct Field<Value> {
    var wrappedValue: Value
    private init(told: Value) { wrappedValue = told }
}
extension Field where Value: Empty { init() { self.init(told: .empty) } }
@propertyWrapper struct More<Value> {
    var wrappedValue: Value
    private init(told: Value) { wrappedValue = told }
}
extension More where Value == Int { init(help: String = "") { self.init(told: 0) } }

struct FlagInStruct { @Flag var a: Bool }
struct CalledInStruct { @Flag() var a: Bool }
struct HeldInStruct { @Held var a: Int }
struct ToldInStruct { @Told var a: Int }
struct FieldInStruct { @Field var a: Int }
struct MoreInStruct { @More var a: Int }
class FlagInClass { @Flag var a: Bool } // refused
class CalledInClass { @Flag() var a: Bool }
class HeldInClass { @Held var a: Int }
class ToldInClass { @Told var a: Int }
class FieldInClass { @Field var a: Int } // refused
class MoreInClass { @More var a: Int } // refused
protocol Made { init() }
struct FlagAsMade: Made { @Flag var a: Bool } // refused
struct ToldAsMade: Made { @Told var a: Int }
struct FieldAsMade: Made { @Field var a: Int } // refused
struct MoreAsMade: Made { @More var a: Int } // refused

func wrappersOfNothing() {
    _ = FlagInStruct() // refused
    _ = CalledInStruct()
    _ = HeldInStruct()
    _ = ToldInStruct()
    _ = FieldInStruct() // refused
    _ = MoreInStruct() // refused
    _ = FlagInClass() // refused
    _ = CalledInClass()
    _ = HeldInClass()
    _ = ToldInClass()
    _ = FieldInClass() // refused
    _ = MoreInClass() // refused
}
class Shape {
    func twin() -> Self { self }
    func maybe() -> Self? { self }
    func both() -> (Self, Int) { (self, 1) } // refused
    func all() -> [Self] { [self] } // refused
    var one: Self { self }
    var some: [Self] { [self] } // refused
    func take(_ x: Self) {} // refused
    func give() -> () -> Self { { self } } // refused
}
