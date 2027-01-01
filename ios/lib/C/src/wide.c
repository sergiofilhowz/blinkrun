// What the compiler calls for whole numbers of 128 bits
#include <math.h>
#include <stdint.h>
#include "native.h"

typedef unsigned __int128 wide;
typedef __int128 signed_wide;

static wide divide(wide a, wide b, wide *left) {
    uint64_t a1 = (uint64_t)(a >> 64), a0 = (uint64_t)a;
    uint64_t b1 = (uint64_t)(b >> 64), b0 = (uint64_t)b;
    if (a < b) {
        *left = a;
        return 0;
    }
    if (!b1) {
        uint64_t rest, high = a1 / b0;
        uint64_t low = __native_divide(a1 % b0, a0, b0, &rest);
        *left = rest;
        return (wide)high << 64 | low;
    }
    // The answer has one digit.
    int by = __builtin_clzl(b1) - __builtin_clzl(a1);
    uint64_t q = 0;
    b <<= by;
    for (int i = 0; i <= by; i++) {
        q <<= 1;
        if (a >= b) {
            a -= b;
            q |= 1;
        }
        b >>= 1;
    }
    *left = a;
    return q;
}

wide __udivti3(wide a, wide b) {
    wide left;
    return divide(a, b, &left);
}

wide __umodti3(wide a, wide b) {
    wide left;
    divide(a, b, &left);
    return left;
}

signed_wide __divti3(signed_wide a, signed_wide b) {
    wide left, q = divide(a < 0 ? -(wide)a : (wide)a, b < 0 ? -(wide)b : (wide)b, &left);
    return (a < 0) != (b < 0) ? -q : q;
}

signed_wide __modti3(signed_wide a, signed_wide b) {
    wide left;
    divide(a < 0 ? -(wide)a : (wide)a, b < 0 ? -(wide)b : (wide)b, &left);
    return a < 0 ? -left : left;
}

wide __fixunsdfti(double x) {
    if (!(x >= 1)) return 0;
    int e;
    uint64_t m = (uint64_t)scalbn(frexp(x, &e), 53);
    return e >= 53 ? (wide)m << (e - 53) : m >> (53 - e);
}

signed_wide __fixdfti(double x) {
    return x < 0 ? -(signed_wide)__fixunsdfti(-x) : (signed_wide)__fixunsdfti(x);
}

double __floatuntidf(wide x) {
    uint64_t high = (uint64_t)(x >> 64);
    if (!high) return (double)(uint64_t)x;
    int by = 64 - __builtin_clzl(high);
    // What is lost still counts for how it is rounded.
    uint64_t top = (uint64_t)(x >> by);
    if (x & (((wide)1 << by) - 1)) top |= 1;
    return scalbn((double)top, by);
}

double __floattidf(signed_wide x) {
    return x < 0 ? -__floatuntidf(-(wide)x) : __floatuntidf((wide)x);
}
