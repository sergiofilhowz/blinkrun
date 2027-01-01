// Real numbers as texts and back: of two texts that are as near the one that ends in an even digit,
// and what is read is rounded once to the type that is asked for
import Foundation
print(Float(262144.125), Float(262144.375), Float(262144.625), 1125899906842624.25, 1125899906842624.75, 1125899906842625.25, Float(0.0078125), Float(33554436), Float(16777216), Float(16777218), Float(8388608.5), 9007199254740992.0, 9007199254740994.0, 4503599627370497.5)
struct Sum { var h: UInt64 = 0xcbf29ce484222325
    mutating func add(_ b: UInt64) { h = (h ^ b) &* 0x100000001b3 }
    mutating func add(_ s: String) { for b in s.utf8 { add(UInt64(b)) } }
    var text: String { String(h, radix: 16) } }
var all = Sum()
for i in 0..<20000 { let t = Float(262144) + Float(i) * 0.125; all.add(t.description) }
print(all.text)
for i in 0..<20000 { let t = 1125899906842624.0 + Double(i) * 0.25; all.add(t.description) }
print(all.text)
var b: UInt32 = 1, c: UInt64 = 1
for _ in 0..<100000 { b = b &* 1664525 &+ 1013904223; c = c &* 6364136223846793005 &+ 1442695040888963407; let f = Float(bitPattern: b), d = Double(bitPattern: c); if !f.isNaN { all.add(f.description) }; if !d.isNaN { all.add(d.description) } }
print(all.text)
print(Float.nan.debugDescription, Float(nan: 5, signaling: true).debugDescription, Float(nan: 5, signaling: false).debugDescription, (-Double(nan: 77, signaling: true)).debugDescription, Double(nan: 77, signaling: true), Double(nan: 77, signaling: true).isSignalingNaN, Double.signalingNaN.isSignalingNaN, Double.nan.floatingPointClass, Double.signalingNaN.floatingPointClass, Float(nan: 5, signaling: true).bitPattern, Double(nan: 77, signaling: false).bitPattern, [Double.nan, -Double.nan], Float16(nan: 5, signaling: true).bitPattern, Float16(Float(nan: 5, signaling: false)).bitPattern, Float(Float16(nan: 5, signaling: false)).bitPattern, Double("nan(0x5)") as Any, Double("snan") as Any)
for t in ["nan(0x5)", "nan(5)", "nan()", "nan(0x)", "NaN(0X1f)", "nan(0x5", "snan", "snan(0x3)", "SNAN", "-nan(0x5)", "+nan", "nan(x)", "nan(010)", "nan(0xffffffffffffff)", "nan(99999999999999999999)", "inf", "infinity", "INFINITY", "infin", "-inf", " nan", "nan "] {
  let d = Double(t), f = Float(t), h = Float16(t)
  print(t, d.map { String($0.bitPattern, radix: 16) } ?? "nil", f.map { String($0.bitPattern, radix: 16) } ?? "nil", h.map { String($0.bitPattern, radix: 16) } ?? "nil")
}
for t in ["65519.999", "65520", "1e-8", "2.98023223876953125e-8", "2.98023223876953126e-8", "1.00048828125", "1.000488281250000000000001", "1.0004882812499999999999999", "1.00146484375", "1.0014648437499999999999999", "0x1.002p0", "0x1.00200000000001p0", "1.000000059604644775390625", "1.0000000596046447753906251", "1.0000000596046447753906249", "3.4028235677973366e38", "1e400", "-1e400", "1e-400", "0x1.0000010000000001p0"] {
  print(t, Double(t) as Any, Float(t).map { $0.bitPattern } as Any, Float16(t).map { $0.bitPattern } as Any)
}
for t in ["nan(0X1f)", "nan(0x1F)", "NAN(5)", "Snan(5)", "nan(-1)", "nan( 1)", "nan(1 )", "nan(08)", "nan(12345678901234567890123)"] { print(t, Double(t).map { String($0.bitPattern, radix: 16) } ?? "nil") }
struct A: Codable { var f: Float; var d: Double }
for s in ["1.0000000596046447753906251", "1.0000000596046447753906249", "3.4028235677973366e38", "1.1"] { let a = try JSONDecoder().decode(A.self, from: Data("{\"f\":\(s),\"d\":\(s)}".utf8)); print(a.f.bitPattern, a.d, NSDecimalNumber(string: s).floatValue.bitPattern, (s as NSString).floatValue.bitPattern) }
for t in ["0x1.fffffffffffff8p0", "0x1.fffffffffffff7ffffp0", "0x1.00000000000008p0", "0x1.00000000000008000001p0", "0x0.0000000000001p-1022", "0x0.00000000000008p-1022", "0x0.000000000000080001p-1022", "0x1p-1075", "0x1.1p-1075", "0x1p1024", "0x1.fffffffffffff7p1023", "0x123456789abcdef01234p0", "0x.8", "0x1.", "0x1p", "0x", "0x.p1", "0x1p+3", "0x1P-3", "0X1", "1e", "1e+", ".5", "5.", ".", "1_0", "+0x1p2", "--1", "1.5f", "1e5000000000000000000000", "1e-5000000000000000000000", "0e5000000000000000000000", "0x0p5000000000000000000000", "0x1p5000000000000000000000"] { print(t, Double(t).map { String($0.bitPattern, radix: 16) } ?? "nil", Float(t).map { String($0.bitPattern, radix: 16) } ?? "nil") }
