#include "shapes.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int shapes_made = 3;
const char *const shapes_words[3] = {"one", "two", "three"};

int add(int a, int b) { return a + b; }
double scale(double by, float also) { return by * also; }
small_point swap(small_point p) { return (small_point){p.y, p.x}; }
large_point grow(large_point p, double by) {
    p.x *= by; p.y *= by; p.z *= by; p.w *= by; p.v *= by;
    return p;
}
mixed mix(mixed m, int by) {
    m.a += by; m.b += by; m.c += by; m.d += by;
    shapes_made++;
    return m;
}
either either_of(float f) { either e; e.f = f; return e; }
struct flags flags_of(int level) { struct flags f = {1, level, -3}; return f; }
char *greet(const char *name) {
    size_t n = strlen(name) + 8;
    char *out = malloc(n);
    snprintf(out, n, "hello, %s", name);
    return out;
}
int fold(const int *values, size_t count, int first, reducer with) {
    for (size_t i = 0; i < count; i++) first = with(first, values[i]);
    return first;
}
static int greater(int a, int b) { return a > b ? a : b; }
static int lesser(int a, int b) { return a < b ? a : b; }
reducer best(bool greatest) { return greatest ? greater : lesser; }
void visit(void *context, visitor each) {
    for (int i = 0; i < 3; i++) each(context, shapes_words[i], i * 10);
}
enum color next_color(enum color c) { return c == COLOR_RED ? COLOR_GREEN : c == COLOR_GREEN ? COLOR_BLUE : COLOR_RED; }
node *push(node *list, int value) {
    node *n = malloc(sizeof *n);
    n->next = list;
    n->value = value;
    return n;
}
void free_list(node *list) {
    while (list) { node *next = list->next; free(list); list = next; }
}
int64_t many(int8_t a, uint8_t b, int16_t c, uint16_t d, int32_t e, uint32_t f, int64_t g, uint64_t h, double i) {
    return a + b + c + d + e + (int64_t)f + g + (int64_t)h + (int64_t)i;
}
void say(const char *text) { printf("C says %s\n", text); fflush(stdout); }
bool is_even(unsigned n) { return n % 2 == 0; }
void fill(int *values, int count) { for (int i = 0; i < count; i++) values[i] = i * i; }
