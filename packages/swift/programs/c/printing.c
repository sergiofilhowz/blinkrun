// What printf makes of numbers and texts.
#include <inttypes.h>
#include <limits.h>
#include <stddef.h>
#include <stdio.h>
#include <wchar.h>

int main(void) {
    double v[] = { 0, -0.0, 1, -1.5, 0.1, 1e10, 123456.789, 1e-5, 1e300, 5e-324, 1.0 / 0, -1.0 / 0, 2.5, 3.5, 99999.95 };
    const char *how[] = { "%f", "%.0f", "%.1f", "%10.3f", "%-12.2f|", "%+e", "%.3e", "%g", "%G", "%#g", "%.10g", "%a", "%.2a", "%015.4f", "% f", "%.17g", "%.0e", "%#.0f" };
    for (unsigned i = 0; i < sizeof how / sizeof *how; i++, putchar('\n'))
        for (unsigned k = 0; k < sizeof v / sizeof *v; k++) printf(how[i], v[k]), putchar(' ');
    printf("%d %i %5d|%-5d|%05d %+d % d %u\n", 1, -2, 3, 4, 5, 6, 7, -1);
    printf("%x %X %#x %#X %o %#o %#x %#o\n", 255, 255, 255, 255, 8, 8, 0, 0);
    printf("%.0d|%.5d|%8.3d|%-8.3d|%+.2d|%08.3d\n", 0, 42, 7, 7, 7, 7);
    printf("%hhd %hd %ld %lld %zu %jd %td\n", (char)300, (short)70000, 1L << 40, -1LL, sizeof(int), (intmax_t)5, (ptrdiff_t)-3);
    printf("%d %ld %lu\n", INT_MIN, LONG_MIN, ULONG_MAX);
    printf("%*d|%-*d|%.*f|%*d\n", 7, 42, 7, 42, 2, 3.14159, -6, 1);
    printf("%c|%5c|%-5c|%s|%10s|%-10s|%.3s|%.*s\n", 'c', 'a', 'b', "str", "right", "left", "truncate", 2, "abc");
    printf("%p %% %ls|%.2ls|%lc\n", (void *)0x1234, L"wide", L"wide", L'x');
    printf("%" PRId64 " %" PRIx32 " %" PRIu8 "\n", INT64_MIN, UINT32_MAX, (uint8_t)200);
    printf("%2$s %1$d\n", 5, "first");
    int so_far;
    printf("12345%n", &so_far), printf(" %d\n", so_far);
    char room[12];
    int size = snprintf(room, sizeof room, "%s %d", "hello world", 5);
    printf("%d %s %d\n", size, room, snprintf(0, 0, "%099d", 1));
    printf("%.20f %.3f %.15e\n", 0.1, 0.0005, 1.0 / 3);
    printf("%.0f %.0f %.0f %.2f %.1f\n", 0.5, 1.5, 2.5, 1.005, 0.25);
    printf("%.50g\n%.1f\n", 0.1, 1e22);
    fprintf(stdout, "%s", ""), fputs("done", stdout), fputc('\n', stdout);
    fwrite("raw\n", 1, 4, stdout);
    return printf("end\n");
}
