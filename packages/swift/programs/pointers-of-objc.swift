// Pointers to bytes of no type, and to numbers with the other sign, go to what Objective-C takes, as to what C does (SE-0324).
import Foundation
var i: InputStream!, o: OutputStream!
Stream.getBoundStreams(withBufferSize: 100, inputStream: &i, outputStream: &o)
i.open(); o.open()
let d = Data("hello".utf8)
d.withUnsafeBytes { (p: UnsafeRawBufferPointer) in print(o.write(p.baseAddress!, maxLength: d.count)) }
var got = [UInt8](repeating: 0, count: 10)
got.withUnsafeMutableBytes { p in print(i.read(p.baseAddress!, maxLength: 10)) }
print(got)
var s = [Int8](repeating: 65, count: 3)
s.withUnsafeBufferPointer { p in print(o.write(p.baseAddress!, maxLength: 3)) }
s.withUnsafeMutableBufferPointer { p in print(i.read(p.baseAddress!, maxLength: 3)) }
func own(_ p: UnsafePointer<UInt8>) -> UInt8 { p.pointee }
print(own(got))
"h\u{e9}".withCString { p in print(NSString(utf8String: p)!, NSString(bytes: p, length: 3, encoding: 4)!) }
Data("abc\0".utf8).withUnsafeBytes { p in print(NSString(utf8String: p.baseAddress!)!, strlen(p.baseAddress!)) }
