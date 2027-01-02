// Structs of all sizes as they are, as arguments and as results.
#include <stdio.h>
#include <string.h>

struct Byte { char a; };
struct Pair { int a, b; };
struct Mixed { char a; double b; short c; };
struct Reals { float a, b; double c; };
struct Words { long a[3]; };
struct Big { char name[40]; struct Pair at; double w; };
struct Empty { };
struct Nested { struct Pair p; struct { char x, y; } q; union { int i; float f; } u; };
union Any { int i; double d; char c[8]; };
union Wide { long a[5]; char c; };

static struct Byte byte(struct Byte x) { x.a++; return x; }
static struct Pair swap(struct Pair x) { return (struct Pair){ x.b, x.a }; }
static struct Mixed mixed(struct Mixed x, int by) { x.a += by, x.b *= by, x.c -= by; return x; }
static struct Reals reals(float a, struct Reals x, double b) { x.a += a, x.b -= a, x.c *= b; return x; }
static struct Words words(struct Words x, struct Words y) { for (int i = 0; i < 3; i++) x.a[i] += y.a[2 - i]; return x; }
static struct Big big(struct Big x, const char *more) { strcat(x.name, more); x.at = swap(x.at); x.w = -x.w; return x; }
static struct Nested nested(struct Nested x) { x.q.x = x.q.y, x.u.f = 1.5f, x.p.b = 9; return x; }
static union Any any(union Any x) { x.c[1]++; return x; }
static union Wide wide(union Wide x) { x.a[4] = x.a[0] + 1; return x; }
static int many(int a, struct Mixed b, double c, struct Pair d, int e, int f, int g, struct Words h, int i, struct Byte j) {
    return a + b.c + (int)c + d.b + e + f + g + (int)h.a[1] + i + j.a;
}
static struct Words far(int depth, struct Words x) { return depth ? far(depth - 1, words(x, x)) : x; }

struct Node { struct Node *next; int value; };

// More pieces in a part than the whole has: small things beside an address
union Small { struct { unsigned char kind, symbol; unsigned short state; unsigned char rows : 4, more : 4, a, b, c; } data; const int *to; };
static union Small passed(union Small from) {
    union Small to;
    to.data = from.data;
    return to;
}

int main(void) {
    printf("%zu %zu %zu %zu %zu %zu %zu\n", sizeof(struct Byte), sizeof(struct Pair), sizeof(struct Mixed),
        sizeof(struct Reals), sizeof(struct Big), sizeof(struct Nested), sizeof(union Any));
    printf("%d\n", byte((struct Byte){ 41 }).a);
    struct Pair p = swap(swap((struct Pair){ 1, 2 })), q = p;
    q.a = 7;
    printf("%d %d %d\n", p.a, p.b, swap(q).b);
    struct Mixed m = mixed((struct Mixed){ 1, 2.5, 3 }, 4);
    printf("%d %g %d\n", m.a, m.b, m.c);
    struct Reals r = reals(0.5f, (struct Reals){ 1, 2, 3 }, 1.5);
    printf("%g %g %g\n", r.a, r.b, r.c);
    struct Words w = words((struct Words){ { 1, 2, 3 } }, (struct Words){ { 10, 20, 30 } });
    printf("%ld %ld %ld %ld\n", w.a[0], w.a[1], w.a[2], far(5, w).a[1]);
    struct Big b = big((struct Big){ "some", { 3, 4 }, 0.5 }, "thing");
    printf("%s %d %d %g\n", b.name, b.at.a, b.at.b, b.w);
    printf("%s\n", big(b, "!").name);
    struct Nested n = nested((struct Nested){ { 1, 2 }, { 'x', 'y' }, { 5 } });
    printf("%d %d %c %c %g\n", n.p.a, n.p.b, n.q.x, n.q.y, n.u.f);
    union Any a = { 65 };
    a = any(a);
    printf("%d %c\n", a.i, a.c[0]);
    printf("%ld\n", wide((union Wide){ { 6 } }).a[4]);
    printf("%d\n", many(1, m, 2.9, p, 3, 4, 5, w, 6, (struct Byte){ 7 }));
    struct Node list[3] = { { &list[1], 1 }, { &list[2], 2 }, { 0, 3 } };
    int sum = 0;
    for (struct Node *at = list; at; at = at->next) sum = sum * 10 + at->value;
    printf("%d %d\n", sum, list->next->next->value);
    struct Big two[2] = { b, b }, *at = two;
    (at + 1)->at.a = 100, (*at).w = 8, two[0].name[0] = 'S';
    printf("%s %s %d %d %td\n", two[0].name, two[1].name, at[0].at.a, at[1].at.a, &two[1] - two);
    struct Empty e;
    struct Empty f = e;
    printf("%zu\n", sizeof f);
    struct Big *chosen = sum > 100 ? &two[0] : &two[1];
    b = *chosen = two[1];
    printf("%s %d\n", b.name, two[0].at.a);
    union Small small = { .data = { 1, 5, 300, 3, 9, 7, 8, 200 } };
    small = passed(small);
    printf("%d %d %d %d %d %d\n", small.data.kind, small.data.symbol, small.data.state, small.data.rows, small.data.more, small.data.c);
    small.to = &sum;
    printf("%d\n", *passed(small).to);
    return 0;
}
