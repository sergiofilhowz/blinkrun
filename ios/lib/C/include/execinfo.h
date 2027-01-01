#pragma once
#include <stddef.h>
#include <stdint.h>
int backtrace(void **, int);
int backtrace_from_fp(void *, void **, int);
char **backtrace_symbols(void *const *, int);
void backtrace_symbols_fd(void *const *, int, int);
size_t backtrace_async(void **, size_t, uint32_t *);
