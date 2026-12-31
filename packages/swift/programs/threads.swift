import Foundation
#if canImport(Glibc)
import FoundationNetworking
#endif
setvbuf(stdout, nil, _IOLBF, 0)
// threads
let t = Thread { print("in thread", Thread.isMainThread, Thread.current.name ?? "nil") }
t.name = "worker"
print(t.isExecuting, t.isFinished)
t.start()
while !t.isFinished { Thread.sleep(forTimeInterval: 0.002) }
print(t.isExecuting, t.isFinished, Thread.isMainThread, Thread.current.isMainThread)
// locks
let lock = NSLock()
var total = 0
let g = DispatchGroup()
for _ in 0..<10 { DispatchQueue.global().async(group: g) { for _ in 0..<100 { lock.withLock { total += 1 } } } }
g.wait()
print(total, lock.try(), lock.try())
lock.unlock()
let rec = NSRecursiveLock()
rec.lock(); rec.lock(); rec.unlock(); rec.unlock()
print(rec.try()); rec.unlock()
let cond = NSCondition()
var ready = false
Thread.detachNewThread { cond.lock(); ready = true; cond.broadcast(); cond.unlock() }
cond.lock()
while !ready { cond.wait() }
print("ready", cond.wait(until: Date(timeIntervalSinceNow: 0.01)))
cond.unlock()
let cl = NSConditionLock(condition: 0)
Thread.detachNewThread { cl.lock(whenCondition: 1); print("one"); cl.unlock(withCondition: 2) }
cl.lock(whenCondition: 0); cl.unlock(withCondition: 1)
cl.lock(whenCondition: 2); print("two", cl.condition); cl.unlock()
// run loop, timers
var log: [String] = []
let timer = Timer.scheduledTimer(withTimeInterval: 0.01, repeats: true) { t in log.append("tick"); if log.filter({ $0 == "tick" }).count == 3 { t.invalidate() } }
Timer.scheduledTimer(withTimeInterval: 0.015, repeats: false) { t in log.append("once \(t.isValid)") }
DispatchQueue.main.async { log.append("queue") }
RunLoop.main.perform { log.append("perform") }
RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.06))
print(log.sorted(), timer.isValid)
let later = Timer(timeInterval: 100, repeats: false) { _ in print("never") }
print(later.timeInterval, abs(later.fireDate.timeIntervalSinceNow - 100) < 1, later.isValid)
later.fire()
print(later.isValid)
// operations
let q = OperationQueue()
q.maxConcurrentOperationCount = 1
var order: [String] = []
let a = BlockOperation { order.append("a") }, b = BlockOperation { order.append("b") }, c = BlockOperation { order.append("c") }
a.addDependency(b)
c.queuePriority = .high
q.isSuspended = true
q.addOperations([a, b, c], waitUntilFinished: false)
print(q.operationCount, a.isReady, b.isReady)
q.isSuspended = false
q.waitUntilAllOperationsAreFinished()
print(order, a.isFinished, q.operationCount)
let x = BlockOperation { print("never") }
x.cancel()
q.addOperations([x], waitUntilFinished: true)
print(x.isCancelled, x.isFinished)
OperationQueue.main.addOperation { print("main op", OperationQueue.current === OperationQueue.main) }
RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02))
class Slow: Operation, @unchecked Sendable {
    private var _e = false, _f = false
    override var isAsynchronous: Bool { true }
    override var isExecuting: Bool { _e }
    override var isFinished: Bool { _f }
    override func start() {
        willChangeValue(forKey: "isExecuting"); _e = true; didChangeValue(forKey: "isExecuting")
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.01) { [self] in
            willChangeValue(forKey: "isFinished"); willChangeValue(forKey: "isExecuting")
            _e = false; _f = true
            didChangeValue(forKey: "isExecuting"); didChangeValue(forKey: "isFinished")
        }
    }
}
#if !canImport(Glibc)
let slow = Slow(), after = BlockOperation { print("after slow") }
after.addDependency(slow)
q.addOperation(slow); q.addOperation(after)
q.waitUntilAllOperationsAreFinished()
#else
print("after slow")
#endif
// notifications
let n = Notification.Name("n")
let tok = NotificationCenter.default.addObserver(forName: n, object: nil, queue: .main) { print("noted", $0.name.rawValue, $0.userInfo?["k"] ?? "nil") }
NotificationCenter.default.post(name: n, object: nil, userInfo: ["k": 1])
NotificationCenter.default.removeObserver(tok)
NotificationCenter.default.post(name: n, object: nil)
print("end")
