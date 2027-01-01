// What the kernel has other numbers and shapes for than the headers, which are Apple's
#pragma once
#include "native.h"
#include <signal.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <time.h>

// ---- errors ----

// A number of `errno` for one of the kernel's
int __error_of(long kernel);
// What a call gives, for functions that give what is wrong instead of leaving it in `errno`
int __why(long result);
// For what an iPhone does and isn't done here yet: the program ends and says it
_Noreturn void __not_ready(const char *call, long what);

// ---- files ----

#define HERE (-100)
#define OWN_FOLDER(folder) ((folder) == AT_FDCWD ? HERE : (folder))
int __open_flags(int flags);
int __flags_of(int kernel);
#define OWN_CLOEXEC 02000000
#define OWN_PATH 010000000
#define OWN_NOFOLLOW 0x100

// ---- signals, clocks ----

// 0 for one that the kernel doesn't have
int __own_signal(int s);
int __signal_of(int own);
unsigned long __own_signals(sigset_t set);
sigset_t __signals_of(unsigned long own);
int __own_clock(clockid_t clock);

// ---- sockets ----

#define OWN_FAMILY(f) ((f) == AF_INET6 ? 10 : (f))
struct own_address { unsigned char bytes[128]; };
socklen_t __own_address(struct own_address *to, const void *from, socklen_t n);
// Gives an address of the kernel's, as far as there is room
void __give_address(const struct own_address *from, socklen_t n, void *to, socklen_t *room);
int __own_flags(int flags);
