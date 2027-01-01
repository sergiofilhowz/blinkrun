// `_Float16` of C is a `Float16`
import Halves
print(add(1.5, 2), from_double(1.0004882812500002), from_double(0.1), from_double(65520), from_double(1e300), from_double(-.infinity), from_double(.nan), from_float(0.3), from_long(-7), from_long(70000), to_double(0.1), to_byte(200.7))
print(steps(2), kept, times(3, 0.5), third, HALF_PI, sizes())
var p = make_pair(0.25); print(p.x, p.y, p.z, MemoryLayout<pair>.size, MemoryLayout<pair>.stride); p.x = 9; print(p.x, pair().x)
var b = both(half: 1); print(b.bits); b.bits = 0x4200; print(b.half)
print(decide(1, 2), decide(2, 2), decide(0, -0.0), decide(-0.0, 1), decide(.nan, 1), decide(.nan, .nan), decide(0.5, 0.25))
kept = 12; print(kept, type(of: kept), type(of: add))
print(mix(200_000))
