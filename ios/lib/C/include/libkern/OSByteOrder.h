#pragma once
#include <libkern/_OSByteOrder.h>
#include <stddef.h>
#include <string.h>
enum { OSUnknownByteOrder, OSLittleEndian, OSBigEndian };
static inline int32_t OSHostByteOrder(void) { return OSLittleEndian; }
static inline uint16_t _OSSwapInt16(uint16_t x) { return __builtin_bswap16(x); }
static inline uint32_t _OSSwapInt32(uint32_t x) { return __builtin_bswap32(x); }
static inline uint64_t _OSSwapInt64(uint64_t x) { return __builtin_bswap64(x); }
#define OSSwapConstInt16(x) __DARWIN_OSSwapConstInt16(x)
#define OSSwapInt16(x) __DARWIN_OSSwapInt16(x)
#define OSSwapBigToHostConstInt16(x) OSSwapConstInt16(x)
#define OSSwapHostToBigConstInt16(x) OSSwapConstInt16(x)
#define OSSwapLittleToHostConstInt16(x) ((uint16_t)(x))
#define OSSwapHostToLittleConstInt16(x) ((uint16_t)(x))
#define OSSwapBigToHostInt16(x) OSSwapInt16(x)
#define OSSwapHostToBigInt16(x) OSSwapInt16(x)
#define OSSwapLittleToHostInt16(x) ((uint16_t)(x))
#define OSSwapHostToLittleInt16(x) ((uint16_t)(x))
static inline uint16_t _OSReadInt16(const volatile void *base, uintptr_t at) {
    uint16_t x;
    memcpy(&x, (const char *)base + at, sizeof x);
    return x;
}
static inline void _OSWriteInt16(volatile void *base, uintptr_t at, uint16_t x) { memcpy((char *)base + at, &x, sizeof x); }
#define OSReadSwapInt16(base, at) OSSwapInt16(_OSReadInt16(base, at))
#define OSWriteSwapInt16(base, at, x) _OSWriteInt16(base, at, OSSwapInt16(x))
#define OSReadLittleInt16(base, at) _OSReadInt16(base, at)
#define OSWriteLittleInt16(base, at, x) _OSWriteInt16(base, at, x)
#define OSReadBigInt16(base, at) OSReadSwapInt16(base, at)
#define OSWriteBigInt16(base, at, x) OSWriteSwapInt16(base, at, x)
#define OSSwapConstInt32(x) __DARWIN_OSSwapConstInt32(x)
#define OSSwapInt32(x) __DARWIN_OSSwapInt32(x)
#define OSSwapBigToHostConstInt32(x) OSSwapConstInt32(x)
#define OSSwapHostToBigConstInt32(x) OSSwapConstInt32(x)
#define OSSwapLittleToHostConstInt32(x) ((uint32_t)(x))
#define OSSwapHostToLittleConstInt32(x) ((uint32_t)(x))
#define OSSwapBigToHostInt32(x) OSSwapInt32(x)
#define OSSwapHostToBigInt32(x) OSSwapInt32(x)
#define OSSwapLittleToHostInt32(x) ((uint32_t)(x))
#define OSSwapHostToLittleInt32(x) ((uint32_t)(x))
static inline uint32_t _OSReadInt32(const volatile void *base, uintptr_t at) {
    uint32_t x;
    memcpy(&x, (const char *)base + at, sizeof x);
    return x;
}
static inline void _OSWriteInt32(volatile void *base, uintptr_t at, uint32_t x) { memcpy((char *)base + at, &x, sizeof x); }
#define OSReadSwapInt32(base, at) OSSwapInt32(_OSReadInt32(base, at))
#define OSWriteSwapInt32(base, at, x) _OSWriteInt32(base, at, OSSwapInt32(x))
#define OSReadLittleInt32(base, at) _OSReadInt32(base, at)
#define OSWriteLittleInt32(base, at, x) _OSWriteInt32(base, at, x)
#define OSReadBigInt32(base, at) OSReadSwapInt32(base, at)
#define OSWriteBigInt32(base, at, x) OSWriteSwapInt32(base, at, x)
#define OSSwapConstInt64(x) __DARWIN_OSSwapConstInt64(x)
#define OSSwapInt64(x) __DARWIN_OSSwapInt64(x)
#define OSSwapBigToHostConstInt64(x) OSSwapConstInt64(x)
#define OSSwapHostToBigConstInt64(x) OSSwapConstInt64(x)
#define OSSwapLittleToHostConstInt64(x) ((uint64_t)(x))
#define OSSwapHostToLittleConstInt64(x) ((uint64_t)(x))
#define OSSwapBigToHostInt64(x) OSSwapInt64(x)
#define OSSwapHostToBigInt64(x) OSSwapInt64(x)
#define OSSwapLittleToHostInt64(x) ((uint64_t)(x))
#define OSSwapHostToLittleInt64(x) ((uint64_t)(x))
static inline uint64_t _OSReadInt64(const volatile void *base, uintptr_t at) {
    uint64_t x;
    memcpy(&x, (const char *)base + at, sizeof x);
    return x;
}
static inline void _OSWriteInt64(volatile void *base, uintptr_t at, uint64_t x) { memcpy((char *)base + at, &x, sizeof x); }
#define OSReadSwapInt64(base, at) OSSwapInt64(_OSReadInt64(base, at))
#define OSWriteSwapInt64(base, at, x) _OSWriteInt64(base, at, OSSwapInt64(x))
#define OSReadLittleInt64(base, at) _OSReadInt64(base, at)
#define OSWriteLittleInt64(base, at, x) _OSWriteInt64(base, at, x)
#define OSReadBigInt64(base, at) OSReadSwapInt64(base, at)
#define OSWriteBigInt64(base, at, x) OSWriteSwapInt64(base, at, x)
#define OSReadLittleInt(base, at) OSReadLittleInt32(base, at)
#define OSReadBigInt(base, at) OSReadBigInt32(base, at)
