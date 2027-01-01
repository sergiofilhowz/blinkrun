#pragma once
#include <_types.h>
#define FD_SETSIZE 1024
typedef long fd_mask;
typedef struct { fd_mask fds_bits[16]; } fd_set;
#define FD_ZERO(set) \
    do { \
        for (int __i = 0; __i < 16; __i++) (set)->fds_bits[__i] = 0; \
    } while (0)
#define FD_SET(d, set) ((void)((set)->fds_bits[(d) / 64] |= 1UL << ((d) % 64)))
#define FD_CLR(d, set) ((void)((set)->fds_bits[(d) / 64] &= ~(1UL << ((d) % 64))))
#define FD_ISSET(d, set) (((set)->fds_bits[(d) / 64] & (1UL << ((d) % 64))) != 0)
int select(int, fd_set *, fd_set *, fd_set *, struct timeval *);
