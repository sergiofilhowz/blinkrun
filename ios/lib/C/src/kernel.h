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
#define OWN_NONBLOCK 04000
#define OWN_PATH 010000000
#define OWN_NOFOLLOW 0x100

// Where there are other stacks, none may hold up the process: a call that would have to wait is made when it needn't.

// What the program thinks of a file that Swift has made, which never blocks for the kernel: 1 that it blocks, 2 that it
// doesn't, and 0 of any other
int __file_way(int file);
void __file_way_is(int file, int way);
// Whether a `fork` is to close a file: no process of an iPhone's forks, so that is only remembered.
int __fork_closes(int file);
int __fork_closes_is(int file, int closes);
// Whether who reads or writes waits
int __file_blocks(int file);
// Waits for events as `poll` has them: what came, or 0 if the time did, which is one of `__native_time`, or 0 for none
int __wait_file(int file, int events, unsigned long until);
// Waits for what has given EAGAIN, as long as the file's options let it. 0: no more.
int __wait_again(int file, int events);
// Waits as long as a socket's options let it, whether or not the file blocks.
int __wait_most(int file, int events);
// The same where it isn't known yet whether there is something
int __wait_turn(int file, int events);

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
#define OWN_DONTWAIT 0x40
