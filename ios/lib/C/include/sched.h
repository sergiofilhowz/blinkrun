#pragma once
#include <_types.h>
#define SCHED_OTHER 1
#define SCHED_RR 2
#define SCHED_FIFO 4
#define CPU_SETSIZE 1024
typedef unsigned long __cpu_mask;
typedef struct { __cpu_mask __bits[16]; } cpu_set_t;
struct sched_param {
    int sched_priority;
    char __opaque[4];
};
#define CPU_ZERO(set) \
    do { \
        for (int __i = 0; __i < 16; __i++) (set)->__bits[__i] = 0; \
    } while (0)
#define CPU_SET(n, set) \
    ((size_t)(n) < 1024 ? ((set)->__bits[(size_t)(n) / 64] |= 1UL << ((size_t)(n) % 64)) : 0)
#define CPU_CLR(n, set) \
    ((size_t)(n) < 1024 ? ((set)->__bits[(size_t)(n) / 64] &= ~(1UL << ((size_t)(n) % 64))) : 0)
#define CPU_ISSET(n, set) \
    ((size_t)(n) < 1024 ? ((set)->__bits[(size_t)(n) / 64] >> ((size_t)(n) % 64)) & 1 : 0)
int __cpu_count(const cpu_set_t *);
#define CPU_COUNT(set) __cpu_count(set)
int sched_yield(void);
int sched_getaffinity(pid_t, size_t, cpu_set_t *);
int sched_setaffinity(pid_t, size_t, const cpu_set_t *);
int sched_get_priority_max(int);
int sched_get_priority_min(int);
