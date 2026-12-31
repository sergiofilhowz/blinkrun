// What the compiler and the programs it makes need of memory: words at an address, pages, and a
// way into code. An address is a number here, as all that generated code holds lies outside of what
// Kova knows.
#include <stdbool.h>
#include <stdint.h>
#include <string.h>
#include <sys/mman.h>

static inline uint64_t sw_get64(uint64_t at) {
    uint64_t x;
    memcpy(&x, (const void *)at, 8);
    return x;
}

static inline uint32_t sw_get32(uint64_t at) {
    uint32_t x;
    memcpy(&x, (const void *)at, 4);
    return x;
}

static inline uint16_t sw_get16(uint64_t at) {
    uint16_t x;
    memcpy(&x, (const void *)at, 2);
    return x;
}

static inline uint8_t sw_get8(uint64_t at) { return *(const uint8_t *)at; }

static inline void sw_set64(uint64_t at, uint64_t x) { memcpy((void *)at, &x, 8); }

static inline void sw_set32(uint64_t at, uint32_t x) { memcpy((void *)at, &x, 4); }

static inline void sw_set16(uint64_t at, uint16_t x) { memcpy((void *)at, &x, 2); }

static inline void sw_set8(uint64_t at, uint8_t x) { *(uint8_t *)at = x; }

static inline void sw_move(uint64_t to, uint64_t from, uint64_t bytes) {
    memmove((void *)to, (const void *)from, bytes);
}

static inline void sw_fill(uint64_t at, uint8_t byte, uint64_t bytes) {
    memset((void *)at, byte, bytes);
}

static inline int32_t sw_compare(uint64_t a, uint64_t b, uint64_t bytes) {
    return memcmp((const void *)a, (const void *)b, bytes);
}

// From Kova's memory to an address, and back
static inline void sw_put(uint64_t to, const uint8_t *from, uint64_t bytes) {
    memcpy((void *)to, from, bytes);
}

static inline void sw_take(uint8_t *to, uint64_t from, uint64_t bytes) {
    memcpy(to, (const void *)from, bytes);
}

// Pages that take no memory until they are written; 0 if there are none.
static inline uint64_t sw_pages(uint64_t bytes, bool code) {
    int kind = PROT_READ | PROT_WRITE | (code ? PROT_EXEC : 0);
    void *at = mmap(NULL, bytes, kind, MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE, -1, 0);
    return at == MAP_FAILED ? 0 : (uint64_t)at;
}

static inline void sw_give_pages(uint64_t at, uint64_t bytes) { munmap((void *)at, bytes); }

// Pages that nobody may touch, as those below a stack
static inline void sw_guard(uint64_t at, uint64_t bytes) {
    mprotect((void *)at, bytes, PROT_NONE);
}

static inline uint64_t sw_enter(uint64_t code, uint64_t a, uint64_t b) {
    return ((uint64_t(*)(uint64_t, uint64_t))code)(a, b);
}

static inline double sw_f64(uint64_t bits) {
    double x;
    memcpy(&x, &bits, 8);
    return x;
}

static inline uint64_t sw_bits(double x) {
    uint64_t bits;
    memcpy(&bits, &x, 8);
    return bits;
}
