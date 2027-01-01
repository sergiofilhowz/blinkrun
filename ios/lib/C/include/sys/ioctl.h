#pragma once
#include <sys/ttycom.h>
#include <sys/filio.h>
#include <sys/sockio.h>
int ioctl(int, unsigned long, ...);
struct ttysize {
    unsigned short ts_lines;
    unsigned short ts_cols;
    unsigned short ts_xxx;
    unsigned short ts_yyy;
};
#define TIOCGSIZE TIOCGWINSZ
#define TIOCSSIZE TIOCSWINSZ
