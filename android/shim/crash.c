// There is no debuggerd here: a crash says itself where it was (stderr), then dies as it would have.
#include <dlfcn.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/prctl.h>
#include <sys/syscall.h>
#include <ucontext.h>
#include <unistd.h>

static void where(const char *what, uintptr_t p) {
    Dl_info i; if (dladdr((void *)p, &i) && i.dli_fname) dprintf(2, "crash: %s %s+0x%lx %s\n", what, i.dli_fname, (long)(p - (uintptr_t)i.dli_fbase), i.dli_sname ? i.dli_sname : "");
    else dprintf(2, "crash: %s 0x%lx\n", what, (long)p);
}
static void crashed(int s, siginfo_t *i, void *c) {
    static volatile int once; if (__sync_lock_test_and_set(&once, 1)) { for (;;) pause(); }
    mcontext_t *m = &((ucontext_t *)c)->uc_mcontext; char name[17] = ""; prctl(PR_GET_NAME, name);
    dprintf(2, "crash: signal %d code %d at %p, thread %ld %s, rsp 0x%llx\n", s, i->si_code, i->si_addr, (long)syscall(SYS_gettid), name, (long long)m->gregs[REG_RSP]);
    if (!strncmp(name, "Chrome_InProcRe", 15)) dprintf(2, "kova: a page in a web view crashed. On a device its own process ends, and the app hears of it (onRenderProcessGone); here it lives in the app's\n");
    where("in", m->gregs[REG_RIP]);
    uintptr_t *sp = (uintptr_t *)m->gregs[REG_RSP]; int n = 0;
    // The words of the stack that point into code: read through a pipe, so a bad stack can't crash us again
    int p[2]; if (pipe(p) == 0) for (int k = 0; k < 400 && n < 24; k++) {
        uintptr_t w; if (write(p[1], sp + k, 8) != 8 || read(p[0], &w, 8) != 8) { dprintf(2, "crash: the stack ends here\n"); break; }
        Dl_info d; if (w > 4096 && dladdr((void *)w, &d) && d.dli_sname && d.dli_saddr && w - (uintptr_t)d.dli_saddr < 65536) { where("from", w); n++; }
    }
    signal(s, SIG_DFL); raise(s);
}
__attribute__((constructor)) static void watch(void) {
    struct sigaction a; memset(&a, 0, sizeof a); a.sa_sigaction = crashed; a.sa_flags = SA_SIGINFO | SA_ONSTACK;
    sigaction(SIGSEGV, &a, 0); sigaction(SIGBUS, &a, 0);
}
