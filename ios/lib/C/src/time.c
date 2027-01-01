// Clocks, dates, and the zone that the machine is in
#include "kernel.h"
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <unistd.h>

int clock_gettime(clockid_t clock, struct timespec *to) {
    return (int)CALL2(clock_gettime, __own_clock(clock), to);
}
int clock_getres(clockid_t clock, struct timespec *to) {
    return (int)CALL2(clock_getres, __own_clock(clock), to);
}
uint64_t clock_gettime_nsec_np(clockid_t clock) {
    struct timespec t;
    return clock_gettime(clock, &t) ? 0 : t.tv_sec * 1000000000ULL + t.tv_nsec;
}
// Only the stack that asks waits; nothing here cuts it short, so nothing is left.
int nanosleep(const struct timespec *time, struct timespec *left) {
#ifdef __IN_SWIFT
    if (time->tv_sec < 0 || time->tv_nsec < 0 || time->tv_nsec >= 1000000000) {
        errno = EINVAL;
        return -1;
    }
    long me = __native_current(0);
    unsigned long until = __native_time() + time->tv_sec * 1000000000UL + time->tv_nsec;
    do {
        __native_stack(NATIVE_WAKE_AT, me, until);
        __native_stack(NATIVE_PARK, 0, 0);
    } while (__native_time() < until);
    __native_stack(NATIVE_WAKE_AT, me, 0);
    return 0;
#else
    return (int)CALL2(nanosleep, time, left);
#endif
}
int usleep(useconds_t n) {
    struct timespec t = {n / 1000000, n % 1000000 * 1000};
    return nanosleep(&t, 0);
}
unsigned sleep(unsigned n) {
    struct timespec t = {n, 0};
    return nanosleep(&t, &t) ? (unsigned)t.tv_sec : 0;
}
int gettimeofday(struct timeval *to, void *zone) {
    struct timespec t;
    clock_gettime(CLOCK_REALTIME, &t);
    to->tv_sec = t.tv_sec;
    to->tv_usec = (suseconds_t)(t.tv_nsec / 1000);
    return 0;
}
int timespec_get(struct timespec *to, int base) {
    return base == TIME_UTC && !clock_gettime(CLOCK_REALTIME, to) ? base : 0;
}
time_t time(time_t *to) {
    struct timespec t;
    clock_gettime(CLOCK_REALTIME, &t);
    if (to) *to = t.tv_sec;
    return t.tv_sec;
}
clock_t clock(void) {
    struct timespec t;
    clock_gettime(CLOCK_PROCESS_CPUTIME_ID, &t);
    return t.tv_sec * 1000000 + t.tv_nsec / 1000;
}
double difftime(time_t a, time_t b) { return (double)(a - b); }

// ---- days ----

// Days since 1970 of a day of the calendar, whose months count from 0 and may be out of the year
static long days_of(long year, long month, long day) {
    year += month / 12;
    month %= 12;
    if (month < 0) month += 12, year--;
    // Years begin in March, so that a leap day is the last one.
    if (month < 2) year--, month += 10;
    else month -= 2;
    long era = (year >= 0 ? year : year - 399) / 400;
    long in_era = year - era * 400;
    long in_year = (153 * month + 2) / 5 + day - 1;
    return era * 146097 + in_era * 365 + in_era / 4 - in_era / 100 + in_year - 719468;
}

static int fill(long t, struct tm *to) {
    long days = t / 86400, left = t % 86400;
    if (left < 0) left += 86400, days--;
    to->tm_hour = (int)(left / 3600);
    to->tm_min = (int)(left / 60 % 60);
    to->tm_sec = (int)(left % 60);
    long week = (days + 4) % 7;
    to->tm_wday = (int)(week < 0 ? week + 7 : week);
    long from = days + 719468;
    long era = (from >= 0 ? from : from - 146096) / 146097;
    long in_era = from - era * 146097;
    long years = (in_era - in_era / 1460 + in_era / 36524 - in_era / 146096) / 365;
    long in_year = in_era - (365 * years + years / 4 - years / 100);
    long month = (5 * in_year + 2) / 153;
    long year = years + era * 400 + (month >= 10);
    to->tm_mday = (int)(in_year - (153 * month + 2) / 5 + 1);
    to->tm_mon = (int)(month < 10 ? month + 2 : month - 10);
    if (year - 1900 > INT_MAX || year - 1900 < INT_MIN) {
        errno = EOVERFLOW;
        return 0;
    }
    to->tm_year = (int)(year - 1900);
    to->tm_yday = (int)(days - days_of(year, 0, 1));
    return 1;
}

struct tm *gmtime_r(const time_t *t, struct tm *to) {
    if (!fill(*t, to)) return 0;
    to->tm_isdst = 0;
    to->tm_gmtoff = 0;
    to->tm_zone = "UTC";
    return to;
}

static long seconds_of(const struct tm *t) {
    return days_of(t->tm_year + 1900L, t->tm_mon, t->tm_mday) * 86400 + t->tm_hour * 3600L +
           t->tm_min * 60L + t->tm_sec;
}

// Before 1900 there is nothing, once all but the seconds is where it belongs.
static int is_too_old(const struct tm *t) {
    struct tm one = *t;
    one.tm_sec = 0;
    return seconds_of(&one) < -2208988800;
}
time_t timegm(struct tm *t) {
    if (is_too_old(t)) return -1;
    long out = seconds_of(t);
    if (!gmtime_r(&out, t)) return -1;
    return out;
}

// ---- the zone ----

char *tzname[2] = {"UTC", "   "};
long timezone;
int daylight;
// As `timezone`, for the summer
static long altzone;

struct rule {
    // 'M': day `day` of week `week` of month `month`; 'J': day of the year from 1 on, without the
    // leap day; 0: from 0 on
    char kind;
    int month, week, day;
    long time;
};

// A file of the system's: times when the offset changes, which kind each begins, and the kinds. A
// text at the end says how it goes on.
static struct {
    int known;
    const unsigned char *times, *which, *kinds;
    const char *names;
    long count, kind_count;
    // What the text says; `ruled` if there is one, `summer` if it has two offsets
    int ruled, summer;
    long offset[2];
    char name[2][16];
    struct rule from, until;
} zone;

static long four(const unsigned char *p) {
    return (int)((unsigned)p[0] << 24 | (unsigned)p[1] << 16 | (unsigned)p[2] << 8 | p[3]);
}
static long eight(const unsigned char *p) { return four(p) << 32 | (four(p + 4) & 0xffffffffL); }

static const char *rule_name(const char *s, char *to) {
    int n = 0, quoted = *s == '<';
    if (quoted) s++;
    while (*s && (quoted ? *s != '>' : (*s | 32) >= 'a' && (*s | 32) <= 'z')) {
        if (n < 15) to[n++] = *s;
        s++;
    }
    to[n] = 0;
    return *s == '>' ? s + 1 : s;
}

static const char *rule_time(const char *s, long *to) {
    int minus = *s == '-';
    if (*s == '-' || *s == '+') s++;
    long out = 0, unit = 3600;
    for (;; s++, unit /= 60) {
        long x = 0;
        while (*s >= '0' && *s <= '9') x = x * 10 + *s++ - '0';
        out += x * unit;
        if (*s != ':' || unit == 1) break;
    }
    *to = minus ? -out : out;
    return s;
}

static const char *rule_day(const char *s, struct rule *r) {
    int part[3] = {0}, n = 0;
    r->kind = *s == 'M' || *s == 'J' ? *s++ : 0;
    for (;; s++) {
        while (*s >= '0' && *s <= '9') part[n] = part[n] * 10 + *s++ - '0';
        if (*s != '.' || ++n > 2) break;
    }
    r->month = part[0] - 1;
    r->week = part[1];
    r->day = r->kind == 'M' ? part[2] : part[0];
    r->time = 7200;
    if (*s == '/') s = rule_time(s + 1, &r->time);
    return s;
}

// As in `EST5EDT,M3.2.0,M11.1.0`: offsets are to the west.
static int read_rules(const char *s) {
    if (!*s || *s == '\n' || *s == ':') return 0;
    s = rule_name(s, zone.name[0]);
    if (*s != '-' && *s != '+' && (*s < '0' || *s > '9')) return 0;
    long x;
    s = rule_time(s, &x);
    zone.offset[0] = -x;
    zone.summer = *s && *s != '\n';
    zone.ruled = 1;
    if (!zone.summer) return 1;
    s = rule_name(s, zone.name[1]);
    zone.offset[1] = zone.offset[0] + 3600;
    if (*s && *s != ',' && *s != '\n') {
        s = rule_time(s, &x);
        zone.offset[1] = -x;
    }
    if (*s != ',') s = ",M3.2.0,M11.1.0";
    s = rule_day(s + 1, &zone.from);
    if (*s == ',') rule_day(s + 1, &zone.until);
    return 1;
}

static int read_zone(const unsigned char *p) {
    if (memcmp(p, "TZif", 4) || p[4] < '2') return 0;
    // The first part has times of 32 bits; the second one is what counts.
    long skip = 44;
    static const int bytes[6] = {1, 1, 8, 5, 6, 1};
    for (int i = 0; i < 6; i++) skip += four(p + 20 + i * 4) * bytes[i];
    p += skip;
    long utc = four(p + 20), standard = four(p + 24), leaps = four(p + 28);
    zone.count = four(p + 32);
    zone.kind_count = four(p + 36);
    long letters = four(p + 40);
    zone.times = p + 44;
    zone.which = zone.times + zone.count * 8;
    zone.kinds = zone.which + zone.count;
    zone.names = (const char *)zone.kinds + zone.kind_count * 6;
    const char *tail = zone.names + letters + leaps * 12 + standard + utc;
    if (*tail == '\n') read_rules(tail + 1);
    return 1;
}

// One of those that come with blinkrun, whatever the machine has: by its name, or by its path in the machine's folder
static int known_zone(const char *name) {
    static unsigned char kept[8192];
    const char *in = strstr(name, "zoneinfo/");
    if (in) name = in + 9;
    unsigned long n = __native_zone(0, name, strlen(name), kept, sizeof kept);
    return n && n <= sizeof kept && read_zone(kept);
}

// A file that isn't one of those
static int read_file(const char *path) {
    int file = open(path, O_RDONLY | O_CLOEXEC);
    if (file < 0) return 0;
    struct stat s;
    const unsigned char *p = MAP_FAILED;
    if (!fstat(file, &s) && S_ISREG(s.st_mode) && s.st_size > 44) p = mmap(0, s.st_size, PROT_READ, MAP_PRIVATE, file, 0);
    close(file);
    return p != MAP_FAILED && read_zone(p);
}

static void call_zone(int summer, long offset, const char *name) {
    tzname[summer] = (char *)name;
    if (summer) altzone = -offset, daylight = 1;
    else timezone = -offset;
}
static void call_kind(long i) {
    const unsigned char *k = zone.kinds + i * 6;
    call_zone(k[4] != 0, four(k), zone.names + k[5]);
}

void tzset(void) {
    static char last[256] = "\1";
    const char *want = getenv("TZ");
    if (zone.known && !strcmp(last, want ? want : "\1")) return;
    memset(&zone, 0, sizeof zone);
    zone.known = 1;
    strlcpy(last, want ? want : "\1", sizeof last);
    int found = 0;
    if (!want) {
        char path[PATH_MAX];
        long n = readlink("/etc/localtime", path, sizeof path - 1);
        if (n > 0) path[n] = 0, found = known_zone(path);
        if (!found) found = read_file("/etc/localtime");
    } else {
        if (*want == ':') want++;
        found = *want && (known_zone(want) || *want == '/' && read_file(want) || read_rules(want));
    }
    if (!found) strcpy(zone.name[0], "UTC");
    tzname[0] = tzname[1] = "   ";
    timezone = altzone = daylight = 0;
    // The last of each kind that there ever was
    for (long i = 0; i < zone.kind_count; i++) call_kind(i);
    for (long i = 0; i < zone.count; i++) call_kind(zone.which[i]);
    if (zone.ruled || !zone.kind_count) call_zone(0, zone.offset[0], zone.name[0]);
    if (zone.ruled && zone.summer) call_zone(1, zone.offset[1], zone.name[1]);
    if (!daylight) altzone = timezone;
}

// When a rule applies in a year, by the clock on the wall
static long rule_in(const struct rule *r, long year) {
    long out;
    if (r->kind == 'M') {
        long first = days_of(year, r->month, 1);
        long week = (first + 4) % 7;
        if (week < 0) week += 7;
        out = first + (r->day - week + 7) % 7 + (r->week - 1) * 7;
        while (out >= days_of(year, r->month + 1, 1)) out -= 7;
    } else {
        out = days_of(year, 0, 1) + r->day;
        if (r->kind == 'J') {
            int leap = days_of(year, 2, 1) - days_of(year, 1, 1) == 29;
            out += leap && r->day >= 60 ? 0 : -1;
        }
    }
    return out * 86400 + r->time;
}

static void offset_at(long t, long *offset, int *summer, const char **name) {
    if (zone.count && (t < eight(zone.times + (zone.count - 1) * 8) || !zone.ruled)) {
        long low = 0, high = zone.count;
        while (low < high) {
            long middle = (low + high) / 2;
            if (eight(zone.times + middle * 8) <= t) low = middle + 1;
            else high = middle;
        }
        // Before the first change, the first kind that isn't summer's
        long kind = low ? zone.which[low - 1] : 0;
        const unsigned char *k = zone.kinds + kind * 6;
        *offset = four(k);
        *summer = k[4];
        *name = zone.names + k[5];
        return;
    }
    int in_summer = 0;
    if (zone.summer) {
        struct tm at;
        fill(t + zone.offset[0], &at);
        long year = at.tm_year + 1900L;
        long from = rule_in(&zone.from, year) - zone.offset[0];
        long until = rule_in(&zone.until, year) - zone.offset[1];
        in_summer = from < until ? t >= from && t < until : t >= from || t < until;
    }
    if (!zone.ruled && zone.kind_count) {
        *offset = four(zone.kinds);
        *summer = zone.kinds[4];
        *name = zone.names + zone.kinds[5];
        return;
    }
    *offset = zone.offset[in_summer];
    *summer = in_summer;
    *name = zone.name[in_summer];
}

struct tm *localtime_r(const time_t *t, struct tm *to) {
    tzset();
    long offset;
    int summer;
    const char *name;
    offset_at(*t, &offset, &summer, &name);
    if (!fill(*t + offset, to)) return 0;
    to->tm_isdst = summer;
    to->tm_gmtoff = offset;
    to->tm_zone = (char *)name;
    return to;
}

time_t mktime(struct tm *t) {
    tzset();
    if (is_too_old(t)) {
        if (t->tm_isdst < 0) t->tm_isdst = 0;
        return -1;
    }
    long wall = seconds_of(t), offset, other;
    int summer;
    const char *name;
    // The offset a day before, and that of a day after: one of the two is right.
    offset_at(wall - 86400, &offset, &summer, &name);
    offset_at(wall + 86400, &other, &summer, &name);
    long out = wall - offset;
    if (offset != other) {
        long a, b;
        offset_at(wall - offset, &a, &summer, &name);
        offset_at(wall - other, &b, &summer, &name);
        if (a != offset && b == other) out = wall - other;
    }
    // Who says that it is summer, or that it isn't, means the clock of then.
    if (t->tm_isdst >= 0 && daylight) {
        offset_at(out, &offset, &summer, &name);
        if (summer != (t->tm_isdst > 0) || out + offset != wall) out = wall + (t->tm_isdst ? altzone : timezone);
    }
    if (!localtime_r(&out, t)) return -1;
    return out;
}

static struct tm shared;
struct tm *gmtime(const time_t *t) { return gmtime_r(t, &shared); }
struct tm *localtime(const time_t *t) { return localtime_r(t, &shared); }

// ---- as text ----

static const char days[] = "SunMonTueWedThuFriSat";
static const char months[] = "JanFebMarAprMayJunJulAugSepOctNovDec";
static const char *const long_days[] = {"Sunday", "Monday", "Tuesday", "Wednesday",
                                        "Thursday", "Friday", "Saturday"};
static const char *const long_months[] = {"January", "February", "March", "April",
                                          "May", "June", "July", "August",
                                          "September", "October", "November", "December"};

// A year as it is written: the hundreds, and two digits; what is before the year 0 says so in front
static char *year_text(char *to, long year, int hundreds, int rest) {
    long top = year / 100, two = year % 100;
    *to = 0;
    if (hundreds) sprintf(to, !top && two < 0 ? "-0" : "%02ld", top);
    if (rest) sprintf(to + strlen(to), "%02ld", two < 0 ? -two : two);
    return to;
}

#define IN(x, count) ((x) >= 0 && (x) < (count))
char *asctime_r(const struct tm *t, char *to) {
    long year = t->tm_year + 1900L;
    char last[24];
    sprintf(to, year > 9999 || year < -999 ? "%.3s %.3s%3d %.2d:%.2d:%.2d     %s\n" : "%.3s %.3s%3d %.2d:%.2d:%.2d %s\n",
            IN(t->tm_wday, 7) ? days + t->tm_wday * 3 : "???", IN(t->tm_mon, 12) ? months + t->tm_mon * 3 : "???", t->tm_mday, t->tm_hour, t->tm_min,
            t->tm_sec, year_text(last, year, 1, 1));
    return to;
}
char *asctime(const struct tm *t) {
    static char text[64];
    return asctime_r(t, text);
}
char *ctime_r(const time_t *t, char *to) {
    struct tm at;
    return localtime_r(t, &at) ? asctime_r(&at, to) : 0;
}
char *ctime(const time_t *t) { return asctime(localtime(t)); }

// The week of the year as ISO counts it, and the year that it is of
static int iso_week(const struct tm *t, long *year) {
    int week_day = (t->tm_wday + 6) % 7;
    int week = (t->tm_yday - week_day + 10) / 7;
    *year = t->tm_year + 1900L;
    if (week < 1) {
        --*year;
        long all = days_of(*year + 1, 0, 1) - days_of(*year, 0, 1);
        week = (int)((t->tm_yday + all - week_day + 10) / 7);
    } else if (week == 53) {
        long all = days_of(*year + 1, 0, 1) - days_of(*year, 0, 1);
        if (all - t->tm_yday <= 3 - week_day) {
            week = 1;
            ++*year;
        }
    }
    return week;
}

size_t strftime(char *to, size_t room, const char *f, const struct tm *t) {
    size_t n = 0;
    char text[256];
    for (; *f; f++) {
        if (*f != '%') {
            if (n + 1 >= room) return 0;
            to[n++] = *f;
            continue;
        }
        f++;
        char pad = 0;
        if (*f == '-' || *f == '_' || *f == '0') pad = *f++;
        if (*f == 'E' || *f == 'O') f++;
        long year = t->tm_year + 1900L;
        int hour = t->tm_hour % 12 ? t->tm_hour % 12 : 12;
        const char *inner = 0;
        long x = -1;
        int digits = 2;
        char fill_with = '0';
        *text = 0;
        switch (*f) {
        case 'a': snprintf(text, sizeof text, "%.3s", IN(t->tm_wday, 7) ? long_days[t->tm_wday] : "?"); break;
        case 'A': strcpy(text, IN(t->tm_wday, 7) ? long_days[t->tm_wday] : "?"); break;
        case 'h':
        case 'b': snprintf(text, sizeof text, "%.3s", IN(t->tm_mon, 12) ? long_months[t->tm_mon] : "?"); break;
        case 'B': strcpy(text, IN(t->tm_mon, 12) ? long_months[t->tm_mon] : "?"); break;
        case '+': inner = "%a %b %e %H:%M:%S %Z %Y"; break;
        case 'v': inner = "%e-%b-%Y"; break;
        case 'c': inner = "%a %b %e %H:%M:%S %Y"; break;
        case 'C': year_text(text, year, 1, 0); break;
        case 'd': x = t->tm_mday; break;
        case 'D':
        case 'x': inner = "%m/%d/%y"; break;
        case 'e': x = t->tm_mday, fill_with = ' '; break;
        case 'F': inner = "%Y-%m-%d"; break;
        case 'g':
        case 'G':
            iso_week(t, &year);
            year_text(text, year, *f == 'G', 1);
            break;
        case 'H': x = t->tm_hour; break;
        case 'I': x = hour; break;
        case 'j': x = t->tm_yday + 1, digits = 3; break;
        case 'k': x = t->tm_hour, fill_with = ' '; break;
        case 'l': x = hour, fill_with = ' '; break;
        case 'm': x = t->tm_mon + 1; break;
        case 'M': x = t->tm_min; break;
        case 'n': strcpy(text, "\n"); break;
        case 'p': strcpy(text, t->tm_hour < 12 ? "AM" : "PM"); break;
        case 'r': inner = "%I:%M:%S %p"; break;
        case 'R': inner = "%H:%M"; break;
        case 's': {
            struct tm copy = *t;
            snprintf(text, sizeof text, "%ld", mktime(&copy));
            break;
        }
        case 'S': x = t->tm_sec; break;
        case 't': strcpy(text, "\t"); break;
        case 'T':
        case 'X': inner = "%H:%M:%S"; break;
        case 'u': x = t->tm_wday ? t->tm_wday : 7, digits = 1; break;
        case 'U': x = (t->tm_yday + 7 - t->tm_wday) / 7; break;
        case 'V': {
            long of;
            x = iso_week(t, &of);
            break;
        }
        case 'w': x = t->tm_wday, digits = 1; break;
        case 'W': x = (t->tm_yday + 7 - (t->tm_wday + 6) % 7) / 7; break;
        case 'y': year_text(text, year, 0, 1); break;
        case 'Y': year_text(text, year, 1, 1); break;
        case 'z': {
            // That of the zone now, whatever the date's own is
            if (t->tm_isdst < 0) break;
            long by = -(t->tm_isdst ? altzone : timezone) / 60;
            char sign = by < 0 ? '-' : '+';
            if (by < 0) by = -by;
            snprintf(text, sizeof text, "%c%02ld%02ld", sign, by / 60, by % 60);
            break;
        }
        case 'Z': snprintf(text, sizeof text, "%s", t->tm_zone ? t->tm_zone : t->tm_isdst < 0 ? "" : tzname[t->tm_isdst != 0]); break;
        case '%': strcpy(text, "%"); break;
        case 0: f--; break;
        default: text[0] = *f, text[1] = 0;
        }
        if (inner) {
            strftime(text, sizeof text, inner, t);
        } else if (x >= 0) {
            if (pad == '_') fill_with = ' ';
            if (pad == '0') fill_with = '0';
            if (pad == '-') digits = 1;
            snprintf(text, sizeof text, fill_with == ' ' ? "%*ld" : "%0*ld", digits, x);
        }
        size_t k = strlen(text);
        if (n + k >= room) return 0;
        memcpy(to + n, text, k);
        n += k;
    }
    if (n < room) to[n] = 0;
    return n;
}
