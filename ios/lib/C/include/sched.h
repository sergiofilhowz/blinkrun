#pragma once
#include <_types.h>
#define SCHED_OTHER 1
#define SCHED_RR 2
#define SCHED_FIFO 4
struct sched_param {
    int sched_priority;
    char __opaque[4];
};
int sched_yield(void);
int sched_get_priority_max(int);
int sched_get_priority_min(int);
