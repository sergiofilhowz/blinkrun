func asked(_ f: Any) -> Int {
    withUnsafePointer(to: f) { $0.withMemoryRebound(to: (@Sendable (Int) -> Int).self, capacity: 1) { $0.pointee(4) } }
}
@Sendable func twice(_ x: Int) -> Int { x * 2 }
let n = 5
print(asked(twice), asked({ @Sendable (x: Int) -> Int in x + n }))
let text: Any = "hello", number: Any = 7
print(withUnsafePointer(to: text) { $0.withMemoryRebound(to: String.self, capacity: 1) { $0.pointee } })
print(withUnsafePointer(to: number) { $0.withMemoryRebound(to: Int.self, capacity: 1) { $0.pointee } })
final class One { let a = 3 }
let one: Any = One()
print(withUnsafePointer(to: one) { $0.withMemoryRebound(to: One.self, capacity: 1) { $0.pointee.a } })
