// Every way for bytes not to be UTF-8, at every distance from the end of eight
let bad: [[UInt8]] = [[0x80], [0xC0, 0x80], [0xC3], [0xE0, 0x80, 0x80], [0xE2, 0x82], [0xED, 0xA0, 0x80], [0xF0, 0x80, 0x80, 0x80], [0xF4, 0x90, 0x80, 0x80], [0xF0, 0x9F, 0x98], [0xFF], [0xC3, 0xA9], [0xE2, 0x82, 0xAC], [0xF0, 0x9F, 0x98, 0x80]]
var h: UInt64 = 1469598103934665603
for b in bad { for before in 0..<20 { for after in 0..<20 {
    let x = [UInt8](repeating: 65, count: before) + b + [UInt8](repeating: 66, count: after), s = String(decoding: x, as: UTF8.self)
    for u in s.utf8 { h = (h ^ UInt64(u)) &* 1099511628211 }
    h = (h ^ (String(validating: x, as: UTF8.self) == nil ? 1 : 2)) &* 1099511628211 ^ UInt64(s.count)
} } }
print(h)
