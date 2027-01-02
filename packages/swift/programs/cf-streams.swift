// Core Foundation's streams: made of bytes, files and buffers, and heard of by a function of C's in a run loop
import CoreFoundation
import Foundation

final class Ear { var said: [String] = []; deinit { print("the ear goes") } }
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
    print(CFReadStreamSetClient(read, all.rawValue, { s, e, i in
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
    print(CFWriteStreamSetClient(write, CFStreamEventType.openCompleted.rawValue, { _, e, i in add(i, "write \(e.rawValue)") }, &context))
    CFReadStreamScheduleWithRunLoop(read, CFRunLoopGetCurrent(), .defaultMode)
    CFWriteStreamScheduleWithRunLoop(write, CFRunLoopGetCurrent(), .defaultMode)
    print(CFReadStreamOpen(read), CFWriteStreamOpen(write))
    run { ear.said.count >= 2 }
    print(ear.said.sorted()); ear.said = []
    print(CFWriteStreamWrite(write, Array("hello".utf8), 5))
    run { !ear.said.isEmpty }
    CFWriteStreamClose(write)
    run { ear.said.contains("end") }
    print(ear.said)
    print(CFReadStreamSetClient(read, 0, nil, nil), CFWriteStreamSetClient(write, 0, nil, nil))
    CFReadStreamClose(read)
}
hears()

let bytes = Array("some bytes".utf8)
let mem = CFReadStreamCreateWithBytesNoCopy(nil, bytes, bytes.count, kCFAllocatorNull)!
var b = [UInt8](repeating: 0, count: 20)
print(CFReadStreamRead(mem, &b, 20), CFReadStreamOpen(mem), CFReadStreamRead(mem, &b, 20), String(decoding: b[..<10], as: UTF8.self), CFReadStreamRead(mem, &b, 20), CFReadStreamGetStatus(mem) == .atEnd)

let url = URL(fileURLWithPath: NSTemporaryDirectory() + "cf-streams.txt")
for (n, more) in [("one", false), ("two", true), ("three", true)] {
    let w = CFWriteStreamCreateWithFile(nil, url as CFURL)!
    if more { print(CFWriteStreamSetProperty(w, .appendToFile, kCFBooleanTrue)) }
    print(CFWriteStreamOpen(w), CFWriteStreamWrite(w, Array(n.utf8), n.utf8.count))
    CFWriteStreamClose(w)
}
print(try String(contentsOf: url, encoding: .utf8))
let r = CFReadStreamCreateWithFile(nil, url as CFURL)!
print(CFReadStreamOpen(r), CFReadStreamRead(r, &b, 6), String(decoding: b[..<6], as: UTF8.self), (CFReadStreamCopyProperty(r, .fileCurrentOffset) as! NSNumber).intValue)
try FileManager.default.removeItem(at: url)

let buffers = CFWriteStreamCreateWithAllocatedBuffers(nil, nil)!
print(CFWriteStreamOpen(buffers), CFWriteStreamWrite(buffers, bytes, 4), String(decoding: CFWriteStreamCopyProperty(buffers, .dataWritten) as! Data, as: UTF8.self))
var place = [UInt8](repeating: 46, count: 6)
place.withUnsafeMutableBufferPointer { p in
    let w = CFWriteStreamCreateWithBuffer(nil, p.baseAddress!, 6)!
    print(CFWriteStreamOpen(w), CFWriteStreamWrite(w, bytes, 4), CFWriteStreamWrite(w, bytes, 4), CFWriteStreamGetStatus(w).rawValue)
}
print(String(decoding: place, as: UTF8.self))
