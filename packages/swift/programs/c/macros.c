// What the preprocessor makes of a text.
#include <stdio.h>
#include "macros.c.h"
#include "macros.c.h"

#define TEXT(x) #x
#define TEXT_OF(x) TEXT(x)
#define JOIN(a, b) a##b
#define JOIN_OF(a, b) JOIN(a, b)
#define LOG(how, ...) printf(how "\n", ##__VA_ARGS__)
#define ALL(...) TEXT((__VA_ARGS__))
#define OPTION(a, ...) ALL(a __VA_OPT__(and) __VA_ARGS__)
#define SELF (1 + SELF)
#define EMPTY
#define CALL(f, x) f(x)
#define TWO 1, 2
#define FIRST(a, ...) a
#define MAX(a, b) ({ __typeof__(a) _a = (a); __typeof__(b) _b = (b); _a > _b ? _a : _b; })
#define EACH(X) X(red) X(green) X(blue)
#define NAME(c) color_##c,
#define SHOWN(c) TEXT(c),
enum { EACH(NAME) colors };
static const char *const shown[] = { EACH(SHOWN) };

#if defined(GUARDED) && GUARDED == 1 && !defined NOTHING && (-1 < 0u ? 0 : 1) && 'a' == 97
#define BRANCH "first"
#elif 1 / 0
#define BRANCH "never read"
#else
#define BRANCH "other"
#endif
#ifndef BRANCH
#error there is no branch
#elifdef GUARDED
#define ALSO 1
#endif
#if 0
#if nonsense ( $ '
#else
#endif
# unknown
#else
#define AFTER __LINE__
#endif

static int line(void) { return AFTER; }
#undef MAX
#define MAX(a, b) ((a) > (b) ? (a) : (b))

int main(void) {
    int SELF_ = 3, JOIN(ab, c) = 5;
#define SELF_ (10 + SELF_)
    printf("%d %d\n", SELF_, JOIN_OF(a, bc));
    puts(TEXT(a  "b\n"   'c' )), puts(TEXT_OF(JOIN(TWO, 3))), puts(TEXT_OF(EMPTY GUARDED EMPTY));
    LOG("none"), LOG("%d", 1), LOG("%d %s", 2, "two");
    puts(ALL()), puts(ALL(1, (2, 3), "4,5")), puts(OPTION(1)), puts(OPTION(1, 2, 3));
    printf("%d %d %s %d\n", CALL(FIRST, TWO), colors, shown[color_blue], ALSO);
    printf("%s %d %d\n", BRANCH, line(), times_read);
    printf("%d %d %d\n", MAX(3, 2), __COUNTER__ + 1 == __COUNTER__, sizeof(__FILE__) > 1);
    puts(TEXT_OF(SELF)), puts(__func__);
    _Pragma("GCC diagnostic push") printf("%d\n", __LINE__) /* a comment
    over lines */; printf("%d\n", __LINE__); // and \
    one that goes on
    printf("%s\n", "a\
b" "\x41" "\101\u00e9");
#line 500 "elsewhere.c"
    printf("%d %s\n", __LINE__, __FILE__);
    return 0;
}
