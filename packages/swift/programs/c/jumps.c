// Out of many functions at once.
#include <setjmp.h>
#include <stdio.h>

static jmp_buf back;
static int depth;
static void down(int n, double kept) {
    char room[100] = { n };
    depth++;
    if (n == 0) longjmp(back, depth);
    down(n - 1, kept + room[0]);
    puts("never");
}

int main(void) {
    volatile int tries = 0;
    double real = 2.5;
    int code = setjmp(back);
    if (code == 0) down(5, real);
    printf("%d %d %g\n", code, depth, real);
    if (++tries < 3) longjmp(back, tries * 100);
    jmp_buf inner;
    int again = setjmp(inner);
    if (!again) longjmp(inner, 0);
    printf("%d\n", again);
    return 0;
}
