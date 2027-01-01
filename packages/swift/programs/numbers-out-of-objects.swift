// `Int(truncating:)` and its like of an `NSNumber`, and UTF-8 read a scalar at a time
import Foundation
let many: [NSNumber] = [3, 300, -1, 2.5, true, NSNumber(value: UInt64.max), 1e20, 16777217]
for n in many {
    print(Int(truncating: n), UInt8(truncating: n), Double(truncating: n), Float(truncating: n), Bool(truncating: n), terminator: " | ")
    print(Int(exactly: n) as Any, UInt8(exactly: n) as Any, Double(exactly: n) as Any, Float(exactly: n) as Any, Bool(exactly: n) as Any)
}
print(CGFloat(truncating: 1.5), NSNumber(value: 0) == 0, Float32(1.5), Float64(2))

var parser = Unicode.UTF8.ForwardParser()
var bytes = ([0x61, 0, 0xC3, 0xA9, 0xE2, 0x82, 0xAC, 0xF0, 0x9F, 0x98, 0x80, 0xFF, 0xE2, 0x82, 0x41, 0xED, 0xA0, 0x80, 0xF0, 0x9F] as [UInt8]).makeIterator()
reading: while true {
    switch parser.parseScalar(from: &bytes) {
    case .valid(let one): print(Array(one), Unicode.UTF8.decode(one).debugDescription, one.count)
    case .error(let length): print("wrong:", length)
    case .emptyInput: break reading
    }
}
let data = Data([1, 2, 3, 4])[1...]
print(data.bytes.byteCount, data.span[0], data.bytes.extracting(droppingLast: 1).byteCount, data.bytes.unsafeLoad(fromByteOffset: 2, as: UInt8.self))
