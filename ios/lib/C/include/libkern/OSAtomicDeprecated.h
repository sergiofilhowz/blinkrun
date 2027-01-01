#pragma once
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#define OSATOMIC_DEPRECATED
// One thread at a time runs here, and it is stopped between two instructions: each of these is one.
#define OSMemoryBarrier() __sync_synchronize()
static inline int32_t OSAtomicAdd32(int32_t by, volatile int32_t *at) { return __sync_add_and_fetch(at, by); }
static inline int32_t OSAtomicIncrement32(volatile int32_t *at) { return OSAtomicAdd32(1, at); }
static inline int32_t OSAtomicDecrement32(volatile int32_t *at) { return OSAtomicAdd32(-1, at); }
static inline bool OSAtomicCompareAndSwap32(int32_t was, int32_t is, volatile int32_t *at) { return __sync_bool_compare_and_swap(at, was, is); }
static inline int64_t OSAtomicAdd64(int64_t by, volatile int64_t *at) { return __sync_add_and_fetch(at, by); }
static inline int64_t OSAtomicIncrement64(volatile int64_t *at) { return OSAtomicAdd64(1, at); }
static inline int64_t OSAtomicDecrement64(volatile int64_t *at) { return OSAtomicAdd64(-1, at); }
static inline bool OSAtomicCompareAndSwap64(int64_t was, int64_t is, volatile int64_t *at) { return __sync_bool_compare_and_swap(at, was, is); }
static inline bool OSAtomicCompareAndSwapInt(int was, int is, volatile int *at) { return __sync_bool_compare_and_swap(at, was, is); }
static inline bool OSAtomicCompareAndSwapLong(long was, long is, volatile long *at) { return __sync_bool_compare_and_swap(at, was, is); }
static inline bool OSAtomicCompareAndSwapPtr(void *was, void *is, void *volatile *at) { return __sync_bool_compare_and_swap(at, was, is); }
static inline int32_t OSAtomicOr32(uint32_t with, volatile uint32_t *at) { return __sync_or_and_fetch(at, with); }
static inline int32_t OSAtomicAnd32(uint32_t with, volatile uint32_t *at) { return __sync_and_and_fetch(at, with); }
static inline int32_t OSAtomicXor32(uint32_t with, volatile uint32_t *at) { return __sync_xor_and_fetch(at, with); }
static inline int32_t OSAtomicOr32Orig(uint32_t with, volatile uint32_t *at) { return __sync_fetch_and_or(at, with); }
static inline int32_t OSAtomicAnd32Orig(uint32_t with, volatile uint32_t *at) { return __sync_fetch_and_and(at, with); }
static inline int32_t OSAtomicXor32Orig(uint32_t with, volatile uint32_t *at) { return __sync_fetch_and_xor(at, with); }
// Bit 0 is the highest of the first byte.
static inline bool OSAtomicTestAndSet(uint32_t bit, volatile void *at) {
    uint8_t mask = 0x80 >> (bit & 7);
    return __sync_fetch_and_or((volatile uint8_t *)at + (bit >> 3), mask) & mask;
}
static inline bool OSAtomicTestAndClear(uint32_t bit, volatile void *at) {
    uint8_t mask = 0x80 >> (bit & 7);
    return __sync_fetch_and_and((volatile uint8_t *)at + (bit >> 3), (uint8_t)~mask) & mask;
}
static inline int32_t OSAtomicAdd32Barrier(int32_t by, volatile int32_t *at) { return __sync_add_and_fetch(at, by); }
static inline int32_t OSAtomicIncrement32Barrier(volatile int32_t *at) { return OSAtomicAdd32Barrier(1, at); }
static inline int32_t OSAtomicDecrement32Barrier(volatile int32_t *at) { return OSAtomicAdd32Barrier(-1, at); }
static inline bool OSAtomicCompareAndSwap32Barrier(int32_t was, int32_t is, volatile int32_t *at) { return __sync_bool_compare_and_swap(at, was, is); }
static inline int64_t OSAtomicAdd64Barrier(int64_t by, volatile int64_t *at) { return __sync_add_and_fetch(at, by); }
static inline int64_t OSAtomicIncrement64Barrier(volatile int64_t *at) { return OSAtomicAdd64Barrier(1, at); }
static inline int64_t OSAtomicDecrement64Barrier(volatile int64_t *at) { return OSAtomicAdd64Barrier(-1, at); }
static inline bool OSAtomicCompareAndSwap64Barrier(int64_t was, int64_t is, volatile int64_t *at) { return __sync_bool_compare_and_swap(at, was, is); }
static inline bool OSAtomicCompareAndSwapIntBarrier(int was, int is, volatile int *at) { return __sync_bool_compare_and_swap(at, was, is); }
static inline bool OSAtomicCompareAndSwapLongBarrier(long was, long is, volatile long *at) { return __sync_bool_compare_and_swap(at, was, is); }
static inline bool OSAtomicCompareAndSwapPtrBarrier(void *was, void *is, void *volatile *at) { return __sync_bool_compare_and_swap(at, was, is); }
static inline int32_t OSAtomicOr32Barrier(uint32_t with, volatile uint32_t *at) { return __sync_or_and_fetch(at, with); }
static inline int32_t OSAtomicAnd32Barrier(uint32_t with, volatile uint32_t *at) { return __sync_and_and_fetch(at, with); }
static inline int32_t OSAtomicXor32Barrier(uint32_t with, volatile uint32_t *at) { return __sync_xor_and_fetch(at, with); }
static inline int32_t OSAtomicOr32OrigBarrier(uint32_t with, volatile uint32_t *at) { return __sync_fetch_and_or(at, with); }
static inline int32_t OSAtomicAnd32OrigBarrier(uint32_t with, volatile uint32_t *at) { return __sync_fetch_and_and(at, with); }
static inline int32_t OSAtomicXor32OrigBarrier(uint32_t with, volatile uint32_t *at) { return __sync_fetch_and_xor(at, with); }
// Bit 0 is the highest of the first byte.
static inline bool OSAtomicTestAndSetBarrier(uint32_t bit, volatile void *at) {
    uint8_t mask = 0x80 >> (bit & 7);
    return __sync_fetch_and_or((volatile uint8_t *)at + (bit >> 3), mask) & mask;
}
static inline bool OSAtomicTestAndClearBarrier(uint32_t bit, volatile void *at) {
    uint8_t mask = 0x80 >> (bit & 7);
    return __sync_fetch_and_and((volatile uint8_t *)at + (bit >> 3), (uint8_t)~mask) & mask;
}
