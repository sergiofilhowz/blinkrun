// ways: --language=6
// What of the libraries a function that waits can't use: each line and its words as Apple's Swift 6.4 has them
import Foundation
import Dispatch
import UIKit
import SwiftUI
import Combine
import CoreData
import AVFoundation
import os
import Synchronization
import ObjectiveC
nonisolated func locks() async {
    let a = NSLock()
    a.lock() // refused: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    a.unlock() // refused: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    _ = a.try() // refused: instance method 'try' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    _ = a.lock(before: .distantPast) // refused: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    a.withLock {}
    let b = NSRecursiveLock()
    b.lock() // refused: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    b.unlock() // refused: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    _ = b.try() // refused: instance method 'try' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    _ = b.lock(before: .distantPast) // refused: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    b.withLock {}
    let c = NSCondition()
    c.lock() // refused: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    c.unlock() // refused: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    c.wait() // refused: instance method 'wait' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    _ = c.wait(until: .distantPast) // refused: instance method 'wait' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    c.signal() // refused: instance method 'signal' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    c.broadcast()
    c.withLock {}
    let d = NSConditionLock(condition: 1)
    d.lock() // refused: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    d.unlock() // refused: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    _ = d.try() // refused: instance method 'try' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    _ = d.lock(before: .distantPast) // refused: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    d.lock(whenCondition: 1) // refused: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    _ = d.tryLock(whenCondition: 1) // refused: instance method 'tryLock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    d.unlock(withCondition: 2) // refused: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    _ = d.lock(whenCondition: 1, before: .distantPast) // refused: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    let e: any NSLocking = a
    e.lock() // refused: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    e.unlock() // refused: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    e.withLock {}
    let g = OSAllocatedUnfairLock()
    g.lock() // refused: instance method 'lock' is unavailable from asynchronous contexts; Use withLock for scoped locking
    g.unlock() // refused: instance method 'unlock' is unavailable from asynchronous contexts; Use withLock for scoped locking
    _ = g.lockIfAvailable() // refused: instance method 'lockIfAvailable' is unavailable from asynchronous contexts; Use withLockIfAvailable for scoped locking
    var h = os_unfair_lock_s()
    os_unfair_lock_lock(&h) // refused: global function 'os_unfair_lock_lock' is unavailable from asynchronous contexts; Use OSAllocatedUnfairLock.performWhileLocked() for async-safe scoped locking
    os_unfair_lock_unlock(&h) // refused: global function 'os_unfair_lock_unlock' is unavailable from asynchronous contexts; Use OSAllocatedUnfairLock.performWhileLocked() for async-safe scoped locking
    _ = os_unfair_lock_trylock(&h) // refused: global function 'os_unfair_lock_trylock' is unavailable from asynchronous contexts; Use OSAllocatedUnfairLock.tryPerformWhileLocked() for async-safe scoped locking
    var i = pthread_mutex_t()
    pthread_mutex_lock(&i) // refused: global function 'pthread_mutex_lock' is unavailable from asynchronous contexts; Use OSAllocatedUnfairLock's withLock or NSLock for async-safe scoped locking
    pthread_mutex_unlock(&i) // refused: global function 'pthread_mutex_unlock' is unavailable from asynchronous contexts; Use OSAllocatedUnfairLock's withLock or NSLock for async-safe scoped locking
    _ = pthread_mutex_trylock(&i) // refused: global function 'pthread_mutex_trylock' is unavailable from asynchronous contexts; Use OSAllocatedUnfairLock's withLockIfAvailable or NSLock for async-safe scoped locking
    pthread_mutex_init(&i, nil)
    var j = pthread_rwlock_t()
    pthread_rwlock_rdlock(&j) // refused: global function 'pthread_rwlock_rdlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    pthread_rwlock_wrlock(&j) // refused: global function 'pthread_rwlock_wrlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    pthread_rwlock_unlock(&j) // refused: global function 'pthread_rwlock_unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    var k = pthread_cond_t()
    pthread_cond_wait(&k, &i) // refused: global function 'pthread_cond_wait' is unavailable from asynchronous contexts; Use an asynchronous wait instead of a synchronous wait
    pthread_cond_signal(&k)
    let l = Mutex(0)
    l.withLock { $0 += 1 }
    objc_sync_enter(a)
    objc_sync_exit(a)
}
nonisolated func waits() async {
    let a = DispatchSemaphore(value: 0)
    a.wait() // refused: instance method 'wait' is unavailable from asynchronous contexts; Await a Task handle instead
    _ = a.wait(timeout: .now()) // refused: instance method 'wait' is unavailable from asynchronous contexts; Await a Task handle instead
    _ = a.wait(wallTimeout: .now()) // refused: instance method 'wait' is unavailable from asynchronous contexts; Await a Task handle instead
    a.signal()
    let b = DispatchGroup()
    b.wait() // refused: instance method 'wait' is unavailable from asynchronous contexts; Use a TaskGroup instead
    _ = b.wait(timeout: .now()) // refused: instance method 'wait' is unavailable from asynchronous contexts; Use a TaskGroup instead
    _ = b.wait(wallTimeout: .now()) // refused: instance method 'wait' is unavailable from asynchronous contexts; Use a TaskGroup instead
    b.enter()
    b.leave()
    let c = DispatchWorkItem {}
    c.wait()
    _ = c.wait(timeout: .now())
    _ = c.wait(wallTimeout: .now())
    c.perform()
    let d = DispatchQueue(label: "d")
    d.sync {}
    d.async {}
    d.sync(flags: .barrier) {}
    d.async(flags: .barrier) {}
    d.asyncAndWait(execute: c)
    DispatchQueue.main.sync {}
    DispatchQueue.concurrentPerform(iterations: 1) { _ in }
    _ = DispatchQueue.getSpecific(key: DispatchSpecificKey<Int>())
    dispatchPrecondition(condition: .onQueue(d))
    sleep(1)
    usleep(1)
    _ = nanosleep(nil, nil)
    let e = OperationQueue()
    e.waitUntilAllOperationsAreFinished() // refused: instance method 'waitUntilAllOperationsAreFinished' is unavailable from asynchronous contexts; Use addBarrierBlock or a dependent Operations instead
    e.addOperations([], waitUntilFinished: true) // refused: instance method 'addOperations' is unavailable from asynchronous contexts; Use addBarrierBlock or a dependent Operations instead
    _ = OperationQueue.current
    _ = OperationQueue.main
    let f = Operation()
    f.waitUntilFinished() // refused: instance method 'waitUntilFinished' is unavailable from asynchronous contexts; Use completionBlock or a dependent Operation instead
    f.start()
    f.main()
    f.cancel()
    _ = withUnsafeCurrentTask { $0 }
    exit(0)
}
nonisolated func threads() async {
    _ = Thread.current // refused: class property 'current' is unavailable from asynchronous contexts; Thread.current cannot be used from async contexts.
    _ = Thread.isMainThread // refused: class property 'isMainThread' is unavailable from asynchronous contexts; Work intended for the main actor should be marked with @MainActor
    _ = Thread.main
    Thread.sleep(forTimeInterval: 0) // refused: class method 'sleep' is unavailable from asynchronous contexts; Use Task.sleep(until:clock:) instead.
    Thread.sleep(until: .distantPast) // refused: class method 'sleep' is unavailable from asynchronous contexts; Use Task.sleep(until:clock:) instead.
    _ = Thread.callStackSymbols
    _ = Thread.threadPriority() // refused: class method 'threadPriority' is unavailable from asynchronous contexts; Threads used in asynchronous context cannot get priorities.
    Thread.exit() // refused: class method 'exit' is unavailable from asynchronous contexts; Threads used in asynchronous contexts cannot be explicitly exited.
    Thread.detachNewThread {}
    _ = Thread.isMultiThreaded()
    let t = Thread {}
    t.start()
    t.main()
    t.cancel()
    _ = t.isMainThread
    _ = t.threadDictionary
    _ = RunLoop.current // refused: class property 'current' is unavailable from asynchronous contexts; currentRunLoop cannot be used from async contexts.
    _ = RunLoop.main
    _ = CFRunLoopGetCurrent() // refused: global function 'CFRunLoopGetCurrent' is unavailable from asynchronous contexts; CFRunLoopGetCurrent cannot be used from async contexts.
    _ = CFRunLoopGetMain()
    CFRunLoopRun() // refused: global function 'CFRunLoopRun' is unavailable from asynchronous contexts; CFRunLoopRun cannot be used from async contexts.
    CFRunLoopStop(CFRunLoopGetMain())
    _ = CFRunLoopRunInMode(.defaultMode, 0, true) // refused: global function 'CFRunLoopRunInMode' is unavailable from asynchronous contexts; CFRunLoopRunInMode cannot be used from async contexts.
    let l = RunLoop.main
    l.run() // refused: instance method 'run' is unavailable from asynchronous contexts; run cannot be used from async contexts.
    l.run(until: .distantPast) // refused: instance method 'run' is unavailable from asynchronous contexts; run(until:) cannot be used from async contexts.
    _ = l.run(mode: .default, before: .distantPast) // refused: instance method 'run' is unavailable from asynchronous contexts; run(_:before:) cannot be used from async contexts.
    l.acceptInput(forMode: .default, before: .distantPast) // refused: instance method 'acceptInput' is unavailable from asynchronous contexts; acceptInput(for:before:) cannot be used from async contexts.
    l.perform {}
    l.add(Timer(), forMode: .common)
    _ = l.currentMode
    _ = pthread_self()
    _ = pthread_main_np()
    pthread_setname_np("a") // refused: global function 'pthread_setname_np' is unavailable from asynchronous contexts; Thread lifecycle is owned by Swift Concurrency runtime
    _ = pthread_getspecific(0) // refused: global function 'pthread_getspecific' is unavailable from asynchronous contexts; Use Task Local Values instead
    _ = pthread_setspecific(0, nil) // refused: global function 'pthread_setspecific' is unavailable from asynchronous contexts; Use Task Local Values instead
    _ = Timer.scheduledTimer(withTimeInterval: 1, repeats: false) { _ in }
    autoreleasepool {}
}
nonisolated func files() async throws {
    _ = try Data(contentsOf: URL(fileURLWithPath: "/a"))
    _ = try String(contentsOf: URL(fileURLWithPath: "/a"), encoding: .utf8)
    _ = try FileManager.default.contentsOfDirectory(atPath: "/")
    _ = FileManager.default.enumerator(atPath: "/")
    _ = FileHandle.standardInput.availableData
    _ = readLine()
    for _ in FileManager.default.enumerator(at: URL(fileURLWithPath: "/"), includingPropertiesForKeys: nil)! {} // refused: instance method 'makeIterator' is unavailable from asynchronous contexts
    FileManager.default.enumerator(atPath: "/")!.makeIterator() // refused: instance method 'makeIterator' is unavailable from asynchronous contexts
    let c = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
    c.performAndWait {}
    c.perform {} // refused: expression is 'async' but is not marked with 'await'
    let p = Progress(totalUnitCount: 1)
    p.becomeCurrent(withPendingUnitCount: 1) // refused: instance method 'becomeCurrent' is unavailable from asynchronous contexts; Progress for the current thread cannot be used in async contexts.
    p.resignCurrent() // refused: instance method 'resignCurrent' is unavailable from asynchronous contexts; Progress for the current thread cannot be used in async contexts.
    _ = Progress.current() // refused: class method 'current' is unavailable from asynchronous contexts; Progress for the current thread cannot be used in async contexts.
    p.performAsCurrent(withPendingUnitCount: 1) {}
    let u = UndoManager() // refused: main actor-isolated initializer 'init()' cannot be called from outside of the actor
    u.beginUndoGrouping() // refused: main actor-isolated instance method 'beginUndoGrouping()' cannot be called from outside of the actor
    let n = NotificationCenter.default
    n.post(name: .init("a"), object: nil)
    let s = URLSession.shared
    s.dataTask(with: URL(string: "a")!).resume()
    CATransaction.begin()
    CATransaction.lock()
    CATransaction.unlock()
    CATransaction.commit()
    CATransaction.flush()
    let x = NSFileCoordinator()
    x.coordinate(readingItemAt: URL(fileURLWithPath: "/"), error: nil) { _ in }
    let j = JSONEncoder()
    _ = try j.encode(1)
    let r = AVCaptureSession()
    r.startRunning()
    r.stopRunning()
    r.beginConfiguration()
}
@MainActor func onMain() async {
    DispatchSemaphore(value: 0).wait() // refused: instance method 'wait' is unavailable from asynchronous contexts; Await a Task handle instead
    NSLock().lock() // refused: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    _ = Thread.current // refused: class property 'current' is unavailable from asynchronous contexts; Thread.current cannot be used from async contexts.
    _ = RunLoop.current // refused: class property 'current' is unavailable from asynchronous contexts; currentRunLoop cannot be used from async contexts.
    RunLoop.main.run(until: .distantPast) // refused: instance method 'run' is unavailable from asynchronous contexts; run(until:) cannot be used from async contexts.
    defer { NSLock().unlock() } // refused: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    let f = { NSLock().lock() }
    f()
    let g = { () async in NSLock().lock() } // refused: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    await g()
    Task { NSLock().lock(); _ = Thread.current; DispatchGroup().wait() } // refused: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    async let h: Void = NSLock().lock() // refused: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead
    await h
    let m = NSLock.lock
    _ = m
}
