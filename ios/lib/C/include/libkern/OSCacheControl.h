#pragma once
#include <stddef.h>
#include <stdint.h>
#define kCacheFunctionPrepareForExecution 1
#define kCacheFunctionFlushDcache 2
int sys_cache_control(int function, void *start, size_t len);
void sys_icache_invalidate(void *start, size_t len);
void sys_dcache_flush(void *start, size_t len);
