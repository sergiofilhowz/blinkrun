// Pipes: what is read how, handlers and notifications. The Mac's output, but for the line of `end`s, of which nobody knows how many come.
import Foundation
func go(_ s: Double = 0.1) { let end = Date() + s; while Date() < end { if !RunLoop.current.run(mode: .default, before: end) { usleep(1000) } } }
func part6() throws {
    print("-- pipes")
    let p = Pipe()
    p.fileHandleForWriting.write(Data("hello".utf8))
    print(String(decoding: p.fileHandleForReading.availableData, as: UTF8.self))
    let t0 = Date()
    DispatchQueue.global().asyncAfter(deadline: .now() + 0.1) { p.fileHandleForWriting.write(Data("later".utf8)) }
    print(String(decoding: p.fileHandleForReading.availableData, as: UTF8.self), Date().timeIntervalSince(t0) > 0.05)
    p.fileHandleForWriting.write(Data("abcdef".utf8))
    print(try p.fileHandleForReading.read(upToCount: 2).map { String(decoding: $0, as: UTF8.self) } ?? "nil", String(decoding: p.fileHandleForReading.readData(ofLength: 3), as: UTF8.self))
    try p.fileHandleForWriting.close()
    print(String(decoding: try p.fileHandleForReading.readToEnd() ?? Data("none".utf8), as: UTF8.self), try p.fileHandleForReading.readToEnd()?.count ?? -1, p.fileHandleForReading.availableData.count, try p.fileHandleForReading.read(upToCount: 4)?.count ?? -1, p.fileHandleForReading.readData(ofLength: 4).count)
}
final class Box: @unchecked Sendable { let lock = NSLock(); var all: [String] = []; func add(_ s: String) { lock.withLock { all.append(s) } }
    /// What has come, once there is something: a busy machine takes its time.
    func waited(_ n: Int = 1) -> [String] { for _ in 0..<1000 where lock.withLock({ all.count < n }) { go(0.005) }; return take() }
    func take() -> [String] { lock.withLock { defer { all = [] }; return all } } }
func part7() throws {
    print("-- told of what there is to read")
    let p = Pipe(), box = Box()
    p.fileHandleForReading.readabilityHandler = { h in box.add("\(h === p.fileHandleForReading) \(Thread.isMainThread) " + String(decoding: h.availableData, as: UTF8.self)) }
    print(p.fileHandleForReading.readabilityHandler != nil)
    usleep(50_000); print(box.take())
    p.fileHandleForWriting.write(Data("one".utf8)); print(box.waited())
    p.fileHandleForWriting.write(Data("two".utf8)); print(box.waited())
    p.fileHandleForReading.readabilityHandler = nil
    p.fileHandleForWriting.write(Data("three".utf8)); usleep(50_000); print(box.take())
    p.fileHandleForReading.readabilityHandler = { h in let d = h.availableData; if d.isEmpty { h.readabilityHandler = nil }; box.add("\(d.count)") }
    print(box.waited())
    try p.fileHandleForWriting.close(); print(box.waited(), p.fileHandleForReading.readabilityHandler == nil)
    let q = Pipe(), ends = Box()
    q.fileHandleForReading.readabilityHandler = { h in if h.availableData.isEmpty { ends.add("end") } }
    try q.fileHandleForWriting.close(); print(ends.waited(2).count > 1)
    q.fileHandleForReading.readabilityHandler = nil
    let w = Pipe()
    w.fileHandleForWriting.writeabilityHandler = { h in h.write(Data("w".utf8)); box.add("w"); h.writeabilityHandler = nil }
    print(box.waited(), w.fileHandleForReading.availableData.count)
}

func part8() throws {
    print("-- notifications")
    let p = Pipe(), box = Box(), c = NotificationCenter.default
    let t1 = c.addObserver(forName: FileHandle.readCompletionNotification, object: nil, queue: nil) { n in box.add("read \(Thread.isMainThread) \((n.userInfo?[NSFileHandleNotificationDataItem] as? Data).map { String(decoding: $0, as: UTF8.self) } ?? "nil") \(n.userInfo?.count ?? -1)") }
    let t2 = c.addObserver(forName: .NSFileHandleDataAvailable, object: nil, queue: nil) { n in box.add("available \(n.userInfo?.count ?? -1)") }
    let t3 = c.addObserver(forName: .NSFileHandleReadToEndOfFileCompletion, object: nil, queue: nil) { n in box.add("end \((n.userInfo?[NSFileHandleNotificationDataItem] as? Data).map { String(decoding: $0, as: UTF8.self) } ?? "nil")") }
    p.fileHandleForReading.readInBackgroundAndNotify(); go(0.05); print(box.take())
    p.fileHandleForWriting.write(Data("one".utf8)); print(box.waited())
    p.fileHandleForWriting.write(Data("two".utf8)); go(0.05); print(box.take())
    p.fileHandleForReading.waitForDataInBackgroundAndNotify(); print(box.waited()); print(p.fileHandleForReading.availableData.count)
    p.fileHandleForReading.readToEndOfFileInBackgroundAndNotify(); p.fileHandleForWriting.write(Data("rest".utf8)); go(0.05); print(box.take()); try p.fileHandleForWriting.close(); print(box.waited())
    [t1, t2, t3].forEach(c.removeObserver)
}
func question() async throws { try part6(); try part7(); try part8() }
try await question()
