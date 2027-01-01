#pragma once
#include <os/availability.h>
#include <stddef.h>
#include <stdint.h>
#include <sys/cdefs.h>
#define OS_NORETURN __attribute__((__noreturn__))
#define OS_NOTHROW __attribute__((__nothrow__))
#define OS_NONNULL1 __attribute__((__nonnull__(1)))
#define OS_NONNULL2 __attribute__((__nonnull__(2)))
#define OS_NONNULL3 __attribute__((__nonnull__(3)))
#define OS_NONNULL_ALL __attribute__((__nonnull__))
#define OS_SENTINEL __attribute__((__sentinel__))
#define OS_PURE __attribute__((__pure__))
#define OS_CONST __attribute__((__const__))
#define OS_WARN_RESULT __attribute__((__warn_unused_result__))
#define OS_MALLOC __attribute__((__malloc__))
#define OS_USED __attribute__((__used__))
#define OS_UNUSED __attribute__((__unused__))
#define OS_COLD __attribute__((__cold__))
#define OS_WEAK __attribute__((__weak__))
#define OS_WEAK_IMPORT __attribute__((__weak_import__))
#define OS_NOINLINE __attribute__((__noinline__))
#define OS_ALWAYS_INLINE __attribute__((__always_inline__))
#define OS_TRANSPARENT_UNION __attribute__((__transparent_union__))
#define OS_ALIGNED(n) __attribute__((__aligned__((n))))
#define OS_FORMAT_PRINTF(x, y) __attribute__((__format__(printf, x, y)))
#define OS_EXPORT extern __attribute__((__visibility__("default")))
#define OS_INLINE static __inline__
#define OS_EXPECT(x, v) __builtin_expect((x), (v))
#define OS_NOESCAPE
#define OS_FALLTHROUGH __attribute__((__fallthrough__))
#define OS_ASSUME_NONNULL_BEGIN
#define OS_ASSUME_NONNULL_END
#define OS_COMPILER_CAN_ASSUME(expr) ((void)0)
#define OS_OVERLOADABLE __attribute__((__overloadable__))
#define OS_ANALYZER_SUPPRESS(reason)
#define OS_SWIFT_UNAVAILABLE(msg)
#define OS_SWIFT_UNAVAILABLE_FROM_ASYNC(msg)
#define OS_SWIFT_NAME(name)
#define OS_REFINED_FOR_SWIFT
#define OS_ENUM(name, type, ...) enum { __VA_ARGS__ }; typedef type name##_t
#define OS_CLOSED_ENUM(name, type, ...) OS_ENUM(name, type, __VA_ARGS__)
#define OS_OPTIONS(name, type, ...) OS_ENUM(name, type, __VA_ARGS__)
#define OS_CLOSED_OPTIONS(name, type, ...) OS_ENUM(name, type, __VA_ARGS__)
#define __OS_STRINGIFY(s) #s
#define OS_STRINGIFY(s) __OS_STRINGIFY(s)
#define __OS_CONCAT(x, y) x##y
#define OS_CONCAT(x, y) __OS_CONCAT(x, y)
#define os_prevent_tail_call_optimization() __asm__("")
#define os_is_compile_time_constant(expr) __builtin_constant_p(expr)
#define os_compiler_barrier() __asm__ __volatile__("" ::: "memory")
#define OS_NOT_TAIL_CALLED
typedef void (*os_function_t)(void *);
