// Numbers that are written out and for which their type has no room
let a: UInt8 = 255, b: UInt8 = 256 // refused: integer literal '256' overflows when stored into 'UInt8'
let c: Int8 = -128, d: Int8 = -129 // refused: integer literal '-129' overflows when stored into 'Int8'
let e: Int8 = 127
let f: Int8 = 128 // refused: integer literal '128' overflows when stored into 'Int8'
let g: Int = 0x7FFF_FFFF_FFFF_FFFF
let h: Int = 0x8000_0000_0000_0000 // refused: integer literal '9223372036854775808' overflows when stored into 'Int'
let i: Int = -0x8000_0000_0000_0000
let j: Int = 0xFFFF_FFFF_FFFF_FFFF_F // refused: integer literal '295147905179352825855' overflows when stored into 'Int'
let k: UInt64 = 0xFFFF_FFFF_FFFF_FFFF, l: UInt64 = 18_446_744_073_709_551_616 // refused
let m: UInt = -1 // refused: negative integer '-1' overflows when stored into unsigned type 'UInt'
let n: UInt = -0
let o: Int32 = 0b1111_1111_1111_1111_1111_1111_1111_1111 // refused
let p: UInt32 = 0b1111_1111_1111_1111_1111_1111_1111_1111, q: Int16 = 0o77777
let r = Int32(0xFFFF_FFFF) // refused
let s = Int32(bitPattern: 0xFFFF_FFFF), t = Int8(truncatingIfNeeded: 300)
let u: Int128 = 0xFFFF_FFFF_FFFF_FFFF_F
let v: UInt128 = 340282366920938463463374607431768211455
let w: UInt128 = 340282366920938463463374607431768211456 // refused
let x: Double = 0xFFFF_FFFF_FFFF_FFFF_F, y: Float = 1_000_000_000_000_000_000_000_000
let z: [UInt8] = [1, 2,
  300, // refused
  4]
func takes(_ n: UInt8, _ m: Int8 = 1) -> Int { Int(n) + Int(m) }
func some() -> Int {
  let n: UInt8 = 200
  let less = takes(n &- 255) - 128
  if n == 256 { return 1 } // refused
  switch n {
  case 0...255: return takes(1000) // refused
  default: break
  }
  return less + takes(1, -128) + (n > 3 ? 99999999999999999999 : 1) // refused
}
struct Kept { var n: UInt16 = 70000 } // refused
