// Numbers that aren't whole: two sizes of them, and what they become.
#include <float.h>
#include <math.h>
#include <stdio.h>

float third = 1.0f / 3, big = 3e38f;
double tenth = 0.1, none;
static double twice(float x) { return x * 2; }
static float half(double x) { return x / 2; }

int main(void) {
    printf("%.9g %.17g %.9g\n", third, tenth, (float)tenth);
    printf("%d %d %d\n", third == 1.0 / 3, (float)tenth == 0.1f, tenth * 3 == 0.3);
    printf("%g %g %g\n", big * 10, (double)big * 10, -big * 10);
    printf("%.10g %.10g\n", twice(0.1), half(0.1));
    double n = none / none;
    printf("%d %d %d %d %d %d\n", n == n, n != n, n < 1, !(n < 1), n >= n, n || 0);
    printf("%d %d %d\n", -0.0 == 0.0, 1 / -0.0 < 0, signbit(-0.0) != 0);
    printf("%d %d %d %d\n", (int)2.9, (int)-2.9, (char)65.7, (unsigned char)200.5);
    printf("%ld %lu %u\n", (long)1e18, (unsigned long)1e19, (unsigned)4e9);
    printf("%.1f %.1f %.1f\n", (double)0xfffffffffffffffful, (double)-5L, (float)16777217);
    printf("%.1f %.1f\n", (double)(1ul << 63 | 1), (double)4000000000u);
    float f = 1;
    f += 1e-9, f *= 3.5, f -= 1, f++;
    double d = f;
    d /= 3, --d;
    printf("%.9g %.17g\n", f, d);
    int i = 10;
    i *= 1.25, i -= 0.5;
    printf("%d %d %g\n", i, i / 4, i / 4.0);
    printf("%g %g %g %g\n", floor(-2.5), ceil(2.1), fabs(-3.25), sqrt(2.25));
    printf("%g %g %g %g\n", round(-2.5), trunc(-2.5), rint(3.5), nearbyint(2.5));
    printf("%g %g %g\n", fmin(1, n), fmax(-1, -3), fmod(-7.5, 2));
    printf("%.12g %.12g %.12g %.12g\n", sin(0.5), cos(0.5), exp(1.5), log(7));
    printf("%.12g %.12g %.12g %.12g\n", pow(2, 0.5), atan2(1, -1), tanh(0.3), hypot(3, 4));
    printf("%d %d %d %d\n", isnan(n) != 0, isinf(big * 10) != 0, isfinite(big) != 0, fpclassify(0.0) == FP_ZERO);
    printf("%g %g %d\n", FLT_MAX, DBL_MIN, DBL_DIG);
    int e;
    double m = frexp(48, &e);
    printf("%g %d %g\n", m, e, ldexp(0.75, 6));
    printf("%d %d %s\n", tenth > 0 ? 1 : 2, !none, third ? "yes" : "no");
    return 0;
}
