#pragma once
#include <mach/time_value.h>
#include <stdint.h>
typedef int alarm_type_t;
typedef int sleep_type_t;
typedef int clock_id_t;
typedef int clock_flavor_t;
typedef int *clock_attr_t;
typedef int clock_res_t;
struct mach_timespec {
    unsigned int tv_sec;
    clock_res_t tv_nsec;
};
typedef struct mach_timespec mach_timespec_t;
#define SYSTEM_CLOCK 0
#define CALENDAR_CLOCK 1
#define REALTIME_CLOCK 0
#define CLOCK_GET_TIME_RES 1
#define NSEC_PER_USEC 1000ull
#define USEC_PER_SEC 1000000ull
#define NSEC_PER_SEC 1000000000ull
#define NSEC_PER_MSEC 1000000ull
#define TIME_ABSOLUTE 0x00
#define TIME_RELATIVE 0x01
#define ADD_MACH_TIMESPEC(t1, t2) \
    do { \
        if (((t1)->tv_nsec += (t2)->tv_nsec) >= (clock_res_t)NSEC_PER_SEC) { \
            (t1)->tv_nsec -= (clock_res_t)NSEC_PER_SEC; \
            (t1)->tv_sec += 1; \
        } \
        (t1)->tv_sec += (t2)->tv_sec; \
    } while (0)
#define SUB_MACH_TIMESPEC(t1, t2) \
    do { \
        if (((t1)->tv_nsec -= (t2)->tv_nsec) < 0) { \
            (t1)->tv_nsec += (clock_res_t)NSEC_PER_SEC; \
            (t1)->tv_sec -= 1; \
        } \
        (t1)->tv_sec -= (t2)->tv_sec; \
    } while (0)
#define CMP_MACH_TIMESPEC(t1, t2) ((t1)->tv_sec > (t2)->tv_sec ? +1 : ((t1)->tv_sec < (t2)->tv_sec ? -1 : (t1)->tv_nsec - (t2)->tv_nsec))
