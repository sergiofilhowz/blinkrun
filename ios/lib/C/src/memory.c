// Memory: chunks of 64 KB out of one great range of addresses, that the system gives when they are
// first touched. A chunk holds blocks of one size; what is larger than half of one has chunks of
// its own.
#include "native.h"
#include <errno.h>
#include <malloc.h>
#include <malloc/malloc.h>
#include <stdint.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/syscall.h>

#define CHUNK 65536UL
#define RANGE (64UL << 30)
#define MOST 32640

// At the beginning of a chunk
struct chunk {
    // Of its blocks, or 0 if it is the first of a large one
    unsigned size;
    // How many chunks there are in a row
    unsigned count;
    size_t bytes;
    // In the list of free ones
    struct chunk *next;
    long unused[5];
};
#define HEAD sizeof(struct chunk)

struct block { struct block *next; };

// Free blocks of each size, and what is left of the chunk that new ones are cut from
static struct block *free_blocks[64];
static char *fresh[64], *fresh_end[64];
static char *next_chunk, *last_chunk;
// Free chunks, by their address
static struct chunk *free_chunks;

// Sixteens up to 512, then four sizes to each doubling
static inline unsigned kind_of(size_t size) {
    if (size <= 512) return size ? (unsigned)((size - 1) >> 4) : 0;
    unsigned log = 63 - __builtin_clzl(size - 1);
    return 32 + (log - 9) * 4 + (unsigned)((size - 1) >> (log - 2) & 3);
}

static inline unsigned size_of(unsigned kind) {
    if (kind < 32) return (kind + 1) << 4;
    kind -= 32;
    return (5 + (kind & 3)) << (7 + (kind >> 2));
}

static struct chunk *take_chunks(unsigned count) {
    struct chunk **at = &free_chunks;
    for (; *at; at = &(*at)->next) {
        struct chunk *c = *at;
        if (c->count < count) continue;
        if (c->count == count) {
            *at = c->next;
        } else {
            struct chunk *rest = (struct chunk *)((char *)c + count * CHUNK);
            rest->count = c->count - count;
            rest->next = c->next;
            *at = rest;
        }
        c->count = count;
        return c;
    }
    if (!next_chunk) {
        long from = (long)mmap(0, RANGE, PROT_READ | PROT_WRITE,
                               MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE, -1, 0);
        if (from == -1) return 0;
        next_chunk = (char *)((from + CHUNK - 1) & ~(CHUNK - 1));
        last_chunk = (char *)from + RANGE;
    }
    if ((size_t)(last_chunk - next_chunk) < count * CHUNK) {
        errno = ENOMEM;
        return 0;
    }
    struct chunk *c = (struct chunk *)next_chunk;
    next_chunk += count * CHUNK;
    c->count = count;
    return c;
}

static void give_chunks(struct chunk *c) {
    // What nobody uses goes back to the system.
    if (c->count > 4) {
        madvise((char *)c + 4096, c->count * CHUNK - 4096, MADV_DONTNEED);
    }
    struct chunk **at = &free_chunks;
    struct chunk *before = 0;
    while (*at && *at < c) {
        before = *at;
        at = &before->next;
    }
    c->next = *at;
    if (c->next && (char *)c + c->count * CHUNK == (char *)c->next) {
        c->count += c->next->count;
        c->next = c->next->next;
    }
    if (before && (char *)before + before->count * CHUNK == (char *)c) {
        before->count += c->count;
        before->next = c->next;
    } else {
        *at = c;
    }
}

static void *more(unsigned kind) {
    unsigned size = size_of(kind);
    if (fresh_end[kind] - fresh[kind] < (long)size) {
        struct chunk *c = take_chunks(1);
        if (!c) return 0;
        c->size = size;
        fresh[kind] = (char *)c + HEAD;
        fresh_end[kind] = (char *)c + CHUNK;
    }
    void *out = fresh[kind];
    fresh[kind] += size;
    return out;
}

static void *large(size_t size) {
    if (size > RANGE / 2) {
        errno = ENOMEM;
        return 0;
    }
    struct chunk *c = take_chunks((unsigned)((size + HEAD + CHUNK - 1) / CHUNK));
    if (!c) return 0;
    c->size = 0;
    c->bytes = c->count * CHUNK - HEAD;
    return (char *)c + HEAD;
}

#ifdef __IN_SWIFT

// What one of them asks for the other may give back.
void *malloc(size_t size) { return __native_alloc(size ? size : 1); }
void free(void *at) { if (at) __native_free(at); }
size_t malloc_usable_size(void *at) { return at ? __native_size(at) : 0; }
#define ROOM(at) __native_room(at)
#define RESIZE(at, size) __native_resize(at, size)

#else

void *malloc(size_t size) {
    if (size > MOST) return large(size);
    unsigned kind = kind_of(size);
    struct block *b = free_blocks[kind];
    if (!b) return more(kind);
    free_blocks[kind] = b->next;
    return b;
}

static inline struct chunk *chunk_of(const void *at) {
    return (struct chunk *)((uintptr_t)at & ~(CHUNK - 1));
}

void free(void *at) {
    if (!at) return;
    struct chunk *c = chunk_of(at);
    if (!c->size) {
        give_chunks(c);
        return;
    }
    unsigned kind = kind_of(c->size);
    struct block *b = at;
    b->next = free_blocks[kind];
    free_blocks[kind] = b;
}

size_t malloc_usable_size(void *at) {
    if (!at) return 0;
    struct chunk *c = chunk_of(at);
    if (c->size) return c->size;
    return c->bytes - ((char *)at - (char *)c - HEAD);
}
#define ROOM(at) malloc_usable_size(at)
#define RESIZE(at, size)

#endif

size_t malloc_size(const void *at) { return malloc_usable_size((void *)at); }
size_t malloc_good_size(size_t size) { return size > MOST ? size : size_of(kind_of(size)); }
int malloc_trim(size_t left) { return 0; }

void *calloc(size_t count, size_t size) {
    size_t all;
    if (__builtin_mul_overflow(count, size, &all)) {
        errno = ENOMEM;
        return 0;
    }
    void *at = malloc(all);
    if (at) memset(at, 0, all);
    return at;
}

void *realloc(void *at, size_t size) {
    if (!at) return malloc(size);
    if (!size) {
        free(at);
        return malloc(0);
    }
    size_t had = ROOM(at);
    // It stays where it is while no more than half would be lost.
    if (size <= had && (size >= had / 2 || had <= 64)) {
        RESIZE(at, size);
        return at;
    }
    void *to = malloc(size);
    if (!to) return 0;
    memcpy(to, at, had < size ? had : size);
    free(at);
    return to;
}

void *reallocarray(void *at, size_t count, size_t size) {
    size_t all;
    if (__builtin_mul_overflow(count, size, &all)) {
        errno = ENOMEM;
        return 0;
    }
    return realloc(at, all);
}

void *aligned_alloc(size_t align, size_t size) {
    if (align <= 16) return malloc(size);
#ifdef __IN_SWIFT
    __native_fail("not ready: memory at a multiple of more than 16", 86);
#endif
    if (align > 32768 || (align & (align - 1))) {
        errno = EINVAL;
        return 0;
    }
    // In the first chunk of a large one, so that its beginning is found from there
    char *at = large(size < CHUNK ? size + align + CHUNK : size + align);
    if (!at) return 0;
    return (void *)(((uintptr_t)at + align - 1) & ~(align - 1));
}

void *memalign(size_t align, size_t size) { return aligned_alloc(align, size); }
void *valloc(size_t size) { return aligned_alloc(4096, size); }

int posix_memalign(void **to, size_t align, size_t size) {
    if (align < sizeof(void *) || (align & (align - 1))) return EINVAL;
    void *at = aligned_alloc(align, size);
    if (!at) return ENOMEM;
    *to = at;
    return 0;
}
