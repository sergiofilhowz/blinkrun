#pragma once
#include <sys/ttycom.h>
#include <sys/filio.h>
#include <sys/sockio.h>
int ioctl(int, unsigned long, ...);
