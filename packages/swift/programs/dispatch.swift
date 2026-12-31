import Dispatch
#if canImport(Glibc)
import Glibc
#else
import Darwin
#endif
final class Box: @unchecked Sendable { var list: [String] = []; let q = DispatchQueue(label: "box"); func add(_ s: String) { q.sync { list.append(s) } }; var all: [String] { q.sync { list } } }
let box = Box()
// serial order
let serial = DispatchQueue(label: "serial")
for i in 0..<5 { serial.async { box.add("s\(i)") } }
serial.sync { box.add("sync") }
print(box.all)
// sync returns and throws
struct Bad: Error { let n: Int }
print(serial.sync { 42 })
do { try serial.sync { throw Bad(n: 7) } } catch { print("caught", error) }
do { let _: Int = try serial.sync(flags: .barrier) { throw Bad(n: 8) } } catch { print("caught", error) }
// groups
let group = DispatchGroup()
let conc = DispatchQueue(label: "conc", attributes: .concurrent)
let counter = Box()
for i in 0..<8 { conc.async(group: group) { counter.add("\(i)") } }
group.wait()
print(counter.all.sorted())
// barrier
let order = Box()
for _ in 0..<3 { conc.async { order.add("r") } }
conc.async(flags: .barrier) { order.add("W") }
for _ in 0..<3 { conc.async { order.add("r") } }
conc.sync(flags: .barrier) { order.add("E") }
print(order.all)
// semaphores
let sem = DispatchSemaphore(value: 0)
DispatchQueue.global().async { box.add("bg"); sem.signal() }
print(sem.wait(timeout: .now() + 5))
print(sem.wait(timeout: .now() + .milliseconds(20)))
print(sem.wait(timeout: .now()))
sem.signal(); sem.signal()
print(sem.wait(timeout: .now()), sem.wait(timeout: .now()), sem.wait(timeout: .now()))
// after
let after = Box()
let g2 = DispatchGroup()
for (i, ms) in [30, 10, 20].enumerated() { g2.enter(); DispatchQueue.global().asyncAfter(deadline: .now() + .milliseconds(ms)) { after.add("\(i)"); g2.leave() } }
g2.wait()
print(after.all)
// work items
let item = DispatchWorkItem { box.add("item"); }
item.notify(queue: serial) { box.add("notified") }
serial.async(execute: item)
item.wait()
serial.sync {}
serial.sync {}
print(box.all, item.isCancelled)
let never = DispatchWorkItem { print("never") }
never.cancel()
serial.sync(execute: never)
print(never.isCancelled)
// specific
let key = DispatchSpecificKey<String>()
serial.setSpecific(key: key, value: "S")
print(DispatchQueue.getSpecific(key: key) ?? "nil", serial.sync { DispatchQueue.getSpecific(key: key) ?? "nil" })
let child = DispatchQueue(label: "child", target: serial)
child.sync { print(DispatchQueue.getSpecific(key: key) ?? "nil"); dispatchPrecondition(condition: .onQueue(child)); dispatchPrecondition(condition: .onQueue(serial)); dispatchPrecondition(condition: .notOnQueue(.global())) }
dispatchPrecondition(condition: .onQueue(.main))
// suspend
let s = Box()
serial.suspend()
serial.async { s.add("later") }
s.add("first")
serial.resume()
serial.sync {}
print(s.all)
let idle = DispatchQueue(label: "idle", attributes: .initiallyInactive)
idle.async { s.add("active") }
idle.activate()
idle.sync {}
print(s.all, idle.label)
// times
print(DispatchTimeInterval.seconds(1) == .milliseconds(1000), DispatchTimeInterval.never == .seconds(1), DispatchTimeInterval.milliseconds(3))
let t = DispatchTime(uptimeNanoseconds: 1_000_000_000)
print((t + 0.5).uptimeNanoseconds, (t + .microseconds(5)).uptimeNanoseconds, (t - .milliseconds(1)).uptimeNanoseconds, t < t + .nanoseconds(100), DispatchTime.distantFuture + 1 == .distantFuture)
// timer
let timer = DispatchSource.makeTimerSource(queue: serial)
var ticks = 0
let done = DispatchSemaphore(value: 0)
timer.setEventHandler { ticks += 1; if ticks == 3 { timer.cancel() } }
timer.setCancelHandler { box.add("cancelled"); done.signal() }
timer.schedule(deadline: .now(), repeating: .milliseconds(5))
timer.resume()
done.wait()
print(ticks, timer.isCancelled)
// user data
let add = DispatchSource.makeUserDataAddSource(queue: serial)
var sum: UInt = 0
add.setEventHandler { sum += add.data }
add.resume()
for i in 1...10 { add.add(data: UInt(i)) }
while serial.sync(execute: { sum }) < 55 {}
print(sum)
DispatchQueue.concurrentPerform(iterations: 4) { i in box.add("p\(i)") }
print(box.all.suffix(4).sorted())
// main
DispatchQueue.main.async { print("main 1"); DispatchQueue.main.async { print("main 3") } }
DispatchQueue.main.async { print("main 2") }
DispatchQueue.global().asyncAfter(deadline: .now() + 0.05) { DispatchQueue.main.sync { print("from global") }; DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) { print("bye"); exit(0) } }
print("before main")
dispatchMain()
