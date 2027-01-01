#pragma once
#include <stdlib.h>
size_t malloc_usable_size(void *);
int malloc_trim(size_t);
void *memalign(size_t, size_t);
