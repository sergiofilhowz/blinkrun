#pragma once
#include <_types.h>
#define FD_SETSIZE 1024
#define NFDBITS 32
typedef int32_t fd_mask;
typedef struct fd_set { int32_t fds_bits[32]; } fd_set;
#define FD_ZERO(set) \
    do { \
        for (int __i = 0; __i < 32; __i++) (set)->fds_bits[__i] = 0; \
    } while (0)
#define FD_SET(d, set) ((void)((set)->fds_bits[(d) / 32] |= (int32_t)(1U << ((d) % 32))))
#define FD_CLR(d, set) ((void)((set)->fds_bits[(d) / 32] &= ~(int32_t)(1U << ((d) % 32))))
#define FD_ISSET(d, set) (((set)->fds_bits[(d) / 32] & (int32_t)(1U << ((d) % 32))) != 0)
#define FD_COPY(from, to) ((void)(*(to) = *(from)))
int select(int, fd_set *, fd_set *, fd_set *, struct timeval *);
int pselect(int, fd_set *, fd_set *, fd_set *, const struct timespec *, const sigset_t *);
