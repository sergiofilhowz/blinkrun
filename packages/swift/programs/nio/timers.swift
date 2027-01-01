// What a loop does later, and in what order.
import NIOCore
import NIOPosix

final class Box: @unchecked Sendable { var log: [String] = [], n = 0 }
let group = MultiThreadedEventLoopGroup(numberOfThreads: 2), loop = group.next(), box = Box()
print(loop.inEventLoop, try loop.submit { loop.inEventLoop }.wait(), group.next() === loop, group.next() === loop)
let begun = NIODeadline.now()
let all = [30, 10, 20, 0].map { ms in loop.scheduleTask(in: .milliseconds(Int64(ms))) { box.log.append("\(ms)") } }
let never = loop.scheduleTask(in: .milliseconds(5)) { box.log.append("never") }
never.cancel()
do { try never.futureResult.wait() } catch { print(error) }
for a in all { try a.futureResult.wait() }
print(box.log, NIODeadline.now() - begun >= .milliseconds(30), NIODeadline.now() - begun < .milliseconds(500))
let ended = loop.makePromise(of: Void.self)
loop.scheduleRepeatedTask(initialDelay: .milliseconds(2), delay: .milliseconds(2), notifying: ended) { t in box.n += 1; if box.n == 5 { t.cancel() } }
try ended.futureResult.wait()
print("repeated", box.n)
struct Late: Error {}
let fails = loop.scheduleTask(in: .milliseconds(1)) { () throws -> Int in throw Late() }
do { _ = try fails.futureResult.wait() } catch { print(error) }
// What goes together
let sum = EventLoopFuture.reduce(0, (1...10).map { i in group.next().scheduleTask(in: .milliseconds(Int64(11 - i))) { i }.futureResult }, on: loop, +)
print(try sum.wait())
print(try loop.flatSubmit { loop.makeSucceededFuture(4).map { $0 * 2 }.flatMap { loop.makeSucceededFuture("\($0)!") } }.wait())
// The same in order, from outside of it
box.log = []
for i in 0..<100 { loop.execute { box.log.append("\(i)") } }
try loop.submit {}.wait()
print(box.log == (0..<100).map { "\($0)" })
print(try await loop.scheduleTask(in: .milliseconds(3)) { "awaited" }.futureResult.get())
// Work outside of the loops
let pool = NIOThreadPool(numberOfThreads: 2)
pool.start()
print(try pool.runIfActive(eventLoop: loop) { (1...1000).reduce(0, +) }.wait())
try await pool.shutdownGracefully()
try await group.shutdownGracefully()
print("over")
