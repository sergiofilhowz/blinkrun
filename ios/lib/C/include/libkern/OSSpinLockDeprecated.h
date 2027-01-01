#pragma once
#include <stdbool.h>
#include <stdint.h>
#define OS_SPINLOCK_INIT 0
typedef int32_t OSSpinLock;
bool OSSpinLockTry(volatile OSSpinLock *lock);
void OSSpinLockLock(volatile OSSpinLock *lock);
void OSSpinLockUnlock(volatile OSSpinLock *lock);
