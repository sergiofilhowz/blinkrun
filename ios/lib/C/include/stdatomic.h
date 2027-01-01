#pragma once
#include <stddef.h>
#include <stdint.h>

typedef enum memory_order {
    memory_order_relaxed = __ATOMIC_RELAXED,
    memory_order_consume = __ATOMIC_CONSUME,
    memory_order_acquire = __ATOMIC_ACQUIRE,
    memory_order_release = __ATOMIC_RELEASE,
    memory_order_acq_rel = __ATOMIC_ACQ_REL,
    memory_order_seq_cst = __ATOMIC_SEQ_CST
} memory_order;

typedef struct atomic_flag { _Atomic(_Bool) _Value; } atomic_flag;

typedef _Atomic(_Bool) atomic_bool;
typedef _Atomic(char) atomic_char;
typedef _Atomic(signed char) atomic_schar;
typedef _Atomic(unsigned char) atomic_uchar;
typedef _Atomic(short) atomic_short;
typedef _Atomic(unsigned short) atomic_ushort;
typedef _Atomic(int) atomic_int;
typedef _Atomic(unsigned int) atomic_uint;
typedef _Atomic(long) atomic_long;
typedef _Atomic(unsigned long) atomic_ulong;
typedef _Atomic(long long) atomic_llong;
typedef _Atomic(unsigned long long) atomic_ullong;
typedef _Atomic(uint_least16_t) atomic_char16_t;
typedef _Atomic(uint_least32_t) atomic_char32_t;
typedef _Atomic(wchar_t) atomic_wchar_t;
typedef _Atomic(int_least8_t) atomic_int_least8_t;
typedef _Atomic(uint_least8_t) atomic_uint_least8_t;
typedef _Atomic(int_least16_t) atomic_int_least16_t;
typedef _Atomic(uint_least16_t) atomic_uint_least16_t;
typedef _Atomic(int_least32_t) atomic_int_least32_t;
typedef _Atomic(uint_least32_t) atomic_uint_least32_t;
typedef _Atomic(int_least64_t) atomic_int_least64_t;
typedef _Atomic(uint_least64_t) atomic_uint_least64_t;
typedef _Atomic(int_fast8_t) atomic_int_fast8_t;
typedef _Atomic(uint_fast8_t) atomic_uint_fast8_t;
typedef _Atomic(int_fast16_t) atomic_int_fast16_t;
typedef _Atomic(uint_fast16_t) atomic_uint_fast16_t;
typedef _Atomic(int_fast32_t) atomic_int_fast32_t;
typedef _Atomic(uint_fast32_t) atomic_uint_fast32_t;
typedef _Atomic(int_fast64_t) atomic_int_fast64_t;
typedef _Atomic(uint_fast64_t) atomic_uint_fast64_t;
typedef _Atomic(intptr_t) atomic_intptr_t;
typedef _Atomic(uintptr_t) atomic_uintptr_t;
typedef _Atomic(size_t) atomic_size_t;
typedef _Atomic(ptrdiff_t) atomic_ptrdiff_t;
typedef _Atomic(intmax_t) atomic_intmax_t;
typedef _Atomic(uintmax_t) atomic_uintmax_t;

#define ATOMIC_BOOL_LOCK_FREE 2
#define ATOMIC_CHAR_LOCK_FREE 2
#define ATOMIC_CHAR16_T_LOCK_FREE 2
#define ATOMIC_CHAR32_T_LOCK_FREE 2
#define ATOMIC_WCHAR_T_LOCK_FREE 2
#define ATOMIC_SHORT_LOCK_FREE 2
#define ATOMIC_INT_LOCK_FREE 2
#define ATOMIC_LONG_LOCK_FREE 2
#define ATOMIC_LLONG_LOCK_FREE 2
#define ATOMIC_POINTER_LOCK_FREE 2

#define ATOMIC_VAR_INIT(value) (value)
#define ATOMIC_FLAG_INIT { 0 }
#define kill_dependency(y) (y)
#define atomic_init(at, x) __c11_atomic_init(at, x)
#define atomic_is_lock_free(at) __c11_atomic_is_lock_free(sizeof(*(at)))
#define atomic_thread_fence(order) __c11_atomic_thread_fence(order)
#define atomic_signal_fence(order) __c11_atomic_signal_fence(order)

#define atomic_store(at, x) __c11_atomic_store(at, x, __ATOMIC_SEQ_CST)
#define atomic_store_explicit(at, x, order) __c11_atomic_store(at, x, order)
#define atomic_load(at) __c11_atomic_load(at, __ATOMIC_SEQ_CST)
#define atomic_load_explicit(at, order) __c11_atomic_load(at, order)
#define atomic_exchange(at, x) __c11_atomic_exchange(at, x, __ATOMIC_SEQ_CST)
#define atomic_exchange_explicit(at, x, order) __c11_atomic_exchange(at, x, order)
#define atomic_compare_exchange_strong(at, was, x) \
    __c11_atomic_compare_exchange_strong(at, was, x, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST)
#define atomic_compare_exchange_strong_explicit(at, was, x, order, failed) \
    __c11_atomic_compare_exchange_strong(at, was, x, order, failed)
#define atomic_compare_exchange_weak(at, was, x) \
    __c11_atomic_compare_exchange_weak(at, was, x, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST)
#define atomic_compare_exchange_weak_explicit(at, was, x, order, failed) \
    __c11_atomic_compare_exchange_weak(at, was, x, order, failed)
#define atomic_fetch_add(at, x) __c11_atomic_fetch_add(at, x, __ATOMIC_SEQ_CST)
#define atomic_fetch_add_explicit(at, x, order) __c11_atomic_fetch_add(at, x, order)
#define atomic_fetch_sub(at, x) __c11_atomic_fetch_sub(at, x, __ATOMIC_SEQ_CST)
#define atomic_fetch_sub_explicit(at, x, order) __c11_atomic_fetch_sub(at, x, order)
#define atomic_fetch_or(at, x) __c11_atomic_fetch_or(at, x, __ATOMIC_SEQ_CST)
#define atomic_fetch_or_explicit(at, x, order) __c11_atomic_fetch_or(at, x, order)
#define atomic_fetch_xor(at, x) __c11_atomic_fetch_xor(at, x, __ATOMIC_SEQ_CST)
#define atomic_fetch_xor_explicit(at, x, order) __c11_atomic_fetch_xor(at, x, order)
#define atomic_fetch_and(at, x) __c11_atomic_fetch_and(at, x, __ATOMIC_SEQ_CST)
#define atomic_fetch_and_explicit(at, x, order) __c11_atomic_fetch_and(at, x, order)

#define atomic_flag_test_and_set(at) __c11_atomic_exchange(&(at)->_Value, 1, __ATOMIC_SEQ_CST)
#define atomic_flag_test_and_set_explicit(at, order) __c11_atomic_exchange(&(at)->_Value, 1, order)
#define atomic_flag_clear(at) __c11_atomic_store(&(at)->_Value, 0, __ATOMIC_SEQ_CST)
#define atomic_flag_clear_explicit(at, order) __c11_atomic_store(&(at)->_Value, 0, order)
