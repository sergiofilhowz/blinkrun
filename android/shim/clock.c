// The device's own clock (KOVA_CLOCK=jump). It runs like the machine's until nothing in the process has work: then it
// jumps to the moment the next sleeper asked for. A test that sleeps five seconds costs what it computes, and a
// slow machine can't make a timeout fire early, since time only jumps when everybody waits.
//
// "Everybody waits" is read from the kernel, not guessed: each thread's /proc/self/task/N/syscall says whether it runs,
// and in which call it is blocked. A wait for the outside (a socket, a child) stops the jumps.
#include <dirent.h>
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/futex.h>
#include <poll.h>
#include <pthread.h>
#include <semaphore.h>
#include <signal.h>
#include <stdarg.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/epoll.h>
#include <sys/resource.h>
#include <sys/syscall.h>
#include <sys/time.h>
#include <sys/timerfd.h>
#include <time.h>
#include <unistd.h>

#define WAKE 50                 // a real-time signal nobody else uses
#define NEVER INT64_MAX
#define SLOTS 1024

static long raw(long n, long a, long b, long c, long d, long e, long f) {
    long r; register long r10 __asm__("r10") = d; register long r8 __asm__("r8") = e; register long r9 __asm__("r9") = f;
    __asm__ volatile("syscall" : "=a"(r) : "a"(n), "D"(a), "S"(b), "d"(c), "r"(r10), "r"(r8), "r"(r9) : "rcx", "r11", "memory");
    return r;
}
static long ret(long r) { if (r < 0 && r > -4096) { errno = (int)-r; return -1; } return r; }

static _Atomic int64_t offset;                      // how far ahead of the machine
static _Atomic long jumps, again;
// Read once, before there is a second thread: getenv races with the setenv calls of a starting system
static int64_t far_ns; static int on, telling, alone, stop;      // KOVA_CLOCK_STOP=n: no more jumps from the n-th of three seconds (KOVA_CLOCK_FAR=ms) on, to look at who waits (KOVA_STACKS)
static unsigned long one[16], many[16];      // the processor of this device, and all it may have
static int rate = 1, behind; static _Atomic int64_t since;
__attribute__((constructor)) static void options(void) {
    const char *e = getenv("KOVA_CLOCK"); on = e && !strcmp(e, "jump"); telling = getenv("KOVA_CLOCK_LOG") ? atoi(getenv("KOVA_CLOCK_LOG")) : 0; alone = getenv("KOVA_ALONE") != 0; e = getenv("KOVA_CLOCK_STOP"); stop = e ? atoi(e) : 0; e = getenv("KOVA_CLOCK_FAR"); far_ns = (e ? atoi(e) : 3000) * 1000000LL;
    e = getenv("KOVA_CLOCK_RATE"); rate = !on ? 1 : e && atoi(e) > 0 ? atoi(e) : 8; struct timespec t; raw(SYS_clock_gettime, CLOCK_MONOTONIC, (long)&t, 0, 0, 0, 0); since = t.tv_sec * 1000000000LL + t.tv_nsec;
    // One processor, and on it the app's thread and the test's before all the others: these work while those wait, and never beside them. Which of two
    // threads was there first is then the same in every round. KOVA_CPU: which one (the one we are on), or "all" for as many as there are.
    e = getenv("KOVA_CPU"); if (!on || (e && !strcmp(e, "all"))) return;
    unsigned cpu = 0; raw(SYS_getcpu, (long)&cpu, 0, 0, 0, 0, 0); if (e) cpu = (unsigned)atoi(e); if (cpu >= 1024) return; raw(SYS_sched_getaffinity, 0, sizeof many, (long)many, 0, 0, 0); one[cpu / 64] = 1UL << cpu % 64; behind = raw(SYS_sched_setaffinity, 0, sizeof one, (long)one, 0, 0, 0) >= 0;
}
static int jumping(void) { return on; }

// [rate], [since]: while anybody works the clock goes this much slower than the machine's (KOVA_CLOCK_RATE): what the work of one costs another, who has a moment
// to be somewhere by, no longer hangs on how fast or how busy this machine is. Not at a standstill: some wait by asking for the time.

static int (*real_gettime)(clockid_t, struct timespec *);
static int64_t machine(clockid_t c) {
    struct timespec t;
    if (real_gettime) real_gettime(c, &t); else raw(SYS_clock_gettime, c, (long)&t, 0, 0, 0, 0);
    return t.tv_sec * 1000000000LL + t.tv_nsec;
}
// Only for the first half second of work after a jump: who works until the clock says so (a measurement) would work that much longer. From then on
// it goes with the machine's, less what other programs took from us: nobody here is late for having had no processor.
#define SLOWLY 500000000LL
static _Atomic unsigned turn;       // odd while [offset], [since] and [used_then] change together
static _Atomic int64_t used_then;
static int64_t processor(void) { return machine(CLOCK_PROCESS_CPUTIME_ID); }
/** How far the clock went in [work] of the machine's time since the last jump. */
static int64_t went(int64_t work, int64_t then) {
    if (rate <= 1 || work <= 0) return work;
    int64_t least = work / rate; if (work <= SLOWLY) return least;
    int64_t ours = processor() - then; if (ours > work) ours = work;
    int64_t far = SLOWLY / rate + ours - SLOWLY; return far > least ? far : least;
}
static int64_t ahead_at(int64_t m) {        // of the machine's own, at its moment [m]
    for (;;) {
        unsigned t = atomic_load(&turn); int64_t o = atomic_load(&offset), from = atomic_load(&since), then = atomic_load(&used_then), work = m - from, a = o + went(work, then) - work;
        if (!(t & 1) && atomic_load(&turn) == t) return a;
    }
}
/** The least the machine takes for [left] of the clock's, if nobody sleeps meanwhile. */
static int64_t takes(int64_t left) {
    if (left <= 0) return 0;
    if (rate <= 1) return left;
    int64_t rest = SLOWLY - (machine(CLOCK_MONOTONIC) - atomic_load(&since)), most = left + (rest > 0 ? rest / rate * (rate - 1) : 0), t = left < rest / rate ? left * rate : most; return t < 50000 ? 50000 : t;
}
static void leap(int64_t far) {
    int64_t m = machine(CLOCK_MONOTONIC), o = ahead_at(m) + far, c = rate > 1 ? processor() : 0; atomic_fetch_add(&turn, 1); atomic_store(&offset, o); atomic_store(&since, m); atomic_store(&used_then, c); atomic_fetch_add(&turn, 1);
}
static int64_t now(void) { int64_t m = machine(CLOCK_MONOTONIC); return m + ahead_at(m); }

int clock_gettime(clockid_t c, struct timespec *t) {
    if (!real_gettime) { long r = raw(SYS_clock_gettime, c, (long)t, 0, 0, 0, 0); if (r < 0) return (int)ret(r); }
    else { int r = real_gettime(c, t); if (r) return r; }
    if (c == CLOCK_MONOTONIC || c == CLOCK_BOOTTIME || c == CLOCK_REALTIME || c == CLOCK_MONOTONIC_RAW || c == CLOCK_MONOTONIC_COARSE || c == CLOCK_REALTIME_COARSE) {
        int64_t n = t->tv_sec * 1000000000LL + t->tv_nsec; n += ahead_at(c == CLOCK_MONOTONIC ? n : machine(CLOCK_MONOTONIC)); t->tv_sec = n / 1000000000; t->tv_nsec = n % 1000000000;
    }
    return 0;
}
int gettimeofday(struct timeval *v, struct timezone *z) { struct timespec t; (void)z; clock_gettime(CLOCK_REALTIME, &t); v->tv_sec = t.tv_sec; v->tv_usec = t.tv_nsec / 1000; return 0; }
time_t time(time_t *p) { struct timespec t; clock_gettime(CLOCK_REALTIME, &t); if (p) *p = t.tv_sec; return t.tv_sec; }

// Who sleeps, and until when
static struct { _Atomic int tid; _Atomic int64_t until; _Atomic int64_t from; _Atomic int away; } slots[SLOTS];       // from: its own processor time when it last woke, 0 asleep; away: it works elsewhere
static _Atomic int active;      // of those we know, how many aren't in a wait of ours: only a hint of when to look
static __thread int mine = -1, tid;
static pthread_key_t gone;
static void leave(void *p) { mine = -2; atomic_store(&slots[(long)p - 1].until, NEVER); atomic_store(&slots[(long)p - 1].from, 0); atomic_store(&slots[(long)p - 1].away, 0); atomic_store(&slots[(long)p - 1].tid, 0); atomic_fetch_sub(&active, 1); }

static _Atomic int bell, stirred;        // rung when somebody starts to sleep; somebody did since the clock last looked
static void *clockwork(void *); static void *warden(void *); static _Atomic int warden_thread;
// 0 nobody waited yet, 1 being made ready, 2 ready. Not pthread_once: bionic's own locks come through our syscall(), so the
// thread it starts would wait for it, inside it, for ever.
static _Atomic int ready;
static void woken(int s) { (void)s; }
static int named(const char *id, const char *name);
static void begin(void) {
    real_gettime = (int (*)(clockid_t, struct timespec *))dlsym(RTLD_NEXT, "clock_gettime");
    pthread_key_create(&gone, leave);
    struct sigaction a; memset(&a, 0, sizeof a); a.sa_handler = woken; sigaction(WAKE, &a, 0);
    pthread_t t; pthread_create(&t, 0, clockwork, 0); pthread_detach(t); if (behind) { pthread_create(&t, 0, warden, 0); pthread_detach(t); }
}
#define FOREVER 8640000000000000LL
// What a thread is about to wait for: a futex to change, or something to read. It looked before it came here, but the one who does it
// may have done it since and gone to sleep: then all the others wait, and this one would not have. So it looks again, last of all.
struct awaited { volatile int *word; int is; int epoll; };
static int due(const struct awaited *w) {
    if (!w) return 0;
    if (w->word) return *w->word != w->is;
    struct pollfd p = {w->epoll, POLLIN, 0}; struct timespec none = {0, 0}; return raw(SYS_ppoll, (long)&p, 1, (long)&none, 0, 0, 0) > 0;     // takes nothing from it
}
static int64_t advance(int self, const struct awaited *w);
/** 1: everybody else waits too, and this one's moment is the next: it is here already. */
static int enter_wait(int64_t until, const struct awaited *w) {
    int state = atomic_load(&ready);
    if (state != 2) { if (state == 1 || !atomic_compare_exchange_strong(&ready, &state, 1)) return 0; begin(); atomic_store(&ready, 2); }
    if (mine == -2) return 0;       // on its way out
    if (mine < 0) {
        tid = (int)raw(SYS_gettid, 0, 0, 0, 0, 0, 0);
        for (int i = 0; i < SLOTS; i++) { int free = 0; if (atomic_compare_exchange_strong(&slots[i].tid, &free, tid)) { mine = i; break; } }
        if (mine < 0) return 0;
        pthread_setspecific(gone, (void *)(long)(mine + 1)); atomic_fetch_add(&active, 1);
        if (behind && tid != (int)raw(SYS_getpid, 0, 0, 0, 0, 0, 0)) {
            char id[12]; snprintf(id, sizeof id, "%d", tid); if (!named(id, "roidJUnitRunner") && !named(id, "Instr")) raw(SYS_setpriority, 0, 0, 19, 0, 0, 0);
        }
    }
    if (until - now() > FOREVER || until < 0) until = NEVER;     // a hundred days or an overflow: nobody means a moment by that
    atomic_store(&slots[mine].from, 0); if (behind && atomic_exchange(&slots[mine].away, 0)) raw(SYS_sched_setaffinity, 0, sizeof one, (long)one, 0, 0, 0);
    atomic_store(&slots[mine].until, until); atomic_store_explicit(&stirred, 1, memory_order_relaxed);
    if (atomic_fetch_sub(&active, 1) == 1) {
        // The others may still be on their way into the kernel: a few more looks, and the processor for whoever needs it
        for (int i = 0; i < (behind ? 1 : 40) && !due(w) && !advance(tid, w) && atomic_load(&active) == 0; i++) raw(SYS_sched_yield, 0, 0, 0, 0, 0, 0);
        if (until != NEVER && until <= now()) return 1;
    }
    if (until != NEVER && atomic_exchange(&bell, 1) == 0) raw(SYS_futex, (long)&bell, FUTEX_WAKE_PRIVATE, 1, 0, 0, 0);
    return 0;
}
/** The processor time of thread [id], 0 for this one. */
static int64_t spent_by(int id) {
    struct timespec t = {0, 0}; raw(SYS_clock_gettime, id ? (long)(int)((~(unsigned)id << 3) | 6) : CLOCK_THREAD_CPUTIME_ID, (long)&t, 0, 0, 0, 0); return t.tv_sec * 1000000000LL + t.tv_nsec;
}
static void leave_wait(void) { if (mine >= 0) { if (behind) atomic_store(&slots[mine].from, spent_by(0) + 1); atomic_store(&slots[mine].until, NEVER); atomic_fetch_add(&active, 1); } }

static int named(const char *id, const char *name) {
    char p[64] = "/proc/self/task/", w[20] = ""; strcat(p, id); strcat(p, "/comm"); long fd = raw(SYS_openat, AT_FDCWD, (long)p, O_RDONLY, 0, 0, 0); if (fd < 0) return 0;
    raw(SYS_read, fd, (long)w, 16, 0, 0, 0); raw(SYS_close, fd, 0, 0, 0, 0, 0); return !strncmp(w, name, strlen(name));
}

static _Atomic long waking;     // how often a thread was found on its way back from a wait

// KOVA_CLOCK_LOG=1: what held the clock, in the end
static struct { char what[40]; int n; } held[64];
static void hold(const char *id, const char *call) {
    if (!telling) return;
    char p[64] = "/proc/self/task/", w[40] = ""; strcat(p, id); strcat(p, "/comm"); long fd = raw(SYS_openat, AT_FDCWD, (long)p, O_RDONLY, 0, 0, 0);
    long n = fd < 0 ? 0 : raw(SYS_read, fd, (long)w, 16, 0, 0, 0); if (fd >= 0) raw(SYS_close, fd, 0, 0, 0, 0, 0); if (n > 0) w[n - 1] = ' ';
    strncat(w, call, strcspn(call, " \n")); for (int i = 0; i < 64; i++) if (!held[i].n || !strcmp(held[i].what, w)) { strcpy(held[i].what, w); held[i].n++; return; }
}
__attribute__((visibility("default"))) void kova_clock_report(void) {
    if (!telling) return;
    dprintf(2, "clock: %ld jumps, %ld ms ahead, %ld called again, %ld being woken\n", atomic_load(&jumps), ahead_at(machine(CLOCK_MONOTONIC)) / 1000000, atomic_load(&again), atomic_load(&waking));
    for (int i = 0; i < 64 && held[i].n; i++) dprintf(2, "clock: held %d times by %s\n", held[i].n, held[i].what);
}

// Is every thread blocked, and none on the outside? With a network of its own (KOVA_ALONE) every socket ends in this process.
static int clock_thread, wire;      // wire: somebody waits for a socket
static struct { int id; char call[96]; } told[512]; static int tellers;      // what each thread was in, as last read (KOVA_CLOCK_LOG)
static int quiet(int self) {
    tellers = 0;
    static int tasks = -1; static struct { int id, fd; } kept[4096];
    if (tasks < 0) tasks = (int)raw(SYS_openat, AT_FDCWD, (long)"/proc/self/task", O_RDONLY | O_DIRECTORY | O_CLOEXEC, 0, 0, 0);
    if (tasks < 0) return 0;
    raw(SYS_lseek, tasks, 0, SEEK_SET, 0, 0, 0); static char names[8192];     // not on the stack: whoever comes here brings their own, of any size
    for (long n; (n = raw(SYS_getdents64, tasks, (long)names, sizeof names, 0, 0, 0)) > 0;) for (long at = 0; at < n;) {
        struct dirent64 *e = (struct dirent64 *)(names + at); at += e->d_reclen;
        int id = atoi(e->d_name); if (id == 0 || id == self || id == clock_thread || id == atomic_load(&warden_thread)) continue;
        char b[160]; long got = -1; int k = id % 4096;
        if (kept[k].id == id) got = raw(SYS_pread64, kept[k].fd, (long)b, sizeof b - 1, 0, 0, 0);
        if (got <= 0) {
            if (kept[k].id) raw(SYS_close, kept[k].fd, 0, 0, 0, 0, 0);
            char path[64] = "/proc/self/task/"; strcat(path, e->d_name); strcat(path, "/syscall"); kept[k].id = 0;
            long fd = raw(SYS_openat, AT_FDCWD, (long)path, O_RDONLY | O_CLOEXEC, 0, 0, 0); if (fd < 0) return 0;
            kept[k].id = id; kept[k].fd = (int)fd; got = raw(SYS_pread64, fd, (long)b, sizeof b - 1, 0, 0, 0); if (got <= 0) return 0;
        }
        b[got] = 0; if (b[0] < '0' || b[0] > '9') { hold(e->d_name, b); return 0; }       // "running"
        if (telling && tellers < 512) { told[tellers].id = id; strlcpy(told[tellers++].call, b, sizeof told[0].call); }
        switch (atoi(b)) {
            case SYS_futex: case SYS_epoll_wait: case SYS_epoll_pwait: case SYS_pause: case SYS_nanosleep: case SYS_clock_nanosleep:
            case SYS_rt_sigtimedwait: case SYS_rt_sigsuspend: case SYS_accept: case SYS_accept4: break;
            case SYS_read: if (named(e->d_name, "perfetto_hprof_")) break; hold(e->d_name, b); return 0;   // a profiler, on a pipe nobody writes to
            case SYS_recvfrom: case SYS_connect: if (alone) { wire = 1; break; } hold(e->d_name, b); return 0;
            case SYS_ppoll: case SYS_poll: if (named(e->d_name, "TracingMuxer")) break; if (alone) { wire = 1; break; } hold(e->d_name, b); return 0;
            default: hold(e->d_name, b); return 0;
        }
    }
    return 1;
}

// The call a thread is in is told of one that is being woken as well: it was called, and no processor has it yet. Its state is not:
// that says R by then. So whoever was found asleep is asked again for its state.
static int asleep(int self) {
    static int tasks = -1; static struct { int id, fd; } kept[4096]; static char names[8192];
    if (tasks < 0 && (tasks = (int)raw(SYS_openat, AT_FDCWD, (long)"/proc/self/task", O_RDONLY | O_DIRECTORY | O_CLOEXEC, 0, 0, 0)) < 0) return 0;
    raw(SYS_lseek, tasks, 0, SEEK_SET, 0, 0, 0);
    for (long n; (n = raw(SYS_getdents64, tasks, (long)names, sizeof names, 0, 0, 0)) > 0;) for (long at = 0; at < n;) {
        struct dirent64 *e = (struct dirent64 *)(names + at); at += e->d_reclen;
        int id = atoi(e->d_name); if (id == 0 || id == self || id == clock_thread || id == atomic_load(&warden_thread)) continue;
        char b[64]; long got = -1; int k = id % 4096;
        if (kept[k].id == id) got = raw(SYS_pread64, kept[k].fd, (long)b, sizeof b - 1, 0, 0, 0);
        if (got <= 0) {
            if (kept[k].id) raw(SYS_close, kept[k].fd, 0, 0, 0, 0, 0);
            char path[64] = "/proc/self/task/"; strcat(path, e->d_name); strcat(path, "/stat"); kept[k].id = 0;
            long fd = raw(SYS_openat, AT_FDCWD, (long)path, O_RDONLY | O_CLOEXEC, 0, 0, 0); if (fd < 0) return 0;
            kept[k].id = id; kept[k].fd = (int)fd; got = raw(SYS_pread64, fd, (long)b, sizeof b - 1, 0, 0, 0); if (got <= 0) return 0;
        }
        b[got] = 0; const char *c = strrchr(b, ')');       // "12 (name) S 1 ..."
        if (!c || c[1] != ' ' || c[2] != 'S') { atomic_fetch_add(&waking, 1); return 0; }
    }
    return 1;
}

static int64_t used(void) { struct rusage r; raw(SYS_getrusage, RUSAGE_SELF, (long)&r, 0, 0, 0, 0); return r.ru_nvcsw + r.ru_nivcsw; }      // how often this process went to sleep or was put aside
static int64_t others(void) { struct rusage r; raw(SYS_getrusage, RUSAGE_THREAD, (long)&r, 0, 0, 0, 0); int64_t own = r.ru_nvcsw + r.ru_nivcsw; return used() - own; }

static void spin(int64_t ns) { int64_t end = machine(CLOCK_MONOTONIC) + ns; while (machine(CLOCK_MONOTONIC) < end) __builtin_ia32_pause(); }

// Before a long way: a thread that was just called shows as asleep until its processor hears of it (TASK_WAKING), and who called it may
// sleep by then. That lasts as long as an idle processor takes to come back: 20 us, or 350 from its deepest rest. Then it runs, or has
// slept again, and the kernel counts that. Watched without sleeping, which on a busy machine takes milliseconds. A short jump that is
// wrong costs a frame at most.
#define LONG_WAY 20000000
static _Atomic int looking;     // while somebody looks the clock's own thread doesn't go to sleep, which would count
static int sure(int self, int64_t ahead) {
    if (behind) return 1;       // on one processor whoever is called says so at once, and none works while we look
    for (int64_t left = ahead > 100000000 ? 400000 : 40000, step = 40000; left > 0; left -= step, step *= 3) {
        int64_t slept = others(); spin(step);
        if (!quiet(self) || !asleep(self) || others() != slept) return 0;
    }
    return 1;
}

static _Atomic int stopped;
__attribute__((visibility("default"))) int kova_clock_stopped(void) { return atomic_load(&stopped); }

// KOVA_CLOCK_LOG=2: every long jump, for whom, and until when the others wait
static void tell_jump(int self, int64_t ahead, int64_t next) {
    char all[1200]; int at = snprintf(all, sizeof all, "jump %ld ms at %ld by %d:", (long)(ahead / 1000000), (long)(now() / 1000000), self == clock_thread);
    for (int i = 0; i < SLOTS && at < 1100; i++) { int id = atomic_load(&slots[i].tid); if (!id) continue; int64_t u = atomic_load(&slots[i].until); if (u == NEVER && id != (int)raw(SYS_getpid, 0, 0, 0, 0, 0, 0)) continue;
        char p[64], w[20] = ""; snprintf(p, sizeof p, "/proc/self/task/%d/comm", id); long fd = raw(SYS_openat, AT_FDCWD, (long)p, O_RDONLY, 0, 0, 0); if (fd >= 0) { long n = raw(SYS_read, fd, (long)w, 16, 0, 0, 0); if (n > 0) w[n - 1] = 0; raw(SYS_close, fd, 0, 0, 0, 0, 0); }
        at += snprintf(all + at, sizeof all - at, " %s%s+%ld", w, u == next ? "*" : "", u == NEVER ? -1L : (long)((u - now()) / 1000000)); }
    dprintf(2, "%s\n", all);
    if (atomic_load(&stopped)) for (int i = 0; i < tellers; i++) {
        char p[64], w[20] = ""; snprintf(p, sizeof p, "/proc/self/task/%d/comm", told[i].id); long fd = raw(SYS_openat, AT_FDCWD, (long)p, O_RDONLY, 0, 0, 0); if (fd >= 0) { long n = raw(SYS_read, fd, (long)w, 16, 0, 0, 0); if (n > 0) w[n - 1] = 0; raw(SYS_close, fd, 0, 0, 0, 0, 0); }
        told[i].call[strcspn(told[i].call, "\n")] = 0; dprintf(2, "asleep %d %s: %s\n", told[i].id, w, told[i].call); }
}

/** Jumps to the next moment somebody asked for, if everybody waits. How far, or 0. */
static int64_t advance(int self, const struct awaited *w) {
    int free = 0; if (!atomic_compare_exchange_strong(&looking, &free, 1)) return 0;
    // Threads are read one after the other. One that was read asleep may have been woken since by one that then slept, and was read
    // asleep as well: everybody seems to wait while the first works. Whoever does that went to sleep meanwhile, and the kernel counts it.
    int64_t ahead = 0, slept = used(); wire = 0; int still = quiet(self) && asleep(self) && used() == slept;
    // What is on the wire isn't seen: the other end may be the kernel, about to answer. Look twice, a moment apart.
    for (int i = 0; still && wire && !behind && i < 2; i++) { spin(60000); still = quiet(self) && used() == slept; }
    if (still) {
        int64_t next = NEVER; for (int i = 0; i < SLOTS; i++) if (atomic_load(&slots[i].tid)) { int64_t u = atomic_load(&slots[i].until); if (u < next) next = u; }
        if (next != NEVER) {
            // Somebody late already: the call reached them just before they slept, and was lost. Call again, or they sleep it all.
            if ((ahead = next - now()) > 0) {
                if ((ahead > LONG_WAY && !sure(self, ahead)) || due(w)) { atomic_store(&looking, 0); return 0; }
                if (stop && ahead > far_ns && --stop == 0) stop = 1;
                if (stop == 1 && ahead > far_ns) { if (!atomic_exchange(&stopped, 1)) { dprintf(2, "clock: stopped\n"); tell_jump(self, ahead, next); } atomic_store(&looking, 0); return 0; }
                if (telling && ahead > 100000000) for (int i = 0; i < SLOTS; i++) if (atomic_load(&slots[i].tid) && atomic_load(&slots[i].until) == next) {
                    char id[12], far[24]; snprintf(id, sizeof id, "%d", atomic_load(&slots[i].tid)); snprintf(far, sizeof far, "far:%s", ahead > 3000000000 ? ">3s" : ahead > 1000000000 ? "1-3s" : "0.1-1s"); hold(id, far); break;
                }
                if (telling > 1 && ahead > LONG_WAY) tell_jump(self, ahead, next);
                leap(ahead); atomic_fetch_add(&jumps, 1); } else { atomic_fetch_add(&again, 1); ahead = 1; }
            int64_t n = now();
            for (int i = 0; i < SLOTS; i++) { int id = atomic_load(&slots[i].tid); if (id && id != self && atomic_load(&slots[i].until) <= n) raw(SYS_tgkill, raw(SYS_getpid, 0, 0, 0, 0, 0, 0), id, WAKE, 0, 0, 0); }
        }
    }
    atomic_store(&looking, 0); return ahead;
}


/** Lets the others go first: back once they all sleep, or after [ms] of the machine's. The clock doesn't jump meanwhile: this one is in a call it takes for work. */
__attribute__((visibility("default"))) void kova_clock_yield(long ms) {
    if (!jumping() || atomic_load(&ready) != 2) return;
    int self = (int)raw(SYS_gettid, 0, 0, 0, 0, 0, 0); int64_t end = machine(CLOCK_MONOTONIC) + ms * 1000000;
    do {
        struct timespec t = {0, 30000}; raw(SYS_pselect6, 0, 0, 0, 0, (long)&t, 0);
        int free = 0; if (!atomic_compare_exchange_strong(&looking, &free, 1)) continue;
        int64_t slept = used(); int still = quiet(self) && asleep(self) && used() == slept;
        atomic_store(&looking, 0); if (still) return;
    } while (machine(CLOCK_MONOTONIC) < end);
}

/** Whoever works for long without a rest gets a processor elsewhere, until it sleeps again: behind the app's thread it would hardly get on, as it would on no
    device, and an app that gives its script 250 ms would find it late. The order of short works is what one processor is for. */
#define LONG_WORK 200000000
static void *warden(void *x) {
    (void)x; int self = (int)raw(SYS_gettid, 0, 0, 0, 0, 0, 0), app = (int)raw(SYS_getpid, 0, 0, 0, 0, 0, 0); atomic_store(&warden_thread, self);
    sigset_t all; sigfillset(&all); sigdelset(&all, SIGSEGV); sigdelset(&all, SIGBUS); pthread_sigmask(SIG_BLOCK, &all, 0);
    raw(SYS_prctl, 15 /* PR_SET_NAME */, (long)"kova-warden", 0, 0, 0, 0); raw(SYS_sched_setaffinity, 0, sizeof many, (long)many, 0, 0, 0);
    for (;;) {
        struct timespec t = {0, 8000000}; raw(SYS_nanosleep, (long)&t, 0, 0, 0, 0, 0);
        for (int i = 0; i < SLOTS; i++) {
            int id = atomic_load(&slots[i].tid); int64_t from = atomic_load(&slots[i].from); if (!id || id == app || !from || atomic_load(&slots[i].away)) continue;
            if (spent_by(id) - from > LONG_WORK && atomic_load(&slots[i].from) == from) { atomic_store(&slots[i].away, 1); raw(SYS_sched_setaffinity, id, sizeof many, (long)many, 0, 0, 0); }
        }
    }
    return 0;
}

static void *clockwork(void *x) {
    (void)x; int self = (int)raw(SYS_gettid, 0, 0, 0, 0, 0, 0); sigset_t all; sigfillset(&all); sigdelset(&all, SIGSEGV); sigdelset(&all, SIGBUS); pthread_sigmask(SIG_BLOCK, &all, 0);
    raw(SYS_prctl, 15 /* PR_SET_NAME */, (long)"kova-clock", 0, 0, 0, 0);
    int64_t pause_ns = 300000; clock_thread = self;
    // On one processor, a thread that has it only when no other wants it runs just when it is time to jump
    int spare = 0; if (behind) { int none = 0; spare = raw(SYS_sched_setscheduler, 0, 5 /* SCHED_IDLE */, (long)&none, 0, 0, 0) == 0; }
    for (;;) {      // for what the threads themselves don't see: one that blocked in a call of its own
        atomic_store(&bell, 0);
        int64_t first = NEVER; for (int i = 0; i < SLOTS; i++) if (atomic_load(&slots[i].tid)) { int64_t u = atomic_load(&slots[i].until); if (u < first) first = u; }
        if (first == NEVER) { raw(SYS_futex, (long)&bell, FUTEX_WAIT_PRIVATE, 0, 0, 0, 0); continue; }
        for (int i = 0; i < 1000 && atomic_load(&looking); i++) if (behind) raw(SYS_sched_yield, 0, 0, 0, 0, 0, 0); else spin(1000);
        if (atomic_exchange(&stirred, 0)) pause_ns = spare ? 50000 : 300000;
        if (spare && advance(self, 0)) continue;
        struct timespec t = {0, pause_ns}; int64_t before = used(); raw(SYS_nanosleep, (long)&t, 0, 0, 0, 0, 0);
        if (used() - before > 2 || !advance(self, 0)) { if (pause_ns < 3000000) pause_ns += pause_ns / 4; } else pause_ns = spare ? 50000 : 300000;
    }
    return 0;
}
__attribute__((visibility("default"))) long kova_clock_jumps(void) { return atomic_load(&jumps); }
__attribute__((visibility("default"))) long kova_clock_offset(void) { return ahead_at(machine(CLOCK_MONOTONIC)); }

__attribute__((visibility("default"))) void kova_real_sleep(long ms) { struct timespec t = {ms / 1000, ms % 1000 * 1000000}; raw(SYS_nanosleep, (long)&t, 0, 0, 0, 0, 0); }

static int64_t span(const struct timespec *t) { return t->tv_sec * 1000000000LL + t->tv_nsec; }
static struct timespec spec(int64_t n) { if (n < 0) n = 0; struct timespec t = {n / 1000000000, n % 1000000000}; return t; }

// ART's locks, sleeps and parks
long syscall(long n, ...) {
    va_list ap; va_start(ap, n); long a = va_arg(ap, long), b = va_arg(ap, long), c = va_arg(ap, long), d = va_arg(ap, long), e = va_arg(ap, long), f = va_arg(ap, long); va_end(ap);
    if (n == SYS_futex && jumping()) {
        int op = (int)b & FUTEX_CMD_MASK;
        if (op == FUTEX_WAIT || op == FUTEX_WAIT_BITSET) {
            int64_t until = NEVER, want = 0;
            if (d) { want = span((struct timespec *)d); until = op == FUTEX_WAIT ? now() + want : want + (((int)b & FUTEX_CLOCK_REALTIME) ? machine(CLOCK_MONOTONIC) - machine(CLOCK_REALTIME) : 0); }
            struct awaited w = {(volatile int *)a, (int)c, 0};
            if (enter_wait(until, &w)) { leave_wait(); return ret(-ETIMEDOUT); }
            long r;
            do {        // the machine's moment for it is a guess: somebody may have slept since, and the clock gone slowly again
                struct timespec t; if (d) { int64_t left = until == NEVER || until - now() > FOREVER ? FOREVER : takes(until - now());
                    t = op == FUTEX_WAIT ? spec(left) : spec(machine(((int)b & FUTEX_CLOCK_REALTIME) ? CLOCK_REALTIME : CLOCK_MONOTONIC) + left); }
                r = raw(n, a, b, c, d ? (long)&t : 0, e, f);
            } while (r == -ETIMEDOUT && now() < until);
            leave_wait();
            if (r == -EINTR && until != NEVER && now() >= until) r = -ETIMEDOUT;
            return ret(r);
        }
    }
    return ret(raw(n, a, b, c, d, e, f));
}

// Timers that are files (timerfd), as Chromium's loops have for what they do later. The kernel's own would ring by the machine's clock: so it isn't set, and whoever
// waits for the looper it is in waits until the timer's moment as well, and sets it off then.
#define TIMERS 64
static struct { _Atomic int fd, in; clockid_t clock; _Atomic int64_t until, every; } timers[TIMERS]; static _Atomic int timed;      // fd: 0 is a free one; in: the epoll that watches it
static int timer(int fd) { if (fd > 0) for (int i = 0, n = atomic_load(&timed); i < n; i++) if (atomic_load(&timers[i].fd) == fd) return i; return -1; }
int timerfd_create(clockid_t c, int flags) {
    int fd = (int)ret(raw(SYS_timerfd_create, c, flags, 0, 0, 0, 0)); if (fd <= 0 || !jumping()) return fd;
    int i = timer(fd); for (int k = 0; i < 0 && k < TIMERS; k++) { int free = 0; if (atomic_compare_exchange_strong(&timers[k].fd, &free, fd)) i = k; }
    if (i < 0) return fd;
    timers[i].clock = c; atomic_store(&timers[i].in, 0); atomic_store(&timers[i].until, NEVER); atomic_store(&timers[i].every, 0); for (int n = atomic_load(&timed); n <= i && !atomic_compare_exchange_strong(&timed, &n, i + 1);) { }
    return fd;
}
int epoll_ctl(int ep, int op, int fd, struct epoll_event *ev) {
    long r = raw(SYS_epoll_ctl, ep, op, fd, (long)ev, 0, 0); int i = r ? -1 : timer(fd); if (i >= 0) atomic_store(&timers[i].in, op == EPOLL_CTL_DEL ? 0 : ep); return (int)ret(r);
}
static long set(int fd, int64_t in) { struct itimerspec t = {{0, 0}, {in / 1000000000, in % 1000000000}}; return raw(SYS_timerfd_settime, fd, 0, (long)&t, 0, 0, 0); }
/** Sets off those of looper [ep] whose moment came. The moment of the next one. */
static int64_t ring(int ep) {
    int64_t next = NEVER;
    for (int i = 0, n = atomic_load(&timed); i < n; i++) {
        int fd = atomic_load(&timers[i].fd); if (!fd || atomic_load(&timers[i].in) != ep) continue;
        int64_t u = atomic_load(&timers[i].until), every = atomic_load(&timers[i].every);
        if (u != NEVER && u <= now()) {
            if (set(fd, 1) < 0) { atomic_store(&timers[i].fd, 0); continue; }       // closed since, and the number is another file's
            struct pollfd p = {fd, POLLIN, 0}; struct timespec most = {0, 10000000}; raw(SYS_ppoll, (long)&p, 1, (long)&most, 0, 0, 0);
            u = every ? u + every : NEVER; atomic_store(&timers[i].until, u);
        }
        if (u < next) next = u;
    }
    return next;
}
int timerfd_settime(int fd, int flags, const struct itimerspec *to, struct itimerspec *was) {
    int i = jumping() ? timer(fd) : -1; if (i < 0 || !to) return (int)ret(raw(SYS_timerfd_settime, fd, flags, (long)to, (long)was, 0, 0));
    long r = set(fd, 0); if (r < 0) return (int)ret(r);        // and nothing of the last one is left to read
    int64_t u = atomic_load(&timers[i].until), want = span(&to->it_value), until = !want ? NEVER : flags & TFD_TIMER_ABSTIME ? want + machine(CLOCK_MONOTONIC) - machine(timers[i].clock) : now() + want;
    if (was) { was->it_interval = spec(atomic_load(&timers[i].every)); was->it_value = spec(u == NEVER ? 0 : u - now()); }
    atomic_store(&timers[i].every, span(&to->it_interval)); atomic_store(&timers[i].until, until);
    if (!atomic_load(&timers[i].in) && until != NEVER) set(fd, until <= now() ? 1 : takes(until - now()));      // in no looper: as near as the machine's clock gets
    return 0;
}

// Loopers
int epoll_pwait(int fd, struct epoll_event *ev, int max, int ms, const sigset_t *mask) {
    if (!jumping()) return (int)ret(raw(SYS_epoll_pwait, fd, (long)ev, max, ms, (long)mask, 8));
    int64_t rings = atomic_load(&timed) ? ring(fd) : NEVER;
    long r = raw(SYS_epoll_pwait, fd, (long)ev, max, 0, (long)mask, 8); if (r || ms == 0) return (int)ret(r);     // what is there already
    int64_t until = ms < 0 ? NEVER : now() + ms * 1000000LL;
    if (rings < until) {
        struct awaited w = {0, 0, fd}; if (enter_wait(rings, &w)) leave_wait();
        else { do r = raw(SYS_epoll_pwait, fd, (long)ev, max, (takes(rings - now()) + 999999) / 1000000, (long)mask, 8); while (r == 0 && now() < rings); leave_wait(); }
        if (r && !(r == -EINTR && now() >= rings)) return (int)ret(r);
        ring(fd); return (int)ret(raw(SYS_epoll_pwait, fd, (long)ev, max, 0, (long)mask, 8));
    }
    struct awaited w = {0, 0, fd}; if (enter_wait(until, &w)) { leave_wait(); return 0; }
    do r = raw(SYS_epoll_pwait, fd, (long)ev, max, ms < 0 ? -1 : (takes(until - now()) + 999999) / 1000000, (long)mask, 8); while (r == 0 && until != NEVER && now() < until);
    leave_wait();
    if (r == -EINTR && until != NEVER && now() >= until) r = raw(SYS_epoll_pwait, fd, (long)ev, max, 0, (long)mask, 8);
    return (int)ret(r);
}
int epoll_wait(int fd, struct epoll_event *ev, int max, int ms) { return epoll_pwait(fd, ev, max, ms, 0); }

// Plain sleeps
int nanosleep(const struct timespec *want, struct timespec *left) {
    if (!jumping()) return (int)ret(raw(SYS_nanosleep, (long)want, (long)left, 0, 0, 0, 0));
    int64_t until = now() + span(want); if (enter_wait(until, 0)) { leave_wait(); return 0; } long r; do { struct timespec t = spec(takes(until - now())); r = raw(SYS_nanosleep, (long)&t, (long)left, 0, 0, 0, 0); } while (r == 0 && now() < until); leave_wait();
    if (r == -EINTR && now() >= until) r = 0;
    return (int)ret(r);
}
int usleep(useconds_t u) { struct timespec t = spec(u * 1000LL); return nanosleep(&t, 0); }
unsigned sleep(unsigned s) { struct timespec t = {s, 0}; nanosleep(&t, 0); return 0; }

// The C++ side (condition variables, semaphores, locks with a time) needs nothing here: bionic's own futexes come through syscall() too.
