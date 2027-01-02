import Foundation
var log: [String] = []
/// So long, and then until there is as much in the log as is to come: how fast the machine is doesn't count.
func turn(_ s: Double = 0.02, to count: Int) { RunLoop.main.run(until: Date(timeIntervalSinceNow: s)); let end = Date(timeIntervalSinceNow: 5); while log.count < count, Date() < end { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.005)) } }
func show(_ n: String) { print(n, log.joined(separator: " ")); log = [] }
Task { @MainActor in log.append("t1") }
DispatchQueue.main.async { log.append("d1") }
Task { @MainActor in log.append("t2"); await Task.yield(); log.append("t2b"); await Task.yield(); log.append("t2c") }
DispatchQueue.main.async { log.append("d2"); DispatchQueue.main.async { log.append("d2b") } }
RunLoop.main.perform { log.append("p") }
log.append("here"); turn(to: 9); show("order")
Task { @MainActor in log.append("task") }
Thread.sleep(forTimeInterval: 0.03); log.append("slept")
let sem = DispatchSemaphore(value: 0); DispatchQueue.global().async { usleep(20_000); sem.signal() }; sem.wait(); log.append("waited"); show("blocked"); turn(to: 1); show("then")
var done = false
Task { @MainActor in
    log.append("a"); Thread.sleep(forTimeInterval: 0.02); log.append("b")
    DispatchQueue.main.async { log.append("main block") }; Task { log.append("inner") }
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02)); log.append("nested over"); await Task.yield(); log.append("c"); done = true }
DispatchQueue.main.async { log.append("x") }
while !done { RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 1)) }; show("nested")
Timer.scheduledTimer(withTimeInterval: 0, repeats: false) { _ in log.append("timer"); Task { @MainActor in log.append("from timer") }; RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01)); log.append("timer over") }
turn(0.04, to: 3); show("timer")
DispatchQueue.main.async { log.append("o"); Task { @MainActor in log.append("in o") }; RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01)); log.append("o over") }; turn(0.04, to: 3); show("in a block")
@MainActor final class Bank { var n = 0; func slow() async { let was = n; await Task.yield(); n = was + 1; log.append("\(n)") } }
let bank = MainActor.assumeIsolated { Bank() }; for _ in 0..<3 { Task { await bank.slow() } }; turn(to: 3); show("bank")
Task.detached { await MainActor.run { log.append("m1") }; await MainActor.run { log.append("m2") } }; DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { log.append("later") }; turn(0.03, to: 3); show("run")
DispatchQueue.global().async { DispatchQueue.main.sync { log.append("sync") }; DispatchQueue.main.async { log.append("async") } }; turn(0.02, to: 2); show("sync")
