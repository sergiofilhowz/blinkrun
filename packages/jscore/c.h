// Stacks for the engine, and a way from one to another: see src/fibers.kova.
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <stdint.h>
#include <sys/mman.h>
#include <sys/random.h>
#include <time.h>

// Puts away what a function keeps for who called it, and goes on where another did the same.
__attribute__((naked, noinline, unused)) static void jc_swap(uint64_t *from, uint64_t to) {
    __asm__("push %rbp\n"
            "push %rbx\n"
            "push %r12\n"
            "push %r13\n"
            "push %r14\n"
            "push %r15\n"
            "mov %rsp, (%rdi)\n"
            "mov %rsi, %rsp\n"
            "pop %r15\n"
            "pop %r14\n"
            "pop %r13\n"
            "pop %r12\n"
            "pop %rbx\n"
            "pop %rbp\n"
            "ret\n");
}

__attribute__((naked, noinline, unused)) static void jc_first(void) {
    __asm__("1:\n"
            "mov %r13, %rdi\n"
            "call *%r12\n"
            "jmp 1b\n");
}

typedef void (*jc_body)(void *);

// The address is read from memory each time, so that a compiler that sees this knows nothing of
// what happens in there: all that `seen` leads to may be another when it comes back.
static void (*volatile jc_way)(uint64_t *, uint64_t) = jc_swap;

static inline void jc_go(uint64_t *from, uint64_t to, jc_body of, void *seen) {
    (void)of;
    __asm__ volatile("" : : "r"(seen) : "memory");
    jc_way(from, to);
    __asm__ volatile("" : : "r"(seen) : "memory");
}

// A stack of `bytes`, of which the lowest page is nobody's; 0 when there is no memory.
static inline uint64_t jc_stack(uint64_t bytes) {
    void *at = mmap(NULL, bytes, PROT_READ | PROT_WRITE,
                    MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE | MAP_STACK, -1, 0);
    if (at == MAP_FAILED) {
        return 0;
    }
    mprotect(at, 4096, PROT_NONE);
    return (uint64_t)at;
}

// Lays out a stack that calls `body(with)` for ever; gives where it stands.
static inline uint64_t jc_lay_out(uint64_t top, jc_body body, void *with) {
    uint64_t *at = (uint64_t *)(top & ~(uint64_t)15);
    *--at = 0;
    *--at = 0;
    *--at = (uint64_t)jc_first;
    *--at = 0;                 // rbp
    *--at = 0;                 // rbx
    *--at = (uint64_t)body;    // r12
    *--at = (uint64_t)with;    // r13
    *--at = 0;                 // r14
    *--at = 0;                 // r15
    return (uint64_t)at;
}

// By how many milliseconds the clock of who runs the scripts is ahead of the machine's
static double jc_ahead;
static inline void jc_set_ahead(double ms) { jc_ahead = ms; }

static inline double jc_now(void) {
    struct timespec t;
    clock_gettime(CLOCK_REALTIME, &t);
    double ms = (double)t.tv_sec * 1000.0 + (double)(t.tv_nsec / 1000000);
    return jc_ahead == 0 ? ms : (double)(int64_t)(ms + jc_ahead);
}

static inline uint64_t jc_random(void) {
    uint64_t x = 0;
    if (getrandom(&x, 8, 0) != 8) {
        x = (uint64_t)(uintptr_t)&x;
    }
    return x;
}
