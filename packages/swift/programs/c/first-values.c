// What variables are set to when they begin.
#include <stddef.h>
#include <stdio.h>
#include <string.h>

struct Point { int x, y; };
struct Line { struct Point from, to; const char *name; };
struct Line lines[] = {
    { { 1, 2 }, { 3, 4 }, "a" },
    { .to.y = 5, .from = { .x = 6 }, .name = "b" },
    [4] = { 1, 2, 3, 4, "e" }, [3].name = "d",
};
int numbers[] = { 1, 2, [5] = 6, 7, [1] = 20, [8 ... 10] = 3 };
int table[2][3] = { { 1 }, { 4, 5, 6 } }, flat[2][2] = { 1, 2, 3 };
char text[] = "text", exact[4] = "text", longer[8] = { "ab" }, *const words[] = { "one", "two" "three", 0 };
struct Tail { int count; char more[]; } tail = { 3, { 'x', 'y', 0 } };
union Either { float f; int i; } either = { .i = 0x40490fdb }, first = { 1 };
int *inside = &table[1][1], *past = numbers + 3;
long apart = (char *)&lines[1].to - (char *)lines, place = offsetof(struct Line, to.y);
static int twice(int x) { return x * 2; }
int (*calls[3])(int) = { twice, &twice };
struct { struct Point p; int z; } joined = { { 1, 2 }, 3 };
double real = 7, parts[2] = { 1 / 2, 1 / 2. };
unsigned char cut = 1000;
const struct Point origin;

static int next(void) { static int n = 40; static struct Point p = { 1 }; p.x *= 2; return n++ + p.x; }

int main(void) {
    for (size_t i = 0; i < sizeof lines / sizeof *lines; i++)
        printf("%d %d %d %d %s\n", lines[i].from.x, lines[i].from.y, lines[i].to.x, lines[i].to.y, lines[i].name ?: "-");
    for (size_t i = 0; i < sizeof numbers / sizeof *numbers; i++) printf("%d ", numbers[i]);
    printf("\n%d %d %d %d\n", table[0][0] + table[0][1], table[1][2], flat[1][0], flat[1][1]);
    printf("%zu %.4s %s %d %s %s\n", sizeof text, exact, longer, longer[7], words[1], words[2] ? "?" : "end");
    printf("%d %s %zu %g %g\n", tail.count, tail.more, sizeof tail, either.f, first.f);
    printf("%d %d %ld %ld\n", *inside, *past, apart, place);
    printf("%d %d %d %d\n", calls[0](4), calls[1](5), calls[2] == 0, joined.p.y + joined.z);
    printf("%g %g %g %d %d\n", real, parts[0], parts[1], cut, origin.y);
    printf("%d ", next()), printf("%d ", next()), printf("%d\n", next());
    int n = 3;
    struct Line here = { { n, n + 1 }, .to = { .y = n * n }, "here" };
    int list[5] = { n, [3] = n++ }, *at = (int[]){ 7, 8, 9 };
    printf("%d %d %d %s %d %d %d %d\n", here.from.y, here.to.x, here.to.y, here.name, list[3], list[4], at[2], n);
    struct Point points[] = { { 1, 2 }, origin, [3] = { .y = 4 } }, *p = &(struct Point){ 5, 6 };
    printf("%zu %d %d %d\n", sizeof points / sizeof *points, points[1].x, points[3].y, p->y);
    char here_too[] = { 'a', 'b', 0 }, grid[2][4] = { "abc", "de" };
    printf("%zu %s %s\n", sizeof here_too, here_too, grid[1]);
    for (int i = 0; i < 2; i++) { int fresh[3] = { i }; printf("%d %d ", fresh[0], fresh[2]); fresh[2] = 9; }
    puts("");
    return 0;
}
