// What several threads may do to one place at once, in C: each way adds one, or takes a lock around what does.
#include "atoms.h"
#include <stdatomic.h>
#include <stdbool.h>
#include <stdint.h>

static _Atomic long plain, by_plus, by_other, fetched, swapped;
static _Atomic long weak_swap;
static long old_add, old_sync, old_swap, locked, flagged, tested;
static _Atomic double real;
static _Atomic unsigned char small;
static atomic_flag flag = ATOMIC_FLAG_INIT;
static _Atomic int lock;
static char test;
static _Atomic unsigned long bits;
static long flips;
typedef struct { unsigned long a, b; } two;
static _Alignas(16) two pair;

const char *name_of(int which) {
    static const char *const names[] = {"x++", "x += 1", "x = x + 1 by exchange", "atomic_fetch_add", "compare_exchange_weak", "__atomic_add_fetch", "__sync_fetch_and_add",
        "__sync_bool_compare_and_swap", "__atomic_compare_exchange_n", "a lock by exchange", "atomic_flag", "__atomic_test_and_set", "double += 1", "unsigned char++", "bits by xor", "two words"};
    return names[which];
}
void work(int which, int times) {
    for (int i = 0; i < times; i++) {
        switch (which) {
        case 0: plain++; break;
        case 1: by_plus += 1; break;
        case 2: { long got = atomic_exchange(&swapped, 0); atomic_fetch_add(&by_other, got + 1); atomic_exchange(&swapped, 0); break; }
        case 3: atomic_fetch_add(&fetched, 1); break;
        case 4: { long was = atomic_load(&weak_swap); while (!atomic_compare_exchange_weak(&weak_swap, &was, was + 1)) {} break; }
        case 5: __atomic_add_fetch(&old_add, 1, __ATOMIC_SEQ_CST); break;
        case 6: __sync_fetch_and_add(&old_sync, 1); break;
        case 7: { long was; do was = old_swap; while (!__sync_bool_compare_and_swap(&old_swap, was, was + 1)); break; }
        case 8: { long was = __atomic_load_n(&tested, __ATOMIC_RELAXED); while (!__atomic_compare_exchange_n(&tested, &was, was + 1, false, __ATOMIC_SEQ_CST, __ATOMIC_RELAXED)) {} break; }
        case 9: while (atomic_exchange(&lock, 1)) {} locked++; atomic_store(&lock, 0); break;
        case 10: while (atomic_flag_test_and_set(&flag)) {} flagged++; atomic_flag_clear(&flag); break;
        case 11: while (__atomic_test_and_set(&test, __ATOMIC_ACQUIRE)) {} flips++; __atomic_clear(&test, __ATOMIC_RELEASE); break;
        case 12: real += 1; break;
        case 13: small++; break;
        case 14: bits ^= 1; break;
        case 15: { two was = pair, now; do { now = (two){was.a + 1, was.b + 2}; } while (!__atomic_compare_exchange(&pair, &was, &now, false, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST)); break; }
        }
    }
}
// The struct that was there, however large it is
long long swap_large(void) {
    typedef struct { long v[6]; } large;
    static large x = {{1, 2, 3, 4, 5, 6}};
    large y = {{10, 20, 30, 40, 50, 60}}, was, now;
    __atomic_exchange(&x, &y, &was, __ATOMIC_SEQ_CST);
    __atomic_load(&x, &now, __ATOMIC_SEQ_CST);
    return (was.v[0] + was.v[5]) * 1000 + now.v[0] + now.v[5];
}
long long result(int which) {
    switch (which) {
    case 0: return plain;
    case 1: return by_plus;
    case 2: return by_other;
    case 3: return fetched;
    case 4: return weak_swap;
    case 5: return old_add;
    case 6: return old_sync;
    case 7: return old_swap;
    case 8: return tested;
    case 9: return locked;
    case 10: return flagged;
    case 11: return flips;
    case 12: return (long long)real;
    case 13: return small;
    case 14: return (long long)bits;
    default: return pair.b == 2 * pair.a ? (long long)pair.a : -1;
    }
}
