#pragma once
#include <sys/types.h>
#define ITIMER_REAL 0
#define ITIMER_VIRTUAL 1
#define ITIMER_PROF 2
struct timezone { int tz_minuteswest, tz_dsttime; };
struct itimerval { struct timeval it_interval, it_value; };
int gettimeofday(struct timeval *, void *);
int utimes(const char *, const struct timeval[2]);
int futimes(int, const struct timeval[2]);
int lutimes(const char *, const struct timeval[2]);
int getitimer(int, struct itimerval *);
int setitimer(int, const struct itimerval *, struct itimerval *);
#define timerisset(t) ((t)->tv_sec || (t)->tv_usec)
#define timerclear(t) ((t)->tv_sec = (t)->tv_usec = 0)
#define timercmp(a, b, how) \
    ((a)->tv_sec == (b)->tv_sec ? (a)->tv_usec how(b)->tv_usec : (a)->tv_sec how(b)->tv_sec)
#define timeradd(a, b, to) \
    do { \
        (to)->tv_sec = (a)->tv_sec + (b)->tv_sec; \
        (to)->tv_usec = (a)->tv_usec + (b)->tv_usec; \
        if ((to)->tv_usec >= 1000000) (to)->tv_sec++, (to)->tv_usec -= 1000000; \
    } while (0)
#define timersub(a, b, to) \
    do { \
        (to)->tv_sec = (a)->tv_sec - (b)->tv_sec; \
        (to)->tv_usec = (a)->tv_usec - (b)->tv_usec; \
        if ((to)->tv_usec < 0) (to)->tv_sec--, (to)->tv_usec += 1000000; \
    } while (0)
#define TIMEVAL_TO_TIMESPEC(from, to) \
    do { \
        (to)->tv_sec = (from)->tv_sec; \
        (to)->tv_nsec = (from)->tv_usec * 1000; \
    } while (0)
#define TIMESPEC_TO_TIMEVAL(to, from) \
    do { \
        (to)->tv_sec = (from)->tv_sec; \
        (to)->tv_usec = (suseconds_t)((from)->tv_nsec / 1000); \
    } while (0)
#include <sys/select.h>
struct clockinfo {
    int hz;
    int tick;
    int tickadj;
    int stathz;
    int profhz;
};
int adjtime(const struct timeval *, struct timeval *);
int settimeofday(const struct timeval *, const struct timezone *);
