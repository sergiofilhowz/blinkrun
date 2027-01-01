// ways: --language=6
// What a macro of Apple's makes of a variable isn't shared by anyone, and a type that says itself
// that it can be sent says so for all that it conforms to.
import Testing

extension Tag {
    @Tag static var slow: Self
    @Tag static var late: Tag
}

struct Depth {}

extension Depth {
    @TaskLocal static var now = 1
    @Twice static var two = 3  // refused: static property 'two' is not concurrency-safe because it is nonisolated global shared mutable state
    static var three = 3  // refused: static property 'three' is not concurrency-safe because it is nonisolated global shared mutable state
}

@propertyWrapper
struct Twice {
    var wrappedValue: Int
}
