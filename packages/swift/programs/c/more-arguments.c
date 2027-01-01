// Functions that take more than they name.
#include <stdarg.h>
#include <stdio.h>
#include <string.h>

struct Pair { int a, b; };
struct One { double a; };
struct Large { long a[5]; };

static int sum(int count, ...) {
    va_list more;
    va_start(more, count);
    int out = 0;
    while (count--) out += va_arg(more, int);
    va_end(more);
    return out;
}

static void show(const char *what, ...) {
    va_list more, again;
    va_start(more, what);
    va_copy(again, more);
    for (const char *w = what; *w; w++) {
        switch (*w) {
        case 'i': printf("%d ", va_arg(more, int)); break;
        case 'l': printf("%ld ", va_arg(more, long)); break;
        case 'd': printf("%g ", va_arg(more, double)); break;
        case 's': printf("%s ", va_arg(more, char *)); break;
        case 'p': { struct Pair p = va_arg(more, struct Pair); printf("(%d %d) ", p.a, p.b); break; }
        case 'o': printf("<%g> ", va_arg(more, struct One).a); break;
        case 'L': { struct Large x = va_arg(more, struct Large); printf("[%ld %ld] ", x.a[0], x.a[4]); break; }
        }
    }
    va_end(more);
    if (*what == 'i') printf("first %d", va_arg(again, int));
    va_end(again);
    puts("");
}

static int pass(char *out, size_t room, const char *how, va_list more) { return vsnprintf(out, room, how, more); }
static int text(char *out, size_t room, const char *how, ...) {
    va_list more;
    va_start(more, how);
    int size = pass(out, room, how, more);
    va_end(more);
    return size;
}

int main(void) {
    printf("%d %d %d\n", sum(0), sum(1, 5), sum(9, 1, 2, 3, 4, 5, 6, 7, 8, 9));
    char c = 'x';
    short s = -3;
    float f = 1.5f;
    show("iiid", c, s, (unsigned char)250, f);
    show("lsdi", 1L << 40, "text", 2.25, 7);
    show("pioLsd", (struct Pair){ 1, 2 }, 3, (struct One){ 4.5 }, (struct Large){ { 6, 0, 0, 0, 7 } }, "end", 8.0);
    char room[20];
    printf("%d %s\n", text(room, sizeof room, "%s-%d-%.2f", "a", 42, 3.14159), room);
    int cut = text(room, 6, "%d", 123456789);
    printf("%d %s\n", cut, room);
    int (*call)(int, ...) = sum;
    printf("%d\n", call(3, sum(2, 1, 1), sum(1, 4), -6));
    return 0;
}
