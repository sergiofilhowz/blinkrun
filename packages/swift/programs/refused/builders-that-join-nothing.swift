// A result builder has to say how what is in a block becomes one.
@resultBuilder struct Nothing { static func buildExpression(_ e: Int) -> Int { e } } // refused: result builder must provide at least one static 'buildBlock' method
@resultBuilder
struct More { // refused: result builder must provide at least one static 'buildPartialBlock(accumulated:next:)' as accessible as result builder type 'More' (which is internal)
    static func buildPartialBlock(first: Int) -> Int { first }
    static func buildPartialBlock(accumulated: Int, next: Int, times: Int = 2) -> Int { accumulated + next * times }
}
@resultBuilder public struct Later { // refused: result builder must provide at least one static 'buildPartialBlock(first:)' as accessible as result builder type 'Later' (which is public)
    public static func buildPartialBlock(first: Int, times: Int = 2) -> Int { first }
    public static func buildPartialBlock(accumulated: Int, next: Int) -> Int { accumulated + next }
}
@resultBuilder enum Whole { static func buildBlock(_ all: Int...) -> Int { all.reduce(0, +) } }
