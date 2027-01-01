// ways: --language=6 --warnings
// What is promised to everybody: global variables, `Sendable`, and members that stand for others.
import Foundation

final class Box { var n = 0 }

final class Steady: Sendable { let n = 1 }

@globalActor actor Second { static let shared = Second() }

var count = 0 // refused: var 'count' is not concurrency-safe because it is nonisolated global shared mutable state
let box = Box() // refused: let 'box' is not concurrency-safe because non-'Sendable' type 'Box' may have shared mutable state
let steady = Steady()
@MainActor var onMain = 0
nonisolated(unsafe) var loose = 0

enum Settings {
    static var volume = 3 // refused: static property 'volume' is not concurrency-safe because it is nonisolated global shared mutable state
    static let boxes = (1, Box()) // refused: static property 'boxes' is not concurrency-safe because non-'Sendable' type '(Int, Box)' may have shared mutable state
    static let limit = 10
    static var twice: Int { return limit * 2 }
}

struct Card: Sendable {
    let box: Box // refused: stored property 'box' of 'Sendable'-conforming struct 'Card' has non-Sendable type 'Box'
    var pair: (Int, Box) // refused: stored property 'pair' of 'Sendable'-conforming struct 'Card' contains non-Sendable type 'Box'
    var name: String
}

enum Message: Sendable {
    case open(Box) // refused: associated value 'open' of 'Sendable'-conforming enum 'Message' has non-Sendable type 'Box'
    case close(Int)
}

class Loud: Sendable {} // refused: non-final class 'Loud' cannot conform to the 'Sendable' protocol

final class Counter: Sendable {
    var n = 0 // refused: stored property 'n' of 'Sendable'-conforming class 'Counter' is mutable
    @MainActor var shown = 0
    let start = 0
}

final class Sub: Base, Sendable {} // refused: class 'Sub' cannot conform to the 'Sendable' protocol

class Base {}

struct Failure: Error {
    let box: Box // refused: stored property 'box' of 'Sendable'-conforming struct 'Failure' has non-Sendable type 'Box'
}

class Trusted: @unchecked Sendable { var n = 0 }

class Under: Trusted {} // refused: class 'Under' must restate inherited '@unchecked Sendable' conformance

class Plain {
    nonisolated func run() {}
    func wait() async {}
}

class Shown: Plain {
    @MainActor override func run() {} // refused: main actor-isolated instance method 'run()' has different actor isolation from nonisolated overridden declaration
    @MainActor override func wait() async {}
}

@MainActor class Top {}

@Second class Lower: Top {} // refused: global actor 'Second'-isolated class 'Lower' has different actor isolation from main actor-isolated superclass 'Top'

protocol Finding: Sendable {}
protocol Sending {}
typealias Serving = Finding & Sending

final class Server: Serving {
    var n = 0 // refused: stored property 'n' of 'Sendable'-conforming class 'Server' is mutable
}
