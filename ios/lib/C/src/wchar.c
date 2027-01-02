// Wide characters, whose bytes are UTF-8
#include "kernel.h"
#include "native.h"
#include <ctype.h>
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
    return *a - *b;
}
int wcsncmp(const wchar_t *a, const wchar_t *b, size_t n) {
    for (; n && *a == *b && *a; n--) a++, b++;
    return n ? *a - *b : 0;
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

// ---- the locale ----

static const struct numbers in_c = {"C", ".", "", ""};
// The languages that a phone has, by how they write numbers
static const struct numbers written[] = {
    {"af_ZA be_BY bg_BG cs_CZ de_AT et_EE fi_FI fr_CA hu_HU hy_AM kk_KZ lt_LT lv_LV nb_NO pl_PL pt_PT ru_RU sk_SK sv_SE uk_UA", ",", "\u00a0", "\3"},
    {"am_ET en_AU en_CA en_GB en_IE en_NZ en_US es_MX he_IL ja_JP ko_KR zh_CN zh_HK zh_TW", ".", ",", "\3"},
    {"ca_ES da_DK de_DE el_GR es_ES eu_ES hr_HR is_IS it_IT nl_BE nl_NL pt_BR ro_RO sl_SI tr_TR", ",", ".", "\3"},
    {"fr_BE fr_CH fr_FR", ",", "\u202f", "\3"},
    {"de_CH it_CH", ".", "\u2019", "\3"},
    {"en_IN hi_IN", ".", ",", "\3\2"},
    {"ar_SA", "\u066b", "\u066c", "\3"},
    {"no_NO", ",", ".", "\3\3"},
    {"sr_YU", ",", " ", "\3\3"},
    // What it doesn't have
    {"id_ID th_TH vi_VN", 0, 0, 0},
};
// The name of each kind, in the order in which they stand in the name of all; how numbers are written, which isn't known where
// letters have one byte
static char named[6][32] = {"C", "C", "C", "C", "C", "C"};
static const struct numbers *by_now = &in_c;
_Thread_local int __in_c;
const struct numbers *__numbers(void) {
    if (!by_now && !__in_c) __not_ready("numbers in letters of one byte", 0);
    return __in_c ? &in_c : by_now;
}

// Whether there is a locale of this name
static int is_there(const char *name, size_t n, const struct numbers **how) {
    *how = &in_c;
    if (n == 1 && *name == 'C') return 1;
    if (n == 5 && !strncmp(name, "POSIX", 5)) return 1;
    if (n == 7 && !strncmp(name, "C.UTF-8", 7)) return 1;
    if (n < 5 || n > 31 || !islower(name[0]) || !islower(name[1]) || name[2] != '_' || !isupper(name[3]) || !isupper(name[4])) return 0;
    int letters = n == 11 && !strncmp(name + 5, ".UTF-8", 6);
    if (n > 5 && !letters && strncmp(name + 5, ".ISO", 4)) return 0;
    int spoken = 0;
    for (size_t i = 0; i < sizeof written / sizeof *written; i++) {
        for (const char *at = written[i].names; *at; at += at[5] ? 6 : 5) {
            if (!strncmp(at, name, 2)) spoken = 1;
            if (strncmp(at, name, 5)) continue;
            *how = &written[i];
            return written[i].point != 0;
        }
    }
    // Of a language that no country here has, there is none.
    if (!spoken) return 0;
    __not_ready("setlocale of a language whose numbers aren't known", 0);
}

char *setlocale(int which, const char *name) {
    static char all[200];
    if (which < LC_ALL || which > LC_MESSAGES) return 0;
    if (name) {
        // What the environment says is nothing on a phone.
        if (!*name) name = "C";
        const char *part = name;
        for (int i = 1; i <= 6; i++) {
            const struct numbers *how;
            size_t n = strcspn(part, which ? "" : "/");
            if (!is_there(part, n, &how)) return 0;
            if (part[n] && i < 6) part += n + 1;
        }
        part = name;
        for (int i = 1; i <= 6; i++) {
            const struct numbers *how;
            size_t n = strcspn(part, which ? "" : "/");
            is_there(part, n, &how);
            if (!which || which == i) {
                memcpy(named[i - 1], part, n);
                named[i - 1][n] = 0;
                if (i == LC_NUMERIC) by_now = strstr(named[i - 1], ".ISO") && *how->by & 0x80 ? 0 : how;
            }
            if (part[n] && i < 6) part += n + 1;
        }
    }
    if (which) return named[which - 1];
    int same = 1;
    for (int i = 1; i < 6; i++) same = same && !strcmp(named[i], named[0]);
    if (same) return named[0];
    *all = 0;
    for (int i = 0; i < 6; i++) {
        if (i) strcat(all, "/");
        strcat(all, named[i]);
    }
    return all;
}

struct lconv *localeconv(void) {
    static struct lconv c = {".", "", "", "", "", "", "", "", "", "", 127, 127, 127, 127, 127,
                             127, 127, 127, 127, 127, 127, 127, 127, 127};
    if (strcmp(named[LC_MONETARY - 1], "C") && !__in_c) __not_ready("localeconv for how a language writes money", 0);
    const struct numbers *how = __numbers();
    c.decimal_point = (char *)how->point;
    c.thousands_sep = (char *)how->by;
    c.grouping = (char *)how->sizes;
    return &c;
}
