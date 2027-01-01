// Memory that is asked for, and large things in it.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct Item { struct Item *next; unsigned size; unsigned char seed; };

static unsigned random_state = 1;
static unsigned chance(void) { return random_state = random_state * 1103515245 + 12345, random_state >> 16 & 0x7fff; }
static int is_whole(struct Item *x) {
    for (unsigned i = sizeof *x; i < x->size; i++) if (((unsigned char *)x)[i] != (unsigned char)(x->seed + i)) return 0;
    return 1;
}

int main(void) {
    struct Item *kept[200] = { 0 };
    int wrong = 0;
    for (int round = 0; round < 20000; round++) {
        unsigned i = chance() % 200;
        if (kept[i]) {
            wrong += !is_whole(kept[i]);
            if (chance() % 4) { free(kept[i]), kept[i] = 0; continue; }
        }
        unsigned size = sizeof(struct Item) + chance() % (chance() % 50 ? 300 : 20000);
        struct Item *x = kept[i] ? realloc(kept[i], size) : malloc(size);
        wrong += (uintptr_t)x % 16 != 0;
        x->size = size, x->seed = i;
        for (unsigned k = sizeof *x; k < size; k++) ((unsigned char *)x)[k] = x->seed + k;
        kept[i] = x;
    }
    printf("%d\n", wrong);
    int *zeros = calloc(1000, sizeof *zeros), sum = 0;
    for (int i = 0; i < 1000; i++) sum |= zeros[i];
    printf("%d %d\n", sum, calloc(SIZE_MAX / 2, 4) == 0);
    free(zeros), free(NULL);
    char *text = NULL;
    size_t length = 0;
    for (int i = 0; i < 1000; i++) {
        text = realloc(text, length + 12);
        length += sprintf(text + length, "%d ", i);
    }
    printf("%zu %.20s %s\n", length, text, text + length - 8);
    void *aligned;
    printf("%d %d\n", posix_memalign(&aligned, 256, 100), (int)((uintptr_t)aligned % 256));
    static char large[1 << 20];
    memset(large, 7, sizeof large), memcpy(large + 1, large, 1 << 19);
    long total = 0;
    for (size_t i = 0; i < sizeof large; i += 4096) total += large[i];
    printf("%ld\n", total);
    return 0;
}
