// What errors and signals are called, and what the C library does with what makes no sense
#include <stdio.h>
#include <string.h>
#include <signal.h>
#include <netdb.h>
#include <errno.h>
#include <stdlib.h>
#include <unistd.h>
#include <locale.h>
int main(void) {
    for (int i = -1; i < 109; i++) { errno = 0; char *s = strerror(i); printf("E%d %s|%d\n", i, s, errno); }
    char b[8]; int r = strerror_r(2, b, sizeof b); printf("r %d %s\n", r, b); r = strerror_r(500, b, sizeof b); printf("r %d %s\n", r, b);
    char c[80]; r = strerror_r(500, c, sizeof c); printf("r %d %s\n", r, c);
    for (int i = -1; i < 34; i++) printf("S%d %s|%s|%s\n", i, strsignal(i), i >= 0 && i < 32 ? sys_signame[i] : "", i >= 0 && i < 32 ? sys_siglist[i] : "");
    for (int i = -1; i < 17; i++) printf("G%d %s\n", i, gai_strerror(i));
    for (int i = -2; i < 6; i++) printf("H%d %s\n", i, hstrerror(i));
    srand(1); printf("%d %d %d\n", rand(), rand(), rand()); srand(42); printf("%d %d\n", rand(), rand()); srandom(1); printf("%ld %ld\n", random(), random()); srandom(42); printf("%ld %ld\n", random(), random());
    unsigned seed = 7; printf("%d %d %u\n", rand_r(&seed), rand_r(&seed), seed); srand48(5); printf("%ld %f\n", lrand48(), drand48());
    printf("%s|%s\n", setlocale(LC_ALL, 0), setlocale(LC_ALL, "xx_YY") ? "yes" : "no"); struct lconv *l = localeconv(); printf("%s %s %d %d\n", l->decimal_point, l->thousands_sep, l->frac_digits, l->int_n_sign_posn);
    printf("%p %p %s\n", (void *)0, (void *)16, (char *)0); printf("%5p|%-8p|%08p\n", (void *)0, (void *)1, (void *)2);
    void *p = malloc(0); printf("%d\n", p != 0); p = realloc(p, 0); printf("%d\n", p != 0); p = calloc(0, 5); printf("%d\n", p != 0);
    errno = 0; p = malloc((size_t)-1); printf("%d %d\n", p != 0, errno); errno = 0; p = calloc((size_t)1 << 40, (size_t)1 << 40); printf("%d %d\n", p != 0, errno);
    errno = 0; long n = strtol("zz", 0, 10); printf("%ld %d\n", n, errno); errno = 0; n = strtol("12", 0, 99); printf("%ld %d\n", n, errno); errno = 0; n = strtol("", 0, 0); printf("%ld %d\n", n, errno);
    printf("%d\n", strcmp("a", "c")); printf("%d\n", memcmp("a", "c", 1)); printf("%d\n", strcasecmp("A", "c")); printf("%d\n", strncmp("abz", "abc", 3));
    printf("%.0f %.3f %g %e %a\n", 2.5, 1e300 * 1e10, 1e-5, 0.0, 1.0); printf("%Lf %La\n", 1.5L, 1.5L); printf("%ls %lc\n", L"wide", L'x'); printf("%hhd %zd %jd %td\n", 300, (size_t)5, (long)6, (long)7);
    printf("%d|%i|%+d|% d|%05d|%-5d|%x|%#x|%#o|%X\n", 5, 5, 5, 5, 5, 5, 255, 255, 8, 255); printf("%n", &r); printf("%q\n", 5); printf("%D %U %O\n", 5L, 6L, 7L); printf("%'d\n", 1234567);
    printf("%s\n", getprogname() ? "named" : ""); printf("%ld %ld %ld\n", sysconf(_SC_CLK_TCK), sysconf(_SC_GETPW_R_SIZE_MAX), sysconf(_SC_IOV_MAX)); errno = 0; printf("%ld %d\n", sysconf(9999), errno);
}
