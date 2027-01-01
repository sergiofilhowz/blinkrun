// Dates at the edges: summer time, years out of the ordinary, and numbers that are too small
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <errno.h>
#include <wchar.h>
int main(void) {
    const char *z[] = {"America/New_York", "UTC", "Asia/Tokyo", "XYZ3", "America/Sao_Paulo"};
    for (int k = 0; k < 5; k++) {
        setenv("TZ", z[k], 1); tzset();
        int y[] = {-1900, -1899, -1000, -100, -1, 0, 1, 69, 70, 125, 8099, 8100, 100000}; 
        for (int i = 0; i < 13; i++) { struct tm t = {0}; t.tm_year = y[i]; t.tm_mday = 2; t.tm_mon = 6; t.tm_hour = 12; t.tm_isdst = -1; errno = 0; time_t r = mktime(&t); printf("%d:%ld,%d,%d,%d ", y[i], r, errno, t.tm_hour, t.tm_isdst); }
        puts("");
        for (int m = 0; m < 12; m += 6) for (int d = -1; d < 3; d++) { struct tm t = {0}; t.tm_year = 125; t.tm_mday = 2; t.tm_mon = m; t.tm_hour = 12; t.tm_isdst = d; time_t r = mktime(&t); printf("%d/%d:%ld,%d,%d ", m, d, r, t.tm_hour, t.tm_isdst); } puts("");
        struct { int m, d, h, mi; } e[] = {{2, 9, 2, 30}, {10, 2, 1, 30}, {2, 9, 1, 59}, {2, 9, 3, 0}, {10, 2, 0, 59}, {10, 2, 2, 0}};
        for (int i = 0; i < 6; i++) for (int d = -1; d < 2; d++) { struct tm t = {0}; t.tm_year = 125; t.tm_mon = e[i].m; t.tm_mday = e[i].d; t.tm_hour = e[i].h; t.tm_min = e[i].mi; t.tm_isdst = d; time_t r = mktime(&t); printf("%d/%d:%ld,%d,%d ", i, d, r, t.tm_hour, t.tm_isdst); } puts("");
    }
    const char *s[] = {"4.9406564584124654e-324", "0x1p-1074", "0x0.1p-1030", "2.2250738585072014e-308", "2.2250738585072011e-308", "1e-310", "1e-400", "1e400", "0x1p-1080", "0x1p2000", "0", "0e-999", "2.5e-324", "2.4e-324", "0x1.8p-1074", "1.5e-323"};
    for (int i = 0; i < 16; i++) { errno = 0; double x = strtod(s[i], 0); printf("%s=%g,%d ", s[i], x, errno); } puts("");
    const char *f[] = {"1e-45", "1e-40", "1e-50", "1e39", "1.17549435e-38", "1.1e-38"}; for (int i = 0; i < 6; i++) { errno = 0; float x = strtof(f[i], 0); printf("%s=%g,%d ", f[i], x, errno); } puts("");
    int yy[] = {125, 8099, 8100, 100000, -1895, -1900, -1901, -2900, -3000, -11000}; char b[100];
    for (int i = 0; i < 10; i++) { struct tm t = {0}; t.tm_year = yy[i]; t.tm_mday = 3; char *a = asctime(&t); printf("%s", a ? a : "nil\n"); strftime(b, 100, "%Y|%C|%y|%G|%g|%F|%D|%e", &t); puts(b); }
    struct tm t = {0}; t.tm_mday = 300; t.tm_hour = 123; errno = 0; char *a = asctime(&t); printf("%s%d\n", a ? a : "nil\n", errno);
    printf("%d %d %d\n", wcscmp(L"a", L"c"), wcsncmp(L"ad", L"aa", 2), wcscoll(L"z", L"a"));
}
