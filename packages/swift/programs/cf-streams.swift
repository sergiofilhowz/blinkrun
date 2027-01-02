// Streams by their C names, with somebody who hears of them, as Apple's.
import Foundation
nonisolated(unsafe) var only = ""
func tell(_ s: String) { Swift.print(s) }
func show(_ a: Any...) { tell(a.map { "\($0)" }.joined(separator: " ")) }
func part(_ n: String, _ body: () throws -> Void) { if only.isEmpty || only == n { do { try body() } catch { tell("thrown \(error)") } } }
final class Ear { var said: [String] = []; deinit { tell("the ear goes") } }
func add(_ i: UnsafeMutableRawPointer?, _ s: String) { Unmanaged<Ear>.fromOpaque(i!).takeUnretainedValue().said.append(s) }
func run(_ until: () -> Bool) { let end = Date() + 3; while !until(), Date() < end { RunLoop.current.run(mode: .default, before: Date() + 0.01) } }

func hears() {
    let ear = Ear()
    var context = CFStreamClientContext(version: 0, info: Unmanaged.passUnretained(ear).toOpaque(),
        retain: { UnsafeMutableRawPointer(Unmanaged<Ear>.fromOpaque($0!).retain().toOpaque()) }, release: { Unmanaged<Ear>.fromOpaque($0!).release() }, copyDescription: nil)
    var i: Unmanaged<CFReadStream>?, o: Unmanaged<CFWriteStream>?
    CFStreamCreateBoundPair(nil, &i, &o, 16)
    let read = i!.takeRetainedValue(), write = o!.takeRetainedValue()
    let all: CFStreamEventType = [.openCompleted, .hasBytesAvailable, .errorOccurred, .endEncountered]
    show(CFReadStreamSetClient(read, all.rawValue, { s, e, i in
        switch e {
        case .openCompleted: add(i, "open")
        case .hasBytesAvailable:
            var b = [UInt8](repeating: 0, count: 8)
            let n = CFReadStreamRead(s, &b, 8)
            add(i, "read \(String(decoding: b[..<max(0, n)], as: UTF8.self))")
        case .endEncountered: add(i, "end")
        default: add(i, "other \(e.rawValue)")
        }
    }, &context))
    show(CFWriteStreamSetClient(write, CFStreamEventType.openCompleted.rawValue, { _, e, i in add(i, "write \(e.rawValue)") }, &context))
    CFReadStreamScheduleWithRunLoop(read, CFRunLoopGetCurrent(), .defaultMode)
    CFWriteStreamScheduleWithRunLoop(write, CFRunLoopGetCurrent(), .defaultMode)
    show(CFReadStreamOpen(read), CFWriteStreamOpen(write))
    run { ear.said.count >= 2 }
    show(ear.said.sorted()); ear.said = []
    show(CFWriteStreamWrite(write, Array("hello".utf8), 5))
    run { !ear.said.isEmpty }
    CFWriteStreamClose(write)
    run { ear.said.contains("end") }
    show(ear.said)
    show(CFReadStreamSetClient(read, 0, nil, nil), CFWriteStreamSetClient(write, 0, nil, nil))
    CFReadStreamClose(read)
}
func made() throws {
let bytes = Array("some bytes".utf8)
let mem = CFReadStreamCreateWithBytesNoCopy(nil, bytes, bytes.count, kCFAllocatorNull)!
var b = [UInt8](repeating: 0, count: 20)
show(CFReadStreamRead(mem, &b, 20), CFReadStreamOpen(mem), CFReadStreamRead(mem, &b, 20), String(decoding: b[..<10], as: UTF8.self), CFReadStreamRead(mem, &b, 20), CFReadStreamGetStatus(mem) == .atEnd)

let url = URL(fileURLWithPath: NSTemporaryDirectory() + "cf-streams.txt")
for (n, more) in [("one", false), ("two", true), ("three", true)] {
    let w = CFWriteStreamCreateWithFile(nil, url as CFURL)!
    if more { show(CFWriteStreamSetProperty(w, .appendToFile, kCFBooleanTrue)) }
    show(CFWriteStreamOpen(w), CFWriteStreamWrite(w, Array(n.utf8), n.utf8.count))
    CFWriteStreamClose(w)
}
show(try String(contentsOf: url, encoding: .utf8))
let r = CFReadStreamCreateWithFile(nil, url as CFURL)!
show(CFReadStreamOpen(r), CFReadStreamRead(r, &b, 6), String(decoding: b[..<6], as: UTF8.self), (CFReadStreamCopyProperty(r, .fileCurrentOffset) as! NSNumber).intValue)
try FileManager.default.removeItem(at: url)

let buffers = CFWriteStreamCreateWithAllocatedBuffers(nil, nil)!
show(CFWriteStreamOpen(buffers), CFWriteStreamWrite(buffers, bytes, 4), String(decoding: CFWriteStreamCopyProperty(buffers, .dataWritten) as! Data, as: UTF8.self))
var place = [UInt8](repeating: 46, count: 6)
place.withUnsafeMutableBufferPointer { p in
    let w = CFWriteStreamCreateWithBuffer(nil, p.baseAddress!, 6)!
    show(CFWriteStreamOpen(w), CFWriteStreamWrite(w, bytes, 4), CFWriteStreamWrite(w, bytes, 4), CFWriteStreamGetStatus(w).rawValue)
}
show(String(decoding: place, as: UTF8.self))
}
func more() {
    let bytes = Array("some bytes".utf8)
    let mem = CFReadStreamCreateWithBytesNoCopy(nil, bytes, bytes.count, kCFAllocatorNull)!
    var n = 5
    show(CFReadStreamGetBuffer(mem, 4, &n) == nil, n, CFReadStreamOpen(mem))
    let p = CFReadStreamGetBuffer(mem, 4, &n)
    show(p == nil, n, p.map { String(decoding: UnsafeBufferPointer(start: $0, count: max(0, n)), as: UTF8.self) } ?? "nil")
    let all = CFReadStreamGetBuffer(mem, 0, &n)
    show(all == nil, n, CFReadStreamGetStatus(mem).rawValue, CFReadStreamHasBytesAvailable(mem))
    show(CFCopyTypeIDDescription(CFReadStreamGetTypeID()) as String? ?? "nil", CFGetTypeID(mem) == CFReadStreamGetTypeID())
    var context = CFStreamClientContext()
    show(context.version, context.info == nil, CFReadStreamSetClient(mem, 2, { _, _, _ in }, &context))
    show(CFStreamEventType.openCompleted.rawValue, CFStreamEventType.canAcceptBytes.rawValue, CFStreamPropertyKey.appendToFile.rawValue, CFStreamPropertyKey.dataWritten.rawValue)
    var b = [UInt8](repeating: 46, count: 4)
    b.withUnsafeMutableBufferPointer { p in
        let w = CFWriteStreamCreateWithBuffer(nil, p.baseAddress!, 4)!
        show(CFWriteStreamOpen(w), CFWriteStreamWrite(w, bytes, 4), CFWriteStreamGetStatus(w).rawValue, CFWriteStreamCanAcceptBytes(w), CFWriteStreamWrite(w, bytes, 1), CFWriteStreamGetStatus(w).rawValue)
        let e = CFWriteStreamGetError(w); show(e.domain, e.error)
    }
}
func asks() async throws { part("hears") { hears() }; part("made") { try made() }; part("more") { more() } }
func question() async throws { try await asks() }
try await question()
