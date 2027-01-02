// ways: --language=6
// What a type of an actor has doesn't keep a promise that anybody may ask for (lines 7 to 20 measured at Apple's)
import Foundation
import UIKit

protocol Draws { func draw() }
@MainActor final class Board: Draws { func draw() {} } // refused: conformance of 'Board' to protocol 'Draws' crosses into main actor-isolated code and can cause data races
@MainActor final class Board2: @MainActor Draws { func draw() {} }
@MainActor final class Board3: Equatable { let a = 1; static func == (a: Board3, b: Board3) -> Bool { true } } // refused: conformance of 'Board3' to protocol 'Equatable' crosses into main actor-isolated code and can cause data races
@MainActor final class Board5: Identifiable { let id = 1 }
@MainActor final class Board6: Identifiable { var id = 1 } // refused: conformance of 'Board6' to protocol 'Identifiable' crosses into main actor-isolated code and can cause data races
@MainActor final class Board7: CustomStringConvertible { var description: String { "a" } } // refused: conformance of 'Board7' to protocol 'CustomStringConvertible' crosses into main actor-isolated code and can cause data races
@MainActor struct Board8: Codable { var a = 1 }
@MainActor struct Board9: Equatable { var a = Loose() }
struct Loose: Equatable { var a = 1 }
final class Seen: NSObject, UITableViewDataSource {
    func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 0 }
    func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { .init() }
}
@MainActor final class Down: NSObject, URLSessionDelegate, URLSessionTaskDelegate { func urlSession(_ s: URLSession, task: URLSessionTask, didCompleteWithError e: (any Error)?) {} } // refused: conformance of 'Down' to protocol 'URLSessionTaskDelegate' crosses into main actor-isolated code and can cause data races
@MainActor final class Down2: NSObject, URLSessionDataDelegate { nonisolated func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive d: Data) {} }
// What keeps the promise of `Equatable` isn't asked for by its name.
@MainActor final class Both {}
extension Both: Hashable { // refused: conformance of 'Both' to protocol 'Equatable' crosses into main actor-isolated code and can cause data races
    nonisolated func hash(into h: inout Hasher) {}
    static func == (a: Both, b: Both) -> Bool { true }
}
@MainActor final class Early: @preconcurrency Draws { func draw() {} }
@globalActor actor Ink { static let shared = Ink() }
@Ink final class Pen: @Ink Draws { func draw() {} }
@MainActor protocol Shows { func show(); nonisolated func tell() }
@Ink final class Two: Shows { // refused: conformance of 'Two' to protocol 'Shows' involves isolation mismatches and can cause data races
    nonisolated func tell() {}
}
extension Two { func show() {} }
@Ink final class Three: Shows { func show() {}; nonisolated func tell() {} }
protocol Waits { func wait() async; func go() async throws }
@MainActor final class Patient: Waits { func wait() {}; func go() {} }
// An actor has no way out.
actor Store: Draws { func draw() {} } // refused: conformance of 'Store' to protocol 'Draws' crosses into actor-isolated code and can cause data races
actor Shop: Draws { nonisolated func draw() {} }
actor Kiosk: Identifiable { let id = 1 }
