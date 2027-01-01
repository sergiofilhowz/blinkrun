#pragma once
typedef __SIZE_TYPE__ size_t;
void *alloca(size_t);
#define alloca(size) __builtin_alloca(size)
