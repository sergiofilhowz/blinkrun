#pragma once
#include <_types.h>
#define __DARWIN_OSSwapInt16(x) ((uint16_t)__builtin_bswap16((uint16_t)(x)))
#define __DARWIN_OSSwapInt32(x) ((uint32_t)__builtin_bswap32((uint32_t)(x)))
#define __DARWIN_OSSwapInt64(x) ((uint64_t)__builtin_bswap64((uint64_t)(x)))
#define __DARWIN_OSSwapConstInt16(x) __DARWIN_OSSwapInt16(x)
#define __DARWIN_OSSwapConstInt32(x) __DARWIN_OSSwapInt32(x)
#define __DARWIN_OSSwapConstInt64(x) __DARWIN_OSSwapInt64(x)
