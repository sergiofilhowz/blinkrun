// What zones are called, and each letter of `strftime`
#include <stdio.h>
#include <time.h>
#include <stdlib.h>
#include <string.h>
int main(void) {
    double all[] = {1.0, 1.25, 1.5, 1.75, 1.96875, 1.999999, 2.5, 3.0, 3.5, 4.5, 1e-310};
    for (int i = 0; i < 11; i++) printf("%.0a %.1a|", all[i], all[i]); puts("");
    time_t t = 86400 * 400L; char b[300];
    const char *f[] = {"%+", "%v", "%h", "%G", "%V", "%u", "%E|", "%Q", "%P", "%k", "%l", "%s", "%C", "%y", "%g", "%U", "%W", "%w", "%r", "%R", "%T", "%D", "%F", "%e", "%j", "%n", "%t", "%%", "%i", "%-d", "%_d", "%0e", "%Od", "%Ey", "%z", "%Z", "%L", "%f", "%5Y"};
    const char *zones[] = {"UTC", "America/New_York", "America/Sao_Paulo", "Asia/Kolkata", "EST5EDT", "XYZ3", "Nowhere/None", "", "Asia/Tokyo"};
    for (int z = 0; z < 9; z++) {
        setenv("TZ", zones[z], 1); tzset(); struct tm *l = localtime(&t); strftime(b, sizeof b, "%z %Z %c %s", l);
        printf("%s: [%s] [%s] %ld %d; %s %ld %s\n", zones[z], tzname[0], tzname[1], timezone, daylight, b, l->tm_gmtoff, l->tm_zone);
        struct tm *g = gmtime(&t); strftime(b, sizeof b, "%z %Z", g); puts(b);
        time_t s = 1751700000; l = localtime(&s); strftime(b, sizeof b, "%z %Z %c %s", l); puts(b);
    }
    setenv("TZ", "America/New_York", 1); tzset(); t += 50000;
    struct tm *l = localtime(&t);
    for (int i = 0; i < sizeof f / sizeof *f; i++) { b[0] = 0; size_t n = strftime(b, sizeof b, f[i], l); printf("%s=%zu[%s]\n", f[i], n, b); }
    struct tm q; memset(&q, 0, sizeof q); q.tm_zone = 0; strftime(b, sizeof b, "%Z|%z|%c", &q); puts(b); q.tm_isdst = -1; strftime(b, sizeof b, "%Z|%z|%c", &q); puts(b); q.tm_mon = 15; q.tm_wday = 9; strftime(b, sizeof b, "%a %b %A %B", &q); puts(b);
    char *e; printf("%ld ", strtol("0x", &e, 16)); printf("[%s] ", e); printf("%ld ", strtol(" 0b11", &e, 2)); printf("[%s] ", e); printf("%ld ", strtol("0b11", &e, 0)); printf("[%s]\n", e);
    printf("%f ", strtod("0x1.8p1z", &e)); printf("[%s] ", e); printf("%f ", strtod("infinitx", &e)); printf("[%s] ", e); printf("%f ", strtod("nan(12)x", &e)); printf("[%s] ", e); printf("%f ", strtod("1e", &e)); printf("[%s]\n", e);
}
