// What a test that a failure ends still prints: on threads, in blocks, in parts before and after it
// swift: 5
// isolation: none
import Foundation
func question() async throws -> String { "the tests say it" }
