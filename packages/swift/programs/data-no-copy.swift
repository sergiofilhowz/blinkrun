import Foundation
func test() {
    let p = UnsafeMutableRawPointer.allocate(byteCount: 64, alignment: 8)
    for i in 0..<64 { p.storeBytes(of: UInt8(i), toByteOffset: i, as: UInt8.self) }
    var d = Data(bytesNoCopy: p, count: 64, deallocator: .custom { at, n in print("done", at == p, n) })
    print(d.withUnsafeBytes { $0.baseAddress == UnsafeRawPointer(p) }, d[3], d.count, d[10..<20].withUnsafeBytes { $0.baseAddress == UnsafeRawPointer(p + 10) })
    d[3] = 99; print(p.load(fromByteOffset: 3, as: UInt8.self), d.withUnsafeMutableBytes { $0.baseAddress == p })
    let e = d
    d[4] = 88; print(p.load(fromByteOffset: 4, as: UInt8.self), d[4], e[4], d.withUnsafeBytes { $0.baseAddress == UnsafeRawPointer(p) }, e.withUnsafeBytes { $0.baseAddress == UnsafeRawPointer(p) })
    print(e == d, e.prefix(4).map { $0 }, Array(e[60...]), e.last as Any, e.hashValue == Data(e.map { $0 }).hashValue, e.firstIndex(of: 50) as Any)
    var f = e[60..<64]; f.append(7); f.append(e[0..<2]); print(Array(f), f.startIndex, f.endIndex, e.base64EncodedString().count, (e as NSData).bytes == UnsafeRawPointer(p))
    f = e[2..<2]; f.append(5); print(Array(f), Data(e).withUnsafeBytes { $0.baseAddress == UnsafeRawPointer(p) })
}
test()
let z = Data(bytesNoCopy: UnsafeMutableRawPointer(bitPattern: 16)!, count: 0, deallocator: .custom { _, n in print("none", n) }); print(z.count)
let n = NSData(bytesNoCopy: malloc(8)!, length: 8); print(n.length)
