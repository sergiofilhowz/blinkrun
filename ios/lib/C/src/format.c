// `printf` and its family: everything goes through one function, that hands on pieces of text.
#include "file.h"
#include "native.h"
#include <errno.h>
#include <limits.h>
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

struct out {
    // Into memory, as long as there is room; or to a file
    char *to;
    size_t room;
    FILE *file;
    size_t count;
};

static void put(struct out *o, const char *s, size_t n) {
    if (o->file) {
        fwrite(s, 1, n, o->file);
    } else if (o->count < o->room) {
        size_t k = o->room - o->count;
        memcpy(o->to + o->count, s, n < k ? n : k);
    }
    o->count += n;
}

static void fill(struct out *o, char c, long n) {
    char some[32];
    if (n <= 0) return;
    memset(some, c, sizeof some);
    for (; n > 32; n -= 32) put(o, some, 32);
    put(o, some, n);
}

struct spec {
    int minus, plus, space, hash, zero, apart;
    long width, digits;
};

static void put_wide(struct out *o, struct spec *s, const wchar_t *text) {
    char some[4];
    long n = 0;
    if (!text) text = L"(null)";
    const wchar_t *end = text;
    for (; *end; end++) {
        int k = wctomb(some, *end);
        if (k < 0 || (s->digits >= 0 && n + k > s->digits)) break;
        n += k;
    }
    if (!s->minus) fill(o, ' ', s->width - n);
    for (; text < end; text++) put(o, some, wctomb(some, *text));
    if (s->minus) fill(o, ' ', s->width - n);
}

// How many of a language's signs go between `n` digits
static long gaps(struct spec *s, long n) {
    const char *size = __numbers()->sizes;
    long all = 0;
    if (!s->apart || !*size) return 0;
    for (; n > *size; all++) {
        n -= *size;
        if (size[1]) size++;
    }
    return all;
}
// `n` digits, of which those after `there` are zeros, and what goes between them
static void put_apart(struct out *o, struct spec *s, const char *text, long there, long n) {
    const struct numbers *how = __numbers();
    for (long all = gaps(s, n); n; all--) {
        // How many are after the next sign
        long rest = 0;
        for (long i = 0; i < all; i++) rest += how->sizes[i < (long)strlen(how->sizes) ? i : (long)strlen(how->sizes) - 1];
        long some = n - rest, real = some < there ? some : there;
        put(o, text, real);
        fill(o, '0', some - real);
        text += real, there -= real, n = rest;
        if (all) put(o, how->by, strlen(how->by));
    }
}

// A number, after its sign or `0x`: zeros or blanks go where they belong.
static void put_number(struct out *o, struct spec *s, const char *sign, const char *text, long n,
                       long zeros) {
    long before = strlen(sign);
    long left = s->width - before - n - (zeros > 0 ? zeros : 0) - gaps(s, n) * (long)strlen(__numbers()->by);
    if (!s->minus && !s->zero) fill(o, ' ', left);
    put(o, sign, before);
    if (!s->minus && s->zero) fill(o, '0', left);
    fill(o, '0', zeros);
    put_apart(o, s, text, n, n);
    if (s->minus) fill(o, ' ', left);
}

static void put_whole(struct out *o, struct spec *s, uint64_t x, const char *sign, int base,
                      int upper) {
    char text[72];
    char *end = text + sizeof text, *at = end;
    const char *letters = upper ? "0123456789ABCDEF" : "0123456789abcdef";
    char prefix[3] = {0};
    if (base == 16 && s->hash && x) {
        prefix[0] = '0';
        prefix[1] = upper ? 'X' : 'x';
        sign = prefix;
    }
    if (base == 10) {
        for (; x >= 100; x /= 100) {
            unsigned two = x % 100;
            *--at = (char)('0' + two % 10);
            *--at = (char)('0' + two / 10);
        }
        for (; x; x /= 10) *--at = (char)('0' + x % 10);
    } else {
        int bits = base == 16 ? 4 : 3;
        for (; x; x >>= bits) *--at = letters[x & (base - 1)];
    }
    long n = end - at, zeros = 0;
    if (s->digits >= 0) {
        s->zero = 0;
        zeros = s->digits - n;
    } else if (!n) {
        *--at = '0';
        n = 1;
    }
    if (base != 10) s->apart = 0;
    if (base == 8 && s->hash && zeros <= 0 && (!n || *at != '0')) zeros = 1;
    put_number(o, s, sign, at, n, zeros);
}

// ---- numbers with a point ----

// A `double` as whole decimal digits, nine to each part: all of them, as there are at most 767 that
// aren't 0. `point` is how many parts there are before the point.
struct decimal {
    uint32_t part[130];
    int count, point;
};

static void make_decimal(struct decimal *d, double x) {
    union { double x; uint64_t bits; } u = {x};
    int e = (int)(u.bits >> 52 & 0x7ff);
    uint64_t m = u.bits & 0xfffffffffffffUL;
    if (e) m |= 1UL << 52;
    else e = 1;
    e -= 1075;
    // The lowest part first, while it grows
    uint32_t *p = d->part;
    int n = 0;
    if (e >= 0) {
        for (; m; m /= 1000000000) p[n++] = (uint32_t)(m % 1000000000);
        while (e > 0) {
            int by = e < 29 ? e : 29;
            uint64_t over = 0;
            for (int i = 0; i < n; i++) {
                over += (uint64_t)p[i] << by;
                p[i] = (uint32_t)(over % 1000000000);
                over /= 1000000000;
            }
            if (over) p[n++] = (uint32_t)over;
            e -= by;
        }
        for (int i = 0, k = n - 1; i < k; i++, k--) {
            uint32_t t = p[i];
            p[i] = p[k];
            p[k] = t;
        }
        d->count = d->point = n;
        return;
    }
    // The highest part first: halved as often as it takes, with new parts after the point
    while (!(m & 1) && e < 0 && m) m >>= 1, e++;
    uint32_t whole[3];
    int k = 0;
    for (; m; m /= 1000000000) whole[k++] = (uint32_t)(m % 1000000000);
    while (k) p[n++] = whole[--k];
    d->point = n;
    int first = 0;
    while (e < 0) {
        int by = -e < 9 ? -e : 9;
        uint32_t rest = 0;
        for (int i = first; i < n; i++) {
            uint32_t was = p[i];
            p[i] = (was >> by) + rest;
            rest = (1000000000u >> by) * (was & ((1u << by) - 1));
        }
        if (rest) p[n++] = rest;
        e += by;
    }
    d->count = n;
}

// Digits after `keep` of the first `n` go, and the last one that stays is rounded to the nearest,
// to the even one from halfway. Whether it became one digit longer
static int round_at(char *text, long keep, long n) {
    if (keep >= n) return 0;
    int up = 0;
    if (keep >= 0) {
        if (text[keep] > '5') {
            up = 1;
        } else if (text[keep] == '5') {
            for (long i = keep + 1; i < n && !up; i++) up = text[i] != '0';
            if (!up) up = keep > 0 && (text[keep - 1] - '0') % 2;
        }
    }
    if (!up) return 0;
    for (long i = keep - 1; i >= 0; i--) {
        if (text[i] != '9') {
            text[i]++;
            return 0;
        }
        text[i] = '0';
    }
    memmove(text + 1, text, keep > 0 ? keep : 0);
    text[0] = '1';
    return 1;
}

static void put_hex_real(struct out *o, struct spec *s, double x, const char *sign, int upper) {
    union { double x; uint64_t bits; } u = {x};
    int e = (int)(u.bits >> 52 & 0x7ff);
    uint64_t m = u.bits & 0xfffffffffffffUL;
    if (e) m |= 1UL << 52, e -= 1023;
    else if (m) {
        // The first digit is always 1.
        int by = __builtin_clzl(m) - 11;
        m <<= by;
        e = -1022 - by;
    }
    if (s->digits >= 0 && s->digits < 13) {
        // Apple's looks at two digits of those that go: more than 8 goes up, and so does 8 before an odd one.
        int gone = 52 - (int)s->digits * 4, first = (int)(m >> (gone - 4) & 15), second = gone > 4 ? (int)(m >> (gone - 8) & 15) : 0;
        m >>= gone;
        if (first > 8 || (first == 8 && (second & 1))) m++;
        m <<= gone;
    }
    const char *letters = upper ? "0123456789ABCDEF" : "0123456789abcdef";
    char text[64];
    int n = 0;
    text[n++] = (char)('0' + (m >> 52));
    m &= 0xfffffffffffffUL;
    if (m || s->digits > 0 || s->hash) {
        strcpy(text + n, __numbers()->point);
        n += strlen(text + n);
    }
    long some = 0;
    while (m || some < (s->digits < 13 ? s->digits : 13)) {
        text[n++] = letters[m >> 48 & 15];
        m = m << 4 & 0xfffffffffffffUL;
        some++;
    }
    char tail[8];
    int k = 0;
    tail[k++] = upper ? 'P' : 'p';
    tail[k++] = e < 0 ? '-' : '+';
    unsigned a = e < 0 ? -e : e;
    if (a >= 1000) tail[k++] = (char)('0' + a / 1000);
    if (a >= 100) tail[k++] = (char)('0' + a / 100 % 10);
    if (a >= 10) tail[k++] = (char)('0' + a / 10 % 10);
    tail[k++] = (char)('0' + a % 10);
    char before[4];
    strcpy(before, sign);
    strcat(before, upper ? "0X" : "0x");
    long zeros = s->digits > some ? s->digits - some : 0;
    long left = s->width - strlen(before) - n - zeros - k;
    if (!s->minus && !s->zero) fill(o, ' ', left);
    put(o, before, strlen(before));
    if (!s->minus && s->zero) fill(o, '0', left);
    put(o, text, n);
    fill(o, '0', zeros);
    put(o, tail, k);
    if (s->minus) fill(o, ' ', left);
}

static void put_real(struct out *o, struct spec *s, double x, char how) {
    const char *point_sign = __numbers()->point;
    int upper = how < 'a';
    how |= 32;
    const char *sign = s->plus ? "+" : s->space ? " " : "";
    if (signbit(x)) {
        sign = "-";
        x = -x;
    }
    if (!isfinite(x)) {
        const char *text = isnan(x) ? (upper ? "NAN" : "nan") : (upper ? "INF" : "inf");
        s->zero = s->apart = 0;
        put_number(o, s, sign, text, 3, 0);
        return;
    }
    if (how == 'a') {
        put_hex_real(o, s, x, sign, upper);
        return;
    }
    long want = s->digits < 0 ? 6 : s->digits;
    struct decimal d;
    make_decimal(&d, x);
    // All digits, with one free place before them
    char text[1200];
    char *digits = text + 1;
    long n = 0;
    for (int i = 0; i < d.count; i++) {
        uint32_t p = d.part[i];
        for (int k = 8; k >= 0; k--) {
            digits[n + k] = (char)('0' + p % 10);
            p /= 10;
        }
        n += 9;
    }
    // Where the point is, counted from the first digit that isn't 0
    long point = d.point * 9;
    while (n && *digits == '0') digits++, n--, point--;
    if (!n) point = 1;
    int e_form = how == 'e';
    long after = want;
    if (how == 'g') {
        if (!want) want = 1;
        if (n > want) {
            point += round_at(digits, want, n);
            n = want;
        }
        e_form = point - 1 < -4 || point - 1 >= want;
        after = e_form ? want - 1 : want - point;
        if (!s->hash) {
            // The zeros at the end go.
            while (n && digits[n - 1] == '0') n--;
            long there = e_form ? n - 1 : n - point;
            if (there < 0) there = 0;
            if (after > there) after = there;
        }
    }
    if (e_form) {
        if (how == 'e' && n > want + 1) {
            point += round_at(digits, want + 1, n);
            n = want + 1;
        }
        long e = point - 1;
        char tail[8];
        int k = 0;
        tail[k++] = upper ? 'E' : 'e';
        tail[k++] = e < 0 ? '-' : '+';
        unsigned a = (unsigned)(e < 0 ? -e : e);
        if (a >= 100) tail[k++] = (char)('0' + a / 100);
        tail[k++] = (char)('0' + a / 10 % 10);
        tail[k++] = (char)('0' + a % 10);
        int dot = after > 0 || s->hash;
        long left = s->width - (long)strlen(sign) - 1 - dot * (long)strlen(point_sign) - after - k;
        if (!s->minus && !s->zero) fill(o, ' ', left);
        put(o, sign, strlen(sign));
        if (!s->minus && s->zero) fill(o, '0', left);
        put(o, n ? digits : "0", 1);
        if (dot) put(o, point_sign, strlen(point_sign));
        long some = n > 1 ? n - 1 : 0;
        if (some > after) some = after;
        put(o, digits + 1, some);
        fill(o, '0', after - some);
        put(o, tail, k);
        if (s->minus) fill(o, ' ', left);
        return;
    }
    if (how == 'f' && n > point + after) {
        long keep = point + after;
        int longer = round_at(digits, keep, n);
        point += longer;
        n = keep < 0 ? 0 : keep + longer;
        if (!n) point = 1;
    }
    long before = point > 0 ? point : 1;
    int dot = after > 0 || s->hash;
    long left = s->width - (long)strlen(sign) - before - gaps(s, before) * (long)strlen(__numbers()->by) - dot * (long)strlen(point_sign) - after;
    if (!s->minus && !s->zero) fill(o, ' ', left);
    put(o, sign, strlen(sign));
    if (!s->minus && s->zero) fill(o, '0', left);
    if (point > 0) {
        put_apart(o, s, digits, n < point ? n : point, point);
    } else {
        put(o, "0", 1);
    }
    if (dot) put(o, point_sign, strlen(point_sign));
    long zeros = point < 0 ? -point : 0;
    if (zeros > after) zeros = after;
    fill(o, '0', zeros);
    long from = point > 0 ? point : 0;
    long some = n > from ? n - from : 0;
    if (some > after - zeros) some = after - zeros;
    put(o, digits + from, some);
    fill(o, '0', after - zeros - some);
    if (s->minus) fill(o, ' ', left);
}

// ---- the format ----

static long number_at(const char **at) {
    long n = 0;
    for (; **at >= '0' && **at <= '9'; ++*at) {
        n = n * 10 + (**at - '0');
        if (n > INT_MAX) n = INT_MAX;
    }
    return n;
}

static int is_place(const char *f) {
    while (*f >= '0' && *f <= '9') f++;
    return *f == '$';
}

static int format(struct out *o, const char *f, va_list more) {
    int error = errno;
    va_list all, one;
    va_copy(all, more);
    while (*f) {
        const char *from = f;
        while (*f && *f != '%') f++;
        if (f != from) put(o, from, f - from);
        if (!*f) break;
        if (*++f == '%') {
            put(o, "%", 1);
            f++;
            continue;
        }
        // `%2$s` is the second one; all of them take the same room here.
        int by_place = is_place(f);
        if (by_place) {
            long n = number_at(&f);
            f++;
            va_copy(one, all);
            while (--n > 0) (void)va_arg(one, long);
        }
        struct spec s = {.digits = -1};
        for (;; f++) {
            if (*f == '-') s.minus = 1;
            else if (*f == '+') s.plus = 1;
            else if (*f == ' ') s.space = 1;
            else if (*f == '#') s.hash = 1;
            else if (*f == '0') s.zero = 1;
            else if (*f == '\'') s.apart = 1;
            else break;
        }
#define NEXT(type) (by_place ? va_arg(one, type) : va_arg(more, type))
        if (*f == '*') {
            f++;
            if (is_place(f)) {
                long n = number_at(&f);
                f++;
                va_list w;
                va_copy(w, all);
                while (--n > 0) (void)va_arg(w, long);
                s.width = va_arg(w, int);
            } else {
                s.width = va_arg(more, int);
            }
            if (s.width < 0) {
                s.minus = 1;
                s.width = -s.width;
            }
        } else {
            s.width = number_at(&f);
        }
        if (*f == '.') {
            if (*++f == '*') {
                f++;
                if (is_place(f)) {
                    long n = number_at(&f);
                    f++;
                    va_list w;
                    va_copy(w, all);
                    while (--n > 0) (void)va_arg(w, long);
                    s.digits = va_arg(w, int);
                } else {
                    s.digits = va_arg(more, int);
                }
            } else {
                s.digits = number_at(&f);
            }
        }
        int size = 4;
        for (;; f++) {
            if (*f == 'h') size = size == 4 ? 2 : 1;
            else if (*f == 'l' || *f == 'j' || *f == 'z' || *f == 't' || *f == 'q' || *f == 'L') size = 8;
            else break;
        }
        char c = *f;
        if (!c) break;
        f++;
        // As `ld`, `lu` and `lo`
        if (c == 'D' || c == 'U' || c == 'O') size = 8, c |= 32;
        switch (c) {
        case 'd':
        case 'i': {
            long x = size == 8 ? NEXT(long) : NEXT(int);
            if (size == 2) x = (short)x;
            if (size == 1) x = (signed char)x;
            put_whole(o, &s, x < 0 ? -(uint64_t)x : (uint64_t)x,
                      x < 0 ? "-" : s.plus ? "+" : s.space ? " " : "", 10, 0);
            break;
        }
        case 'u':
        case 'x':
        case 'X':
        case 'o': {
            unsigned long x = size == 8 ? NEXT(unsigned long) : NEXT(unsigned);
            if (size == 2) x = (unsigned short)x;
            if (size == 1) x = (unsigned char)x;
            put_whole(o, &s, x, "", c == 'u' ? 10 : c == 'o' ? 8 : 16, c == 'X');
            break;
        }
        case 'p': {
            uint64_t p = (uint64_t)NEXT(void *);
            s.hash = p != 0;
            put_whole(o, &s, p, p ? "" : "0x", 16, 0);
            break;
        }
        case 'c': {
            char some[4];
            int n = 1;
            if (size == 8) n = wctomb(some, NEXT(wchar_t));
            else some[0] = (char)NEXT(int);
            s.zero = 0;
            put_number(o, &s, "", some, n < 0 ? 0 : n, 0);
            break;
        }
        case 'm':
        case 's': {
            if (size == 8 && c == 's') {
                put_wide(o, &s, NEXT(const wchar_t *));
                break;
            }
            const char *text = c == 'm' ? strerror(error) : NEXT(const char *);
            if (!text) text = "(null)";
            long n = s.digits < 0 ? strlen(text) : strnlen(text, s.digits);
            s.zero = 0;
            put_number(o, &s, "", text, n, 0);
            break;
        }
        case 'f':
        case 'F':
        case 'e':
        case 'E':
        case 'g':
        case 'G':
        case 'a':
        case 'A':
            put_real(o, &s, NEXT(double), c);
            break;
        case 'n': {
            void *to = NEXT(void *);
            if (size == 8) *(long *)to = o->count;
            else if (size == 4) *(int *)to = (int)o->count;
            else if (size == 2) *(short *)to = (short)o->count;
            else *(signed char *)to = (signed char)o->count;
            break;
        }
        default:
            // A letter that stands for nothing is itself.
            put_number(o, &s, "", &c, 1, 0);
        }
    }
    if (o->count > INT_MAX) {
        errno = EOVERFLOW;
        return -1;
    }
    return (int)o->count;
}

int vsnprintf(char *to, size_t room, const char *f, va_list more) {
    struct out o = {to, room ? room - 1 : 0, 0, 0};
    int n = format(&o, f, more);
    if (room) to[o.count < room ? o.count : room - 1] = 0;
    return n;
}

int vsprintf(char *to, const char *f, va_list more) {
    return vsnprintf(to, (size_t)LONG_MAX, f, more);
}

int vfprintf(FILE *file, const char *f, va_list more) {
    struct out o = {0, 0, file, 0};
    __file_hold(file);
    int n = format(&o, f, more);
    __file_let(file);
    return file->_failed ? -1 : n;
}

int vprintf(const char *f, va_list more) { return vfprintf(stdout, f, more); }

int vasprintf(char **to, const char *f, va_list more) {
    va_list again;
    va_copy(again, more);
    int n = vsnprintf(0, 0, f, again);
    if (n < 0) return n;
    *to = malloc(n + 1);
    if (!*to) return -1;
    return vsnprintf(*to, n + 1, f, more);
}

int vdprintf(int file, const char *f, va_list more) {
    char *text;
    int n = vasprintf(&text, f, more);
    if (n < 0) return n;
    n = (int)write(file, text, n);
    free(text);
    return n;
}

#define WITH_MORE(last, call) \
    va_list more; \
    va_start(more, last); \
    int n = call; \
    va_end(more); \
    return n;

int printf(const char *f, ...) { WITH_MORE(f, vfprintf(stdout, f, more)) }
int fprintf(FILE *file, const char *f, ...) { WITH_MORE(f, vfprintf(file, f, more)) }
int sprintf(char *to, const char *f, ...) { WITH_MORE(f, vsprintf(to, f, more)) }
int asprintf(char **to, const char *f, ...) { WITH_MORE(f, vasprintf(to, f, more)) }
int dprintf(int file, const char *f, ...) { WITH_MORE(f, vdprintf(file, f, more)) }
int snprintf(char *to, size_t room, const char *f, ...) {
    WITH_MORE(f, vsnprintf(to, room, f, more))
}
