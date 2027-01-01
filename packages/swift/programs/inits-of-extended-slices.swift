// An `init` of a protocol that only slices of bytes have
struct It<T> { var a: [T] }
protocol Dec { init(der: inout It<Int>) throws }
protocol Imp: Dec { init(der: inout It<Int>, with: Int) throws }
extension Imp { init(der n: inout It<Int>) throws { try self.init(der: &n, with: 2) } }
extension ArraySlice: Dec where Element == UInt8 {}
extension ArraySlice: Imp where Element == UInt8 {
    init(der n: inout It<Int>, with: Int) throws { self = [UInt8(n.a.removeFirst() + with), 7] }
}
func run<R>(_ b: (inout It<Int>) throws -> R) rethrows -> R { var i = It(a: [1, 2]); return try b(&i) }
struct K { var m: ArraySlice<UInt8>; var e: ArraySlice<UInt8> 
  init() throws { self = try run { n in 
    let m = try ArraySlice(der: &n)
    let e = try ArraySlice(der: &n)
    return K(m: m, e: e) } }
  init(m: ArraySlice<UInt8>, e: ArraySlice<UInt8>) { self.m = m; self.e = e } }
print(try! K())
protocol Made { init(der: Int) }
protocol By: Made { init(der: Int, with: Int) }
extension By { init(der n: Int) { self.init(der: n, with: 2) } }
extension ArraySlice: Made where Element == UInt8 {}
extension ArraySlice: By where Element == UInt8 {
    init(der n: Int, with: Int) { self = [UInt8(n + with), 7] }
}
let made = ArraySlice(der: 1)
print(made)
