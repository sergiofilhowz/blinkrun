#pragma once
#include <os/base.h>
#include <stdbool.h>
#define OS_LOCK_API_VERSION 20160309
#define OS_UNFAIR_LOCK_AVAILABILITY
typedef struct os_unfair_lock_s {
    uint32_t _os_unfair_lock_opaque;
} os_unfair_lock, *os_unfair_lock_t;
#define OS_UNFAIR_LOCK_INIT ((os_unfair_lock){0})
void os_unfair_lock_lock(os_unfair_lock_t);
bool os_unfair_lock_trylock(os_unfair_lock_t);
void os_unfair_lock_unlock(os_unfair_lock_t);
void os_unfair_lock_assert_owner(const os_unfair_lock *);
void os_unfair_lock_assert_not_owner(const os_unfair_lock *);
typedef enum : uint32_t { OS_UNFAIR_LOCK_FLAG_NONE = 0, OS_UNFAIR_LOCK_FLAG_ADAPTIVE_SPIN = 0x40000 } os_unfair_lock_flags_t, __os_unfair_lock_flags_t;
void os_unfair_lock_lock_with_flags(os_unfair_lock_t, os_unfair_lock_flags_t);
