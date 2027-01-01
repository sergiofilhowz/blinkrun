// Fields of some bits: where they lie, how they wrap, what they are in a sum.
#include <stdio.h>
#include <string.h>

enum Tone { LOW, MIDDLE, HIGH };
struct Flags { unsigned a : 3; int b : 5; unsigned c : 13; int d : 11; };
struct Spread { char x; int a : 7; unsigned b : 20; short y; _Bool z : 1; };
struct Long { unsigned long a : 40; long b : 24; enum Tone t : 2; unsigned char r : 4; };
struct Cut { int a : 32; unsigned b : 1; int : 0; unsigned c : 9; int : 5; unsigned d : 3; };
struct __attribute__((packed)) Tight { unsigned a : 5; unsigned b : 30; int c : 17; short d; unsigned e : 3; };
union Mixed { unsigned all; struct { unsigned low : 12; int high : 20; }; };

static void dump(const void *p, size_t size) {
    for (size_t i = 0; i < size; i++) printf("%02x", ((const unsigned char *)p)[i]);
    puts("");
}
#define SHOW(x) printf("%zu ", sizeof(x)), dump(&x, sizeof(x))

static struct Flags turned(struct Flags f) { f.a = ~f.a, f.b = -f.b; return f; }

int main(void) {
    struct Flags f;
    memset(&f, 0, sizeof f);
    f.a = 13, f.b = -3, f.c = 8190, f.d = -700;
    SHOW(f);
    printf("%u %d %u %d\n", f.a, f.b, f.c, f.d);
    f.a++, f.a++, f.a++, f.b -= 14, f.c += 5, f.d <<= 1;
    printf("%u %d %u %d\n", f.a, f.b, f.c, f.d);
    f = turned(f);
    printf("%u %d %d\n", f.a, f.b, f.a - 10 < 0);
    struct Spread s;
    memset(&s, 0, sizeof s);
    s.x = 1, s.a = -60, s.b = 777777, s.y = -2, s.z = 4;
    SHOW(s);
    printf("%d %d %u %d %d\n", s.x, s.a, s.b, s.y, s.z);
    struct Long l;
    memset(&l, 0, sizeof l);
    l.a = 0xabcdef1234, l.b = -5, l.t = HIGH, l.r = 19;
    SHOW(l);
    printf("%lx %ld %d %d\n", (unsigned long)l.a, (long)l.b, l.t == HIGH, l.r);
    struct Cut c;
    memset(&c, 0, sizeof c);
    c.a = -7, c.b = 3, c.c = 300, c.d = 6;
    SHOW(c);
    struct Tight t;
    memset(&t, 0, sizeof t);
    t.a = 17, t.b = 0x31234567, t.c = -60000, t.d = 77, t.e = 5;
    SHOW(t);
    t.b = ~t.b, t.c /= 7;
    printf("%u %x %d %d %u\n", t.a, t.b, t.c, t.d, t.e);
    union Mixed m = { 0xfffff123 };
    m.low++, m.high += 2;
    printf("%x %x %d\n", m.all, m.low, m.high);
    static const struct Flags kept[2] = { { 1, 2, 3, 4 }, { .d = -1, .b = 15 } };
    printf("%d %d %d\n", kept[0].d, kept[1].d, kept[1].b);
    int x = f.c = 9000;
    printf("%d %u\n", x, f.c);
    return 0;
}
