#include "loops.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static atomic_int stopped[8];

void stop(int which) { atomic_store(&stopped[which & 7], which < 8); }
static int over(int which) { return atomic_load_explicit(&stopped[which], memory_order_relaxed); }

int64_t spin_for(void) {
    int64_t n = 0;
    for (; !over(0); n++) {}
    return n;
}

int64_t spin_while(void) {
    int64_t n = 0;
    while (1) {
        if (over(1)) break;
        if (n++ % 2) continue;
    }
    return n;
}

int64_t spin_do(void) {
    int64_t n = 0;
    do n++; while (!over(2));
    return n;
}

int64_t spin_goto(void) {
    int64_t n = 0;
again:
    n++;
    if (!over(3)) goto again;
    return n;
}

// As an interpreter goes from one of its instructions to the next
int64_t spin_by_table(void) {
    static const void *const table[] = {&&add, &&back, &&look, &&end};
    static const uint8_t code[] = {0, 0, 2, 1, 3};
    const uint8_t *at = code;
    int64_t n = 0;
    goto *table[*at++];
add:
    n++;
    goto *table[*at++];
look:
    if (over(4)) at++;
    goto *table[*at++];
back:
    at = code;
    goto *table[*at++];
end:
    return n;
}

// Only calls, and no loop
static int64_t down(int depth) {
    if (over(5)) return 1;
    if (depth == 0) return 0;
    int64_t n = down(depth - 1);
    return n ? n : down(depth - 1);
}
int64_t spin_down(int depth) { return down(depth); }

// Nearly all of the time goes by in a function of the C library.
enum { LONG = 1 << 24 };
int64_t spin_comparing(void) {
    char *a = malloc(LONG), *b = malloc(LONG);
    memset(a, 'a', LONG);
    memset(b, 'a', LONG);
    int64_t n = 0;
    while (!over(6)) n += memcmp(a, b, LONG) == 0;
    free(a);
    free(b);
    return n;
}

int64_t spin_copying(void) {
    char *a = calloc(LONG, 1), *b = malloc(LONG);
    int64_t n = 0;
    while (!over(7)) n += memcpy(b, a, LONG) == b;
    free(a);
    free(b);
    return n;
}

int64_t spin_writing(void) {
    static char out[1 << 16];
    int64_t n = 0;
    while (!over(0)) n += snprintf(out, sizeof out, "%60000d", 5) == 60000;
    return n;
}

int64_t spin_calling(int (*more)(void *), void *what) {
    int64_t n = 0;
    while (more(what)) n++;
    return n;
}
