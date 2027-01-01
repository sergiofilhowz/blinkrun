#pragma once
#include <_types.h>
typedef unsigned char uuid_t[16];
int gethostuuid(uuid_t, const struct timespec *);
