// Signals. What comes from the machine itself (a wrong address and the like) is whoever runs the
// program's to answer: a function here is only called by `raise`.
#include "native.h"
#include <errno.h>
#include <signal.h>
#include <string.h>
#include <sys/syscall.h>
#include <unistd.h>

static struct sigaction actions[_NSIG];

static const char *const names[] = {
    [SIGHUP] = "Hangup",
    [SIGINT] = "Interrupt",
    [SIGQUIT] = "Quit",
    [SIGILL] = "Illegal instruction",
    [SIGTRAP] = "Trace/breakpoint trap",
    [SIGABRT] = "Aborted",
    [SIGBUS] = "Bus error",
    [SIGFPE] = "Floating point exception",
    [SIGKILL] = "Killed",
    [SIGUSR1] = "User defined signal 1",
    [SIGSEGV] = "Segmentation fault",
    [SIGUSR2] = "User defined signal 2",
    [SIGPIPE] = "Broken pipe",
    [SIGALRM] = "Alarm clock",
    [SIGTERM] = "Terminated",
    [SIGCHLD] = "Child exited",
    [SIGCONT] = "Continued",
    [SIGSTOP] = "Stopped (signal)",
};

char *strsignal(int s) {
    if (s > 0 && s <= SIGSTOP && names[s]) return (char *)names[s];
    return "Unknown signal";
}

int sigaction(int s, const struct sigaction *to, struct sigaction *was) {
    if (s <= 0 || s >= _NSIG || (to && (s == SIGKILL || s == SIGSTOP))) {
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
        if (s != SIGSEGV && s != SIGBUS && s != SIGILL && s != SIGFPE && s != SIGTRAP) {
            return (int)CALL4(rt_sigaction, s, &kernel, 0, 8);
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
    if (s <= 0 || s >= _NSIG) {
        errno = EINVAL;
        return -1;
    }
    struct sigaction *a = &actions[s];
    if (a->sa_handler == SIG_IGN) return 0;
    if (a->sa_handler == SIG_DFL) {
        if (s == SIGCHLD || s == SIGURG || s == SIGWINCH || s == SIGCONT) return 0;
        __flush_all();
        __native_fail(strsignal(s), 128 + s);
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

int kill(pid_t who, int s) { return who == getpid() && s ? raise(s) : (int)CALL2(kill, who, s); }
int killpg(pid_t who, int s) { return kill(-who, s); }
int pthread_kill(pthread_t who, int s) { return s && raise(s) ? errno : 0; }

int sigemptyset(sigset_t *set) {
    memset(set, 0, sizeof *set);
    return 0;
}
int sigfillset(sigset_t *set) {
    memset(set, 255, sizeof *set);
    return 0;
}
int sigaddset(sigset_t *set, int s) {
    set->__val[(s - 1) / 64] |= 1UL << (s - 1) % 64;
    return 0;
}
int sigdelset(sigset_t *set, int s) {
    set->__val[(s - 1) / 64] &= ~(1UL << (s - 1) % 64);
    return 0;
}
int sigismember(const sigset_t *set, int s) { return (int)(set->__val[(s - 1) / 64] >> (s - 1) % 64) & 1; }
int sigprocmask(int how, const sigset_t *to, sigset_t *was) {
    if (was) memset(was, 0, sizeof *was);
    return (int)CALL4(rt_sigprocmask, how, to, was, 8);
}
int pthread_sigmask(int how, const sigset_t *to, sigset_t *was) {
    return sigprocmask(how, to, was) ? errno : 0;
}
int sigpending(sigset_t *to) { return (int)CALL2(rt_sigpending, to, 8); }
