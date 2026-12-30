#include <math.h>
#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#ifdef __linux__
#include <sys/mman.h>
#endif

// The C library's own, as V8 calls it.
static inline double js_pow(double x, double y) {
    return pow(x, y);
}

// Where the `m` units of `part`, one at least, first stand in the `n` of `text`, or -1; a unit has
// `width` bytes. It takes time as the text is long, however much of the part is found again and again.

extern void *memmem(const void *text, size_t n, const void *part, size_t m);

static inline int64_t js_find(const uint8_t *text, size_t n, const uint8_t *part, size_t m,
                              size_t width) {
    if (n <= 256) {
        // Not worth what memmem prepares.
        size_t rest = (m - 1) * width;
        for (size_t i = 0; i + m <= n; i++) {
            const uint8_t *at = text + i * width;
            if (at[0] == part[0] && at[width - 1] == part[width - 1] &&
                memcmp(at + width, part + width, rest) == 0) {
                return (int64_t)i;
            }
        }
        return -1;
    }
    size_t from = 0;
    for (;;) {
        const uint8_t *at = memmem(text + from, n * width - from, part, m * width);
        if (at == NULL) {
            return -1;
        }
        size_t place = (size_t)(at - text);
        if (place % width == 0) {
            return (int64_t)(place / width);
        }
        from = place + 1;
    }
}

// Memory that any number of owners on any thread read: their number stands in front of it.

static inline uint64_t *js_shared_new(const uint64_t *words, size_t count) {
    uint64_t *block = malloc((count + 2) * 8);
    if (block == NULL) {
        return NULL;
    }
    block[0] = 1;
    memcpy(block + 2, words, count * 8);
    return block + 2;
}

static inline uint64_t *js_shared_keep(const uint64_t *words) {
    __atomic_fetch_add((uint64_t *)words - 2, 1, __ATOMIC_RELAXED);
    return (uint64_t *)words;
}

static inline uint64_t *js_shared_words(const uint64_t *words) {
    return (uint64_t *)words;
}

static inline void js_shared_drop(uint64_t *words) {
    if (__atomic_fetch_sub(words - 2, 1, __ATOMIC_ACQ_REL) == 1) {
        free(words - 2);
    }
}

// The line in the high half and the column in the low one of the end of a text, both from 1. Lines
// end with LF, CR or both; columns count units of UTF-16. Bundles have a million bytes on few lines
// and every line of a stack asks, so the loops are such that a compiler makes vectors of them.
static inline uint64_t js_place_after(const uint8_t *text, size_t count) {
    size_t line = 1, from = count, column = 1;
    while (from >= 64) {
        const uint8_t *block = text + from - 64;
        uint8_t any = 0;
        for (size_t i = 0; i < 64; i++) {
            any |= (block[i] == '\n') | (block[i] == '\r');
        }
        if (any) {
            break;
        }
        from -= 64;
    }
    while (from > 0 && text[from - 1] != '\n' && text[from - 1] != '\r') {
        from--;
    }
    if (from > 0) {
        size_t ends = 0;
        for (size_t i = 0; i < from; i++) {
            ends += text[i] == '\n';
        }
        for (size_t i = 0; i + 1 < from; i++) {
            ends += (text[i] == '\r') & (text[i + 1] != '\n');
        }
        line += ends + (text[from - 1] == '\r');
    }
    for (size_t i = from; i < count; i++) {
        column += (text[i] < 0x80) | (text[i] >= 0xC0);
        column += text[i] >= 0xF0;
    }
    return (uint64_t)line << 32 | (uint64_t)column;
}

// Asks for pages of 4 KB in the first bytes of a large run of memory that holds nothing yet. With
// huge pages its first byte would take 2 MB, which counts when there is a realm for every frame of
// every page. The allocator's own words in front of it have taken them already: they go back.
static inline void js_small_pages(void *from, size_t bytes) {
#if defined(__linux__) && defined(MADV_NOHUGEPAGE)
    uintptr_t start = ((uintptr_t)from + 4095) & ~(uintptr_t)4095;
    uintptr_t end = ((uintptr_t)from + bytes) & ~(uintptr_t)4095;
    if (end > start) {
        madvise((void *)start, end - start, MADV_NOHUGEPAGE);
        madvise((void *)start, end - start, MADV_DONTNEED);
    }
#else
    (void)from;
    (void)bytes;
#endif
}

static inline void js_small_bytes(uint8_t *from, size_t bytes) {
    js_small_pages(from, bytes);
}

static inline void js_small_words(uint64_t *from, size_t bytes) {
    js_small_pages(from, bytes);
}

// Gives the pages within a part of the heap back to the system: they are zeros when they are used
// again.
static inline void js_give_back(uint8_t *heap, size_t from, size_t bytes) {
#if defined(__linux__)
    uintptr_t start = ((uintptr_t)heap + from + 4095) & ~(uintptr_t)4095;
    uintptr_t end = ((uintptr_t)heap + from + bytes) & ~(uintptr_t)4095;
    if (end > start) {
        madvise((void *)start, end - start, MADV_DONTNEED);
    }
#else
    (void)heap;
    (void)from;
    (void)bytes;
#endif
}
