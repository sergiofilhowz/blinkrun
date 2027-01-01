// `erf`, `erfc`, the gamma functions, `fmaf`, and functions of the library by their `__builtin_` names, without a header.
#define _GNU_SOURCE
#include <stdio.h>

double lgamma_r(double, int *);
static const double at[] = {0, 1e-20, 0.001, 0.375, 0.5, 1, 1.5, 2, 2.00001, 2.49, 2.51, 3.3, 5.9, 7, 13.25, 27, 170.5, -0.5, -1.5, -2.25, -5.75, -33.1};

int main(void) {
    for (int i = 0; i < (int)(sizeof at / sizeof *at); i++) {
        double x = at[i];
        int sign = 0;
        double l = lgamma_r(x, &sign);
        printf("%.14g: %.14g %.14g %.14g %.14g %d\n", x, __builtin_erf(x), __builtin_erfc(x), __builtin_tgamma(x), l, sign);
    }
    printf("%.7g %.7g %.7g\n", __builtin_erff(0.375f), __builtin_tgammaf(4.5f), __builtin_lgammaf(0.25f));
    printf("%g %g %g %g\n", __builtin_erf(__builtin_inf()), __builtin_erfc(-__builtin_inf()), __builtin_tgamma(200), __builtin_lgamma(-3));
    for (int n = 1; n <= 23; n++) printf("%.17g ", __builtin_tgamma(n));
    printf("\n");
    // Rounded once: the exact sum is a little above, or below, the middle of two.
    volatile float one = 1, tiny = 0x1p-60f, half = 0x1p-24f;
    printf("%a %a %a\n", __builtin_fmaf(one, half, one + tiny), __builtin_fmaf(half, one + 0x1p-20f, one), __builtin_fmaf(half, one - 0x1p-20f, one + 0x1p-23f));
    printf("%a %a\n", __builtin_fmaf(0x1.000002p0f, 0x1.000002p-24f, one), __builtin_fmaf(one, __builtin_inff(), one));
    char text[8];
    __builtin_memset(text, 'a', 7);
    text[7] = 0;
    printf("%s %lu %d\n", text, (unsigned long)__builtin_strlen(text), __builtin_strcmp(text, "aaaaaaa"));
    return 0;
}
