// Functions as values, functions that call themselves, and some as they were written once.
#include <stdio.h>
#include <stdlib.h>

typedef int (*Operation)(int, int);
typedef struct Shape { double (*area)(const struct Shape *); double a, b; } Shape;

static int add(int a, int b) { return a + b; }
static int subtract(int a, int b) { return a - b; }
static Operation choose(char c) { return c == '+' ? add : subtract; }
static int (*(*chosen(void))[2])(int, int) { static Operation both[2] = { add, subtract }; return &both; }
static double square(const Shape *s) { return s->a * s->a; }
static double ellipse(const Shape *s) { return 3 * s->a * s->b; }
static int apply(int f(int, int), int x) { return f(x, 1) + (*f)(x, 2) + (**f)(x, 3); }

int old(a, b, c)
    char a;
    double b;
    int *c;
{
    return a + b + *c;
}
int unsaid();

static int even(int);
static int odd(int n) { return n ? even(n - 1) : 0; }
static int even(int n) { return n ? odd(n - 1) : 1; }
static int ackermann(int m, int n) { return !m ? n + 1 : ackermann(m - 1, n ? ackermann(m, n - 1) : 1); }
static void hanoi(int n, char from, char to, char by, int *moves) {
    if (!n) return;
    hanoi(n - 1, from, by, to, moves);
    ++*moves;
    hanoi(n - 1, by, to, from, moves);
}
static int order(const void *a, const void *b) { return *(const int *)a - *(const int *)b; }
static int backwards(const void *a, const void *b) { return order(b, a); }
static void *nothing(void) { return 0; }
inline static int short_one(int x) { return x ?: 5; }
static void last(void) { puts("last"); }
static void before_last(void) { puts("before last"); }

int main(void) {
    printf("%d %d %d\n", choose('+')(5, 3), choose('-')(5, 3), (*chosen())[1](1, 2));
    Shape shapes[] = { { square, 3 }, { ellipse, 2, 5 } };
    for (int i = 0; i < 2; i++) printf("%g ", shapes[i].area(&shapes[i]));
    int three = 3, moves = 0;
    printf("%d %d %d\n", apply(add, 10), old('a', 2.5, &three), unsaid(1, 2));
    hanoi(8, 'a', 'b', 'c', &moves);
    printf("%d %d %d %d\n", even(101), odd(1001), ackermann(2, 9), moves);
    int numbers[] = { 5, 2, 9, 1, 7, 3 }, key = 7;
    qsort(numbers, 6, sizeof *numbers, order);
    int *at = bsearch(&key, numbers, 6, sizeof *numbers, order);
    printf("%d %td ", numbers[0], at - numbers);
    qsort(numbers, 6, sizeof *numbers, backwards);
    for (int i = 0; i < 6; i++) printf("%d ", numbers[i]);
    printf("\n%d %d %d\n", nothing() == NULL, short_one(0), short_one(2));
    printf("%d\n", add == *add && choose('+') != subtract);
    atexit(last), atexit(before_last);
    exit(moves & 15);
}

int unsaid(int a, int b) { return a * 10 + b; }
