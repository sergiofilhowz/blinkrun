// Functions on numbers: most of them are the compiler's own, that takes and gives the bits. What
// one instruction does (`sqrt`, `fabs`, `floor`…) is here too, for who wants its address.
#include "native.h"
#include <fenv.h>
#include <float.h>
#include <limits.h>
#include <math.h>
#include <stdint.h>

union bits { double x; uint64_t n; };
union bits_f { float x; uint32_t n; };

static inline uint64_t to_bits(double x) { return (union bits){.x = x}.n; }
static inline double of_bits(uint64_t n) { return (union bits){.n = n}.x; }

static inline double ask(int what, double x, double y) {
    return of_bits(__native_math(what, to_bits(x), to_bits(y), 0));
}

#define ONE(name, body) \
    double name(double x) { return body; } \
    float name##f(float x) { return (float)name(x); } \
    long double name##l(long double x) { return name(x); }
#define TWO(name, body) \
    double name(double x, double y) { return body; } \
    float name##f(float x, float y) { return (float)name(x, y); } \
    long double name##l(long double x, long double y) { return name(x, y); }

TWO(pow, ask(0, x, y))
ONE(exp, ask(1, x, 0))
ONE(log, ask(2, x, 0))
ONE(sin, ask(3, x, 0))
ONE(cos, ask(4, x, 0))
TWO(atan2, ask(5, x, y))
ONE(tan, ask(6, x, 0))
ONE(asin, ask(7, x, 0))
ONE(acos, ask(8, x, 0))
ONE(atan, ask(9, x, 0))
ONE(sinh, ask(10, x, 0))
ONE(cosh, ask(11, x, 0))
ONE(tanh, ask(12, x, 0))
ONE(asinh, ask(13, x, 0))
ONE(acosh, ask(14, x, 0))
ONE(atanh, ask(15, x, 0))
ONE(exp2, ask(16, x, 0))
ONE(__exp10, ask(33, x, 0))
ONE(__sinpi, ask(30, x, 0))
ONE(__cospi, ask(31, x, 0))
ONE(__tanpi, ask(32, x, 0))
ONE(expm1, ask(17, x, 0))
ONE(log2, ask(18, x, 0))
ONE(log10, ask(19, x, 0))
ONE(log1p, ask(20, x, 0))
ONE(cbrt, ask(21, x, 0))
ONE(erf, ask(26, x, 0))
ONE(erfc, ask(27, x, 0))
ONE(tgamma, ask(28, x, 0))
// The sign of what `lgamma` is the logarithm of
static inline int sign_of_gamma(double x) {
    return x < 0 && __builtin_floor(x) / 2 != __builtin_floor(__builtin_floor(x) / 2) ? -1 : 1;
}
int signgam;
ONE(lgamma, (signgam = sign_of_gamma(x), ask(29, x, 0)))
double lgamma_r(double x, int *sign) { *sign = sign_of_gamma(x); return ask(29, x, 0); }
float lgammaf_r(float x, int *sign) { return (float)lgamma_r(x, sign); }
long double lgammal_r(long double x, int *sign) { return lgamma_r(x, sign); }
struct __float2 __sincosf_stret(float x) { return (struct __float2){(float)sin(x), (float)cos(x)}; }
struct __double2 __sincos_stret(double x) { return (struct __double2){sin(x), cos(x)}; }
struct __float2 __sincospif_stret(float x) { return (struct __float2){(float)__sinpi(x), (float)__cospi(x)}; }
struct __double2 __sincospi_stret(double x) { return (struct __double2){__sinpi(x), __cospi(x)}; }
double jn(int n, double x) { return ask(34, n, x); }
double yn(int n, double x) { return ask(35, n, x); }
double j0(double x) { return jn(0, x); }
double j1(double x) { return jn(1, x); }
double y0(double x) { return yn(0, x); }
double y1(double x) { return yn(1, x); }
TWO(hypot, ask(22, x, y))
TWO(fmod, ask(23, x, y))
TWO(remainder, ask(24, x, y))

ONE(fabs, __builtin_fabs(x))
ONE(sqrt, __builtin_sqrt(x))
ONE(floor, __builtin_floor(x))
ONE(ceil, __builtin_ceil(x))
ONE(trunc, __builtin_trunc(x))
ONE(rint, __builtin_rint(x))
ONE(nearbyint, __builtin_rint(x))

double fma(double x, double y, double z) {
    return of_bits(__native_math(25, to_bits(x), to_bits(y), to_bits(z)));
}
float fmaf(float x, float y, float z) {
    // What the sum lacks goes into its last bit: then the second rounding is that of the whole.
    double p = (double)x * y, s = p + z, b = s - p, lacks = (p - (s - b)) + (z - b);
    uint64_t n = to_bits(s);
    if (s - s == 0 && lacks != 0 && !(n & 1)) n += (lacks > 0) == (s > 0) ? 1 : -1;
    return (float)of_bits(n);
}
long double fmal(long double x, long double y, long double z) { return fma(x, y, z); }

double copysign(double x, double y) {
    return of_bits((to_bits(x) & ~(1UL << 63)) | (to_bits(y) & 1UL << 63));
}
float copysignf(float x, float y) { return (float)copysign(x, y); }
long double copysignl(long double x, long double y) { return copysign(x, y); }

ONE(round, copysign(__builtin_trunc(__builtin_fabs(x)) +
                        (__builtin_fabs(x) - __builtin_trunc(__builtin_fabs(x)) >= 0.5),
                    x))
TWO(fmax, isnan(x) || x < y || (x == y && signbit(x)) ? (isnan(y) ? x : y) : x)
TWO(fmin, isnan(x) || x > y || (x == y && signbit(y)) ? (isnan(y) ? x : y) : x)
TWO(fdim, isnan(x) || isnan(y) ? x + y : x > y ? x - y : 0)

int __fpclassify(double x) {
    uint64_t n = to_bits(x);
    int e = (int)(n >> 52 & 0x7ff);
    if (!e) return n << 1 ? FP_SUBNORMAL : FP_ZERO;
    if (e == 0x7ff) return n << 12 ? FP_NAN : FP_INFINITE;
    return FP_NORMAL;
}

int __fpclassifyf(float x) {
    uint32_t n = (union bits_f){.x = x}.n;
    int e = (int)(n >> 23 & 0xff);
    if (!e) return n << 1 ? FP_SUBNORMAL : FP_ZERO;
    if (e == 0xff) return n << 9 ? FP_NAN : FP_INFINITE;
    return FP_NORMAL;
}

double frexp(double x, int *e) {
    uint64_t n = to_bits(x);
    int k = (int)(n >> 52 & 0x7ff);
    if (!k) {
        if (x == 0) {
            *e = 0;
            return x;
        }
        x = frexp(x * 0x1p64, e);
        *e -= 64;
        return x;
    }
    *e = k == 0x7ff ? 0 : k - 1022;
    if (k == 0x7ff) return x;
    return of_bits((n & 0x800fffffffffffffUL) | 0x3fe0000000000000UL);
}

double scalbn(double x, int e) {
    // In steps that are exact, but the last one
    if (e > 1023) {
        x *= 0x1p1023;
        e -= 1023;
        if (e > 1023) {
            x *= 0x1p1023;
            e = e - 1023 > 1023 ? 1023 : e - 1023;
        }
    } else if (e < -1022) {
        x *= 0x1p-1022 * 0x1p53;
        e += 1022 - 53;
        if (e < -1022) {
            x *= 0x1p-1022 * 0x1p53;
            e = e + 1022 - 53 < -1022 ? -1022 : e + 1022 - 53;
        }
    }
    return x * of_bits((uint64_t)(0x3ff + e) << 52);
}

double ldexp(double x, int e) { return scalbn(x, e); }
double scalbln(double x, long e) { return scalbn(x, e > 5000 ? 5000 : e < -5000 ? -5000 : (int)e); }
float frexpf(float x, int *e) { return (float)frexp(x, e); }
float ldexpf(float x, int e) { return (float)scalbn(x, e); }
float scalbnf(float x, int e) { return (float)scalbn(x, e); }
float scalblnf(float x, long e) { return (float)scalbln(x, e); }
long double frexpl(long double x, int *e) { return frexp(x, e); }
long double ldexpl(long double x, int e) { return scalbn(x, e); }
long double scalbnl(long double x, int e) { return scalbn(x, e); }
long double scalblnl(long double x, long e) { return scalbln(x, e); }

double modf(double x, double *whole) {
    *whole = __builtin_trunc(x);
    return copysign(isinf(x) ? 0 : x - *whole, x);
}
float modff(float x, float *whole) {
    double w, rest = modf(x, &w);
    *whole = (float)w;
    return (float)rest;
}
long double modfl(long double x, long double *whole) { return modf(x, (double *)whole); }

int ilogb(double x) {
    if (x == 0) return FP_ILOGB0;
    if (isnan(x)) return FP_ILOGBNAN;
    if (isinf(x)) return INT_MAX;
    int e;
    frexp(x, &e);
    return e - 1;
}
int ilogbf(float x) { return ilogb(x); }
int ilogbl(long double x) { return ilogb(x); }
ONE(logb, x == 0 ? -HUGE_VAL : isnan(x) ? x : isinf(x) ? HUGE_VAL : ilogb(x))

double nextafter(double x, double y) {
    if (isnan(x) || isnan(y)) return x + y;
    if (x == y) return y;
    if (x == 0) return copysign(DBL_TRUE_MIN, y);
    uint64_t n = to_bits(x);
    return of_bits((x < y) == (x > 0) ? n + 1 : n - 1);
}
float nextafterf(float x, float y) {
    if (isnan(x) || isnan(y)) return x + y;
    if (x == y) return y;
    if (x == 0) return y > 0 ? FLT_TRUE_MIN : -FLT_TRUE_MIN;
    union bits_f u = {x};
    if ((x < y) == (x > 0)) u.n++;
    else u.n--;
    return u.x;
}
long double nextafterl(long double x, long double y) { return nextafter(x, y); }

double remquo(double x, double y, int *q) {
    double r = remainder(x, y);
    // The lowest three bits of how often it went
    double left = fmod(__builtin_fabs(x), 8 * __builtin_fabs(y));
    int n = (int)__builtin_rint((left - copysign(r, x * r < 0 ? -1.0 : 1.0)) / __builtin_fabs(y));
    *q = signbit(x) != signbit(y) ? -(n & 7) : n & 7;
    return r;
}
float remquof(float x, float y, int *q) { return (float)remquo(x, y, q); }
long double remquol(long double x, long double y, int *q) { return remquo(x, y, q); }

long lrint(double x) { return __builtin_lrint(x); }
long lrintf(float x) { return __builtin_lrint(x); }
long lrintl(long double x) { return __builtin_lrint(x); }
long long llrint(double x) { return __builtin_lrint(x); }
long long llrintf(float x) { return __builtin_lrint(x); }
long long llrintl(long double x) { return __builtin_lrint(x); }
long lround(double x) { return (long)round(x); }
long lroundf(float x) { return (long)round(x); }
long lroundl(long double x) { return (long)round(x); }
long long llround(double x) { return (long long)round(x); }
long long llroundf(float x) { return (long long)round(x); }
long long llroundl(long double x) { return (long long)round(x); }
double nan(const char *s) { return __builtin_nan(""); }
float nanf(const char *s) { return __builtin_nanf(""); }
long double nanl(const char *s) { return __builtin_nan(""); }

// The machine rounds to the nearest, always.
_Noreturn void __not_ready(const char *call, long what);
int fegetround(void) { return 0; }
int fesetround(int how) {
    if (how) __not_ready("fesetround", how);
    return 0;
}
int feclearexcept(int which) { return 0; }
// Nobody keeps what went wrong with numbers, and it isn't said that nothing did.
int fetestexcept(int which) { __not_ready("fetestexcept", which); }
