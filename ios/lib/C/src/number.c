// Numbers out of texts, sorting, chance, and the arithmetic of `stdlib.h`
#include "native.h"
#include <ctype.h>
#include <errno.h>
#include <inttypes.h>
#include <limits.h>
#include <math.h>
#include <stdlib.h>
#include <string.h>
#include <sys/random.h>
#include <float.h>

// The digits of a whole number: `*over` says whether it didn't fit into 64 bits.
static unsigned long digits(const char *s, char **end, int base, int *minus, int *over) {
    const char *begin = s;
    *minus = *over = 0;
    if (base < 0 || base == 1 || base > 36) {
        if (end) *end = (char *)s;
        errno = EINVAL;
        return 0;
    }
    while (isspace((unsigned char)*s)) s++;
    *minus = *s == '-';
    if (*s == '-' || *s == '+') s++;
    if ((!base || base == 16) && *s == '0' && (s[1] | 32) == 'x' && isxdigit((unsigned char)s[2])) {
        s += 2;
        base = 16;
    }
    if (!base) base = *s == '0' ? 8 : 10;
    unsigned long out = 0;
    int some = 0;
    for (;; s++, some = 1) {
        int c = (unsigned char)*s, d;
        if (isdigit(c)) d = c - '0';
        else if (isalpha(c)) d = (c | 32) - 'a' + 10;
        else break;
        if (d >= base) break;
        if (__builtin_mul_overflow(out, (unsigned long)base, &out)) *over = 1;
        if (__builtin_add_overflow(out, (unsigned long)d, &out)) *over = 1;
    }
    if (end) *end = (char *)(some ? s : begin);
    if (!some) errno = EINVAL;
    return out;
}

long strtol(const char *s, char **end, int base) {
    int minus, over;
    unsigned long x = digits(s, end, base, &minus, &over);
    if (over || x > (unsigned long)LONG_MAX + minus) {
        errno = ERANGE;
        return minus ? LONG_MIN : LONG_MAX;
    }
    return minus ? -x : x;
}

unsigned long strtoul(const char *s, char **end, int base) {
    int minus, over;
    unsigned long x = digits(s, end, base, &minus, &over);
    if (over) {
        errno = ERANGE;
        return ULONG_MAX;
    }
    return minus ? -x : x;
}

long long strtoll(const char *s, char **end, int base) { return strtol(s, end, base); }
unsigned long long strtoull(const char *s, char **end, int base) { return strtoul(s, end, base); }
intmax_t strtoimax(const char *s, char **end, int base) { return strtol(s, end, base); }
uintmax_t strtoumax(const char *s, char **end, int base) { return strtoul(s, end, base); }
int atoi(const char *s) { return (int)strtol(s, 0, 10); }
long atol(const char *s) { return strtol(s, 0, 10); }
long long atoll(const char *s) { return strtol(s, 0, 10); }

// `0x1.8p3`, after the `0x`
static const char *hex_float(const char *s, double *out) {
    unsigned long bits = 0;
    int by = 0, some = 0, point = 0, rest = 0;
    for (;; s++) {
        int c = (unsigned char)*s;
        if (c == '.' && !point) {
            point = 1;
            continue;
        }
        if (!isxdigit(c)) break;
        some = 1;
        int d = isdigit(c) ? c - '0' : (c | 32) - 'a' + 10;
        if (bits >> 59) {
            // What no longer fits only matters for how it is rounded.
            rest |= d;
            by += 4;
        } else {
            bits = bits << 4 | d;
        }
        if (point) by -= 4;
    }
    if (!some) return 0;
    if ((*s | 32) == 'p') {
        char *end;
        int had = errno;
        long e = strtol(s + 1, &end, 10);
        errno = had;
        if (end != s + 1 && !isspace((unsigned char)s[1])) {
            by += e > 100000 ? 100000 : e < -100000 ? -100000 : (int)e;
            s = end;
        }
    }
    double all = (double)(bits | (rest != 0));
    *out = ldexp(all, by);
    // Only where something was lost: a small number that fits is no error.
    if (*out == HUGE_VAL || (*out < DBL_MIN && ldexp(*out, -by) != all)) errno = ERANGE;
    return s;
}

static int is_word(const char *s, const char *word) { return !strncasecmp(s, word, strlen(word)); }

static double real(const char *s, char **end, int single) {
    const char *begin = s;
    while (isspace((unsigned char)*s)) s++;
    int minus = *s == '-';
    if (*s == '-' || *s == '+') s++;
    double x = 0;
    if (is_word(s, "inf")) {
        s += is_word(s, "infinity") ? 8 : 3;
        x = HUGE_VAL;
    } else if (is_word(s, "nan")) {
        s += 3;
        x = __builtin_nan("");
        if (*s == '(') {
            const char *at = s + 1;
            while (isalnum((unsigned char)*at) || *at == '_') at++;
            if (*at == ')') s = at + 1;
        }
    } else {
        const char *hex = 0;
        if (*s == '0' && (s[1] | 32) == 'x') hex = hex_float(s + 2, &x);
        if (hex) {
            s = hex;
        } else {
            const char *from = s;
            int some = 0;
            while (isdigit((unsigned char)*s)) s++, some = 1;
            const char *point = __numbers()->point, *dot = 0;
            if (!strncmp(s, point, strlen(point))) {
                dot = s;
                s += strlen(point);
                while (isdigit((unsigned char)*s)) s++, some = 1;
            }
            if (!some) {
                if (end) *end = (char *)begin;
                return 0;
            }
            if ((*s | 32) == 'e') {
                const char *at = s + 1;
                if (*at == '-' || *at == '+') at++;
                if (isdigit((unsigned char)*at)) {
                    while (isdigit((unsigned char)*at)) at++;
                    s = at;
                }
            }
            union { unsigned long bits; double x; float f; } u;
            if (dot && *point != '.') {
                char *plain = malloc(s - from + 1);
                long before = dot - from, after = s - dot - strlen(point);
                memcpy(plain, from, before);
                plain[before] = '.';
                memcpy(plain + before + 1, dot + strlen(point), after);
                u.bits = __native_parse(plain, before + 1 + after, single);
                free(plain);
            } else {
                u.bits = __native_parse(from, s - from, single);
            }
            x = single ? u.f : u.x;
            if (x == HUGE_VAL || x < (single ? FLT_MIN : DBL_MIN)) {
                // Whether it was a zero: no digit of it is another one
                int zero = 1;
                for (const char *at = from; at < s && (*at | 32) != 'e'; at++) {
                    if (*at >= '1' && *at <= '9') zero = 0;
                }
                if (!zero) errno = ERANGE;
            }
        }
    }
    if (end) *end = (char *)s;
    return minus ? -x : x;
}

double strtod(const char *s, char **end) { return real(s, end, 0); }
float strtof(const char *s, char **end) { return (float)real(s, end, 1); }
long double strtold(const char *s, char **end) { return real(s, end, 0); }
double atof(const char *s) { return real(s, 0, 0); }

int abs(int x) { return x < 0 ? -x : x; }
long labs(long x) { return x < 0 ? -x : x; }
long long llabs(long long x) { return x < 0 ? -x : x; }
intmax_t imaxabs(intmax_t x) { return x < 0 ? -x : x; }
div_t div(int a, int b) { return (div_t){a / b, a % b}; }
ldiv_t ldiv(long a, long b) { return (ldiv_t){a / b, a % b}; }
lldiv_t lldiv(long long a, long long b) { return (lldiv_t){a / b, a % b}; }
imaxdiv_t imaxdiv(intmax_t a, intmax_t b) { return (imaxdiv_t){a / b, a % b}; }

// ---- sorting ----

typedef int (*order)(const void *, const void *);

void *bsearch(const void *key, const void *list, size_t count, size_t size, order compare) {
    size_t low = 0;
    while (low < count) {
        size_t middle = low + (count - low) / 2;
        const void *at = (const char *)list + middle * size;
        int c = compare(key, at);
        if (!c) return (void *)at;
        if (c < 0) count = middle;
        else low = middle + 1;
    }
    return 0;
}

static void merge(char *list, char *spare, size_t count, size_t size, order compare) {
    if (count <= 6) {
        for (size_t i = 1; i < count; i++) {
            size_t k = i;
            while (k && compare(list + (k - 1) * size, list + i * size) > 0) k--;
            if (k == i) continue;
            memcpy(spare, list + i * size, size);
            memmove(list + (k + 1) * size, list + k * size, (i - k) * size);
            memcpy(list + k * size, spare, size);
        }
        return;
    }
    size_t half = count / 2;
    merge(list, spare, half, size, compare);
    merge(list + half * size, spare, count - half, size, compare);
    if (compare(list + (half - 1) * size, list + half * size) <= 0) return;
    memcpy(spare, list, half * size);
    char *a = spare, *a_end = spare + half * size, *to = list;
    char *b = list + half * size, *b_end = list + count * size;
    while (a < a_end && b < b_end) {
        char **least = compare(a, b) <= 0 ? &a : &b;
        memcpy(to, *least, size);
        *least += size;
        to += size;
    }
    memcpy(to, a, a_end - a);
}

// It keeps equal ones in their order, as that of the C library of most systems does.
void qsort(void *list, size_t count, size_t size, order compare) {
    if (count < 2 || !size) return;
    size_t room = count <= 6 ? size : count / 2 * size;
    if (room < size) room = size;
    char near[512];
    char *spare = room <= sizeof near ? near : malloc(room);
    if (!spare) abort();
    merge(list, spare, count, size, compare);
    if (spare != near) free(spare);
}

// ---- chance ----

// The next of a row of numbers up to 2^31 - 1
static unsigned next_of(unsigned x) {
    if (!x) x = 123459876;
    return (unsigned)(x * 16807UL % 2147483647);
}

int rand_r(unsigned *at) { return (int)(*at = next_of(*at)); }

static unsigned seed = 1;
int rand(void) { return rand_r(&seed); }
void srand(unsigned x) { seed = x; }

// Each is the sum of the ones 31 and 3 before it, without its last bit.
static unsigned row[31];
static int row_at = -1;

long random(void) {
    if (row_at < 0) srandom(1);
    unsigned *to = &row[row_at];
    *to += row[row_at < 3 ? row_at + 28 : row_at - 3];
    row_at = (row_at + 1) % 31;
    return *to >> 1;
}

void srandom(unsigned x) {
    row[0] = x;
    for (int i = 1; i < 31; i++) row[i] = next_of(row[i - 1]);
    // Which is added to which begins three further.
    row_at = 3;
    for (int i = 0; i < 310; i++) random();
}

static unsigned long wide_seed = 0x1234abcd330e;
void srand48(long x) { wide_seed = ((unsigned long)x & 0xffffffff) << 16 | 0x330e; }
static unsigned long wide(void) { return wide_seed = (wide_seed * 0x5deece66d + 11) & 0xffffffffffff; }
double drand48(void) { return (double)wide() / 281474976710656.0; }
long lrand48(void) { return (long)(wide() >> 17); }
long mrand48(void) { return (long)(int)(wide() >> 16); }
// The same, with the last number kept by who asks
static unsigned long wide_of(unsigned short at[3]) {
    unsigned long x = (((unsigned long)at[2] << 32 | (unsigned long)at[1] << 16 | at[0]) * 0x5deece66d + 11) & 0xffffffffffff;
    for (int i = 0; i < 3; i++) at[i] = (unsigned short)(x >> 16 * i);
    return x;
}
double erand48(unsigned short at[3]) { return (double)wide_of(at) / 281474976710656.0; }
long nrand48(unsigned short at[3]) { return (long)(wide_of(at) >> 17); }
long jrand48(unsigned short at[3]) { return (long)(int)(wide_of(at) >> 16); }
unsigned short *seed48(unsigned short to[3]) {
    static unsigned short had[3];
    for (int i = 0; i < 3; i++) had[i] = (unsigned short)(wide_seed >> 16 * i);
    wide_seed = (unsigned long)to[2] << 32 | (unsigned long)to[1] << 16 | to[0];
    return had;
}

void arc4random_buf(void *to, size_t n) {
    while (n) {
        size_t some = n < 256 ? n : 256;
        if (getentropy(to, some)) abort();
        to = (char *)to + some;
        n -= some;
    }
}

unsigned arc4random(void) {
    unsigned x;
    arc4random_buf(&x, sizeof x);
    return x;
}

unsigned arc4random_uniform(unsigned below) {
    if (below < 2) return 0;
    unsigned least = -below % below, x;
    do x = arc4random(); while (x < least);
    return x % below;
}
