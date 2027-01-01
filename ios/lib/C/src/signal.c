// Signals. What comes from the machine itself (a wrong address and the like) is whoever runs the
// program's to answer: a function here is only called by `raise`.
#include "kernel.h"
#include <errno.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

static struct sigaction actions[NSIG];

const char *const sys_siglist[NSIG] = {
    "Signal 0",
    "Hangup",
    "Interrupt",
    "Quit",
    "Illegal instruction",
    "Trace/BPT trap",
    "Abort trap",
    "EMT trap",
    "Floating point exception",
    "Killed",
    "Bus error",
    "Segmentation fault",
    "Bad system call",
    "Broken pipe",
    "Alarm clock",
    "Terminated",
    "Urgent I/O condition",
    "Suspended (signal)",
    "Suspended",
    "Continued",
    "Child exited",
    "Stopped (tty input)",
    "Stopped (tty output)",
    "I/O possible",
    "Cputime limit exceeded",
    "Filesize limit exceeded",
    "Virtual timer expired",
    "Profiling timer expired",
    "Window size changes",
    "Information request",
    "User defined signal 1",
    "User defined signal 2",
};

const char *const sys_signame[NSIG] = {
    "Signal 0", "hup", "int", "quit", "ill", "trap", "abrt", "emt", "fpe", "kill", "bus", "segv", "sys", "pipe", "alrm", "term", "urg", "stop", "tstp", "cont", "chld", "ttin", "ttou", "io", "xcpu", "xfsz", "vtalrm", "prof", "winch", "info", "usr1", "usr2",
};

char *strsignal(int s) {
    static char text[48];
    if (s > 0 && s < NSIG) snprintf(text, sizeof text, "%s: %d", sys_siglist[s], s);
    else snprintf(text, sizeof text, "Unknown signal: %d", s);
    return text;
}

void psignal(unsigned s, const char *what) {
    if (what && *what) fprintf(stderr, "%s: ", what);
    fprintf(stderr, "%s\n", s < NSIG ? sys_siglist[s] : "Unknown signal");
}

int sigaction(int s, const struct sigaction *to, struct sigaction *was) {
    if (s <= 0 || s >= NSIG || (to && (s == SIGKILL || s == SIGSTOP))) {
        errno = EINVAL;
        return -1;
    }
    if (was) *was = actions[s];
    if (!to) return 0;
    actions[s] = *to;
    // To be left alone, or not, is the kernel's matter.
    if (to->sa_handler == SIG_IGN || to->sa_handler == SIG_DFL) {
        struct { __sighandler_t call; unsigned long flags; void (*restore)(void); unsigned long mask; }
            kernel = {to->sa_handler, 0, 0, 0};
        int own = __own_signal(s);
        if (own && s != SIGSEGV && s != SIGBUS && s != SIGILL && s != SIGFPE && s != SIGTRAP) {
            return (int)CALL4(rt_sigaction, own, &kernel, 0, 8);
        }
    }
    return 0;
}

__sighandler_t signal(int s, __sighandler_t to) {
    struct sigaction a, was;
    memset(&a, 0, sizeof a);
    a.sa_handler = to;
    return sigaction(s, &a, &was) ? SIG_ERR : was.sa_handler;
}

int raise(int s) {
    if (s <= 0 || s >= NSIG) {
        errno = EINVAL;
        return -1;
    }
    struct sigaction *a = &actions[s];
    if (a->sa_handler == SIG_IGN) return 0;
    if (a->sa_handler == SIG_DFL) {
        if (s == SIGCHLD || s == SIGURG || s == SIGWINCH || s == SIGCONT || s == SIGIO || s == SIGINFO) return 0;
        __flush_all();
        __native_fail(sys_siglist[s], 128 + s);
    }
    if (a->sa_flags & SA_SIGINFO) {
        siginfo_t info;
        memset(&info, 0, sizeof info);
        info.si_signo = s;
        a->sa_sigaction(s, &info, 0);
    } else {
        a->sa_handler(s);
    }
    return 0;
}

int kill(pid_t who, int s) {
    if (who == getpid() && s) return raise(s);
    if (s && !__own_signal(s)) {
        errno = EINVAL;
        return -1;
    }
    return (int)CALL2(kill, who, __own_signal(s));
}
int killpg(pid_t who, int s) { return kill(-who, s); }
int pthread_kill(pthread_t who, int s) { return s && raise(s) ? errno : 0; }

int sigemptyset(sigset_t *set) {
    *set = 0;
    return 0;
}
int sigfillset(sigset_t *set) {
    *set = ~0U;
    return 0;
}
static int is_good(int s) {
    if (s > 0 && s < NSIG) return 1;
    errno = EINVAL;
    return 0;
}
int sigaddset(sigset_t *set, int s) {
    if (!is_good(s)) return -1;
    *set |= 1U << (s - 1);
    return 0;
}
int sigdelset(sigset_t *set, int s) {
    if (!is_good(s)) return -1;
    *set &= ~(1U << (s - 1));
    return 0;
}
int sigismember(const sigset_t *set, int s) { return is_good(s) ? (int)(*set >> (s - 1)) & 1 : -1; }

int sigprocmask(int how, const sigset_t *to, sigset_t *was) {
    unsigned long next = to ? __own_signals(*to) : 0, had = 0;
    if (to && (how < SIG_BLOCK || how > SIG_SETMASK)) {
        errno = EINVAL;
        return -1;
    }
    if (CALL4(rt_sigprocmask, how - SIG_BLOCK, to ? &next : 0, &had, 8)) return -1;
    if (was) *was = __signals_of(had);
    return 0;
}
int pthread_sigmask(int how, const sigset_t *to, sigset_t *was) {
    return sigprocmask(how, to, was) ? errno : 0;
}
int sigpending(sigset_t *to) {
    unsigned long own = 0;
    if (CALL2(rt_sigpending, &own, 8)) return -1;
    *to = __signals_of(own);
    return 0;
}
