#pragma once
#include <linux/types.h>
#include <sys/ioctl.h>
#define FICLONE _IOW(0x94, 9, int)
#define RWF_HIPRI 1
#define RWF_DSYNC 2
#define RWF_SYNC 4
#define RWF_NOWAIT 8
#define RWF_APPEND 16
