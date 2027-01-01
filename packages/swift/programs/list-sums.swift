let all: [Int] = [1, 2]
let o: [Int?] = [nil] + all
let p = [nil] + all.map { $0 * 2 }
let q: [Int?] = all + [nil, 3]
let names: [String?] = [nil] + ["a", "b"].map { $0.uppercased() }
print(o, p, q, names)
func low(_ v: Int) -> [UInt8] { [UInt8(v & 0xff), UInt8((v >> 8) & 0xff)] }
var long: [UInt8] = low(1) + low(2) + low(3) + low(4)
long += low(5) + low(6) + low(7) + low(8) + low(9) + low(10) + low(11) + low(12) + Array("ab".utf8)
print(long)
