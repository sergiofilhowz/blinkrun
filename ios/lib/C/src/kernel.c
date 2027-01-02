// The kernel's numbers and shapes by Apple's, and the other way
#include "kernel.h"
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <string.h>

// The room of what Swift keeps of them
#define MOST_FILES (1 << 20)

// The numbers up to 34 are the same but for one.
static const unsigned char errors[] = {
    [11] = EAGAIN,           [35] = EDEADLK,         [36] = ENAMETOOLONG,  [37] = ENOLCK,
    [38] = ENOSYS,           [39] = ENOTEMPTY,       [40] = ELOOP,         [42] = ENOMSG,
    [43] = EIDRM,            [60] = ENOSTR,          [61] = ENODATA,       [62] = ETIME,
    [63] = ENOSR,            [66] = EREMOTE,         [67] = ENOLINK,       [71] = EPROTO,
    [72] = EMULTIHOP,        [74] = EBADMSG,         [75] = EOVERFLOW,     [84] = EILSEQ,
    [87] = EUSERS,           [88] = ENOTSOCK,        [89] = EDESTADDRREQ,  [90] = EMSGSIZE,
    [91] = EPROTOTYPE,       [92] = ENOPROTOOPT,     [93] = EPROTONOSUPPORT,
    [94] = ESOCKTNOSUPPORT,  [95] = EOPNOTSUPP,      [96] = EPFNOSUPPORT,  [97] = EAFNOSUPPORT,
    [98] = EADDRINUSE,       [99] = EADDRNOTAVAIL,   [100] = ENETDOWN,     [101] = ENETUNREACH,
    [102] = ENETRESET,       [103] = ECONNABORTED,   [104] = ECONNRESET,   [105] = ENOBUFS,
    [106] = EISCONN,         [107] = ENOTCONN,       [108] = ESHUTDOWN,    [109] = ETOOMANYREFS,
    [110] = ETIMEDOUT,       [111] = ECONNREFUSED,   [112] = EHOSTDOWN,    [113] = EHOSTUNREACH,
    [114] = EALREADY,        [115] = EINPROGRESS,    [116] = ESTALE,       [122] = EDQUOT,
    [125] = ECANCELED,       [130] = EOWNERDEAD,     [131] = ENOTRECOVERABLE,
};

int __error_of(long kernel) {
    int known = kernel > 0 && kernel < (long)sizeof errors ? errors[kernel] : 0;
    return known ? known : (int)kernel;
}

int __why(long result) { return (unsigned long)result > -4096UL ? __error_of(-result) : 0; }

_Noreturn void __not_ready(const char *call, long what) {
    char text[160];
    snprintf(text, sizeof text, "not ready: %s with %ld (0x%lx)", call, what, what);
    __flush_all();
    __native_fail(text, 86);
}

// ---- how a file is opened ----

static const struct { int ours, own; } ways[] = {
    {O_NONBLOCK, 04000},    {O_APPEND, 02000},       {O_ASYNC, 020000},
    {O_SYNC, 04010000},     {O_NOFOLLOW, 0400000},   {O_CREAT, 0100},
    {O_TRUNC, 01000},       {O_EXCL, 0200},          {O_NOCTTY, 0400},
    {O_DIRECTORY, 0200000}, {O_SYMLINK, 010400000},  {O_DSYNC, 010000},
    {O_CLOEXEC, OWN_CLOEXEC},
};

int __open_flags(int flags) {
    int own = flags & O_ACCMODE;
    for (size_t i = 0; i < sizeof ways / sizeof *ways; i++) {
        if (flags & ways[i].ours) own |= ways[i].own;
    }
    return own;
}

int __flags_of(int kernel) {
    int ours = kernel & O_ACCMODE;
    for (size_t i = 0; i < sizeof ways / sizeof *ways; i++) {
        if ((kernel & ways[i].own) == ways[i].own) ours |= ways[i].ours;
    }
    return ours;
}

// ---- files that others wait for ----

static unsigned char *way_of(int file, int make) {
#ifdef __IN_SWIFT
    unsigned char **all = (unsigned char **)(__native_errno() + 4);
#else
    static unsigned char *own;
    unsigned char **all = &own;
#endif
    if (file < 0 || file >= MOST_FILES) return 0;
    if (!*all && make) *all = (unsigned char *)__native_system(SYS_mmap, 0, MOST_FILES, 3, 0x22, -1, 0, 0);
    return *all ? *all + file : 0;
}
int __file_way(int file) {
    unsigned char *way = way_of(file, 0);
    return way ? *way & 3 : 0;
}
// What Swift knows of the file besides, as 8 says, stays true for as long as it is the same one.
void __file_way_is(int file, int way) {
    unsigned char *at = way_of(file, 0);
    if (at) *at = (unsigned char)((*at & (way && *at & 3 ? 12 : 4)) | way);
}
int __fork_closes(int file) {
    unsigned char *way = way_of(file, 0);
    return way && *way & 4;
}
int __fork_closes_is(int file, int closes) {
    unsigned char *at = way_of(file, closes);
    if (at) *at = (unsigned char)((*at & 11) | (closes ? 4 : 0));
    return file;
}
int __file_blocks(int file) {
    int way = __file_way(file);
    if (way) return way == 1;
    return !(__native_system(SYS_fcntl, file, 3, 0, 0, 0, 0, 0) & OWN_NONBLOCK);
}

int __wait_file(int file, int events, unsigned long until) {
    long me = __native_current(0);
    for (;;) {
        __native_stack(NATIVE_WATCH, file, (unsigned long)events);
        if (until) __native_stack(NATIVE_WAKE_AT, me, until);
        __native_stack(NATIVE_PARK, 0, 0);
        if (until) __native_stack(NATIVE_WAKE_AT, me, 0);
        int came = (int)__native_stack(NATIVE_WATCHED, 0, 0);
        if (came || (until && __native_time() >= until)) return came;
    }
}

// Nobody who has waited goes on with the number of a file that was closed meanwhile.
int __wait_again(int file, int events) {
    int came = __file_blocks(file) ? __wait_most(file, events) : 0;
    if (!(came & 32)) return came;
    errno = EBADF;
    return 0;
}
int __wait_most(int file, int events) {
    struct { long seconds, micros; } most = {0, 0};
    int size = sizeof most;
    unsigned long until = 0;
    if (!__native_system(SYS_getsockopt, file, 1, events & 4 ? 21 : 20, (long)&most, (long)&size, 0, 0) && (most.seconds || most.micros)) {
        until = __native_time() + most.seconds * 1000000000UL + most.micros * 1000UL;
    }
    return __wait_file(file, events, until);
}

int __wait_turn(int file, int events) {
#ifdef __IN_SWIFT
    struct { int file; short events, came; } one = {file, (short)events, 0};
    if (!__native_system(SYS_poll, (long)&one, 1, 0, 0, 0, 0, 0) && __file_blocks(file)) {
        int had = errno;
        errno = EAGAIN;
        if (!__wait_again(file, events)) return 0;
        errno = had;
    }
#endif
    return 1;
}

// ---- signals ----

static const unsigned char signals[NSIG] = {
    0, 1, 2, 3, 4, 5, 6, 0, 8, 9, 7, 11, 31, 13, 14, 15, 23, 19, 20, 18, 17, 21, 22, 29, 24, 25, 26, 27, 28, 0, 10, 12,
};

int __own_signal(int s) { return s > 0 && s < NSIG ? signals[s] : 0; }

int __signal_of(int own) {
    for (int i = 1; i < NSIG; i++) {
        if (signals[i] == own) return i;
    }
    return 0;
}

unsigned long __own_signals(sigset_t set) {
    unsigned long own = 0;
    for (int i = 1; i < NSIG; i++) {
        if (set & 1U << (i - 1) && signals[i]) own |= 1UL << (signals[i] - 1);
    }
    return own;
}

sigset_t __signals_of(unsigned long own) {
    sigset_t set = 0;
    for (int i = 1; i < NSIG; i++) {
        if (signals[i] && own & 1UL << (signals[i] - 1)) set |= 1U << (i - 1);
    }
    return set;
}

// The one that Apple calls monotonic goes on while the machine sleeps, as the kernel's "since boot".
int __own_clock(clockid_t clock) {
    switch (clock) {
    case CLOCK_REALTIME: return 0;
    case CLOCK_MONOTONIC:
    case CLOCK_MONOTONIC_RAW:
    case CLOCK_MONOTONIC_RAW_APPROX: return 7;
    case CLOCK_UPTIME_RAW:
    case CLOCK_UPTIME_RAW_APPROX: return 1;
    case CLOCK_PROCESS_CPUTIME_ID: return 2;
    case CLOCK_THREAD_CPUTIME_ID: return 3;
    }
    return -1;
}

// ---- addresses: the kernel's begin with a family of 16 bits, and have no length ----

socklen_t __own_address(struct own_address *to, const void *from, socklen_t n) {
    if (n > sizeof *to) n = sizeof *to;
    memcpy(to, from, n);
    if (n < 2) return n;
    int family = to->bytes[1];
    to->bytes[0] = (unsigned char)OWN_FAMILY(family);
    to->bytes[1] = 0;
    // A path ends at its zero, whatever comes after it.
    if (family == AF_UNIX) {
        for (socklen_t i = 2; i < n; i++) {
            if (!to->bytes[i]) return i + 1;
        }
    }
    return n;
}

void __give_address(const struct own_address *from, socklen_t n, void *to, socklen_t *room) {
    struct own_address a = *from;
    if (n > sizeof a) n = sizeof a;
    if (n >= 2) {
        a.bytes[1] = a.bytes[0] == 10 ? AF_INET6 : a.bytes[0];
        a.bytes[0] = (unsigned char)n;
    }
    memcpy(to, &a, n < *room ? n : *room);
    *room = n;
}

int __own_flags(int flags) {
    return (flags & 7) | (flags & MSG_EOR ? 0x80 : 0) | (flags & MSG_WAITALL ? 0x100 : 0) |
           (flags & MSG_DONTWAIT ? 0x40 : 0) | 0x4000;
}
