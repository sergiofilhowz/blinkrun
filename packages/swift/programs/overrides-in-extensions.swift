// `override` in an extension of what Objective-C sees, and pointers without a type that may be none
import Foundation
class V: NSObject {}
extension V {
    func sv(_ s: V...) -> V { sv(s) }
    @objc func sv(_ s: [V]) -> V { self }
    @objc func b(_ c: () -> V) -> V { self }
}
class Cell: V { let content = V() }
extension Cell { override func sv(_ s: [V]) -> V { print("cell", s.count); return content.sv(s) } }
print(Cell().sv(V(), V()) === V())
var s = "a/b"
let p = s.withUTF8 { b in strlen(UnsafeMutablePointer<Int8>(OpaquePointer(b.baseAddress))!) }
print(p)
let q: UnsafeMutableRawBufferPointer = .allocate(byteCount: 4, alignment: 1)
q.copyBytes(from: [65, 66, 0, 0])
print(strlen(UnsafeMutablePointer<Int8>(OpaquePointer(q.baseAddress!))))
print(strlen(UnsafeMutablePointer<Int8>(OpaquePointer(q.baseAddress))!))
let n: OpaquePointer? = nil
print(UnsafePointer<Int8>(n) == nil)
