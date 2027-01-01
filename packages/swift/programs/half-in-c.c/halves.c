#include "Halves.h"
#include <math.h>
const _Float16 third = 1.0F16 / 3;
_Float16 kept = -2.5f16;
static _Float16 table[4] = {1, 2.5, 0x1.8p-3F16, 100000.0};
_Float16 add(_Float16 a, _Float16 b) { return a + b; }
_Float16 from_double(double x) { return x; }
_Float16 from_float(float x) { return (_Float16)x; }
_Float16 from_long(long long x) { return x; }
double to_double(_Float16 x) { return x; }
unsigned char to_byte(_Float16 x) { return x; }
_Float16 steps(_Float16 x) { x += 1; x *= table[1]; x++; --x; x /= 3.0; x -= 0.1f; kept = x; return -x + table[2] + (x ? table[0] : table[3]); }
struct pair make_pair(_Float16 x) { struct pair p = {x, 7, {x + 1, x * 2, table[3]}}; return p; }
int decide(_Float16 x, _Float16 y) { return (x < y) | (x == y) << 1 | (x >= y) << 2 | !x << 3 | (x && y) << 4 | (x != y) << 5 | ((x ?: y) > 1 ? 64 + 128 * (x > 0.5) : 0); }
uint64_t mix(uint32_t rounds) {
    uint64_t h = 1469598103934665603u; uint32_t a = 1, b = 7;
    for (uint32_t i = 0; i < rounds; i++) {
        a = a * 1664525 + 1013904223; b = b * 22695477 + 1;
        union both x = {.bits = a >> 16}, y = {.bits = b >> 16};
        double wide = (double)(int32_t)a / (1 + (b >> 12)); float single = (float)(int32_t)b / (1 + (a >> 20));
        union both made[9] = {{x.half + y.half}, {x.half - y.half}, {x.half * y.half}, {x.half / y.half}, {-x.half}, {(_Float16)wide}, {(_Float16)single}, {x.half * 1.5}, {(_Float16)(int)(a >> 15)}};
        for (int k = 0; k < 9; k++) h = (h ^ (made[k].half != made[k].half ? 1 : made[k].bits)) * 1099511628211u;
        h = (h ^ (uint64_t)((x.half < y.half) + 2 * (x.half > y.half) + 4 * (x.half == y.half) + 8 * !x.half)) * 1099511628211u;
    }
    return h;
}
int sizes(void) { return sizeof(_Float16) + 10 * sizeof(struct pair) + 1000 * _Alignof(_Float16) + 10000 * sizeof(third + third) + 100000 * _Generic(third + 1, _Float16: 1, default: 2) + 1000000 * _Generic(third + 1.0f, float: 3, default: 4) + 10000000 * __FLT16_MANT_DIG__; }
