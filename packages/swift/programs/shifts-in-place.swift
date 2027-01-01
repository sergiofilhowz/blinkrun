// A shift in place by a number of another type, and what is one type with another
struct B { var bits: UInt64 = 0xFF0; var scale = 4; mutating func go() { bits &>>= scale; bits &<<= 1 as UInt8; bits >>= scale; bits <<= Int8(3) } }
var b = B(); b.go(); print(b.bits)
var w: UInt8 = 200; w &>>= 9; w &<<= Int16(1); print(w, w &>> 9, w &<< Int64(-1))
var s: Int32 = -64; s &>>= UInt64(35); print(s); s &<<= 33 as Int8; print(s); s >>= 40; print(s)
