// Where a program goes: loops, switches, and jumps into and out of them.
#include <stdio.h>

static const char *size(int n) {
    switch (n) {
    case -100 ... -1: return "below";
    case 0: return "none";
    case 1:
    case 2: return "few";
    case 1000000000: return "large";
    default: return n > 50 ? "many" : "some";
    }
}

static int fall(unsigned char c) {
    int out = 0;
    switch (c) {
        out = 100;
    default: out += 1;
    case 'a': out += 10;
        if (c == 'b') break;
    case 'c': { out += 20; case 'd': out += 30; }
    }
    return out;
}

static void copy(char *to, const char *from, int count) {
    int n = (count + 3) / 4;
    switch (count % 4) {
    case 0: do { *to++ = *from++;
    case 3: *to++ = *from++;
    case 2: *to++ = *from++;
    case 1: *to++ = *from++;
            } while (--n > 0);
    }
}

static int walk(const char *steps) {
    static void *const where[] = { &&up, &&down, &&twice, &&end };
    int at = 1;
    goto *where[*steps++ - '0'];
up: at++; goto *where[*steps++ - '0'];
down: at--; goto *where[*steps++ - '0'];
twice: at *= 2; goto *where[*steps++ - '0'];
end: return at;
}

static long large(unsigned long x) {
    switch (x) {
    case 1ul << 40: return 1;
    case ~0ul: return 2;
    case 5: return 3;
    }
    return 4;
}

int main(void) {
    int n[] = { -5, 0, 2, 7, 99, 1000000000 };
    for (unsigned i = 0; i < sizeof n / sizeof *n; i++) printf("%s ", size(n[i]));
    printf("\n%d %d %d %d %d\n", fall('a'), fall('b'), fall('c'), fall('d'), fall('z'));
    char text[] = "...........";
    copy(text, "hello there", 11);
    puts(text);
    printf("%d %d\n", walk("0220213"), walk("3"));
    printf("%ld %ld %ld %ld\n", large(1ul << 40), large(-1), large(5), large(1ul << 41));
    int count = 0;
    for (int i = 0; ; i++) {
        if (i % 2) continue;
        if (i > 20) break;
        for (int k = i; k; k--) { if (k == 3) goto next; count += k; }
    next:;
    }
    printf("%d\n", count);
    int i = 10;
    do { if (i == 5) continue; count += i; } while (--i);
    while (i++ < 3) ;
    printf("%d %d\n", count, i);
    int a = 1, b = 2;
    printf("%d ", (a++, b += a, a * b)), printf("%d\n", a && b-- && 0 || b);
    i = 0;
again:
    if (i < 3) { i++; goto again; }
    { int i = 9; { int i = 8; count = i; } count += i; }
    printf("%d %d\n", i, count);
    return i == 3 ? 7 : 0;
}
