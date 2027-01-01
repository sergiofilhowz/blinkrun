#pragma once
#include <signal.h>
enum { SFD_CLOEXEC = 02000000, SFD_NONBLOCK = 00004000 };
int signalfd(int, const sigset_t *, int);
