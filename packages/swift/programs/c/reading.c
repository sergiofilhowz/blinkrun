// Numbers out of texts.
#include <errno.h>
#include <limits.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>

int main(void) {
    char *rest;
    printf("%ld %ld %lu\n", strtol("0x1F", 0, 0), strtol("-077", 0, 0), strtoul("zz", 0, 36));
    printf("%ld ", strtol("  +12abc", &rest, 10)), printf("%s ", rest);
    printf("%ld", strtol("none", &rest, 10)), printf(" %s\n", rest);
    errno = 0;
    printf("%d ", strtol("99999999999999999999", 0, 10) == LONG_MAX), printf("%d\n", errno == ERANGE);
    printf("%lu %d %ld %lld\n", strtoul("-1", 0, 10), atoi("42x"), atol("-7"), atoll("123456789012"));
    const char *reals[] = { "1.5e3xyz", "0x1.8p3", "inf", "-.5", "1e", "1e400", "4.9e-324", "0.1", "179769313486231570000000000000000000000", "2.2250738585072011e-308", "." };
    for (unsigned i = 0; i < sizeof reals / sizeof *reals; i++) {
        double d = strtod(reals[i], &rest);
        printf("%.17g [%s]\n", d, rest);
    }
    printf("%d %g %g\n", isnan(strtod("nan", 0)) != 0, atof("2.5"), strtof("0.1", 0) == 0.1f ? 1.0 : 0.0);
    int a, b, n;
    char word[20], set[20];
    float f;
    double d;
    unsigned x;
    long l;
    n = sscanf("12 -34 word 1.5 2.25 ff 99", "%d %d %19s %f %lf %x %ld", &a, &b, word, &f, &d, &x, &l);
    printf("%d: %d %d %s %g %g %x %ld\n", n, a, b, word, f, d, x, l);
    n = sscanf("10:20 [abc] rest", "%d:%d [%19[a-z]]%n", &a, &b, set, &x);
    printf("%d: %d %d %s %d\n", n, a, b, set, x);
    n = sscanf("x1234y", "%*c%2d%c%i", &a, word, &b);
    printf("%d: %d %c %d\n", n, a, word[0], b);
    printf("%d %d\n", sscanf("", "%d", &a), sscanf("a", "%d", &a));
    return 0;
}
