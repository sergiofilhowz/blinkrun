// `async let` among the statements of a program: tasks as in a body, with names that are everyone's
import Foundation

enum E: Error { case one(Int) }
final class Loud: Sendable { let n: Int; init(_ n: Int) { self.n = n } }
func g(_ n: Int) async throws -> Int { await Task.yield(); if n > 1 { throw E.one(n) }; return n }
func typed(_ n: Int) async throws(E) -> Int { if n > 1 { throw .one(n) }; return n }
func both() async -> (Int, String) { (7, "seven") }
func wait(_ ms: Int) async -> Int { try? await Task.sleep(for: .milliseconds(ms)); return ms }
@MainActor func later() async -> Int { 4 }

let start = ContinuousClock.now
async let a = wait(60), b = wait(60), c = wait(60)
print(await a + b + c, ContinuousClock.now - start < .milliseconds(150))

async let good = g(1), bad = g(2)
print("between")
print((try? await bad) as Any, try await good)
async let u = typed(2)
do { print(try await u) } catch { print("caught", error) }

async let (n, s) = both()
print(await s, await n, await n)
async let x: Int? = 5
async let list: [Loud] = [Loud(1), Loud(2)]
print(await x as Any, await list.map(\.n))
async let onMain = later()
print(await onMain, await [onMain, a].max()!)

async let never = { () async -> Int in try? await Task.sleep(for: .seconds(50)); print("cancelled", Task.isCancelled); return 1 }()
await Task.yield()
print("last")
