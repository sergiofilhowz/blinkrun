// What an async test that a failure ends still prints
// swift: 5
// isolation: none
import Foundation
func question() async throws -> String { "the tests say it" }
