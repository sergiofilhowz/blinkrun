// What a failure ends: on the test's own thread, on another one, in an async test, in a helper of it, in setUp and with a throwing test
// swift: 5
// isolation: none
import Foundation
func question() async throws -> String { "the tests say it" }
