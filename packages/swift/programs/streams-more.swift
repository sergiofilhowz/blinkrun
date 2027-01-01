// Streams that make what is asked of them, ends that are told, signals without a value; units of text
// turned into others.
import Dispatch

actor Log { var all: [String] = []; func add(_ x: String) { all.append(x) } }
let log = Log()
nonisolated(unsafe) var made = 0
let counted = AsyncStream<Int>(unfolding: { made += 1; return made <= 3 ? made : nil })
print("made", made)
for await one in counted { print("got", one, "of", made); if one == 2 { break } }
print("made", made)
for await one in counted { print("rest", one) }
print("made", made)

struct Broken: Error {}
nonisolated(unsafe) var tries = 0
let failing = AsyncThrowingStream<Int, any Error>(unfolding: { tries += 1; if tries == 3 { throw Broken() }; return tries })
do { for try await one in failing { print("try", one) } } catch { print("caught", error) }
var after = failing.makeAsyncIterator()
print(try await after.next() as Any, tries)

let (signals, signal) = AsyncStream<Void>.makeStream()
print(signal.onTermination == nil)
signal.onTermination = { print("ended", $0) }
print(signal.onTermination == nil)
signal.yield()
signal.yield()
signal.finish()
var count = 0
for await _ in signals { count += 1 }
print(count, signal.yield())

let (numbers, put) = AsyncThrowingStream<Int, any Error>.makeStream(bufferingPolicy: .bufferingNewest(2))
put.onTermination = { print("end", $0) }
for i in 1...3 { print(put.yield(i)) }
put.finish(throwing: Broken())
do { for try await one in numbers { print(one) } } catch { print("broke", error) }

func units<T: UnicodeCodec>(_ x: String, _ to: T.Type) -> [T.CodeUnit] {
    var out: [T.CodeUnit] = []
    _ = transcode(x.utf8.makeIterator(), from: UTF8.self, to: to, stoppingOnError: false) { out.append($0) }
    return out
}
print(units("aé€😀", UTF16.self), units("aé€😀", UTF32.self), units("é", UTF8.self))
for bytes in [[0x61, 0xC3, 0x28], [0xE2, 0x82], [0xF0, 0x9F, 0x98, 0x80], [0xED, 0xA0, 0x80], [0xC0, 0x80], [0xFF, 0x41]] as [[UInt8]] {
    var out: [UInt16] = []
    let wrong = transcode(bytes.makeIterator(), from: UTF8.self, to: UTF16.self, stoppingOnError: false) { out.append($0) }
    let stopped = transcode(bytes.makeIterator(), from: UTF8.self, to: UTF8.self, stoppingOnError: true, into: { _ in })
    print(wrong, out, stopped)
}
var codec = UTF16()
var some = ([0x41, 0xD83D, 0xDE00, 0xD83D, 0x42, 0xDE00] as [UInt16]).makeIterator()
reading: while true {
    switch codec.decode(&some) {
    case .scalarValue(let x): print("scalar", x)
    case .error: print("error")
    case .emptyInput: break reading
    }
}
