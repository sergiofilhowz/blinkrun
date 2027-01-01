#pragma once
#include <machine/endian.h>
#define bswap16(x) __builtin_bswap16(x)
#define bswap32(x) __builtin_bswap32(x)
#define bswap64(x) __builtin_bswap64(x)
#define htobe16(x) bswap16((uint16_t)(x))
#define htobe32(x) bswap32((uint32_t)(x))
#define htobe64(x) bswap64((uint64_t)(x))
#define htole16(x) ((uint16_t)(x))
#define htole32(x) ((uint32_t)(x))
#define htole64(x) ((uint64_t)(x))
#define be16toh(x) htobe16(x)
#define be32toh(x) htobe32(x)
#define be64toh(x) htobe64(x)
#define le16toh(x) htole16(x)
#define le32toh(x) htole32(x)
#define le64toh(x) htole64(x)
#define __ENDIAN_PAIR(N)                                                       \
    static inline uint##N##_t le##N##dec(const void *at) {                     \
        uint##N##_t x;                                                         \
        __builtin_memcpy(&x, at, sizeof x);                                    \
        return x;                                                              \
    }                                                                          \
    static inline uint##N##_t be##N##dec(const void *at) { return bswap##N(le##N##dec(at)); } \
    static inline void le##N##enc(void *at, uint##N##_t x) { __builtin_memcpy(at, &x, sizeof x); } \
    static inline void be##N##enc(void *at, uint##N##_t x) { le##N##enc(at, bswap##N(x)); }
__ENDIAN_PAIR(16)
__ENDIAN_PAIR(32)
__ENDIAN_PAIR(64)
#undef __ENDIAN_PAIR
