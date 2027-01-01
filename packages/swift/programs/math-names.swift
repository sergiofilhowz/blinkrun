import Foundation
// What C has for numbers: how it rounds, what it does where there is no answer.
let some: [Double] = [0, -0.0, 0.5, -0.5, 1.5, 2.5, -2.5, 7.9, 1e300, .infinity, -.infinity, .nan, 5e-324]
for x in some {
    print(x, floor(x), ceil(x), trunc(x), round(x), rint(x), nearbyint(x), fabs(x), modf(x), frexp(x).0, logb(x), nextafter(x, 1))
}
for (x, y) in [(7.5, 2.0), (-7.5, 2), (7.5, -2), (5, 0), (0, 5), (1e10, 3), (.infinity, 2), (3, .infinity), (.nan, 1)] as [(Double, Double)] {
    print(x, y, fmod(x, y), remainder(x, y), fmin(x, y), fmax(x, y), copysign(x, y), fdim(x, y))
}
print(frexp(8.0), frexp(0.3), ldexp(0.75, 4), scalbn(3.0, -1), ilogb(10.0), fma(2.0, 3.0, 4.0), lround(2.5), lround(-2.5), lrint(2.5), llround(7.5), lroundf(1.5))
print(floorf(2.7), powf(2, 3), sqrtf(16), fabsf(-1), fmodf(7, 4), roundf(2.5), sinf(0), cosf(0))
print(M_PI, M_PI_2, M_PI_4, M_E, M_SQRT2, M_LN2, M_LN10, M_1_PI)
print(pow(2, 10), pow(2.0, 0.5), pow(-8, 1.0 / 3), pow(0, 0), exp(0.0), log(1.0), log2(8.0), log10(1000.0), sqrt(-1.0), cbrt(27.0), hypot(3.0, 4.0))
let side: CGFloat = 2.25
print(floor(side), sqrt(side), pow(side, 2), fmod(side, 1), log2(CGFloat(8)), hypot(CGFloat(3), 4), modf(side), atan2(CGFloat(1), 1) == .pi / 4)
print(sin(Float(0)), cos(Float(0)), log2(Float(8)), pow(Float(2), 3), hypot(Float(3), 4), round(Float(0.5)))
print(sin(Double.pi / 2), cos(Double.pi), tan(0.0), asin(1.0) == .pi / 2, acos(1.0), atan(1.0) == .pi / 4, sinh(0.0), cosh(0.0), tanh(0.0), remquo(10.0, 3.0))
