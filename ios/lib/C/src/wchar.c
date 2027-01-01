// Wide characters, whose bytes are UTF-8
#include <errno.h>
#include <locale.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

size_t wcslen(const wchar_t *s) {
    size_t n = 0;
    while (s[n]) n++;
    return n;
}
int wcscmp(const wchar_t *a, const wchar_t *b) {
    while (*a == *b && *a) a++, b++;
    return *a < *b ? -1 : *a > *b;
}
int wcsncmp(const wchar_t *a, const wchar_t *b, size_t n) {
    for (; n && *a == *b && *a; n--) a++, b++;
    return !n ? 0 : *a < *b ? -1 : *a > *b;
}
wchar_t *wcscpy(wchar_t *to, const wchar_t *from) {
    return memcpy(to, from, (wcslen(from) + 1) * sizeof *to);
}
wchar_t *wcschr(const wchar_t *s, wchar_t c) {
    for (;; s++) {
        if (*s == c) return (wchar_t *)s;
        if (!*s) return 0;
    }
}
wchar_t *wmemcpy(wchar_t *to, const wchar_t *from, size_t n) {
    return memcpy(to, from, n * sizeof *to);
}
wchar_t *wmemset(wchar_t *to, wchar_t c, size_t n) {
    for (size_t i = 0; i < n; i++) to[i] = c;
    return to;
}

int mbtowc(wchar_t *to, const char *s, size_t n) {
    if (!s) return 0;
    const unsigned char *b = (const unsigned char *)s;
    unsigned c = n ? *b : 256;
    int more = c < 0x80 ? 0 : c < 0xc2 ? -1 : c < 0xe0 ? 1 : c < 0xf0 ? 2 : c < 0xf5 ? 3 : -1;
    if (more < 0 || (size_t)more >= n) {
        errno = EILSEQ;
        return -1;
    }
    if (more) c &= 0x3f >> more;
    for (int i = 1; i <= more; i++) {
        if ((b[i] & 0xc0) != 0x80) {
            errno = EILSEQ;
            return -1;
        }
        c = c << 6 | (b[i] & 0x3f);
    }
    if (to) *to = (wchar_t)c;
    return c ? more + 1 : 0;
}

int mblen(const char *s, size_t n) { return mbtowc(0, s, n); }

int wctomb(char *to, wchar_t c) {
    if (!to) return 0;
    unsigned x = (unsigned)c;
    if (x < 0x80) {
        *to = (char)x;
        return 1;
    }
    int more = x < 0x800 ? 1 : x < 0x10000 ? 2 : 3;
    if (x > 0x10ffff || x - 0xd800 < 0x800) {
        errno = EILSEQ;
        return -1;
    }
    for (int i = more; i; i--, x >>= 6) to[i] = (char)(0x80 | (x & 0x3f));
    *to = (char)(0xff00 >> (more + 1) | x);
    return more + 1;
}

size_t mbrtowc(wchar_t *to, const char *s, size_t n, mbstate_t *state) {
    return s ? (size_t)mbtowc(to, s, n) : 0;
}
size_t mbrlen(const char *s, size_t n, mbstate_t *state) { return mbrtowc(0, s, n, state); }
size_t wcrtomb(char *to, wchar_t c, mbstate_t *state) { return to ? (size_t)wctomb(to, c) : 1; }

size_t mbstowcs(wchar_t *to, const char *s, size_t n) {
    size_t done = 0;
    while (!to || done < n) {
        wchar_t c;
        int k = mbtowc(&c, s, 4);
        if (k < 0) return (size_t)-1;
        if (to) to[done] = c;
        if (!k) break;
        s += k;
        done++;
    }
    return done;
}

size_t wcstombs(char *to, const wchar_t *s, size_t n) {
    size_t done = 0;
    for (; *s; s++) {
        char some[4];
        int k = wctomb(some, *s);
        if (k < 0) return (size_t)-1;
        if (to && done + k > n) return done;
        if (to) memcpy(to + done, some, k);
        done += k;
    }
    if (to && done < n) to[done] = 0;
    return done;
}

// ---- the locale: only "C" ----

char *setlocale(int which, const char *name) {
    if (!name || !*name || !strcmp(name, "C") || !strcmp(name, "POSIX")) return "C";
    return 0;
}

struct lconv *localeconv(void) {
    static struct lconv c = {".", "", "", "", "", "", "", "", "", "", 127, 127, 127, 127, 127,
                             127, 127, 127, 127, 127, 127, 127, 127, 127};
    return &c;
}
